// The order emails, as pure functions so they can be tested without sending anything.

export interface OrderItem { name: string; quantity: number; price_cents: number }
export interface OrderMessage {
  order_id: string
  status: "placed" | "packed" | "shipped" | "out_for_delivery" | "delivered" | "cancelled"
  channel: "email" | "push"
  email: string
  order_number: string
  total_cents: number
  shipping_cents: number
  discount_cents: number
  items: OrderItem[]
  devices: { token: string; sandbox: boolean }[]
}

const text: Record<OrderMessage["status"], { title: string; line: string }> = {
  placed: { title: "Thanks for your order", line: "We're getting it ready. We'll write again when it's on its way." },
  packed: { title: "Your order is packed", line: "It leaves us soon." },
  shipped: { title: "Your order is on its way", line: "It has left us and is heading to you." },
  out_for_delivery: { title: "Arriving today", line: "Your order is out for delivery." },
  delivered: { title: "Your order was delivered", line: "Enjoy it. You can review what you bought in the app." },
  cancelled: { title: "Your order was cancelled", line: "Nothing was charged." },
}

export const money = (cents: number) =>
  new Intl.NumberFormat("en-US", { style: "currency", currency: "USD" }).format(cents / 100)

export const escape = (value: string) =>
  value.replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`)

export function pushFor(message: OrderMessage) {
  const { title, line } = text[message.status]
  return {
    aps: { alert: { title, body: `Order ${message.order_number}. ${line}` }, sound: "default", "thread-id": message.order_id },
    link: `fakeshoppe://order/${message.order_id}`,
  }
}

export function emailFor(message: OrderMessage) {
  const { title, line } = text[message.status]
  const amounts: [string, string][] = []
  if (message.discount_cents > 0) amounts.push(["Discount", `-${money(message.discount_cents)}`])
  amounts.push(["Delivery", message.shipping_cents === 0 ? "Free" : money(message.shipping_cents)])
  amounts.push(["Total", money(message.total_cents)])
  const row = (name: string, value: string, bold = false) =>
    `<tr><td class="ink" style="padding:8px 0;color:#111111;${bold ? "font-weight:700;" : ""}">${name}</td>` +
    `<td class="ink" align="right" style="padding:8px 0;color:#111111;white-space:nowrap;${bold ? "font-weight:700;" : ""}">${value}</td></tr>`
  const rows = message.items.map((item) =>
    row(`${escape(item.name)}${item.quantity > 1 ? ` &times; ${item.quantity}` : ""}`, money(item.price_cents * item.quantity))).join("") +
    amounts.map(([name, value]) => row(name, value, name === "Total")).join("")

  return {
    subject: `${title} (${message.order_number})`,
    text: [title, "", line, "", ...message.items.map((i) => `${i.quantity} x ${i.name}  ${money(i.price_cents * i.quantity)}`),
      ...amounts.map(([name, value]) => `${name}: ${value}`), "", "FakeShoppe is a portfolio demo. Nothing was charged and nothing will be shipped."].join("\n"),
    html: `<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="color-scheme" content="light dark"><title>${title}</title>
<style>@media (prefers-color-scheme: dark) { .page { background:#0B0B0D !important } .card { background:#1C1C1F !important } .ink { color:#F2F2F4 !important } .quiet { color:#A3A3AD !important } }</style></head>
<body class="page" style="margin:0;padding:0;background:#F4F4F2;font-family:-apple-system,'Helvetica Neue',Arial,sans-serif;font-size:16px;line-height:24px;">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0"><tr><td align="center" style="padding:32px 16px;">
<table role="presentation" class="card" width="100%" cellpadding="0" cellspacing="0" style="max-width:480px;background:#ffffff;border-radius:24px;overflow:hidden;">
<tr><td style="padding:32px;background:#1D3BFF;color:#ffffff;"><p style="margin:0 0 24px;font-weight:700;">FakeShoppe</p>
<h1 style="margin:0;font-size:32px;line-height:36px;letter-spacing:-0.5px;">${title}</h1></td></tr>
<tr><td style="padding:24px 32px 32px;"><p class="ink" style="margin:0 0 4px;color:#111111;">${line}</p>
<p class="quiet" style="margin:0 0 16px;color:#5C5C63;">Order ${escape(message.order_number)}</p>
<table width="100%" cellpadding="0" cellspacing="0">${rows}</table>
<p class="quiet" style="margin:24px 0 0;font-size:13px;line-height:20px;color:#5C5C63;">FakeShoppe is a portfolio demo. Nothing was charged and nothing will be shipped.</p>
</td></tr></table></td></tr></table></body></html>`,
  }
}
