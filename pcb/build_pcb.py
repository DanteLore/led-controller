"""Builds pcb/led-controller.kicad_pcb from the OpenSCAD layout.

Run tools/make_pcb.sh rather than this: it exports the layout from
OpenSCAD/pcb_export.scad, then runs this with KiCad's own Python.

    python build_pcb.py LAYOUT.echo OUT.kicad_pcb

Every part is a KiCad library footprint (or one made here), turned and
flipped until its pads land on the pins in the OpenSCAD model; a part whose
pads can't be made to match fails the build. Nets come from NETS below and
from the ESP32's and mic's named header pins.

Placed and netted, with track widths and design rules set, and saved as a
Specctra DSN beside the board for the autorouter (tools/make_pcb.sh).
"""

import json
import math
import os
import re
import sys

import pcbnew

FOOTPRINTS = os.path.join(os.environ["KICAD_SHARE"], "footprints")
TOLERANCE = 0.05   # mm: how far a pad may be from its pin

# OpenSCAD part type -> (library, footprint), or None for one made here
FOOTPRINT_FOR = {
    "socket15":  ("Connector_PinSocket_2.54mm", "PinSocket_1x15_P2.54mm_Vertical"),
    "socket3":   ("Connector_PinSocket_2.54mm", "PinSocket_1x03_P2.54mm_Vertical"),
    "ec11":      ("Rotary_Encoder", "RotaryEncoder_Alps_EC11E-Switch_Vertical_H20mm"),
    "wirepads4": ("Connector_PinHeader_2.54mm", "PinHeader_2x02_P2.54mm_Vertical"),
    "term2":     ("TerminalBlock_TE-Connectivity", "TerminalBlock_TE_282834-2_1x02_P2.54mm_Horizontal"),
    "term3":     ("TerminalBlock_TE-Connectivity", "TerminalBlock_TE_282834-3_1x03_P2.54mm_Horizontal"),
    "term4":     ("TerminalBlock_TE-Connectivity", "TerminalBlock_TE_282834-4_1x04_P2.54mm_Horizontal"),
    "to220":     ("Package_TO_SOT_THT", "TO-220-3_Vertical"),
    "res":       ("Resistor_THT", "R_Axial_DIN0207_L6.3mm_D2.5mm_P10.16mm_Horizontal"),
    "diode":     ("Diode_THT", "D_DO-41_SOD81_P10.16mm_Horizontal"),
    "cap_bulk":  ("Capacitor_THT", "CP_Radial_D13.0mm_P5.00mm"),
    "cap_small": ("Capacitor_THT", "CP_Radial_D6.3mm_P2.50mm"),
    "cap_cer":   ("Capacitor_THT", "C_Disc_D3.0mm_W2.0mm_P2.50mm"),
    "header15":  ("Connector_PinHeader_2.54mm", "PinHeader_1x15_P2.54mm_Vertical"),
    "header4":   ("Connector_PinHeader_2.54mm", "PinHeader_1x04_P2.54mm_Vertical"),
    "lm2596":    None,
}

