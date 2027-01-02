# Decidoo — Global Pilot & Decision-Fatigue UX

## Pilot geography
Türkiye remains the domestic pilot: all 30 metropolitan municipalities and their districts.
The first international research cohort:
- United Arab Emirates — Dubai
- United Kingdom — London
- United States — New York
- Japan — Tokyo
- Singapore — Singapore
- Mexico — Mexico City
- Brazil — São Paulo
- India — Mumbai
- Indonesia — Jakarta
- France — Paris
- Germany — Berlin

These cities span the Middle East, Europe, North America, Latin America, South Asia and East/Southeast Asia. They are research/rollout candidates, not a claim that restaurant data has been collected. Each starts as NOT_COLLECTED.

## Decision-fatigue experience
1. Ask at most one high-value question at a time; reuse only preferences explicitly saved by the user.
2. First screen: one recommended choice plus at most two alternatives. Give a clear choose action and optional show-more path.
3. Offer an optional current mood/occasion prompt: comfort, energizing, adventurous, light, or sharing. This is a preference, not a psychological diagnosis.
4. Use relevant context only when available: local time, weather, distance, budget, open status, group preferences and meal period.
5. Avoid endless scrolling and repeated forms. Offer one-tap reroll with a short explanation of what changed.
6. In group decisions, show preference compatibility. Allergies and strict dietary restrictions remain hard exclusions.

## Fast trust signals
- Verified restaurant/menu status, source and last checked date.
- Price checked date and currency; never imply a price is current without a timestamp.
- Open-now only when hours are verified for the user's local timezone.
- Dietary/allergen status only when confirmed by restaurant/menu evidence. Unknown means unknown, never safe.
- Ratings/review counts only from traceable sources; show sample size and date where practical.
- “Popular nearby” only when backed by a disclosed, deduplicated event count and time window. Suppress low-volume signals.
- Sponsored placement must be labelled and cannot override safety, availability or relevance.

## Cultural localization guardrails
- Localize language, meal-period labels, currency, date/number formats, cuisine taxonomy and food names.
- Never infer religion, halal/vegetarian status, spice tolerance, income, family structure or taste from nationality, ethnicity, language or location.
- Let users choose dietary requirements and cultural food preferences directly.
- Represent regional cuisines within each city; a country is not one cuisine.
- Test wording with local reviewers; translation alone is insufficient.

## Measurement
Track by locale: median time to selection, completion and abandonment, options viewed, reroll rate, trust-cue interaction, menu/price freshness, post-choice satisfaction, incorrect dietary claims (target zero). Do not optimize clicks alone. Goal: faster, safer, more confident decisions—not more screen time.

## API
GET /v1/regions/global-pilot returns the international city shortlist and localization hints. Geographic coverage does not imply restaurant/menu availability. Discovery continues to show only active, reviewed restaurants.
