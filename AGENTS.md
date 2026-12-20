# AGENTS.md

Rules for coding agents and contributors on Carbure for iPhone (same conventions as
[Carbure](https://github.com/carbure-org/Carbure/blob/main/AGENTS.md)). Pending work:
the [issues](https://github.com/carbure-org/Carbure-app-ios/issues). This file replaces `CLAUDE.md` and `.github/copilot-instructions.md`:
Claude Code, Copilot and the other agents read `AGENTS.md`.

## Project

iOS app of Carbure (SwiftUI, Swift 6, strict MVVM), client of the REST API of a Carbure
server; same screens as the Android app (`carbure-org/Carbure-app-android`). Push
notifications by APNs through the Carbure Push relay. Xcode 26, iOS 26.0 minimum, iPhone
only, portrait. No external dependency (network: `URLSession`).

## Specifications and documentation

The specifications of Carbure (features, API of the server, data model, security, mobile
apps) and the user documentation live in the documentation repository
[carbure-org/Carbure-docs](https://github.com/carbure-org/Carbure-docs), published on
[carbure.org](https://carbure.org/). Read them before changing a behavior shared with the
server or the Android app.

The screens of this app are specified on the page **Applications mobiles**
(`docs/applications-mobiles.md` and `docs/applications-mobiles.en.md`,
[carbure.org/applications-mobiles/](https://carbure.org/applications-mobiles/)), which
replaces the former `/carbure/Spec/` folder. It is **protected**: never edit it on your
own initiative. A change of behavior of the app proposes its update in a pull request of
Carbure-docs (French and English), linked to the one of this repository, and merged only
with the explicit approval of the maintainer. The Universal Links file
`docs/.well-known/apple-app-site-association` lives there too.

## Layout

```
carbure/
├── App/                    # CarbureApp.swift entry point, AppDelegate (push notifications)
├── Features/               # One module per screen (Login, Transaction, Budget, Insight, Trend…)
│   └── {Feature}/
│       ├── Models/         # Data models
│       ├── ViewModels/     # Business logic
│       └── Views/          # SwiftUI views
├── Core/
│   ├── Data/               # CarbureDataManager.swift (data of the month, in memory)
│   ├── Navigation/
│   ├── Networking/         # CarbureNetworkService.swift (URLSession), server configuration, login links
│   ├── Services/           # Biometrics, keychain, device
│   └── Theme/
├── Shared/
│   ├── Components/         # Typography.swift, SystemImage.swift, LiquidGlassModifier.swift
│   └── Extensions/         # Date, String, UIColor, Logger extensions
└── Resources/
    ├── Assets.xcassets/
    └── Localizations/      # Base, en, fr, de, es, it, pt (the web portal's languages)
carbureTests/               # UnitTests/ (models, ViewModels, views), ServerCompatibility/
e2e/                        # Compatibility tests against a real Carbure server in Docker
store/                      # App Store visuals
```

## Commands

```bash
xcodebuild build -project carbure.xcodeproj -scheme carbure
xcodebuild test -project carbure.xcodeproj -scheme carbure -configuration Debug   # Xcode: ⌘U
e2e/run.sh   # before a release: against a real server (../Carbure)
# App Store visuals, on macOS (Pillow, SF font), from the raw screenshots of store/raw/ (iPhone)
# and store/raw-ipad/ (iPad): demo mode, in French, status bar at 9:41
cd store && python generate.py ios    # iPhone 6.9" (1320 × 2868) → store/fr/
cd store && python generate.py ipad   # iPad 13" (2064 × 2752)   → store/fr-ipad-13/
```

## Local environment

- macOS with Xcode 26; LF line endings.
- Machine-specific notes (Xcode path, simulators, signing) go in an untracked
  `CLAUDE.local.md`, not here.

## Feature parity

The iOS app and the Android app (`carbure-org/Carbure-app-android`) offer **the same features**:
same screens, same behaviors, same data shown, same texts in the 6 languages. Only the look
and the conventions of each platform differ.

- **The first app that implements a feature is the reference.** The second app follows
  it: read its pull request and its code first, then reproduce its behavior, its texts
  (same wording in every language) and its API calls. Diverge only for a platform constraint, and
  say why in the pull requests of both apps.
- A feature, or a change of behavior, in this app opens an issue in
  `carbure-org/Carbure-app-android` (same title, link to this PR, same milestone), unless it
  exists; the PR links it. A feature is finished when both apps ship it.
- When the second app finds a gap or a better solution, it says so in an issue of the
  first app instead of silently doing something else.
- The page **Applications mobiles** of Carbure-docs describes the feature once for both
  apps.
- Only a feature that cannot exist on the other platform (for example a flavor, a store or
  a system integration) stays in one app; its PR says so.

## Architecture

### MVVM (mandatory)

```
View (declarative, passive) → ViewModel (@Published state) → CarbureDataManager → CarbureNetworkService
```

- **Views**: passive and declarative, no business logic.
- **ViewModels**: all UI logic; created with `@StateObject`, state in `@Published`.
- Subviews that change a state receive it as `@Binding`.
- A feature added to one app is added to the other (see [Feature parity](#feature-parity)).

### Data flow

1. User interaction triggers the View.
2. The View calls a ViewModel method.
3. The ViewModel calls `CarbureDataManager`, which calls `CarbureNetworkService`.
4. Response decoded → ViewModel `@Published` properties update → View re-renders.

## Coding rules

### No magic numbers

```swift
// BAD
.padding(16)

// GOOD
private enum Layout { static let padding: CGFloat = 16 }
.padding(Layout.padding)
```

Constants (`Layout`, `Strings`, `Typography`) are enums at the top of the view file.

### Typography tokens

Always use `Typography.<token>` from `Shared/Components/Typography.swift`; never
`Font.custom()` in views. A new token goes in that file, with a name that says its usage
(`Typography.cellAmount`).

### Localization

Every user-facing string uses `NSLocalizedString("EnglishKey", comment: "…")`, with its
key in `Base.lproj/Localizable.strings` and its translation in each `.lproj` (6 languages,
as the portal). No concatenation of localized texts: `String(format:)` with a localized
format.

### Accessibility

`.accessibilityLabel()` and `.accessibilityHint()` on interactive and informative
elements, `.accessibilityAddTraits()` where it applies (headers, buttons); WCAG 2.2 AA
contrast.

### SwiftUI view structure

```swift
// MARK: - Properties
// MARK: - Constants (enum Layout, Typography, Strings)
// MARK: - Computed Properties
// MARK: - Initialization (if needed)
// MARK: - Body (keep < 15 lines, extract subviews if longer)
// MARK: - View Components (private subviews)
// MARK: - Actions (private methods)
// MARK: - Preview (a working preview for every view shown in the app)
```

### Naming

- Views `{Feature}{Type}View.swift` (`BudgetDetailView.swift`), ViewModels
  `{Feature}ViewModel.swift`, models `{Entity}.swift`, services `{Service}.swift`.
- Private subviews end with `View` (`headerView`); actions are English verbs
  (`applyChanges()`).
- DocC comments `///` on types, ViewModels and methods with side effects; all comments in
  English.

### Compatibility with the server

The server is not updated with the app: it only adds routes and optional fields, and
publishes the oldest app it supports in `GET /health` (`min_mobile_version`). Decode new
fields as optional so that the app keeps working with an older server; never rely on an
unreleased route.

### Secrets

Credentials stay in the keychain (device only); never log a password, a token or a push
token; nothing secret in the repository (signing, keys).

## Tests

- **Tests**: the CI of every carbure-org repository runs only the lint and the unit tests
  (and builds). End-to-end tests run only in
  [Carbure-release](https://github.com/carbure-org/Carbure-release), on the complete
  environment (`./run.sh`: every component together, before a release); a component keeps
  its end-to-end tests in its repository, but no CI job of its own runs them.

## README

Shared by every carbure-org repository:

- `README.md` in English, `README.fr.md` its French version, changed together; a language
  switch at the top of both.
- Header, in this order: icon, title, language switch, tagline, highlights line, call to
  action (demo or store buttons), badges, then the YouTube video of the project if it has
  one (server: the teaser; mobile apps: the mobile video).
- Badges, flat style, in this order: CI (one or more workflows) · version · platform ·
  stack · docs · license.
- Chapters, in this order: Features, the presentation chapters of the project, Getting
  started, its technical chapters, Development, Support, Contributing, License (in French:
  Fonctionnalités, Démarrer, Développement, Assistance, Contribuer, Licence).
- The Carbure README presents the server; each mobile app is presented in its own
  repository; the organization profile (`carbure-org/.github`) presents the whole project.

## Issues, branches, PRs and commits

- Every change starts from an issue; the PR says `Closes #<n>`.
- Never push to `main`: branch from `origin/main` as `<type>/<issue>-<short-topic>`.
- PRs are squash-merged and the **PR title becomes the commit of `main`**: it follows
  [Conventional Commits](https://www.conventionalcommits.org/), checked by CI:
  `type(scope): description`
  — English, imperative, lowercase start, no final period (types `feat`, `fix`,
  `security`, `perf`, `refactor`, `docs`, `test`, `ci`, `chore`, `build`, `revert`;
  breaking change `type(scope)!: …`).
- Commit messages inside a branch: same format; body = bullet list of changes.
- A PR that takes up someone else's work credits them: the squash commit ends with
  `Co-authored-by: Name <id+login@users.noreply.github.com>`, and the PR body says where
  the work comes from.
- Label the PR with its kind (`enhancement`, `bug`, `documentation`…).
- README in English with its French version (see [README](#readme)); code, comments,
  commits in English.

## Definition of done

- Feature parity: the Android app already has the feature, or its issue in
  `carbure-org/Carbure-app-android` is open and linked (or the PR says why the feature is iOS-only).
- Build and unit tests green; new logic tested (models, ViewModels).
- Change of an API call: `e2e/run.sh` green against the current server.
- Follow-up work in a GitHub issue, `README.md` and `README.fr.md` updated if behavior changes,
  and the update of the page **Applications mobiles** proposed in Carbure-docs (French
  **and** English, see above).
