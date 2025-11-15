# Vue d'ensemble du projet Carbure

## Description

Carbure est une application mobile iOS de gestion de finances personnelles. Elle permet aux utilisateurs de suivre leurs transactions, gérer leurs budgets et obtenir des insights sur leurs dépenses.

## Objectifs

L'application vise à :
- Offrir une vue claire et intuitive des transactions financières
- Permettre la gestion de budgets par catégorie
- Fournir des insights et analyses sur les dépenses
- Faciliter le suivi et la catégorisation des transactions

## Technologies utilisées

### Plateforme
- **iOS** - Application native pour iPhone/iPad
- **SwiftUI** - Framework UI déclaratif d'Apple
- **Swift** - Langage de programmation

### Dépendances principales
- **Alamofire** - Librairie de networking HTTP
- **Foundation** - Framework de base iOS
- **UIKit** - Framework UI (utilisé en complément de SwiftUI)

## Architecture globale

L'application suit une architecture **MVVM** (Model-View-ViewModel) :
- **Models** : Structures de données (Transaction, Budget, Category, Insight)
- **Views** : Interface utilisateur en SwiftUI
- **ViewModels** : Logique métier et état de l'interface
- **Services** : Communication avec le backend (CarbureServer)
- **Extensions** : Utilitaires et extensions de fonctionnalités

## Backend

L'application communique avec un serveur backend via une API REST :
- **URL de production** : `https://ludovic.toinel.com/carbure/`
- **URL de développement** : `http://192.168.2.2:3002/`

## Fonctionnalités principales

1. **Gestion des transactions**
   - Visualisation des transactions par mois
   - Filtrage des transactions pointées/non pointées
   - Détails des transactions
   - Catégorisation des transactions

2. **Gestion des budgets**
   - Suivi des budgets par catégorie
   - Visualisation graphique de la consommation
   - Édition des budgets
   - Progression en temps réel

3. **Insights**
   - Indicateurs financiers
   - Analyses des dépenses
   - Visualisations colorées

4. **Authentification**
   - Écran de login
   - Sélection du serveur

## Public cible

Application personnelle développée pour un usage privé par Ludovic Toinel et Sterenn.

## Version actuelle

L'application est en développement actif. Les informations de version sont gérées via le bundle de l'application.

## Date de création

Octobre 2023
