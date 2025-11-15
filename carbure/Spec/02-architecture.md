# Architecture de l'application Carbure

## Architecture générale

Carbure suit le pattern **MVVM** (Model-View-ViewModel) recommandé pour les applications SwiftUI.

```
┌─────────────────────────────────────────┐
│           CarbureApp (Entry Point)       │
└─────────────────────────────────────────┘
                    │
                    ▼
┌─────────────────────────────────────────┐
│         SplashScreenView                │
│      (Chargement initial des données)   │
└─────────────────────────────────────────┘
                    │
                    ▼
┌─────────────────────────────────────────┐
│              MainView                    │
│         (Interface principale)           │
└─────────────────────────────────────────┘
                    │
        ┌───────────┼───────────┐
        ▼           ▼           ▼
   Transaction   Budget     Insight
      Views       Views      Views
```

## Structure du projet

### 1. App/
Point d'entrée de l'application
- `CarbureApp.swift` : Classe principale SwiftUI App

### 2. Models/
Structures de données Codable
- `Transaction.swift` : Modèle des transactions financières
- `Budget.swift` : Modèle des budgets
- `Category.swift` : Modèle des catégories
- `Insight.swift` : Modèle des insights

### 3. Views/
Interface utilisateur en SwiftUI
- **MainView.swift** : Vue principale avec TabView
- **SplashScreen/** : Écran de démarrage
- **Transaction/** : Vues liées aux transactions
- **Budget/** : Vues liées aux budgets
- **Insight/** : Vues liées aux insights
- **Category/** : Vues liées aux catégories
- **Login/** : Écran de connexion
- **Menu/** : Menu latéral
- **Setting/** : Paramètres

### 4. ViewModels/
Logique métier et état
- `LoginViewModel.swift` : Gestion de l'authentification

### 5. Services/
Communication backend et logique métier
- `CarbureServer.swift` : Service principal d'API REST
- `Backend.swift` : Service alternatif/legacy

### 6. Extensions/
Utilitaires et extensions
- `AppData.swift` : Données de l'application
- `Date.swift` : Extensions pour les dates
- `Logger.swift` : Logging
- `String.swift` : Extensions de chaînes
- `UIColor.swift` : Extensions de couleurs

### 7. Assets.xcassets/
Ressources graphiques
- Icônes de l'application
- Couleurs d'accent
- Images

## Pattern MVVM implémenté

### Models (Données)
```swift
struct Transaction: Codable, Identifiable, Hashable
struct Budget: Codable, Identifiable, Hashable
struct Category: Codable, Identifiable, Hashable
struct Insight: Codable, Identifiable, Hashable
```

Tous les modèles sont :
- **Codable** : Sérialisation/Désérialisation JSON
- **Identifiable** : Utilisation dans les listes SwiftUI
- **Hashable** : Comparaison et utilisation dans les Sets

### Views (Interface)
- SwiftUI déclaratif
- Binding pour la synchronisation des données
- State et StateObject pour la gestion d'état

### ViewModels (Logique)
- ObservableObject pour la réactivité
- @Published pour la notification de changements

## Communication avec le backend

### Architecture réseau

```
┌──────────────┐
│  SwiftUI     │
│  Views       │
└──────┬───────┘
       │ Binding
       ▼
┌──────────────┐      HTTP/REST      ┌──────────────┐
│ CarbureServer├─────────────────────►│   Backend    │
│  (Service)   │◄─────────────────────┤   API        │
└──────────────┘      JSON           └──────────────┘
```

### Endpoints principaux

- `GET /transaction` : Liste des transactions
- `GET /category` : Liste des catégories
- `GET /budget` : Budgets actuels
- `GET /budget/insights` : Insights financiers
- `PUT /transaction/:id/category` : Mise à jour catégorie
- `PUT /transaction/:id/pointed` : Marquer comme pointé
- `PUT /budget/:id` : Mise à jour budget

### Gestion des données

**Cache local** :
- Les données sont stockées dans des dictionnaires statiques
- Indexation par ID pour un accès rapide
- Chargement à la demande avec callbacks

**Pattern utilisé** :
```swift
static func loadTransactions(date: Date, completion: @escaping ([Transaction]) -> Void)
```

## Gestion de l'état

### State Management

1. **@State** : État local des vues
2. **@Binding** : Partage d'état entre vues
3. **@Published** : Notification de changements (ViewModels)
4. **Static variables** : Cache global (CarbureServer)

### Flux de données

```
Backend API
    ↓
CarbureServer (Service)
    ↓
Static Cache (Dictionaries)
    ↓
Completion Handlers
    ↓
View State (@State)
    ↓
UI Update (SwiftUI)
```

## Lifecycle de l'application

1. **Lancement** : `CarbureApp` → `SplashScreenView`
2. **Chargement** : 
   - Chargement des transactions
   - Chargement des budgets
   - Chargement des insights
   - Chargement des catégories
3. **Transition** : `SplashScreenView` → `MainView` (après chargement)
4. **Navigation** : TabView avec 3 onglets principaux

## Patterns et principes

- **DRY** (Don't Repeat Yourself) : Extensions et utilitaires réutilisables
- **Single Responsibility** : Chaque composant a une responsabilité unique
- **Separation of Concerns** : Séparation Models/Views/Services
- **Reactive Programming** : Utilisation de @Published et Combine (via SwiftUI)

## Dépendances externes

### Alamofire
Utilisé pour les requêtes HTTP asynchrones avec un API élégant :
- Validation automatique des codes de statut
- Décodage JSON intégré
- Gestion des erreurs simplifiée

### Configuration de build

- **Minimum iOS Version** : Défini dans le projet Xcode
- **Swift Version** : Swift 5+
- **SwiftUI** : iOS 13+ minimum requis
