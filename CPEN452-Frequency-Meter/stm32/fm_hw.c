/*
 * CPEN 452 Wide-Range Frequency Meter - Nancy Dahdah, Mario Makhlouta, Joe Kareh (UOB)
 * fm_hw.c - register-level hardware layer (no HAL calls, only CMSIS device header)
 * Compile with  -DSTM32F401xE  and the CMSIS include paths.
 */
#include "stm32f4xx.h"
#include "fm_hw.h"
#include <string.h>

/* ---------------------------------------------------------------- globals */
static fm_state_t g_st;                   /* written by the ISRs            */
static fm_view_t  g_vw;                   /* owned by the main loop         */
static volatile uint32_t g_hi;            /* TIM5 overflow counter          */
static volatile uint64_t g_isr_cycles;    /* CPU cycles spent in the ISRs   */
static volatile uint32_t g_cap_irqs;      /* number of capture interrupts   */
static volatile uint32_t g_gate_irqs;
static fm_src_t g_src = FM_SRC_TI1;

#define IRQ_PRIO_GATE     0u              /* gate must never wait for capture */
#define IRQ_PRIO_CAPTURE  1u

/* Digital glitch filter on the CAPTURE input (TIM5 IC2F, 4 bits at CCMR1[15:12]).
 *   0 = off, 3 = 8 consecutive samples at 84 MHz (edge must be stable for 95 ns),
 *   a noise spike shorter than that cannot create a false edge.  It delays every
 *   edge by the same 95 ns, which cancels in the period measurement.  The CAPTURE
 *   path only runs below 50 kHz (period > 20 us), so the filter costs nothing.   */
#ifndef FM_CAP_FILTER
#define FM_CAP_FILTER     3u
#endif

/* ---------------------------------------------------------------- UART2 */
static void uart_init(void)
{
    RCC->AHB1ENR |= RCC_AHB1ENR_GPIOAEN;
    RCC->APB1ENR |= RCC_APB1ENR_USART2EN;
    /* PA2 = TX, PA3 = RX, AF7 */
    GPIOA->MODER   = (GPIOA->MODER & ~((3u << 4) | (3u << 6))) | (2u << 4) | (2u << 6);
    GPIOA->AFR[0]  = (GPIOA->AFR[0] & ~((0xFu << 8) | (0xFu << 12))) | (7u << 8) | (7u << 12);
    /* APB1 = 42 MHz: BRR = 42e6/(16*115200) = 22.786 -> 22 + 13/16 (0x16D) */
    USART2->BRR = (22u << 4) | 13u;       /* 115 068 baud, -0.1 % */
    USART2->CR1 = USART_CR1_UE | USART_CR1_TE | USART_CR1_RE;
}
static void uart_putc(char c)
{
    while (!(USART2->SR & USART_SR_TXE)) { }
    USART2->DR = (uint8_t)c;
}
static void uart_puts(const char *s) { while (*s) uart_putc(*s++); }
static void uart_putu(uint64_t v)
{
    char t[21]; int k = 0;
    do { t[k++] = (char)('0' + v % 10u); v /= 10u; } while (v);
    while (k) uart_putc(t[--k]);
}

/* ------------------------------------------------------------ time base */
uint64_t fm_hw_now_ticks(void)
{
    uint32_t pm = __get_PRIMASK();
    __disable_irq();
    uint32_t cnt = TIM5->CNT;                    /* read CNT first, then SR */
    uint32_t uif = (TIM5->SR & TIM_SR_UIF) ? 1u : 0u;
    uint32_t hi  = g_hi;
    if (!pm) __enable_irq();
    return fm_now_extend(hi, cnt, (int)uif);
}

/* ------------------------------------------------------------- GPIO/TIM */
static void gpio_init(void)
{
    RCC->AHB1ENR |= RCC_AHB1ENR_GPIOAEN;
    /* PA0 AF1 (TIM2_CH1), PA1 AF2 (TIM5_CH2): alternate function + pull-down */
    GPIOA->MODER  = (GPIOA->MODER & ~((3u << 0) | (3u << 2))) | (2u << 0) | (2u << 2);
    GPIOA->PUPDR  = (GPIOA->PUPDR & ~((3u << 0) | (3u << 2))) | (2u << 0) | (2u << 2);
    GPIOA->OSPEEDR |= (3u << 0) | (3u << 2);
    GPIOA->AFR[0] = (GPIOA->AFR[0] & ~((0xFu << 0) | (0xFu << 4))) | (1u << 0) | (2u << 4);
    /* PA5 = LD2 output */
    GPIOA->MODER  = (GPIOA->MODER & ~(3u << 10)) | (1u << 10);
}

