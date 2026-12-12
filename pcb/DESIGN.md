# Main PCB — design notes

One through-hole carrier board behind the front panel. The panel parts plug into or solder onto its front face; everything else goes on its back face, inside the box behind. Status: **design agreed, not yet drawn.**

## Stack

Depths from the panel's front face, in mm (see `OpenSCAD/face_plate.scad`):

| Depth | What |
|---|---|
| 0–2 | Panel |
| 6.3–7.3 | ESP32 board, screen side forward, on the panel's M2 standoffs |
| 7.3–9.8 | ESP32's male header plastic |
| 9.8–18.3 | 8.5mm female sockets on the main PCB |
| 18.5–20.1 | Main PCB (0.2mm slack so the pins never bottom out) |
| 20.1– | Back-face parts, into the box |

The PCB sits on printed standoffs off the back of the panel. Its mounting holes are a little oversize, so it can line up with the ESP32's pins before the screws go in.

## Front face (towards the panel)

- **ESP32:** 2 × 1x15 female sockets, 2.54mm.
- **Encoders:** 2 × EC11 with a push switch, **30mm D shaft**, soldered to the PCB. The shaft goes through the 8mm panel hole with no nut, and the PCB and its standoffs take the push load. About 11.5mm of shaft sticks out in front.
- **Mic:** two 1x3 female sockets, 7.62mm apart, matching the INMP441's two header rows. The mic's own pins plug straight in, and the panel pocket locates the board. Fallback: male-to-male jumpers.
- **Toggles:** solder pads by the PCB's right edge, wired to the switch lugs: J9 (power, 2 pads) and J10 (mode, 3 pads). The lugs end at 17.6, too close to the PCB to solder straight in. The PCB stops short of the switches, which also leaves a way through for cables.

## USB (flashing from the back of the box)

- Parts: a USB-C plug and socket breakout kit.
  - The green plug board (16 × 8mm) goes in the ESP32's own port, with about 9.5mm sticking out.
  - The blue socket board (JRC-B008, 14.6 × 9.8mm) goes in the back wall of the box.
- **Four short wires** run from its pads to **J7**, a 2×2 group of solder pads on the PCB's front face just below the right encoder. The plug comes away with the PCB.
- Tracks carry VBUS, D−, D+ and GND to **J8**, a 4-pin JST-XH on the back face. A lead goes from J8 to the socket board in the box wall.
  - The socket board has no flange or screw holes, so the box needs a printed clip or pocket for it.
- **No USB electronics on this board.** The ESP32 board's own CH340 and auto-reset still do the flashing.
  - GPIO0 isn't on the headers, so a second USB-serial chip couldn't put the ESP32 into flashing mode anyway.
  - It would also fight the onboard CH340 over RX (GPIO3).
- **CC resistors:** the socket needs a 5.1k resistor from *each* of CC1 and CC2 to GND, or a USB-C-to-C cable from a laptop won't switch on 5V.
  - The blue board shows one resistor (R1). If it only works one way up with a C-to-C cable, that's why: add the second 5.1k, or use a USB-A-to-C cable.
  - Both boards must break out D+ and D−. Charge-only boards exist.
- **Plug size:** the plug model (`esp32_usb_breakout` in `esp32.scad`) only takes its length and width from the seller's drawing. The plug's height, the carrier and the PCB are estimated, so measure them (see below).
- **Power:** with 24V off, USB powers just the ESP32, so flashing doesn't need the strip supply. With both on, D1 stops USB back-feeding the buck.

## Back face (into the box)

- **J1:** 24V in, 2-way 5.08mm screw terminal, from the fuse panel-mounted on the back of the box (4A slow-blow for a ≤ 3A strip).
- **Q1:** IRF4905 P-MOSFET, high-side switch on the whole 24V feed.
  - 10k gate–source, 10k gate → power toggle → GND, so Vgs ≈ −12V.
  - 15V zener across gate–source.
  - The toggle only carries ~1mA.
- **C1:** 1000µF 35V across the switched 24V.
- **J2:** strip, 3-way 5.08mm terminal (24V, DIN, GND).
  - Strip ground runs straight back to J1, not through the logic ground.
- **U2:** LM2596 module on 4 male pins at its corner pads, plugged into 4 single female sockets.
  - It's removable, and its underside clears the right encoder's pins and the parts below it.
  - Its output goes through D1, a 1N5817 Schottky, to +5V. That stops USB and the buck back-feeding each other.
  - Set the module to ~5.2V so VIN gets ~4.9V.
