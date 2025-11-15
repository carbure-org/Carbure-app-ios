# Interface utilisateur - Views

## Architecture des vues

L'application utilise SwiftUI avec une architecture basée sur des composants réutilisables et une navigation par TabView.

---

## Point d'entrée

### CarbureApp.swift

Point d'entrée principal de l'application SwiftUI.

```swift
@main
struct CarbureApp: App {
    var body: some Scene {
        WindowGroup {
            SplashScreenView()
        }
    }
}
```

---

## SplashScreenView

Écran de démarrage avec chargement initial des données.

### Fonctionnalités

- Affiche l'icône de l'application
- Affiche le nom et la version
- Animation de démarrage
- Loader circulaire
- Chargement asynchrone des données :
  - Transactions
  - Budgets
  - Insights
  - Catégories

### État

```swift
@State private var loaded: Int = 0
@State private var size = 0.8
@State private var opacity = 0.5
@State private var transactions: [Transaction] = Array()
@State private var budgets: [Budget] = Array()
@State private var insights: [Insight] = Array()
```

### Transition

Après `loaded >= 5`, transition vers `MainView` avec les données chargées.

### Design

- Fond rose (`Color.pink`)
- Texte blanc
- Animation d'échelle et d'opacité
- Message personnalisé : "Made with 💖 by Ludo & Sterenn"

---

## MainView

Vue principale de l'application avec navigation par onglets.

### Structure

```
┌─────────────────────────────────────┐
│  Header (Menu + Navigation + Filter)│
├─────────────────────────────────────┤
│                                     │
│         TabView (3 onglets)         │
│                                     │
│  • Transactions                     │
│  • Budget                           │
│  • Insights                         │
│                                     │
└─────────────────────────────────────┘
```

### Header

**Éléments** :
1. **Menu** : Bouton hamburger (3 lignes horizontales)
2. **Navigation mois** :
   - Flèche gauche (mois précédent)
   - Nom du mois actuel
   - Flèche droite (mois suivant)
3. **Filtre** : Toggle pour filtrer les transactions pointées

**Style** :
- Fond rose
- Texte blanc
- Icônes SF Symbols

### TabView

**Onglet 1 - Transactions** :
- Vue : `TransactionView`
- Icône : `checkmark.rectangle.stack`
- Label : "[Nombre] Transactions"

**Onglet 2 - Budget** :
- Vue : `BudgetListView`
- Icône : `gauge.open.with.lines.needle.33percent`
- Label : "Budget"

**Onglet 3 - Insights** :
- Vue : `InsightView`
- Icône : `wand.and.stars`
- Label : "Insights"

### État partagé

```swift
@Binding var transactions: [Transaction]
@Binding var budgets: [Budget]
@Binding var insights: [Insight]
@State var pointedFilter: Bool
@State var date = Date()
```

---

## Vues Transaction

### TransactionView

Conteneur principal pour l'affichage des transactions.

**Fonctionnalités** :
- Liste des transactions
- Filtrage par statut pointé
- Accès aux détails

### TransactionListView

Liste scrollable des transactions.

**Composants** :
- Utilise `ForEach` pour itérer sur les transactions
- Affiche `TransactionRowView` pour chaque transaction
- Gestion du filtrage

### TransactionRowView

Ligne individuelle d'une transaction.

**Affichage** :
- Date formatée
- Libellé
- Montant avec couleur (rouge/vert)
- Icône de catégorie
- Indicateur de statut pointé

**Interactions** :
- Tap pour voir les détails
- Swipe actions possibles

### TransactionDetailView

Vue détaillée d'une transaction.

**Informations affichées** :
- Date complète
- Type (DEBIT/CREDIT)
- Libellé
- Montant
- Carte utilisée
- Catégorie (avec possibilité de modification)
- Statut pointé (avec possibilité de basculer)

**Actions** :
- Modifier la catégorie
- Marquer comme pointé/non pointé
- Fermer

---

## Vues Budget

### BudgetListView

Liste des budgets avec navigation par mois.

**Fonctionnalités** :
- Affichage de tous les budgets du mois
- Navigation mensuelle
- Filtrage optionnel
- Accès aux détails de chaque budget

**Composants** :
- Liste des `BudgetRowView`

### BudgetRowView

Ligne individuelle d'un budget.

**Affichage** :
- Nom du budget
- Montant alloué
- Montant consommé
- Barre de progression colorée
- Pourcentage

**Couleurs de progression** :
- Vert : < 70%
- Orange : 70-90%
- Rouge : > 90%

**Interactions** :
- Tap pour voir les détails

### BudgetDetailView

Vue détaillée d'un budget.

**Affichage** :
- Graphique de consommation (`BudgetGraphView`)
- Détails du budget
- Liste des transactions associées
- Statistiques

**Actions** :
- Modifier le budget
- Voir les transactions de la catégorie

### BudgetEditView

Formulaire d'édition d'un budget.

**Champs** :
- Nom (lecture seule)
- Montant du budget (éditable)

**Actions** :
- Enregistrer
- Annuler

**Validation** :
- Montant > 0
- Format numérique

### BudgetGraphView

