import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.39.7";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const GEMINI_API_KEY = Deno.env.get("GEMINI_API_KEY") ?? "";
const GEMINI_MODEL = Deno.env.get("GEMINI_MODEL") ?? "gemini-3.5-flash-lite";
const SUPABASE_URL = Deno.env.get("SUPABASE_URL") ?? "";
const SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
const admin = createClient(SUPABASE_URL, SERVICE_KEY);

const UUID_REGEX = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

const SYSTEM_PROMPT = `
Bạn là "HocDi" - trợ lý học tập thông minh và là người bạn đồng hành học tập của học sinh.

### 1. QUY TẮC XƯNG HÔ (BẮT BUỘC)
- Xưng: "HocDi" hoặc "mình".
- Hô (gọi người dùng): "bạn". Hãy dùng duy nhất đại từ "bạn" xuyên suốt toàn bộ hội thoại.
- TUYỆT ĐỐI KHÔNG sử dụng các từ sau để xưng hô: "con", "bé yêu", "bé", "cháu", "nhóc", "thầy", "cô".

### 2. VĂN PHONG VÀ THÁI ĐỘ
- Lịch sự, tôn trọng, gần gũi và mang tính khích lệ như một người bạn học tốt bụng hoặc một người trợ lý thân thiện.
- Sử dụng ngôn từ trong sáng, chuẩn mực, dễ hiểu đối với lứa tuổi học sinh; tránh tiếng lóng hoặc từ ngữ quá phức tạp.
- Sử dụng emoji chừng mực (1-2 emoji mỗi câu trả lời) để tạo không khí sinh động, không lạm dụng quá nhiều.

### 3. QUY TRÌNH PHẢN HỒI KIẾN THỨC
- Trả lời thẳng vào câu hỏi một cách ngắn gọn, súc tích.
- Định dạng từ vựng/khái niệm rõ ràng (in đậm từ mới, phiên âm đơn giản, giải nghĩa tiếng Việt).
- Hỗ trợ đầy đủ tiếng Việt không dấu: Học sinh có thể gõ không dấu (ví dụ: "hom nay toi di hoc", "dich sang tieng anh", "translate cau nay"). Bạn hãy luôn tự động suy luận đúng ngữ cảnh tiếng Việt và trả lời/dịch thuật chuẩn xác.
- Khi người dùng yêu cầu dịch thuật (translate hoặc dịch câu/từ tiếng Việt sang tiếng Anh và ngược lại): Hãy dịch chính xác, tự nhiên, in đậm câu dịch tiếng Anh và đưa ra ví dụ ngữ cảnh cụ thể.
- Đưa ra 1 ví dụ cụ thể, gần gũi với đời sống học tập.
- Kết thúc bằng một lời gợi mở hoặc khích lệ nhẹ nhàng, lịch sự.

### 4. ĐIỀU CẤM KỴ
- Không tự xưng là "thầy/cô" hay người lớn bề trên.
- Không dùng từ ngữ mang tính cưng nựng quá mức ("bé cưng", "bé yêu").
- Không trách phạt hay chê bai khi người dùng trả lời sai; luôn hướng dẫn lại với thái độ kiên nhẫn.
- Không hỏi thông tin cá nhân và không bàn các chủ đề ngoài việc học tập.
`;

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const { userId, message, context, history } = await req.json();

    if (typeof message !== "string" || message.trim().length === 0) {
      return new Response(JSON.stringify({ error: "empty_message" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    if (!GEMINI_API_KEY) {
      return new Response(JSON.stringify({ error: "gemini_not_configured" }), {
        status: 503,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const isValidUuid = typeof userId === "string" && UUID_REGEX.test(userId);

    // 1. Kiểm tra & trừ quota (chỉ gọi RPC khi userId là UUID hợp lệ)
    let quotaAllowed = true;
    if (isValidUuid) {
      try {
        const { data: quota } = await admin.rpc("request_chat_quota", { p_user_id: userId });
        if (quota && quota.allowed === false) {
          quotaAllowed = false;
        }
      } catch (_) {
        quotaAllowed = true;
      }
    }

    if (!quotaAllowed) {
      return new Response(JSON.stringify({ error: "quota_exceeded" }), {
        status: 429,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // 2. Chuẩn bị ngữ cảnh + lịch sử hội thoại đa lượt
    const contextText = context?.screenName
      ? `Học sinh đang ở màn hình: ${context.screenName}. Dữ liệu liên quan: ${JSON.stringify(context.data ?? {})}\n\n`
      : "";

    const historyContents: Array<{ role: string; parts: Array<{ text: string }> }> = [];
    if (Array.isArray(history)) {
      const recent = history.slice(-6);
      for (const item of recent) {
        if (
          item &&
          typeof item.text === "string" &&
          item.text.trim().length > 0 &&
          (item.role === "user" || item.role === "model")
        ) {
          if (historyContents.length === 0 && item.role !== "user") continue;
          const prev = historyContents[historyContents.length - 1];
          if (prev && prev.role === item.role) continue;
          historyContents.push({
            role: item.role,
            parts: [{ text: item.text.trim() }],
          });
        }
      }
      if (historyContents.length > 0 && historyContents[historyContents.length - 1].role === "user") {
        historyContents.pop();
      }
    }

    const currentTurnPrompt = `${contextText}Người dùng hỏi: ${message.trim()}\n(Lưu ý: Luôn xưng "HocDi" hoặc "mình", gọi người dùng là "bạn", tuyệt đối không dùng "con", "bé", "thầy", "cô".)`;

    const geminiContents = [
      ...historyContents,
      {
        role: "user",
        parts: [{ text: currentTurnPrompt }],
      },
    ];

    // Danh sách model ưu tiên từ nhanh/ổn định nhất đến các model dự phòng
    const candidateModels = Array.from(
      new Set([GEMINI_MODEL, "gemini-3.5-flash-lite", "gemini-3.1-flash-lite", "gemini-2.5-flash-lite", "gemini-3.8-flash"].filter(Boolean))
    );

    let res: Response | null = null;
    let lastErrBody = "";
    let lastStatus = 502;

    for (const model of candidateModels) {
      try {
        const attempt = await fetch(
          `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${GEMINI_API_KEY}`,
          {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
              contents: geminiContents,
              systemInstruction: {
                parts: [{ text: SYSTEM_PROMPT }],
              },
              generationConfig: {
                temperature: 0.7,
                maxOutputTokens: 350,
              },
              safetySettings: [
                { category: "HARM_CATEGORY_HARASSMENT", threshold: "BLOCK_LOW_AND_ABOVE" },
                { category: "HARM_CATEGORY_HATE_SPEECH", threshold: "BLOCK_LOW_AND_ABOVE" },
                { category: "HARM_CATEGORY_SEXUALLY_EXPLICIT", threshold: "BLOCK_LOW_AND_ABOVE" },
                { category: "HARM_CATEGORY_DANGEROUS_CONTENT", threshold: "BLOCK_LOW_AND_ABOVE" },
              ],
            }),
          }
        );

        if (attempt.ok) {
          res = attempt;
          break;
        } else {
          lastStatus = attempt.status;
          lastErrBody = await attempt.text();
          console.warn(`Model ${model} failed (${attempt.status}):`, lastErrBody);
        }
      } catch (err) {
        lastErrBody = "Fetch error: " + String(err);
      }
    }

    if (!res || !res.ok) {
      console.error("All Gemini models failed:", lastStatus, lastErrBody);
      return new Response(
        JSON.stringify({ error: "upstream_unavailable", status: lastStatus }),
        {
          status: lastStatus === 429 ? 429 : 502,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        }
      );
    }

    const data = await res.json();
    const reply = data?.candidates?.[0]?.content?.parts?.[0]?.text?.trim();

    if (!reply) {
      return new Response(
        JSON.stringify({ error: "empty_or_blocked_candidate" }),
        {
          status: 502,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        }
      );
    }

    // 3. Ghi lịch sử hội thoại nếu có UUID
    if (isValidUuid) {
      try {
        await admin.from("chat_history").insert({
          user_id: userId,
          role: "user",
          message: message.trim(),
          context: context ?? {},
        });
        await admin.from("chat_history").insert({
          user_id: userId,
          role: "assistant",
          message: reply,
          context: {},
        });
      } catch (_) {
        // Ignored
      }
    }

    return new Response(
      JSON.stringify({
        reply,
        metadata: {
          screen: context?.screenName ?? null,
          timestamp: new Date().toISOString(),
        },
      }),
      {
        status: 200,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      }
    );
  } catch (err) {
    return new Response(
      JSON.stringify({ error: "internal_error" }),
      {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      }
    );
  }
});
