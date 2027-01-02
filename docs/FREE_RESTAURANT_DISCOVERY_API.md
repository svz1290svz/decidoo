# Free Restaurant Discovery API

Decidoo's initial restaurant discovery provider is OpenStreetMap data queried through the community-operated Private.coffee Overpass endpoint.

## Endpoint

`GET /v1/discovery/restaurants?latitude=39.93&longitude=32.85&radiusKm=3&limit=50`

- No API key or paid account is required.
- Provider default: `https://overpass.private.coffee/api/interpreter`
- Override with `OVERPASS_API_URL`.
- Timeout: `OVERPASS_API_TIMEOUT_MS` (default 15000).
- Results are cached in-process for 15 minutes.
- A client is limited to one uncached provider request every five seconds.
- Search radius is limited to 0.5–10 km and results to 100.
- Provider failures return 503; the route does not invent fallback data.

## Data quality and trust

This route returns discovery candidates only. It does not create or activate restaurant records in Decidoo's database. Every result has `verified: false` and `menuAvailable: false`. A restaurant must be claimed/verified and its menu confirmed before it can appear as an active recommendation.

OpenStreetMap may contain incomplete or stale records. Phone, website, address and opening hours are optional and must not be treated as verified facts.

## Attribution and licensing

Public displays of this data must show `© OpenStreetMap contributors` and link to the OpenStreetMap copyright/attribution page. OpenStreetMap data is licensed under ODbL; review the share-alike obligations before distributing a database derived from or combined with OSM data.

## Operational note

The Private.coffee endpoint currently advertises free access and commercial use without registration. It is a third-party community service, not an uptime-guaranteed commercial SLA. Decidoo therefore caches results, rate-limits calls, supports endpoint replacement through configuration and must not depend on live Overpass calls for every user interaction. If usage grows, switch to a permitted self-hosted extract/service or a provider with an explicit service agreement; do not overload public community servers.

This integration adds no paid dependency and requires no API key. It does not make restaurant menus, menu prices, stock or business ownership data available automatically.
