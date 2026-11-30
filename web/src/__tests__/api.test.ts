import { describe, expect, it, vi } from "vitest";
import { fetchReadiness, resolveApiBaseUrl } from "../api";

describe("resolveApiBaseUrl", () => {
  it("prefers a runtime setting so the deployed web app can change API hosts without rebuilding", () => {
    expect(resolveApiBaseUrl("https://api.example.com/", "https://build.example.com")).toBe("https://api.example.com");
  });

  it("falls back to the build setting, then to the local development API", () => {
    expect(resolveApiBaseUrl(undefined, "https://build.example.com/")).toBe("https://build.example.com");
    expect(resolveApiBaseUrl("  ", "https://build.example.com")).toBe("https://build.example.com");
    expect(resolveApiBaseUrl(undefined, undefined)).toBe("http://localhost:5080");
  });
});

describe("fetchReadiness (Phase 1 API probe)", () => {
  it("returns the report even on HTTP 503", async () => {
    const fetchImpl = vi.fn().mockResolvedValue({ status: 503, json: async () => ({ status: "Unhealthy", checks: {} }) });
    await expect(fetchReadiness("http://x", fetchImpl as unknown as typeof fetch)).resolves.toEqual({ status: "Unhealthy", checks: {} });
    expect(fetchImpl).toHaveBeenCalledWith("http://x/health/ready", expect.anything());
  });

  it("rejects malformed bodies", async () => {
    const fetchImpl = vi.fn().mockResolvedValue({ json: async () => ({ nope: true }) });
    await expect(fetchReadiness("http://x", fetchImpl as unknown as typeof fetch)).rejects.toThrow();
  });
});
