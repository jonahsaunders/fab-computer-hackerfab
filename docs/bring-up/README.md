# First power on a Rev 1 backplane

Start here with the large board that has three long sockets. **Bring-up** means checking one part of a new assembly at a time. Your first milestone is a bare board with seven recorded voltage readings. After that, you can [make an LED blink and read a message on your PC](controller-debug.md).

[What current should the 24 V supply show?](supply-current.md) · [Which way do I plug in a card?](card-orientation.md) · [Find a problem by its symptom](troubleshooting.md) · [Test communication through the installed cards](card-links.md)

Use the [board bring-up checklist](functional-acceptance-checklist.md) to record the readings below and choose your next card. After flashing, [run the Windows test dashboard](dashboard.md) to see each result and save a report.

## 1. Set up your bench

Gather the assembled [Rev 1 backplane](https://github.com/jonahsaunders/fab-computer-hackerfab/tree/b026dd1613977d3e2c2fa096ce1b872e2afbed50), a bench supply with an adjustable current limit, a digital multimeter, insulated leads and a fine insulated grabber for small pads. Have someone experienced with the supply show you how to set its limit and turn its output off. Set the board on a clean, nonconductive surface. Leave the PC, plug-in boards and external equipment disconnected. [Parts and instruments](parts/README.md)

<img src="../images/backplane.png" width="540" alt="KiCad render of the assembled backplane, with three long empty sockets and the power connectors on its edge">

The side carrying the components faces you. Turn the board until the three sockets run left to right across the top, as on the map below. **J4** is the power input. **J4 pin 2**, also written **J4.2**, is the return point labeled **GND**. A **TP** is a test point. A **rail** is one of the voltages the board distributes.

<a name="find-the-probes"></a>

## 2. Locate the points before touching the board

![Front of the backplane with the input terminal, protected 24 V, 12 V, both sides of the 5 V mux, 3.3 V and 1.1 V marked](images/backplane.png)

[Open the full-size map](images/backplane.png). Look down on the **component side**, with the three DIN sockets at the top and the power terminals to the left. A dot marks the center of the indicated copper pad. For a terminal, use the corresponding accessible contact. The component-side view is mirrored relative to a view from the solder side. For a small SMD pad, attach an insulated fine grabber with all power removed or use a prewired test lead. Keep the probe from bridging the neighboring pad.

<a name="power-off--screen-for-shorts"></a>

## 3. Check the board with power disconnected

![Meter setup. Black lead in COM, red in V/Ω. Use DC volts to verify discharge, then ohms for the unpowered checks.](images/meter-setup.svg)

Leave the current sockets marked **A** or **mA** empty. If your meter has manual ranges, choose a DC voltage range that includes 24 V. [Meter controls and connections](https://www.fluke.com/en-us/learn/blog/digital-multimeters/how-to-measure-dc-voltage-with-a-digital-multimeter)

1. Remove all cards and unplug the 24 V input, USB, the external J5/J6 connections, programmers and loads. Disconnect independently powered instruments at both ends. Put the black lead in **COM** and the red lead in **V/Ω**. In DC volts, confirm each rail in the table has discharged to approximately 0 V before switching to resistance. Follow the meter manufacturer's discharge instructions. [Fluke meter manual](https://assets.fluke.com/manuals/15b17b__umeng0300.pdf)
2. Touch the probes together in Ω mode. Record the lead resistance. Clip black to **host J4 pin 2**. Confirm continuity to **J5 pin 2** and **J6 pin 2**. If it fails, check the pin numbering and the black clip before measuring any rail.
3. Measure from each red point below to J4 pin 2. Watch the reading settle and record the resistance. Input capacitors can draw a brief charging current from the meter. If a reading stays near the shorted-lead value, reverse the probes and compare with a known-good bare board of the same revision if available. Hold power off while an apparent short remains unexplained. The design supplies no universal resistance cutoff, and an MCU core rail can read low. A continuity beep alone cannot establish a rail-to-ground short.
4. Meter directly across **F1's two ends**. A good fuse should read close to the lead resistance. Inspect the input protection, buck inductors, polarized parts, solder bridges and header orientation. Where adjacent pins were reworked, check rail-to-rail resistance against the schematic. The two ends of a fitted fuse or inductor normally have low DC resistance. A passing resistance screen only clears the board for a current-limited power trial.

<a name="power-on--measure-dc-voltage"></a>

## 4. Apply power and measure each rail

![Bench supply wiring. With output off, connect positive to J4 pin 1 and return to J4 pin 2. Leave cards and USB disconnected.](images/first-power.svg)

1. Switch the meter back to **DC volts**. With the board disconnected, set the supply to **24.0 V** and its current limit to **0.10 A (100 mA)** using the supply's instructions. Disable its output before connecting anything. The limit is the starting setting for this bare-board trial. The estimated **settled draw is 15–40 mA (0.015–0.040 A)** with USB unplugged. Read the supply’s actual current once the voltage settles. [Example supply display and estimates for each card](supply-current.md)
2. Wire the supply **+** to **J4 pin 1** and **−** to **J4 pin 2**. Compare the printed labels with the diagram. Keep J5 and J6 empty. With the output still off, clip the meter's black lead to **J4 pin 2** and place the red lead on **TP10**.
3. Enable the output. Record the supply's actual voltage and current. The meter at TP10 should read close to **+24 V**. If the sign is negative, the voltage is unstable, something heats unexpectedly, or the supply stays in current limit (**CC**), switch the output off. Check the wiring, ground clip and unpowered readings before trying again. [How a bench supply indicates current limiting](https://www.keysight.com/blogs/en/tech/educ/2023/bench-power-supply)
4. Continue down the table in order. Keep black on J4 pin 2. For small pads such as **C37 pad 1**, turn the output off, disconnect the supply and verify discharge before moving the insulated grabber. Reconnect power to read volts. Record the first point outside its range and switch off before investigating.

| Red probe | Rail | Proposed bench reading | If the reading is wrong |
| --- | --- | --- | --- |
| TP10 | Raw input, `+24V` | Approximately the measured 24 V supply voltage | Check input polarity, J4 contact, ground clip and supply mode. |
| TP11 (also TP1) | Protected input, `+24V_P` | Close to TP10 at idle | If TP10 is good, power off and trace F1 and protection MOSFET Q1. |
| J5 pin 1 | `+12V` output | 11.4–12.6 V | Verify protected input first, then inspect the 12 V buck and its load. |
| C37 pad 1 | 5 V buck before mux U6 | 4.75–5.25 V | If TP11 is good, inspect the 5 V buck path. Use the labeled capacitor pad. |
| TP9 (also J6 pin 1) | Shared `+5V` after U6 | 4.75–5.25 V | If C37.1 is good, check U6, its input selection and downstream load. |
| TP5 | Host `+3V3` | 3.14–3.47 V | If TP9 is good, inspect U3 and the 3.3 V load. |
| TP8 | RP2350B `+1V1` | About 1.1 V at default core setting | Verify TP5 first, then inspect the U5 core regulator and L3. |

These voltage windows are proposed first-article screens. The core value depends on the firmware voltage setting. Disconnect on wrong polarity, sustained current limit, unexpected heating, or unstable voltage. Record the first rail that fails. Additional rails may collapse because that rail feeds them.

<a name="add-one-card-at-a-time"></a>

## 5. Record the result and choose your next test

Copy the table into your bench notes. For every point, write its label, settled resistance (including Ω or kΩ), measured voltage and whether it matched. Record the actual supply current for the whole configuration. For example, copy `TP9 | ___ Ω | ___ V | pass / investigate`. Keep expected values separate from your own measurements.

Once all seven rows pass, start the [bare-backplane blink and serial tests](controller-debug.md). If you are adding cards, choose the [motion and encoder guide](../../daughterboards/micromanipulator/README.md#bring-up) or [sputtering guide](../../daughterboards/sputtering/README.md#bring-up) and use its slot and probe maps.

1. Switch off the supply, remove USB and verify discharge. Resistance-screen the new **unplugged** card at the points on its map. Follow the [card insertion diagram](card-orientation.md). Face its components toward the “FAB Backplane” logo and seat the plug evenly. Fit only that card with its external loads still unplugged.
2. Reapply the host supply. Recheck the host rails, the card's incoming and locally regulated rails, and total idle current. If a rail collapses, switch off, remove the card, repeat the bare-host test and compare the card's rail-to-ground readings. Check slot alignment and the card branch feeding the failed point.
3. Add the second card only after the first passes. Reconnect instruments and actuators according to the individual system guide. The shared U6 path has a 2.5 A continuous ceiling across host and loads. Check actual load currents during commissioning. [Rev 1 design and order files](../manufacturing/README.md)

Record board ID, revision, firmware, card/slot population, lead resistance, black reference, red pad, settled Ω, measured V, supply current and result for each configuration. The maps were checked against pad centers and net names in the [Rev 1 fabrication plots](https://github.com/jonahsaunders/fab-computer-hackerfab/tree/b026dd1613977d3e2c2fa096ce1b872e2afbed50/docs/manufacturing) and KiCad schematics. Physical measurements are pending.