# Nets by part and pad. Pads named by their KiCad pad numbers/names.
# The ESP32 sockets (J3, J4) and mic sockets (J5, J6) get theirs from the
# header pins they sit under (ESP32_NETS, MIC_NETS).
NETS = {
    # 24V in, power switch, strip
    "J1":  {"1": "+24V_IN", "2": "GND"},
    "Q1":  {"1": "GATE", "2": "+24V", "3": "+24V_IN"},          # IRF4905: G, D, S
    "R10": {"1": "GATE", "2": "+24V_IN"},
    "R11": {"1": "GATE", "2": "PWR_SW"},
    "D2":  {"1": "+24V_IN", "2": "GATE"},                          # 15V zener: K to source
    "J9":  {"1": "PWR_SW", "2": "GND"},                            # power toggle
    "C1":  {"1": "+24V", "2": "GND"},
    "J2":  {"1": "+24V", "2": "DIN", "3": "GND"},                  # strip
    "R1":  {"1": "DATA", "2": "DIN"},
    # 5V
    "U2":  {"IN+": "+24V", "IN-": "GND", "OUT+": "+5V_BUCK", "OUT-": "GND"},
    "D1":  {"1": "+5V", "2": "+5V_BUCK"},                          # 1N5817: K, A
    "C2":  {"1": "+5V", "2": "GND"},
    "C3":  {"1": "+5V", "2": "GND"},
    # Encoders: A = CLK, B = DT, C = common; S1/S2 the push switch
    "SW1": {"A": "L_CLK", "B": "L_DT", "C": "GND", "S1": "L_SW", "S2": "GND"},
    "SW2": {"A": "R_CLK", "B": "R_DT", "C": "GND", "S1": "R_SW", "S2": "GND"},
    "R2":  {"1": "L_CLK", "2": "+3V3"},
    "R3":  {"1": "L_DT", "2": "+3V3"},
    "R4":  {"1": "L_SW", "2": "+3V3"},
    "R5":  {"1": "R_CLK", "2": "+3V3"},
    "R6":  {"1": "R_DT", "2": "+3V3"},
    "R7":  {"1": "R_SW", "2": "+3V3"},
    "R8":  {"1": "MODE_A", "2": "+3V3"},
    "R9":  {"1": "MODE_B", "2": "+3V3"},
    "J10": {"1": "MODE_A", "2": "GND", "3": "MODE_B"},             # mode toggle, common in the middle
    # USB: plug wires in, lead to the box's socket out
    "J7":  {"1": "USB_VBUS", "2": "USB_D-", "3": "USB_D+", "4": "GND"},
    "J8":  {"1": "USB_VBUS", "2": "USB_D-", "3": "USB_D+", "4": "GND"},
    # For other projects: I2C on the ESP32's usual pins, GPIO21/22
    "J13": {"1": "GND", "2": "+3V3", "3": "R_DT", "4": "R_SW"},
}

# The ESP32's header pins (HARDWARE.md, main/board.h): net, and the label
# on the breakout headers (J11, J12). Every pin has a net, for the breakouts;
# the LCD's pins (GPIO2, 4, 15, 18, 23, 32) go nowhere else.
ESP32_PINS = {
    "T1":  ("+5V", "5V"),            # VIN
    "T2":  ("GND", "GND"),
    "T3":  ("DATA", "13"),
    "T4":  ("GPIO12", "12"),         # boot pin: no pull-up
    "T5":  ("L_SW", "14"),
    "T6":  ("L_DT", "27"),
    "T7":  ("MIC_SCK", "26"),
    "T8":  ("MIC_WS", "25"),
    "T9":  ("L_CLK", "33"),
    "T10": ("LCD_BL", "32"),
    "T11": ("MIC_SD", "35"),
    "T12": ("GPIO34", "34"),         # 34, 39, 36: inputs only
    "T13": ("GPIO39", "39"),
    "T14": ("GPIO36", "36"),
    "T15": ("EN", "EN"),
    "B1":  ("+3V3", "3V3"),
    "B2":  ("GND", "GND"),
    "B3":  ("LCD_CS", "15"),
    "B4":  ("LCD_DC", "2"),
    "B5":  ("LCD_RST", "4"),
    "B6":  ("MODE_A", "16"),
    "B7":  ("MODE_B", "17"),
    "B8":  ("GPIO5", "5"),
    "B9":  ("LCD_SCK", "18"),
    "B10": ("R_CLK", "19"),
    "B11": ("R_DT", "21"),
    "B12": ("RXD0", "RX"),
    "B13": ("TXD0", "TX"),
    "B14": ("R_SW", "22"),
    "B15": ("LCD_MOSI", "23"),
}
ESP32_NETS = {pin: net for pin, (net, _) in ESP32_PINS.items()}

# Breakout headers: every pin of a socket row, BREAKOUT_OFFSET mm out from it
# (breakout_pin() in main_pcb.scad), labelled between the two
BREAKOUT = {"J11": "B", "J12": "T"}
BREAKOUT_OFFSET = 4.5
I2C_LABELS = {"J13": ["GND", "3V3", "SDA", "SCL"]}

