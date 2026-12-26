# Architecture and domain model

## The business

An independent operator looks after solar installations it does not own. It is paid under maintenance contracts that promise a performance ratio, an availability level and response times, and it pays a credit when it falls short. Everything in HelioGrid serves four questions: what is producing, what is broken, who is going there, and what do we owe.

### Actors

| Actor | Responsibility | In the application |
|---|---|---|
| Operations manager | Watches the portfolio, triages faults, settles contracts | The single user of this demo |
| Planner | Books technicians, generates preventive visits | Same user, Planner page |
| Technician | Performs visits, consumes parts, records findings | A record; receives a printed job sheet |
| Customer | Owns sites, receives performance reports | A record; receives PDFs |

There are no user accounts or roles: this is a single-user desktop application.

### Entities and cardinalities

`Customer 1—n Site 1—n Inverter 1—n PanelString`, each string of one `PanelModel`, each inverter of one `InverterModel`. A site has many contracts (revisions), maintenance plans, faults and work orders. A work order may answer one fault or one plan, has at most one technician and uses many parts through `PartUsage`. Production is recorded per inverter per day. See [data-model.md](data-model.md).

### Lifecycles

```mermaid
stateDiagram-v2
  direction LR
  state Fault {
    [*] --> open
    open --> acknowledged : acknowledge
    open --> assigned : visit scheduled
    acknowledged --> assigned : visit scheduled
    assigned --> acknowledged : visit cancelled
    assigned --> resolved : work order completed
    resolved --> closed
  }
```

```mermaid
stateDiagram-v2
  direction LR
  [*] --> draft : from a fault or a plan
  draft --> scheduled : technician booked
  scheduled --> scheduled : rescheduled
  scheduled --> inProgress : start
  inProgress --> completed : complete with parts
  draft --> cancelled
  scheduled --> cancelled
```

`closed` faults exist in the seeded history; no screen action moves `resolved` to `closed` yet (see [limitations](limitations.md)). Contracts are `active` or `superseded`.

### Invariants

- One open fault per site, inverter and fault code.
- One non-cancelled work order per fault, and per plan due date.
- A technician is never double-booked, over their daily hours, or booked at the weekend or outside 08:00–18:00.
- Stock never goes negative.
- Completing a visit changes stock, usage lines, movements, costs, fault, inverter status, plan date and inspection together, or nothing.
- An issued document never changes; a change in figures produces a new version under the same number.
- A fault cannot be detected in the future.

### Calculations

| Figure | Definition |
|---|---|
| DC capacity | Σ modules × module Wp over the site's strings |
| Expected kWh | kWp × irradiation (kWh/m²) × design PR × degradation factor |
| Performance ratio | 100 × actual kWh ÷ (kWp × irradiation) |
| Availability | 100 × (1 − capacity-weighted unexcused down hours ÷ capacity-weighted daylight hours), 10 h a day |
| Penalty | (PR shortfall + availability shortfall, in points) × rate, capped at a share of one month's fee |
| Response SLA | Hours from detection to acknowledgement against the contract limit for the severity |
| Anomaly | An inverter whose 7-day specific yield is under 80 % of its best sibling's |

Simplification: the degradation factor uses the module model of the site's first string.

### History and snapshots

Derived figures (capacity, PR, availability, penalties, counts) are computed, not stored. Four things are stored on purpose as snapshots:

| Snapshot | Why |
|---|---|
| `PartUsage.unitCost`, `WorkOrder.partsCost`, `WorkOrder.labourCost` | A later price or rate change must not rewrite what a past visit cost |
| `IssuedDocument.snapshot` | A reprint must show exactly what the customer received |
| `Contract` revisions | Past months are judged by the terms then in force (the old revision is kept) |
| `ForecastDay`, `ApiLog.payload` | Offline use and provenance of external data |

`IssuedDocument.snapshot` is an object field. It is a frozen rendering description, not a relationship flattened into JSON.

## Layers

```mermaid
flowchart TD
  F[Project forms] --> C[Form controller classes: MainController, *Dialog, Tour]
  C --> S[Services: Performance, Fault, Maintenance, Search, Document]
  C --> P[Presentation: Theme, Charts, Fmt, Prefs]
  S --> D[Db: atomic, require, save, numbering, audit]
  S --> A[API: WeatherAPI, GeoAPI, Http]
  D --> M[(ORDA data model)]
  A --> M
  S --> R[PdfRenderer and Doc_ print forms]
```

| Concern | Where (`Project/Sources/Classes`) |
|---|---|
| Domain model | `SiteEntity`, `InverterEntity`, catalog |
| Business rules | `PerformanceService`, `FaultService`, `MaintenanceService` |
| Persistence helpers | `Db`, `SearchService` |
| External APIs | `Http`, `WeatherAPI`, `GeoAPI` |
| Documents | `DocumentService`, `PdfRenderer` |
| Presentation | `MainController`, `*Dialog`, `Tour`, `Theme`, `Charts`, `Fmt` |
| Preferences | `Prefs` |
| Demo data | `SeedData` |
| Tests and evidence | `TestSuite`, `Evidence` |

Form methods are a few lines that forward events to a controller object. Controllers never write business records directly; they call a service and show its result.

## Transactions

Every multi-record workflow runs through `cs.Db.me.atomic(owner; function; args)`: start a transaction, run, validate; any thrown rule or refused save cancels it and returns `{success: False; message}`. Used by fault report and acknowledge, work-order create, schedule, start, complete and cancel, stock adjustment, forecast storage, document issue, seeding and reset. Rollback is tested by asking for more parts than are in stock and checking that nothing moved.

Concurrency: the deployment is a single user on a local data file. Services re-read records inside the transaction and refuse invalid states, but multi-user locking conflicts have not been designed for or tested.

## Forms and generators

The 16 forms and the catalog are generated by `tools/build_forms.py`, `tools/build_print_forms.py` and `tools/build_catalog.py`. Edit the generator, not the output, or retire the generator once you start editing in the form editor.
