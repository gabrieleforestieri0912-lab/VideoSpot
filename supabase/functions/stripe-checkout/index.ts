import "https://deno.land/x/xhr@0.1.0/mod.ts";
import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const { price_id, user_id } = await req.json();

    if (!price_id || !user_id) {
      return new Response(
        JSON.stringify({ error: "price_id and user_id are required" }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const supabaseServiceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const stripeSecretKey = Deno.env.get("STRIPE_SECRET_KEY")!;
    const appUrl = Deno.env.get("APP_URL") || "videospot://";

    const supabase = createClient(supabaseUrl, supabaseServiceKey);

    // 1. Get or create Stripe customer
    const { data: user } = await supabase
      .from("users")
      .select("stripe_customer_id, email, name")
      .eq("id", user_id)
      .single();

    let customerId = user?.stripe_customer_id;

    if (!customerId) {
      // Create Stripe customer
      const customerRes = await fetch("https://api.stripe.com/v1/customers", {
        method: "POST",
        headers: {
          Authorization: `Bearer ${stripeSecretKey}`,
          "Content-Type": "application/x-www-form-urlencoded",
        },
        body: new URLSearchParams({
          email: user?.email || "",
          name: user?.name || "",
          metadata: { supabase_user_id: user_id },
        }).toString(),
      });

      const customer = await customerRes.json();
      customerId = customer.id;

      // Save Stripe customer ID to Supabase
      await supabase
        .from("users")
        .update({ stripe_customer_id: customerId })
        .eq("id", user_id);
    }

    // 2. Create Checkout Session
    const sessionRes = await fetch("https://api.stripe.com/v1/checkout/sessions", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${stripeSecretKey}`,
        "Content-Type": "application/x-www-form-urlencoded",
      },
      body: new URLSearchParams({
        customer: customerId!,
        "line_items[0][price]": price_id,
        "line_items[0][quantity]": "1",
        mode: "subscription",
        success_url: `${appUrl}payment-success?session_id={CHECKOUT_SESSION_ID}`,
        cancel_url: `${appUrl}payment-cancel`,
        "metadata[user_id]": user_id,
        "subscription_data[metadata][user_id]": user_id,
      }).toString(),
    });

    const session = await sessionRes.json();

    if (session.error) {
      return new Response(
        JSON.stringify({ error: session.error.message }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    return new Response(
      JSON.stringify({ url: session.url, session_id: session.id }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  } catch (error) {
    return new Response(
      JSON.stringify({ error: error.message }),
      { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  }
});
