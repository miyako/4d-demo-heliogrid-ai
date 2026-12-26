#!/usr/bin/env python3
"""Authors the screen forms (JSON). Object name prefixes carry theme roles (see cs.Theme)."""
import json
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent / "Project/Sources/Forms"
FONT = "Helvetica Neue"
P = {}  # current page objects

def add(name, **o):
    assert name not in P, name
    P[name] = o
def text(name, x, y, w, h, s, size=12, bold=False, align="left"):
    o = dict(type="text", left=x, top=y, width=w, height=h, text=s, fontFamily=FONT, fontSize=size, textAlign=align)
    if bold: o["fontWeight"] = "bold"
    add(name, **o)
def value(name, x, y, w, h, src, size=12, bold=False, multi=False, align="left"):
    o = dict(type="input", left=x, top=y, width=w, height=h, dataSource=src, dataSourceTypeHint="text", enterable=False, focusable=False,
             borderStyle="none", fill="transparent", hideFocusRing=True, fontFamily=FONT, fontSize=size, textAlign=align,
             multiline="yes" if multi else "no")
    if multi: o.update(wordwrap="normal", scrollbarVertical="automatic")
    if bold: o["fontWeight"] = "bold"
    add(name, **o)
def field(name, x, y, w, src, hint="text", placeholder=None, h=22, multi=False):
    o = dict(type="input", left=x, top=y, width=w, height=h, dataSource=src, dataSourceTypeHint=hint, fontFamily=FONT, fontSize=12,
             multiline="yes" if multi else "no", events=["onDataChange"])
    if placeholder: o["placeholder"] = placeholder
    if hint == "date": o["dateFormat"] = "systemShort blankIfNull"
    add(name, **o)
def rect(name, x, y, w, h, r=10):
    add(name, type="rectangle", left=x, top=y, width=w, height=h, borderRadius=r, stroke="#CCCCCC", fill="#FFFFFF")
def button(name, x, y, w, label, **kw):
    add(name, type="button", left=x, top=y, width=w, height=26, text=label, events=["onClick"], fontFamily=FONT, fontSize=12, **kw)
def drop(name, x, y, w, src):
    add(name, type="dropdown", left=x, top=y, width=w, height=24, dataSource=src, dataSourceTypeHint="object", events=["onDataChange"], fontFamily=FONT, fontSize=12)
def pic(name, x, y, w, h, src):
    add(name, type="input", left=x, top=y, width=w, height=h, dataSource=src, dataSourceTypeHint="picture", pictureFormat="truncatedTopLeft",
        enterable=False, focusable=False, borderStyle="none", fill="transparent", hideFocusRing=True, events=["onClick"],
        scrollbarHorizontal="hidden", scrollbarVertical="hidden")
def listbox(name, x, y, w, h, src, cols, current=True, editable=()):
    columns = []
    for i, (title, expr, width) in enumerate(cols):
        c = dict(name=f"{name}_c{i}", dataSource=expr, width=width, minWidth=30, truncateMode="withEllipsis" if width > 110 else "none",
                 enterable=i in editable, verticalAlign="middle", header=dict(name=f"{name}_h{i}", text=title))
        if title in ("Panels", "kWp", "kWp/m²", "In stock", "Reorder at", "Unit cost", "Faults", "Qty", "Qty used", "kWh/m²", "Lost kWh", "Version", "HTTP"):
            c["textAlign"] = "center"
        columns.append(c)
    o = dict(type="listbox", left=x, top=y, width=w, height=h, listboxType="collection", dataSource=src, columns=columns,
             selectionMode="single", rowHeight="24px", resizingMode="legacy", scrollbarHorizontal="hidden", borderStyle="none",
             fontFamily=FONT, fontSize=12, horizontalLineStroke="transparent", verticalLineStroke="transparent",
             events=["onSelectionChange", "onDoubleClick", "onClick", "onDataChange"])
    if current: o["currentItemSource"] = src.replace("Rows", "Item")
    add(name, **o)

