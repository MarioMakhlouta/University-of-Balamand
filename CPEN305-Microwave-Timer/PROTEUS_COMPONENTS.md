# Proteus Simulation Components List

## Main Components

| Component | Proteus Library Name | Search Term | Notes |
|-----------|---------------------|-------------|-------|
| **Microcontroller** | PIC18F45K22 | PIC18F45K22 | Main controller |
| **7-Segment Display** | 7SEG-MPX2-CA | 7SEG-MPX2-CA | 2-digit Common Anode multiplexed |
| **GLCD** | LM12864L | LM12864L or KS0108 | 128x64 Graphics LCD |
| **LED** | LED-RED (or LED-GREEN, LED-YELLOW) | LED | Any color |
| **Servo Motor** | MOTOR-SERVO | SERVO | Standard servo motor |
| **Push Button** | BUTTON | BUTTON | Momentary push button |
| **Potentiometer** | POT-HG | POT or POTENTIOMETER | 10 kΩ |
| **Buzzer** | BUZZER | BUZZER | Piezo buzzer |

## Supporting Components

| Component | Proteus Library Name | Search Term | Value/Type |
|-----------|---------------------|-------------|------------|
| **Crystal Oscillator** | CRYSTAL | CRYSTAL | 8 MHz (or 4 MHz) |
| **Capacitor (Crystal)** | CAP | CAP | 22pF (2x) |
| **Capacitor (Decoupling)** | CAP | CAP | 100nF |
| **Resistor (LED)** | RES | RES | 330Ω |
| **Resistor (7-Segment)** | RES | RES | 220Ω (8x) |
| **Resistor (Pull-up)** | RES | RES | 10kΩ |
| **Resistor (Digit Select)** | RES | RES | 1kΩ (2x, if using transistors) |
| **NPN Transistor (Optional)** | 2N2222 | 2N2222 | For digit selection if needed |
| **Power Supply** | POWER | POWER or VCC | +5V |
| **Ground** | GROUND | GROUND | GND |

## Detailed Proteus Component Names

### 1. Microcontroller
- **Name in Proteus**: `PIC18F45K22`
- **Category**: Microprocessors → PIC18 Family
- **Package**: DIP40

### 2. 7-Segment Display (2-Digit Common Anode)
- **Name in Proteus**: `7SEG-MPX2-CA`
- **Category**: Optoelectronics → 7-Segment Displays
- **Alternative**: `7SEG-MPX2-CC` (Common Cathode - would need code changes)
- **Note**: Make sure it's Common Anode (CA)

### 3. Graphics LCD
- **Name in Proteus**: `LM12864L`
- **Category**: Optoelectronics → LCDs
- **Alternative search**: `KS0108` (controller name)
- **Note**: 128x64 pixels, KS0108 controller

### 4. LED
- **Name in Proteus**: `LED-RED`, `LED-GREEN`, `LED-YELLOW`, or `LED`
- **Category**: Optoelectronics → LEDs
- **Any color works for simulation**

### 5. Servo Motor
- **Name in Proteus**: `MOTOR-SERVO`
- **Category**: Electromechanical → Motors
- **Alternative**: `SERVO`

### 6. Push Button
- **Name in Proteus**: `BUTTON`
- **Category**: Switches & Relays → Switches
- **Type**: Momentary push button

### 7. Potentiometer
- **Name in Proteus**: `POT-HG` (High Grade) or `POT-LIN` (Linear)
- **Category**: Resistors → Variable Resistors
- **Value**: 10kΩ
- **Alternative**: `POTENTIOMETER`

### 8. Buzzer
- **Name in Proteus**: `BUZZER`
- **Category**: Speakers & Sounders
- **Type**: Piezo buzzer

### 9. Crystal Oscillator
- **Name in Proteus**: `CRYSTAL`
- **Category**: Miscellaneous
- **Frequency**: 8 MHz (or 4 MHz)

### 10. Capacitors
- **Name in Proteus**: `CAP`
- **Category**: Capacitors
- **Values needed**:
  - 2x 22pF (for crystal)
  - 1x 100nF (decoupling)

### 11. Resistors
- **Name in Proteus**: `RES`
- **Category**: Resistors
- **Values needed**:
  - 1x 330Ω (LED current limiting)
  - 8x 220Ω (7-segment segments)
  - 1x 10kΩ (button pull-up)
  - 2x 1kΩ (transistor base, if using transistors for digit selection)

