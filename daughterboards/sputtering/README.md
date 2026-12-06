# Sputtering cards

Two cards for the sputtering backplane. No MCU on either; the backplane's RP2350B drives them.

[Bring-up](#bring-up) · [Repository overview](../../README.md#sputtering-cards) · [Review and validation](docs/validation.md) · [Manufacturing guide](../../docs/manufacturing/README.md#sputtering-cards)

![Pump, gauge and USB card](docs/sputtering-pump-gauge-usb-3d.png)

| Board | Slot | Size | Open in KiCad 10 | Review |
| --- | --- | --- | --- | --- |
| Pump + gauge + USB | J1 | 100 × 65 mm, 2 layers | [Project](hardware/pump-gauge-usb/sputtering-pump-gauge-usb.kicad_pro) | [Schematic](docs/sputtering-pump-gauge-usb-schematic.pdf), [3D](docs/sputtering-pump-gauge-usb-3d.png), [BOM](../../docs/manufacturing/sputtering-pump-gauge-usb/BOM.csv) |
| Alicat | J2 | 100 × 85 mm, 2 layers | [Project](hardware/alicat/sputtering-alicat.kicad_pro) | [Schematic](docs/sputtering-alicat-schematic.pdf), [3D](docs/sputtering-alicat-3d.png), [BOM](../../docs/manufacturing/sputtering-alicat/BOM.csv) |

Keep this folder together: libraries resolve from [`hardware/libraries/`](hardware/libraries/).

The projects also use the standard symbol and footprint libraries installed with KiCad 10. Design sources, local libraries, schematic PDFs, renders and review notes live in this section. Fabrication exports follow the repository's shared manufacturing layout:

| Board | Fabrication | Assembly |
| --- | --- | --- |
| Pump + gauge + USB | [Gerbers and drills](../../docs/manufacturing/sputtering-pump-gauge-usb/Gerbers.zip) | [BOM](../../docs/manufacturing/sputtering-pump-gauge-usb/BOM.csv) · [CPL](../../docs/manufacturing/sputtering-pump-gauge-usb/CPL.csv) |
| Alicat | [Gerbers and drills](../../docs/manufacturing/sputtering-alicat/Gerbers.zip) | [BOM](../../docs/manufacturing/sputtering-alicat/BOM.csv) · [CPL](../../docs/manufacturing/sputtering-alicat/CPL.csv) |

![Alicat RS-232 card](docs/sputtering-alicat-3d.png)

## Backplane connections

Slot names below refer to the host: use **J1 for pump + gauge + USB** and **J2 for Alicat**. Both cards name their own DIN96 plug J1. These slot assignments use the host's slot-specific UART and AUX connections; the cards are not interchangeable between slots.

| Card | Backplane use |
| --- | --- |
| Pump + gauge + USB | UART0 pump (RS-485), GPIO40 direction; I²C0 gauge ADC (0x48); GPIO22/23 PIO-USB host |
| Alicat | UART1 argon, GPIO24/25 PIO UART oxygen (RS-232) |

## Bring-up

[Which way to seat the cards](../../docs/bring-up/card-orientation.md) · [Plug-in card problems and fixes](../../docs/bring-up/troubleshooting.md#plug-in-cards)

**Build the host first.** The pump/gauge/USB card belongs in **host J1**, nearest the MCU. The Alicat card belongs in **host J2**, the middle socket. Both plug-in cards call their own DIN connector J1. Their RP2350B is on the host. Keep RF inhibited and process gas isolated throughout the electronics tests. Place the TC 110 under local lab control before connecting a live communications cable.

Complete the [bare-backplane resistance and voltage checks](../../docs/bring-up/README.md) first. Use the maps below in order. With the card disconnected and discharged, record settled resistance from each red point to the black reference. Once the unpowered checks pass, install one card and measure the same points in DC volts. Shut down on an unexplained sustained low resistance, wrong polarity, heating or sustained current limiting.

### Pump, gauge and USB card probe map

![Pump, gauge and USB card component side with voltage rail pads and ground reference marked](../../docs/bring-up/images/sputtering-pump-gauge-usb.png)

Black lead on **gauge terminal J2 pin 3**, the power return. Gauge analog return on J2 pin 1 is a separate net. Check VBUS on C8 or a USB-C breakout. Keep fine probes out of the USB-C receptacle. [Full-size map](../../docs/bring-up/images/sputtering-pump-gauge-usb.png).

| Red probe | Rail | Powered reading | If outside the expected range |
| --- | --- | --- | --- |
| J2 pin 4 | Gauge supply | Approximately the measured protected 24 V | Trace slot power and terminal mapping. |
| C1 pad 1 | 5 V into LDO U1 | 4.75–5.25 V | Compare to host TP9. |
| C2 pad 1 | Local 3.3 V | 3.14–3.47 V | If C1.1 is good, inspect U1 and its load. |
| C8 pad 1 | Switched matcher VBUS | 4.75–5.25 V unloaded | Check U5 supply, enable and output. Confirm at the USB breakout before connecting the matcher. |

### Alicat card probe map

![Alicat card component side with voltage rail pads and ground reference marked](../../docs/bring-up/images/sputtering-alicat.png)

Use a **numbered DB9 breakout**, connected with power off. Black on **J2 pin 8** for local rail checks. For the second port also measure J3 pin 7 against **J3 pin 8**. Each connector's pins 8 and 9 are GND. The map shows solder pad centers in top view. A DB9 mating face can reverse the apparent left-to-right order. [Full-size map](../../docs/bring-up/images/sputtering-alicat.png).

| Red probe | Rail | Powered reading | If outside the expected range |
| --- | --- | --- | --- |
| J2 pin 7 | Argon instrument power | Approximately the measured protected 24 V | Keep the MFC unplugged and check its pinout before mating. |
| J3 pin 7 | Oxygen instrument power | Approximately the measured protected 24 V | Compare both outlets. Pin 5 is serial data. |
| C1 pad 1 | 5 V into U1 | 4.75–5.25 V | Compare to host TP9. |
| C2 pad 1 | Local 3.3 V | 3.14–3.47 V | Compare input/output of U1. |

### Bench software

From the repository root, enter the [bring-up tools directory](../../tools/bringup/README.md) before running the commands below.

~~~sh
cd tools/bringup
~~~

### Wire the instruments

Pin numbers below refer to the plug-in card, viewed using its marked pin 1. Ring out each cable end to end while it is disconnected at both ends. The two DB9s have a custom powered pinout. **Pin 7 is +24 V and pin 5 is a signal.** A standard PC RS-232 cable or USB adapter with a molded DB9 can connect those pins incorrectly. Use a labeled breakout for fixtures.

| Card connector | Board-side pins | Instrument / fixture |
|---|---|---|
| Pump card J2, gauge terminal | 1 analog return, 2 analog signal, 3 power GND, 4 +24 V | MPT 200 AR analog/relay plug pins 1, 2, 8, 7 respectively. Confirm keyed 8-pin M12 orientation against its drawing. |
| Pump card J3, RS-485 terminal | 1 B, 2 A, 3 signal reference, 4 NC | HiCube 300 Eco / TC 110 communication cable. Use its interface diagram to match differential polarity and reference. The board does not supply pump power here. |
| Pump card J4, USB-C host | D+ host GP22, D− GP23, switched 5 V VBUS | USB device on impedance matcher. The AP22652 enable is hard-wired active. Verify the matcher’s USB/external-power arrangement before connecting. |
| Alicat card J2, argon; J3, oxygen | 3 board TX → instrument RX, 5 board RX ← instrument TX, 7 +24 V, 8 and 9 GND. Pins 1/2/4/6 NC. Shell to GND. | CMU lists 100 SCCM Ar and 50 SCCM O₂ MC-series units. Verify RS-232 option, supply voltage, gas calibration and exact instrument connector variant. Use one power source per MFC. |

The pump uses hardware UART0, TX GP0, RX GP1, direction GP40. Argon uses UART1, TX GP36, RX GP37. Oxygen uses PIO serial, TX GP25, RX GP24. The ADC uses I²C0 at address 0x48, SDA GP4 and SCL GP5. The gauge input has matched 22 kΩ/10 kΩ dividers into ADS1115 AIN0 and AIN1. [Pump-card design](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/daughterboards/sputtering/hardware/pump-gauge-usb) · [Alicat-card design](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/daughterboards/sputtering/hardware/alicat) · [Gauge connector and transfer curve](https://vacuum-shop.com/2076085/downloads/manuals/PG0029BEN_G.pdf)

### Run the functional tests

Install Python 3.9+ and Arduino CLI. The build helper selects the RP2350B package and 16 MiB external flash. Install only the roles needed for this system.

```sh
python -m pip install pyserial==3.5
python functional_test.py selftest
python build_firmware.py --install sputter_host matcher_host
```

1. Read the printed identity and baud settings on both MFCs. The supplied image polls each physical line as unit A at 19200 8N1. CMU’s older sketch used 9600. If needed, edit the independent IDs and rates at the top of `firmware/sputter_host/app.cpp`, rebuild and pass matching IDs to the test runner. Pump defaults are address 001 and 9600 8N1. Verify its settings independently.
2. Flash `build/sputter_host/sputter_host.ino.uf2` to the host. With no loads attached, verify each card’s U1 output is about 3.3 V. Meter gauge J2.4 and each DB9.7 to its power return for +24 V. Check pump-card J4 VBUS using a USB-C breakout against its GND. Record about 5 V before attaching the matcher.
3. With the gauge removed, connect an isolated, DMM-verified source positive to pump-card J2.2, return to J2.1. Reference the fixture return to J2.3 at this single point so both ADC inputs stay within their 3.3 V common-mode range. Leave J2.4 insulated. Use 0.00, 3.20 and 6.80 V. With gain ±4.096 V the expected raw counts are approximately **0, 8000 and 17000**. The runner accepts the larger of 25 mV and 1% at the terminal.
4. Use the actual pump and MFCs in read-only polling mode, or attach three independent USB adapters to mimic them. For emulation, one RS-485 adapter goes to J3 B/A/reference; each true RS-232 adapter RX goes to DB9.3, TX to DB9.5 and signal ground to DB9.8. Leave the adapter power wires and DB9.7 isolated. Verify adapter polarity by its datasheet. The pump card already fits 120 Ω across the pair. Use termination appropriate to the two bus ends.
5. Run the commands below, replacing the example ports with the actual ports. The first command runs in a second terminal only when emulating instruments. A valid fixture report proves an electrical round trip to the adapter. Repeat with the real instruments to record their identities and readings. Set `--argon-label` and `--oxygen-label` to their actual configured gas labels if different. The parser expects ID, numeric telemetry and a final gas label. Review the instrument’s data-frame configuration if the schema differs.

```sh
python serial_fixture.py --pump COM8 --ar COM9 --o2 COM10
python functional_test.py sputter --port COM4 --serial-number SP01-fixture --report SP01-fixture.json
```

6. Reconnect the MPT 200 AR with all power off. Compare its displayed or reference pressure with the measured analog output. For the AR model, nominal hPa = 10^((U − 6.8)/0.6) over **1.82–8.60 V**. A 6.80 V fixture represents 1 hPa, and 6.20 V represents 0.1 hPa. Outside that interval treat the reading as under-range, over-range or fault according to the gauge manual. Do not interpret a disconnected cable as high vacuum. Run `python functional_test.py sputter-live --port COM4 --serial-number SP01-live --report SP01-live.json` to capture all four real instrument readings. Pressure calibration and gas correction require the installed instrument and a reference. [Pfeiffer characteristic](https://vacuum-shop.com/2076085/downloads/manuals/PG0029BEN_G.pdf) · [ADS1115](https://www.ti.com/lit/ds/symlink/ads1115.pdf)
7. To exercise the separate PIO USB host path, flash `matcher_host.ino.uf2` to host J7 and attach the matcher as a device to pump-card J4. Enable its existing USB log locally, or configure its headless stream on a separate PC before the test. Use an RF-disabled matcher or a CDC fixture emitting the same frame. Run `python functional_test.py matcher --port COM4 --serial-number SP01 --report SP01-usb.json`. Pass requires two complete, advancing `VSWR_CSV` frames. Record success with both cable orientations. Reflash the sputter host for pump, gauge and flow operation. The two host images exercise these paths separately. [CMU matcher firmware and telemetry](https://github.com/hacker-fab/impedance-matcher/tree/11d9230cb22115130d1356c8dda31cf37bfe2770)
8. With gas still isolated and RF inhibited, unplug each instrument in turn. Its command must report a timeout, ADC error or missing stream. Restore the cable with power removed, then repeat. Scope GP40 if the pump times out. It must release the driver after the final stop bit. If the gauge reads near zero at all three voltages, measure AIN0 versus AIN1 and inspect R7–R12. If one MFC works, use a known fixture on each channel independently to distinguish wiring, baud rate and port assignment.

### What carries over from CMU

The sputter image ports the Pfeiffer P309 read telegram and both Alicat poll paths. The new analog path replaces the older P740 serial gauge request. `pressure_replay.py` runs the CMU equilibrium window and flow adjustment on recorded 2 s samples and emits proposed setpoints to a CSV stream. Example input columns are `seconds,gauge_volts`. Run `python pressure_replay.py capture.csv --target-hpa 0.001 > proposals.csv`. It preserves the effective legacy gain for the −2 exponent and rejects invalid voltages and time gaps. The old evacuation FSM, pump-speed writes, MFC flow writes and live pressure loop still require machine-level interlocks, range checks, tuning and witnessed commissioning. CMU’s old FSM compares a measured pressure with a target exponent in one branch; porting that condition verbatim would compare incompatible quantities. [CMU pressure-control source](https://github.com/hacker-fab/Sputtering-Controls/tree/f35bffbb083644ea8d6c72212eb9dc6229ac0bb2/PressureControl)

**Sign-off.** Record assembly IDs, fitted device models, firmware role/version, supply limits, rail voltages and currents, signed-off cable pin maps, ADC residuals, each instrument response, USB frame timestamps and recovery after disconnect. Keep RF commissioning and deposition performance on the chamber’s own acceptance record. [CMU chamber parts and procedures](https://docs.hackerfab.org/home/fab-toolkit/rf-sputtering/bom) · [TC 110 protocol](https://www.ajvs.com/library/Electronic_Drive_Unit_TC_110.pdf) · [Alicat serial polling](https://www.alicat.com/support/serial-communication-tutorial/)

See the [component and fixture lists](../../docs/bring-up/parts/README.md) for procurement. The Python checks passed offline. Target firmware builds and physical acceptance measurements are pending.

## Review status

The [PR #16 connector update](https://github.com/jonahsaunders/fab-computer-hackerfab/pull/16), submitted by [jacobro100](https://github.com/jacobro100), adds pump-card screw terminals and male Alicat DB9 connectors. KiCad 10.0.6 reported no ERC errors or warnings and no DRC errors, unconnected items or schematic-parity findings. DRC reported **9 warnings on pump + gauge + USB** and **24 warnings on Alicat**. See the [review record](docs/validation.md) for categories, reproduction commands and remaining manufacturing and bench checks.
