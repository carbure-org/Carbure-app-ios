# Fonctionnalités de l'application Carbure

## Vue d'ensemble

Carbure est une application complète de gestion financière personnelle offrant un ensemble de fonctionnalités pour suivre, analyser et optimiser ses finances.

---

## 1. Gestion des Transactions

### 1.1 Visualisation des transactions

**Description** : Affichage de toutes les transactions bancaires pour un mois donné.

**Fonctionnalités** :
- Liste chronologique des transactions
- Affichage du montant avec code couleur (vert/rouge)
- Icône et couleur de la catégorie
- Date formatée en français
- Libellé de la transaction
- Indicateur de transaction pointée

**Interactions** :
- Scroll vertical pour parcourir la liste
- Tap sur une transaction pour voir les détails

### 1.2 Filtrage des transactions

**Description** : Possibilité de filtrer les transactions selon leur statut.

**Filtres disponibles** :
- Toutes les transactions
- Transactions pointées uniquement
- Transactions non pointées uniquement

**Contrôle** : Toggle switch dans le header

### 1.3 Détails d'une transaction

**Informations affichées** :
- Date réelle (format long)
- Type (DÉBIT ou CRÉDIT)
- Libellé complet
- Montant formaté
- Carte bancaire utilisée
- Catégorie actuelle
- Statut pointé

**Actions disponibles** :
- Modifier la catégorie
- Marquer comme pointé/non pointé

### 1.4 Catégorisation des transactions

**Description** : Attribution ou modification de la catégorie d'une transaction.

**Processus** :
1. Ouvrir les détails de la transaction
2. Tap sur la catégorie
3. Sélectionner une nouvelle catégorie dans la liste
4. Validation automatique
5. Mise à jour locale et serveur

**Hiérarchie** :
- Catégories parentes (niveau 1)
- Sous-catégories (niveau 2)
- Héritage de couleur de la catégorie parente

### 1.5 Pointage des transactions

**Description** : Marquer une transaction comme vérifiée/rapprochée.

**Usage** :
- Rapprochement bancaire
- Vérification des transactions
- Suivi des dépenses confirmées

**Méthode** :
- Toggle dans les détails de la transaction
- Mise à jour immédiate
- Synchronisation avec le serveur

---

## 2. Gestion des Budgets

### 2.1 Vue d'ensemble des budgets

**Description** : Tableau de bord affichant tous les budgets du mois en cours.

**Affichage** :
- Liste des budgets par catégorie
- Nom de la catégorie/budget
- Montant alloué
- Montant consommé
- Barre de progression visuelle
- Pourcentage de consommation

**Codes couleur** :
- 🟢 Vert : < 70% consommé (sain)
- 🟠 Orange : 70-90% consommé (attention)
- 🔴 Rouge : > 90% consommé (alerte)

### 2.2 Détails d'un budget

**Informations** :
- Graphique de consommation
- Budget total alloué
- Montant déjà dépensé
- Montant restant disponible
- Liste des transactions associées
- Évolution par rapport au mois précédent

**Visualisation** :
- Graphique en anneau (donut chart)
- Barres de progression
- Indicateurs numériques

### 2.3 Édition des budgets

**Description** : Modification du montant alloué à un budget.

**Processus** :
1. Accéder aux détails du budget
2. Tap sur "Modifier"
3. Saisir le nouveau montant
4. Valider
5. Mise à jour immédiate du calcul de progression

**Validation** :
- Montant > 0
- Format numérique valide
- Confirmation avant enregistrement

### 2.4 Navigation temporelle

**Description** : Consultation des budgets par mois.

**Fonctionnalités** :
- Navigation mois précédent/suivant
- Affichage du nom du mois en cours
- Rechargement automatique des données
- Conservation des filtres

**Contrôles** :
- Flèches de navigation dans le header
- Nom du mois au centre (cliquable pour sélection rapide)

### 2.5 Analyse de la consommation

**Métriques calculées** :
- Progression (consummed / budget)
- Moyenne journalière
- Projection de fin de mois
- Comparaison avec les mois précédents

---

## 3. Insights Financiers

### 3.1 Tableau de bord

