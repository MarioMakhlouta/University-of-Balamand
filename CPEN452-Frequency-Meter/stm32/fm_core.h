/*
 * fm_core.h - hardware-independent part of the wide-range frequency meter
 *             (STM32F401RE, CPEN452 project)
 *
 * Nothing in this file touches a peripheral, so it is compiled and tested on a
 * PC (see host_test/) before it is ever flashed.
 *
 * Two measurement paths run at the same time on the same input signal:
 *
 *   CAPTURE path  (low / medium frequencies, f < ~100 kHz)
 *        TIM5 input capture time-stamps every rising edge with an 84 MHz
 *        32-bit counter (extended to 64 bit in software).
 *        f = (edges-in-window) * 84e6 / (ticks-in-window)      "reciprocal"
 *        The window ends on an input edge after >= 100 ms, so the relative
 *        resolution is 1/ticks  (1.2e-7 at 100 ms) for EVERY frequency.
 *
 *   COUNT path    (high frequencies, f >= ~50 kHz)
 *        TIM2 counts the input edges in hardware (external clock mode) and is
 *        read every 100 ms by a timer interrupt (TIM3).  The result uses a
 *        SLIDING WINDOW of the last 1..10 gates (first reading after 100 ms,
 *        full 1 s window = 10x better resolution after 1 s):
 *        f = count(window) / window_time.
 *
 * Frequencies are carried as integer micro-hertz (uHz): no floating point.
 */
#ifndef FM_CORE_H
#define FM_CORE_H

#include <stdint.h>
#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

/* ----------------------------------------------------------- configuration */
#define FM_CLK_HZ          84000000u              /* timer clock of TIM2/TIM5 */
#define FM_CLK_PPM         50u                    /* assumed oscillator error (uncalibrated) */
#define FM_CAL_UNC_PPM     20u                    /* uncertainty AFTER calibration = accuracy of the
                                                     reference generator (use 2 for a GPS/OCXO reference
                                                     -> 5 digits become possible)                      */
#define FM_CAL_PPM_DEFAULT 0                      /* paste the value printed by the 'k' command here  */
#define FM_GATE_MS         100u                   /* TIM3 tick: one gate = 100 ms                      */
#define FM_WIN_GATES       10u                    /* COUNT path: sliding window of up to 10 gates = 1 s */
#define FM_CAP_WIN_TICKS   (FM_CLK_HZ / 10u)      /* >= 100 ms capture window */
#define FM_CAP_MAX_EDGES   200000u                /* keeps edges*clk*1e6 < 2^64 */
#define FM_F_UP_HZ         50000u                 /* CAPTURE -> COUNT at/above (1 s window: N >= 50 000) */
#define FM_F_DOWN_HZ       25000u                 /* COUNT -> CAPTURE below                              */
#define FM_MIN_LOST_TICKS  (FM_CLK_HZ / 20u)      /* never declare loss < 50 ms*/
#define FM_LOST_PERIODS    4u                     /* loss = 4 missing periods  */
#define FM_START_MAX_S     100u                   /* max wait for 2nd edge (s) */
#define FM_START_MAX_TICKS ((uint64_t)FM_CLK_HZ * FM_START_MAX_S)

/* ------------------------------------------------------------------ types */
typedef enum { FM_MODE_CAPTURE = 0, FM_MODE_COUNT = 1 } fm_mode_t;
typedef enum { FM_NO_SIGNAL = 0, FM_ARMED = 1, FM_VALID = 2 } fm_status_t;
typedef enum { FM_ACT_NONE = 0, FM_ACT_CAP_OFF = 1, FM_ACT_CAP_ON = 2 } fm_action_t;