def write(name, pages, w, h, title, events=("onLoad", "onClick", "onDoubleClick", "onSelectionChange", "onDataChange")):
    d = ROOT / name
    d.mkdir(parents=True, exist_ok=True)
    (d / "method.4dm").write_text(METHODS[name])
    (d / "form.4DForm").write_text(json.dumps({"$4d": {"version": "1", "kind": "form"}, "windowSizingX": "fixed", "windowSizingY": "fixed",
        "width": w, "height": h, "rightMargin": 0, "bottomMargin": 0, "destination": "detailScreen", "windowTitle": title,
        "method": "method.4dm", "events": list(events), "pages": [{"objects": p} for p in pages]}, indent="\t", ensure_ascii=False) + "\n")

def controller_method(cls):
    return f"""// All behaviour lives in cs.{cls}; this form method only forwards events.
If (FORM Event.code=On Load)
\tForm.ctl:=cs.{cls}.new()
End if
Form.ctl.handle(FORM Event)
"""
METHODS = {n: controller_method(c) for n, c in [("Main", "MainController"), ("FaultDialog", "FaultDialog"), ("ScheduleDialog", "ScheduleDialog"), ("CompleteDialog", "CompleteDialog"), ("SiteDialog", "SiteDialog")]}

# ---------------------------------------------------------------- Main
W, H = 1280, 860
pages = []
def page():
    global P
    P = {}
    pages.append(P)

page()  # 0: shell
rect("bg_main", 0, 0, W, H, 0)
rect("side_bg", 0, 0, 196, H, 0)
text("s_brand", 20, 18, 160, 28, "HelioGrid", 22, True)
text("a_brandsub", 20, 46, 170, 16, "Solar asset control room", 11)
pic("navPic", 0, 84, 196, 400, "Form.navPic")
value("s_asof", 20, H - 62, 170, 18, "Form.asOfLabel", 11)
value("s_theme", 20, H - 42, 170, 18, "Form.themeLabel", 11)
value("t_title", 212, 16, 520, 30, "Form.title", 22, True)
value("m_subtitle", 214, 46, 700, 18, "Form.subtitle", 12)
button("btnTour", 1150, 22, 118, "Guided tour")
rect("card_footer", 212, H - 76, 1056, 66)
value("t_tourTitle", 226, H - 70, 760, 18, "Form.tourTitle", 13, True)
value("m_tourText", 226, H - 51, 760, 38, "Form.tourText", 11, multi=True)
button("btnTourDo", 996, H - 56, 100, "Do it for me")
button("btnTourBack", 1098, H - 56, 56, "Back")
button("btnTourNext", 1156, H - 56, 56, "Next")
button("btnTourClose", 1214, H - 56, 48, "End")
for i in range(1, 9):
    add(f"sc_{i}", type="button", left=-80, top=i * 30, width=20, height=20, text="", shortcutAccel=True, shortcutKey=str(i), events=["onClick"])

page()  # 1: overview
for i, lab in enumerate(["Energy, last 30 days", "Against expectation", "Availability, 30 days", "Open faults", "Capacity"]):
    x = 212 + i * 213
    rect(f"card_k{i}", x, 74, 204, 76)
    text(f"m_k{i}", x + 14, 84, 180, 16, lab, 11)
    value(f"t_k{i}", x + 14, 102, 184, 30, f"Form.kpi.v{i}", 22, True)
    value(f"m_kn{i}", x + 14, 131, 184, 16, f"Form.kpi.n{i}", 10)
