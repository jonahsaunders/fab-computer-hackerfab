# Check communication between the Rev 1 cards

Plug the PC into **J7 on the backplane** and run **Check-card-links.cmd**. The checker sends a question down each populated communication path and checks the reply. You can start with just the backplane and motion card to test the slot’s UART (serial) and I²C (two-wire bus). Add sensors when you want to check SPI.

## Set up the bench

1. Complete the [first-power checks](README.md) and [seat the cards in the indicated slots](card-orientation.md). Switch off and disconnect 24 V and USB before changing cards, wiring, fixtures or cable orientation. Leave motors, heaters and other actuators disconnected. For sputtering, keep RF inhibited and process gas isolated. Use read-only test fixtures or place the actual equipment under local lab control. The Alicat ports have a custom powered pinout. Use the [documented breakout and fixture wiring](../../daughterboards/sputtering/README.md#wire-the-instruments).
2. [Download the Windows USB kit](../../downloads/FAB-Rev1-USB-Bringup.zip?raw=1), right-click the ZIP and choose **Extract All**. If Windows marks the download as blocked, check it came from this repository and follow the [Windows setup instructions](flash-and-test.md#1-get-the-kit-and-identify-your-board). If the launcher is missing, extract the current ZIP into a fresh folder.
3. Flash the bench firmware shown below. All four named UF2s are in the **top folder** of the kit. The [illustrated PC programming guide](flash-and-test.md) shows which buttons to press and where to copy each file. The blink and serial heartbeat programs serve a different test. Leave the PC cable on **host J7** for every phase here.

| Choose in the launcher | Cards in host slots | Firmware to copy before this phase |
| --- | --- | --- |
| **1 · Nano** | Motion in J1. Add the splitter in J3 for its three sensors. | Flash **nano_host.ino.uf2** to the bare host at J7 first. Flash **nano_card.ino.uf2** to powered motion at J18, then move the PC cable back to J7. |
| **2 · Sputter** | Pump/gauge/USB in J1, Alicat in J2 | **sputter_host.ino.uf2** on host J7 |
| **3 · Matcher** | Pump/gauge/USB in J1, with an RF-disabled, logging matcher or streaming USB CDC fixture on the card’s J4 | **matcher_host.ino.uf2** on host J7. Restore **sputter_host.ino.uf2** after this phase. The PC stays on J7. |

## Run it

1. Close **Read-serial.cmd**, **Test-a-board.cmd** and other serial monitors so the checker can open the port.
2. In the extracted kit’s top folder, double-click **Check-card-links.cmd**. Choose a phase and type the Windows port name for host J7, such as **COM4**. To identify it, open **Device Manager → Ports (COM & LPT)** and watch which entry disappears and returns when you reconnect the J7 data cable. [Example Windows screen](images/pc-serial-reader.svg)
3. At each fixture prompt, type **Y** only if that endpoint is already connected and ready. Press **Enter** to skip it. With the motion card alone, skip **Splitter** and **Rotation**. You should still get independent results for the slot UART and I²C. For the splitter check, turn only the named sensor’s independent magnet and hold it in the new position before pressing Enter.
4. Read the result for **each link**. The launcher saves a dated `card-links-…json` file beside itself containing the port, phase, declared fixtures and results. For a complete sputtering communication record, run **both Sputter and Matcher** and keep both reports. To check both matcher USB-C orientations, power down, reverse the fixture cable and repeat Matcher.

For example, on a bench with only the host and motion card, **PASS** for the J1 UART and **PASS** for I²C mean those two connections answered independently. **NEEDS FIXTURE** for the three splitter ports means you can record the two passes now and come back with the sensors.

## What earns a pass?

| Path through the hardware | Evidence required |
| --- | --- |
| PC → backplane J7 | The expected host firmware identifies itself over USB. A wrong role blocks downstream probes. |
| Host J1 → motion over UART0 | A `CARD` request makes a round trip at 921600 baud and returns `FAB1 NANO_CARD`. |
| Host I²C0 → motion I²C1 | The host reads the card at address **0x10** and gets protocol version **1** and stopped state **3**. This check runs even if the slot UART fails. |
| Motion → shared backplane SPI0 → splitter J1, J2 and J3 | Three MT6835 sensors with independently movable magnets. For each chip select, a valid frame passes its error check (CRC) and sensor status, the selected angle changes, and the other two stay still. A static all-zero reply cannot pass the movement test. Motion is the SPI master. |
| Motion local SPI1 → optional rotation sensor J12 | The fourth MT6835 returns valid frames and its angle changes when its own magnet moves. This path stays on motion and its sensor cable. |
| Host I²C0 → pump/gauge card ADC | The ADS1115 at **0x48** accepts a conversion request and returns a signed 16-bit count. The gauge can stay unplugged. Voltage accuracy is checked separately. |
| Host J1 UART0 and direction signal → pump card J3 RS-485 | The connected pump or emulator returns a correctly addressed **001** P309 speed telegram with a valid checksum at **9600 baud**. Zero speed is a valid response. |
| Host J2 UART1 → Alicat card J2 RS-232 | The argon endpoint replies as **A**, with numeric telemetry labeled **Ar**, at **19200 baud**. |
| Host J2 PIO serial → Alicat card J3 RS-232 | The oxygen endpoint independently replies as **A**, with numeric telemetry labeled **O2**, at **19200 baud**. Both flow endpoints can be emulated. |
| Host PIO USB → pump card J4 → matcher | The separate matcher image returns two correctly formatted `VSWR_CSV` records with advancing device timestamps. USB enumeration alone is insufficient. Keep the PC away from pump card J4, which is the instrument-facing host port. |

The splitter routes SPI signals to the sensors. The two sputtering cards connect through the backplane host and have no direct peer protocol. Unused slot signals such as backplane SPI1 and I²C1 have no responding endpoint in these standard assemblies. To check continuity on unused contacts, use the [DIN contact map](../connector-pinout.md) with power removed. Rail voltages, individual parallel power contacts, and actuator outputs need their own electrical tests. [Encoder bus map](../../daughterboards/micromanipulator/docs/backplane-encoder-bus.md) · [Instrumented checks](../../tools/bringup/README.md#run-the-checks)

## If a row does not pass

| Result | What to do next |
| --- | --- |
| **FAIL** | Read the detail for that row. Check the named host image, slot, endpoint, wiring and power. If UART passes and motion I²C fails, check the motion card’s 3.3 V supply and the SDA/SCL path to 0x10. If one Alicat port fails, check that port’s gas label, unit ID, baud rate and wiring. |
| **BLOCKED** | Fix the upstream failure first. For example, encoder requests travel through the motion UART. Its failure leaves the SPI path untested. |
| **NEEDS FIXTURE** | Fit the named endpoint with power off and rerun. The available links still get tested. The phase remains **INCOMPLETE**. |
| **NOT FITTED** | The optional local rotation sensor was omitted. Its result does not affect the three splitter links. |

The script sends identification and telemetry requests. It does not command motion, set gas flow, or start a pump. Physical verification requires the populated boards and the declared endpoints.

## Run directly from PowerShell

Open PowerShell in the extracted kit or the repository’s **tools/bringup** folder. Replace **COM4** with the host port. Omit `-Fixtures` to run the checks that need only the cards. The splitter and rotation checks prompt for manual magnet movement. `-ReportPath` writes a new file and preserves any existing file with that name.

```powershell
.\check_card_links.ps1 -Setup Nano -PortName COM4 -Fixtures Splitter,Rotation -ReportPath nano-links.json
.\check_card_links.ps1 -Setup Sputter -PortName COM4 -Fixtures Pump,Argon,Oxygen -ReportPath sputter-links.json
.\check_card_links.ps1 -Setup Matcher -PortName COM4 -Fixtures Matcher -ReportPath matcher-links.json
```

The exit codes are **0** for a passing phase, **1** for failure and **2** for an incomplete phase. The offline regression tests use simulated serial replies. [Checker source](../../tools/bringup/check_card_links.ps1) · [Windows launcher](../../tools/bringup/Check-card-links.cmd) · [Offline tests](../../tools/bringup/tests/card_links.ps1)
