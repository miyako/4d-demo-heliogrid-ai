#!/usr/bin/env python3
"""Generates the Doc_* print forms (A4, 523 pt wide)."""
import json
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent / "Project/Sources/Forms"
W = 523
INK, MUTED, ACCENT, LINE, ALT = "#1B2436", "#687086", "#E08E00", "#D9DEE7", "#F4F6FA"
def text(x, y, w, h, key=None, lit=None, size=9, color=INK, bold=False, align="left", multi=False):
    o = {"type": "input" if key else "text", "left": x, "top": y, "width": w, "height": h, "fontFamily": "Helvetica", "fontSize": size, "stroke": color, "textAlign": align}
    if key:
        o.update(dataSource="Form." + key, dataSourceTypeHint="text", enterable=False, borderStyle="none", fill="transparent", multiline="yes" if multi else "no", hideFocusRing=True)
        if multi: o["wordwrap"] = "normal"
    else:
        o["text"] = lit
    if bold: o["fontWeight"] = "bold"
    return o
def rect(x, y, w, h, fill, stroke="transparent", r=0):
    return {"type": "rectangle", "left": x, "top": y, "width": w, "height": h, "fill": fill, "stroke": stroke, "borderRadius": r}
def form(name, height, objects):
    d = ROOT / name
    d.mkdir(parents=True, exist_ok=True)
    (d / "form.4DForm").write_text(json.dumps({"$4d": {"version": "1", "kind": "form"}, "windowSizingX": "fixed", "windowSizingY": "fixed", "rightMargin": 0, "bottomMargin": 0, "destination": "detailPrinter", "width": W, "height": height, "markerHeader": 0, "markerBody": height, "pages": [{"objects": {}}, {"objects": objects}]}, indent="\t") + "\n")
form("Doc_Header", 96, {
    "band": rect(0, 0, W, 6, ACCENT), "brand": text(0, 14, 200, 18, lit="HELIOGRID", size=13, color=ACCENT, bold=True),
    "title": text(0, 34, 340, 26, key="title", size=18, bold=True), "subtitle": text(0, 62, 340, 16, key="subtitle", size=11, color=MUTED),
    "number": text(323, 14, 200, 14, key="number", size=9, align="right", bold=True), "issued": text(323, 30, 200, 14, key="issued", size=9, color=MUTED, align="right"),
    "party": text(303, 62, 220, 16, key="party", size=9, color=MUTED, align="right"), "rule": rect(0, 84, W, 1, LINE)})
form("Doc_Footer", 28, {"rule": rect(0, 6, W, 1, LINE), "left": text(0, 12, 400, 14, key="left", size=7, color=MUTED), "right": text(403, 12, 120, 14, key="right", size=7, color=MUTED, align="right")})
form("Doc_H", 30, {"t": text(0, 9, W, 16, key="text", size=11, bold=True), "u": rect(0, 26, 36, 2, ACCENT)})
k = {}
for i in range(4):
    x = i * 132
    k[f"b{i}"] = rect(x, 4, 127, 52, ALT, r=6)
    k[f"l{i}"] = text(x + 8, 10, 115, 12, key=f"l{i}", size=8, color=MUTED)
    k[f"v{i}"] = text(x + 8, 28, 115, 22, key=f"v{i}", size=14, bold=True)
form("Doc_KPI", 62, k)
form("Doc_Chart", 190, {"pic": {"type": "input", "left": 0, "top": 4, "width": W, "height": 180, "dataSource": "Form.pic", "dataSourceTypeHint": "picture", "pictureFormat": "proportionalCenter", "enterable": False, "borderStyle": "none", "fill": "transparent"}})
form("Doc_Text", 38, {"t": text(0, 4, W, 32, key="text", size=8, color=MUTED, multi=True)})
form("Doc_KV", 17, {"l": text(0, 2, 120, 13, key="label", color=MUTED), "v": text(124, 2, 399, 13, key="value")})
cols = [(0, 160), (163, 100), (266, 68), (337, 68), (408, 55), (466, 57)]
head = {"bg": rect(0, 2, W, 18, ALT)}
row = {"line": rect(0, 16, W, 1, "#EDF0F5")}
for i, (x, w) in enumerate(cols):
    head[f"c{i}"] = text(x + 3, 5, w - 3, 13, key=f"c{i}", size=8, color=MUTED, bold=True)
    row[f"c{i}"] = text(x + 3, 2, w - 3, 13, key=f"c{i}", size=8)
form("Doc_Head", 22, head)
form("Doc_Row", 17, row)
form("Doc_Sign", 70, {"a": rect(0, 48, 230, 1, INK), "b": rect(293, 48, 230, 1, INK), "al": text(0, 52, 230, 14, key="left", size=8, color=MUTED), "bl": text(293, 52, 230, 14, key="right", size=8, color=MUTED)})
form("Doc_Spacer", 700, {"s": rect(0, 0, 1, 700, "transparent")})
print("print forms written")