# Track widths (mm) by net class; nets not listed are signals (Default).
# The switched 24V carries the strip's 3 A: 1.2 mm of 1 oz copper runs about
# 15 C warm at that, and still fits out between the TO-220's legs. Ground gets a pour on both faces as well (route_pcb.py).
NET_CLASSES = {
    #  name       track  clearance  nets
    "Power24": (1.2, 0.25, ["+24V_IN", "+24V"]),
    "Ground":  (1.0, 0.25, ["GND"]),
    "Power":   (0.6, 0.2, ["+5V", "+5V_BUCK", "+3V3", "USB_VBUS"]),
}
SIGNAL = (0.3, 0.2)        # track, clearance
VIA = (0.7, 0.35)          # diameter, drill
SCREW_HEAD_MARGIN = 1.0    # copper kept this much wider than the mounting screws' heads

# JLCPCB's standard 2-layer process, with some margin
RULES = {
    "m_MinClearance": 0.15,
    "m_TrackMinWidth": 0.15,
    "m_ViasMinSize": 0.5,
    "m_MinThroughDrill": 0.3,
    "m_CopperEdgeClearance": 0.4,
    "m_HoleClearance": 0.25,
    "m_HoleToHoleMin": 0.5,
    "m_MinSilkTextHeight": 0.8,
    "m_MinSilkTextThickness": 0.15,
}

MIC_NETS = {"SCK": "MIC_SCK", "WS": "MIC_WS", "SD": "MIC_SD",
            "VDD": "+3V3", "GND": "GND", "L/R": "GND"}


def mm(v):
    return pcbnew.FromMM(v)


def pt(x, y):
    return pcbnew.VECTOR2I(mm(x), mm(y))


def read_layout(path):
    rows = []
    for line in open(path):
        m = re.match(r'^ECHO: "(.*)"$', line.strip())
        if m:
            rows.append(json.loads(m.group(1)))
    return rows


def load_footprint(type_):
    lib, name = FOOTPRINT_FOR[type_]
    fp = pcbnew.FootprintLoad(os.path.join(FOOTPRINTS, lib + ".pretty"), name)
    if fp is None:
        sys.exit("no footprint %s:%s" % (lib, name))
    return fp


def lm2596_footprint(board):
    """The LM2596 module on four pins at its corners, 40 x 17 mm apart,
    pads named as the module's (see the NOTE in pcb/DESIGN.md: check which
    is which on the real module). Same layout as buck_pads() in main_pcb.scad."""
    fp = pcbnew.FOOTPRINT(board)
    fp.SetFPID(pcbnew.LIB_ID("led-controller", "LM2596_Module_40x17mm"))
    for name, (x, y) in [("IN-", (1.85, 2.1)), ("IN+", (1.85, 19.1)),
                         ("OUT-", (41.85, 2.1)), ("OUT+", (41.85, 19.1))]:
        pad = pcbnew.PAD(fp)
        pad.SetNumber(name)
        pad.SetAttribute(pcbnew.PAD_ATTRIB_PTH)
        pad.SetShape(pcbnew.PAD_SHAPE_CIRCLE)
        pad.SetSize(pt(1.8, 1.8))
        pad.SetDrillSize(pt(1.0, 1.0))
        pad.SetLayerSet(pad.PTHMask())
        pad.SetPosition(pt(x, y))
        fp.Add(pad)
    # On the board it's just the four sockets, so the courtyard is just them:
    # the module stands 11 mm up on them, over the parts below (main_pcb.scad
    # checks that in 3D). Its outline goes on the fab layer, with corner marks
    # on the silkscreen.
    def rect(layer, x0, y0, x1, y1, width):
        r = pcbnew.PCB_SHAPE(fp)
        r.SetShape(pcbnew.SHAPE_T_RECT)
        r.SetStart(pt(x0, y0))
        r.SetEnd(pt(x1, y1))
        r.SetLayer(layer)
        r.SetWidth(mm(width))
        fp.Add(r)
    for pad in fp.Pads():
        x, y = pcbnew.ToMM(pad.GetPosition().x), pcbnew.ToMM(pad.GetPosition().y)
        rect(pcbnew.F_CrtYd, x - 1.52, y - 1.52, x + 1.52, y + 1.52, 0.05)
    rect(pcbnew.F_Fab, 0, 0, 43.7, 21.2, 0.1)
    for (x, y, dx, dy) in [(0, 0, 1, 1), (43.7, 0, -1, 1), (0, 21.2, 1, -1), (43.7, 21.2, -1, -1)]:
        for (ex, ey) in [(x + 3 * dx, y), (x, y + 3 * dy)]:
            s = pcbnew.PCB_SHAPE(fp)
            s.SetShape(pcbnew.SHAPE_T_SEGMENT)
            s.SetStart(pt(x, y))
            s.SetEnd(pt(ex, ey))
            s.SetLayer(pcbnew.F_SilkS)
            s.SetWidth(mm(0.12))
            fp.Add(s)
    return fp


