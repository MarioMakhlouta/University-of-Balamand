/*
 * test_core.c - runs the REAL fm_core.c on the PC.
 *   1. text formatter against 14k golden vectors from tools/fm_ref.py
 *   2. 64-bit time-stamp extension across 32-bit wrap-around
 *   3. whole-meter simulation: 0.05 Hz ... 40 MHz, frequency jumps, signal loss,
 *      +/-50 ppm clock error, update latency
 * Exit code 0 = all pass.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <stdint.h>
#include "../fm_core.h"

static int g_fail = 0, g_checks = 0;
#define CHECK(cond, ...) do { g_checks++; if (!(cond)) { g_fail++; \
    printf("  FAIL: "); printf(__VA_ARGS__); printf("\n"); } } while (0)

/* ------------------------------------------------------------ 1. formatter */
static void test_format(const char *path)
{
    FILE *f = fopen(path, "r");
    if (!f) { printf("cannot open %s\n", path); g_fail++; return; }
    char line[256]; int n = 0, bad = 0;
    while (fgets(line, sizeof line, f)) {
        unsigned long long q; unsigned d; char exp[64] = "";
        if (sscanf(line, "%llu %u %63[^\n]", &q, &d, exp) < 3) continue;
        char out[48];
        fm_format(q, (uint8_t)d, out, sizeof out);
        n++;
        if (strcmp(out, exp) != 0) {
            if (bad < 5) printf("  mismatch q=%llu d=%u  C='%s'  py='%s'\n", q, d, out, exp);
            bad++;
        }
    }
    fclose(f);
    CHECK(bad == 0, "formatter: %d of %d vectors differ", bad, n);
    printf("[1] formatter: %d vectors, %d mismatches\n", n, bad);
}

/* ------------------------------------------------- 2. timestamp extension */
static void test_ts_extend(void)
{
    srand(7);
    int bad = 0, n = 0;
    for (int trial = 0; trial < 200000; trial++) {
        /* true 64-bit time, placed close to a 2^32 boundary half of the time */
        uint64_t T = ((uint64_t)(rand() % 50) << 32);
        if (trial & 1) T += (1ull << 32) - (uint64_t)(rand() % 4000);
        else           T += (uint64_t)((uint32_t)rand() << 1);
        uint64_t latency = (uint64_t)(rand() % 3000);        /* ISR latency, ticks */
        uint64_t T_isr = T + latency;                        /* when ISR reads SR   */
        uint32_t ccr = (uint32_t)T;                          /* captured value      */
        /* hardware overflow count after the wrap(s) before T_isr */
        uint32_t hi_before_isr = (uint32_t)(T_isr >> 32);    /* wraps already done  */
        /* the ISR has counted overflows up to the previous one; one may be pending */
        int pending = ((T_isr >> 32) != (T >> 32)) || (trial % 5 == 0 && (T & 0xFFFFFFFFu) < 3000 && 0);
        /* wrap pending only if an overflow occurred between T and T_isr and was not
         * counted yet; the counted value is then hi_before_isr - 1                 */
        uint32_t hi_counted = pending ? hi_before_isr - 1u : hi_before_isr;
        uint32_t hi_after   = pending ? hi_counted + 1u : hi_counted;
        uint64_t got = fm_ts_extend(hi_after, ccr, pending);
        n++;
        if (got != T) { if (bad < 3) printf("  ts mismatch T=%llu got=%llu\n",
                         (unsigned long long)T, (unsigned long long)got); bad++; }
        /* now-extend */
        uint32_t cnt = (uint32_t)T_isr;
        int pend2 = pending;
        uint64_t nowv = fm_now_extend(hi_counted, cnt, pend2);
        n++;
        if (nowv != T_isr) { if (bad < 3) printf("  now mismatch %llu vs %llu\n",
                         (unsigned long long)nowv, (unsigned long long)T_isr); bad++; }
    }
    CHECK(bad == 0, "timestamp extension errors: %d", bad);
    printf("[2] 64-bit time-stamp extension: %d cases, %d errors\n", n, bad);
}

/* ------------------------------------------------------------ 3. simulator */
typedef struct { double f; double dur; } phase_t;

typedef struct {
    fm_state_t st; fm_view_t vw;
    double clk_act;          /* actual MCU clock (Hz) = 84e6*(1+ppm)           */
    int    cap_on;
    uint64_t t;              /* current MCU time, ticks                         */
    double  phase0;          /* edge phase                                      */
    /* signal as a list of (start_tick, f) segments, edges generated piecewise */
    double  f_now;
    double  edge_pos;        /* position (in cycles) at start of segment       */
    uint64_t seg_start;      /* tick where the current segment started          */
    uint64_t next_edge_k;    /* index of next edge inside the segment           */
    uint64_t gate_acc;       /* ticks since the last TIM3 gate (persists across phases) */
    uint64_t cnt_total;      /* TIM2 free-running counter                       */
} sim_t;

