# Main PCB — design notes

One through-hole carrier board behind the front panel. The panel parts plug into or solder onto its front face; everything else goes on its back face, inside the box behind. Status: **placed, netted and autorouted in KiCad; not yet checked against the remaining measurements.**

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

The PCB sits on posts printed with the panel (`pcb_posts` in `face_plate.scad`). Its mounting holes are a little oversize, so it can line up with the ESP32's pins before the screws go in.
- The posts are filleted at the base. The ones within 3mm of the wall are tied to it by a web.

**Printing the panel** (face down; settings under `[Printing]` in `face_plate.scad`):
- The vertical corners are rounded (3mm), so they warp less.
- The front's bed edge has a 0.6mm chamfer, not a fillet. It prints cleanly and hides elephant's foot.
- 1.5mm fillets where the ribs, posts, ESP32 standoffs and the wall meet the panel's back. They print without supports.
- The encoders in the panel's own assembly and checks are the EC11s on the PCB (`ec11.scad`), not the old KY-040 modules. So the ribs are only cut back where something really is.

## Front face (towards the panel)

- **ESP32:** 2 × 1x15 female sockets, 2.54mm.
- **Encoders:** 2 × EC11 with a push switch, **30mm D shaft**, soldered to the PCB. The shaft goes through the 8mm panel hole with no nut, and the PCB and its standoffs take the push load. About 11.5mm of shaft sticks out in front.
- **Mic:** two 1x3 female sockets, 7.62mm apart, matching the INMP441's two header rows. The mic's own pins plug straight in, and the panel pocket locates the board. Fallback: male-to-male jumpers.
- **Toggles:** wired from their lugs round the PCB's right edge to screw terminals on the back face (see below). The lugs end at 16.8–17.6, too close to the PCB to solder straight in. The PCB stops short of the switches, which leaves the way through for those wires and the cables to the box.

## USB (flashing from the back of the box)

- Parts: a USB-C plug and socket breakout kit.
  - The green plug board goes in the ESP32's own port. Measured: it reaches 11.9mm out past the ESP32 board's edge and is 8.25mm across. Its far end sits right over J7, so the wires are short.
  - The blue socket board (JRC-B008, 14.6 × 9.8mm) goes in the back wall of the box.
- **Four short wires** run from its pads to **J7**, a 2×2 group of solder pads on the PCB's front face just below the right encoder. The plug comes away with the PCB.
- Tracks carry VBUS, D−, D+ and GND to **J8**, a 4-way screw terminal on the back face. A lead goes from J8 to the socket board in the box wall.
  - The socket board has no flange or screw holes, so the box needs a printed clip or pocket for it.
- **No USB electronics on this board.** The ESP32 board's own CH340 and auto-reset still do the flashing.
  - GPIO0 isn't on the headers, so a second USB-serial chip couldn't put the ESP32 into flashing mode anyway.
  - It would also fight the onboard CH340 over RX (GPIO3).
- **CC resistors:** the socket needs a 5.1k resistor from *each* of CC1 and CC2 to GND, or a USB-C-to-C cable from a laptop won't switch on 5V.
  - The blue board shows one resistor (R1). If it only works one way up with a C-to-C cable, that's why: add the second 5.1k, or use a USB-A-to-C cable.
  - Both boards must break out D+ and D−. Charge-only boards exist.
- **Plug size:** the plug model (`esp32_usb_breakout` in `esp32.scad`) uses the measured reach and width. The split between metal plug, plastic carrier and PCB, and their heights, are still estimated. They only matter if something sits close above or below it, and the fit checks show nothing does.
- **Power:** with 24V off, USB powers just the ESP32, so flashing doesn't need the strip supply. With both on, D1 stops USB back-feeding the buck.

## Back face (into the box)

- **Screw terminals:** all flying leads use the 0.1" (2.54mm) screw terminal blocks in stock (2-, 3- and 4-way):
  - J1: 24V in;
  - J2: strip;
  - J8: USB lead;
  - J9: power toggle;
  - J10: mode toggle.
  - J9 and J10 sit by the right edge with their wire entries facing the switches and their screws facing into the box.
  - Check the blocks' current rating (0.1" ones are usually 6A) against the strip's 3A. They take wire up to about 0.5mm² (20 AWG).
