/*
 * CPEN 452 Wide-Range Frequency Meter - Nancy Dahdah, Mario Makhlouta, Joe Kareh (UOB)
 * fm_core.c - hardware-independent measurement engine (see fm_core.h)
 */
#include "fm_core.h"
#include <string.h>

/* ------------------------------------------------------------ small helpers */
static const uint64_t P10[20] = {
    1ull, 10ull, 100ull, 1000ull, 10000ull, 100000ull, 1000000ull, 10000000ull,
    100000000ull, 1000000000ull, 10000000000ull, 100000000000ull,
    1000000000000ull, 10000000000000ull, 100000000000000ull,
    1000000000000000ull, 10000000000000000ull, 100000000000000000ull,
    1000000000000000000ull, 10000000000000000000ull
};

static int ndigits(uint64_t v)           /* number of decimal digits, 0 -> 0 */
{
    int n = 0;
    while (n < 20 && v >= P10[n]) n++;
    return n;
}

/* ------------------------------------------------------------ calculations */

/* Reciprocal method: f[uHz] = edges * clk * 1e6 / ticks, rounded to nearest.
 * edges <= 200000  ->  edges*84e6*1e6 <= 1.7e19 < 2^64 (1.8e19)            */
uint64_t fm_q_capture(uint32_t edges, uint64_t ticks)
{
    if (ticks == 0) return 0;
    uint64_t num = (uint64_t)edges * FM_CLK_HZ * 1000000ull;
    return (num + ticks / 2) / ticks;
}

/* Gated counting: f[uHz] = count / window.  count < 2^32, so count*1e9 < 4.3e18 < 2^64. */
uint64_t fm_q_count(uint32_t count, uint32_t window_ms)
{
    if (window_ms == 0) return 0;
    return ((uint64_t)count * 1000000000ull + window_ms / 2u) / window_ms;
}

/* Oscillator correction:  f_true = f_raw * (1 + ppm/1e6), rounded to nearest.
 * Split in integer and fractional part so that nothing overflows 64 bit
 * (q is limited to 1e16 uHz by fm_format).                                    */
uint64_t fm_apply_cal(uint64_t q_uhz, int32_t cal_ppm)
{
    uint64_t hi = q_uhz / 1000000ull, lo = q_uhz % 1000000ull;
    int64_t  k  = 1000000 + (int64_t)cal_ppm;
    if (k < 0) k = 0;
    uint64_t r = hi * (uint64_t)k + (lo * (uint64_t)k + 500000ull) / 1000000ull;
    return r;
}

/* ppm = (f_ref / f_raw - 1) * 1e6, rounded.  *ok = 0 when |ppm| > 1000, which
 * can only mean "wrong reference frequency" for a crystal-based clock.       */
int32_t fm_cal_compute(uint64_t q_raw, uint64_t f_ref_uhz, int *ok)
{
    *ok = 0;
    if (q_raw == 0 || f_ref_uhz == 0) return 0;
    uint64_t diff = (f_ref_uhz >= q_raw) ? (f_ref_uhz - q_raw) : (q_raw - f_ref_uhz);
    if (diff > q_raw / 1000u + 1u) return 0;            /* > 1000 ppm: refuse */
    uint64_t p = (diff * 1000000ull + q_raw / 2u) / q_raw;   /* diff<=1e13 -> <1e19 */
    *ok = 1;
    return (f_ref_uhz >= q_raw) ? (int32_t)p : -(int32_t)p;
}

/* How many digits are justified?  relative uncertainty u = 1/N + clock error.
 * The last printed digit must be coarser than u.                            */
uint8_t fm_sig_digits(uint64_t n_counts, uint32_t clk_ppm)
{
    if (n_counts == 0) n_counts = 1;
    uint64_t u_ppm = 1000000ull / n_counts + clk_ppm;
    if (u_ppm <= 10)    return 5;
    if (u_ppm <= 100)   return 4;
    if (u_ppm <= 1000)  return 3;
    if (u_ppm <= 10000) return 2;
    return 1;
}

/* Round q to d significant digits (half up). */
uint64_t fm_round_sig(uint64_t q, uint8_t d)
{
    int n = ndigits(q);
    if (q == 0 || n <= (int)d) return q;
    uint64_t p = P10[n - d];
    return ((q + p / 2) / p) * p;
}

