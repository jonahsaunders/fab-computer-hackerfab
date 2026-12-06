# Rev 1 board bring-up checklist

Start with the bare backplane. Once its rails and firmware respond, add one card at a time and use the section for that board. Each row pairs a bench test with the reading, response or observation that shows it worked.

[Download the fill-in text checklist](functional-acceptance-checklist.txt?raw=1) · [See the probe maps](README.md) · [Open the dashboard guide](dashboard.md)

## Pick your board

| Board | Where to connect | First checks |
| --- | --- | --- |
| Bare backplane | No cards. PC at backplane J7 after rail checks. | BP01–BP12. Use BP13–BP16 to check additional interfaces. |
| Motion controller | Motion in host J1. PC at powered motion J18 for direct tests, then host J7 for slot tests. | MC01–MC04 first. Continue with inputs and dummy-load outputs as your bench allows. |
| Encoder splitter | Motion in host J1, splitter in host J3. PC at host J7. | EN01 first. Add three independent sensors for the signal checks. |
| Pump / gauge / matcher USB | Pump/gauge in host J1. PC at host J7. | PG01–PG02 first. Add voltage, RS-485 and matcher fixtures for PG03–PG05. |
| Alicat | Alicat in host J2. PC at host J7. | AL01–AL02 first. Test the two serial ports separately at AL03–AL04. |

For a quick check of one PCB, open `Test-a-board.cmd` in the extracted kit and choose the PCB name. Only the backplane and motion controller need firmware. The splitter, pump/gauge and Alicat cards are tested through the programmed boards. The dashboard also shows results for other paths in the selected setup, so use the rows for the card you fitted.

## Before you start

1. Switch off and disconnect the 24 V supply, USB and any separately powered devices before inserting a card or changing fixture wiring. Verify discharge before measuring resistance. Leave motors, heater and vacuum pump unplugged. For sputtering-board tests use read-only fixtures, with RF inhibited and process gas isolated.
2. With backplane J7 nearest you, hold the card upright with its plug down. The face carrying the large components points away from you toward the FAB Backplane logo. Seat both ends evenly. J1 is nearest J7, J2 is in the middle and J3 is beside the logo.
3. Compare each new rail with the bare-host reading before connecting the PC or signals. If the supply stays in current limit, a rail is out of range, or a part heats unexpectedly, turn power off and investigate.
4. On Windows, extract the USB kit and open Board-test-dashboard.cmd. Choose the profile and COM port, tick only the fixtures you fitted, then click Run tests. The basic card-link checks run without Additional tests. The full nano suite needs the endstop, analog references and four encoders. The full sputter suite needs the gauge fixture, pump and both gas responders.
5. Record PASS, FAIL or UNTESTED for each check you attempt. Write the actual reading or saved report name. Leave a missing fixture marked UNTESTED. Reports folder opens the dashboard’s dated .txt files with local/UTC run times and per-check results. Add manual readings in the worksheet.

```text
Board name / ID _________________________   Revision _______________________
Host ID / slot __________________________   Fixture or cable ID ____________
Firmware image(s) _______________________   PC socket / COM port ___________
Started (date, time, UTC offset) __________  Finished ______________________
Dashboard .txt / scope capture filenames ___________________________________
```

## Backplane

Start with the bare backplane. Remove the PC cable, plug-in cards and loads. J4 is the 24 V input. For voltage readings, put the meter leads in COM and V/Ω, select DC volts and keep black on J4 pin 2. Connect small-pad grabbers with power removed.

[Bare-board meter and probe pictures](README.md) · [Current estimates](supply-current.md) · [PC flashing pictures](flash-and-test.md)

### First power

