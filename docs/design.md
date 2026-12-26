# Design rationale

## Two concepts

**A. Control room.** A dark navigation rail and a light (or dark) workspace. The landing page is a dashboard of exceptions; the assets page is a map beside an inspector.

```
┌──────┬────────────────────────────────────────┐
│ Nav  │ KPI   KPI   KPI   KPI   KPI            │
│      ├───────────────────────────┬────────────┤
│  ⌂   │ production, 30 days       │ forecast   │
│  ⚲   ├───────────────────┬───────┴────────────┤
│  ▦   │ PR ranking        │ exception centre   │
└──────┴───────────────────┴────────────────────┘
```

**B. Ledger of days.** One horizontal timeline of the portfolio: a row per site, a column per day, coloured by performance, with faults and visits drawn on it. Selecting a cell opens a drawer.

```
┌───────────────┬──────────────────────────────┐
│ site          │ 1 2 3 4 5 6 7 8 9 … 30       │
│ La Campiña    │ ▓▓▓▓▓▓▓▓▓▓▓▓▓░░!▓▓▓▓  ⚒     │
│ Viñedo Alto   │ ▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒         │
├───────────────┴──────────────────────────────┤
│ drawer: the selected day                     │
└──────────────────────────────────────────────┘
```

## Choice: A

B is elegant for spotting patterns over time, but the operator's day starts with "what needs me now", which a ranked exception list answers directly and a heat strip does not. B also has no natural home for geography, asset hierarchy, contracts or documents, and drawing hundreds of clickable cells with native form objects would fight the platform. A keeps B's strongest idea in two places: the technician week board and the click-through from a production day to its faults.

## Visual identity

- Deep navy rail, warm amber accent: night sky and sunlight.
- Three theme families (Solar, Meadow, Ember), each light and dark, plus four accents. Colours are defined only in `cs.Theme`; form objects carry a role prefix in their names (`bg_`, `card_`, `t_`, `lb_` …) that the theme paints.
- Charts, map, week board and navigation icons are SVG generated from records (`cs.Charts`), so they follow the theme and are clickable.
- Red, amber and green are used only for state, and are paired with text.
- Printed documents use a fixed ink palette, so changing the screen theme never changes a PDF.

Illustrations appear on the website and brochure only, not inside the application.

## What was left out

Hero shared-element transitions were considered and not used: no screen change in this application needs motion to be understood.
