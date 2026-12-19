# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Carbure is an iOS SwiftUI personal finance management app using strict MVVM architecture. It connects to a backend REST API server for data.

## Specifications

The specifications of Carbure (features, API of the server, data model, security, mobile
apps) and the user documentation live in the documentation repository
[carbure-org/Carbure-docs](https://github.com/carbure-org/Carbure-docs), published on
[carbure.org](https://carbure.org/). Read them before changing a behavior shared with the
server or the other projects; a change of behavior updates them in a pull request there
(French `page.md` and English `page.en.md`).

## Build & Test Commands

```bash
# Build the project
xcodebuild build -project carbure.xcodeproj -scheme carbure

# Run all tests
xcodebuild test -project carbure.xcodeproj -scheme carbure -configuration Debug

# Run tests in Xcode: Cmd+U
```

## Architecture

### MVVM Pattern (Mandatory)

```
View (declarative, passive) → ViewModel (@Published state) → Services → Network API
```

- **Views**: Passive and declarative, no business logic
- **ViewModels**: All UI logic, use `@StateObject` for creation, `@Published` for state
- **Services**: `CarbureNetworkService` (Alamofire HTTP) and `CarbureDataManager` (caching)

### Directory Structure

```
carbure/
├── App/                    # CarbureApp.swift entry point
├── Features/               # Feature modules (Budget, Transaction, Category, Insight, Login, etc.)
│   └── {Feature}/
│       ├── Models/         # Data models
│       ├── ViewModels/     # Business logic
│       └── Views/          # SwiftUI views
├── Core/
│   ├── Data/               # CarbureDataManager.swift
│   └── Networking/         # CarbureNetworkService.swift (Alamofire)
├── Shared/
│   ├── Components/         # Typography.swift, SystemImage.swift, LiquidGlassModifier.swift
│   └── Extensions/         # Date, String, UIColor, Logger extensions
└── Resources/
    ├── Assets.xcassets/
    └── Localizations/      # en, fr, de, es, it, pt (the web portal's languages)
```

### Data Flow

1. User interaction triggers View
2. View calls ViewModel method
3. ViewModel calls CarbureDataManager
4. CarbureDataManager calls CarbureNetworkService
5. Response decoded → ViewModel `@Published` properties update → View re-renders

## Mandatory Coding Rules

### No Magic Numbers
```swift
// BAD
.padding(16)

// GOOD
private enum Layout { static let padding: CGFloat = 16 }
.padding(Layout.padding)
```

### Typography Tokens
Always use `Typography.<token>` from `Shared/Components/Typography.swift`. Never use `Font.custom()` directly in views.

### Localization
All user-facing strings must use `NSLocalizedString("EnglishKey", comment: "...")` with keys in `Base.lproj/Localizable.strings`.

### Accessibility
Add `.accessibilityLabel()` and `.accessibilityHint()` for interactive elements.

### SwiftUI View Structure
```swift
// MARK: - Properties
// MARK: - Constants (enum Layout, Typography, Strings)
// MARK: - Computed Properties
// MARK: - Body (keep < 15 lines, extract subviews if longer)
// MARK: - View Components
// MARK: - Actions
// MARK: - Preview
```

## Naming Conventions

- Views: `{Feature}{Type}View.swift` (e.g., `BudgetDetailView.swift`)
- ViewModels: `{Feature}ViewModel.swift`
- Models: `{Entity}.swift`
- Services: `{Service}.swift`

## Protected Files

The features of this app are documented on the page **Applications mobiles**
(`docs/applications-mobiles.md` and `docs/applications-mobiles.en.md`) of
[carbure-org/Carbure-docs](https://github.com/carbure-org/Carbure-docs), published on
[carbure.org/applications-mobiles/](https://carbure.org/applications-mobiles/); it replaces
the former `/carbure/Spec/` folder. Do NOT modify it without explicit user approval.

## Dependencies

- **Alamofire**: HTTP networking with async/await
- **SwiftUI/Combine**: UI and reactive state
- **OSLog**: Logging