Graphique visuel de la consommation du budget.

**Type** : Graphique en anneau ou barre

**Données** :
- Budget total
- Montant consommé
- Reste disponible

**Couleurs** : Selon le niveau de consommation

---

## Vues Insight

### InsightView

Tableau de bord des insights financiers.

**Affichage** :
- Cartes d'insights
- Indicateurs colorés
- Montants formatés

**Types d'insights** :
- Revenus du mois
- Dépenses totales
- Économies
- Top catégories
- Évolutions

**Design** :
- Grille ou liste de cartes
- Couleurs personnalisées par insight
- Icônes représentatives

---

## Vues Category

### CategoryListView

Liste des catégories disponibles.

**Fonctionnalités** :
- Affichage hiérarchique (racines et enfants)
- Icônes SF Symbols
- Couleurs personnalisées
- Sélection de catégorie

**Usage** :
- Modification de catégorie d'une transaction
- Consultation de la hiérarchie

**Structure** :
```
📁 Alimentation (parent)
  └─ 🛒 Courses
  └─ 🍽️ Restaurants
📁 Transport (parent)
  └─ ⛽ Essence
  └─ 🚇 Transport public
```

---

## Vues Menu et Settings

### SideMenuView

Menu latéral de navigation.

**Options possibles** :
- Paramètres
- À propos
- Synchronisation
- Déconnexion

**Design** :
- Drawer qui slide depuis la gauche
- Liste d'options avec icônes
- Fond avec dégradé ou couleur

### SettingView

Écran de paramètres de l'application.

**Sections possibles** :
- Compte
- Préférences d'affichage
- Synchronisation
- À propos de l'app
- Version

---

## Vues Login

### LoginView

Écran d'authentification.

**Champs** :
- Username (TextField)
- Password (SecureField)
- Sélection du serveur (Picker)

**Actions** :
- Bouton Login
- Lien "Mot de passe oublié" (optionnel)

**ViewModel** : `LoginViewModel`

**État** :
```swift
@Published var username: String = ""
@Published var password: String = ""
@Published var server: String = "Production"
```

**Note** : Fonctionnalité en développement, méthode `login()` non implémentée.

---

## Composants réutilisables

### Patterns SwiftUI utilisés

**Binding** :
```swift
@Binding var transactions: [Transaction]
```

**State** :
```swift
@State var pointedFilter: Bool
@State var date = Date()
```

**ObservedObject** :
```swift
@ObservedObject var viewModel: LoginViewModel
```

### Navigation

**NavigationView** : Pour la navigation en pile

**TabView** : Pour la navigation par onglets

**Sheet** : Pour les modales

**NavigationLink** : Pour la navigation entre vues

---

## Design System

### Couleurs principales

- **Rose** : Couleur d'accent principale (`Color.pink`)
- **Blanc** : Texte sur fond rose
- **Vert** : Crédits, budgets sains
- **Rouge** : Débits, budgets dépassés
- **Orange** : Avertissements, filtres actifs
- **Gris** : Texte secondaire

### Typographie

- **Futura Bold** : Titres (35pt)
- **Futura Medium** : Sous-titres (18pt)
- **Futura Medium Italic** : Informations secondaires (12pt)
- **Helvetica Neue** : Texte courant (20pt)

### Icônes

- **SF Symbols** : Système d'icônes natif d'Apple
- Exemples : `cart.fill`, `gauge.open.with.lines.needle.33percent`, `checkmark.rectangle.stack`

### Espacements

- Padding standard : 20pt (header)
- Padding réduit : 5pt (boutons)
- Padding moyen : 10pt (texte)
- Padding large : 40pt (loader)

---

## Animations

### SplashScreen
```swift
withAnimation(.easeIn(duration: 1.2)) {
    self.size = 0.9
    self.opacity = 1.00
}
```

### Transitions
- Transition automatique après chargement des données
- Délai de 2.5 secondes minimum pour l'expérience utilisateur

### Loader
- `ProgressView` circulaire
- Teinte blanche
- Scale 1.4x

---

## Accessibilité

### Labels
Tous les éléments interactifs ont des labels appropriés.

### Tailles dynamiques
Utilisation de `Font.custom()` permettant l'adaptation aux préférences de taille de texte.

### Contraste
- Texte blanc sur fond rose : bon contraste
- Respect des guidelines WCAG

---

## Responsive Design

### Adaptabilité
- SwiftUI s'adapte automatiquement aux différentes tailles d'écran
- Support iPhone et iPad
- Orientation portrait et paysage

### Safe Area
Respect des zones sécurisées pour l'encoche et les bords arrondis.

---

## Performance des vues

### Optimisations SwiftUI

1. **Identifiable** : Optimisation du rendu des listes
2. **@State minimal** : État limité au nécessaire
3. **Lazy loading** : Les vues ne sont rendues que lorsque nécessaires
4. **Reusabilité** : Composants réutilisables pour éviter la duplication

### Bonnes pratiques

- Éviter les calculs lourds dans le body
- Utiliser des computed properties
- Déléguer la logique aux ViewModels
- Minimiser les re-rendus inutiles
