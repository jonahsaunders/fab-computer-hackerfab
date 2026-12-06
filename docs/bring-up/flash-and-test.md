# Flash and test your first FAB board

Use this guide with the **five ordered Rev 1 PCBs** and a Windows 10 (version 1903 or later) or Windows 11 PC. You will copy a small program onto a board, then plug in a USB cable to check its reply. The backplane and the motion controller store programs. The other three plug-in boards use a controller on the backplane or motion board.

For a worked PC example, [copy the serial image and watch the board answer](controller-debug.md#4-flash-the-serial-program-and-read-it-on-windows), or [edit and compile your own program on Windows](controller-debug.md#change-the-program-on-your-pc).

## 1. Get the kit and identify your board

**[Download the Windows USB bring-up kit (ZIP)](../../downloads/FAB-Rev1-USB-Bringup.zip?raw=1)**. The top folder contains the three first-test firmware files, the separate matcher USB firmware, **Test-a-board.cmd** and **Check-card-links.cmd**. After individual boards respond, [check communication through the installed cards](card-links.md). The **diagnostics** folder contains four more firmware files and the **Read-serial.cmd** viewer. To see an LED blink and your board print its name before the functional checks, follow the [controller debug guide](controller-debug.md). You do not need to install Arduino, Python or a driver package to use the kit on a standard Windows PC.

1. In **Downloads**, right-click the ZIP and open **Properties**. If Windows shows an **Unblock** checkbox, select it and click **OK** after confirming you downloaded the kit from this repository.
2. Right-click the ZIP, choose **Extract All**, then **Extract**. Keep the files together in the extracted folder. File Explorer may hide extensions such as `.uf2` and `.cmd`. Turn on **View → Show → File name extensions** in Windows 11, or **View → File name extensions** in Windows 10.
3. Get a USB cable that has transferred files before. A charging-only cable can power a light while leaving the PC unable to see the board.

**Before the first power-up of a new assembly**, have someone familiar with bench supplies complete the [bare-backplane rail checks](README.md) before connecting the host to your PC. Flash the qualified bare host first. When adding a card, follow the [motion and encoder](../../daughterboards/micromanipulator/README.md#bring-up) or [sputtering](../../daughterboards/sputtering/README.md#bring-up) rail checks before testing the installed card over USB. Remove **both USB and external power** before inserting or removing a card or changing a fixture. Match the slot and the component face to the [card insertion diagram](card-orientation.md). Leave motors, heaters, pumps and process loads disconnected for the first flash. The Alicat and encoder checks below can use bench fixtures.

| PCB in your hand | Where the PC cable goes | What to flash |
| --- | --- | --- |
| **Backplane** — the large board with three long sockets | **J7** on the backplane | Start with **nano_host.ino.uf2** for a bare backplane or a motion/splitter setup. Use **sputter_host.ino.uf2** for either sputtering card. |
| **Motion controller** — has motor connectors and its own USB-C | **J18** on the motion card, installed in **J1** of a powered backplane | Flash **nano_host.ino.uf2** to the bare backplane first. Then flash **nano_card.ino.uf2** to the motion card. The cable on J18 alone cannot power the card. |
| **Pump/gauge/USB** — screw terminals and USB-C | **J7** on the backplane, with the card in **J1** | Flash **sputter_host.ino.uf2** to the backplane. Leave the card's **J4** free because it supplies USB to the matcher. Never connect the PC to J4. |
| **Alicat** — two nine-pin instrument connectors | **J7** on the backplane, with the card in **J2** | Flash **sputter_host.ino.uf2** to the backplane. Both RS-232 test endpoints are needed for a two-port pass. |
| **Encoder splitter** — three six-pin sensor connectors | **J7** on the backplane, with motion in **J1** and splitter in **J3** | Use **nano_host.ino.uf2** on the backplane and **nano_card.ino.uf2** on motion. The splitter routes signals to three sensors. |

## 2. Find the two buttons

**BOOT** asks the chip to start in file-copy mode. **RESET** (also called **RUN**) restarts it. The two boards use opposite switch numbers. Work on one USB-connected controller at a time so you know which board appears on your computer.

![Backplane component-side map. J7 is on the bottom edge. SW1 is BOOT, below SW2, which is RESET.](images/flash-backplane.svg)

![Motion component-side map. J18 is on the left edge. SW2 is BOOT, down and right of SW1, which is RESET.](images/flash-motion.svg)

Match the connector shape and printed switch numbers to the illustrations. For more detail, open the [backplane board view](../images/backplane.png) or the [motion board view](../../daughterboards/micromanipulator/docs/board-3d.png).

## 3. Make the board appear as a drive

1. Start with the qualified **bare backplane** for its first flash. Connect the PC to **J7**. For the motion board, switch all power off, fit it into **J1** of the already-flashed backplane, restore backplane power, then connect the PC cable to motion **J18**.
2. Open **File Explorer → This PC**. If a new **RP2350** drive is already visible, go to step 4 below to identify it. Otherwise, leave the USB cable connected and find the two buttons on the board you are flashing.
3. **Press and hold BOOT. Keep holding it while you press and release RESET. Then release BOOT.** Wait a few seconds for Windows.
4. Look for the new removable drive, normally named **RP2350**. Its letter varies. Open it and look for **INFO_UF2.TXT**. This is the board's built-in loader. If no new drive appears, stop here and use the troubleshooting table below.

## 4. Copy one file

**Flashing replaces the program on the selected controller.** Choose the filename from the PCB table above. For example, the file for the motion card is **nano_card.ino.uf2**.

![File Explorer example. Copy nano_card.ino.uf2 from the extracted kit and paste it into the RP2350 drive.](images/flash-copy.svg)

1. In the extracted kit, click the single matching **.uf2** file and press **Ctrl+C**.
2. Open the **RP2350** drive and press **Ctrl+V**. Leave power and USB connected during the copy.
3. When the transfer finishes, the drive normally disappears by itself. The controller restarts and Windows should give its firmware a **COM port**, the name Windows uses for a serial connection. The board checker will look for it.
4. If you are building a motion setup, repeat the button-and-copy steps on the **other controller** using its own cable port and UF2 file. A change between motion and sputtering roles requires flashing the corresponding host file to the backplane again.

## 5. Test one PCB

1. Unplug the **PC data cable** from the target. If a card needs installing, first remove **all** power, fit the card in the slot from the table, and restore its qualified supply. Keep the motion card powered by the backplane whenever using J18.
2. In the extracted kit, double-click **Test-a-board.cmd**. Type the number beside your PCB, then press **Enter**.
3. When the window says **Watching USB**, plug the PC data cable into the connector it names. Leave the window open. The checker sends read commands and prints what answered. A splitter test also asks you to turn each sensor magnet by hand.

| Selected test | What a pass establishes | What you need to observe it |
| --- | --- | --- |
| Backplane | J7 carries USB data and the host identifies its running firmware. | Bare, qualified backplane. A rail or slot still needs its own check. |
| Motion | The motion MCU identifies itself on J18 and returns the endstop bit and two raw input readings. | Powered backplane and motion card. Raw readings do not establish calibrated voltages or prove any output can drive a load. |
| PumpGauge | The host gets a conversion from the plug-in card's gauge ADC. | Pump/gauge card in J1. A gauge, pump and matcher can stay unplugged. Test voltage accuracy, RS-485 and the matcher USB port with the [sputtering procedure](../../daughterboards/sputtering/README.md#bring-up). |
| Alicat | Both ports return numeric telemetry, unit ID **A**, and the expected gas (**Ar** at card J2, **O2** at J3). | Two validated RS-232 fixtures or matching controllers, configured as documented at 19200 baud. Without endpoints you will get **INCONCLUSIVE**. See the [connector and fixture instructions](../../daughterboards/sputtering/README.md#bring-up) before connecting anything to the powered DB9 ports. |
| EncoderSplitter | Each splitter port returns valid MT6835 frames and tracks movement on its own channel while the other two stay still. | Three known-good MT6835 sensors and independently movable magnets. Type **READY** only with this fixture fitted. With no fixture, press Enter for **NEEDS FIXTURE**. See the [encoder wiring map](../../daughterboards/micromanipulator/README.md#bring-up). |

An example that confirms the **bare backplane** is communicating looks like the line below.

```text
[COM4] PASS - backplane J7 and host firmware responded (FAB1 NANO_HOST).
```

## If something looks different

[Look up USB symptoms](troubleshooting.md#usb-and-flashing) · [Look up a plug-in card or fixture error](troubleshooting.md#plug-in-cards)

| What you see | What to do next |
| --- | --- |
| No drive or **NO NEW MATCHING USB DEVICE** | Check the PC port and cable with a known data device. Verify J7 or powered J18, repeat BOOT and RESET, then look in **This PC** again. Check the rail measurements if the board stays invisible. |
| **BOOTSEL** while the checker is waiting | The PC can see the bootloader. Copy the correct UF2 and wait for the board to restart. The checker can continue watching during the copy. |
| The drive disappears after copying | This is the expected reboot. Run the checker to confirm the new program. If the drive returns repeatedly, release BOOT and recheck the file, PCB and power. |
| **SETUP**, wrong role or no recognized identity | Check which board the cable reaches. Use a bench image from this kit. The XYZ bridge and CMU operating firmware use another protocol. Repeat the flash for the selected board. |
| Port busy, or the checker reports **CHECK STOPPED** | Close any Arduino Serial Monitor or other checker window, then retry. For an encoder message, check the named sensor, its cable and magnet. |
| **FAIL**, **INCONCLUSIVE** or **NEEDS FIXTURE** | Read the detail after the status. Check the slot, required instrument or fixture, power and firmware for that row before declaring the PCB faulty. |
| Windows blocks the launcher | Check that the ZIP came from this repository, unblock it in Properties, and extract it again. On a managed PC, follow your organization's script policy. |

To check a known port without reconnecting, open PowerShell in the extracted folder and run `.\fab_usb_status.ps1 -Board Motion -Port COM4`, replacing the board and COM number. For a continuous identity-only watch, run `.\fab_usb_status.ps1`. The [firmware sources and build instructions](../../tools/bringup/README.md) are available if you want to rebuild the images.
