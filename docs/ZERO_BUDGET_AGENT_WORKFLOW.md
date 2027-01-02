# Zero-Budget AI Development Workflow

Status: proposal for controlled development; not an autonomous production system.

## Non-negotiable constraints
- Incremental budget: $0. Do not add paid APIs, subscriptions, hosted agents, servers, or paid CI.
- No production deploy, merge to main, production database mutation, secret changes, or customer-data access without explicit founder approval.
- Work only on isolated development branches and pull requests.
- Never place secrets or real customer data in prompts, logs, fixtures, or test artifacts.
- Treat all AI-generated code as untrusted until reviewed and tested.

## Practical agent roster
1. AI Tech Lead (ChatGPT in the existing workspace): break down tasks, inspect architecture, set acceptance criteria, review changes.
2. Backend Implementer (existing GitHub-connected development workflow; optional local Aider/Cline/OpenHands): implement one bounded task per branch.
3. QA Agent (GitHub Actions): run deterministic typecheck, unit tests, build, and synthetic scenario tests. This is automation, not an LLM agent.
4. Security Reviewer (ChatGPT + static checks): inspect auth, input validation, data access, secrets, dependency changes, and logging.
5. Product/Data Analyst (synthetic data only): evaluate recommendation quality, decision completion, clicks and conversion instrumentation.
6. Founder / Release Gate: founder approves merges, production changes, spend, credentials, and external commitments.

## Zero-cost tool policy
- Use existing GitHub Actions minutes within the repository's free allowance; monitor quotas and do not enable paid usage.
- GitHub Copilot Free may be used only within its current free quota; do not assume unlimited agent execution.
- OpenHands, Aider, and Cline are free/open-source software, but model inference is not automatically free. Use only an already available model entitlement or a local model via Ollama.
- Local inference has no per-token API bill but consumes local hardware and electricity. Do not provision cloud compute.
- Do not rely on Gemini CLI individual free access; verify current official product availability before proposing a replacement.

## Execution loop
1. Create a small issue with scope, acceptance criteria, risk, and rollback.
2. Create a dedicated branch from the latest reviewed development base.
3. Inspect relevant code and tests before editing.
4. Implement the smallest safe change.
5. Add deterministic tests and synthetic fixtures.
6. Run typecheck, tests, build, and security review.
7. Open/update a draft PR with exact validation results and known gaps.
8. Stop for founder review before merge or production activity.

## First Decidoo workstream
- Verify backend CI actually runs and passes.
- Audit V7 recommendation logic and existing tests.
- Build synthetic food-decision scenarios with expected outcomes.
- Add restaurant matching interfaces without introducing paid providers.
- Define event instrumentation for impressions, clicks, feedback, and attributable referrals.
- Design monetization boundaries so sponsored placements cannot bypass relevance thresholds or masquerade as organic results.

## Reporting format
For every task report: objective, files changed, tests actually run, observed results, remaining risks, cost impact ($0 or blocked), and whether founder approval is required.

## Important limitation
This document defines a governed workflow. It does not create persistent background agents by itself. Persistent autonomous execution requires an available runtime, model entitlement, and compute; none should be assumed free.