| Check | What to do | What you should see or record |
| --- | --- | --- |
| ☐ **BP01** Unpowered connections | Disconnect all sources, verify the rails have discharged in DC volts, then switch to ohms. Check J4.2 to J5.2/J6.2, check across F1, and record settled rail-to-ground resistance at the seven points below. | Returns and F1 read close to shorted-lead resistance. Investigate any unexplained near-short before powering the board. |
| ☐ **BP02** Input and idle current | With output off, set 24.0 V and a 0.10 A starting current limit. Connect + to J4.1 and return to J4.2. Enable output and read TP10 and the supply current. | TP10 is positive and close to 24 V. The supply settles in constant-voltage mode. About 15–40 mA is a bare-board estimate with USB unplugged. Record the actual mA. |
| ☐ **BP03** Protected input | Measure TP11 (or TP1). Compare it with TP10. | Close to TP10 at idle. Record both readings. |
| ☐ **BP04** 12 V output | Measure J5 pin 1. | 11.4–12.6 V. |
| ☐ **BP05** 5 V before the power selector | Measure C37 pad 1. | 4.75–5.25 V. |
| ☐ **BP06** 5 V after the selector | Measure TP9 and J6 pin 1. | 4.75–5.25 V at both points. |
| ☐ **BP07** 3.3 V logic rail | Measure TP5. | 3.14–3.47 V. |
| ☐ **BP08** MCU core rail | Measure TP8 with the default core-voltage setting. | About 1.1 V. Record the reading and firmware setting. |
| ☐ **BP09** Rail indicators | Compare host D1, D3, D5 and D6 with the meter readings above. | D1 follows protected 24 V, D3 the 12 V rail, D5 the 5 V buck and D6 the 3.3 V rail. |

### Programming and communications

| Check | What to do | What you should see or record |
| --- | --- | --- |
| ☐ **BP10** BOOT, RESET, flash and D9 | Connect the PC to J7. Hold SW1 BOOT, press and release SW2 RESET, then release BOOT. Copy diagnostics/backplane_blink.ino.uf2 to the RP2350 drive. Observe D9 for three cycles, then reset. | The drive accepts the image. D9 repeatedly lights for about 0.5 s and goes dark for 0.5 s. The blink resumes after reset and cold boot. |
| ☐ **BP11** USB serial | Flash diagnostics/backplane_serial.ino.uf2. Run Backplane / serial heartbeat. Repeat with the USB-C plug reversed. | Both runs receive FAB backplane J7 with two consecutive heartbeat counts. |
| ☐ **BP12** Host role for your daughtercard | Flash nano_host.ino.uf2 for motion/encoders or sputter_host.ino.uf2 for pump/gauge/Alicat to the bare host at J7. Run the matching dashboard profile and inspect the PC-to-J7 identity row. | J7 returns FAB1 NANO_HOST or FAB1 SPUTTER as selected. Downstream rows can wait until the corresponding card is fitted. |

### Additional backplane paths

| Check | What to do | What you should see or record |
| --- | --- | --- |
| ☐ **BP13** USB power selection | With cards and loads removed, use a protected USB supply/breakout at J7. Measure TP9 and TP5 first with USB only, then J4 only, then both sources. Monitor input currents and the host heartbeat during transfer. | TP9 stays 4.75–5.25 V and TP5 stays 3.14–3.47 V once settled for each case. Record any restart and check that the inactive input is not back-powered. |
| ☐ **BP14** Second user LED and debug port | For D10, use a separate bare-host diagnostic to toggle GPIO33 independently of GPIO34/D9. For SWD, use host J9 with pin 1 SWCLK, pin 2 GND, pin 3 SWDIO. Identify, halt and resume the host. | D10 responds only to GPIO33. The debugger reads the expected target, and heartbeat resumes after continuing. The supplied blink image covers D9. |
| ☐ **BP15** Slot contacts, power and AUX pins | With a numbered DIN96 breakout, compare J1, J2 and J3 to the pin map. Ring out power, returns and NC positions while unpowered. Check each supplied rail when powered. For AUX, use a 3.3 V walking-bit fixture on J1 AUX1–3, J2 AUX4–6 and J3 AUX7–9. | Record every tested contact by slot. Each AUX line changes only at its mapped position. C19 is NC throughout, and J3 has no UART on A20/C20. |
| ☐ **BP16** Shared bus paths | With only a matching test responder fitted, exercise SPI0 and SPI1 on all three selects and slots, I²C0 and I²C1 on each slot, and TX/RX on J1 UART0 and J2 UART1. These extra paths need a separate breakout and diagnostic. | Each target returns its known payload on its own path. Save one result per bus, slot and select. When the motion card is present it owns SPI0. The host must release GPIO16–21 with pulls off. |

