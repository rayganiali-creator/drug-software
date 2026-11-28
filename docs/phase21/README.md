# Phase 21 — Integrated demonstration and readiness assessment

Status: in progress. Base: `claude/amazing-darwin-kfj6sv`. All demo records must be synthetic. This phase verifies the product as it exists and records gaps. It does not claim clinical validation, regulatory compliance, anonymity or production readiness.

## Goal

Deliver one repeatable local demonstration of the product's main workflow, with clear labels wherever data or delivery is simulated. Keep the AI provider and API server replaceable through configuration and existing provider boundaries. Running the demo must not require a paid AI API, hosted server or external service.

## Scenario

1. Start the local API, web app and required local database using the repository's documented setup.
2. Sign in with a documented synthetic patient account.
3. View the patient's medication record and submit a synthetic adverse-event report.
4. Sign in as an authorized synthetic pharmacist or physician and review the report through the consent- and relationship-scoped queue.
5. Exercise the existing rule assessment and show its evidence, limitations and demo/unapproved status.
6. Show the report's simulated manufacturer-delivery state and the industry view, where configured, with its privacy and simulated-data notices.
7. Confirm every write and status transition is visible as persisted state after reload, or explicitly mark the relevant UI as mock/local-only.

No report is sent to a manufacturer, regulator, insurer or other external recipient. No real AI model is called.

## Deliverables

- A clean-checkout runbook with exact prerequisites, startup, demo accounts, scenario steps and teardown.
- A repeatable end-to-end check for the API and web journey, reusing existing scripts and test fixtures where practical.
- A readiness report separating working API-backed flows, mock-only screens, simulated integrations and known failures.
- A small set of screenshots and accessibility results for the documented desktop/mobile web views.
- A configuration check showing that the API base URL and AI provider mode are supplied outside feature code, secrets stay server-side, and Mock/Disabled operation works without external network access.

## Acceptance

- A new developer can follow the runbook from a clean checkout without undocumented secrets or paid services.
- The patient-to-review-to-simulated-report journey completes with synthetic data and preserves authorization, consent, audit and role boundaries.
- The automation fails when a required step or visible simulation label is missing.
- Tests and CI results are recorded with the commit they tested. Previously reported results are not presented as current results.
- The runbook states exactly which screens remain mock-only and which platform builds have actually been verified.
- Changing the configured API base URL or AI provider mode does not require changing business workflows or UI feature code. Any unmet part is recorded as a blocker with the owning module.

## Boundaries

This phase does not activate real AI, external reporting, push/email/SMS, or production hosting. It does not add clinical rules, treat demo rules as approved, or use real patient data. External services, paid plans, or deployment changes require a separate decision and cost review.

## Initial inspection notes

- The repository contains existing demo accounts, local setup instructions, backend/API tests and web QA scripts.
- Phase 17 documents several professional dashboard and workflow screens as mock-backed; the report must identify these individually.
- The adverse-event queue was scoped before reading and cursor-paged in Phase 18.
- Manufacturer reporting and guidance delivery remain simulated.
- The current GitHub branch has a passing CI run on its latest commit, but local integration execution and hosted deployments have not been verified in this phase.
- The integration boundaries already include AI provider modes and an API-backed web client. This phase verifies their configuration and documents any gaps rather than adding a second provider framework.

## Work sequence

1. Map the scenario steps to existing routes, API endpoints, permissions, seed data and tests.
2. Run the documented clean local setup and identify environment blockers.
3. Add only the missing end-to-end automation and runbook details.
4. Run the targeted tests and accessibility flow, recording exact results.
5. Publish the readiness report and decide the next implementation phase from observed gaps.
