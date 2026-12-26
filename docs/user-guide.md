# User guide

## Start

Open `Project/HelioGrid.4DProject` with 4D 21.3 or later (macOS) and create a data file when asked. The demo data is created on first launch only. The window opens on your chosen landing page. If you closed it, use **File ▸ Open HelioGrid** (⌘O). ⌘1–⌘8 switch pages.

## Pages

| Page | What you do there |
|---|---|
| Overview ⌘1 | Read the figures and the forecast. Click a day in the chart to see its faults, a site bar to open it, double-click an exception to act on it. |
| Assets ⌘2 | Click the map or the list. Inspect inverters and strings. **Weather** fetches a forecast, **Report fault…** records one, **Dossier PDF** issues the site dossier, **Add site…** geocodes an address. |
| Planner ⌘3 | Browse the technician week. Select an order, then **Schedule…**, **Start**, **Complete…**, **Cancel order** or **Job sheet PDF**. **Generate due visits** drafts preventive work. |
| Faults ⌘4 | Filter, **Acknowledge**, **Create work order**, **Detect anomalies**. Click the analysis bars to drill down; **Clear drill-down** resets. |
| Reports ⌘5 | Pick a contract and a month, read the settlement, **Issue report + PDF**. Reprint any issued document with **Export PDF again**. |
| Inventory ⌘6 | Stock, movements and technicians. Receive five of a part. |
| Search ⌘7 | Search by scope, text, status, severity, dates and minimum capacity. Save a search, recall recent ones, export the results to CSV, double-click to open. |
| Settings ⌘8 | Theme, light/dark/system, accent, density, landing page, forecast on overview. Request log. **Reset demo data…** (asks first; erases your records too). |

PDFs and CSV files are written to a `HelioGrid` folder in your Documents folder.

## Guided tour

Press **Guided tour** (top right). Each of the seven steps explains a business moment and has **Do it for me**.

1. **Read the exceptions**: a critical inverter trip at La Campiña is past its response time.
2. **Find the asset** on the map and in the hierarchy; press **Weather**.
3. **Acknowledge and raise work**; a second order for the same fault is refused.
4. **Book a technician**: **Schedule…**, **Suggest free slot**; an occupied slot is refused.
5. **Do the job**: **Start**, **Complete…** with one inverter fan. Ask for more IGBT modules than are in stock to see the rollback.
6. **Settle the contract**: Viñedo Alto, November 2026. The performance ratio is below guarantee; issue the report.
7. **Trace it** with Search.

Use **Reset demo data…** to run the scenario again from the start.

## Messages you may see

| Message | Meaning |
|---|---|
| "… is already booked on WO-…" | The technician is busy then; choose another slot or use **Suggest free slot**. |
| "Not enough stock of …" | Nothing was saved. Reduce the quantity or receive stock. |
| "A work order already exists for this item." | Open the existing one from the fault. |
| "No response from open-meteo (offline?)." | The cached forecast stays on screen. |