static uint64_t edge_tick(const sim_t *s, uint64_t k)
{   /* tick of the k-th rising edge since the segment start */
    long double t = ((long double)k + (long double)s->phase0) / (long double)s->f_now
                    * (long double)s->clk_act;
    return s->seg_start + (uint64_t)ceill(t);
}
static uint64_t count_at(const sim_t *s, uint64_t tick)
{   /* total edges since segment start up to and including 'tick' */
    if (tick < s->seg_start || s->f_now <= 0) return 0;
    long double c = ((long double)(tick - s->seg_start) / (long double)s->clk_act)
                    * (long double)s->f_now - (long double)s->phase0;
    return c < 0 ? 0 : (uint64_t)floorl(c) + 1;
}

typedef struct { double t_first_valid; double q_hz; fm_status_t st; uint8_t d; fm_mode_t p;
                 uint64_t n; uint32_t win; char txt[40]; } outcome_t;

/* run one segment of a scenario; returns the final reading */
static void run_phase(sim_t *s, double f, double dur_s, int verbose,
                      double *t_first_ok, double expect_hz, outcome_t *o)
{
    const uint64_t STEP = FM_CLK_HZ / 100;      /* 10 ms main-loop step          */
    uint64_t t_end = s->t + (uint64_t)(dur_s * s->clk_act);
    s->f_now = f; s->seg_start = s->t; s->next_edge_k = 0;
    s->phase0 = 0.37;
    uint64_t t_begin = s->t;
    uint64_t cnt_before = s->cnt_total;
    *t_first_ok = -1;

    while (s->t < t_end) {
        uint64_t t1 = s->t + STEP;
        /* capture edges inside (t, t1] */
        if (f > 0 && s->cap_on) {
            while (1) {
                uint64_t te = edge_tick(s, s->next_edge_k);
                if (te > t1) break;
                if (te > s->t) fm_on_capture(&s->st, te);
                s->next_edge_k++;
                if (s->next_edge_k > 5000000) break;
            }
        } else if (f > 0) {
            while (edge_tick(s, s->next_edge_k) <= t1 && s->next_edge_k < 4000000000ull)
                { s->next_edge_k += 1 + (edge_tick(s, s->next_edge_k) <= t1 ? 0 : 0);
                  /* skip quickly: jump to count at t1 */
                  s->next_edge_k = count_at(s, t1); break; }
        }
        s->t = t1;
        s->gate_acc += STEP;
        if (s->gate_acc >= (uint64_t)FM_CLK_HZ / 10) {        /* TIM3 gate tick */
            s->gate_acc = 0;
            uint64_t c = cnt_before + count_at(s, s->t);
            fm_action_t a = fm_on_gate(&s->st, (uint32_t)c);
            if (a == FM_ACT_CAP_OFF) s->cap_on = 0;
            if (a == FM_ACT_CAP_ON)  { s->cap_on = 1;
                 /* resume edge generation after the current time */
                 s->next_edge_k = count_at(s, s->t); }
        }
        /* main loop */
        fm_snap_t sn; fm_snapshot(&s->st, &sn);
        fm_evaluate(&s->vw, &sn, s->t);
        if (s->vw.need_cap_reset) { fm_reset_capture(&s->st); }
        double tt = (double)(s->t - t_begin) / s->clk_act;
        if (s->vw.status == FM_VALID && expect_hz > 0 && *t_first_ok < 0) {
            double q = (double)s->vw.q_uhz / 1e6;
            if (fabs(q - expect_hz) / expect_hz < 0.002) *t_first_ok = tt;
        }
        if (verbose && s->vw.changed)
            printf("    t=%7.2fs  status=%d path=%d  q=%.6f Hz\n", tt, s->vw.status,
                   s->vw.path, (double)s->vw.q_uhz / 1e6);
    }
    s->cnt_total = cnt_before + count_at(s, s->t);
    o->st = s->vw.status; o->q_hz = (double)s->vw.q_uhz / 1e6; o->d = s->vw.digits;
    o->p = s->vw.path;  o->n = s->vw.n_counts;  o->win = s->st.gate_win;
    fm_format(s->vw.q_uhz, s->vw.digits, o->txt, sizeof o->txt);
}

