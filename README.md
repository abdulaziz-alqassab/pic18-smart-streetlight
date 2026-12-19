# Smart Streetlight Controller (PIC18F4580)

An automatic streetlight that turns a lamp on when it gets dark and off when it is bright, written in **PIC18 assembly** and simulated in **Proteus**.

## Features
- **Light sensing:** an LDR on RA0 is read with the PIC's 10-bit ADC and compared with an adjustable threshold
- **Automatic switching:** a relay on RB1 drives the lamp (ON in the dark, OFF in daylight)
- **Manual override:** a push button on RB0 forces the lamp ON, with priority over the sensor
- **Status display:** a 16x2 LCD driven in 4-bit mode shows `ON` or `OFF`

## How it works
```
LDR -> ADC (RA0) -> compare with threshold -> relay (RB1) -> lamp
                                          \-> LCD shows ON / OFF
Button (RB0) -> forces lamp ON
```

## Pin connections
| Signal | PIC18F4580 pin |
|---|---|
| LDR input | RA0 (pin 2) |
| Override button | RB0 (pin 33) |
| Relay output | RB1 (pin 34) |
| LCD RS / E | RC0 / RC1 (pins 15, 16) |
| LCD D4-D7 | RC4-RC7 (pins 23-26) |

## Files
- `main.asm`: the firmware (ADC setup, threshold logic, LCD driver, delays)
- `SmartStreetlight.pdsprj`: the Proteus 8 project with the circuit and firmware

## Run it
1. Open `SmartStreetlight.pdsprj` in Proteus 8.
2. Build the firmware, then run the simulation.
3. Change the LDR's light level or press the button to watch the lamp and LCD respond.

To change the sensitivity, edit `THRESHOLD_VAL` (0-255) in `main.asm`.

## Tools
PIC18F4580 · Assembly (MPASM) · Proteus 8

## Author
**Abdulaziz AlQassab** · [LinkedIn](https://www.linkedin.com/in/abdulaziz-alqassab-16963a32b)
