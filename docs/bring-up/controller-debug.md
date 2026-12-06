# Blink a light and read a message from your first controller

You can answer two questions before adding any equipment. Does the chip run a program? Its LED will blink. Can it send data to your computer? Its name and a rising count will appear on screen. Try the **backplane first**. The motion controller is the only other Rev 1 board with its own microcontroller.

## 1. Get the files

[Download the Windows USB bring-up kit (ZIP)](../../downloads/FAB-Rev1-USB-Bringup.zip?raw=1). In Downloads, right-click the ZIP, choose **Properties**, and select **Unblock** if Windows offers it and you recognize the download. Choose **Extract All**, then open the extracted folder. Open **diagnostics** inside it. If you see only three firmware files and no diagnostics folder, download and extract the linked kit into a fresh folder.

![Two folder views showing the diagnostics folder in the extracted kit and its four UF2 files and serial reader.](images/debug-kit.svg)

A **UF2** is the ready-to-copy program for a board. The **.ino** link in each row opens the human-readable Arduino sketch in the repository. The four sketches live in `tools/bringup/firmware/`, each in a folder matching the sketch name. You can run both tests without installing Arduino or Python.

| Board and PC socket | Test | File to copy from `diagnostics/` | Source script |
| --- | --- | --- | --- |
| Backplane **J7** | Blink D9 | `backplane_blink.ino.uf2` | [backplane_blink.ino](../../tools/bringup/firmware/backplane_blink/backplane_blink.ino) |
| Backplane **J7** | Print over USB | `backplane_serial.ino.uf2` | [backplane_serial.ino](../../tools/bringup/firmware/backplane_serial/backplane_serial.ino) |
| Motion **J18** | Blink D3 | `motion_blink.ino.uf2` | [motion_blink.ino](../../tools/bringup/firmware/motion_blink/motion_blink.ino) |
| Motion **J18** | Print over USB | `motion_serial.ino.uf2` | [motion_serial.ino](../../tools/bringup/firmware/motion_serial/motion_serial.ino) |

## 2. Find your USB socket, buttons and LED

**Backplane.** Complete the [first-power checks](README.md) with someone familiar with a bench supply. Leave the three card sockets empty. Connect a known USB **data** cable from the PC to **J7**. With the sockets at the top, find the tiny LED marked **D9** just right of the BOOT button. D10 sits just above it.

![Backplane component side. J7 is at the bottom. SW1 is BOOT, SW2 is RESET, and marker 4 points to D9, the lower of the two adjacent LEDs.](images/flash-backplane.svg)

**Motion controller.** First load `nano_host.ino.uf2` from the kit's top folder onto the bare backplane using the copy steps below. This prepares the host to share its connections with the motion card. Remove USB and 24 V, verify discharge, and complete the [unpowered and powered motion-card checks](../../daughterboards/micromanipulator/README.md#motion-controller-probe-map) with **only motion in host J1**, the socket nearest the host chip. Face the motion card’s white motor sockets toward the “FAB Backplane” logo. [See the insertion diagram](card-orientation.md). Leave motors, heater, vacuum and sensors unplugged. With power restored through the backplane, connect the PC to **motion J18**. The motion card needs backplane power even while USB is connected.

![Motion component side. J18 is on the left edge. SW2 is BOOT, SW1 is RESET, and marker 4 points to D3, level with RESET.](images/flash-motion.svg)

The pump/gauge, Alicat and encoder splitter boards use the [individual board checks](flash-and-test.md#5-test-one-pcb). Keep the PC cable away from **pump/gauge J4**, which supplies USB power to an instrument.

## 3. Flash the blink program

Flashing replaces the program on the controller connected to the PC. Connect only the USB cable for the controller you are testing.

1. Open **File Explorer → This PC**. On the board, **hold BOOT**, tap and release **RESET**, then release **BOOT**. A new drive called **RP2350** should appear. Open it and find **INFO_UF2.TXT**. The drive letter can vary.
2. In the extracted **diagnostics** folder, select the **blink** UF2 from your board's row above. Press **Ctrl+C**, open the **RP2350** drive, and press **Ctrl+V**. Keep power and USB connected until the copy finishes. The drive will normally disappear as the board restarts.
3. Watch **D9** on the backplane or **D3** on motion for three cycles. Expect **half a second on, half a second off**. Record which LED you saw. A steady power light elsewhere on the board can stay on throughout the test.

## 4. Flash the serial program and read it on Windows

1. Repeat the BOOT/RESET sequence on the **same controller**. This time copy its **serial** UF2. Wait for the RP2350 drive to disappear.
2. Right-click **Start → Device Manager**. Expand **Ports (COM & LPT)**. To identify the board, unplug just its PC data cable, see which COM entry disappears, and plug the cable back into the same socket. Read the returning port name, for example **COM4**.
3. In **diagnostics**, double-click **Read-serial.cmd**. At the prompt, type your port name and press **Enter**. Keep the window open. Expect a new line about once a second. Your first number may differ.

| Backplane on J7 | Motion controller on J18 |
| --- | --- |
| `FAB backplane J7 \| heartbeat 1` | `FAB motion J18 \| heartbeat 1` |
| `FAB backplane J7 \| heartbeat 2` | `FAB motion J18 \| heartbeat 2` |

4. Once you see the correct board name and two increasing numbers, close the reader. This checks the controller and its USB connection. Use the rail measurements and board-specific tests to check the rest of the assembly.

## 5. Restore the program for your setup

Repeat the BOOT/RESET and copy procedure, this time using a UF2 from the **top folder** of the extracted kit. Choose **nano_host.ino.uf2** for the bare backplane or the motion/encoder system, **sputter_host.ino.uf2** for the backplane in the sputtering system, and **nano_card.ino.uf2** for the motion controller. Once each controller in your setup has its intended program, follow [Test one PCB](flash-and-test.md#5-test-one-pcb) and open **Test-a-board.cmd** in the top folder.

## If the test stops here

[LED and serial problems with fixes and expected results](troubleshooting.md#led-and-serial-tests) · [USB drive and flashing problems](troubleshooting.md#usb-and-flashing)

| What you see | What to try |
| --- | --- |
| No RP2350 drive | Try a cable that has transferred files. Match J7 or powered J18 and both switch numbers to the diagram. Repeat the button sequence. |
| Drive disappears but the LED stays steady or dark | Verify the **blink** filename, USB socket and exact LED label. On motion, check backplane power. Repeat the blink copy before moving on. |
| Reader lists no ports | Check that the serial UF2 finished copying and the board has rebooted. Check Device Manager while reconnecting the data cable. |
| Port busy or no lines | Close the board checker and any other serial monitor. Match the disappearing COM entry and the serial UF2 to this board, then reopen the reader. |
| The name belongs to the other board | Use the map to identify the socket and reload the matching serial UF2. The name comes from the firmware file you copied. |
| Board checker reports an unrecognized program | Restore the first-test UF2 in step 5 before running the checker. |

On the ordered Rev 1 boards, the backplane LED is wired from GPIO34 through R53 to D9, and the motion LED from GPIO25 through R9 to D3. Each lights when its pin goes high. [Backplane design](../../hardware/backplane/HackerfabBackplane.kicad_pcb) · [Motion design](../../daughterboards/micromanipulator/hardware/daughterboard/FabNanoDaughterboard.kicad_pcb)

The Windows reader lives beside its launcher in the kit. [Reader source](../../tools/bringup/read_serial.ps1) · [Launcher source](../../tools/bringup/Read-serial.cmd) · [Build these sketches yourself](../../tools/bringup/README.md#build-firmware)
