#!/usr/bin/env python3
"""Generates Project/Sources/catalog.4DCatalog (deterministic UUIDs). Run from anywhere."""
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
# type: L longint PK/FK, I longint, R real, B bool, D date, A alpha, T text, O object
T = {"I":4,"R":6,"B":1,"D":8,"A":10,"T":14,"O":21}
TABLES = {
 "Customer": "code:A name:A contactName:A segment:A city:A",
 "Site": "code:A name:A customerID:I address:A city:A country:A latitude:R longitude:R tilt:R azimuth:R commissionedOn:D status:A designPR:R geoSource:A geocodedAt:A",
 "PanelModel": "maker:A model:A wp:I degradationPct:R",
 "InverterModel": "maker:A model:A ratedKW:R",
 "Inverter": "serial:A label:A siteID:I inverterModelID:I installedOn:D status:A",
 "PanelString": "inverterID:I panelModelID:I label:A panelCount:I",
 "Contract": "number:A revision:I siteID:I tier:A startOn:D endOn:D annualFee:R guaranteedPR:R guaranteedAvailability:R penaltyPerPoint:R penaltyCapPct:R responseCritical:I responseMajor:I responseMinor:I visitsPerYear:I status:A",
 "Technician": "code:A name:A city:A skills:A dayHours:I hourlyRate:R active:B",
 "MaintenancePlan": "siteID:I task:A intervalMonths:I durationHours:I nextDueOn:D active:B",
 "Fault": "number:A siteID:I inverterID:I code:A title:A severity:A status:A detectedOn:D detectedHour:I acknowledgedOn:D ackHour:I resolvedOn:D resolvedHour:I excused:B lostKWh:R rootCause:A source:A dedupeKey:A",
 "WorkOrder": "number:A siteID:I inverterID:I faultID:I planID:I technicianID:I kind:A status:A title:A scheduledOn:D startHour:I durationHours:I completedOn:D notes:T labourCost:R partsCost:R dedupeKey:A",
 "Part": "sku:A name:A stockQty:I reorderLevel:I unitCost:R",
 "PartUsage": "workOrderID:I partID:I qty:I unitCost:R",
 "StockMovement": "partID:I workOrderID:I onDay:D qty:I reason:A",
 "Inspection": "siteID:I workOrderID:I technicianID:I inspectedOn:D result:A findings:T",
 "Production": "inverterID:I onDay:D kWh:R downHours:R excusedHours:R",
 "WeatherDay": "siteID:I onDay:D irradiation:R tempMax:R source:A",
 "ForecastDay": "siteID:I onDay:D irradiation:R tempMax:R weatherCode:I fetchedAt:A source:A",
 "IssuedDocument": "number:A kind:A title:A siteID:I refID:I period:A version:I issuedOn:D snapshot:O dedupeKey:A",
 "AuditEntry": "atTime:A entity:A entityID:I action:A fromState:A toState:A detail:A",
 "Counter": "name:A current:I",
 "ApiLog": "service:A url:T fetchedAt:A httpStatus:I success:B detail:A payload:T",
 "AppMeta": "metaKey:A metaValue:A",
}
# (manyTable, fk, oneTable, name_Nto1, name_1toN, integrity)
RELATIONS = [
 ("Site","customerID","Customer","customer","sites"),
 ("Inverter","siteID","Site","site","inverters"),
 ("Inverter","inverterModelID","InverterModel","inverterModel","inverters"),
 ("PanelString","inverterID","Inverter","inverter","panelStrings"),
 ("PanelString","panelModelID","PanelModel","panelModel","panelStrings"),
 ("Contract","siteID","Site","site","contracts"),
 ("MaintenancePlan","siteID","Site","site","plans"),
 ("Fault","siteID","Site","site","faults"),
 ("Fault","inverterID","Inverter","inverter","faults"),
 ("WorkOrder","siteID","Site","site","workOrders"),
 ("WorkOrder","inverterID","Inverter","inverter","workOrders"),
 ("WorkOrder","faultID","Fault","fault","workOrders"),
 ("WorkOrder","planID","MaintenancePlan","plan","workOrders"),
 ("WorkOrder","technicianID","Technician","technician","workOrders"),
 ("PartUsage","workOrderID","WorkOrder","workOrder","usages"),
 ("PartUsage","partID","Part","part","usages"),
 ("StockMovement","partID","Part","part","movements"),
 ("Inspection","siteID","Site","site","inspections"),
 ("Inspection","workOrderID","WorkOrder","workOrder","inspections"),
 ("Inspection","technicianID","Technician","technician","inspections"),
 ("Production","inverterID","Inverter","inverter","production"),
 ("WeatherDay","siteID","Site","site","weather"),
 ("ForecastDay","siteID","Site","site","forecast"),
 ("IssuedDocument","siteID","Site","site","documents"),
]
INDEXED = {"onDay","number","code","status","serial","sku","dedupeKey"}
def u(p, t, f=0): return f"{p}{t:03d}{f:04d}".ljust(32, "0")
names = list(TABLES)
info, out, idx = {}, [], []
out.append('<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE base SYSTEM "http://www.4d.com/dtd/2007/base.dtd" >\n<base name="HelioGrid" uuid="%s" collation_locale="en-gb">\n\t<schema name="DEFAULT_SCHEMA"/>' % u("B",1))
def index(t, f, unique=False, typ=7):
    ti, fields = info[t]
    idx.append(f'\t<index kind="regular" unique_keys="{str(unique).lower()}" uuid="{u("C",ti,fields[f])}" type="{typ}">\n\t\t<field_ref uuid="{u("F",ti,fields[f])}" name="{f}">\n\t\t\t<table_ref uuid="{u("A",ti)}" name="{t}"/>\n\t\t</field_ref>\n\t</index>')