def back_label(board, text, x, y, angle=0):
    """Small silkscreen text on the back face, readable from the back:
    narrow, so three characters fit in a 2.54 mm pitch"""
    t = pcbnew.PCB_TEXT(board)
    t.SetText(text)
    t.SetLayer(pcbnew.B_SilkS)
    t.SetMirrored(True)
    t.SetTextAngleDegrees(angle)
    t.SetTextSize(pt(0.6, 0.9))
    t.SetTextThickness(mm(0.15))
    t.SetPosition(pt(x, y))
    board.Add(t)


def design_rules(board):
    ds = board.GetDesignSettings()
    for name, value in RULES.items():
        setattr(ds, name, mm(value))
    ns = ds.m_NetSettings
    default = ns.GetDefaultNetclass()
    default.SetTrackWidth(mm(SIGNAL[0]))
    default.SetClearance(mm(SIGNAL[1]))
    default.SetViaDiameter(mm(VIA[0]))
    default.SetViaDrill(mm(VIA[1]))
    for name, (track, clearance, nets) in NET_CLASSES.items():
        nc = pcbnew.NETCLASS(name)
        nc.SetTrackWidth(mm(track))
        nc.SetClearance(mm(clearance))
        nc.SetViaDiameter(mm(max(VIA[0], track)))
        nc.SetViaDrill(mm(VIA[1] if track < 1 else 0.6))
        ns.SetNetclass(name, nc)
        for net in nets:
            ns.SetNetclassPatternAssignment(net, name)
    ns.RecomputeEffectiveNetclasses()


def flip(fp):
    try:
        fp.Flip(fp.GetPosition(), pcbnew.FLIP_DIRECTION_LEFT_RIGHT)
    except (AttributeError, TypeError):
        fp.Flip(fp.GetPosition(), False)


def pad_positions(fp):
    return [(pcbnew.ToMM(p.GetPosition().x), pcbnew.ToMM(p.GetPosition().y)) for p in fp.Pads()]


def place(fp, part):
    """Turns (and flips, for the back face) fp until its pads land on the
    part's pins: in order if pad n can be pin n, otherwise as a set.
    Returns the worst pad-to-pin distance."""
    pins = part["pins"]
    if part["face"] == "back":
        flip(fp)
    best = None
    for ordered in (True, False):
        for angle in (0, 90, 180, 270):
            fp.SetPosition(pt(0, 0))
            fp.SetOrientationDegrees(angle)
            pads = pad_positions(fp)
            if len(pads) != len(pins):
                sys.exit("%s: %d pads for %d pins" % (part["ref"], len(pads), len(pins)))
            cx = sum(p[0] for p in pins) / len(pins) - sum(p[0] for p in pads) / len(pads)
            cy = sum(p[1] for p in pins) / len(pins) - sum(p[1] for p in pads) / len(pads)
            moved = [(x + cx, y + cy) for x, y in pads]
            if ordered:
                err = max(math.dist(a, b) for a, b in zip(moved, pins))
            else:
                err = max(min(math.dist(a, b) for b in pins) for a in moved)
            if best is None or err < best[0]:
                best = (err, angle, cx, cy)
        if best[0] <= TOLERANCE:
            break
    err, angle, cx, cy = best
    fp.SetPosition(pt(0, 0))
    fp.SetOrientationDegrees(angle)
    fp.SetPosition(pt(cx, cy))
    return err


