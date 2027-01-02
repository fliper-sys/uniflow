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

  const { months, kind } = await request.json().catch(() => ({}));
  const shop = kind === "shop";
  const plans = [1, 6, 12];
  if (!plans.includes(months)) return reply({ error: "Choose a valid plan" }, 400);

  // The price is decided here, never by the app.
  // Students pay NGN 260 for one month, or NGN 200 a month on longer plans.
  const naira = shop ? months * 300 : months === 1 ? 260 : months * 200;
  const amount = naira * 100;
  const reference = `${shop ? "shop" : "uf"}-${crypto.randomUUID()}`;
  let row: Record<string, unknown> = { user_id: user.id };
  if (shop) {
    const { data: vendor } = await db.from("vendors").select("id")
      .eq("owner_id", user.id).eq("status", "approved").maybeSingle();
    if (!vendor) return reply({ error: "No approved shop" }, 403);
    row = { vendor_id: vendor.id };
  }
  const { error } = await db.from(shop ? "vendor_payments" : "payments")
    .insert({ ...row, reference, months, amount_kobo: amount });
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