- **J1:** 24V in, from the fuse panel-mounted on the back of the box (4A slow-blow for a ≤ 3A strip).
- **Q1:** IRF4905 P-MOSFET, high-side switch on the whole 24V feed.
  - 10k gate–source, 10k gate → power toggle → GND, so Vgs ≈ −12V.
  - 15V zener across gate–source.
  - The toggle only carries ~1mA.
- **C1:** 1000µF 35V across the switched 24V. It measures 13.1 × 21mm, a 13mm can on the standard 5mm lead spacing.
  - It sits left of the left encoder, between J1 and J2. That's the only clash-free spot clear of the antenna; a grid search with `check.sh`'s own checks found it.
- **J2:** strip (24V, DIN, GND).
  - Strip ground runs straight back to J1, not through the logic ground.
- **U2:** LM2596 module on 4 male pins at its corner pads, plugged into 4 single female sockets.
  - It's removable, and its underside clears the right encoder's pins and the parts below it.
  - Its board edges are less accurate than its pin spacing (snapped from a panel), so `check.sh` keeps every other part 2mm clear of its outline (`buck_edge_margin`).
  - Its output goes through D1, a 1N5817 Schottky, to +5V. That stops USB and the buck back-feeding each other.
  - Set the module to ~5.2V so VIN gets ~4.9V.
- **5V rail:** 100µF + 100nF.
- **Data:** GPIO13 → R1 330Ω → DIN, direct at 3.3V as on the bench. No level shifter.
- **Encoders:** a 10k pull-up to 3V3 on each of CLK, DT and SW, and nothing else, as on the KY-040s.
- **Mode switch:** 10k pull-ups on A and B. These sit in parallel with the internal pull-ups.

**Antenna zone:** the ESP32 module's antenna sits behind the far end of the screen. The zone behind it runs through the PCB and into the box, with a 3mm margin (`pcb_antenna_zone` in `main_pcb.scad`).
- The KiCad board keeps copper out of it on both layers, ground pour included.
- `check.sh` fails if any metal part sits in it: cans, terminals, the TO-220, the buck module or the encoders.

Nets follow `main/board.h` and the T/B header map in `HARDWARE.md`. GPIO2, 4, 15, 18, 23, 32 (LCD), 5, 12, 34, 36, 39, EN and RX/TX go only to the breakout headers.

## Breakout headers (for other projects)

Optional, left empty for this project, so the five boards from an order have other uses. Fit 1×15 male or female headers on the back face when wanted.

- **J11 and J12:** every ESP32 pin, 4.5mm out from its socket row (`breakout_pin()` in `main_pcb.scad`). J11 is beside the B row and J12 beside the T row, outside the LM2596's footprint, so a header plugged in there clears the module. Each pin is labelled on the back silkscreen with its GPIO.
  - J11 (B row): 3V3, GND, 15, 2, 4, 16, 17, 5, 18, 19, 21, RX, TX, 22, 23.
  - J12 (T row): 5V, GND, 13, 12, 14, 27, 26, 25, 33, 32, 35, 34, 39, 36, EN.
- **J13, I2C:** GND, 3V3, SDA (GPIO21), SCL (GPIO22), the ESP32's usual I2C pins. They're shared with the right encoder's DT and SW, so it's for boards without that encoder. R6 and R7, its 10k pull-ups, double as the I2C pull-ups.
- **Spare pins with this project's parts fitted:**
  - GPIO5 (a boot pin, high by default, so a pull-up is fine);
  - GPIO12 (a boot pin: a pull-up on it stops the ESP32 booting);
  - 34, 36 and 39 (inputs only, no internal pull-ups);
  - RX/TX (shared with the USB serial chip).
  - Leave out a part and its pins are free too: the mic (25, 26, 35), an encoder, or the mode switch (16, 17).
- **The LCD's pins:** 15, 2, 4 and 32 belong to the screen. 18 (SCK) and 23 (MOSI) are its SPI bus, which an SD card or other SPI part can share with its own chip select (GPIO5 is the usual one); 19 is the bus's MISO when the right encoder isn't fitted.

## KiCad board

