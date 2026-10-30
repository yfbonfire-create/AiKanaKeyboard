// AiKana Workers AI gateway — test version
// Required: Workers AI binding named AI and secret AIKANA_TEST_TOKEN.
// Do not put the test token into a distributed iOS application.
const MODEL = "@cf/meta/llama-3.3-70b-instruct-fp8-fast";

function respond(data, status = 200) {
  return Response.json(data, {
    status: status,
    headers: { "Cache-Control": "no-store" }
  });
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname !== "/candidates") {
      return respond({ error: "Not found" }, 404);
    }
    if (request.method !== "POST") {
      return respond({ error: "POST required" }, 405);
    }
    if (!env.AI || !env.AIKANA_TEST_TOKEN) {
      return respond({ error: "AI not configured" }, 503);
    }
    const token = request.headers.get("X-AiKana-Test-Token");
    if (!token || token !== env.AIKANA_TEST_TOKEN) {
      return respond({ error: "Unauthorized" }, 401);
    }
    const contentType = request.headers.get("content-type") || "";
    if (!contentType.toLowerCase().startsWith("application/json")) {
      return respond({ error: "JSON required" }, 415);
    }
    let payload;
    try {
      const raw = await request.text();
      if (raw.length > 1024) {
        return respond({ error: "Too large" }, 413);
      }
      payload = JSON.parse(raw);
    } catch (error) {
      return respond({ error: "Invalid JSON" }, 400);
    }
    const reading = payload && payload.reading;
    if (typeof reading !== "string" || !reading.trim() ||
        Array.from(reading).length > 40) {
      return respond({ error: "Invalid reading" }, 400);
    }
    let stage = "inference";
    try {
      const result = await env.AI.run(MODEL, {
        messages: [
          {
            role: "system",
            content: "あなたは日本語入力の変換候補生成器です。読みから自然な漢字表記、類語、短い言い換えを最大5個提案してください。JSON文字列配列のみ返し、説明やMarkdownは書かないでください。"
          },
          { role: "user", content: reading }
        ],
        max_tokens: 160,
        temperature: 0.2
      });
      stage = "parse";
      const output = result && typeof result.response === "string" ? result.response : "";
      const start = output.indexOf("[");
      const end = output.lastIndexOf("]");
      let candidates = [];
      if (start !== -1 && end > start) {
        const parsed = JSON.parse(output.slice(start, end + 1));
        if (Array.isArray(parsed)) {
          const valid = parsed.filter(v => typeof v === "string");
          const cleaned = valid.map(v => v.trim()).filter(v => v.length > 0 && Array.from(v).length <= 30);
          candidates = Array.from(new Set(cleaned)).slice(0, 5);
        }
      }
      return respond({ candidates: candidates });
    } catch (error) {
      const category = error && typeof error.name === "string" ? error.name.slice(0, 40) : "UnknownError";
      const rawMessage = error && typeof error.message === "string" ? error.message : "";
      // Log only short provider diagnostics. Do not log readings, prompts, or tokens.
      const safeMessage = rawMessage.replace(/[\r\n]/g, " ").slice(0, 240);
      console.error("AiKana AI failure", { stage: stage, category: category, detail: safeMessage });
      return respond({ candidates: [], error: "AI unavailable", stage: stage }, 502);
    }
  }
};
