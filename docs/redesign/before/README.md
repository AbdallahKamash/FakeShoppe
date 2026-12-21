# "Before" screenshots (redesign step 1.2)

These show every screen as it was before the redesign. They were captured on 2026-12-21 from the `redesign/phase-01-direction` branch, which has the same UI as `main` at `8bbd3c5`.

- **Devices** (run one at a time):
  - iPhone 17e, the smallest available (6.1")
  - iPhone 18 Pro Max (6.9")
- **Software:** iOS 27.2 simulator.
- **Variants:**
  - light and dark
  - default text size (`large`) and the largest accessibility size (`AX5`, `accessibility-extra-extra-extra-large`)
- **Total:** 15 screens × 2 devices × 2 appearances × 2 text sizes = 120 images.
- **Format:** stored as JPEG at half resolution (about 650×1400) to keep the repo small.

**File names:** `<screen>_<device>_<appearance>_<size>.jpg`, for example `cart_iphone17e_dark_ax5.jpg`.

**Screens:** start, login, createAccount, password, verifyEmail, forgotPassword, resetPassword, welcome, shop, search, wishlist, cart, profile, settings, product.

## How they were made

Signed-in screens need an account. So the app has a **debug-only** launch argument, `-DebugScreen <screen>` (`FakeShoppe/extensions/DebugLaunch.swift`). It opens any screen with demo data and no sign-in:
- the profile is "Ada Lovelace"
- 4 units in the cart
- 3 wishlist items
- 5 recently viewed items

The argument is ignored in Release builds. For each shot, a script:
1. sets `xcrun simctl ui <device> appearance` and `content_size`
2. launches the app with `-DebugScreen <screen>`
3. waits 7 s
4. takes the screenshot with `xcrun simctl io <device> screenshot`

The status bar is overridden to 9:41 with full battery.

Prices show as "US$45,00" because the simulator's region uses a comma as the decimal separator. The app formats prices with the user's locale.

## What these show (inputs to the redesign)

| Screen | Visible problem | Redesign step |
|---|---|---|
| Shop | The banner is a grey block with a digit (0–4) | 7.3 |
| Shop | Product "photos" are SF Symbols on grey tiles | 1.13, 2.9 |
| Shop, AX5 | "See All" drops under the title; the search field squeezes against the title | 6.11, 7.6 |
| Profile, AX5 | The "My Activity" capsule balloons into a huge circle, with the text broken mid-word | 10.1 |
| Profile | The announcement is lorem ipsum | 7.10 |
| Profile | The avatar shows a spinner every time the tab opens | 10.2 |
| Profile | Scan, Menu and "My Activity" only show "coming soon" | 1.9, 8.12, 10.1 |
| Password | Two-step login, with the keyboard covering the lower half | 5.2 |
| Welcome | Plain sentences on cards; the custom page dots aren't accessible | 5.13 |
| Forgot Password | The SMS option is disabled, with a "coming soon" label | 5.9 |
| Auth screens | The drifting background shapes sit behind the form fields | 2.14 |
| Product | The flash-sale discount isn't applied to the price | 7.7 |
| Cart | Checkout only shows "coming soon" | 9.7 |