void fm_hw_set_source(fm_src_t src)
{
    uint32_t pm = __get_PRIMASK();
    __disable_irq();
    TIM2->CR1 &= ~TIM_CR1_CEN;
    TIM2->SMCR = 0;
    TIM2->CCMR1 = 0;
    TIM2->CCER  = 0;
    if (src == FM_SRC_ETR) {
        /* external clock mode 2: ETR pin, rising edge, no prescaler, no filter.
         * RM0368 limit: ETRP <= fTIMxCLK/4 = 21 MHz                              */
        TIM2->SMCR = TIM_SMCR_ECE;
    } else {
        /* external clock mode 1 on TI1FP1: CC1S=01, TS=101, SMS=111.
         * Datasheet limit fEXT = fTIMxCLK/2 = 42 MHz                             */
        TIM2->CCMR1 = TIM_CCMR1_CC1S_0;
        TIM2->SMCR  = (5u << TIM_SMCR_TS_Pos) | (7u << TIM_SMCR_SMS_Pos);
    }
    TIM2->CNT = 0;
    TIM2->CR1 |= TIM_CR1_CEN;
    g_src = src;
    g_st.cnt_prev = 0;
    g_st.settle   = 2;                           /* ignore 2 gates after a change */
    g_vw.status   = FM_NO_SIGNAL;
    if (!pm) __enable_irq();
}

static void timers_init(void)
{
    RCC->APB1ENR |= RCC_APB1ENR_TIM2EN | RCC_APB1ENR_TIM3EN | RCC_APB1ENR_TIM5EN;
    (void)RCC->APB1ENR;

    /* TIM5: free running 32-bit @84 MHz, capture on CH2 (PA1), overflow irq */
    TIM5->PSC   = 0;
    TIM5->ARR   = 0xFFFFFFFFu;
    TIM5->CCMR1 = TIM_CCMR1_CC2S_0 | (FM_CAP_FILTER << 12);   /* CC2S=01 : IC2 on TI2, IC2F filter */
    TIM5->CCER  = TIM_CCER_CC2E;                 /* rising edge, enabled            */
    TIM5->EGR   = TIM_EGR_UG;
    TIM5->SR    = 0;
    TIM5->DIER  = TIM_DIER_UIE | TIM_DIER_CC2IE;
    TIM5->CR1   = TIM_CR1_CEN;

    /* TIM2: 32-bit hardware edge counter (source set below) */
    TIM2->PSC = 0;
    TIM2->ARR = 0xFFFFFFFFu;
    TIM2->EGR = TIM_EGR_UG;
    fm_hw_set_source(FM_SRC_TI1);

    /* TIM3: gate 84e6 / 8400 / 1000 = 10 Hz  -> 100 ms */
    TIM3->PSC = 8400u - 1u;
    TIM3->ARR = 1000u - 1u;
    TIM3->EGR = TIM_EGR_UG;
    TIM3->SR  = 0;
    TIM3->DIER = TIM_DIER_UIE;

    NVIC_SetPriority(TIM3_IRQn, IRQ_PRIO_GATE);
    NVIC_SetPriority(TIM5_IRQn, IRQ_PRIO_CAPTURE);
    NVIC_EnableIRQ(TIM3_IRQn);
    NVIC_EnableIRQ(TIM5_IRQn);
    TIM3->CR1 = TIM_CR1_CEN;
}

