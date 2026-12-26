# External API integrations

All requests go through `cs.Http.getJSON` (4D `HTTPRequest`, 12 s timeout, user agent `HelioGrid-Demo/1.0`). Each call writes an `ApiLog` row with service, URL, time, HTTP status, outcome and payload; Settings lists the latest 60. No API keys are used.

| Service | Used for | Terms |
|---|---|---|
| [Open-Meteo forecast](https://open-meteo.com/) | 7-day weather and tilted-plane irradiance per site | Free for non-commercial use, data CC BY 4.0 |
| [OpenStreetMap Nominatim](https://operations.osmfoundation.org/policies/nominatim/) | Geocoding a new site's address | Max 1 request/s, identifying user agent, © OpenStreetMap contributors |
| [Open-Meteo geocoding](https://open-meteo.com/en/docs/geocoding-api) | Fallback when Nominatim finds nothing | As Open-Meteo |

## Forecast (`cs.WeatherAPI`)

`GET https://api.open-meteo.com/v1/forecast?latitude=…&longitude=…&daily=weather_code,temperature_2m_max&hourly=global_tilted_irradiance&tilt=…&azimuth=…&forecast_days=7&timezone=auto`

- Hourly irradiance is summed per day to kWh/m². Values outside 0–1600 W/m², missing series or mismatched lengths are rejected.
- Expected energy is derived from the forecast and the site's recent performance ratio.
- Cache: rows in `ForecastDay` are reused within the same clock hour unless forced.
- Failure: cached rows are left untouched and the message says their age.

## Geocoding (`cs.GeoAPI`)

A successful response for the same query is replayed from `ApiLog` without a network call. Coordinates chosen for a new site are stored with their source and time.

## Offline behaviour

No business rule depends on a service. Without a network the application works fully; only the forecast panel and address lookup report that they could not connect.

## Limits

Calls are synchronous, so the window waits while a service answers. The free Open-Meteo tier is for non-commercial use; a commercial operator would need its subscription. Parsers are tested against fixtures in `Resources/fixtures`; live calls are exercised by the GUI acceptance run.

The demo's history is fixed "as of" 15 December 2026, while forecasts are for the real current dates.