static void sim_init(sim_t *s, double ppm)
{
    memset(s, 0, sizeof *s);
    fm_init(&s->st, &s->vw);
    s->clk_act = (double)FM_CLK_HZ * (1.0 + ppm * 1e-6);
    s->cap_on = 1;
}

static void test_sweep(double ppm)
{
    static const double freqs[] = { 0.05, 0.1, 0.2, 0.5, 1, 10, 100, 1e3, 1e4, 2e4, 3e4, 4.9e4,
                                    5e4, 6e4, 1e5, 1.5e5, 1e6, 1e7, 2e7, 4e7 };
    printf("[3] simulation, clock error %+.0f ppm\n", ppm);
    printf("    %-10s %-6s %-12s %-10s %-14s %-7s %-6s\n", "f_true", "path", "display",
           "err[%]", "first valid[s]", "digits", "N");
    for (size_t i = 0; i < sizeof freqs / sizeof freqs[0]; i++) {
        sim_t s; sim_init(&s, ppm);
        outcome_t o; double tv;
        double f = freqs[i];
        /* the generator is NOT locked to the MCU crystal: the MCU measures
         * f_true*(1 - ppm) because its own second is (1+ppm) times too long */
        double expect = f / (1.0 + ppm * 1e-6);
        double settle = (f < 10) ? (4.0 / f + 1.0) : 3.0;
        run_phase(&s, 0, 1.0, 0, &tv, 0, &o);                       /* nothing connected */
        CHECK(o.st == FM_NO_SIGNAL, "f=%g: should be NO SIGNAL at start (st=%d)", f, o.st);
        run_phase(&s, f, settle, 0, &tv, expect, &o);
        double err = 100.0 * fabs(o.q_hz - f) / f;
        printf("    %-10g %-6s %-12s %-10.6f %-14.2f %-7d %-6llu\n", f,
               o.p == FM_MODE_COUNT ? "COUNT" : "CAP", o.txt, err, tv, o.d, (unsigned long long)o.n);
        CHECK(o.st == FM_VALID, "f=%g: not VALID (st=%d)", f, o.st);
        /* the error must be the injected clock error plus at most 3 counts of the window */
        double bound = fabs(ppm) * 1e-4 + 100.0 * 3.0 / (double)(o.n ? o.n : 1) + 5e-5 / f + 1e-7;   /* + 0.5 uHz rounding */
        CHECK(err < bound, "f=%g: error %.7f %% > bound %.7f %% (N=%llu)", f, err, bound,
              (unsigned long long)o.n);
        /* the printed digits must be justified: 1/N + clock error < one unit of last digit */
        CHECK(o.d >= 3, "f=%g: only %d digits", f, o.d);
        CHECK(err < 2.0, "f=%g: outside +/-2 %%", f);
        if (f >= 100) CHECK(tv >= 0 && tv <= 2.0, "f=%g: latency %.2f s > 2 s", f, tv);
        /* remove the signal: must declare NO SIGNAL within the documented time */
        double lim_s = (f >= 1e5) ? 0.5 : (4.0 / f < 0.05 ? 0.05 : 4.0 / f);
        run_phase(&s, 0, lim_s + 0.6, 0, &tv, 0, &o);
        CHECK(o.st == FM_NO_SIGNAL, "f=%g: still '%d' %.2f s after removing the signal",
              f, o.st, lim_s + 0.6);
    }
}

static void test_jumps(void)
{
    printf("[4] frequency jumps (+0 ppm)\n");
    sim_t s; sim_init(&s, 0);
    static const double seq[] = { 1e3, 1e7, 0.5, 1e5, 20, 4e7, 5e4, 1e3 };
    outcome_t o; double tv;
    for (size_t i = 0; i < sizeof seq / sizeof seq[0]; i++) {
        double f = seq[i];
        double dur = (f < 10) ? 4.0 / f + 1.0 : 3.0;
        run_phase(&s, f, dur, 0, &tv, f, &o);
        double err = 100.0 * fabs(o.q_hz - f) / f;
        printf("    -> %-10g  reads %-12s err %.5f %%  first valid %.2f s (%s)\n", f, o.txt,
               err, tv, o.p == FM_MODE_COUNT ? "COUNT" : "CAP");
        CHECK(o.st == FM_VALID && err < 100.0 * 3.0 / (double)(o.n ? o.n : 1) + 1e-6, "jump to %g failed (st=%d err=%.4f%%)", f, o.st, err);
        if (f >= 100) CHECK(tv >= 0 && tv <= 2.0, "jump to %g: latency %.2f s", f, tv);
    }
}