rect("card_prod", 212, 160, 700, 272)
text("t_prodTitle", 228, 170, 500, 18, "Portfolio production — last 30 days (click a day to see its faults)", 13, True)
pic("prodPic", 222, 196, 680, 228, "Form.prodPic")
rect("card_fc", 922, 160, 346, 272)
text("t_fcTitle", 936, 170, 200, 18, "Next 7 days (Open-Meteo)", 13, True)
button("btnForecast", 1160, 167, 98, "Update")
listbox("lb_forecast", 930, 200, 330, 196, "Form.forecastRows", [("Day", "This.day", 62), ("Sky", "This.sky", 66), ("kWh/m²", "This.irr", 60), ("Expected", "This.expected", 126)], current=False)
value("m_fcNote", 936, 400, 322, 28, "Form.forecastNote", 10, multi=True)
rect("card_rank", 212, 442, 520, 326)
text("t_rankTitle", 228, 452, 480, 18, "Performance ratio by site, last 30 days (click to open)", 13, True)
pic("rankPic", 222, 476, 500, 286, "Form.rankPic")
rect("card_exc", 742, 442, 526, 326)
text("t_excTitle", 756, 452, 480, 18, "Exception centre (double-click to act)", 13, True)
listbox("lb_exc", 748, 478, 514, 284, "Form.excRows", [("Type", "This.kind", 92), ("What", "This.what", 268), ("Site", "This.site", 136)])

page()  # 2: assets
rect("card_map", 212, 74, 610, 486)
pic("mapPic", 217, 79, 600, 476, "Form.mapPic")
field("in_siteFilter", 212, 568, 240, "Form.siteFilter", placeholder="Filter by site, city or customer — press Tab")
button("btnAddSite", 712, 566, 110, "Add site…")
listbox("lb_sites", 212, 596, 610, 172, "Form.siteRows", [("Site", "This.name", 160), ("City", "This.city", 110), ("Customer", "This.customer", 180), ("kWp", "This.kWp", 60), ("Faults", "This.faults", 80)])
rect("card_insp", 832, 74, 436, 694)
value("t_siteName", 848, 84, 404, 26, "Form.site.name", 18, True)
value("m_siteAddr", 848, 112, 404, 16, "Form.site.address", 11)
value("t_siteStats", 848, 134, 404, 34, "Form.site.stats", 12, multi=True)
text("m_invTitle", 848, 172, 300, 16, "Inverters", 11, True)
listbox("lb_inv", 838, 190, 424, 122, "Form.invRows", [("Inverter", "This.label", 68), ("Model", "This.model", 156), ("kWp", "This.kWp", 56), ("Status", "This.status", 128)])
text("m_strTitle", 848, 318, 300, 16, "Strings of the selected inverter", 11, True)
listbox("lb_str", 838, 336, 424, 122, "Form.strRows", [("String", "This.label", 80), ("Module", "This.module", 200), ("Panels", "This.count", 60), ("kWp", "This.kWp", 68)], current=False)
value("m_contract", 848, 466, 404, 48, "Form.site.contract", 11, multi=True)
value("m_forecast", 848, 518, 404, 62, "Form.site.forecast", 11, multi=True)
pic("sitePic", 842, 582, 418, 140, "Form.sitePic")
button("btnWeather", 842, 732, 104, "Weather")
button("btnSiteFault", 950, 732, 104, "Report fault…")
button("btnDossier", 1058, 732, 104, "Dossier PDF")
button("btnSiteWO", 1166, 732, 96, "Faults ›")

page()  # 3: planner
button("btnPrevWeek", 212, 74, 40, "‹")
button("btnToday", 254, 74, 80, "This week")
button("btnNextWeek", 336, 74, 40, "›")
value("t_week", 388, 78, 400, 20, "Form.weekLabel", 13, True)
button("btnPreventive", 1088, 74, 180, "Generate due visits")
rect("card_board", 212, 106, 1056, 352)
pic("boardPic", 217, 112, 1046, 340, "Form.boardPic")
rect("card_wo", 212, 468, 660, 300)
text("t_woTitle", 226, 476, 300, 18, "Open work orders (drafts first)", 13, True)
listbox("lb_wo", 218, 498, 648, 264, "Form.woRows", [("Number", "This.number", 70), ("Site", "This.site", 130), ("Task", "This.title", 180), ("Status", "This.status", 70), ("When", "This.when", 198)])
rect("card_wod", 882, 468, 386, 300)
value("t_woName", 896, 478, 360, 20, "Form.wo.heading", 14, True)
value("t_woText", 896, 502, 360, 188, "Form.wo.text", 11, multi=True)
button("btnSchedule", 892, 698, 118, "Schedule…")
button("btnStart", 1014, 698, 118, "Start")
button("btnComplete", 1136, 698, 126, "Complete…")
button("btnCancelWO", 892, 732, 118, "Cancel order")
button("btnJobSheet", 1136, 732, 126, "Job sheet PDF")

