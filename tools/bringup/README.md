# Rev 1 functional tests and CMU port

These tools target the [ordered Rev 1 design at b026dd1](https://github.com/jonahsaunders/fab-computer-hackerfab/tree/b026dd1613977d3e2c2fa096ce1b872e2afbed50). Verify the assembly marking and card population before applying its pinouts. The nanopositioner here is the three-motor CMU MicroManipulatorStepper with MT6835 magnetic encoders.

[Backplane first power](../../docs/bring-up/README.md) · [Sputtering procedure](../../daughterboards/sputtering/README.md#bring-up) · [Nanopositioner procedure](../../daughterboards/micromanipulator/README.md#bring-up) · [Part lists](../../docs/bring-up/parts/README.md)

## Where to find the scripts

| What you want to do | Source in this folder | What a first-time user opens |
| --- | --- | --- |
| Run the tests in one window and save a visual report | [Launcher](Board-test-dashboard.cmd) · [GUI](board_test_gui.ps1) · [Board runner](dashboard_worker.ps1) · [Fixture suite adapter](dashboard_functional.py) | Double-click **Board-test-dashboard.cmd** in the kit's top folder. [Illustrated walkthrough](../../docs/bring-up/dashboard.md) |
| Blink a board LED | [Backplane](firmware/backplane_blink/backplane_blink.ino) · [Motion](firmware/motion_blink/motion_blink.ino) | Matching `*_blink.ino.uf2` in the USB kit's **diagnostics** folder |
| Print a heartbeat over USB | [Backplane](firmware/backplane_serial/backplane_serial.ino) · [Motion](firmware/motion_serial/motion_serial.ino) | Matching `*_serial.ino.uf2`, then **diagnostics/Read-serial.cmd** |
| Read those messages on Windows | [Read-serial.cmd](Read-serial.cmd) · [read_serial.ps1](read_serial.ps1) | Double-click the launcher after flashing the serial image |
| Check communication across assembled cards | [check_card_links.ps1](check_card_links.ps1) · [Check-card-links.cmd](Check-card-links.cmd) | Double-click **Check-card-links.cmd** in the top folder and follow the [card communication guide](../../docs/bring-up/card-links.md) |
| Run an individual PCB check | [Test-a-board.cmd](Test-a-board.cmd) · [fab_usb_status.ps1](fab_usb_status.ps1) | Restore the board's first-test firmware, then open **Test-a-board.cmd** in the kit's top folder |
| Run the instrumented bench tests | [functional_test.py](functional_test.py) | Follow the relevant system guide below |

[Illustrated LED and serial walkthrough](../../docs/bring-up/controller-debug.md)

## First-time USB flashing and individual PCB tests

[Illustrated Windows tutorial](../../docs/bring-up/flash-and-test.md) · [Download compiled UF2s and the double-click checker](../../downloads/FAB-Rev1-USB-Bringup.zip?raw=1) · [PowerShell source](fab_usb_status.ps1)

The kit targets backplane J7 and powered motion J18. Select a PCB in `Test-a-board.cmd`. Other cards are reached through J7 using the slots and fixtures in the tutorial. With a known COM port, `./fab_usb_status.ps1 -Board Backplane -Port COM4` runs one test. Its exit code is 0 for a pass and 1 for an incomplete or failed check. Running the script without arguments watches for newly attached boards and reports bench firmware identity.

## Download and first run

**[Download the Rev 1 software (ZIP)](https://github.com/jonahsaunders/fab-computer-hackerfab/raw/refs/heads/main/downloads/FAB-Computer-Rev1-software-f94e7d8.zip)** · [Browse the current firmware](firmware) · [Python downloads](https://www.python.org/downloads/)

The archive contains the Python scripts and the six firmware roles from [source revision `f94e7d8`](https://github.com/jonahsaunders/fab-computer-hackerfab/tree/f94e7d840a1602cfc4107908a744096088c2e1f5/tools/bringup). Extract the ZIP and open the folder containing `functional_test.py`. If you cloned the full repository, enter `tools/bringup` instead. Use Python 3.9 or later.

```sh
python functional_test.py selftest
```

This offline check runs six protocol tests using the Python standard library. Install `pyserial` when you are ready to connect to the board over USB.

```sh
python -m pip install pyserial==3.5
```

## Build firmware

Install [Arduino CLI](https://arduino.github.io/arduino-cli/latest/installation/) and confirm `arduino-cli version` runs in your terminal. From the same software folder, run the build for your system. The helper installs the pinned Arduino-Pico core and adds Pico PIO USB when building the matcher role.

| System | Build command |
| --- | --- |
| Controller diagnostics (current repository, from `tools/bringup`) | `python build_firmware.py --install backplane_blink backplane_serial motion_blink motion_serial` |
| Sputtering | `python build_firmware.py --install sputter_host matcher_host` |
| Nanopositioner | `python build_firmware.py --install nano_host nano_card xyz_bridge cmu_xyz` |

The build writes each UF2 to `build/<role>/<role>.ino.uf2`. Use the system guide to match the role to the board and USB port before flashing. The USB kit includes compiled `nano_host`, `nano_card`, `sputter_host` and `matcher_host` images. The four blink and serial images are in its **diagnostics** folder. Build the remaining roles from source. Physical acceptance requires the target hardware.

## Run the checks

| Test suite | PC connection | Required evidence |
| --- | --- | --- |
| sputter | Backplane J7, sputter_host | Three isolated reference voltages, pump speed reply and both gas controller replies. Use three external adapters with serial_fixture.py or the specified instruments. |
| sputter-live | Backplane J7, sputter_host | Actual gauge in its normal measurement range, pump actual-speed telegram and both gas labels. |
| matcher | Backplane J7, matcher_host | Two advancing matcher USB CDC records via J4 on the pump card. |
| nano | Backplane J7, nano_host and nano_card | Slot UART and I²C identity, endstop switch, two ADC readings and four separately moved, CRC-valid encoders. |
| outputs | Motion J18, nano_card | Scope-observed amplitude, polarity, duration and idle level across prewired dummy loads for all twelve output channels. |
| xyz | Backplane J7, xyz_bridge and cmu_xyz | CMU M50 and M51 responses with a measured change on the uncoupled first joint sensor. |

Each hardware suite takes the port, board ID and a new JSON report filename. Use the per-system guides for the exact sequence. A failed measurement stops the run and is included in the report. Replace COM4 with the actual port, such as /dev/ttyACM0 on Linux.

```sh
python functional_test.py sputter --port COM4 --serial-number SP01 --report SP01-fixture.json
```

## Software port and open commissioning work

- **Sputtering.** The [CMU pressure controller](https://github.com/hacker-fab/Sputtering-Controls/tree/f35bffbb083644ea8d6c72212eb9dc6229ac0bb2) supplies the pump telegram and gas protocol baseline. The new host reads the differential ADS1115 gauge input. Pressure replay operates on two-second voltage recordings and exports proposed flow adjustments. The matcher image reads the [original matcher telemetry](https://github.com/hacker-fab/impedance-matcher/tree/11d9230cb22115130d1356c8dda31cf37bfe2770). RF operation, evacuation sequencing and live closed-loop gas commands remain outside the demonstrated port.
- **Nanopositioner.** The directory contains the [CMU XYZ code at fa9a1f8](https://github.com/hacker-fab/MicroManipulatorStepper/tree/fa9a1f8e6d5365c6d5d5f31054d4f2c95aff8f6a) under firmware/libraries/FabStage, alongside its upstream license. The port changes pin assignments, SPI configuration, backplane UART handling, command reporting and driver-enable behavior. The default build exposes readback with XYZ drive disabled. Powered joint calibration, homing, travel and repeatability require the installed stage. The bench image covers the tool I/O. Rotation homing, live heater/vacuum regulation and the full tool protocol still require integration.
- **Verification.** The Python protocol tests and simulated test-runner transactions were exercised. The guides derive connector details from the ordered boards' KiCad schematics. The USB kit build compiles the three first-test roles, the separate matcher host and all four controller diagnostics with the pinned target core. Physical board acceptance remains outstanding. Build the selected roles and record physical acceptance independently for each assembly.