/* ------------------------------------------------------------------ ISRs */
void TIM5_IRQHandler(void)
{
    uint32_t t0 = DWT->CYCCNT;
    uint32_t sr = TIM5->SR;
    int pend = (sr & TIM_SR_UIF) ? 1 : 0;
    /* a stale CC2IF can exist while the capture interrupt is switched off
     * (COUNT mode): it must be ignored here                               */
    if ((sr & TIM_SR_CC2IF) && (TIM5->DIER & TIM_DIER_CC2IE)) {
        uint32_t ccr = TIM5->CCR2;               /* reading clears CC2IF */
        if (sr & TIM_SR_CC2OF) {                 /* missed an edge       */
            TIM5->SR = ~TIM_SR_CC2OF;
            g_st.cap_overruns++;
        }
        if (pend) { g_hi++; TIM5->SR = ~TIM_SR_UIF; }
        fm_on_capture(&g_st, fm_ts_extend(g_hi, ccr, pend));
        g_cap_irqs++;
    } else if (pend) {
        g_hi++;
        TIM5->SR = ~TIM_SR_UIF;
    }
    g_isr_cycles += (uint32_t)(DWT->CYCCNT - t0);
}

void TIM3_IRQHandler(void)
{
    uint32_t cnt = TIM2->CNT;                    /* first thing: sample the counter */
    uint32_t t0  = DWT->CYCCNT;
    TIM3->SR = ~TIM_SR_UIF;
    fm_action_t a = fm_on_gate(&g_st, cnt);
    if (a == FM_ACT_CAP_OFF) {
        TIM5->DIER &= ~TIM_DIER_CC2IE;
    } else if (a == FM_ACT_CAP_ON) {
        TIM5->SR = ~(TIM_SR_CC2IF | TIM_SR_CC2OF);
        TIM5->DIER |= TIM_DIER_CC2IE;
    }
    g_gate_irqs++;
    g_isr_cycles += (uint32_t)(DWT->CYCCNT - t0);
}

/* ----------------------------------------------------------- application */
void fm_app_init(void)
{
    CoreDebug->DEMCR |= CoreDebug_DEMCR_TRCENA_Msk;     /* cycle counter for CPU load */
    DWT->CYCCNT = 0;
    DWT->CTRL  |= DWT_CTRL_CYCCNTENA_Msk;

    fm_init(&g_st, &g_vw);
    g_st.settle = 1;
    gpio_init();
    uart_init();
    timers_init();
    uart_puts("\r\nCPEN452 Wide-Range Frequency Meter - STM32F401RE\r\n"
              "signal on A0, jumper A0-A1.  Commands: t/e = TI1/ETR counter, r = restart,\r\n"
              "k<Hz>+Enter = calibrate on a known reference (e.g. k1000), z = clear calibration\r\n");
}

static void print_line(uint64_t now, uint32_t cap_irq_rate, uint32_t util_x10)
{
    char txt[40];
    static const char *const sname[3] = { "NO SIGNAL", "ARMED", "VALID" };
    if (g_vw.status == FM_VALID) {
        fm_format(g_vw.q_uhz, g_vw.digits, txt, sizeof txt);
        uart_puts(txt);
    } else {
        uart_puts(sname[g_vw.status]);
    }
    uart_puts("  | ");
    uart_puts(sname[g_vw.status]);
    uart_puts(g_vw.path == FM_MODE_COUNT ? " COUNT/" : " CAPTURE/");
    uart_puts(g_src == FM_SRC_ETR ? "ETR" : "TI1");
    uart_puts("  q="); uart_putu(g_vw.q_uhz); uart_puts(" uHz");
    uart_puts("  N="); uart_putu(g_vw.n_counts);
    if (g_vw.path == FM_MODE_COUNT) { uart_puts("  win="); uart_putu(g_st.gate_win * FM_GATE_MS); uart_puts("ms"); }
    if (g_vw.cal_set) {
        uart_puts("  cal=");
        if (g_vw.cal_ppm >= 0) uart_putc('+'); else uart_putc('-');
        uart_putu((uint64_t)(g_vw.cal_ppm >= 0 ? g_vw.cal_ppm : -g_vw.cal_ppm)); uart_puts("ppm");
    } else uart_puts("  cal=off");
    uart_puts("  age="); uart_putu((now - g_vw.last_update) / (FM_CLK_HZ / 1000u)); uart_puts(" ms");
    uart_puts("  capIRQ/s="); uart_putu(cap_irq_rate);
    uart_puts("  ovr="); uart_putu(g_st.cap_overruns);
    uart_puts("  CPU="); uart_putu(util_x10 / 10u); uart_putc('.'); uart_putu(util_x10 % 10u); uart_puts("%\r\n");
}