page()  # 4: faults
drop("dd_fStatus", 212, 74, 170, "Form.dd_fStatus")
drop("dd_fSeverity", 390, 74, 140, "Form.dd_fSeverity")
button("btnClearDrill", 538, 73, 120, "Clear drill-down")
value("m_drill", 668, 79, 300, 18, "Form.drillLabel", 11)
button("btnDetect", 986, 73, 140, "Detect anomalies")
button("btnReport", 1130, 73, 138, "Report fault…")
rect("card_faults", 212, 106, 1056, 330)
listbox("lb_faults", 218, 112, 1044, 318, "Form.faultRows", [("Number", "This.number", 74), ("Site", "This.site", 130), ("Fault", "This.title", 250), ("Severity", "This.severity", 70), ("Status", "This.status", 96), ("Detected", "This.detected", 92), ("Response", "This.sla", 130), ("Lost kWh", "This.lost", 70), ("Work order", "This.wo", 118)])
button("btnAck", 212, 442, 130, "Acknowledge")
button("btnMakeWO", 346, 442, 160, "Create work order")
value("m_faultMsg", 516, 447, 750, 18, "Form.faultMsg", 11)
for i, (n, t) in enumerate([("pareto", "Lost energy by cause (click)"), ("mttr", "Mean hours to repair by inverter"), ("month", "Faults per month (click)")]):
    x = 212 + i * 354
    rect(f"card_{n}", x, 476, 348, 292)
    text(f"t_{n}", x + 14, 486, 320, 18, t, 12, True)
    pic(f"{n}Pic", x + 6, 510, 336, 252, f"Form.{n}Pic")

page()  # 5: reports
rect("card_contracts", 212, 74, 480, 400)
text("t_conTitle", 226, 84, 300, 18, "Maintenance contracts", 13, True)
listbox("lb_contracts", 218, 108, 468, 360, "Form.conRows", [("Site", "This.site", 130), ("Contract", "This.number", 92), ("Tier", "This.tier", 68), ("Ends", "This.ends", 84), ("Status", "This.status", 78)])
rect("card_settle", 702, 74, 566, 400)
value("t_conName", 718, 84, 360, 22, "Form.settle.heading", 15, True)
drop("dd_period", 1100, 82, 154, "Form.dd_period")
value("t_settle", 718, 116, 536, 308, "Form.settle.text", 12, multi=True)
button("btnIssue", 1108, 436, 148, "Issue report + PDF")
value("m_docMsg", 718, 441, 384, 18, "Form.docMsg", 11)
rect("card_docs", 212, 484, 1056, 284)
text("t_docsTitle", 226, 494, 400, 18, "Issued documents (snapshots — reprint is always identical)", 13, True)
button("btnReprint", 1108, 490, 152, "Export PDF again")
listbox("lb_docs", 218, 522, 1044, 240, "Form.docRows", [("Number", "This.number", 90), ("Kind", "This.kind", 110), ("Title", "This.title", 250), ("Site", "This.site", 190), ("Period", "This.period", 110), ("Version", "This.version", 70), ("Issued", "This.issued", 200)])

