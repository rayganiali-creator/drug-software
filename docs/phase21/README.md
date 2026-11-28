# Phase 21 — Integrated product demonstration and readiness assessment

Status: complete. Base: `claude/amazing-darwin-kfj6sv`. Phase 21 API/browser readiness and the full CI workflow, including Android APK build, passed on tested commit `a9ef4e6ab11d7b73c35dad3a8ed542bc34554e45` (2026-11-28). The showcased build is the product build, with the same features and workflows as the maintained application. “Demo” describes the presentation scenario and its synthetic data, not a reduced edition or separate code path. This phase does not claim clinical validation, regulatory compliance, anonymity or production readiness.

## Goal

Prepare one coherent, repeatable company presentation of the application. The product must run against a server/API selected by configuration, and its AI provider must be independently selectable through the existing provider boundary. Local Mock/Disabled modes must remain available for development and cost-free demonstrations. No endpoint, host, credential or provider choice may be hard-coded into feature code.

## Scenario

1. Start the same web application and API used by the product, with documented environment-specific settings and synthetic seed data.
2. Sign in with a documented synthetic patient account and review their medication record.
3. Submit a synthetic adverse-event report.
4. Sign in as an authorized synthetic pharmacist or physician and review the report using the existing relationship- and consent-scoped workflow.
5. Run the existing medication-safety assessment and show its evidence, limitations and demonstration/unapproved status.
6. Show the simulated manufacturer-delivery state and, when configured, the industry view with its privacy and simulated-data notices.
7. Reload the relevant pages and confirm that API-backed changes persisted. Label any remaining mock-only screen clearly.
8. Repeat the connection check with a different configured API base URL and AI provider mode. A server implementing the supported API contract should work without feature-code changes. A server with a different contract may require an adapter, isolated from product workflows.

All records used in the presentation are synthetic. No report is sent to a manufacturer, regulator, insurer or other external recipient. Real AI processing is optional and remains off unless explicitly configured and authorized.

## Deliverables

- A clean-checkout runbook with prerequisites, configuration, startup, demo accounts, scenario steps and teardown.
- A repeatable end-to-end check for the API and web journey, reusing existing scripts and fixtures where practical.
- A readiness report identifying API-backed functionality, mock-only screens, simulated integrations, platform coverage and known failures.
- Screenshots and accessibility results for the documented views.
- A connection guide showing how to configure the API base URL and AI provider independently for local, presentation and hosted environments.
- A configuration check confirming that credentials stay on the server, Mock/Disabled modes work without external network access, and provider errors fail safely.

## Acceptance

- The presentation uses the same application build and feature set as the product. Demo accounts and synthetic seed data do not create a separate reduced product.
- A new developer can follow the runbook from a clean checkout without undocumented secrets or paid services.
- The patient-to-review-to-simulated-report journey completes with synthetic data and preserves authorization, consent, audit and role boundaries.
- Automation fails when a required step fails or a simulation status is presented as real.
- Test and CI results cite the exact commit tested. Historical results are not presented as current.
- The report states exactly which screens remain mock-only and which platform builds have actually been verified.
- API host and AI provider can be configured independently. Changing endpoints or provider mode does not require editing product workflows or feature UI. When an API has a different contract, its adapter is the only product integration layer that must change.
- No external service, real AI processing, or paid resource is activated as part of this phase.

## Boundaries

This phase does not add clinical rules, mark demonstration rules as approved, use real patient data, or claim production readiness. It does not activate external reporting, push/email/SMS or paid hosting. A company presentation may use a configured host chosen by the owner, but deployment and any associated cost or external data processing require an explicit service choice and separate review.

## Initial inspection notes

- The repository has local setup instructions, synthetic demo accounts, API tests and web QA scripts.
- The web API can be selected at runtime through `web/public/runtime-config.js`, with `VITE_API_BASE_URL` retained as a build-time fallback. Flutter still receives `API_BASE_URL` as a build definition.
- The backend exposes AI provider modes and an external-processing gate. The External adapter was exercised against fake HTTP handlers, not a real service. Local AI remains a placeholder.
- Phase 17 reports that several professional dashboards and workflows still use mock data. These must be inventoried individually.
- The adverse-event queue is scoped before reading and cursor-paged.
- Manufacturer reporting and guidance delivery remain simulated.
- GitHub Actions Phase 21 API/browser readiness and all CI jobs passed on the tested commit above. The checks used fictional accounts/data and local containers; no hosted deployment or live provider was tested.
- The browser QA covers English/Persian, light/dark themes, and desktop (1366×860) and phone-sized (390×844) layouts. This is browser viewport testing, not an Android/iPhone installation test.
- An installable Android debug APK was built on the tested commit and uploaded as a seven-day CI artifact; it has not yet been installed on a physical phone.
- The current Flutter app is a patient-only Phase 2 implementation. Home, medication schedule, check-in and the legacy assistant use local MockServices and fictional data; the grounded assistant, drug reference, safety and adverse-event pages call the API. The APK is for reviewing the current mobile interface, not a claim of full feature parity with the web application.
- Before buying any server or paid AI/API service, install the APK and review its screens and usability.
- The API and AI provider configuration boundaries are ready for later connection. No real AI/API service or server was purchased or activated. Book-based pharmacovigilance ingestion and question/answer evaluation remain future work; use the supplied book section only after the app can be reviewed on a phone.
- Phase 11 already defines integration modes and fail-closed adapters. This phase checks that those boundaries support the intended host/provider configuration without duplicating them.

