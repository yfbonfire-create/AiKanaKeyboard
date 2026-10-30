// AiKana Workers AI candidate gateway.
// AI inference is disabled until AIKANA_TEST_TOKEN is configured as a Worker secret.
// Prototype testing only: do not embed this token in a distributed iOS app.
const model = "@cf/meta/llama-3.1-8b-instruct";
const json = (value, status = 200) => Response.json(value, {
  status, headers: { "Cache-Control": "no-store" }
});

export default {
  async fetch(request, env) {
    if (new URL(request.url).pathname !== "/candidates") return json({ error: "Not found" }, 404);
    if (request.method !== "POST") return json({ error: "POST required" }, 405);
    // Fail closed when authentication or Workers AI is not configured.
    if (!env.AIKANA_TEST_TOKEN || !env.AI) return json({ error: "AI not configured" }, 503);
    const supplied = request.headers.get("X-AiKana-Test-Token") || "";
    if (supplied !== env.AIKANA_TEST_TOKEN) return json({ error: "Unauthorized" }, 401);
    if (!(request.headers.get("content-type") || "").toLowerCase().startsWith("application/json")) {
      return json({ error: "JSON required" }, 415);
    }
    const declaredLength = Number(request.headers.get("content-length") || "0");
    if (declaredLength > 1024) return json({ error: "Too large" }, 413);
    let payload;
    try {
      const raw = await request.text();
      if (raw.length > 1024) return json({ error: "Too large" }, 413);
      payload = JSON.parse(raw);
    } catch {
      return json({ error: "Invalid JSON" }, 400);
    }
    const reading = payload?.reading;
    if (typeof reading !== "string" || !reading.trim() || [...reading].length > 40) {
      return json({ error: "Invalid reading" }, 400);
    }
    try {
      const result = await env.AI.run(model, {
        messages: [
          { role: "system", content: "あなたは日本語入力の変換候補生成器です。読みを受け取り、自然な漢字表記、類語、短い言い換えを最大5個提案してください。JSONの配列のみ返してください。説明やMarkdownは禁止。個人情報を推測しないでください。" },
          { role: "user", content: reading }
        ],
        max_tokens: 160,
        temperature: 0.2
      });
      const raw = typeof result?.response === "string" ? result.response.trim() : "";
      const match = raw.match(/\[[\s\S]*?\]/);
      let candidates = [];
      if (match) {
        const parsed = JSON.parse(match[0]);
        if (Array.isArray(parsed)) {
          candidates = [...new Set(parsed.filter(v => typeof v === "string")
            .map(v => v.trim()).filter(v => v && [...v].length <= 30))].slice(0, 5);
        }
      }
      return json({ candidates });
    } catch {
      // No typed text or upstream error details are logged or returned.
      return json({ candidates: [], error: "AI unavailable" }, 502);
    }
  }
};