def board_outline(board, lo, hi, r):
    def add(shape):
        shape.SetLayer(pcbnew.Edge_Cuts)
        shape.SetWidth(mm(0.1))
        board.Add(shape)
    (x0, y0), (x1, y1) = lo, hi
    for a, b in [((x0 + r, y0), (x1 - r, y0)), ((x1, y0 + r), (x1, y1 - r)),
                 ((x1 - r, y1), (x0 + r, y1)), ((x0, y1 - r), (x0, y0 + r))]:
        s = pcbnew.PCB_SHAPE(board)
        s.SetShape(pcbnew.SHAPE_T_SEGMENT)
        s.SetStart(pt(*a))
        s.SetEnd(pt(*b))
        add(s)
    k = r * (1 - math.sqrt(0.5))
    for start, mid, end in [((x0, y0 + r), (x0 + k, y0 + k), (x0 + r, y0)),
                            ((x1 - r, y0), (x1 - k, y0 + k), (x1, y0 + r)),
                            ((x1, y1 - r), (x1 - k, y1 - k), (x1 - r, y1)),
                            ((x0 + r, y1), (x0 + k, y1 - k), (x0, y1 - r))]:
        s = pcbnew.PCB_SHAPE(board)
        s.SetShape(pcbnew.SHAPE_T_ARC)
        s.SetArcGeometry(pt(*start), pt(*mid), pt(*end))
        add(s)


def mounting_hole(board, ref, x, y, d):
    fp = pcbnew.FOOTPRINT(board)
    fp.SetFPID(pcbnew.LIB_ID("led-controller", "MountingHole_%.1fmm" % d))
    fp.SetReference(ref)
    fp.Reference().SetVisible(False)
    fp.SetAttributes(pcbnew.FP_EXCLUDE_FROM_POS_FILES | pcbnew.FP_EXCLUDE_FROM_BOM)
    pad = pcbnew.PAD(fp)
    pad.SetAttribute(pcbnew.PAD_ATTRIB_NPTH)
    pad.SetShape(pcbnew.PAD_SHAPE_CIRCLE)
    pad.SetSize(pt(d, d))
    pad.SetDrillSize(pt(d, d))
    pad.SetLayerSet(pad.UnplatedHoleMask())
    fp.Add(pad)
    fp.SetPosition(pt(x, y))
    board.Add(fp)


def keepout(board, name, points, layers=(pcbnew.F_Cu, pcbnew.B_Cu), pads=False):
    """No tracks, vias or pours inside points, nor pads unless pads=True"""
    zone = pcbnew.ZONE(board)
    zone.SetIsRuleArea(True)
    zone.SetZoneName(name)
    zone.SetDoNotAllowTracks(True)
    zone.SetDoNotAllowVias(True)
    for name in ("SetDoNotAllowZoneFills", "SetDoNotAllowCopperPour"):
        if hasattr(zone, name):
            getattr(zone, name)(True)
    zone.SetDoNotAllowPads(not pads)
    zone.SetDoNotAllowFootprints(False)
    layer_set = pcbnew.LSET()
    for layer in layers:
        layer_set.AddLayer(layer)
    zone.SetLayerSet(layer_set)
    outline = zone.Outline()
    outline.NewOutline()
    for x, y in points:
        outline.Append(mm(x), mm(y))
    board.Add(zone)


def antenna_keepout(board, lo, hi):
    """No copper behind the ESP32's antenna, on either layer"""
    keepout(board, "ESP32 antenna", [(lo[0], lo[1]), (hi[0], lo[1]), (hi[0], hi[1]), (lo[0], hi[1])])


def screw_head_keepout(board, ref, x, y, d):
    """No copper under a mounting screw's head, on the back face"""
    r = d / 2
    keepout(board, ref + " screw head",
            [(x + r * math.cos(a * math.pi / 8), y + r * math.sin(a * math.pi / 8)) for a in range(16)],
            layers=(pcbnew.B_Cu,), pads=True)   # the hole itself is a pad


def edge_keepouts(board, lo, hi, width):
    """Strips along the board's edges, so the autorouter (which doesn't read
    KiCad's copper-to-edge rule) keeps tracks off them"""
    (x0, y0), (x1, y1) = lo, hi
    w = width
    for name, (a, b) in [("top", ((x0, y0), (x1, y0 + w))), ("bottom", ((x0, y1 - w), (x1, y1))),
                         ("left", ((x0, y0), (x0 + w, y1))), ("right", ((x1 - w, y0), (x1, y1)))]:
        keepout(board, "edge " + name, [(a[0], a[1]), (b[0], a[1]), (b[0], b[1]), (a[0], b[1])], pads=True)


