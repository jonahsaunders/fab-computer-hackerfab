# Rev 1 functional tests and CMU port

These tools target the [ordered Rev 1 design at b026dd1](https://github.com/jonahsaunders/fab-computer-hackerfab/tree/b026dd1613977d3e2c2fa096ce1b872e2afbed50). Verify the assembly marking and card population before applying its pinouts. The nanopositioner here is the three-motor CMU MicroManipulatorStepper with MT6835 magnetic encoders.

[Backplane first power](../../docs/bring-up/README.md) · [Sputtering procedure](../../daughterboards/sputtering/README.md#bring-up) · [Nanopositioner procedure](../../daughterboards/micromanipulator/README.md#bring-up) · [Part lists](../../docs/bring-up/parts/README.md)

## Run the checks

From the repository root, change to `tools/bringup`, then run the protocol tests using Python 3.9 or later.

```sh
python functional_test.py selftest
```

For bench work, install Arduino CLI on PATH and install the PC serial library. The build helper installs the pinned Arduino-Pico core with the install flag. Building the USB matcher role also installs Pico PIO USB. Each firmware image goes in its own build directory. Follow the individual guide to select the correct programming port and role.

```sh
python -m pip install pyserial==3.5
python build_firmware.py --install sputter_host matcher_host
python build_firmware.py --install nano_host nano_card xyz_bridge cmu_xyz
python functional_test.py --help
```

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
- **Verification.** The Python protocol tests and simulated test-runner transactions were exercised. The guides derive connector details from the ordered boards' KiCad schematics. The target compiler and physical boards were unavailable. This directory contains source for six firmware roles. Build the selected roles and record physical acceptance independently for each assembly.
