// AiKana candidate gateway (Cloudflare Worker)
// No AI vendor is connected by default. Set AI_UPSTREAM_URL and AI_UPSTREAM_TOKEN
// as Worker secrets only after choosing a provider and verifying its API contract.
// Never place provider API keys in the iOS application.
export default {
  async fetch(request, env) {
    if (request.method !== "POST") {
      return new Response("Method Not Allowed", { status: 405, headers: { Allow: "POST" } });
    }
    if (new URL(request.url).pathname !== "/candidates") {
      return new Response("Not Found", { status: 404 });
    }
    const type = request.headers.get("content-type") || "";
    if (!type.toLowerCase().startsWith("application/json")) {
      return new Response("JSON required", { status: 415 });
    }
    const length = Number(request.headers.get("content-length") || "0");
    if (length > 4096) return new Response("Payload too large", { status: 413 });
    let payload;
    try {
      const raw = await request.text();
      if (raw.length > 4096) return new Response("Payload too large", { status: 413 });
      payload = JSON.parse(raw);
    } catch {
      return new Response("Invalid JSON", { status: 400 });
    }
    if (typeof payload.reading !== "string" || !payload.reading.trim() ||
        [...payload.reading].length > 100) {
      return new Response("Invalid reading", { status: 400 });
    }
    // Safe default: no external calls, no text logging.
    // Production must add client authentication, rate limiting, and a
    // provider-specific adapter before enabling model requests.
    return Response.json({ candidates: [] }, {
      headers: { "Cache-Control": "no-store" }
    });
  }
};
