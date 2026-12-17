# Wide-Range Frequency Meter — STM32 NUCLEO-F401RE (CPEN452)

**University of Balamand · BE Computer Engineering · Fall 2026**  
**Team:** Mario Makhlouta · Nancy Tannous · Joe Khalil  
**Instructor:** Dr. Rafic Ayoubi · Course: CPEN452 — Advanced Microcontroller Applications

## What it does

A bare-metal frequency meter on the STM32 NUCLEO-F401RE that measures signals from **0.011 Hz to 25 MHz** at **±2% accuracy**. No HAL library, no floating-point arithmetic — everything runs on integer micro-hertz math and direct register access.

## Hardware

- **MCU:** STM32F401RE (ARM Cortex-M4, 84 MHz)
- **Board:** NUCLEO-F401RE
- **Input:** signal applied to TIM5/CH1 (PA0) for CAPTURE mode, TIM2/CH1 (PA5) for COUNT mode
- **Output:** UART to serial terminal (115200 baud)

## Two measurement modes

| Mode | Range | Method |
|------|-------|--------|
| **CAPTURE** | 0.011 Hz – 25 kHz | Reciprocal period timing via TIM5 input capture |
| **COUNT** | 50 kHz – 25 MHz | Gated edge counting via TIM2, 100 ms gate from TIM3 |

Switching uses **hysteresis** at 25–50 kHz to prevent mode chatter.

## Key design choices

- **No HAL** — direct register access (RCC, TIM, USART, GPIO)
- **No floating-point** — all math in integer micro-hertz (µHz units) for deterministic timing
- **481 PC unit tests** — `fm_core.c/.h` (pure math, no hardware) tested on the host machine; 0 failures
- Firmware split: `fm_core` (math, portable) + `fm_hw` (hardware registers, MCU-only)

## Repository structure

```
├── Core/
│   ├── Src/
│   │   ├── main.c
│   │   ├── fm_core.c      # measurement math (portable, unit-tested)
│   │   └── fm_hw.c        # hardware register layer (STM32 only)
│   └── Inc/
│       ├── fm_core.h
│       └── fm_hw.h
├── tests/                 # 481 PC unit tests (CMake + Unity)
└── README.md
```

## Results

- Measured range: 0.011 Hz to 25 MHz
- Accuracy: ±2% across the full range
- Unit tests: 481 / 481 pass