## Motion controller

Flash nano_host on the bare host first. Power down and insert motion into host J1. Leave motors, heater, vacuum pump and sensors unplugged for first power. The backplane powers this card. J18 is the motion card’s PC service socket.

[Motion probe, harness and output maps](../../daughterboards/micromanipulator/README.md#bring-up) · [Controller LED and firmware pictures](controller-debug.md) · [Card link tests](card-links.md)

### First power and firmware

| Check | What to do | What you should see or record |
| --- | --- | --- |
| ☐ **MC01** Power-off inspection and rails | On the disconnected, discharged card check F1/F2 continuity and screen each rail to TP3. Once fitted, power on and measure TP1, F1 pad 2, TP2, F2 pads 1 and 2, and L2 pad 2 relative to TP3. Record the increase in J4 idle current. | TP1 and F1.2 are 4.75–5.25 V. TP2 is 3.14–3.47 V. Both F2 ends are 11.4–12.6 V. L2.2 is about 1.1 V. Estimated unloaded increment at 24 V is +5–35 mA. |
| ☐ **MC02** BOOT, RESET, flash and D3 | At powered J18 hold motion SW2 BOOT, press and release SW1 RESET, then release BOOT. Copy diagnostics/motion_blink.ino.uf2 to the RP2350 drive. Observe D3 and reset. | The image loads and D3 blinks for about 0.5 s on and 0.5 s off. It resumes after reset and cold boot. |
| ☐ **MC03** USB serial and service identity | At powered J18 flash diagnostics/motion_serial.ino.uf2. Run Motion / serial heartbeat in each plug orientation. Then flash nano_card.ino.uf2 and run Motion / service port. | Both orientations give consecutive FAB motion J18 counts. The service test identifies FAB1 NANO_CARD and reads a binary endstop plus two 12-bit ADC values. |
| ☐ **MC04** Motion-to-host links | Move the PC data cable to J7 and select Motion and encoders. Run it with only fitted endpoints selected. | CARD returns FAB1 NANO_CARD over the slot UART. TOOL returns TOOL 1 3 via I²C address 0x10. Record the two results separately. |

### Inputs and local interfaces

| Check | What to do | What you should see or record |
| --- | --- | --- |
| ☐ **MC05** Endstop, temperature input and 12 V sense | With heater disconnected, run Motion and encoders → Additional tests with its full fixture, or send INPUTS to J18 in a 115200-baud serial terminal. Release, press and release J13’s switch. Apply metered 0.400 V then 1.180 V to J15.5 relative to J15.4. Compare reported motor-rail voltage with the DMM. | Endstop bit changes and returns. Temperature input is within 0.050 V of each target (about 496 and 1464 counts). Reconstructed 12 V differs from the meter by at most 0.5 V. Record all three results. For raw INPUTS, temperature volts = count × 3.3/4095 and motor-rail volts = count × 3.3/4095 × 122/22. |
| ☐ **MC06** Rotation encoder on J12, if fitted | Power off before fitting the MT6835 sensor. J12 pin 1 supplies 3.3 V and pin 6 is GND. In Motion and encoders select Rotation, then move only its magnet when prompted. | Valid CRC and sensor status on ENC 4. Its 21-bit position changes by at least 2048 counts. Save before and after values. |
| ☐ **MC07** Debug and USB sense | With the proper adapter on motion J2, check 1 = 3.3 V sense, 2 = SWDIO, 3 = GND, 4 = SWCLK, 5 = RUN. Read target ID and resume. With the card powered, compare the USB_VBUS_SENSE divider output with J18 disconnected and connected. | Correct target responds and its program resumes. At R50/R51 the sense voltage changes with J18 VBUS and agrees with the fitted divider. Record both values. |
| ☐ **MC08** Output disable and independent cutoff | Attach only dummy loads as described below. Observe outputs during power-up, reset and OFF. Test HT+ once with the J17 cutoff closed and again with it open. Remove power before changing wiring. | Idle outputs stay off. The heater resistor receives a pulse with the cutoff closed and no pulse when open. Record both traces. |

### Output pulses with dummy loads

Use Motion / service port at J18 and select Additional tests to run the outputs suite. With power disconnected, prewire 100 Ω, 5 W dummy resistors across the ten power-output pairs and 10 kΩ across each J19 logic output. Keep the heater cutoff in series at J17 for HT+. Use a differential scope probe, or ground both probe ground clips at board GND and subtract channels. A ground clip on a driven bridge output can short it. For each named pulse, arm single-shot capture, follow the dashboard prompt and enter the signed voltage, duration and idle reading. Each pulse must measure 90–115 ms and return to within ±0.25 V of zero.

| Check | Dashboard pulse(s) | Positive probe / negative probe | Expected signed flat top |
| --- | --- | --- | --- |
| ☐ **MC09** | 1A+ and 1A- | J3.4 / J3.3 | +10.2 to +13.8 V, then −13.8 to −10.2 V |
| ☐ **MC10** | 1B+ and 1B- | J3.1 / J3.2 | +10.2 to +13.8 V, then −13.8 to −10.2 V |
| ☐ **MC11** | 2A+ and 2A- | J4.4 / J4.3 | +10.2 to +13.8 V, then −13.8 to −10.2 V |
| ☐ **MC12** | 2B+ and 2B- | J4.1 / J4.2 | +10.2 to +13.8 V, then −13.8 to −10.2 V |
| ☐ **MC13** | 3A+ and 3A- | J5.4 / J5.3 | +10.2 to +13.8 V, then −13.8 to −10.2 V |
| ☐ **MC14** | 3B+ and 3B- | J5.1 / J5.2 | +10.2 to +13.8 V, then −13.8 to −10.2 V |
| ☐ **MC15** | RA+ and RA- | J14.1 / J14.2 | +4.25 to +5.75 V, then −5.75 to −4.25 V |
| ☐ **MC16** | RB+ and RB- | J14.3 / J14.4 | +4.25 to +5.75 V, then −5.75 to −4.25 V |
| ☐ **MC17** | HT+ | J15.1 / J15.2 | +4.25 to +5.75 V |
| ☐ **MC18** | VC+ | J16.1 / J16.2 | +4.25 to +5.75 V |
| ☐ **MC19** | T1+ | J19.2 / J19.1 | +2.805 to +3.795 V |
| ☐ **MC20** | T2+ | J19.3 / J19.1 | +2.805 to +3.795 V |

## Encoder splitter

Use host J7 with nano_host, motion in host J1 with nano_card, and the slot-mounted splitter in host J3. This card has no MCU. Motion reads its sensors through the backplane. Start with all three sensor ports empty.

[Splitter rail and connector pictures](../../daughterboards/micromanipulator/README.md#encoder-splitter-probe-map) · [Encoder bus and pin assignments](../../daughterboards/micromanipulator/docs/backplane-encoder-bus.md)

### Power and three sensor channels

| Check | What to do | What you should see or record |
| --- | --- | --- |
| ☐ **EN01** Input, local regulator and sensor supplies | With the card unpowered, check its supply/ground connections. Power it on, measure TP1 and TP2 relative to TP3, then measure pin 6 against pin 1 at each PH6 connector using a keyed pigtail. | TP1 is 4.75–5.25 V. TP2 and J1/J2/J3 pin 6 are each 3.14–3.47 V. Record all five readings. An empty splitter may add less than 1 mA at host J4. |
| ☐ **EN02** Sensor harnesses | With power off verify the three PH6 cables end to end. Splitter pin order is 1 GND, 2 CS, 3 SCK, 4 MOSI, 5 MISO, 6 3.3 V. Fit three independent magnets/sensors and select Splitter in Motion and encoders. | Each physical port maps to its own sensor. Supply and ground agree at both ends. Motion J12 uses a different 6-pin order. |
| ☐ **EN03** Splitter J1 | Move only the magnet on splitter J1 when prompted. Keep the other two still. | ENC 1 has valid CRC/status and changes by at least 2048 counts. In the card-link check neither other channel changes by more than 1024 counts. Record the three changes. |
| ☐ **EN04** Splitter J2 | Move only the magnet on splitter J2 when prompted. Keep the other two still. | ENC 2 has valid CRC/status and changes by at least 2048 counts. In the card-link check neither other channel changes by more than 1024 counts. Record the three changes. |
| ☐ **EN05** Splitter J3 | Move only the magnet on splitter J3 when prompted. Keep the other two still. | ENC 3 has valid CRC/status and changes by at least 2048 counts. In the card-link check neither other channel changes by more than 1024 counts. Record the three changes. |
| ☐ **EN06** SPI ownership and signal path | For an intermittent channel, capture CS, clock and MISO on the actual sensor cable during reset and a read at the stock 1 MHz, mode 3 setting. | Selects idle high. Only the requested select goes low and its sensor returns data. The host leaves GPIO16–21 undriven. Motion supplies the clock. |

## Pump / gauge / matcher USB card

Flash sputter_host to the host, then power off and insert the pump/gauge card in host J1. Leave external instruments disconnected for first power. Use a read-only instrument emulator for bench tests. The PC goes to backplane J7. Pump-card J4 is the USB host for the matcher.

[Card probe map and breakout wiring](../../daughterboards/sputtering/README.md#bring-up) · [Bench software and serial fixtures](../../tools/bringup/README.md) · [Dashboard profile guide](dashboard.md)

### First power and interfaces

| Check | What to do | What you should see or record |
| --- | --- | --- |
| ☐ **PG01** Card rails and gauge power | On the discharged card screen the following rails to gauge terminal J2.3 (power ground). Fit the card, apply power and measure J2.4, C1 pad 1, C2 pad 1 and C8 pad 1. Observe the local D1 indicator. | J2.4 is near host protected 24 V. C1.1 and unloaded C8.1 are 4.75–5.25 V. C2.1 is 3.14–3.47 V and D1 lights. Record all readings and the change in host input current. The unloaded card typically adds an estimated 0.3–3 mA at the host’s 24 V input. |
| ☐ **PG02** Gauge ADC communication | With the PC at backplane J7, select Sputter / bench fixture and click Run tests. The gauge may stay disconnected for this communication check. | Host returns FAB1 SPUTTER. The gauge ADC at I²C address 0x48 returns a signed 16-bit conversion. Record its count. |
| ☐ **PG03** Gauge voltage accuracy | Remove the gauge. Wire the isolated reference per the linked guide. Connect + to card J2.2, return to J2.1, reference the return to power ground J2.3 at one point, and insulate J2.4 (+24 V). Apply 0.00, 3.20 and 6.80 V, measuring each at the terminal. | Expect about 0, 8000 and 17000 counts. At each point four readings must agree with the meter within the larger of 25 mV and 1%. Use Sputter / bench fixture → Additional tests with the full fixture, or read ADC directly and multiply counts by 0.0004 V. |
| ☐ **PG04** Pump RS-485 | Connect an RS-485 responder to pump-card J3 (1 B, 2 A, 3 signal reference, 4 NC). With the endpoint ready, tick Pump in Sputter / bench fixture and run the read-only poll. Stock settings are address 001 and 9600 8N1. | P309 actual-speed reply has the expected address and checksum. Its reported Hz agrees with the fixture setting. Record the frame or dashboard result. |
| ☐ **PG05** Matcher USB-C supply and data | Confirm unloaded VBUS at the card’s J4 breakout, then power off to connect a known CDC fixture or an RF-disabled matcher. Flash matcher_host to backplane J7 and run Matcher USB with the endpoint selected. Repeat in the other plug orientation. | VBUS is 4.75–5.25 V unloaded. Both orientations give two valid VSWR_CSV records with advancing ticks. Restore sputter_host at J7 after the matcher check. |

## Alicat dual RS-232 card

For an Alicat-only bench with two RS-232 responders, choose **Alicat** in **Test-a-board.cmd**. It exercises the two gas ports without requiring the pump/gauge card. You can also use the individual Argon and Oxygen dashboard rows below.

With sputter_host on the backplane, power down and install the Alicat card in host J2 (middle slot). Its own J2 and J3 are powered DB9 connectors. Use a numbered breakout. Keep the adapter power wires and DB9 pin 7 isolated when using a serial emulator.

[DB9 wiring and card probe map](../../daughterboards/sputtering/README.md#wire-the-instruments) · [Card-link runner and fixture selection](card-links.md)

### First power and both independent ports

| Check | What to do | What you should see or record |
| --- | --- | --- |
| ☐ **AL01** Card rails | With the discharged card screen the 5 V and 3.3 V rails to J2.8. Power it from the host, leave DB9 loads unplugged and measure C1 pad 1 and C2 pad 1 relative to J2.8. | C1.1 is 4.75–5.25 V, C2.1 is 3.14–3.47 V and D1 lights. Record both voltages and the increment at host J4. The unloaded card’s estimated increment is about 0.3–3 mA. |
| ☐ **AL02** Powered DB9 mapping | With power off, trace both ports separately. Pin 3 is board TX, 5 board RX, 7 protected +24 V, 8/9 GND, and shell GND. Pins 1/2/4/6 are NC. With power on, measure pin 7 relative to pin 8 on each empty breakout. | Both ports match the pin map and both pin-7 readings agree with the host protected 24 V. Use the card-specific breakout for the data tests. |
| ☐ **AL03** Argon port J2 | Connect a true RS-232 responder via the J2 breakout (adapter RX to pin 3, TX to pin 5, ground to pin 8). At host J7 choose Sputter / bench fixture, select Argon and poll its hardware UART1 line, stock unit A at 19200 8N1. | J2 returns unit A, numeric telemetry and the Ar gas label from the argon responder. Record each port separately. A distinct response on the other line checks for swapped ports. |
| ☐ **AL04** Oxygen port J3 | Connect a true RS-232 responder via the J3 breakout (adapter RX to pin 3, TX to pin 5, ground to pin 8). At host J7 choose Sputter / bench fixture, select Oxygen and poll its PIO serial line, stock unit A at 19200 8N1. | J3 returns unit A, numeric telemetry and the O2 gas label from the oxygen responder. Record each port separately. A distinct response on the other line checks for swapped ports. |

## Bench notes

```text
Board(s) tested ___________________________________________________________
First failed or untested check ID(s) _______________________________________
Observed value / symptom __________________________________________________
What to recheck next ______________________________________________________
```

[First power and marked probe locations](README.md) · [Card orientation pictures](card-orientation.md) · [Windows flashing pictures](flash-and-test.md) · [Download the Windows USB kit](../../downloads/FAB-Rev1-USB-Bringup.zip?raw=1) · [Dashboard and saved reports](dashboard.md) · [All board scripts](../../tools/bringup/README.md) · [Slot pin map](../connector-pinout.md) · [Troubleshoot a failed check](troubleshooting.md)
