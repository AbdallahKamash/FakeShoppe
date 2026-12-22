# App Store: what to paste, answer and attach

Everything App Store Connect asks for, written from what the app does today. Uploading needs a paid
Apple Developer membership, so nothing here has been submitted.

**Read this first.** The app sells nothing: products are made up and checkout takes test cards only.
Apple's guideline 2.2 sends demos to TestFlight, and 4.2 asks for lasting use, so **a public App Store
release would probably be rejected**. TestFlight with a public link is the right home for it.

## Texts

| Field | Text | Limit |
|---|---|---|
| Name | FakeShoppe: Demo Shop | 30 |
| Subtitle | A shop where nothing is sold | 30 |
| Keywords | `demo,portfolio,swiftui,store,bag,wishlist,cart,checkout,orders,widgets,sample,prototype` | 100 |
| Promotional text | Browse, fill a bag and place a make-believe order. No real money, no real parcels. | 170 |
| Category | Developer Tools (second: Shopping) | |
| Age rating | Answer yes to user-generated content: shoppers' written reviews are shown to others. No web access, no chat | |
| Price | Free, no in-app purchases | |

**Description**

> FakeShoppe is a complete shop that sells nothing. It shows how a native iOS shopping app can look and
> behave, from the first visit to the parcel at the door.
>
> - Browse collections, a timed flash sale and ninety-five made-up products
> - Search with filters, or scan a product code
> - Pick sizes and colours, read reviews, keep a wishlist
> - Check out with a test card and follow the order on the Lock Screen
> - Add widgets for your order, your wishlist and the sale
> - Ask Siri where your order is
>
> Prices, products and deliveries are invented. No card is ever charged and nothing is ever sent.
> There are no ads and no tracking. Visits are counted without your name, and you can turn that off.

**What to test (TestFlight)**

> Create an account, or continue as a guest. Add something to the bag, check out with "Fill In the Demo
> Card", then lock the phone to see the order's Live Activity. Shake out anything that looks wrong at
> large text sizes, in Arabic, or without a connection.

## Notes for the reviewer

> This is a portfolio demo. All products, prices and orders are fictional. Payment is simulated on the
> device: the card number never leaves the phone (the order keeps the last four digits) and nothing is charged, so no payment provider is used.
> The app can be browsed without an account. Checkout asks for one; "Create account" takes an email
> and a password. Account deletion: Account, Settings, Delete Account. It works in the app and removes
> the account and its data from the server.

⏳ Owner: before submitting, create a review account with a confirmed email and put it in App Store
Connect only, never in this repository.

## Privacy answers

They match `FakeShoppe/Resources/PrivacyInfo.xcprivacy`; change both together. Nothing is used for tracking.

| Data | Linked to the person | Why |
|---|---|---|
| Name, email address, user ID | Yes | The account |
| Physical address | Yes | Saved addresses and orders |
| Photos | Yes | The profile photo, only if one is chosen |
| Purchase history | Yes | Orders |
| Other user content | Yes | Reviews, bag, wishlist, favourite categories |
| Device ID | Yes | The push token, only if notifications are allowed |
| Product interaction | No | Anonymous counts, can be turned off |

A search is sent to the shop's database to find products and isn't stored with the person, so it isn't listed.
Crash reports stay on the phone until the person sends one by email. Export compliance: only Apple's own
HTTPS and hashing, so `ITSAppUsesNonExemptEncryption` is `NO`.

## Checklist

| Guideline | State |
|---|---|
| 1.2 User content | Each review has Report (opens a mail to support) and Hide. ⏳ Owner: a support address that someone reads |
| 2.1 Complete | No placeholder or "coming soon" screens |
| 2.3 Accurate texts and screenshots | Six in [`screenshots/`](screenshots), 1170 × 2532, from the current app. ⏳ App Store Connect also wants a 6.9" iPhone and a 13" iPad set: not made yet |
| 3.1.3(e) Physical goods | Goods are fictional; no in-app purchase needed |
| 4.8 Sign-in choice | Only the app's own email accounts, so no second sign-in service is required |
| 5.1.1(v) Account deletion | In the app, with confirmation |
| 5.1.1(i) Privacy policy | ⏳ Owner: needs a public web address |
| 5.1.2 Tracking | None |
| Icon | Light, dark and tinted, from `AppIcon.icon` |
| Launch screen | The app's ground colour, so nothing flashes |
| Support address | ⏳ Owner: the app shows a reserved example address |

## Build and upload (owner)

1. Xcode, Signing & Capabilities: choose the paid team for the app and the widgets.
2. Turn on Push Notifications and Associated Domains only once their keys and domain exist.
3. Product, Archive, then Distribute App, TestFlight.