/* State written by the two interrupt handlers (TIM5 capture, TIM3 gate). */
typedef struct {
    volatile fm_mode_t mode;
    /* capture path */
    volatile uint32_t cap_edges;     /* edges in open window (0 = nothing seen) */
    volatile uint64_t cap_first;     /* time-stamp of first edge of window      */
    volatile uint64_t cap_last;      /* time-stamp of most recent edge          */
    volatile uint32_t pub_seq;       /* ++ every time a window is closed        */
    volatile uint32_t pub_edges;     /* periods inside the closed window        */
    volatile uint64_t pub_ticks;     /* ticks  inside the closed window         */
    volatile uint32_t cap_overruns;  /* missed captures (input too fast)        */
    /* counter path */
    volatile uint32_t cnt_prev;      /* TIM2->CNT at previous gate              */
    volatile uint32_t gate_count;    /* edges counted in last 100 ms gate       */
    volatile uint32_t gate_seq;      /* ++ every gate                           */
    volatile uint32_t gate_win;      /* gates inside gate_count (1..10)          */
    volatile uint32_t settle;        /* gates to ignore after a re-configuration*/
    volatile uint32_t hist[FM_WIN_GATES + 1u]; /* TIM2->CNT history (ring)      */
    volatile uint32_t hist_pos, hist_cnt;
    volatile uint32_t win_n, win_w;  /* last window, for the stability check    */
} fm_state_t;

/* A copy of the above taken with interrupts masked (consistent snapshot). */
typedef struct {
    fm_mode_t mode;
    uint32_t cap_edges;  uint64_t cap_last;
    uint32_t pub_seq, pub_edges;  uint64_t pub_ticks;
    uint32_t gate_count, gate_seq, gate_win;
    uint32_t cap_overruns;
} fm_snap_t;

/* What the main loop shows to the user. Owned by the main loop only. */
typedef struct {
    fm_status_t status;
    fm_mode_t   path;
    uint64_t    q_uhz;           /* last valid frequency, micro-hertz (calibrated) */
    uint64_t    q_raw;           /* same, before the ppm correction          */
    int32_t     cal_ppm;         /* oscillator correction, ppm (+ = crystal fast) */
    int         cal_set;         /* a calibration is active                  */
    uint8_t     digits;          /* significant digits justified            */
    uint64_t    n_counts;        /* counts / ticks behind the result        */
    uint64_t    last_update;     /* "now" when the result was produced      */
    int         have_period;     /* loss rule can use the last period       */
    uint64_t    period_ticks;
    uint32_t    last_pub_seq, last_gate_seq;
    int         changed;         /* set when there is something new to show */
    int         need_cap_reset;  /* ask the hardware layer to restart window*/
} fm_view_t;

/* ----------------------------------------------------- pure calculations */
uint64_t fm_q_capture(uint32_t edges, uint64_t ticks);       /* uHz */
uint64_t fm_q_count(uint32_t count, uint32_t window_ms);     /* uHz */
uint64_t fm_apply_cal(uint64_t q_uhz, int32_t cal_ppm);
int32_t  fm_cal_compute(uint64_t q_raw, uint64_t f_ref_uhz, int *ok);
uint8_t  fm_sig_digits(uint64_t n_counts, uint32_t clk_ppm);
uint64_t fm_round_sig(uint64_t q, uint8_t d);
size_t   fm_format(uint64_t q_uhz, uint8_t digits, char *buf, size_t n);

/* 32-bit timer + software overflow counter -> 64-bit time stamp.           */
uint64_t fm_ts_extend(uint32_t hi_after, uint32_t ccr, int uif_was_pending);
uint64_t fm_now_extend(uint32_t hi, uint32_t cnt, int uif_pending);

/* ---------------------------------------------------- measurement engine */
void        fm_init(fm_state_t *s, fm_view_t *v);
void        fm_reset_capture(fm_state_t *s);                 /* IRQ-safe caller */
void        fm_on_capture(fm_state_t *s, uint64_t ts);       /* TIM5 ISR        */
fm_action_t fm_on_gate(fm_state_t *s, uint32_t cnt_now);     /* TIM3 ISR        */
void        fm_snapshot(const fm_state_t *s, fm_snap_t *o);  /* IRQs masked     */
void        fm_evaluate(fm_view_t *v, const fm_snap_t *sn, uint64_t now_ticks);
int         fm_calibrate(fm_view_t *v, uint64_t f_ref_uhz);   /* 0 = ok, <0 = refused */
void        fm_cal_clear(fm_view_t *v);

#ifdef __cplusplus
}
#endif
#endif /* FM_CORE_H */