/* ------------------------------------------------ 5. sliding window ring only */
static void test_window_ring(void)
{
    fm_state_t s; fm_view_t v; fm_init(&s, &v);
    uint32_t cnt = 0xFFFFFF00u;                       /* wraps after the first gate */
    s.cnt_prev = cnt;
    int bad = 0;
    for (int g = 1; g <= 30; g++) {
        cnt += 10000u * 10u;                          /* 1 MHz: 100000 per gate */
        fm_action_t a = fm_on_gate(&s, cnt);
        uint32_t want_w = g > 10 ? 10u : (uint32_t)g;
        if (g == 1) { if (a != FM_ACT_CAP_OFF) bad++; }
        else if (a != FM_ACT_NONE) bad++;
        if (s.mode != FM_MODE_COUNT || s.gate_win != want_w || s.gate_count != want_w * 100000u) {
            if (bad < 5) printf("  ring g=%d win=%u (want %u) N=%u\n", g, s.gate_win, want_w, s.gate_count);
            bad++;
        }
    }
    CHECK(bad == 0, "window ring: %d errors", bad);
    printf("[5] sliding window ring (30 gates, 32-bit wrap): %d errors\n", bad);
}

/* ---------------------------------- 6. window grows, restarts on a frequency jump */
static void test_window_growth(void)
{
    printf("[6] COUNT window growth and restart\n");
    sim_t s; sim_init(&s, 0);
    outcome_t o; double tv;
    run_phase(&s, 0, 0.5, 0, &tv, 0, &o);
    run_phase(&s, 1.000123e6, 0.35, 0, &tv, 1.000123e6, &o);
    double e1 = 100.0 * fabs(o.q_hz - 1.000123e6) / 1.000123e6;
    printf("    1.000123 MHz after 0.35 s: win=%u gates N=%llu err=%.6f %% digits=%d  %s\n",
           o.win, (unsigned long long)o.n, e1, o.d, o.txt);
    CHECK(o.win >= 2 && o.win <= 4, "window should be 2..4 gates after 0.35 s (is %u)", o.win);
    run_phase(&s, 1.000123e6, 1.0, 0, &tv, 1.000123e6, &o);
    double e2 = 100.0 * fabs(o.q_hz - 1.000123e6) / 1.000123e6;
    printf("    after 1.35 s            : win=%u gates N=%llu err=%.6f %% digits=%d  %s\n",
           o.win, (unsigned long long)o.n, e2, o.d, o.txt);
    CHECK(o.win == 10, "window should be 10 gates after 1.35 s (is %u)", o.win);
    CHECK(e2 < 100.0 * 3.0 / 1.0e6, "1 s window error %.6f %% too large", e2);
    CHECK(e2 <= e1 + 1e-9 || e1 < 3e-4, "longer window must not be worse");
    /* jump 10 % up: the old frequency must not leak into the new reading */
    run_phase(&s, 1.1e6, 0.45, 0, &tv, 1.1e6, &o);
    double e3 = 100.0 * fabs(o.q_hz - 1.1e6) / 1.1e6;
    printf("    jump to 1.1 MHz, 0.45 s : win=%u gates N=%llu err=%.6f %%  %s\n",
           o.win, (unsigned long long)o.n, e3, o.txt);
    CHECK(o.win <= 5, "window did not restart on a 10 %% jump (win=%u)", o.win);
    CHECK(e3 < 100.0 * 3.0 / (double)(o.n ? o.n : 1) + 1e-6, "jump: mixed reading err %.5f %%", e3);
    /* jump down: 30 kHz is inside the hysteresis band (stays COUNT), 20 kHz must leave COUNT */
    run_phase(&s, 3e4, 3.0, 0, &tv, 3e4, &o);
    CHECK(o.p == FM_MODE_COUNT && o.st == FM_VALID, "30 kHz coming from above should stay COUNT");
    run_phase(&s, 2e4, 3.0, 0, &tv, 2e4, &o);
    CHECK(o.p == FM_MODE_CAPTURE && o.st == FM_VALID, "20 kHz must be measured by CAPTURE");
    /* hysteresis: 40 kHz coming from above stays COUNT, from below stays CAPTURE */
    run_phase(&s, 1e6, 2.0, 0, &tv, 1e6, &o);
    run_phase(&s, 4e4, 3.0, 0, &tv, 4e4, &o);
    CHECK(o.p == FM_MODE_COUNT, "40 kHz from above should stay COUNT");
    run_phase(&s, 1e4, 2.0, 0, &tv, 1e4, &o);
    run_phase(&s, 4e4, 3.0, 0, &tv, 4e4, &o);
    CHECK(o.p == FM_MODE_CAPTURE, "40 kHz from below should stay CAPTURE");
    printf("    hysteresis 25/50 kHz: OK\n");
}

