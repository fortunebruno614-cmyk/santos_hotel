import "../../scripts/load-env";
import { after, before, describe, it } from "node:test";
import assert from "node:assert/strict";
import {
  paystackChannels,
  stripeBankTransferType,
  stripePaymentMethods,
} from "../../src/config/payments";
import { paystackProvider } from "../../src/server/payments/provider";
import { MockCompleteSchema } from "../../src/server/booking/validation";
import { money } from "../../src/server/pricing/model";

/**
 * P6 bank transfer add-on: Paystack channels, Stripe method mapping and the
 * mock practice-transfer outcome. Pure helpers, no database and no network.
 */

describe("P6 bank transfer options", () => {
  const originalFetch = globalThis.fetch;
  const originalChannels = process.env.PAYSTACK_CHANNELS;
  const originalStripeMethods = process.env.STRIPE_PAYMENT_METHODS;
  const originalPaystackSecret = process.env.PAYSTACK_SECRET_KEY;

  before(() => {
    delete process.env.PAYSTACK_CHANNELS;
    delete process.env.STRIPE_PAYMENT_METHODS;
    process.env.PAYSTACK_SECRET_KEY = "sk_test_unit";
  });

  after(() => {
    globalThis.fetch = originalFetch;
    if (originalChannels === undefined) delete process.env.PAYSTACK_CHANNELS;
    else process.env.PAYSTACK_CHANNELS = originalChannels;
    if (originalStripeMethods === undefined) delete process.env.STRIPE_PAYMENT_METHODS;
    else process.env.STRIPE_PAYMENT_METHODS = originalStripeMethods;
    if (originalPaystackSecret === undefined) delete process.env.PAYSTACK_SECRET_KEY;
    else process.env.PAYSTACK_SECRET_KEY = originalPaystackSecret;
  });

  it("offers card and bank transfer on Paystack by default", () => {
    assert.deepEqual(paystackChannels(), ["card", "bank_transfer"]);
  });

  it("filters unknown Paystack channels and falls back to card", () => {
    process.env.PAYSTACK_CHANNELS = "bank_transfer,card,telepathy";
    assert.deepEqual(paystackChannels(), ["bank_transfer", "card"]);

    process.env.PAYSTACK_CHANNELS = "telepathy";
    assert.deepEqual(paystackChannels(), ["card"]);
    delete process.env.PAYSTACK_CHANNELS;
  });

  it("sends the configured channels to Paystack initialize", async () => {
    const captured: { body: Record<string, unknown> | null } = { body: null };
    globalThis.fetch = (async (_input: RequestInfo | URL, init?: RequestInit) => {
      captured.body = JSON.parse(String(init?.body ?? "{}")) as Record<string, unknown>;
      return new Response(
        JSON.stringify({
          status: true,
          data: {
            authorization_url: "https://checkout.paystack.test/abc",
            reference: "ref_abc",
          },
        }),
        { status: 200, headers: { "content-type": "application/json" } },
      );
    }) as typeof fetch;

    const intent = await paystackProvider.createIntent({
      amount: money("144000.00"),
      currency: "NGN",
      bookingReference: "SH-2026-000123",
      bookingId: "00000000-0000-0000-0000-000000000001",
      customerEmail: "guest@example.com",
    });

    assert.equal(intent.providerReference, "ref_abc");
    assert.deepEqual(captured.body?.channels, ["card", "bank_transfer"]);
    assert.equal(captured.body?.currency, "NGN");
  });

  it("maps Stripe charge currencies to bank transfer types", () => {
    assert.equal(stripeBankTransferType("USD"), "us_bank_transfer");
    assert.equal(stripeBankTransferType("EUR"), "eu_bank_transfer");
    assert.equal(stripeBankTransferType("GBP"), "gb_bank_transfer");
    assert.equal(stripeBankTransferType("JPY"), "jp_bank_transfer");
    assert.equal(stripeBankTransferType("MXN"), "mx_bank_transfer");
    assert.equal(stripeBankTransferType("CHF"), null);
  });

  it("offers Stripe bank transfer only where the currency supports it", () => {
    assert.deepEqual(stripePaymentMethods("USD"), ["card", "customer_balance"]);
    assert.deepEqual(stripePaymentMethods("EUR"), ["card", "customer_balance"]);
    assert.deepEqual(stripePaymentMethods("CHF"), ["card"]);
  });

  it("respects the Stripe method override", () => {
    process.env.STRIPE_PAYMENT_METHODS = "card";
    assert.deepEqual(stripePaymentMethods("USD"), ["card"]);

    process.env.STRIPE_PAYMENT_METHODS = "customer_balance,card";
    assert.deepEqual(stripePaymentMethods("USD"), ["customer_balance", "card"]);
    delete process.env.STRIPE_PAYMENT_METHODS;
  });

  it("accepts the mock practice bank-transfer outcome", () => {
    const parsed = MockCompleteSchema.parse({
      bookingId: "00000000-0000-0000-0000-000000000001",
      outcome: "bank_transfer",
    });
    assert.equal(parsed.outcome, "bank_transfer");
  });
});
