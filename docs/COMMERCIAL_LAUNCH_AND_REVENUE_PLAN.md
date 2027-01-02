# Decidoo Commercial Launch & Revenue Plan

Status: execution plan for a zero-incremental-budget pilot. This document does not authorize production deployment, paid services, live billing, or legal commitments.

## 1. Product definition

Decidoo is a food-only decision platform. Its core job is to turn "What should I eat?" into a useful, explainable decision using the user's meal moment, budget, preferences, dietary constraints, location when permitted, and available restaurant/menu data.

The consumer experience remains free at launch. Trust is the product's main asset: recommendations must remain relevant, dietary and availability constraints are hard filters, and paid placement must be visibly labelled and capped so it cannot buy an unsuitable result.

## 2. Revenue model: sequence, not seven simultaneous launches

### Launch order

1. **Restaurant SaaS subscription (primary recurring revenue):** free basic listing; paid tools only after a restaurant sees measurable value. Initial paid features: verified profile workflow, menu/operating-hours management, performance analytics, campaign controls and multi-branch tools as appropriate.
2. **Sponsored visibility (secondary):** prepaid, time-bounded and geographically/contextually targeted campaigns. Clearly label every sponsored result. Do not charge for impressions in the performance channel. Enforce relevance, availability, dietary, distance and budget eligibility before any sponsored ranking adjustment.
3. **Referral / order / reservation commissions (partner-dependent):** add only where a real provider or restaurant agreement, attribution path, cancellation/refund treatment and settlement terms exist. Until then, use outbound links with transparent partner disclosure; do not represent clicks as completed orders.
4. **Optional consumer premium (later):** defer until there is evidence of repeat usage and a feature users actively request. Keep the essential food-decision journey free. Never paywall allergy or safety-critical controls.
5. **Corporate, API and aggregate insights (later):** defer until privacy, consent, minimum aggregation thresholds, contracts and a repeatable sales process are in place. Never sell identifiable or sensitive user-level data.

### First pilot offer

- Invite a small cohort of restaurants in one selected launch area.
- Offer basic listing and menu onboarding free during the pilot.
- Agree a defined pilot period and measurable success criteria before any fee.
- Do not promise guaranteed footfall, orders, ranking or revenue.
- Collect menu accuracy, opening-hours accuracy, recommendation views, restaurant opens, navigation starts and partner-attributed conversions.
- At the end of the pilot, show each restaurant its own results and test willingness to pay for the tools that created measurable value.

### Pricing policy

No public price is approved in this plan. Existing client-side USD sample prices are placeholders, not a Turkish price list and must not be presented as live offers.

Test pricing only after the pilot demonstrates value. Prepare three simple local-currency packages:
- Free: basic listing and menu profile.
- Growth: analytics, verified profile workflow and campaign tools.
- Pro: deeper insights and multi-location features where relevant.

For the first pricing experiment, test clearly disclosed monthly price points with a small number of restaurants; record objections, conversion, retention and support burden. Confirm VAT, invoice issuer, cancellation, refund and consumer/merchant terms with qualified local counsel/accountant before accepting payment. Never hardcode a price in the mobile client as the source of truth.

## 3. Revenue mechanics and guardrails

- Consumer recommendations stay free in the initial launch.
- Restaurant subscription entitlements must be checked server-side.
- Campaign budgets are held in a pending state until a verified payment-provider event is received.
- Payment confirmation must use a provider-native signed webhook adapter; the internal shared-secret endpoint is not itself a payment integration.
- Billable actions must be attributable to a recommendation/session, deduplicated by idempotency key, fraud-screened and visible in a restaurant statement.
- A restaurant must be able to pause/cancel campaigns and understand every charge.
- Refunds and reversals must be represented in the accounting ledger, not destructive edits.
- Sponsored content is labelled in the user's language and never bypasses hard suitability filters.
- No manual editing of production billing records to simulate revenue.

## 4. Product readiness gates

### Consumer journey
- Fresh install and first paint without network access.
- Registration, login, refresh, logout and account deletion.
- Ask for a food decision without granting location.
- Optional location flow with deny/revoke handling.
- Preferences, budget, meal moment and cuisine filters.
- Explain why each result is recommended.
- Restaurant and dish details show current menu price, currency, opening status and data freshness.
- Empty, stale, offline, timeout and API error states are understandable.
- Favorites/history persist as designed and sync safely.
- Turkish and English copy are complete; additional locales only after translations are reviewed.
- Accessibility, text scaling and small-screen layouts pass.

### Restaurant journey
- Restaurant owner registration and ownership verification.
- Create/edit restaurant profile, menu categories, meals, prices, allergens and opening hours.
- Submit for moderation; unapproved restaurants never appear as active inventory.
- Owner/staff permissions are enforced server-side.
- Dashboard shows attributed views/actions and data freshness.
- Campaign creation, pending payment, pause/cancel and reporting are tested without live charging.
- Restaurant data correction and support process exists.

