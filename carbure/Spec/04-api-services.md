# API et Services

## Vue d'ensemble

L'application Carbure communique avec un backend REST API via le service `CarbureServer`. Toutes les communications utilisent le protocole HTTP/HTTPS avec des échanges au format JSON.

## Configuration du serveur

### URLs

```swift
// URL de développement
private static let baseUrl = "http://192.168.2.2:3002/"

// URL de production (Backend alternatif)
static let baseUrl = "https://ludovic.toinel.com/carbure/"
```

### Environnements

- **Développement** : Serveur local sur le réseau (192.168.2.2:3002)
- **Production** : Serveur hébergé (ludovic.toinel.com)

---

## Service CarbureServer

### Architecture du service

```swift
struct CarbureServer {
    // Cache local
    private static var categories: [Int: Category]
    private static var budgets: [Int: Budget]
    private static var transactions: [Int: Transaction]
    private static var insights: [Int: Insight]
}
```

### Pattern de communication

Toutes les méthodes utilisent des **callbacks** pour la gestion asynchrone :

```swift
static func loadTransactions(
    date: Date = Date(), 
    completion: @escaping ([Transaction]) -> Void
)
```

---

## Endpoints API

### 1. Transactions

#### GET /transaction
Récupère la liste des transactions pour un mois donné.

**Paramètres** :
- `month` (Int) : Numéro du mois (1-12)
- `year` (Int) : Année

**Réponse** : Array de Transaction

**Méthode Swift** :
```swift
static func loadTransactions(
    date: Date = Date(), 
    completion: @escaping ([Transaction]) -> Void
)
```

**Exemple d'utilisation** :
```swift
CarbureServer.loadTransactions(date: Date()) { transactions in
    // Utiliser les transactions
}
```

#### PUT /transaction/:id/category
Met à jour la catégorie d'une transaction.

**Paramètres** :
- `id` (Int) : ID de la transaction
- `category` (Int) : Nouvel ID de catégorie

**Méthode Swift** :
```swift
static func updateTransactionCategory(
    transactionId: Int,
    categoryId: Int,
    completion: @escaping (Bool) -> Void
)
```

#### PUT /transaction/:id/pointed
Marque une transaction comme pointée.

**Paramètres** :
- `id` (Int) : ID de la transaction

**Méthode Swift** :
```swift
static func updateTransactionPointed(
    transactionId: Int,
    completion: @escaping (Bool) -> Void
)
```

---

### 2. Catégories

#### GET /category
Récupère la liste de toutes les catégories.

**Réponse** : Array de Category

**Méthode Swift** :
```swift
static func loadCategories(
    completion: @escaping ([Category]) -> Void
)
```

**Exemple d'utilisation** :
```swift
CarbureServer.loadCategories { categories in
    // Utiliser les catégories
}
```

---

### 3. Budgets

#### GET /budget
Récupère les budgets pour un mois donné.

**Paramètres** :
- `month` (Int) : Numéro du mois (1-12)
- `year` (Int) : Année

**Réponse** : Array de Budget

**Méthode Swift** :
```swift
static func loadBudgets(
    date: Date = Date(), 
    completion: @escaping ([Budget]) -> Void
)
```

#### PUT /budget/:id
Met à jour un budget.

**Paramètres** :
- `id` (Int) : ID du budget
- `budget` (Double) : Nouveau montant du budget

**Méthode Swift** :
```swift
static func updateBudget(
    budgetId: Int,
    amount: Double,
    completion: @escaping (Bool) -> Void
)
```

---

### 4. Insights

#### GET /budget/insights
Récupère les insights financiers pour un mois donné.

**Paramètres** :
- `month` (Int) : Numéro du mois (1-12)
- `year` (Int) : Année

**Réponse** : Array de Insight

**Méthode Swift** :
```swift
static func loadInsights(
    date: Date = Date(),
    completion: @escaping ([Insight]) -> Void
)
```

---

## Gestion du cache

### Stratégie de cache

Les données sont mises en cache localement dans des dictionnaires statiques pour améliorer les performances :

```swift
private static var categories: [Int: Category] = [Int: Category]()
private static var budgets: [Int: Budget] = [Int: Budget]()
private static var transactions: [Int: Transaction] = [Int: Transaction]()
private static var insights: [Int: Insight] = [Int: Insight]()
```

### Avantages
- Accès rapide par ID (O(1))
- Réduction des appels réseau
- Disponibilité offline des données chargées

### Méthodes d'accès au cache

```swift
static func getTransactions() -> [Transaction]
static func getCategories() -> [Category]
static func getBudgets() -> [Budget]
static func getInsights() -> [Insight]
static func getCategory(categoryId: Int) -> Category?
static func getTransaction(transactionId: Int) -> Transaction?
```

---

## Gestion des erreurs

### Validation des réponses

Alamofire valide automatiquement les codes de statut HTTP :

```swift
.validate(statusCode: 200 ..< 299)
```

