<p align="center">
  <img src="icon.png" alt="Carbure" width="96">
</p>

<h1 align="center">Carbure for iPhone and iPad</h1>

<p align="center">
  <strong>English</strong> · <a href="README.fr.md">Français</a>
</p>

<p align="center">
  <strong>Take back control of your budget.</strong><br>
  The iPhone and iPad app of <a href="https://github.com/carbure-org/Carbure">Carbure</a>,
  the self-hosted household budget manager.
</p>

<p align="center">
  <strong>🔐 Face ID or Touch ID · 🔔 Push notifications · 🌍 Six languages</strong>
</p>

<p align="center">
  <a href="https://apps.apple.com/fr/app/carbure/id6824057363"><img src="https://img.shields.io/badge/App_Store-iPhone_and_iPad-000000?style=for-the-badge&logo=apple&logoColor=white" alt="Download on the App Store (iPhone and iPad)"></a><br>
  <sub>📱 Free, without ads or data collection, connected to <strong>your</strong> server</sub>
</p>

<p align="center">
  <a href="https://github.com/carbure-org/Carbure-app-ios/actions/workflows/ci.yml"><img src="https://github.com/carbure-org/Carbure-app-ios/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://apps.apple.com/fr/app/carbure/id6824057363"><img src="https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fitunes.apple.com%2Flookup%3Fid%3D6824057363%26country%3Dfr&query=%24.results%5B0%5D.version&label=App%20Store&logo=apple&color=blue" alt="Version on the App Store"></a>
  <a href="https://apps.apple.com/fr/app/carbure/id6824057363"><img src="https://img.shields.io/badge/iOS-26%2B-black?logo=apple" alt="iOS 26 and later"></a>
  <a href="https://developer.apple.com/swift/"><img src="https://img.shields.io/badge/Swift-SwiftUI-F05138?logo=swift&logoColor=white" alt="Swift, SwiftUI"></a>
  <a href="https://carbure.org/en/applications-mobiles/"><img src="https://img.shields.io/badge/docs-carbure.org-EF4860" alt="Docs"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="License: MIT"></a>
</p>

<p align="center">
  <a href="https://www.youtube.com/watch?v=YqSUd7L9fPg"><img src="https://carbure.org/assets/mobile-apps-youtube-play.jpg" alt="Watch “Carbure on iPhone and Android: your budget in your pocket” on YouTube" width="100%"></a>
</p>

<p align="center">
  <img src="store/raw/tx.png" alt="Transactions of the month" width="22%">
  <img src="store/raw/budget.png" alt="Budgets of the month" width="22%">
  <img src="store/raw/insights.png" alt="Insights of the month" width="22%">
  <img src="store/raw/trend.png" alt="Trends over 24 months" width="22%">
</p>