for ti, t in enumerate(names, 1):
    cols = [c.split(":") for c in TABLES[t].split()]
    fields = {"ID":1}
    out.append(f'\t<table name="{t}" uuid="{u("A",ti)}" id="{ti}">')
    out.append(f'\t\t<field name="ID" uuid="{u("F",ti,1)}" type="4" unique="true" autosequence="true" not_null="true" id="1"/>')
    for fi, (n, k) in enumerate(cols, 2):
        fields[n] = fi
        extra = ' limiting_length="255"' if k == "A" else ""
        if k != "O": extra += ' never_null="true"'
        if k == "O": extra += ' blob_switch_size="2147483647"'
        out.append(f'\t\t<field name="{n}" uuid="{u("F",ti,fi)}" type="{T[k]}"{extra} id="{fi}"/>')
    out.append(f'\t\t<primary_key field_name="ID" field_uuid="{u("F",ti,1)}"/>\n\t</table>')
    info[t] = (ti, fields)
for t in names:
    index(t, "ID", True)
    fks = {r[1] for r in RELATIONS if r[0] == t}
    for f in info[t][1]:
        if f in fks or f in INDEXED: index(t, f, False, 3)
for ri, (m, fk, o, n1, nn) in enumerate(RELATIONS, 1):
    mi, mf = info[m]; oi, _ = info[o]
    out.append(f'\t<relation name_Nto1="{n1}" name_1toN="{nn}" uuid="{u("D",ri)}" auto_load_Nto1="false" auto_load_1toN="false" integrity="none" state="1">\n\t\t<related_field kind="source">\n\t\t\t<field_ref uuid="{u("F",mi,mf[fk])}" name="{fk}"><table_ref uuid="{u("A",mi)}" name="{m}"/></field_ref>\n\t\t</related_field>\n\t\t<related_field kind="destination">\n\t\t\t<field_ref uuid="{u("F",oi,1)}" name="ID"><table_ref uuid="{u("A",oi)}" name="{o}"/></field_ref>\n\t\t</related_field>\n\t</relation>')
out += idx
out.append('\t<base_extra>\n\t\t<journal_file journal_file_enabled="false"/>\n\t</base_extra>\n</base>')
(ROOT/"Project/Sources/catalog.4DCatalog").write_text("\n".join(out)+"\n")
print(len(names), "tables", len(RELATIONS), "relations")
