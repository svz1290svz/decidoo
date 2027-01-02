# Restaurant and Menu Data Ingestion

## Current verified state

The repository intentionally contains no synthetic restaurant or menu seed records. The importer is available at `backend/tool/import-restaurants.mjs` and accepts a JSON array. Imported restaurants are created as `PENDING_APPROVAL`; imports cannot set a restaurant directly to `ACTIVE`.

The OpenStreetMap discovery endpoint returns candidate businesses only. It marks them `verified: false` and `menuAvailable: false`. It is not an authoritative source for current menus, prices, allergen details, or operating status.

## Required source and verification

For each restaurant, retain a source record outside the public API containing:

- source provider and source URL or owner-submitted record;
- collection date and last verification date;
- business identity and address confirmation;
- owner/contact confirmation where available;
- menu source (owner-confirmed menu, current official menu URL, or dated menu document);
- price confirmation date and currency;
- ingredient and allergen confirmation status.

Do not import a restaurant or meal as active merely because an OpenStreetMap candidate exists. Do not invent prices, menu items, opening hours, ratings, or verification status.

## Import JSON shape

The importer expects an array of restaurant objects:

```json
[
  {
    "name": "OWNER_CONFIRMED_RESTAURANT_NAME",
    "slug": "owner-confirmed-restaurant-slug",
    "city": "PILOT_CITY",
    "addressLine": "OWNER_CONFIRMED_ADDRESS",
    "latitude": 0,
    "longitude": 0,
    "countryCode": "TR",
    "currency": "TRY",
    "status": "PENDING_APPROVAL",
    "categories": [
      {
        "name": "OWNER_CONFIRMED_CATEGORY",
        "meals": [
          {
            "name": "OWNER_CONFIRMED_MENU_ITEM",
            "price": 0,
            "currency": "TRY",
            "ingredients": [],
            "allergens": [],
            "isAvailable": true
          }
        ]
      }
    ]
  }
]
```

Replace every placeholder with verified source data before import. The example is a schema template only, not a real restaurant or menu.

## Import and activation

1. Obtain owner-confirmed restaurant and menu data.
2. Validate the JSON and source evidence.
3. Run `cd backend && npm run catalog:import -- <catalog.json>` against a controlled database connection.
4. Confirm imported restaurants are `PENDING_APPROVAL` and `isVerified=false`.
5. Admin reviews business identity, menu, prices, allergens, and source freshness.
6. Activate only after the review is complete.
7. Reconfirm prices and menu availability on a scheduled cadence; stale data must be marked unavailable or reverified.

## Initial launch geography

The pilot geography is all 30 metropolitan municipalities in Türkiye, including their districts. The canonical city/district catalog is maintained in `backend/src/pilot-regions.ts` and is exposed by `GET /v1/regions/pilot`. Its names are based on the Union of Municipalities of Türkiye source page: https://www.tbb.gov.tr/tr/buyuksehir-belediyeleri.

All 30 cities are enabled for geographic discovery, but their restaurant/menu data status starts as `NOT_COLLECTED`. This is intentional: pilot coverage is not a claim that verified restaurants exist in every city. Only restaurants that pass the source, menu, price, allergen and admin-approval checks above may appear in public discovery. Import records remain `PENDING_APPROVAL` and `isVerified=false` until approved.