static size_t put_u64(char *b, size_t i, size_t cap, uint64_t v, int width)
{
    char tmp[24]; int k = 0;
    do { tmp[k++] = (char)('0' + (v % 10)); v /= 10; } while (v);
    while (k < width) tmp[k++] = '0';
    while (k > 0 && i + 1 < cap) b[i++] = tmp[--k];
    return i;
}

/* Text such as "1.000 kHz", "0.05000 Hz", "12.34 MHz". */
size_t fm_format(uint64_t q, uint8_t d, char *buf, size_t n)
{
    size_t i = 0;
    if (n < 16) { if (n) buf[0] = 0; return 0; }
    if (q >= P10[16]) { strcpy(buf, "OVER"); return 4; }   /* also protects the rounding below */
    uint64_t r = fm_round_sig(q, d);
    if (r == 0)               { strcpy(buf, "0 Hz"); return 4; }
    if (r >= P10[15])         { strcpy(buf, "OVER"); return 4; }

    int L1 = ndigits(r) - 1;
    const char *unit; int uexp;
    if (L1 <= 8)        { unit = "Hz";  uexp = 6;  }
    else if (L1 <= 11)  { unit = "kHz"; uexp = 9;  }
    else                { unit = "MHz"; uexp = 12; }

    int dec = (int)d - 1 - L1 + uexp;
    if (dec < 0)    dec = 0;
    if (dec > uexp) dec = uexp;

    uint64_t ip = r / P10[uexp];
    uint64_t fp = r % P10[uexp];
    i = put_u64(buf, i, n, ip, 1);
    if (dec > 0) {
        buf[i++] = '.';
        i = put_u64(buf, i, n, fp / P10[uexp - dec], dec);
    }
    buf[i++] = ' ';
    while (*unit && i + 1 < n) buf[i++] = *unit++;
    buf[i] = 0;
    return i;
}

/* 32-bit timer + software overflow counter -> 64-bit time stamp.
 * hi_after   : overflow counter AFTER the ISR counted a pending overflow.
 * uif_was_pending : the update flag was set when the ISR started.
 * A capture value >= 0x80000000 together with a pending overflow means the
 * capture happened just BEFORE the wrap, so it belongs to the previous epoch. */
uint64_t fm_ts_extend(uint32_t hi_after, uint32_t ccr, int uif_was_pending)
{
    uint32_t h = hi_after;
    if (uif_was_pending && ccr >= 0x80000000u) h = hi_after - 1u;
    return ((uint64_t)h << 32) | ccr;
}

/* Same idea for "what time is it now" (called with interrupts masked). */
uint64_t fm_now_extend(uint32_t hi, uint32_t cnt, int uif_pending)
{
    if (uif_pending && cnt < 0x80000000u) hi++;
    return ((uint64_t)hi << 32) | cnt;
}

/* ------------------------------------------------------- measurement engine */
void fm_init(fm_state_t *s, fm_view_t *v)
{
    memset((void *)s, 0, sizeof(*s));
    memset(v, 0, sizeof(*v));
    s->mode = FM_MODE_CAPTURE;
    v->status = FM_NO_SIGNAL;
    v->cal_ppm = FM_CAL_PPM_DEFAULT;
    v->cal_set = (FM_CAL_PPM_DEFAULT != 0);
}

void fm_reset_capture(fm_state_t *s)
{
    s->cap_edges = 0;
    s->cap_first = 0;
}

/* Called from the TIM5 capture interrupt for every rising edge.
 * A window starts on an edge and ends on the first edge that is at least
 * 100 ms later; that edge also starts the next window (no edge is lost). */
void fm_on_capture(fm_state_t *s, uint64_t ts)
{
    if (s->cap_edges == 0) {
        s->cap_first = ts;
        s->cap_edges = 1;
    } else {
        uint32_t e = s->cap_edges + 1;
        uint64_t dt = ts - s->cap_first;
        if (dt >= FM_CAP_WIN_TICKS || e > FM_CAP_MAX_EDGES) {
            s->pub_edges = e - 1;
            s->pub_ticks = dt;
            s->pub_seq++;
            s->cap_first = ts;
            s->cap_edges = 1;
        } else {
            s->cap_edges = e;
        }
    }
    s->cap_last = ts;
}

/* Sliding-window helpers.  hist[] is a ring of TIM2->CNT values taken at gate
 * boundaries; a window of w gates is  newest - hist[w boundaries back].        */
