/*
 * fm_hw.h - STM32F401RE (NUCLEO-F401RE) hardware layer of the frequency meter.
 *
 *   Signal in  : PA0  (Arduino A0)  = TIM2_CH1 / TIM2_ETR  -> hardware edge COUNTER
 *   Jumper wire: PA0 <-> PA1 (A0 <-> A1)
 *                PA1  (Arduino A1)  = TIM5_CH2              -> time-stamp CAPTURE
 *   Gate       : TIM3, 100 ms
 *   Output     : USART2 (ST-LINK virtual COM port, 115200 8N1), LD2 (PA5)
 *
 * Use from main.c (after the normal CubeMX clock initialisation = 84 MHz):
 *      fm_app_init();
 *      while (1) { fm_app_loop(); }
 */
#ifndef FM_HW_H
#define FM_HW_H

#include <stdint.h>
#include "fm_core.h"

typedef enum { FM_SRC_TI1 = 0, FM_SRC_ETR = 1 } fm_src_t;

void     fm_app_init(void);
void     fm_app_loop(void);

/* low level (used by fm_app_*, exported for debugging / the report) */
void     fm_hw_set_source(fm_src_t src);
uint64_t fm_hw_now_ticks(void);           /* 64-bit TIM5 time, interrupt safe */

#endif