### Logging des erreurs

Les erreurs sont loggées via le système de logging unifié, dans trois catégories
(`Shared/Extensions/Logger.swift`) :

```swift
Logger.network.error("\(endpoint) failed: \(error.localizedDescription)")  // requêtes, session
Logger.data.error("Failed to load the \(dataset): ...")                      // CarbureDataManager
Logger.app.error("Bank sync failed: ...")                                    // cycle de vie, réglages, login, synchro
```

### Gestion des cas d'erreur

1. Un refus du serveur devient une `ServerError` (statut, message et code de l'API),
   une réponse illisible une `NetworkError.unexpectedResponse`, une tâche annulée une
   `CancellationError`.
2. Les chargements et écritures de `CarbureDataManager` propagent l'erreur (`throws`) ;
   un chargement annulé ne modifie rien.
3. Chaque ViewModel garde l'erreur de ses propres chargements ; les données déjà
   affichées restent visibles.
4. Une écriture refusée est montrée à l'utilisateur et l'écran reste ouvert ;
   un refus `403 read_only` passe l'app en lecture seule.

---

## Parsing JSON

### Décodage automatique

Alamofire décode automatiquement le JSON en structures Swift :

```swift
.responseDecodable(of: Transactions.self) { response in
    switch response.result {
        case .success(let transactionArray):
            // Traiter les transactions
        case .failure(let error):
            // Gérer l'erreur
    }
}
```

### Type aliases

```swift
private typealias Transactions = [Transaction]
private typealias Categories = [Category]
private typealias Budgets = [Budget]
private typealias Insights = [Insight]
```

---

## Conversion en dictionnaire

Transformation des arrays en dictionnaires pour un accès rapide :

```swift
transactions = transactionArray.reduce(into: [Int: Transaction]()) {
    $0[$1.id] = $1
}
```

**Complexité** :
- Array lookup : O(n)
- Dictionary lookup : O(1)

---

## Paramètres de requête

### Construction des paramètres

Utilisation du type `Parameters` d'Alamofire :

```swift
let dateComponents = Calendar.current.dateComponents([.month, .year], from: date)

let params: Parameters = [
    "month": dateComponents.month!,
    "year": dateComponents.year!
]
```

### Encodage

```swift
encoding: URLEncoding(destination: .queryString)
```

Produit des URLs comme : `/transaction?month=10&year=2023`

---

## Exemples de flux complets

### Chargement des transactions

```swift
// 1. Appel du service
CarbureServer.loadTransactions(date: currentDate) { transactions in
    // 2. Mise à jour de l'état de la vue
    self.transactions = transactions
    
    // 3. SwiftUI rafraîchit automatiquement l'UI
}
```

### Mise à jour d'une transaction

```swift
// 1. Optimistic update (local)
transaction.setCategory(newCategoryId)

// 2. Appel API
CarbureServer.updateTransactionCategory(
    transactionId: transaction.id,
    categoryId: newCategoryId
) { success in
    if success {
        // 3. Confirmation
        print("Category updated")
    } else {
        // 4. Rollback si échec
        transaction.setCategory(oldCategoryId)
    }
}
```

---

## Backend alternatif (Legacy)

### Backend.swift

Un second fichier de service existe (`Backend.swift`) avec une architecture différente :

```swift
struct CarbureServer {
    static let baseUrl = "https://ludovic.toinel.com/carbure/"
    
    static func loadPendingTransactions() async
    static func loadCategories() async
    static func loadCurrentBudget() async
}
```

**Différences** :
- Utilise `async/await` au lieu de callbacks
- URL de production différente
- API endpoint différente (`api.php?resource=...`)

**État** : Legacy, non utilisé dans la version actuelle

---

## Sécurité

### HTTPS
- Production utilise HTTPS
- Développement utilise HTTP (réseau local)

### Authentification
- LoginViewModel prépare l'infrastructure d'authentification
- Non implémenté dans la version actuelle
- Champs : username, password, server

### Configuration réseau iOS

Pour le développement en HTTP, l'App Transport Security (ATS) doit autoriser les connexions non-sécurisées dans `Info.plist`.

---

## Performance

### Optimisations

1. **Cache local** : Évite les appels réseau répétés
2. **Dictionnaires** : Accès O(1) par ID
3. **Alamofire** : Pool de connexions HTTP réutilisables
4. **Async callbacks** : Interface utilisateur réactive

### Bonnes pratiques

- Charger les données au démarrage (SplashScreen)
- Utiliser le cache pour les lectures fréquentes
- Minimiser les appels API
- Batch updates si possible

---

## Testing

### Endpoints testables

Chaque endpoint peut être testé indépendamment avec :
- Postman / Insomnia
- curl
- Tests unitaires Swift

### Exemple curl

```bash
# Récupérer les transactions
curl "http://192.168.2.2:3002/transaction?month=10&year=2023"

# Récupérer les catégories
curl "http://192.168.2.2:3002/category"
```