def main(layout_path, out_path):
    rows = read_layout(layout_path)
    parts = [r for r in rows if r["kind"] == "part"]
    board_row = next(r for r in rows if r["kind"] == "board")
    antenna = next(r for r in rows if r["kind"] == "antenna")
    named_pins = [(r["name"], r["at"], ESP32_NETS) for r in rows if r["kind"] == "esp32_pin"] + \
                 [(r["name"], r["at"], MIC_NETS) for r in rows if r["kind"] == "mic_pin"]

    board = pcbnew.CreateEmptyBoard()
    ds = board.GetDesignSettings()
    ds.SetBoardThickness(mm(board_row["thickness"]))

    nets = {}
    def net(name):
        if name not in nets:
            nets[name] = pcbnew.NETINFO_ITEM(board, name)
            board.Add(nets[name])
        return nets[name]

    worst = 0
    for part in parts:
        fp = lm2596_footprint(board) if part["type"] == "lm2596" else load_footprint(part["type"])
        fp.SetReference(part["ref"])
        fp.SetValue(part["name"].split(" ", 1)[1] if " " in part["name"] else part["ref"])
        board.Add(fp)
        err = place(fp, part)
        if err > TOLERANCE:
            sys.exit("%s: pads %.3f mm from the model's pins" % (part["ref"], err))
        worst = max(worst, err)
        if part["label"]:
            fp.Reference().SetPosition(pt(*part["label"]))
            fp.Reference().SetTextAngleDegrees(0)
        fp.Value().SetVisible(False)
        if part["type"] == "wirepads4":
            fp.Models().clear()   # just pads for wires, no header fitted

        table = NETS.get(part["ref"])
        row = BREAKOUT.get(part["ref"])
        for pad in fp.Pads():
            name = None
            x, y = pcbnew.ToMM(pad.GetPosition().x), pcbnew.ToMM(pad.GetPosition().y)
            if row is not None:
                # the socket pin it's moved out from
                for pin, at, _ in named_pins:
                    if pin[0] == row and abs(at[0] - x) <= TOLERANCE \
                            and abs(abs(at[1] - y) - BREAKOUT_OFFSET) <= TOLERANCE:
                        name, label = ESP32_PINS[pin]
                        back_label(board, label, x, (at[1] + y) / 2)
                        break
                else:
                    sys.exit("%s pad %s: no ESP32 pin beside it" % (part["ref"], pad.GetNumber()))
            elif table is not None:
                name = table.get(pad.GetNumber())
                labels = I2C_LABELS.get(part["ref"])
                if labels:
                    back_label(board, labels[int(pad.GetNumber()) - 1], x, y + 2.6, 90)
            else:
                # under a named header pin?
                for pin, at, pin_nets in named_pins:
                    if math.dist((x, y), at) <= TOLERANCE:
                        name = pin_nets.get(pin)
                        break
            if name:
                pad.SetNet(net(name))

    board_outline(board, board_row["min"], board_row["max"], board_row["corner_radius"])
    for i, (x, y) in enumerate(board_row["holes"]):
        mounting_hole(board, "H%d" % (i + 1), x, y, board_row["hole_diameter"])
        screw_head_keepout(board, "H%d" % (i + 1), x, y, board_row["screw_head"] + SCREW_HEAD_MARGIN)
    antenna_keepout(board, antenna["min"], antenna["max"])
    edge_keepouts(board, board_row["min"], board_row["max"], RULES["m_CopperEdgeClearance"] + 0.3)

    design_rules(board)
    pcbnew.SaveBoard(out_path, board)
    dsn = os.path.splitext(out_path)[0] + ".dsn"
    if not pcbnew.ExportSpecctraDSN(board, dsn):
        sys.exit("couldn't write " + dsn)
    print("placed %d parts, worst pad %.3f mm from its pin; %d nets"
          % (len(parts), worst, len(nets)))


if __name__ == "__main__":
    main(*sys.argv[1:3])