### 12. Transistor (Optional)
- **Name in Proteus**: `2N2222` or `NPN`
- **Category**: Transistors → Bipolar
- **Only needed if 7-segment display requires transistor drive**

### 13. Power and Ground
- **VCC/5V**: `POWER` or `VCC` (set to 5V)
- **Ground**: `GROUND` or `GND`

## Proteus Connection Guide

### PIC18F45K22 Connections:

**PORTA:**
- RA0 → Potentiometer wiper (through voltage divider)
- RA1 → Start button (with 10kΩ pull-up to 5V)
- RA2 → Servo signal wire
- RA3 → LED anode (through 330Ω resistor)

**PORTB:**
- RB0 → GLCD CS1
- RB1 → GLCD CS2
- RB2 → GLCD RS
- RB3 → GLCD R/W
- RB4 → GLCD E
- RB5 → GLCD RST

**PORTC:**
- RC0 → Digit1 (ones) select
- RC1 → Digit2 (tens) select

**PORTD:**
- RD0-RD7 → GLCD Data Bus (D0-D7)
- Also: 7-segment segments (a, b, c, d, e, f, g, h)

**PORTE:**
- RE1 → Buzzer

**Power:**
- VDD → 5V
- VSS → GND
- MCLR → 5V (through 10kΩ pull-up)

**Oscillator:**
- OSC1 → Crystal (one end)
- OSC2 → Crystal (other end)
- 22pF caps from OSC1 and OSC2 to GND

## Important Notes for Proteus:

1. **7-Segment Display**: 
   - Use `7SEG-MPX2-CA` (Common Anode)
   - Connect segments to PORTD
   - Connect digit selects to RC0 and RC1

2. **GLCD Library**:
   - Proteus may have `LM12864L` or `KS0108`
   - Both should work, but check pin connections match

3. **Servo Motor**:
   - In Proteus, servo may need specific configuration
   - Check servo properties for signal requirements

4. **Potentiometer**:
   - Set value to 10kΩ in properties
   - Connect as voltage divider: one end to 5V, other to GND, wiper to RA0

5. **Power Supply**:
   - Use `POWER` component and set to 5V
   - Or use `VCC` terminal

6. **Crystal**:
   - Set frequency to 8 MHz (or 4 MHz) in properties
   - Add 22pF capacitors to ground

## Proteus Simulation Setup Steps:

1. **Add Components**:
   - Search and place all components listed above

2. **Configure PIC18F45K22**:
   - Right-click → Edit Properties
   - Set Program File to your compiled .hex file
   - Set Clock Frequency to match crystal (8 MHz)

3. **Wire Connections**:
   - Follow the connection guide above
   - Ensure all power and ground connections

4. **Set Component Values**:
   - Double-click each component to set values
   - Resistors: set resistance values
   - Capacitors: set capacitance values
   - Potentiometer: set to 10kΩ

5. **Run Simulation**:
   - Click Play button
   - Adjust potentiometer to see time change
   - Press button to start countdown
   - Observe displays and outputs

## Troubleshooting in Proteus:

### Common Errors:

1. **"PROGRAM property not specified" Error:**
   - **Problem**: One or more PIC microcontrollers don't have a HEX file assigned
   - **Solution**: 
     - Right-click on the PIC component (U1, U2, etc.)
     - Select "Edit Properties"
     - In the "Program File" field, browse and select your compiled .hex file
     - Path should be: `Project.X\dist\default\production\Project.X.production.hex`
     - Click OK
   - **Note**: If you have multiple PICs and only need one, remove the extra ones

2. **Display not working**: Check if Common Anode vs Common Cathode matches code
3. **GLCD not showing**: Verify KS0108 controller library is available
4. **Servo not moving**: Check PWM signal on RA2
5. **ADC not reading**: Verify potentiometer voltage divider connection
6. **Interrupts not working**: Check Timer0 configuration in PIC properties

### Fixing "PROGRAM property not specified":

**Steps:**
1. In Proteus schematic, right-click on PIC18F45K22 component (U2 in your case)
2. Select "Edit Properties" or double-click the component
3. Find the "Program File" field
4. Click the folder icon to browse
5. Navigate to: `Project.X\dist\default\production\`
6. Select `Project.X.production.hex`
7. Set "Clock Frequency" to 8000000 (8 MHz) or 4000000 (4 MHz) depending on your crystal
8. Click OK
9. Run simulation again

**Alternative**: If you only need one PIC, delete U2 from the schematic.

