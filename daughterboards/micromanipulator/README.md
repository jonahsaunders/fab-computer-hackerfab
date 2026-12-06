# Micromanipulator cards

Bare-component adaptation of [MicroManipulatorStepper](https://github.com/hacker-fab/MicroManipulatorStepper) for the FAB Computer backplane. One RP2350B controls XYZ motion, rotation, heater and vacuum. A second, shallow card distributes encoder SPI to the three existing sensor boards. No development boards are used.

![Motion and encoder cards installed in the backplane](docs/host-adjacent-front.png)

| Board | Size | Open in KiCad 10 | Review |
| --- | --- | --- | --- |
| Motion controller | 100 × 60 mm, 4 layers | [Project](hardware/daughterboard/FabNanoDaughterboard.kicad_pro) | [Schematic](docs/schematic-review.pdf), [3D](docs/board-3d.png), [BOM](docs/bom.csv) |
| Encoder splitter | 100 × 26 mm, 4 layers | [Project](hardware/encoder-backplane/EncoderBackplane.kicad_pro) | [Schematic](docs/encoder-backplane-schematic.pdf), [3D](docs/encoder-backplane.png), [BOM](docs/encoder-backplane-bom.csv) |

Keep this folder together: footprints and models resolve locally or through embedded data, with original library names preserved. Standard KiCad symbol libraries are needed for editing. Both boards use **signal / power / ground / signal**, SMD capacitors, edge-accessible connectors, and 0.8 mm bare 5 V/3.3 V probes with nearby grounds. The motion board has 117 fitted components plus four probe pads; the splitter has 11 plus four. Some models are explicitly nominal; see the [model inventory](docs/model-inventory.csv).

## Installation and bus ownership

Place motion in host **J1 or J2**; J3 lacks UART. The encoder card can use any remaining slot. SPI travels through the existing backplane contacts. **Motion owns SPI0; the host must leave GPIO16–21 as inputs with no pulls.** All three SPI0 selects are reserved for these encoders. Other cards must leave this bus undriven. The backplane design is unchanged; no 3.3 V contact was added. Local regulators derive 3.3 V from the existing 5 V rail.

The three PH6 sensor ports preserve their original pin order. The old PH8 cable connection is replaced by the DIN bus; motion GPIO44/45/46 now select the sensors. Rotation encoder J12 remains unchanged. See the [bus/contact map](docs/backplane-encoder-bus.md), [connector table](docs/connectors.csv) and [firmware integration notes](firmware/README.md). The [original 36 × 36 mm splitter](hardware/encoder-splitter/) is retained only as a source reference.

## Bring-up

[Which way to seat the cards](../../docs/bring-up/card-orientation.md) · [Plug-in card problems and fixes](../../docs/bring-up/troubleshooting.md#plug-in-cards)

This procedure is for the **three-motor, MT6835-encoder MicroManipulatorStepper** with an optional rotation/heater/vacuum tool. Install the motion card in **host J1**, nearest the MCU, and the slot-mounted encoder splitter in **J3**. Leave J2 empty. The motion card has its own RP2350B and 16 MiB flash. Its J18 USB-C is a service connection and senses VBUS. Power it through the backplane.

Complete the [bare-backplane resistance and voltage checks](../../docs/bring-up/README.md) first. Use the maps below in order. With the card disconnected and discharged, record settled resistance from each red point to the black reference. Once the unpowered checks pass, install one card and measure the same points in DC volts. Shut down on an unexplained sustained low resistance, wrong polarity, heating or sustained current limiting.

### Motion controller probe map

![Motion controller component side with voltage rail pads and ground reference marked](../../docs/bring-up/images/motion-controller.png)

Black on **TP3**, or TP4 after checking its continuity to TP3. With the card unpowered and disconnected, check directly across F1 and F2 as well as from each fused output to ground. Each fitted fuse should be close to the shorted-lead reading. Leave motors, heater and vacuum disconnected. [Full-size map](../../docs/bring-up/images/motion-controller.png).

| Red probe | Rail | Powered reading | If outside the expected range |
| --- | --- | --- | --- |
| TP1 | Backplane 5 V feed | 4.75–5.25 V | Compare to host TP9. |
| F1 pad 2 | Fused 5 V tool load | 4.75–5.25 V | If TP1 is good, check F1 pad 1 and continuity across F1 with power off. |
| TP2 | Local 3.3 V logic | 3.14–3.47 V | Inspect the local regulator and its load. |
| F2 pad 1 → pad 2 | 12 V input → fused motor rail | 11.4–12.6 V on each | Input only indicates an open F2 or a load-side fault. Compare with host J5.1. |
| L2 pad 2 | Motion MCU core output | About 1.1 V at the default core setting | Use pad 2. Pad 1 is the switching node. Check TP2 first. |

### Encoder splitter probe map

![Encoder splitter component side with voltage rail pads and ground reference marked](../../docs/bring-up/images/encoder-splitter.png)

Black on **TP3** (or TP4). Leave all three sensors unplugged during the first check. For the connector checks use a keyed mating PH6 pigtail fitted while unpowered. Confirm its conductor mapping end-to-end. [Full-size map](../../docs/bring-up/images/encoder-splitter.png).

| Red probe | Rail | Powered reading | If outside the expected range |
| --- | --- | --- | --- |
| TP1 | Backplane 5 V | 4.75–5.25 V | Check slot seating and compare with host TP9. |
| TP2 | Local 3.3 V | 3.14–3.47 V | If TP1 is good, check the splitter regulator. |
| J1, J2, J3 pin 6 | Three encoder supplies | 3.14–3.47 V on each, relative to its own pin 1 | With power removed, verify pin 1 to TP3 and pin 6 to TP2 at each port. |

### Bench software

From the repository root, enter the [bring-up tools directory](../../tools/bringup/README.md) before running the commands below.

~~~sh
cd tools/bringup
~~~

### Establish bus ownership before fitting the cards

Flash the bare host with `nano_host` first. It releases host GP16–21 as inputs with pulls disabled. During stage operation, the motion MCU is the only SPI0 master. Keep other SPI0 drivers off this bus at boot, reset and during updates. Motion GP44, GP45 and GP46 are chip selects. The firmware drives all selects high before configuring SPI0 on GP2 SCK, GP3 MOSI and GP0 MISO. Start at **1 MHz, MSB first, mode 3**. The three branches share MISO. Motion in J2 is also supported by changing `MOTION_IN_J2` in the diagnostic host sketch and rebuilding. J3 has no UART. [Bus map](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/daughterboards/micromanipulator/docs/backplane-encoder-bus.md)

| Connection | Pin order from pin 1 | What to verify with power off |
|---|---|---|
| Splitter J1, J2, J3 → three XYZ sensors | GND, CS, SCK, MOSI, MISO, 3.3 V; PH6 | Ring out both ends; map one physical port to one sensor. |
| Motion J12 → rotation MT6835 | 3.3 V, MISO, MOSI, SCK, CS, GND; 2.54 mm | The two different 6-pin pinouts put power at opposite ends. |
| Motion J3, J4, J5 → motors 1–3 | BO1, BO2, AO2, AO1; PH4 | Windings pair 1–2 and 4–3. Confirm resistance and insulation per motor. Source winding is 30 Ω, 12 V, 0.4 A. |
| J13 endstop; J14 rotation motor | J13 signal, 3.3 V, GND; J14 OUT1, OUT2, OUT3, OUT4 | Verify switch polarity by changing its state. Confirm rotation winding pairs and their measured stall-current budget. |
| J15 heater/sensor; J17 thermal cutoff | J15 heater 5 V, switched return, sensor 3.3 V, GND, temperature signal; J17 load 5 V, protected heater feed | Verify an independent series cutoff suitable for the actual heater, load wiring and mounting. Leave the heater disconnected during logic tests. |
| J16 vacuum; J19 auxiliary PWM | J16 load 5 V, switched return; J19 GND, PWM1, PWM2, 3.3 V | Verify pump voltage, polarity and startup current. J19 carries logic-level signals. |
| Motion J2 SWD | 3.3 V sense, SWDIO, GND, SWCLK, RUN; 1.27 mm | Make a keyed adapter to the actual probe. The host J9 cable pin order differs. |

[Motion connector review and pin numbers](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/daughterboards/micromanipulator/docs/connectors.csv) · [Cable map](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/daughterboards/micromanipulator/docs/wiring.csv)

### Power, program and test feedback

1. Build the images in the bring-up tools directory. With the host qualified and power off, install only the motion card. Leave all actuator leads off. Power up, then check the motion-card 5 V and 3.3 V probe pads against the adjacent ground pads. Remove all power, fit the splitter, repeat at both cards, then check the three sensor ports each supply 3.3 V between pins 6 and 1. Check rotation J12 between pins 1 and 6. An absent local rail points to the card regulator or DIN feed.
2. Connect the PC cable to **motion J18**, with the backplane powering the card. Enter BOOTSEL using the motion board’s BOOT and RUN markings and verify the new USB volume. Copy `nano_card.ino.uf2` to this MCU. The **host J7** runs `nano_host.ino.uf2`. Return the console cable to host J7. Power down before fitting the four sensor assemblies. For independent-channel tests use uncoupled magnets/rotors on the bench. The installed delta mechanics can couple the three arm movements.

```sh
python -m pip install pyserial==3.5
python functional_test.py selftest
python build_firmware.py --install nano_host nano_card xyz_bridge cmu_xyz
python functional_test.py nano --port COM4 --serial-number NP01 --report NP01-feedback.json
```

3. The host must return its role and reach the motion card over 921600-baud UART0 (host GP0/1 → motion RX GP29/TX GP28). I²C0 at GP4/5 reaches the daughterboard’s I²C1, GP30/31, address 0x10 at 100 kHz. The bench image reports protocol version 1 and stopped state 3. If identity passes but the card times out, query `CARD` directly on J18, then check slot, baud, host TX→card RX and common ground.
4. At J15.5 inject 0.400 V then 1.180 V relative to J15.4, using a current-limited, DMM-verified source. Keep the heater disconnected. Toggle the J13 endstop as prompted. A dry contact can pull signal pin 1 to GND if appropriate to the fitted pull-up. The two ADC0 readings should be about 496 and 1464 counts. Compare motion ADC1 with a DMM on the 12 V branch using the measured 100 kΩ/22 kΩ divider values. Nominal 12.0 V gives about 2685 counts. The runner allows 50 mV at the temperature input and 0.5 V reconstructed on the 12 V sense path. The temperature conversion used by CMU assumes 0.400 V at 0 °C and 19.5 mV/°C. Substitute the installed sensor’s specified curve before enabling heat.
5. The script samples each MT6835 burst, checks the 8-bit CRC and three hardware-status bits, then asks for movement at one selected sensor. Each selected channel must move at least 2048 counts of its 21-bit revolution; the other channels must stay within 1024 counts. These are commissioning thresholds for **independent fixtures**. A static all-zero bus can have a valid CRC. The movement check exposes it. Inspect selects, SPI mode, field strength and sensor power if this fails. Capture the clock and returning MISO at the connector with the real cable before changing clock rate.

### Exercise each output with a dummy load

Remove all motors, the real heater and pump. With power removed, prewire a 100 Ω, 5 W resistor across each of the ten power-output pairs and a 10 kΩ load on each of the two J19 logic outputs. Prewire scope test points or a break-before-make measurement selector. Keep the service USB connection active during the run. Change the measurement selection only between pulses when the card reports OFF. Remove power before changing any load wiring. A differential probe, or two scope probes with both ground clips on board GND and channel subtraction, measures an H-bridge across its two driven nodes. Keep scope ground clips off motor output pins. Use a single-shot trigger and capture both edges. Sequential fixture testing keeps load current low.

| Test name | Positive probe / negative probe | Expected 100 ms level |
|---|---|---|
| 1A, 2A, 3A | J3, J4, J5 respectively, pin 4 / pin 3 | +12 V then −12 V, one pulse per polarity |
| 1B, 2B, 3B | J3, J4, J5 respectively, pin 1 / pin 2 | +12 V then −12 V |
| RA, RB | J14 pins 1 / 2 and 3 / 4 | +5 V then −5 V |
| HT | J15 pins 1 / 2, with a functional cutoff in series at J17 | +5 V across the load |
| VC | J16 pins 1 / 2 | +5 V across the load |
| T1, T2 | J19 pins 2 / 1 and 3 / 1 | +3.3 V, measured into ≥10 kΩ |

Connect the PC directly to **motion J18**. Run `python functional_test.py outputs --port COM5 --serial-number NP01 --report NP01-drivers.json`. The card accepts fixture pulses only on its service USB port and restores all enables low on the board after 100 ms. The runner requires measured polarity, pulse duration and return to zero for each test. A firmware acknowledgement alone cannot pass. Separately open the actual series cutoff with **only the resistor** on J15 and verify a heater test pulse delivers no load voltage. Restore the cutoff and disconnect the fixture. A successful resistor test covers switching and mapping; rated motor torque, travel and temperature regulation need separate measurements.

### Try the CMU stage port

1. After the bench tests, flash **host `xyz_bridge`** and **motion `cmu_xyz`**. These images form a transparent 921600-baud path from host J7 to the adapted G-code parser on daughter UART0. Motion J18 serves as a separate debug console. The supplied default keeps the shared XYZ driver enable low and accepts M50, M51 and M18. The original delta kinematics, planner, servo loop and LittleFS calibration implementation are in the [ported XYZ sources](../../tools/bringup/firmware/libraries/FabStage). The distributed build uses the new CS pins, stock clock and 1 MHz SPI.
2. Run `python functional_test.py xyz --port COM4 --serial-number NP01 --report NP01-cmu.json`. Compare the reported positions against manual movement of the free sensor fixture. M50 is the software pose. M51 reports joint encoder data. Neither proves Cartesian accuracy. Record each serial transcript.
3. Before powered motion, determine the permitted travel and current for the installed mechanics, validate the stop path and measure both static and stall loads. Correct any encoder CRC/status faults. Commission joint calibration, homing and a small displacement with an independent indicator, then measure return error and repeatability against the lab’s requirement. No positioning tolerance has been specified for this build. A research engineer can enable the upstream motion paths in [hw_config.h](../../tools/bringup/firmware/libraries/FabStage/src/hw_config.h) after those checks. The old controller uses blocking homing; power isolation must work independently of serial command processing.
4. Treat the real 5 V tool loads as a separate qualification. The board estimates roughly 1.4 A for the cold heater at 5.25 V. The proposed 2 A combined tool ceiling leaves only about 0.6 A for rotation and vacuum in that case, and the host or other cards can reduce this further. The two 4 A branch fuses provide no guarantee of mux or motor-current limiting. The CMU sources give no guaranteed rotation-motor or vacuum-pump stall current. The diagnostic image tests the branches. Rotation homing, temperature control, vacuum control and complete I²C command execution still need integration and load qualification. [Load and fuse analysis](https://github.com/jonahsaunders/fab-computer-hackerfab/blob/b026dd1613977d3e2c2fa096ce1b872e2afbed50/daughterboards/micromanipulator/docs/load-power-review.md) · [CMU motion and tool sources](https://github.com/hacker-fab/MicroManipulatorStepper/tree/fa9a1f8e6d5365c6d5d5f31054d4f2c95aff8f6a/firmware)

**Sign-off.** Keep board/motor IDs, rail readings, harness continuity, firmware roles, the two fixture reports, G-code transcript, cutoff test, qualified current envelope and independent displacement measurements together. Mark each still-unmeasured item open.

See the [component and fixture lists](../../docs/bring-up/parts/README.md) for procurement. The Python checks passed offline. Target firmware builds and physical acceptance measurements are pending.

## Review status

Both active boards pass native ERC, DRC, connectivity and schematic parity; all nine schematic pages pass the geometric text/wire audit. The 35 checked direct decoupling paths and all 48 local capacitor ground returns on the motion card remain intact. USB routing now uses two signal vias per connector-to-MCU path (five physical data vias across the reversible branches) with a local ground reference beneath its connector/ESD launch; see the [USB review](docs/usb-routing-review.md). See [validation](docs/validation.md), [routing](docs/layout-front.svg), [power plane](docs/power-plane.svg), [decoupling](docs/decoupling-review.md), and [reverse assembly view](docs/host-adjacent-back.png).

These are development designs. The assembly uses nominal mating-model placement; physical seating, plugs and cable access need verification. Begin encoder SPI at 1 MHz and validate the actual harness before using the original 8 MHz rate. Firmware consolidation is outstanding; configuration headers are included, not binaries.

The host 5 V mux has a **shared 2.5 A limit**. Heater, pump, sensors, host and logic must fit within that total with margin. The source heater estimates 1.4 A; rotation/pump currents remain unspecified in the checked upstream repository. See [load limits](docs/load-power-review.md), [logic supply](docs/power-budget.md), [connector fit](docs/connector-review.md) and [sources/licenses](licenses/). No fabrication release is claimed.