The app connects to **your** Carbure server, through its REST API: no data goes through a
third-party service, except push notifications, which are off by default: once enabled,
they go through the [Carbure Push](https://carbure.org/en/applications-mobiles/#notifications-push) relay, then
APNs. It is available on the [**App Store**](https://apps.apple.com/fr/app/carbure/id6824057363)
(iOS 26); the [Android](https://github.com/carbure-org/Carbure-app-android) app has the
same screens.

👉 **Features in detail, screen by screen: [carbure.org/en/applications-mobiles](https://carbure.org/en/applications-mobiles/)**

## Features

- 🔐 **Login** to your server (API address), with **Face ID / Touch ID** (credentials in the
  Keychain, limited to the device), **two-factor authentication** (TOTP code or recovery
  code, enrollment with recovery codes) and a **demo mode** on
  [demo.carbure.org](https://demo.carbure.org/). Below the server address, a link to
  [installing a server](https://carbure.org/en/installation/).
- 🔗 **Login link** (Universal Link `https://carbure.org/app/?server=…&user=…`, or a QR code
  scanned by the camera): server and username filled in after confirmation.
- 🛡️ **Version check**: before each login, `GET /health`; the app refuses a server older than
  1.5.0, or one that requires a newer version of the app (`min_mobile_version`).
- 💳 **Transactions** of the month: categorization (category tree), checking off, filter of
  the transactions already checked, badge on recurring transactions.
- 🎯 **Budgets**: progress per category, ring of the budget spent, sub-budgets, transactions
  of the category, change of the amount of the month.
- 📊 **Insights**: insights of the server and a square chart (spent, planned, left).
- 📈 **Trends** over 24 months (Swift Charts): income, spending, balance, selection of a
  month, summary (averages, cumulative balance, months over budget).
- 🔄 **Bank synchronization** with a live log (SSE).
- ♻️ **Up-to-date data**, without polling: each answer of the server gives the versions of
  the data (`X-Carbure-Changes`, Carbure ≥ 1.11), and only the data changed by another
  member is reloaded; back in the foreground, `GET /changes` (the whole month on an older
  server); pull to refresh reloads everything.
- ⚙️ **Settings**: server, system / light / dark theme (saved in the profile), biometrics,
  test push notification.
- 🔔 **Push notifications** (APNs): synchronization, large expense, watched rule, budget
  reached; badge = transactions to review.
- 🗣️ **Siri Shortcuts**: open a screen of the app (transactions, transactions to check off,
  budgets, insights, trends, synchronization) by voice or from the Shortcuts app.
- 📤 **Share** the app with your contacts, from the menu.
- 💶 **Currency**: the one set on the server (`currency` of `GET /health`), the euro by
  default.
- 👀 **Read-only members**: the actions that change data are hidden.
- 🌍 **Languages**: French, English, German, Spanish, Italian and Portuguese, like the web
  portal (the language of the phone).

## Getting started

1. Download **Carbure** on the [App Store](https://apps.apple.com/fr/app/carbure/id6824057363) (iPhone and iPad, iOS 26 or later).
2. Enter the address of **your** Carbure server (version 1.5.0 or later), or tap **Try the demo**
   to try the app on [demo.carbure.org](https://demo.carbure.org/).
3. No server yet? Install one at home in a few minutes:
   [installation guide](https://carbure.org/en/installation/).

## Configuration

- **Server**: entered in the app (⚙ button of the login screen, or **Settings**); the
  default value is `ServerConfiguration.defaultBaseURL`.
- **Identifier**: `org.carbure.app`, Apple team `M5QBT9H9V7`, **Push Notifications** and
  **Associated Domains** (`applinks:carbure.org`) capabilities, see
  `carbure/carbure.entitlements`.
- **Push notifications**: the APNs token is sent to the server at each login; the server
  goes through the Carbure Push relay, whose APNs topic must be `org.carbure.app`
  (`production` relay for the App Store and TestFlight, `sandbox` for an app run from
  Xcode).
- **Universal Links**: the `carbure.org` site must serve
  `/.well-known/apple-app-site-association` (JSON, HTTP 200, no redirect) so that the
  `https://carbure.org/app/…` links open the app; the file is published by the
  [Carbure-docs](https://github.com/carbure-org/Carbure-docs) repository
  (`docs/.well-known/`).
- **Compatibility**: the server is not updated at the same time as the app; it only adds
  routes and optional parameters, and publishes the minimum version of the app in
  `GET /health`.

## Development

### Requirements

- **Xcode 27** (Swift 6), iOS **26.0** or later, iPhone (portrait) and iPad.
- A Carbure server **1.5.0** or later (or the demo server); for local development, the
  server starts with `./start.sh` in the [Carbure](https://github.com/carbure-org/Carbure)
  repository (`http://<mac-ip>:8000/api/`).
- No external dependency: the network goes through `URLSession` (async/await).

### Build and test

```bash
# Build
xcodebuild build -project carbure.xcodeproj -scheme carbure

# Unit tests (models, ViewModels, rendering of the trends)
xcodebuild test -project carbure.xcodeproj -scheme carbure \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```

In Xcode: open `carbure.xcodeproj`, scheme **carbure**, ⌘R to run, ⌘U for the tests. Xcode
Cloud is configured (`carbure.xcodeproj/xcshareddata/xcodecloud/`).

**Continuous integration** ([GitHub Actions](.github/workflows/ci.yml)), on each pull
request and on `main`:

- unit tests on the simulator, with the coverage of the logic in the summary of the run
  (view models, data, network, services and models, as for the Android app; the SwiftUI
  views are left out, see [scripts/coverage.py](scripts/coverage.py)); the CI fails
  under 90 %;
- Release build for devices (arm64e, unsigned), which shows the errors the simulator does
  not;
- actions pinned by SHA and updated by Dependabot.

**Release** ([release.yml](.github/workflows/release.yml)): set `MARKETING_VERSION` in the
Xcode project, then push the tag `vX.Y.Z` of this version (`v1.15.0` for `1.15`). The
workflow runs the unit tests, signs the app, uploads it to TestFlight and creates the GitHub
release; the build number is the one of the run. The submission to the App Store stays
manual, in App Store Connect. Run by hand, the workflow signs the app and has it validated by
Apple, without uploading it. The signing secrets are listed at the top of the file.

Before a release, check the compatibility with the server (a real Carbure server in
Docker, see [e2e/README.md](e2e/README.md)); these tests do not run in CI, as the macOS
machines of GitHub have no Docker:

```bash
e2e/run.sh
```

### Code organization

Strict **MVVM** architecture (SwiftUI + Combine): passive View → ViewModel (`@Published`)
→ `CarbureDataManager` (data of the month, in memory) → `CarbureNetworkService`
(`URLSession`).

| Folder | Content |
|---|---|
| `carbure/App/` | Entry point (`CarbureApp`), `AppDelegate` (push notifications) |
| `carbure/Features/<Screen>/` | `Models/`, `ViewModels/`, `Views/` of each screen: Login, SplashScreen, Main, Transaction, Category, Budget, Insight, Trend, BankSync, Setting, Menu, About, Logout, Shortcuts |
| `carbure/Core/` | `Data/` (`CarbureDataManager`, currency of the server, rights of the user), `Networking/` (API, server configuration, login links), `Navigation/`, `Services/` (biometrics, Keychain, device), `Theme/` |
| `carbure/Shared/` | Components (`Typography`, amounts, *Liquid Glass* effect) and extensions |
| `carbure/Resources/` | Images and translations (6 languages) |
| `carbureTests/UnitTests/` | Tests of the models, ViewModels and views |
| `e2e/` | Compatibility tests with a real server (Docker) |
| `store/` | App Store visuals |

The coding rules (no magic numbers, typography tokens, localized strings, accessibility,
view structure) are in [AGENTS.md](AGENTS.md).

## Support

<p>
  <a href="https://discord.gg/QsxYw4Rx9D"><img src="https://img.shields.io/badge/Discord-Join%20the%20server-5865F2?style=for-the-badge&logo=discord&logoColor=white" alt="Join the Carbure Discord server"></a>
  <a href="https://www.youtube.com/@carbure-org"><img src="https://img.shields.io/badge/YouTube-Watch%20the%20videos-FF0000?style=for-the-badge&logo=youtube&logoColor=white" alt="Watch the Carbure videos on YouTube"></a>
</p>

Questions and help on [Discord](https://discord.gg/QsxYw4Rx9D), FAQ in the
[support pages](https://carbure.org/en/assistance/). A bug of the app?
[Open an issue](https://github.com/carbure-org/Carbure-app-ios/issues); a bug of the server
goes to the [Carbure](https://github.com/carbure-org/Carbure/issues) repository. A security
vulnerability is reported privately ([SECURITY.md](SECURITY.md)).

## Contributing

Contributions are welcome: read [AGENTS.md](AGENTS.md) (coding rules, issues, branches and
pull requests) and pick an [open issue](https://github.com/carbure-org/Carbure-app-ios/issues). If Carbure is useful to you, a ⭐ on
the [main repository](https://github.com/carbure-org/Carbure) helps other people discover
it.

## License

[MIT](LICENSE) © 2023-2026 Ludovic Toinel, like the Carbure server.
