import { createClient } from "npm:@supabase/supabase-js@2";
import { createHmac, timingSafeEqual } from "node:crypto";
import { Buffer } from "node:buffer";

Deno.serve(async (request) => {
  const body = await request.text();
  const secret = Deno.env.get("PAYSTACK_SECRET_KEY");
  if (!secret) return new Response("Not configured", { status: 500 });

  const expected = Buffer.from(createHmac("sha512", secret).update(body).digest("hex"));
  const received = Buffer.from(request.headers.get("x-paystack-signature") ?? "");
  if (expected.length !== received.length || !timingSafeEqual(expected, received)) {
    return new Response("Bad signature", { status: 401 });
  }

  const event = JSON.parse(body);
  if (event.event === "charge.success" && event.data.currency === "NGN") {
    const db = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );
    const apply = String(event.data.reference).startsWith("shop-")
      ? "apply_shop_payment"
      : "apply_payment";
    const { error } = await db.rpc(apply, {
      payment_reference: event.data.reference,
      paid_kobo: event.data.amount,
    });
    // A non-200 reply makes Paystack try again.
    if (error) return new Response("Not applied", { status: 500 });
  }
  return new Response("ok");
});