**Description** : Affichage d'indicateurs financiers clés.

**Types d'insights** :
- Revenus du mois
- Dépenses totales
- Économies réalisées
- Catégories principales de dépenses
- Comparaisons temporelles
- Tendances

### 3.2 Visualisations

**Formats** :
- Cartes colorées avec montants
- Indicateurs visuels
- Icônes représentatives
- Codes couleur personnalisés

**Organisation** :
- Grille de cartes
- Scroll vertical
- Regroupement par type

### 3.3 Personnalisation

**Description** : Les insights sont calculés côté serveur selon les besoins de l'utilisateur.

**Possibilités** :
- Ajout de nouveaux indicateurs
- Modification des couleurs
- Calculs personnalisés
- Alertes et seuils

---

## 4. Navigation et Interface

### 4.1 Splash Screen

**Fonctionnalités** :
- Affichage du logo
- Nom et version de l'application
- Loader pendant le chargement
- Animation d'apparition
- Message personnalisé

**Chargement** :
- Transactions du mois en cours
- Budgets actifs
- Insights
- Catégories (une seule fois)

**Durée** : Minimum 2.5 secondes pour l'expérience utilisateur

### 4.2 Navigation par onglets

**3 onglets principaux** :

**Transactions** :
- Liste des transactions
- Nombre total affiché dans le label
- Icône : pile de checkmarks

**Budget** :
- Gestion des budgets
- Visualisations
- Icône : jauge

**Insights** :
- Tableau de bord
- Indicateurs
- Icône : baguette magique avec étoiles

### 4.3 Header global

**Éléments** :
1. Menu hamburger (accès aux paramètres)
2. Navigation mensuelle (← [Mois] →)
3. Toggle de filtrage

**Style** :
- Fond rose signature
- Texte blanc
- Icônes SF Symbols

### 4.4 Menu latéral

**Options** :
- Paramètres
- À propos
- Synchronisation
- Déconnexion (prévu)

**Comportement** :
- Slide depuis la gauche
- Overlay semi-transparent
- Fermeture par tap extérieur

---

## 5. Authentification (En développement)

### 5.1 Écran de login

**Champs** :
- Nom d'utilisateur
- Mot de passe (masqué)
- Sélecteur de serveur (Dev/Prod)

**État actuel** : Interface préparée, logique non implémentée

**Prévisions** :
- JWT ou session tokens
- Stockage sécurisé du token (Keychain)
- Auto-login
- Gestion de la déconnexion

---

## 6. Paramètres

### 6.1 Configuration

**Options prévues** :
- Sélection du serveur
- Préférences d'affichage
- Gestion du compte
- À propos de l'application

**État actuel** : Vue créée, fonctionnalités à développer

---

## 7. Synchronisation des données

### 7.1 Chargement initial

**Déclencheur** : Lancement de l'application

**Données chargées** :
1. Catégories (une seule fois)
2. Transactions du mois en cours
3. Budgets du mois en cours
4. Insights du mois en cours

**Affichage** : Splash screen avec loader

### 7.2 Rafraîchissement

**Déclencheurs** :
- Changement de mois
- Pull-to-refresh (prévu)
- Retour au premier plan (prévu)

**Stratégie** :
- Chargement en arrière-plan
- Mise à jour de l'UI via Binding
- Indication visuelle du chargement

### 7.3 Mise à jour en temps réel

**Actions modifiant les données** :
1. Modification de catégorie → API + cache local
2. Pointage de transaction → API + cache local
3. Modification de budget → API + cache local

**Pattern** :
```
Update local → Call API → Success: Keep / Failure: Rollback
```

---

## 8. Gestion des catégories

### 8.1 Visualisation hiérarchique

**Structure** :
- Catégories racines (parent_category = 0)
- Sous-catégories (enfants)

**Affichage** :
- Indentation visuelle
- Couleur héritée du parent
- Icône personnalisée (SF Symbols)

### 8.2 Sélection de catégorie

**Usage** :
- Modification de transaction
- Filtrage (prévu)
- Organisation

**Interface** :
- Liste avec sections
- Recherche (prévue)
- Favoris (prévu)

