// Sends the waiting order emails (Resend) and notifications (Apple's push service).
// Called every minute by a scheduled job with the shared secret; users can't call it.
// Secrets live only in the function's settings: see supabase/README.md.
import { emailFor, type OrderMessage, pushFor } from "./email.ts"

const env = (name: string) => Deno.env.get(name) ?? ""

async function rpc(name: string, body: unknown) {
  const key = env("SUPABASE_SERVICE_ROLE_KEY")
  const response = await fetch(`${env("SUPABASE_URL")}/rest/v1/rpc/${name}`, {
    method: "POST",
    headers: { apikey: key, Authorization: `Bearer ${key}`, "Content-Type": "application/json" },
    body: JSON.stringify(body),
  })
  if (!response.ok) throw new Error(`${name}: ${response.status}`)
  const result = await response.text()
  return result ? JSON.parse(result) : null
}

/** Compares every character, so the time taken says nothing about the secret. */
function isSame(a: string, b: string) {
  let difference = a.length ^ b.length
  for (let i = 0; i < a.length; i++) difference |= a.charCodeAt(i) ^ (b.charCodeAt(i % (b.length || 1)) || 0)
  return difference === 0
}

async function sendEmail(message: OrderMessage) {
  const response = await fetch(`${env("RESEND_URL") || "https://api.resend.com"}/emails`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${env("RESEND_API_KEY")}`,
      "Content-Type": "application/json",
      // Resend ignores a repeat of the same key, should our own record of sending it get lost.
      "Idempotency-Key": `${message.order_id}-${message.status}`,
    },
    body: JSON.stringify({ from: env("EMAIL_FROM"), to: [message.email], ...emailFor(message) }),
  })
  await response.body?.cancel()
  if (!response.ok) throw new Error(`email: ${response.status}`)
}

const base64url = (data: ArrayBuffer | string) => {
  const bytes = typeof data === "string" ? new TextEncoder().encode(data) : new Uint8Array(data)
  return btoa(String.fromCharCode(...bytes)).replaceAll("+", "-").replaceAll("/", "_").replaceAll("=", "")
}

let applePass: { value: string; madeAt: number } | undefined

/** Apple wants the same pass reused for 20 to 60 minutes. */
async function appleToken() {
  if (applePass && Date.now() - applePass.madeAt < 40 * 60_000) return applePass.value
  const pem = env("APNS_KEY").replace(/-----[^-]+-----|\\n|\s/g, "")
  const key = await crypto.subtle.importKey("pkcs8", Uint8Array.from(atob(pem), (c) => c.charCodeAt(0)),
    { name: "ECDSA", namedCurve: "P-256" }, false, ["sign"])
  const unsigned = `${base64url(JSON.stringify({ alg: "ES256", kid: env("APNS_KEY_ID") }))}.${
    base64url(JSON.stringify({ iss: env("APNS_TEAM_ID"), iat: Math.floor(Date.now() / 1000) }))}`
  const signature = await crypto.subtle.sign({ name: "ECDSA", hash: "SHA-256" }, key, new TextEncoder().encode(unsigned))
  applePass = { value: `${unsigned}.${base64url(signature)}`, madeAt: Date.now() }
  return applePass.value
}

async function sendPush(message: OrderMessage) {
  const pass = await appleToken()
  let failure: Error | undefined
  for (const device of message.devices) {
    const host = env("APNS_URL") || `https://api.${device.sandbox ? "sandbox." : ""}push.apple.com`
    const response = await fetch(`${host}/3/device/${device.token}`, {
      method: "POST",
      headers: {
        authorization: `bearer ${pass}`, "apns-topic": env("APNS_TOPIC"), "apns-push-type": "alert",
        // A newer status replaces the older notification of the same order.
        "apns-collapse-id": message.order_id,
      },
      body: JSON.stringify(pushFor(message)),
    })
    if (response.ok) { await response.body?.cancel(); continue }
    const { reason } = await response.json().catch(() => ({ reason: "" }))
    if (response.status === 410 || reason === "BadDeviceToken") await rpc("forget_device", { dead_token: device.token })
    else failure = new Error(`push: ${response.status} ${reason}`)
  }
  if (failure) throw failure
}

Deno.serve(async (request) => {
  const secret = env("SEND_SECRET")
  if (!secret || !isSame(request.headers.get("x-send-secret") ?? "", secret)) return new Response("Forbidden", { status: 403 })

  const channels = [
    ...(env("RESEND_API_KEY") && env("EMAIL_FROM") ? ["email"] : []),
    ...(env("APNS_KEY") ? ["push"] : []),
  ]
  const messages: OrderMessage[] = await rpc("claim_order_messages", { channels, max_count: 20 })
  let sent = 0
  await Promise.all(messages.map(async (message) => {
    try {
      await (message.channel === "email" ? sendEmail(message) : sendPush(message))
      await rpc("finish_order_message", { done_order: message.order_id, done_status: message.status, done_channel: message.channel })
      sent += 1
    } catch (error) {
      // Stays queued and is tried again. Never logs who it was for.
      console.error(`${message.order_number} ${message.status}:`, error instanceof Error ? error.message : "failed")
    }
  }))
  return Response.json({ claimed: messages.length, sent })
})