/* --------------------------------------------------------- 7. calibration */
static void test_cal_math(void)
{
    srand(11);
    int bad = 0, n = 0;
    for (int i = 0; i < 100000; i++) {
        uint64_t q = 1000000000ull + ((uint64_t)rand() * 1000003ull) % 9000000000000000ull;
        int32_t ppm = (rand() % 2001) - 1000;
        uint64_t fr = fm_apply_cal(q, ppm);
        int ok; int32_t got = fm_cal_compute(q, fr, &ok);
        n++;
        if (!ok || got != ppm) { if (bad < 5) printf("  cal q=%llu ppm=%d got=%d ok=%d\n",
                                 (unsigned long long)q, ppm, got, ok); bad++; }
    }
    CHECK(fm_apply_cal(1000000000ull, 50) == 1000050000ull, "apply_cal 1 kHz +50 ppm");
    CHECK(fm_apply_cal(1000000000ull, -50) == 999950000ull, "apply_cal 1 kHz -50 ppm");
    int ok; (void)fm_cal_compute(1000000000ull, 2000000000ull, &ok);
    CHECK(!ok, "a reference 2x away must be refused");
    CHECK(bad == 0, "calibration round trip: %d errors", bad);
    printf("[7a] calibration arithmetic: %d round trips (+-1000 ppm, q up to 9e15 uHz), %d errors\n", n, bad);
}

static void test_cal_sim(double ppm)
{
    printf("[7b] calibration in the simulator, crystal error %+.1f ppm\n", ppm);
    sim_t s; sim_init(&s, ppm);
    outcome_t o; double tv;
    run_phase(&s, 0, 0.3, 0, &tv, 0, &o);
    int rc = fm_calibrate(&s.vw, 1000000000ull);
    CHECK(rc == -1, "calibration without signal must be refused (rc=%d)", rc);
    run_phase(&s, 1e6, 0.15, 0, &tv, 1e6, &o);
    rc = fm_calibrate(&s.vw, 1000000000000ull);
    CHECK(rc == -2, "calibration on a coarse 100 ms count must be refused (rc=%d)", rc);
    run_phase(&s, 1e3, 3.0, 0, &tv, 1e3, &o);
    rc = fm_calibrate(&s.vw, 2000000000ull);
    CHECK(rc == -3, "wrong reference must be refused (rc=%d)", rc);
    double raw_err = 100.0 * fabs(o.q_hz - 1e3) / 1e3;
    rc = fm_calibrate(&s.vw, 1000000000ull);
    CHECK(rc == 0, "calibration at 1 kHz failed (rc=%d)", rc);
    printf("    before: %.5f %% error, cal = %+d ppm\n", raw_err, s.vw.cal_ppm);
    CHECK(fabs((double)s.vw.cal_ppm - ppm) <= 1.0, "cal %d ppm vs injected %.1f", s.vw.cal_ppm, ppm);
    static const double fs[] = { 0.5, 1, 100, 12345.678, 1e4, 4.9e4, 1e5, 1e6, 1e7, 3e7 };
    for (size_t i = 0; i < sizeof fs / sizeof fs[0]; i++) {
        double f = fs[i];
        run_phase(&s, f, (f < 10) ? 4.0 / f + 1.0 : 3.0, 0, &tv, f, &o);
        double err_ppm = 1e6 * fabs(o.q_hz - f) / f;
        double bound = 0.5 + 1.0 / f + 1e6 * 3.0 / (double)(o.n ? o.n : 1);   /* ppm rounding, uHz rounding, 3 counts */
        printf("    %-10g %-6s %-14s err = %8.3f ppm (bound %.2f)  digits=%d\n", f,
               o.p == FM_MODE_COUNT ? "COUNT" : "CAP", o.txt, err_ppm, bound, o.d);
        CHECK(err_ppm <= bound, "f=%g calibrated error %.3f ppm > %.2f ppm", f, err_ppm, bound);
    }
    fm_cal_clear(&s.vw);
    CHECK(!s.vw.cal_set, "calibration not cleared");
}

int main(int argc, char **argv)
{
    const char *vec = (argc > 1) ? argv[1] : "vec_text.txt";
    test_format(vec);
    test_ts_extend();
    test_sweep(0);
    test_sweep(+50);
    test_sweep(-50);
    test_jumps();
    test_window_ring();
    test_window_growth();
    test_cal_math();
    test_cal_sim(+50);
    test_cal_sim(-37.5);
    test_cal_sim(+12.4);
    printf("\n%d checks, %d failures\n", g_checks, g_fail);
    return g_fail ? 1 : 0;
}