- **5V rail:** 100µF + 100nF, and a power LED.
- **Data:** GPIO13 → R1 330Ω → DIN, direct at 3.3V as on the bench. No level shifter.
- **Encoders:** a 10k pull-up to 3V3 on each of CLK, DT and SW, and nothing else, as on the KY-040s.
- **Mode switch:** 10k pull-ups on A and B. These sit in parallel with the internal pull-ups.

Nets follow `main/board.h` and the T/B header map in `HARDWARE.md`. GPIO2, 4, 15, 18, 23, 32 (LCD) and 12 stay unconnected.

## Measurements needed before layout is final

The CAD models are partly estimated. Calipers please, and a photo with a ruler where the layout matters. **★ = must be right to ~0.2mm**, because a socket or hole has to line up with it.

### ESP32 (diymore LCD board)
1. ★ Board edge at the USB end to the centre of pin 1 (T1 and B1).
2. ★ Pin 1 to pin 15 along one row: checks the pitch over the whole row.
3. ★ Centre to centre between the two header rows.
4. ★ Each header row to the nearer long edge of the board.
5. ★ The 6 mounting holes: centres from a corner, and their diameter.
6. Board size: length, width, thickness.
7. Header: plastic height, pin length below the plastic, and how far the solder tails stick up on the screen side.
8. Underside (the header side): what's there (ESP32 module, CH340, regulator), where it is, and how tall the tallest thing is. Also which end the module's antenna is at.
9. USB-C port:
   - its centre position along the end edge;
   - its centre height above the board's screen-side face;
   - how far it sticks out past the edge;
   - its outside width and height.
10. Screen glass: size, position on the board, and its front face's height above the board. This checks the CAD the panel was designed from.

### INMP441 mic board
11. ★ Board diameter and thickness.
12. ★ Header rows: centre to centre between the two rows, and the pin pitch.
13. ★ Where the header block's centre sits relative to the board's centre. This could be off-centre.
14. ★ Which pin is where relative to the two edge notches. A photo of the pin side with the labels readable will do.
15. Header plastic height and pin length.

### LM2596 module
16. ★ The 4 pad centres (IN+, IN−, OUT+, OUT−), from one corner of the board.
17. ★ Pad hole diameter (for the pins we solder in).
18. The 2 mounting holes: centres and diameter.
19. Board size, and the tallest part's height (the trim pot or the caps).

### USB-C plug board (green, from the kit)
20. ★ Metal plug: width, height, and length from the black plastic piece to the tip.
21. ★ Black plastic piece: length, width, height.
22. ★ Small PCB: length, width, thickness, and whether it sits centred on the plug's height or off to one side.
23. Its pads: names (V, D−, D+, G?) and where they are. Also check it really breaks out D+ and D−.

### USB-C socket board (blue, JRC-B008)
24. Size, pad names and positions, and whether R1 is the only resistor (see CC resistors above). This only matters for the box, not the PCB.

### Encoders and knobs
25. Knobs: bore depth, bore diameter and type (D-flat, knurled or set screw), outside diameter and height.
26. EC11s, when you buy them: shaft length from the PCB seat (should be 30mm), body height, and shaft type, which must match the knobs. Check the pins against the KiCad footprint (a 1:1 print will do).

### Other parts, to confirm what you actually have
27. Female sockets: the height of the ones you'll use. 8.5mm is assumed, but some are 8.0mm, and it sets the PCB depth.
28. 1000µF cap: diameter, height and lead spacing.
29. Screw terminals: pitch (5.08 or 5.0mm), and whether you have 2- and 3-way ones.

## Validation plan

- **Single source of truth:** OpenSCAD panel coordinates are exported (as `panel_dims.scad` does), and a script places the footprints from them. The knobs, sockets and mic can't drift from the panel.
- **Fit:** `OpenSCAD/main_pcb.scad` models the board and every part, including the pins and solder that poke out of the far face. `check.sh` tests each part (body and pins) against:
  - the other parts' bodies and pins;
  - every part's copper pads (pin + 1.2mm), so no two holes crowd each other;
  - on the front face: the panel, ribs, posts, ESP32, mic and toggles. The ESP32's and mic's header pins have to land in their sockets' holes.
  - `tools/render_pcb_mockup.sh` renders the views into `pcb/renders/`.
- **Wiring:** KiCad ERC/DRC via `kicad-cli`, plus a script that checks every ESP32 socket pin's net against `board.h` and the T/B map.
- **USB:** `check.sh` also tests the breakout and its wires against the panel, the board and every part.
- **Physical:** a 1:1 paper print of the drill and copper layers, to push the real parts through. Then a quick 3D-printed hole-pattern plate, tried against the real panel with the ESP32, mic and encoders in place.
- **Order:** JLCPCB, 2 layers, 1.6mm, 1oz, 5 boards.