#define RING (FM_WIN_GATES + 1u)

static void hist_restart(fm_state_t *s, uint32_t base)
{
    s->hist[0] = base;
    s->hist_pos = 1;
    s->hist_cnt = 1;
    s->win_n = 0;
    s->win_w = 0;
}

/* Called from the TIM3 interrupt every 100 ms with the free-running TIM2
 * count (sampled first thing in the ISR).  Returns what the hardware layer
 * must do with the capture interrupt.
 *
 * COUNT mode result: N = edges in the last w gates (w = 1..10, grows by one
 * per gate).  If a gate differs from the running average by more than 5 %
 * (+2 counts) the frequency has changed: the window restarts from this gate,
 * so an old frequency is never mixed into a new one.                          */
fm_action_t fm_on_gate(fm_state_t *s, uint32_t cnt_now)
{
    uint32_t d = cnt_now - s->cnt_prev;          /* modulo 2^32 is exact */
    s->cnt_prev = cnt_now;
    if (s->settle) { s->settle--; hist_restart(s, cnt_now); return FM_ACT_NONE; }

    uint64_t f_est = (uint64_t)d * (1000u / FM_GATE_MS);   /* Hz */
    fm_action_t act = FM_ACT_NONE;
    int restart = 0;

    if (s->mode == FM_MODE_CAPTURE) {
        s->gate_count = d;  s->gate_win = 1;  s->gate_seq++;
        if (f_est >= FM_F_UP_HZ) {
            s->mode = FM_MODE_COUNT;
            act = FM_ACT_CAP_OFF;                 /* stop the interrupt storm */
            restart = 1;
        } else {
            return FM_ACT_NONE;
        }
    } else {                                      /* COUNT */
        if (f_est < FM_F_DOWN_HZ) {
            s->gate_count = d;  s->gate_win = 1;  s->gate_seq++;
            s->mode = FM_MODE_CAPTURE;
            fm_reset_capture(s);
            s->hist_cnt = 0;  s->win_n = 0;  s->win_w = 0;
            return FM_ACT_CAP_ON;
        }
        if (s->win_w > 0 && s->hist_cnt > 0) {
            uint32_t avg  = s->win_n / s->win_w;
            uint32_t diff = (d > avg) ? (d - avg) : (avg - d);
            if (diff > avg / 20u + 2u) restart = 1;
        } else {
            restart = 1;
        }
    }

    if (restart) hist_restart(s, cnt_now - d);

    uint32_t stored = s->hist_cnt;                /* boundaries already stored (>=1) */
    uint32_t w = (stored > FM_WIN_GATES) ? FM_WIN_GATES : stored;
    uint32_t oldest = s->hist[(s->hist_pos + RING - w) % RING];
    uint32_t n = cnt_now - oldest;

    s->hist[s->hist_pos] = cnt_now;
    s->hist_pos = (s->hist_pos + 1u) % RING;
    if (stored < RING) s->hist_cnt = stored + 1u;

    s->win_n = n;  s->win_w = w;
    s->gate_count = n;  s->gate_win = w;
    s->gate_seq++;
    return act;
}

void fm_snapshot(const fm_state_t *s, fm_snap_t *o)
{
    o->mode = s->mode;
    o->cap_edges = s->cap_edges;   o->cap_last = s->cap_last;
    o->pub_seq = s->pub_seq;       o->pub_edges = s->pub_edges;
    o->pub_ticks = s->pub_ticks;
    o->gate_count = s->gate_count; o->gate_seq = s->gate_seq;
    o->gate_win = s->gate_win;
    o->cap_overruns = s->cap_overruns;
}

/* Main-loop decision logic: what is the status, and what is the number?
 *
 * VALIDITY RULE (documented in the report):
 *   CAPTURE mode
 *     NO SIGNAL : no edge seen since start / since the last loss
 *     ARMED     : at least one edge seen, a period is not known yet
 *                 (waits up to 100 s for the second edge -> f_min = 0.01 Hz)
 *     VALID     : a window with >= 1 complete period has been measured
 *     back to NO SIGNAL when the time since the last edge exceeds
 *                 max( 4 x last period , 50 ms )      (or 100 s if unknown)
 *   COUNT mode
 *     VALID     : every 100 ms gate gave >= 2500 edges (the gate ISR leaves this
 *                 mode as soon as the rate falls below 25 kHz, e.g. signal lost)
 *   The ppm calibration (if any) is applied to every result; the number of
 *   justified digits uses the calibrated uncertainty when a calibration is set.
 */
