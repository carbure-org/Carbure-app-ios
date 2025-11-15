# GitHub Copilot Instructions - Projet Carbure

## 🚫 NE JAMAIS PRODUIRE DE FICHIERS MARKDOWN AUTOMATIQUEMENT

### Comportement OBLIGATOIRE :

1. ❌ **NE PAS** proposer de mettre à jour la documentation
2. ❌ **NE PAS** modifier les fichiers dans `/carbure/Spec/`
3. ❌ **NE PAS** créer de nouveaux fichiers de documentation
4. ❌ **NE PAS** suggérer d'ajouter des sections à la documentation
5. ✅ **SE CONCENTRER** uniquement sur le code demandé

### Exception UNIQUE :

✅ L'utilisateur demande **EXPLICITEMENT** : "Mets à jour la documentation"  
❌ Toute autre situation : **NE PAS TOUCHER À LA DOCUMENTATION**

## 🎯 Objectif Global

Ce projet est une application iOS SwiftUI de gestion financière personnelle.

---

## 📋 Instructions Obligatoires

### 1. 🚫 Documentation : NE PAS Mettre à Jour Automatiquement

**RÈGLE STRICTE :** Ne jamais proposer ou effectuer de mise à jour automatique de la documentation.

#### ✅ Quand la documentation DOIT être mise à jour (MANUELLEMENT par l'utilisateur) :

- Nouvelle fonctionnalité majeure → `06-features.md`
- Changement architectural → `02-architecture.md`
- Nouveau modèle de données → `03-data-models.md`
- Modification API/Service → `04-api-services.md`
- Nouvelle vue principale → `05-ui-views.md`
- Refactoring majeur → `07-code-improvements.md`

#### ❌ NE PAS documenter (changements mineurs) :

- Refactoring mineur (renommage)
- Correction de typo
- Changement de style/formatting
- Ajustement de layout
- Correction de bug simple

**Exception :** Si l'utilisateur demande **explicitement** une mise à jour de documentation, alors tu peux le faire. Sinon, ne propose PAS de mettre à jour la documentation.

---

### 2. 🏗️ Standards de Code SwiftUI

#### Architecture MVVM Stricte

```swift
// ✅ TOUJOURS organiser ainsi
// MARK: - Properties
// MARK: - Constants (enum Layout, Typography, Strings)
// MARK: - Computed Properties
// MARK: - Initialization (si nécessaire)
// MARK: - Body
// MARK: - View Components (sous-vues privées)
// MARK: - Actions (méthodes privées)
// MARK: - Preview
```

#### Règles de Qualité (Non Négociables)

1. **❌ JAMAIS de magic numbers**
   ```swift
   // ❌ INTERDIT
   .padding(10)
   
   // ✅ OBLIGATOIRE
   private enum Layout {
       static let standardPadding: CGFloat = 10
   }
   .padding(Layout.standardPadding)
   ```

2. **✅ TOUJOURS des computed properties pour la logique**
   ```swift
   // ❌ INTERDIT dans body
   var body: some View {
       let category = getCategory()
   }
   
   // ✅ OBLIGATOIRE
   private var category: Category {
       CarbureServer.getCategory(categoryId: budget.id)
   }
   ```

3. **✅ TOUJOURS décomposer en sous-vues si body > 15 lignes**
   ```swift
   var body: some View {
       VStack {
           headerView
           contentView
           footerView
       }
   }
   ```

4. **✅ TOUJOURS ajouter l'accessibilité**
   ```swift
   .accessibilityLabel("Description")
   .accessibilityHint("Action attendue")
   ```

5. **✅ TOUJOURS des previews fonctionnels**
   ```swift
   #Preview {
       @Previewable @State var data = mockData
       MyView(data: $data)
   }
   ```

6. **✅ TOUJOURS @Binding pour les états partagés**
   ```swift
   // ❌ INTERDIT si la vue modifie
   @State var budget: Budget
   
   // ✅ OBLIGATOIRE
   @Binding var budget: Budget
   ```

---

### 3. 📝 Convention de Nommage

#### Fichiers
- **Views** : `{Feature}{Type}View.swift` (ex: `BudgetDetailView.swift`)
- **Models** : `{Entity}.swift` (ex: `Transaction.swift`)
- **ViewModels** : `{Feature}ViewModel.swift` (ex: `LoginViewModel.swift`)
- **Services** : `{Service}.swift` (ex: `CarbureServer.swift`)

#### Variables & Fonctions
```swift
// Computed properties : nom descriptif
private var isValidInput: Bool { ... }
private var formattedAmount: String { ... }

// Sous-vues : suffixe "View"
private var headerView: some View { ... }
private var contentView: some View { ... }

// Actions : verbe à l'infinitif
private func applyChanges() { ... }
private func dismissModal() { ... }
```

---

### 4. 🎨 Design System

#### Couleurs (utiliser les catégories existantes)
```swift
Color(uiColor: category.getColor())  // Couleurs dynamiques
Color.primary, .secondary             // Système
```

#### Typographie
```swift
private enum Typography {
    static let title = Font.largeTitle.bold()
    static let headline = Font.headline
    static let body = Font.body
    static let caption = Font.caption
}
```

#### Spacing & Layout
```swift
private enum Layout {
    static let spacing: CGFloat = 8
    static let padding: CGFloat = 16
    static let cornerRadius: CGFloat = 12
}
```

---

## ⚠️ Règles Strictes

### ❌ JAMAIS

1. **Mettre à jour automatiquement la documentation** (sauf demande explicite)
2. Laisser des magic numbers
3. Mettre de la logique métier dans la Vue (utiliser un ViewModel)
4. Appeler directement CarbureDataManager depuis une Vue complexe (utiliser un ViewModel)
5. Ignorer l'accessibilité
6. Utiliser `@State` pour des données passées en paramètre
7. Créer des vues > 100 lignes sans décomposition
8. Utiliser CarbureServer (deprecated, utiliser CarbureDataManager)

### ✅ TOUJOURS

1. **Créer un ViewModel pour toute vue avec logique métier**
2. Utiliser des enums pour les constantes
3. Créer des computed properties pour la logique simple
4. Ajouter `.accessibilityLabel()` et `.accessibilityHint()`
5. Utiliser `@Binding` pour les données partagées
6. Décomposer en sous-vues si nécessaire
7. **@StateObject pour injecter le ViewModel**
8. **@Published dans le ViewModel pour les états observables**

---

