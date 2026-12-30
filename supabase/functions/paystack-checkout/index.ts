import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};
const reply = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") return new Response("ok", { headers: cors });

  const db = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );
  const token = request.headers.get("Authorization")?.replace("Bearer ", "") ?? "";
  const { data: { user } } = await db.auth.getUser(token);
  if (!user?.email) return reply({ error: "Sign in first" }, 401);

  const { months } = await request.json().catch(() => ({}));
  if (months !== 6 && months !== 12) return reply({ error: "Choose 6 or 12 months" }, 400);

  // The price is decided here, never by the app.
  const amount = months * 200 * 100;
  const reference = `uf-${crypto.randomUUID()}`;
  const { error } = await db.from("payments")
    .insert({ reference, user_id: user.id, months, amount_kobo: amount });
  if (error) return reply({ error: "Could not start payment" }, 500);

  const response = await fetch("https://api.paystack.co/transaction/initialize", {
    method: "POST",
    headers: {
      Authorization: `Bearer ${Deno.env.get("PAYSTACK_SECRET_KEY")}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      email: user.email,
      amount,
      currency: "NGN",
      reference,
      callback_url: Deno.env.get("PAYSTACK_CALLBACK_URL") || undefined,
    }),
  });
  const result = await response.json();
  if (!response.ok || !result.status) return reply({ error: "Payment provider error" }, 502);
  return reply({ url: result.data.authorization_url });
});
