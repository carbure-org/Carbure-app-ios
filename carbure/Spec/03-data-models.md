# Modèles de données

## Transaction

Structure représentant une transaction bancaire.

### Propriétés

```swift
struct Transaction: Codable, Identifiable, Hashable {
    let id: Int                 // Identifiant unique
    let date: String            // Date de la transaction
    let rdate: String           // Date réelle de la transaction
    let type: Int               // Type de transaction
    let label: String           // Libellé de la transaction
    var category: Int           // ID de la catégorie
    let amount: Double          // Montant (négatif pour débit, positif pour crédit)
    let card: String            // Carte bancaire utilisée
    var pointed: Int            // Statut pointé (0 ou 1)
}
```

### Méthodes principales

#### getRealDateFormatted() -> String
Retourne la date réelle formatée en français (format long).

**Exemple** : "28 octobre 2023"

#### getRealDate() -> Date
Retourne la date réelle sous forme d'objet Date.

**Format** : "yyyy-MM-dd"

#### getType() -> String
Retourne le type de transaction basé sur le montant.

**Retour** :
- `"DEBIT"` si amount <= 0
- `"CREDIT"` si amount > 0

#### isPointed() -> Bool
Vérifie si la transaction a été pointée.

**Retour** : `true` si pointed == 1

#### setPointed()
Marque la transaction comme pointée (pointed = 1).

#### setCategory(categoryId: Int)
Change l'ID de la catégorie de la transaction.

#### getColor() -> UIColor
Retourne la couleur de la transaction selon son type.

**Retour** :
- `UIColor.darkGray` pour les débits
- `UIColor.systemGreen` pour les crédits

#### getAmount() -> String
Retourne le montant formaté avec 2 décimales et le symbole €.

**Exemple** : "-45.50€"

---

## Budget

Structure représentant un budget par catégorie.

### Propriétés

```swift
struct Budget: Codable, Identifiable, Hashable {
    let id: Int                 // Identifiant unique
    let name: String            // Nom du budget
    var budget: Double          // Montant du budget alloué
    let consummed: Double       // Montant consommé
    let progress: Double        // Pourcentage de progression (0-1)
}
```

### Utilisation

Le budget permet de suivre la consommation d'un montant alloué pour une catégorie spécifique. Le champ `progress` indique le taux de consommation (0.0 = 0%, 1.0 = 100%).

---

## Category

Structure représentant une catégorie de transactions.

### Propriétés

```swift
struct Category: Codable, Identifiable, Hashable {
    let id: Int                 // Identifiant unique
    let name: String            // Nom de la catégorie
    let parent_category: Int    // ID de la catégorie parente (0 si racine)
    let type: String            // Type de catégorie
    let icon: String            // Nom de l'icône SF Symbol
    let color: String           // Couleur (nom ou code)
}
```

### Hiérarchie

Les catégories peuvent être organisées de manière hiérarchique :
- **Catégorie racine** : `parent_category == 0`
- **Sous-catégorie** : `parent_category != 0`

### Méthodes principales

#### getIcon() -> String
Retourne l'icône de la catégorie ou "star" par défaut.

**Retour** : Nom d'un SF Symbol

#### isRoot() -> Bool
Vérifie si la catégorie est une catégorie racine.

**Retour** : `true` si parent_category == 0

#### hasChildren(categories: [Category]) -> Bool
Vérifie si la catégorie a des sous-catégories.

**Paramètres** :
- `categories` : Liste de toutes les catégories

**Retour** : `true` si au moins une catégorie a cette catégorie comme parent

#### getColor() -> UIColor
Retourne la couleur de la catégorie.

**Logique** :
- Si c'est une sous-catégorie, utilise la couleur de la catégorie parente
- Sinon, utilise sa propre couleur

**Retour** : UIColor personnalisée

---

## Insight

Structure représentant un indicateur ou insight financier.

### Propriétés

```swift
struct Insight: Codable, Identifiable, Hashable {
    let id: Int                 // Identifiant unique
    let name: String            // Nom de l'insight
    let amount: Double          // Montant ou valeur
    let color: String           // Couleur d'affichage
}
```

### Utilisation

Les insights permettent d'afficher des indicateurs financiers personnalisés :
- Revenus du mois
- Dépenses totales
- Économies
- Catégories principales
- Etc.

---

## Protocoles conformés

Tous les modèles implémentent :

### Codable
Permet l'encodage/décodage JSON automatique pour la communication avec le backend.

```swift
// Désérialisation depuis JSON
let transaction = try JSONDecoder().decode(Transaction.self, from: data)

// Sérialisation vers JSON
let data = try JSONEncoder().encode(transaction)
```

### Identifiable
Permet l'utilisation dans les listes SwiftUI avec identification automatique par `id`.

```swift
ForEach(transactions) { transaction in
    TransactionRow(transaction: transaction)
}
```

### Hashable
Permet :
- La comparaison entre instances
- L'utilisation dans des Sets
- L'utilisation comme clé de dictionnaire

---

## Relations entre modèles

```
Category
    ↓ (1-N)
Transaction
    ↓ (N-1)
Budget (agrégation par catégorie)

Transaction → Category (via category: Int)
Budget → Category (via name et agrégation)
Insight → (Calculs sur Transaction et Budget)
```

### Transaction → Category
Une transaction appartient à une catégorie via `transaction.category`

### Budget → Category
Un budget correspond généralement à une catégorie (identifié par le nom)

### Insight
Les insights sont calculés à partir des transactions et budgets sur le backend

---

## Formats de données

### Dates
- **Format stockage** : "yyyy-MM-dd" (String)
- **Format affichage** : Format long localisé en français

### Montants
- **Type** : Double
- **Convention** : Négatif pour débit, positif pour crédit
- **Affichage** : 2 décimales + symbole €

### Couleurs
- **Type** : String (nom de couleur personnalisé)
- **Conversion** : Via `UIColor.getCustomColor(color: String)`

### Icônes
- **Type** : String (nom SF Symbol)
- **Défaut** : "star"

---

## Validation des données

### Contraintes

**Transaction** :
- `id` doit être unique
- `amount` peut être négatif ou positif
- `pointed` : 0 ou 1
- `category` : doit correspondre à un ID de catégorie existant

**Budget** :
- `budget` >= 0
- `consummed` >= 0
- `progress` entre 0.0 et 1.0 (ou plus si dépassement)

**Category** :
- `id` doit être unique
- `parent_category` : 0 pour racine, sinon ID valide
- Pas de cycle dans la hiérarchie

**Insight** :
- `id` doit être unique
- `amount` peut être négatif ou positif selon le type d'insight

---

## Exemples de données

### Transaction
```json
{
  "id": 1,
  "date": "2023-10-28",
  "rdate": "2023-10-28",
  "type": 1,
  "label": "Courses Supermarché",
  "category": 5,
  "amount": -45.50,
  "card": "Visa 1234",
  "pointed": 0
}
```

### Budget
```json
{
  "id": 1,
  "name": "Alimentation",
  "budget": 400.00,
  "consummed": 245.80,
  "progress": 0.6145
}
```

### Category
```json
{
  "id": 5,
  "name": "Courses",
  "parent_category": 1,
  "type": "expense",
  "icon": "cart.fill",
  "color": "green"
}
```

### Insight
```json
{
  "id": 1,
  "name": "Dépenses du mois",
  "amount": 1250.75,
  "color": "red"
}
```
