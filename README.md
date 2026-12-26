# HelioGrid

Renewable energy asset management for an independent solar operator, as a native 4D 21.3 desktop application: installations, inverters and strings, maintenance contracts, technicians, inspections, production, faults, work orders and performance reports.

**Site:** <https://miyako.github.io/4d-demo-heliogrid-ai/> · **Brochure:** [PDF](site/public/HelioGrid-brochure.pdf) · Business brief: [BRIEF.md](BRIEF.md) · Assignment: [INSTRUCTIONS.md](INSTRUCTIONS.md)

![Overview](docs/screenshots/01-overview.png)

## Features

- Exception-led dashboard with 30-day production against weather-adjusted expectation and a 7-day forecast.
- Geographical asset explorer down to string level.
- Fault triage with contractual response times, root-cause analysis and drill-down.
- Technician week board; preventive visits from plans; conflict-checked scheduling.
- Transactional work completion (stock, costs, fault, inverter, plan).
- Monthly contract settlement; versioned performance reports, job sheets and site dossiers as PDF.
- Search with criteria, saved searches, history and CSV export.
- Three theme families in light, dark or system appearance, accents, density, landing page.
- Seven-step guided tour; deterministic demo data with a confirmed reset.
- Open-Meteo and OpenStreetMap integrations with cache and request log. No plug-ins, no 4D Web Server, no paid APIs.

| | |
|---|---|
| ![Assets](docs/screenshots/02-assets.png) | ![Planner](docs/screenshots/05-planner-scheduled.png) |
| ![Reports](docs/screenshots/07-reports.png) | ![Midnight theme](docs/screenshots/13-faults-midnight.png) |

## Install and launch

1. 4D 21.3 or later on macOS.
2. Clone this repository and open `Project/HelioGrid.4DProject`.
3. Create a data file when asked. Demo data (12 sites, as of 15 December 2026) is created on first launch.
4. If the window is closed, use **File ▸ Open HelioGrid** (⌘O).

## The main workflow

A critical inverter trip at La Campiña is past its response time. From the exception list: open the fault, find the asset, acknowledge and raise a work order, book a technician, complete the job with a spare fan, then settle November for Viñedo Alto and issue the report. **Guided tour** walks through it; details in the [user guide](docs/user-guide.md).

## Verify

```bash
tools/test.sh
```

```bash
tools/evidence.sh
```

Last run: compile clean, 88/88 automated checks, 18/18 in-application checks, 6/6 after reopening. The in-application checks call the button handlers; no real mouse clicks were tested. See [testing and evidence](docs/testing.md), including reviewer acceptance steps.

## Documentation

| | |
|---|---|
| [Architecture and domain model](docs/architecture.md) | [Data model](docs/data-model.md) |
| [Design rationale](docs/design.md) | [External APIs](docs/apis.md) |
| [User guide](docs/user-guide.md) | [Limitations](docs/limitations.md) |
| [Tests and evidence](docs/testing.md) | [Sample PDFs](docs/evidence/samples/) |

## Limitations in brief

Single user, macOS only tested, no editing screens for master data, synchronous network calls, synthetic data with a fixed date. Full list: [docs/limitations.md](docs/limitations.md).

## Website and brochure

The site is in `site/` (Astro), published by `.github/workflows/pages.yml`. `tools/brochure.sh` rebuilds the brochure PDF with Google Chrome. Illustrations were generated with ByteDance Seedream 4.5 through OpenRouter.

## Run statistics

Built autonomously by Claude Code. Figures were read from this build session's transcript, including its one sub-agent, up to the writing of this file (26 December 2026, about 09:52 UTC). The final commit, publication and report come after and are **not** counted. The session that started this one is not counted either.

| Measure | Value |
|---|---|
| Models | Claude Sonnet 5.6; Claude Haiku 5.5 appears in the same transcripts |
| Total tokens | ≈ 17.5 million |
| — uncached input | 158 |
| — cache write | 506,526 |
| — cache read | 16,805,027 |
| — output | 188,753 |
| Model requests | 78 |
| Elapsed work time | ≈ 49 minutes (09:02–09:51 UTC), including two waits of about 10 minutes each in the transcript |
| OpenRouter | 3 images at a listed $0.04 each ($0.12). Account usage rose by $0.29 over the session; the other $0.17 is not attributed |

The token counts are the API usage fields, summed once per response. Elapsed time is wall clock between the first and last transcript entry, not compute time.

## Credits

4D conventions, pitfalls and the form and catalog schemas came from [miyako/skills](https://github.com/miyako/skills) (`4d-skills`), read during the build.

Weather data by [Open-Meteo](https://open-meteo.com/) (CC BY 4.0). Geocoding © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors. All companies, people and sites are fictional.
