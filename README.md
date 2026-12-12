# Buckme for iOS

A native SwiftUI version of the [Buckme web app](https://buckme.gta-apps.com/). It reproduces the website's code in Swift: the app doesn't load the website.

Fan-made for fun. It isn't affiliated with Rockstar Games or Take-Two Interactive, and it uses no real money.

## Get the IPA

Every push to `main` builds an **unsigned** IPA on GitHub Actions (macOS runner). You can get it in two places:

- **Releases**, under "latest": `Buckme.ipa`
- **Actions**, under the latest run: the `Buckme-ipa` artifact

Install it with **AltStore / SideStore** or **Sideloadly**. These tools sign the IPA with your Apple ID when they install it.

## What's in it

| Web app | iOS app |
|---|---|
| Dashboard: card, Family Savings, Perks, ATM Finder, FAQs | `Views/Dashboard.swift` |
| Family Savings, Checking, Amount (Add / Buck Yourself / Pay), Transactions, Perks | `Views/Screens.swift` |
| Tiers (Standard / Silver / Gold / Premium), limits, goals, presets, transactions | `Model/AppModel.swift` (ported from `app.js`) |
| Animated mascot SVG + CSS keyframes | `Art/Mascot.swift` + `Support/SVG.swift` (a small native SVG renderer) |
| Splash, first-launch credits, optional intro video, toast | `Views/RootView.swift` |

- **ATM Finder** (`Views/ATMFinder.swift`): an Apple Maps view that searches for real ATMs near you. If location is off, it shows Oklahoma City instead. It combines live Apple Maps results with about 1,000 Oklahoma ATM and bank locations from OpenStreetMap that ship inside the app (`Data/atms-oklahoma.json`, © OpenStreetMap contributors, ODbL). Tap an ATM to set it as your destination, use **Get Directions** to open Apple Maps, and use **Remove Destination** to clear it.
- **FAQs** (`Views/FAQ.swift`): "How do limits work?" opens a short guide to plan limits, the Max Balance banner and savings goals.
- **Profile menu:** tap the profile pictures to switch the account plan or open Credits.
- Balances and transactions are saved separately for each tier on the phone, with the same keys the website uses (`buckme.bal.<tier>`, `buckme.tx.<tier>`).
- To go back, swipe from the left edge of the screen.
- **Dev tool:** long-press the logo in the top bar to cycle through the mascot levels.
- **Intro video:** put a file named `intro.mp4` in the `Buckme/` folder. It's bundled automatically and plays after "Continue" on first launch.

## Build locally (Mac)

```sh
brew install xcodegen
xcodegen generate
open Buckme.xcodeproj
```