page()  # 6: inventory
rect("card_parts", 212, 74, 620, 500)
text("t_partsTitle", 226, 84, 300, 18, "Spare parts", 13, True)
listbox("lb_parts", 218, 108, 608, 420, "Form.partRows", [("SKU", "This.sku", 92), ("Part", "This.name", 220), ("In stock", "This.stock", 70), ("Reorder at", "This.reorder", 80), ("Unit cost", "This.cost", 80), ("State", "This.state", 66)])
button("btnReceive", 690, 538, 134, "Receive 5 units")
value("m_partMsg", 226, 544, 450, 18, "Form.partMsg", 11)
rect("card_moves", 842, 74, 426, 500)
text("t_movesTitle", 856, 84, 300, 18, "Stock movements", 13, True)
listbox("lb_moves", 848, 108, 414, 460, "Form.moveRows", [("Date", "This.day", 90), ("Qty", "This.qty", 50), ("Reason", "This.reason", 260)], current=False)
rect("card_tech", 212, 584, 1056, 184)
text("t_techTitle", 226, 594, 300, 18, "Technicians", 13, True)
listbox("lb_tech", 218, 618, 1044, 144, "Form.techRows", [("Name", "This.name", 180), ("Base", "This.city", 140), ("Skills", "This.skills", 320), ("Rate", "This.rate", 100), ("Booked this week", "This.booked", 290)], current=False)

page()  # 7: search
field("in_q", 212, 74, 330, "Form.q.text", placeholder="Search names, codes, serials, notes…")
drop("dd_scope", 550, 73, 140, "Form.dd_scope")
drop("dd_sStatus", 696, 73, 140, "Form.dd_sStatus")
drop("dd_sSeverity", 842, 73, 120, "Form.dd_sSeverity")
button("btnSearch", 1168, 72, 100, "Search", defaultButton=True)
text("m_from", 212, 109, 36, 16, "From", 11)
field("in_from", 250, 106, 100, "Form.q.from", "date")
text("m_to", 362, 109, 20, 16, "To", 11)
field("in_to", 386, 106, 100, "Form.q.to", "date")
text("m_kwp", 498, 109, 66, 16, "Min kWp", 11)
field("in_kwp", 566, 106, 60, "Form.q.minKWp", "number")
drop("dd_saved", 640, 105, 180, "Form.dd_saved")
drop("dd_history", 826, 105, 180, "Form.dd_history")
button("btnSaveSearch", 1012, 104, 120, "Save search")
button("btnExport", 1138, 104, 130, "Export CSV")
rect("card_results", 212, 142, 1056, 626)
value("m_count", 226, 150, 700, 18, "Form.countLabel", 11)
listbox("lb_results", 218, 174, 1044, 588, "Form.resultRows", [("Type", "This.kind", 100), ("Reference", "This.ref", 140), ("Title", "This.title", 300), ("Detail", "This.detail", 320), ("Status", "This.status", 90), ("Date", "This.date", 90)])

page()  # 8: settings
rect("card_look", 212, 74, 520, 330)
text("t_look", 228, 84, 300, 18, "Appearance and preferences", 13, True)
for i, (n, lab) in enumerate([("family", "Theme"), ("appearance", "Light / dark"), ("accent", "Accent colour"), ("density", "Row density"), ("landing", "Open on")]):
    y = 118 + i * 38
    text(f"m_{n}", 228, y + 4, 130, 18, lab, 12)
    drop(f"dd_{n}", 366, y, 240, f"Form.dd_{n}")
add("chkForecast", type="checkbox", left=366, top=312, width=260, height=22, text="Show forecast on the overview", dataSource="Form.showForecast", dataSourceTypeHint="boolean", events=["onClick"])
text("m_chk", 228, 314, 130, 18, "Overview", 12)
value("m_prefPath", 228, 346, 490, 46, "Form.prefPath", 10, multi=True)
rect("card_data", 742, 74, 526, 330)
text("t_data", 758, 84, 300, 18, "Demonstration data", 13, True)
value("m_dataText", 758, 110, 494, 220, "Form.dataText", 12, multi=True)
button("btnReset", 758, 366, 180, "Reset demo data…")
rect("card_api", 212, 414, 1056, 354)
text("t_api", 228, 424, 600, 18, "External services — provenance of every request", 13, True)
listbox("lb_api", 218, 448, 1044, 314, "Form.apiRows", [("When", "This.when", 190), ("Service", "This.service", 170), ("HTTP", "This.status", 60), ("Result", "This.result", 120), ("Request", "This.url", 500)], current=False)

