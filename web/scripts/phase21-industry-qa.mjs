#!/usr/bin/env node
// Phase 21 industry aggregate check. Uses the synthetic industry account and a real API-backed web build.
//   node scripts/phase21-industry-qa.mjs --base http://127.0.0.1:4173 --api http://127.0.0.1:5080
import { mkdirSync } from "node:fs";
import { chromium } from "playwright-core";

const arg = (name, fallback) => {
  const index = process.argv.indexOf(name);
  return index >= 0 ? process.argv[index + 1] : fallback;
};
const base = arg("--base", "http://127.0.0.1:4173");
const api = arg("--api", "http://127.0.0.1:5080");
const out = arg("--out", "/tmp/phase21-shots/industry");
mkdirSync(out, { recursive: true });

const fail = (message) => {
  console.error(`FAIL ${message}`);
  process.exit(1);
};
const check = (condition, message) => {
  console.log(condition ? `ok  ${message}` : `FAIL ${message}`);
  if (!condition) process.exitCode = 1;
};

const login = await fetch(`${api}/auth/login`, {
  method: "POST",
  headers: { "Content-Type": "application/json" },
  body: JSON.stringify({
    credentials: { accountId: "demo-industry" },
    device: { platform: "web", deviceName: "phase21 industry QA" },
  }),
});
if (!login.ok) fail(`Industry demo login returned HTTP ${login.status}`);
const session = await login.json();
const token = session.tokens?.accessToken;
const org = session.user?.organizationIds?.[0];
if (!token || !org) fail("The demo industry account has no API token or organization.");

const response = await fetch(
  `${api}/organizations/${encodeURIComponent(org)}/industry/insights?basis=SimulatedOrDemo`,
  { headers: { Authorization: `Bearer ${token}`, Accept: "application/json" } },
);
if (!response.ok) fail(`Industry aggregate API returned HTTP ${response.status}`);
const insights = await response.json();
check(typeof insights.linked === "boolean", "API reports whether the organization is linked to a manufacturer");
check(insights.basis === "SimulatedOrDemo", "API keeps simulated and real reports separate");
if (!insights.linked) {
  check(
    ["byProduct", "byIssueType", "bySeverity", "byMonth"].every((key) => Array.isArray(insights[key]) && insights[key].length === 0),
    "an unlinked organization receives no aggregate data",
  );
} else {
  check(
    ["byProduct", "byIssueType", "bySeverity", "byMonth"].every((key) => Array.isArray(insights[key])),
    "a linked organization receives only the aggregate tables",
  );
}

const browser = await chromium.launch({
  executablePath: process.env.CHROMIUM_PATH ?? "/usr/bin/chromium",
  args: ["--no-sandbox"],
});
const context = await browser.newContext({ viewport: { width: 1366, height: 860 }, reducedMotion: "reduce" });
await context.addInitScript(() => {
  localStorage.setItem("ms.locale", "en");
  localStorage.setItem("ms.theme", "light");
});
const page = await context.newPage();
await page.goto(`${base}/login`, { waitUntil: "networkidle" });
await page.getByRole("button", { name: /Sign in as DEMO Industry User/ }).click();
await page.waitForURL("**/app/industry");
const apiResponse = page.waitForResponse((item) =>
  item.url().includes("/industry/insights") && item.request().method() === "GET",
);
await page.goto(`${base}/app/industry/insights`, { waitUntil: "networkidle" });
const uiResponse = await apiResponse;
check(uiResponse.status() === 200, "industry page loads aggregate data through the configured API");
check(await page.getByText(/Counts only\. These reports are patient-submitted and unverified/).count() > 0, "industry page shows its data limitations");
if (insights.linked) {
  check(await page.getByText("Simulated or demo data").count() > 0, "linked view labels simulated data");
  check(await page.getByText("By product", { exact: true }).count() > 0, "linked view shows aggregate tables");
} else {
  check(await page.getByText("Your organization is not linked to a manufacturer").count() > 0, "unlinked view explains why it shows no data");
}
await page.screenshot({ path: `${out}/industry-insights.png`, fullPage: true });
await browser.close();
if (process.exitCode) process.exit(process.exitCode);
console.log("Industry aggregate API and browser checks passed.");

