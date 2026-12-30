# Sprint 001 — Repository and Deployment Audit

**Date:** 2026-12-30  
**Scope:** Read-only audit of `main`, the Render service configuration, and the V7 decision-engine branch.  
**Safety:** No production configuration, database, secrets, deployment, or application code was changed.

## Executive summary

The repository contains a Node.js/TypeScript Fastify API under `backend/`, Flutter CI, and a separate backend CI workflow. The live Render service configuration does not match the checked-in Blueprint. The latest three deploy records returned by Render are failed states; no successful deploy was present in that returned page. The live HTTP health endpoint could not be independently verified.

## Findings

### P1 — Render service and Blueprint configuration drift

- Checked-in `render.yaml` declares a Docker web service, `rootDir: backend`, Dockerfile `./Dockerfile`, and health check `/health`.
- Render's live service record reports a Node runtime, empty root directory, Node build/start commands, and an empty health-check path.
- Both point to the same GitHub repository and `main` branch; live auto-deploy is enabled.
- This is material drift. Do not apply a Blueprint sync until the intended runtime and commands are confirmed.

### P1 — Recent deploy records show failures

Render returned these latest records:
- `dep-dajriu7qj5pc73eqq4ig`: `update_failed` (2026-09-14).
- `dep-dajrienqj5pc73eqo9l0`: `build_failed` (2026-09-14).
- `dep-dajrgie7bikc73d80vcg`: `build_failed` (2026-09-14).

Deploy detail responses did not include failure diagnostics. The application request-log query returned no logs for its queried window. Current service health remains unverified; do not infer that the service is down solely from these historical failed deploy records.

### P2 — Backend CI exists, but its dependency-install step is unsafe/noisy

The repository already has `.github/workflows/backend-ci.yml` on `main`. It runs Prisma generation, TypeScript typecheck, backend tests, and build. Therefore the earlier claim that no backend CI exists was incorrect; this section supersedes that earlier observation.

Issues in the original workflow:
- It runs `npm install --package-lock-only` before `npm ci`, which can rewrite the lockfile in the CI workspace and is unnecessary when a committed lockfile is available.
- It does not configure npm dependency caching.
- It does not explicitly set the Node.js setup cache key to `backend/package-lock.json`.
- It has no explicit least-privilege workflow permissions block.

A safer revision was committed only to `agent/ai-development-foundation`: remove lockfile mutation, use `npm ci`, enable lockfile-keyed npm caching, set `contents: read`, and retain typecheck/test/build validation. It also adds a push trigger for the development branch. This revision has been fetched back and verified, but no successful Actions run has yet been observed.

### P2 — Health and readiness endpoints exist in source

`backend/src/server.ts` registers:
- `GET /health`: checks PostgreSQL with `SELECT 1` and returns 503 when the database check fails.
- `GET /ready`: performs a database readiness check.

The live Render service currently has no health-check path set, despite the endpoint existing in source and the Blueprint specifying `/health`.

### P2 — Runtime and migration safety require explicit review

The live Render start command runs `prisma:deploy` before starting the server. The Dockerfile also runs `prisma:deploy` at container startup. The intended deployment model should have exactly one migration execution path, with an explicit migration/rollback policy. No migration was run during this audit.

### V7 decision engine

The branch `agent/decision-engine-v7` contains the V7 decision-agent route. It validates request inputs, forwards recommendation inputs to `/v1/recommendations`, resolves weather context when coordinates are provided, and records weather context on the recommendation session. This audit did not execute its tests or compare every V7 file with `main`; treat this as a source-level observation, not a release certification.

## Recommended next steps (not executed)

1. Confirm the intended Render runtime: Docker Blueprint or the currently configured native Node service.
2. Retrieve failed deploy build logs and identify the exact failure before changing configuration.
3. Verify the currently deployed commit and test `/health` from a trusted runtime path.
4. Observe the revised backend CI run and fix any failures in a separate scoped commit.
5. Review Prisma migration execution and recovery policy before any production release.
6. Create a narrowly scoped PR for agreed corrections. Production merge/deploy remains subject to founder approval.

## Audit boundary

No changes were made to `main`, Render settings, production data, environment variables, or deploy state. This document is an audit record, not a claim that autonomous agents are already running.