void fm_app_loop(void)
{
    static uint64_t t_print = 0;
    static uint32_t cyc_prev = 0, irq_prev = 0;
    static uint64_t isr_prev = 0;
    static fm_status_t last_status = FM_NO_SIGNAL;

    /* ---- UART commands ----
     *  t / e : counter input = TI1 (42 MHz) / ETR (21 MHz)      r : restart measurement
     *  k<f>  : calibrate the crystal against a reference of f Hz that is connected NOW
     *          (type k1000 then Enter; decimals allowed: k0.5)    z : clear the calibration */
    if (USART2->SR & USART_SR_RXNE) {
        static char line[20]; static uint32_t ll = 0;
        char c = (char)USART2->DR;
        if (ll == 0 && c == 't')       fm_hw_set_source(FM_SRC_TI1);
        else if (ll == 0 && c == 'e')  fm_hw_set_source(FM_SRC_ETR);
        else if (ll == 0 && c == 'r')  { __disable_irq(); fm_reset_capture(&g_st); g_st.settle = 1; g_vw.status = FM_NO_SIGNAL; __enable_irq(); }
        else if (ll == 0 && c == 'z')  { fm_cal_clear(&g_vw); uart_puts("CAL cleared\r\n"); }
        else if (c == '\r' || c == '\n') {
            if (ll > 1 && line[0] == 'k') {
                uint64_t ip = 0, fp = 0; uint32_t fd = 0; int dot = 0, bad = 0;
                for (uint32_t i = 1; i < ll; i++) {
                    char ch = line[i];
                    if (ch == '.' && !dot) dot = 1;
                    else if (ch >= '0' && ch <= '9') {
                        if (!dot) ip = ip * 10u + (uint32_t)(ch - '0');
                        else if (fd < 6u) { fp = fp * 10u + (uint32_t)(ch - '0'); fd++; }
                    } else bad = 1;
                }
                while (fd < 6u) { fp *= 10u; fd++; }
                if (bad || ip > 99999999ull) uart_puts("CAL: bad number\r\n");
                else {
                    int rc = fm_calibrate(&g_vw, ip * 1000000ull + fp);
                    if (rc == 0)        { uart_puts("CAL ok, correction = "); uart_putu((uint64_t)(g_vw.cal_ppm >= 0 ? g_vw.cal_ppm : -g_vw.cal_ppm));
                                          uart_puts(g_vw.cal_ppm >= 0 ? " ppm (+)\r\n" : " ppm (-)\r\n"); }
                    else if (rc == -1)  uart_puts("CAL refused: no VALID reading\r\n");
                    else if (rc == -2)  uart_puts("CAL refused: reading too coarse, use 1 kHz-10 kHz\r\n");
                    else                uart_puts("CAL refused: reference > 1000 ppm from reading\r\n");
                }
            }
            ll = 0;
        } else if (ll < sizeof line - 1u && (ll > 0 || c == 'k')) {
            line[ll++] = c;
        }
    }

    /* ---- consistent snapshot, decide, act ---- */
    fm_snap_t sn;
    __disable_irq();
    fm_snapshot(&g_st, &sn);
    __enable_irq();
    uint64_t now = fm_hw_now_ticks();
    fm_evaluate(&g_vw, &sn, now);
    if (g_vw.need_cap_reset) { __disable_irq(); fm_reset_capture(&g_st); __enable_irq(); }

    if (g_vw.status == FM_VALID) GPIOA->BSRR = (1u << 5); else GPIOA->BSRR = (1u << 21);

    /* ---- print: every 500 ms and at every status change ---- */
    if (now - t_print >= FM_CLK_HZ / 2u || g_vw.status != last_status) {
        uint32_t cyc = DWT->CYCCNT, dcyc = cyc - cyc_prev;
        uint64_t isr; uint32_t irq;
        __disable_irq(); isr = g_isr_cycles; irq = g_cap_irqs; __enable_irq();
        uint32_t util_x10 = dcyc ? (uint32_t)(((isr - isr_prev) * 1000u) / dcyc) : 0u;
        uint32_t irq_rate = (uint32_t)(((uint64_t)(irq - irq_prev) * (FM_CLK_HZ)) / (dcyc ? dcyc : 1u));
        print_line(now, irq_rate, util_x10);
        cyc_prev = cyc; isr_prev = isr; irq_prev = irq;
        t_print = now; last_status = g_vw.status;
    }
}
