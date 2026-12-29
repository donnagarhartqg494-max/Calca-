export interface Env {
  AI: Ai;
}

const MODEL = "@cf/openai/gpt-oss-20b";
const SYSTEM = "Ты DIAMY — русскоязычный математический помощник приложения calca. Объясняй решения понятно и по шагам. Проверяй арифметику. Не выдумывай вычисления.";

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const cors = {
      "Access-Control-Allow-Origin": "*",
      "Access-Control-Allow-Methods": "POST, OPTIONS",
      "Access-Control-Allow-Headers": "Content-Type",
    };
    if (request.method === "OPTIONS") return new Response(null, { headers: cors });
    if (request.method !== "POST") return Response.json({ error: "Use POST" }, { status: 405, headers: cors });

    try {
      const body = await request.json() as { messages?: Array<{ role: string; content: string }> };
      if (!Array.isArray(body.messages) || body.messages.length === 0 || body.messages.length > 30) {
        return Response.json({ error: "Некорректная история сообщений." }, { status: 400, headers: cors });
      }
      const messages = body.messages
        .filter(m => ["user", "assistant"].includes(m.role) && typeof m.content === "string")
        .map(m => ({ role: m.role, content: m.content.slice(0, 6000) }));
      const result = await env.AI.run(MODEL, {
        messages: [{ role: "system", content: SYSTEM }, ...messages],
        max_tokens: 1200,
      }) as { response?: string };
      return Response.json({ reply: result.response ?? "Не удалось получить ответ." }, { headers: cors });
    } catch (error) {
      return Response.json({ error: error instanceof Error ? error.message : "Ошибка DIAMY." }, { status: 500, headers: cors });
    }
  },
};