### Operations and security
- HTTPS-only production API; health and readiness checks.
- Production and staging data are separated.
- Secrets are stored only in Render/GitHub secret stores, never in source or mobile builds.
- Database backup and restore drill is completed before real users depend on the service.
- Rate limits, abuse protection, audit logs and dependency checks are reviewed.
- Account deletion, privacy requests and consent records are tested end-to-end.
- Privacy policy, support contact, terms, store disclosures and actual SDK behavior agree.
- No analytics event contains raw precise location, allergy details, email, phone or access tokens.

## 5. Measurement

Track a small event vocabulary:
- decision_requested
- decision_results_shown
- recommendation_opened
- restaurant_opened
- navigation_started
- favorite_added / favorite_removed
- feedback_positive / feedback_negative
- restaurant_menu_updated
- campaign_created / campaign_paused
- partner_outbound_clicked
- partner_conversion_confirmed (only when partner evidence exists)

Core product metrics:
- decision completion rate = results shown / decision requests
- restaurant intent rate = restaurant opens / results shown
- navigation intent rate = navigation starts / results shown
- repeat decision rate by 7-day and 30-day cohorts
- menu freshness and opening-hours accuracy
- recommendation complaint / unsuitable-result rate

Core business metrics:
- restaurants onboarded and activated
- percentage with complete, current menus
- free-to-paid restaurant conversion
- monthly recurring revenue (MRR), churn and net revenue retention
- sponsored campaign renewal rate and attributable cost per qualified action
- partner referral conversion and net commission actually settled
- support time per restaurant and gross margin after payment/provider costs

Do not optimise for downloads alone. The first proof is repeated useful decisions and restaurants renewing because measurable customers/actions arrive.

## 6. Zero-budget operating model

- Keep the current GitHub repository and existing GitHub Actions.
- Keep the existing Render service only while its current plan and limits remain adequate.
- Use synthetic test data and manual restaurant onboarding for the first pilot.
- Use existing Open-Meteo integration where it meets requirements; do not add a paid weather API.
- Avoid paid LLM APIs. Keep a deterministic fallback so the product works without an AI-provider key.
- Do not add a new cloud worker, database, analytics SaaS or paid monitoring product without explicit approval.
- Use a spreadsheet/CSV export for pilot reporting before building a large BI system.
- Treat free-tier limits, cold starts and database availability as launch risks; do not promise production-grade uptime on a free plan.

## 7. Release sequence

### Phase A — Technical verification
- Confirm which Flutter entry path the build uses and the exact API base URL embedded in the APK.
- Verify the current Render API /health and /ready endpoints from an external network.
- Run backend typecheck/tests/build and Flutter analyze/tests/build.
- Run physical Android install tests against a non-production/staging dataset.
- Fix any placeholder API URL, demo-mode leakage or production-data exposure before distributing a wider beta.

### Phase B — Closed pilot
- Choose one launch area based on verified restaurant supply, not assumptions.
- Recruit a small, manually onboarded restaurant cohort.
- Verify each listing, menu, price and operating hour with the restaurant.
- Invite a small tester cohort and run the complete consumer and restaurant journeys.
- Measure weekly; fix menu quality, recommendation relevance and onboarding friction before adding features.

### Phase C — First revenue
- Publish the approved restaurant packages and terms.
- Start with manual invoicing/contracted pilot billing only if legally and operationally approved.
- Integrate one suitable local payment provider in sandbox, then test signed webhooks, failures, duplicate events, refunds and reconciliation.
- Activate live billing only after provider, tax, invoice, refund and support flows pass and the founder approves.

### Phase D — Public release
- Production API and database are backed up and monitored.
- Android release AAB is signed with the owner's keystore and tested on physical devices.
- Google Play declarations match the actual app; account deletion and privacy/support URLs work.
- iOS release is a separate gate requiring Apple credentials and TestFlight verification.
- Roll out gradually and retain a rollback plan.

## 8. Current known blockers from repository review

- The existing Render API service is on a free plan; cold starts, resource limits and database plan/retention must be verified before a public launch.
- The current repository includes monetization domain models and owner APIs, but no production payment-provider adapter is wired.
- The consumer Revenue Hub contains client-side sample prices in USD and a placeholder purchase action. These are not a functioning checkout and should not be exposed as a live offer.
- Restaurant onboarding/data supply and menu freshness require an operational process and verified inventory.
- The generated debug APK is a development artifact, not a signed store release. Its embedded API URL and environment flags must be verified before treating it as a usable beta.
- Privacy policy/support contact, legal terms, payment/tax treatment and store declarations require final owner review.
- A passing CI build proves compilation/tests for that commit; it does not prove production readiness or commercial viability.

## 9. Approval boundaries

This plan authorizes analysis, documentation, synthetic tests, isolated development branches and draft pull requests only. It does not authorize:
- merging to main;
- deploying or changing the live Render service;
- production database migrations or edits;
- changing production secrets or API endpoints;
- charging a card, creating paid subscriptions or enabling live campaigns;
- purchasing services, domains, ads or infrastructure;
- signing legal agreements or making commercial promises.

Each such action requires explicit founder approval.