---

## 9. Fonctionnalités futures (prévues)

### 9.1 Non implémentées

- **Authentification complète** : Login/logout fonctionnel
- **Pull-to-refresh** : Rafraîchissement manuel
- **Recherche** : Recherche dans les transactions
- **Filtres avancés** : Par catégorie, montant, période
- **Export** : Export CSV/PDF
- **Notifications** : Alertes de budget
- **Widgets** : Widget iOS pour dashboard
- **Mode sombre** : Support du dark mode
- **Graphiques avancés** : Charts et tendances
- **Gestion multi-comptes** : Plusieurs comptes bancaires
- **Récurrence** : Transactions récurrentes
- **Prévisions** : Prévisions de budget
- **Statistiques** : Analyses approfondies

### 9.2 Améliorations possibles

- **Offline mode** : Fonctionnement hors ligne complet
- **Synchronisation** : Sync bidirectionnelle
- **Backup** : Sauvegarde locale
- **Import** : Import de fichiers bancaires
- **Tags** : Tags personnalisés
- **Notes** : Notes sur les transactions
- **Pièces jointes** : Scan de reçus
- **Partage** : Partage avec conjoint/famille

---

## 10. Workflows utilisateur

### 10.1 Consultation mensuelle

1. Lancer l'application
2. Attendre le chargement (splash screen)
3. Consulter les transactions du mois
4. Naviguer vers les budgets
5. Vérifier la consommation
6. Consulter les insights

### 10.2 Pointage des transactions

1. Ouvrir l'onglet Transactions
2. Désactiver le filtre (voir toutes)
3. Parcourir la liste
4. Tap sur une transaction
5. Vérifier les détails
6. Activer le toggle "Pointé"
7. Retour à la liste
8. Répéter pour les autres transactions

### 10.3 Correction de catégorie

1. Identifier une transaction mal catégorisée
2. Tap sur la transaction
3. Tap sur la catégorie actuelle
4. Sélectionner la bonne catégorie
5. Validation automatique
6. Vérifier la mise à jour du budget associé

### 10.4 Ajustement de budget

1. Onglet Budget
2. Identifier un budget à ajuster
3. Tap sur le budget
4. Tap sur "Modifier"
5. Saisir le nouveau montant
6. Valider
7. Vérifier la nouvelle progression

### 10.5 Navigation temporelle

1. Utiliser les flèches du header
2. ← pour le mois précédent
3. → pour le mois suivant
4. Observer le rechargement automatique
5. Les filtres sont conservés

---

## 11. Performances et optimisations

### 11.1 Cache

- Cache local des données chargées
- Accès O(1) par ID via dictionnaires
- Pas de rechargement si données déjà en cache

### 11.2 Chargement

- Chargement asynchrone
- Interface réactive (pas de blocage)
- Indicateurs de progression

### 11.3 Rendu

- SwiftUI optimise automatiquement le rendu
- Utilisation d'Identifiable pour les listes
- Lazy loading des vues non visibles

---

## 12. Limitations actuelles

### 12.1 Techniques

- Pas de mode offline complet
- Pas de gestion d'erreur réseau avancée
- Cache non persistant (perdu à la fermeture)
- Pas de retry automatique en cas d'échec

### 12.2 Fonctionnelles

- Authentification non implémentée
- Un seul compte supporté
- Pas de recherche
- Pas de filtres avancés
- Pas d'export de données
- Pas de notifications

### 12.3 UX

- Pas de feedback détaillé sur les erreurs
- Pas de mode hors ligne graceful
- Pas de synchronisation en arrière-plan
- Splash screen fixe (2.5s minimum)

---

## 13. Sécurité et confidentialité

### 13.1 Données

- Communication HTTPS en production
- Pas de stockage local permanent (actuellement)
- Données sensibles uniquement en mémoire

### 13.2 Authentification

- Infrastructure prévue mais non activée
- Préparation pour JWT ou tokens
- Stockage sécurisé prévu (Keychain)

### 13.3 Bonnes pratiques

- Pas de logs des données sensibles
- Validation des entrées utilisateur
- Gestion des erreurs sans exposer d'infos sensibles