void fm_evaluate(fm_view_t *v, const fm_snap_t *sn, uint64_t now)
{
    v->changed = 0;
    v->need_cap_reset = 0;

    if (sn->mode == FM_MODE_COUNT) {
        if (sn->gate_seq != v->last_gate_seq) {
            v->last_gate_seq = sn->gate_seq;
            v->path        = FM_MODE_COUNT;
            uint32_t w     = sn->gate_win ? sn->gate_win : 1u;
            v->q_raw       = fm_q_count(sn->gate_count, w * FM_GATE_MS);
            v->q_uhz       = v->cal_set ? fm_apply_cal(v->q_raw, v->cal_ppm) : v->q_raw;
            v->n_counts    = sn->gate_count;
            v->digits      = fm_sig_digits(sn->gate_count, v->cal_set ? FM_CAL_UNC_PPM : FM_CLK_PPM);
            v->status      = FM_VALID;
            v->have_period = 0;
            v->last_update = now;
            v->changed     = 1;
        }
        return;
    }

    /* ---- CAPTURE mode ---- */
    if (sn->pub_seq != v->last_pub_seq) {          /* a new window was closed */
        v->last_pub_seq = sn->pub_seq;
        if (sn->pub_edges > 0 && sn->pub_ticks > 0) {
            v->path        = FM_MODE_CAPTURE;
            v->q_raw       = fm_q_capture(sn->pub_edges, sn->pub_ticks);
            v->q_uhz       = v->cal_set ? fm_apply_cal(v->q_raw, v->cal_ppm) : v->q_raw;
            v->n_counts    = sn->pub_ticks;
            v->digits      = fm_sig_digits(sn->pub_ticks, v->cal_set ? FM_CAL_UNC_PPM : FM_CLK_PPM);
            v->status      = FM_VALID;
            v->have_period = 1;
            v->period_ticks = sn->pub_ticks / sn->pub_edges;
            v->last_update = now;
            v->changed     = 1;
        }
    }

    fm_status_t before = v->status;
    if (sn->cap_edges == 0) {                      /* nothing seen at all   */
        v->status = FM_NO_SIGNAL;
        v->have_period = 0;
    } else {
        uint64_t since = (now >= sn->cap_last) ? (now - sn->cap_last) : 0;
        uint64_t lim;
        if (v->have_period) {
            lim = (uint64_t)FM_LOST_PERIODS * v->period_ticks;
            if (lim < FM_MIN_LOST_TICKS) lim = FM_MIN_LOST_TICKS;
        } else {
            lim = FM_START_MAX_TICKS;
        }
        if (since > lim) {                         /* signal has disappeared */
            v->status = FM_NO_SIGNAL;
            v->have_period = 0;
            v->need_cap_reset = 1;
        } else if (!v->have_period) {
            v->status = FM_ARMED;
        }
    }
    if (v->status != before) v->changed = 1;
}

/* Calibrate the oscillator against a known reference frequency that is being
 * measured right now (the last VALID reading is used).
 *   0  ok
 *  -1  no valid reading
 *  -2  reading too coarse (1/N > 5 ppm): use a lower reference, e.g. 1 kHz
 *  -3  reference more than 1000 ppm away from the reading: wrong frequency typed */
int fm_calibrate(fm_view_t *v, uint64_t f_ref_uhz)
{
    if (v->status != FM_VALID || v->q_raw == 0) return -1;
    if (v->n_counts < 200000u) return -2;
    int ok;
    int32_t ppm = fm_cal_compute(v->q_raw, f_ref_uhz, &ok);
    if (!ok) return -3;
    v->cal_ppm = ppm;
    v->cal_set = 1;
    v->q_uhz   = fm_apply_cal(v->q_raw, ppm);
    v->digits  = fm_sig_digits(v->n_counts, FM_CAL_UNC_PPM);
    v->changed = 1;
    return 0;
}

void fm_cal_clear(fm_view_t *v)
{
    v->cal_ppm = 0;
    v->cal_set = 0;
    if (v->status == FM_VALID) {
        v->q_uhz  = v->q_raw;
        v->digits = fm_sig_digits(v->n_counts, FM_CLK_PPM);
        v->changed = 1;
    }
}
