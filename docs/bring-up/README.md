# Backplane bring-up and rail checks

After the first-power checks, continue with the [illustrated USB flashing and individual board tests](flash-and-test.md).

Use this procedure for the five [ordered Rev 1 boards](https://github.com/jonahsaunders/fab-computer-hackerfab/tree/b026dd1613977d3e2c2fa096ce1b872e2afbed50). Start with the **bare backplane**. Then follow the [sputtering](../../daughterboards/sputtering/README.md#bring-up) or [nanopositioner](../../daughterboards/micromanipulator/README.md#bring-up) guide. Each has marked maps for its two plug-in cards.

## Find the probes

![Front of the backplane with the input terminal, protected 24 V, 12 V, both sides of the 5 V mux, 3.3 V and 1.1 V marked](images/backplane.png)

[Open the full-size map](images/backplane.png). Look down on the **component side**, with the three DIN sockets at the top and the power terminals to the left. A dot marks the center of the indicated copper pad. For a terminal, use the corresponding accessible contact. The component-side view is mirrored relative to a view from the solder side. For a small SMD pad, attach an insulated fine grabber with all power removed or use a prewired test lead. Keep the probe from bridging the neighboring pad.

## Power off · screen for shorts

1. Remove all cards and unplug the 24 V input, USB, the external J5/J6 connections, programmers and loads. Disconnect independently powered instruments at both ends. Put the black lead in **COM** and the red lead in **V/Ω**. In DC volts, confirm each rail in the table has discharged to approximately 0 V before switching to resistance. Follow the meter manufacturer's discharge instructions. [Fluke meter manual](https://assets.fluke.com/manuals/15b17b__umeng0300.pdf)
2. Touch the probes together in Ω mode. Record the lead resistance. Clip black to **host J4 pin 2**. Confirm continuity to **J5 pin 2** and **J6 pin 2**. If it fails, check the pin numbering and the black clip before measuring any rail.
3. Measure from each red point below to J4 pin 2. Watch the reading settle and record the resistance. Input capacitors can draw a brief charging current from the meter. If a reading stays near the shorted-lead value, reverse the probes and compare with a known-good bare board of the same revision if available. Hold power off while an apparent short remains unexplained. The design supplies no universal resistance cutoff, and an MCU core rail can read low. A continuity beep alone cannot establish a rail-to-ground short.
4. Meter directly across **F1's two ends**. A good fuse should read close to the lead resistance. Inspect the input protection, buck inductors, polarized parts, solder bridges and header orientation. Where adjacent pins were reworked, check rail-to-rail resistance against the schematic. The two ends of a fitted fuse or inductor normally have low DC resistance. A passing resistance screen only clears the board for a current-limited power trial.

## Power on · measure DC voltage

Switch the meter back to **DC volts**. With the supply output off, connect **+24 V to J4 pin 1** and return to **J4 pin 2**. Leave USB and cards disconnected. Set 24.0 V and start with a **0.10 A trial limit** on the bare host. This is a diagnostic starting setting. If it remains in constant current, shut off and investigate before increasing the limit. Record the supply terminal voltage and current. Keep the black lead on J4 pin 2 for the entire table.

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

## Add one card at a time

1. Switch off the supply, remove USB and verify discharge. Resistance-screen the new **unplugged** card at the points on its map. Fit only that card with its external loads still unplugged.
2. Reapply the host supply. Recheck the host rails, the card's incoming and locally regulated rails, and total idle current. If a rail collapses, switch off, remove the card, repeat the bare-host test and compare the card's rail-to-ground readings. Check slot alignment and the card branch feeding the failed point.
3. Add the second card only after the first passes. Reconnect instruments and actuators according to the individual system guide. The shared U6 path has a 2.5 A continuous ceiling across host and loads. Check actual load currents during commissioning. [Rev 1 design and order files](../manufacturing/README.md)

Record board ID, revision, firmware, card/slot population, lead resistance, black reference, red pad, settled Ω, measured V, supply current and result for each configuration. The maps were checked against pad centers and net names in the [Rev 1 fabrication plots](https://github.com/jonahsaunders/fab-computer-hackerfab/tree/b026dd1613977d3e2c2fa096ce1b872e2afbed50/docs/manufacturing) and KiCad schematics. Physical measurements are pending.