## Route and configuration inspection

| Scenario step | Existing implementation | Phase 21 verification |
|---|---|---|
| Patient submits an adverse-event report | `web/scripts/phase9-qa.mjs` creates a report through the API, then checks the patient's browser list and detail page | Included in `web/scripts/phase21-qa.mjs`; the existing check asserts persistence and `NotSubmitted` status |
| Professional review | The Phase 9 script adds a review note and information request through the API, checks unrelated-professional 403, then verifies the physician queue and detail page in the browser | Included through the Phase 21 runner; existing checks preserve authorization and patient/professional view separation |
| Pharmacy workflows | `web/scripts/phase10-qa.mjs` checks pharmacy safety events and product concerns through the real API | Keep these as separate flows unless the company presentation needs them |
| Industry aggregate | `web/src/features/industry/Insights.tsx` reads the org-scoped aggregates and distinguishes linked/unlinked and simulated data | `web/scripts/phase21-industry-qa.mjs` checks the API contract and browser states; no-link mode must return no data |
| Browser smoke checks | `web/scripts/flow.mjs` exercises assistant, patient-home and role boundaries, but seeds a browser-only demo session | It does not prove that the browser journey uses the real API or the report created by the API test |
| API configuration | `web/src/api.ts` reads `window.__MEDSMARTER_CONFIG__.apiBaseUrl` first, then `VITE_API_BASE_URL` | Change `web/public/runtime-config.js` per deployment to point the same web bundle to a compatible API without rebuilding |
| Mobile API configuration | Flutter receives `API_BASE_URL` through a build definition | A different mobile host currently requires rebuilding the app with the new definition |
| AI configuration | Backend `Ai:Provider` selects Disabled, Mock, External or Local; secrets remain server-side and External is gated | Verify that switching provider configuration does not change web/mobile workflows; no real provider is enabled in this phase |

**Finding:** the Phase 9 and Phase 7 QA scripts already exercise browser journeys against API-backed synthetic data, but there was no single command to run them. Phase 21 adds `web/scripts/phase21-qa.mjs`, which checks API readiness and runs those suites plus the industry aggregate API/browser check in sequence. It accepts separate web/API URLs and stores screenshots under one output directory. The web bundle supports runtime API selection through `web/public/runtime-config.js`, with build-time configuration as a fallback. Flutter still needs a rebuild when its API host changes.

## Run the local presentation and readiness checks

The web Docker image now defaults to API-backed sign-in. The selected API host is supplied by the mounted public runtime config; API keys and other secrets must never be placed in that file.

1. Create local-only credentials with `./scripts/init-env.sh`.
2. Start the application and its local dependencies with `docker compose --profile app up -d --build --wait`.
3. In `web/public/runtime-config.js`, set the API origin if it differs from `http://localhost:5080`, for example:

   ```js
   window.__MEDSMARTER_CONFIG__ = { apiBaseUrl: "https://your-api.example.com" };
   ```

   The Docker web service mounts this file at runtime, so changing the server does not require rebuilding the web image. The selected API must implement the MedSmarter contract, provide the required login flow, and allow the web origin in its CORS settings.
4. Install the web QA dependencies and browser with `cd web && npm ci && npx playwright-core install chromium`.
5. Run `CHROMIUM_PATH="$(node -e 'console.log(require("playwright-core").chromium.executablePath())')" node scripts/phase21-qa.mjs --base http://localhost:3000 --api http://localhost:5080` from `web/`. Local Docker Compose passes the allowed web origin to the API as `Cors__AllowedOrigins__0`; for a hosted API, add the exact HTTPS web origin to its CORS allowlist.
6. Save the command output and screenshots with the commit SHA in the readiness report. Shut down the local stack with `docker compose --profile app down` when finished.

For an externally hosted API, pass its base URL with `--api` and point `runtime-config.js` to the same origin. Use synthetic demo accounts and data for this readiness run.

## Phase 21 results

- The API host can be supplied at runtime for the web bundle, with the Vite build setting as fallback. Flutter continues to accept `API_BASE_URL` at build time.
- The API-backed web login now works in the local Compose stack: the API explicitly receives the configured web origin for CORS. A browser QA selector was corrected for Persian accounts, and an ambiguous safety-page selector was made deterministic.
- `web/scripts/phase21-qa.mjs` passed the patient adverse-event journey, the medication-safety workflow and the industry aggregate API/browser workflow. Phase 9 and safety browser checks each reported zero failures. Screenshots were uploaded as the `phase21-readiness-screenshots` Actions artifact (available for seven days after the run).
- The complete CI workflow passed: web, backend, design, AI, Docker, mobile and database integration. Flutter analyzer informational notices no longer block the workflow; Flutter tests, Android APK build and Linux desktop build passed. Installation on a physical phone was not tested.
- To avoid running two heavy Compose stacks for one branch push and pull request, Phase 21 CI now shares a concurrency group keyed by the source branch.
- CI artifact `medsmarter-android-preview-apk` contains the installable `app-debug.apk`. It is debug-signed for direct testing and is not a Play Store release.

## Next step

Install the Android preview APK on the owner's phone and collect feedback on the mobile interface. The app can be explored with synthetic data without buying or connecting a server. Then close the mobile feature and API gaps before treating it as the full product; after the owner reviews the app, continue with ingestion of the selected pharmacovigilance book section and evaluation using a prepared question set.
