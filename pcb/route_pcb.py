"""Finishes the board after the autorouter: imports its tracks, then pours
ground over both faces (kept out of the ESP32's antenna zone by its rule area).

Run tools/make_pcb.sh rather than this.

    python route_pcb.py BOARD.kicad_pcb [ROUTED.ses]

Without a session file it just adds the pours, to the unrouted board.
"""

import sys

import pcbnew

POUR_CLEARANCE = 0.3   # mm, copper to other nets
POUR_MIN_WIDTH = 0.25
EDGE_INSET = 0.5       # pour outline inside the board edge


def mm(v):
    return pcbnew.FromMM(v)


def ground_pour(board, layer):
    box = board.GetBoardEdgesBoundingBox()
    x0, y0 = box.GetX() + mm(EDGE_INSET), box.GetY() + mm(EDGE_INSET)
    x1, y1 = box.GetRight() - mm(EDGE_INSET), box.GetBottom() - mm(EDGE_INSET)
    zone = pcbnew.ZONE(board)
    zone.SetLayer(layer)
    zone.SetNet(board.FindNet("GND"))
    zone.SetZoneName("GND " + board.GetLayerName(layer))
    zone.SetLocalClearance(mm(POUR_CLEARANCE))
    zone.SetMinThickness(mm(POUR_MIN_WIDTH))
    zone.SetPadConnection(pcbnew.ZONE_CONNECTION_THERMAL)   # hand soldering
    zone.SetIslandRemovalMode(pcbnew.ISLAND_REMOVAL_MODE_ALWAYS)
    outline = zone.Outline()
    outline.NewOutline()
    for x, y in [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]:
        outline.Append(x, y)
    board.Add(zone)


def main(board_path, ses_path=None):
    board = pcbnew.LoadBoard(board_path)
    if ses_path and not pcbnew.ImportSpecctraSES(board, ses_path):
        sys.exit("couldn't import " + ses_path)
    for layer in (pcbnew.F_Cu, pcbnew.B_Cu):
        ground_pour(board, layer)
    pcbnew.ZONE_FILLER(board).Fill(board.Zones())
    pcbnew.SaveBoard(board_path, board)
    tracks = [t for t in board.GetTracks() if t.GetClass() == "PCB_TRACK"]
    vias = [t for t in board.GetTracks() if t.GetClass() == "PCB_VIA"]
    print("%d tracks, %d vias, ground poured on both faces" % (len(tracks), len(vias)))


if __name__ == "__main__":
    main(*sys.argv[1:3])