write("Main", pages, W, H, "HelioGrid", events=("onLoad", "onClick", "onDoubleClick", "onSelectionChange", "onDataChange", "onTimer", "onUnload"))

# ---------------------------------------------------------------- dialogs
def dialog(name, w, h, title, build):
    global P, pages
    pages = []
    page(); rect("bg_dlg", 0, 0, w, h, 0)
    page(); build()
    value("m_msg", 20, h - 76, w - 40, 32, "Form.message", 11, multi=True)
    button("btnCancel", w - 220, h - 40, 90, "Cancel", action="cancel")
    button("btnOK", w - 120, h - 40, 100, "OK", defaultButton=True)
    write(name, pages, w, h, title, events=("onLoad", "onClick", "onDoubleClick", "onSelectionChange", "onDataChange", "onTimer"))

def label(n, y, s): text(f"m_{n}", 20, y + 4, 110, 18, s, 12)
def fault():
    for i, (n, l) in enumerate([("site", "Site"), ("inv", "Equipment"), ("code", "Fault")]):
        label(n, 20 + i * 36, l); drop(f"dd_{n}", 140, 20 + i * 36, 320, f"Form.dd_{n}")
    label("date", 128, "Detected on"); field("in_date", 140, 128, 120, "Form.date", "date")
    label("hour", 164, "Hour (0–23)"); field("in_hour", 140, 164, 60, "Form.hour", "integer")
dialog("FaultDialog", 480, 290, "Report a fault", fault)
def schedule():
    value("t_what", 20, 16, 440, 34, "Form.what", 13, True, multi=True)
    label("tech", 62, "Technician"); drop("dd_tech", 140, 62, 260, "Form.dd_tech")
    label("date", 100, "Date"); field("in_date", 140, 100, 120, "Form.date", "date")
    label("hour", 136, "Start"); drop("dd_hour", 140, 136, 120, "Form.dd_hour")
    button("btnSuggest", 280, 135, 150, "Suggest free slot")
dialog("ScheduleDialog", 480, 270, "Schedule work order", schedule)
def complete():
    value("t_what", 20, 16, 520, 20, "Form.what", 13, True)
    text("m_partsHint", 20, 44, 520, 16, "Type the quantity used for each part (click a Qty cell).", 11)
    listbox("lb_use", 20, 64, 520, 210, "Form.useRows", [("Part", "This.name", 300), ("In stock", "This.stock", 100), ("Qty used", "This.qty", 100)], current=False, editable=(2,))
    label("notes", 284, "Findings"); field("in_notes", 140, 284, 400, "Form.notes", h=60, multi=True)
dialog("CompleteDialog", 560, 440, "Complete work order", complete)
def site():
    label("name", 20, "Site name"); field("in_name", 140, 20, 360, "Form.name")
    label("cust", 54, "Customer"); drop("dd_cust", 140, 54, 360, "Form.dd_cust")
    label("query", 90, "Address / town"); field("in_query", 140, 90, 270, "Form.query")
    button("btnFind", 418, 88, 82, "Find")
    listbox("lb_hits", 20, 124, 480, 120, "Form.hitRows", [("Match (OpenStreetMap / Open-Meteo)", "This.label", 330), ("Lat", "This.lat", 75), ("Lon", "This.lon", 75)])
    label("tilt", 254, "Panel tilt (°)"); field("in_tilt", 140, 254, 60, "Form.tilt", "number")
dialog("SiteDialog", 520, 370, "Add a site", site)
print("screen forms written")
