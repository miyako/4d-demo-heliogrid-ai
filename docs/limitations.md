# Limitations and deferred work

## Scope

- Single user on a local data file. No accounts, roles, client/server deployment or multi-user conflict testing.
- No editing screens for customers, contracts, inverters, strings, technicians, parts or plans. A new site can be added but not equipped.
- No action closes a `resolved` fault; `closed` appears only in seeded history.
- Recently opened records are stored in preferences but not shown anywhere.
- Saved filters exist only as saved searches.
- English only; no XLIFF. Currency is euro only.
- Menus are minimal (File, Edit, Mode); the forms do not set a `menuBar` property.
- No shared-element animation (Hero was not used).

## Data and calculations

- All business data is synthetic, fixed "as of" 15 December 2026. Forecasts are real and dated today, so the two calendars do not match.
- Historical irradiation is seeded, not fetched.
- Degradation uses the first string's module model. Availability assumes 10 daylight hours every day.
- The penalty model is a demonstration, not a legal or billing calculation.

## Interface

- The map coastline is schematic.
- Network calls block the window until they answer or time out.
- Some list columns are wider than their list allows for a scroll bar; the last column can be clipped by a few pixels.
- Only macOS with 4D 21.3 LTS was tested. Windows was not.
- Accessibility with a screen reader was not tested; SVG charts, map and board have no text alternative beyond the adjacent lists.

## Testing gaps

- GUI checks call the same handlers as the buttons; they do not synthesise mouse clicks or typing.
- Not exercised through the interface: confirmation and alert dialogs, **Reset demo data…**, CSV export button, saved-search buttons. Reset and CSV are covered or partly covered at service level only.
- Charts in PDFs require full 4D: `tool4d` does not rasterise SVG.