`tools/make_pcb.sh` builds `pcb/led-controller.kicad_pcb` from the OpenSCAD layout (`OpenSCAD/pcb_export.scad`, then `pcb/build_pcb.py` with KiCad's Python). It then runs KiCad's DRC (`pcb/drc.json`) and renders `pcb/renders/kicad-*.png`.

- **Footprints:** every part is a KiCad library footprint, except the LM2596 and the mounting holes, which the script makes.
  - Each footprint is turned and flipped until its pads land on the OpenSCAD model's pins. If any pad is more than 0.05mm out, the build fails. The worst now is 0.02mm, the ceramic cap's 2.5mm pitch.
- **Nets:** 38 (every ESP32 pin has one, for the breakouts), from the `NETS` table in `build_pcb.py`, plus the ESP32's and mic's named header pins (`main/board.h`, and the T/B map in `HARDWARE.md`).
- **Antenna:** a keep-out zone on both copper layers behind the antenna.
- **The LM2596's courtyard** is just its four sockets: the module stands 11mm up on them, over the pull-ups, which the OpenSCAD checks prove in 3D.
- **Routing:** scripted, so the board is still rebuilt from scratch on every change and placement never freezes. `build_pcb.py` writes a Specctra DSN; Freerouting (Java, `~/Applications/freerouting/`) routes it; `route_pcb.py` imports the tracks and pours ground over both faces.
  - Track widths by net class:
    - the switched 24V (+24V_IN, +24V): 1.2mm, about 15°C warm at 3A in 1oz copper, and narrow enough to get out between the TO-220's legs;
    - ground: 1.0mm, plus the pours;
    - 5V, 3.3V and USB power: 0.6mm;
    - signals: 0.3mm.
    - Vias are 0.7mm with 0.35mm holes.
  - The strip's current path is short: J1 → Q1 is 24mm, Q1 → J2 is 41mm, and the ground return is 66mm of track alongside the pours. At 3A that's under 0.1V and about 0.25W.
  - Freerouting's automatic neck-down is off (`fallback_strategies=continue-no-neck`): it otherwise squeezes power tracks to 0.15mm where they don't fit.
  - Keep-outs the router honours: the antenna zone (both faces), the screw heads on the back (4.5mm heads + 1mm), and strips along the board edges (KiCad's copper-to-edge rule doesn't reach the router).
  - Design rules follow JLCPCB's standard 2-layer process with margin (`RULES` in `build_pcb.py`).
- **DRC:** every connection made. Left: 7 "footprint not in a library" notes (the footprints the script makes), and a "starved thermal" warning or two, where the pour reaches a ground pad with one spoke; those pads are joined by tracks as well.
- **Freerouting isn't deterministic,** so each rebuild routes a little differently. Check the routing after each one.
- **Assumed, so check before ordering** (also in the measurement list):
  - Which LM2596 pad is IN+ / IN− / OUT+ / OUT−.
  - Which mic pin is which (`mic_names` in `pcb_export.scad`).

## Measurements needed before layout is final

The CAD models are partly estimated. Calipers please, and a photo with a ruler where the layout matters. **★ = must be right to ~0.2mm**, because a socket or hole has to line up with it.

### ESP32 (diymore LCD board)
1. Header: plastic height, pin length below the plastic, and how far the solder tails stick up on the screen side.
2. USB-C port:
   - its centre position along the end edge;
   - its centre height above the board's screen-side face;
   - how far it sticks out past the edge;
   - its outside width and height.
3. Screen glass: size, position on the board, and its front face's height above the board. This checks the CAD the panel was designed from.

### INMP441 mic board
4. ★ Board diameter and thickness.
5. ★ Header rows: centre to centre between the two rows, and the pin pitch.
6. ★ Where the header block's centre sits relative to the board's centre. This could be off-centre.
7. ★ Which pin is where relative to the two edge notches. A photo of the pin side with the labels readable will do.
8. Header plastic height and pin length.

### USB-C plug board (green, from the kit)
9. ~~Reach out past the ESP32's edge, and width~~ (done: 11.9mm, 8.25mm).
10. Height of the thickest part (plastic piece or PCB), and whether the PCB sits centred on the plug or off to one side. Nice to have, not ★.
11. Its pads: names (V, D−, D+, G?) and where they are. Also check it really breaks out D+ and D−.

### USB-C socket board (blue, JRC-B008)
12. Size, pad names and positions, and whether R1 is the only resistor (see CC resistors above). This only matters for the box, not the PCB.

### Pin identities (the board's nets depend on them)
- LM2596: with the module fitted (components facing into the box), which corner pad is IN+, IN−, OUT+ and OUT−. Assumed: IN at one end and OUT at the other, with − on the side nearer the PCB's top edge. A photo will do.
- INMP441: covered by the ★ item above (which pin is where).

### Encoders and knobs
14. Knob: bore depth, bore diameter and type (D-flat, knurled or set screw), outside diameter and height.
15. EC11s, when you buy the 30mm-shaft ones: shaft length from the PCB seat, and shaft type to match the knobs. Check the pins against the KiCad footprint (a 1:1 print will do).

### Other parts
16. Female sockets: the height of the ones you'll use. 8.5mm is assumed, but some are 8.0mm, and it sets the PCB depth.
17. 0.1" screw terminals: depth (wire entry to back), height, and where the pins sit within that depth. Also the current rating if it's printed on them.
18. Mode switch (the SPDT one): body size, body height and bushing length, as for the power switch.

### Measured (2026-12-12)
- **1000µF cap:** 13.1mm diameter, 21mm tall. Leads assumed on the standard 5mm spacing.
- **Power switch (SPST):** body 13.23 × 7.8mm, 9.7mm tall; bushing 10mm.
- **Encoder:** body 12 × 12.5mm, 6.35mm tall; bushing 7mm. Three pins at 2.5mm on one side, two switch pins 5mm apart on the other, matching KiCad's EC11 footprint.
- **Screw terminals:** 0.1" pitch, 2-, 3- and 4-way blocks.
- **ESP32 headers:** standard 0.1" headers. Pin 1 is 16.72mm from the USB-end edge. The rows are 28.55mm apart, centre to centre (29.3 over the pins' outsides, 27.8 between their insides; a direct centre reading gave 28.37). The USB-end mounting holes are 14.5mm from pin 1, so 2.22mm from that edge.
- **ESP32 board:** 63.7 × 31.6mm, 1.2mm thick. The header rows are centred across it. The parts on the underside (the ESP32 module) stand 3.05mm off it (4.25mm measured from the screen side), modelled for now as a worst-case slab over the whole underside between the rows.
- **ESP32 mounting holes:** all centres 2mm in from the long edges.
  - USB-end pair: 2mm diameter and plated, 2.1mm from that edge. That splits 2.06 measured from the edge and 2.22 worked back from pin 1.
  - Second pair: 1.94mm, 6.57mm from the USB-end edge.
  - Far pair: 1.94mm, 3.75mm from the far edge.
- **ESP32 antenna:** the last 7mm of the module, at the far end from the USB port.
- **LM2596 module:** board 43.7 × 21.2mm; pads 40mm apart along it and 17mm across, centred; the trim pot is the tallest part at 14mm above the board. Ordinary 0.1" pin headers fit its pads (in use on the veroboard prototype). On its sockets the module reaches about 27mm into the box from the PCB's back face.

## Validation plan

- **Single source of truth:** OpenSCAD panel coordinates are exported (as `panel_dims.scad` does), and a script places the footprints from them. The knobs, sockets and mic can't drift from the panel.
- **Fit:** `OpenSCAD/main_pcb.scad` models the board and every part, including the pins and solder that poke out of the far face. `check.sh` tests each part (body and pins) against:
  - the other parts' bodies and pins;
  - every part's copper pads (pin + 1.2mm), so no two holes crowd each other;
  - on the front face: the panel, ribs, posts, ESP32, mic and toggles. The ESP32's and mic's header pins have to land in their sockets' holes.
  - for back-face parts, their pins where they come out of the front face, against all of the above.
  - no metal part behind the ESP32's antenna.
  - `check.sh` fails on any OpenSCAD warning, as well as on errors and unknown modules.
  - `tools/render_pcb_mockup.sh` renders the views into `pcb/renders/`.
- **Wiring:** KiCad ERC/DRC via `kicad-cli`, plus a script that checks every ESP32 socket pin's net against `board.h` and the T/B map.
- **USB:** `check.sh` also tests the breakout and its wires against the panel, the board and every part.
- **Physical:** a 1:1 paper print of the drill and copper layers, to push the real parts through. Then a quick 3D-printed hole-pattern plate, tried against the real panel with the ESP32, mic and encoders in place.
- **Order:** JLCPCB, 2 layers, 1.6mm, 1oz, 5 boards.
