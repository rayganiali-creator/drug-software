#!/usr/bin/env node
// Phase 21 local readiness run: existing end-to-end adverse-event and safety workflows.
// Run from web/ after building the app in API auth mode:
//   VITE_AUTH_MODE=api VITE_API_BASE_URL=http://127.0.0.1:5080 npm run build
//   node scripts/phase21-qa.mjs --base http://127.0.0.1:4173 --api http://127.0.0.1:5080
import { mkdirSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const args = new Map();
for (let i = 2; i < process.argv.length; i += 2) {
  const key = process.argv[i];
  const value = process.argv[i + 1];
  if (!key?.startsWith("--") || !value || value.startsWith("--")) {
    console.error("Usage: node scripts/phase21-qa.mjs [--base URL] [--api URL] [--out DIR]");
    process.exit(2);
  }
  args.set(key, value);
}

const base = args.get("--base") ?? "http://127.0.0.1:4173";
const api = args.get("--api") ?? "http://127.0.0.1:5080";
const out = args.get("--out") ?? "/tmp/phase21-shots";
for (const [label, value] of [["web", base], ["API", api]]) {
  try {
    const url = new URL(value);
    if (!["http:", "https:"].includes(url.protocol)) throw new Error();
  } catch {
    console.error(`Invalid ${label} URL: ${value}`);
    process.exit(2);
  }
}
mkdirSync(out, { recursive: true });

const readinessUrl = `${api.replace(/\/$/, "")}/health/ready`;
let readinessError = "API is not ready yet.";
let ready = false;
for (let attempt = 0; attempt < 30; attempt += 1) {
  try {
    const response = await fetch(readinessUrl, { signal: AbortSignal.timeout(5000) });
    const report = await response.json();
    if (response.ok && report.status === "Healthy") {
      ready = true;
      break;
    }
    readinessError = `API returned HTTP ${response.status} with status ${report.status ?? "unknown"}.`;
  } catch (error) {
    readinessError = error instanceof Error ? error.message : "unknown error";
  }
  await new Promise((resolve) => setTimeout(resolve, 2000));
}
if (!ready) {
  console.error(`API readiness check failed after 60 seconds: ${readinessError}`);
  process.exit(1);
}

const scriptDir = dirname(fileURLToPath(import.meta.url));
const checks = [
  {
    name: "patient adverse-event submission and professional review",
    script: "phase9-qa.mjs",
    options: ["--base", base, "--api", api, "--out", join(out, "adverse-events")],
  },
  {
    name: "patient medication-safety assessment and professional review",
    script: "safety-qa.mjs",
    options: ["--base", base, "--out", join(out, "safety")],
  },
  {
    name: "industry aggregate API and browser view",
    script: "phase21-industry-qa.mjs",
    options: ["--base", base, "--api", api, "--out", join(out, "industry")],
  },
];

for (const check of checks) {
  console.log(`\n== ${check.name} ==`);
  const result = spawnSync(
    process.execPath,
    [join(scriptDir, check.script), ...check.options],
    { stdio: "inherit", env: process.env },
  );
  if (result.error) {
    console.error(`Could not start ${check.script}: ${result.error.message}`);
    process.exit(1);
  }
  if (result.status !== 0) {
    console.error(`${check.script} failed with exit code ${result.status ?? "unknown"}.`);
    process.exit(result.status ?? 1);
  }
}

console.log("\nPhase 21 API and browser checks passed. See the output directory for screenshots.");
