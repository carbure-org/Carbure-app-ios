<p align="center">
  <img src="icon.png" alt="Carbure" width="96">
</p>

<h1 align="center">Carbure pour iPhone</h1>

<p align="center">
  <strong>Reprenez le contrôle de votre budget.</strong><br>
  L'application iPhone de <a href="https://github.com/carbure-org/Carbure">Carbure</a>, le
  gestionnaire de budget du foyer auto-hébergé.
</p>

<p align="center">
  <strong>🔐 Face ID ou Touch ID · 🔔 Notifications push · 🌍 Six langues</strong>
</p>

<p align="center">
  <a href="https://apps.apple.com/fr/app/carbure/id6824057363"><img src="https://img.shields.io/badge/App_Store-iPhone-000000?style=for-the-badge&logo=apple&logoColor=white" alt="Télécharger sur l'App Store (iPhone)"></a><br>
  <sub>📱 Gratuite, sans publicité ni collecte de données, connectée à <strong>votre</strong> serveur</sub>
</p>

<p align="center">
  <a href="https://apps.apple.com/fr/app/carbure/id6824057363"><img src="https://img.shields.io/itunes/v/6824057363?label=App%20Store" alt="Version sur l'App Store"></a>
  <a href="https://carbure.org/applications-mobiles/"><img src="https://img.shields.io/badge/docs-carbure.org-EF4860" alt="Docs"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="License: MIT"></a>
</p>

<p align="center">
  <img src="store/raw/tx.png" alt="Transactions du mois" width="22%">
  <img src="store/raw/budget.png" alt="Budgets du mois" width="22%">
  <img src="store/raw/insights.png" alt="Aperçus du mois" width="22%">
  <img src="store/raw/trend.png" alt="Tendances sur 24 mois" width="22%">
</p>

L'app se connecte à **votre** serveur Carbure, par son API REST : aucune donnée ne passe
par un service tiers, sauf les notifications push (relais
[Carbure Push](https://carbure.org/applications-mobiles/#notifications-push), puis APNs). Elle
est disponible sur l'[**App Store**](https://apps.apple.com/fr/app/carbure/id6824057363)
(iOS 26) ; l'app [Android](https://github.com/carbure-org/Carbure-app-android) offre les
mêmes écrans.

👉 **Fonctionnalités détaillées, écran par écran : [carbure.org/applications-mobiles](https://carbure.org/applications-mobiles/)**

## Fonctionnalités

- **Connexion** à son serveur (adresse de l'API), avec **Face ID / Touch ID** (identifiants
  dans le trousseau, limités à l'appareil), **double authentification** (code TOTP ou code
  de secours, enrôlement avec codes de secours) et **mode démo** sur
  [demo.carbure.org](https://demo.carbure.org/).
- **Lien de connexion** (Universal Link `https://carbure.org/app/?server=…&user=…`, ou QR
  code scanné par l'appareil photo) : serveur et identifiant pré-remplis après confirmation.
- **Contrôle de version** : avant chaque connexion, `GET /health` ; l'app refuse un serveur
  qui exige une version plus récente (`min_mobile_version`).
- **Transactions** du mois : catégorisation (arborescence des catégories), pointage, filtre
  des transactions déjà pointées.
- **Budgets** : progression par catégorie, anneau du budget consommé, sous-budgets,
  transactions de la catégorie, modification du montant du mois.
- **Aperçus** : insights du serveur et graphique en carrés (dépensé, prévu, reste).
- **Tendances** sur 24 mois (Swift Charts) : revenus, dépenses, solde, sélection d'un mois,
  synthèse (moyennes, solde cumulé, mois en dépassement).
- **Synchronisation bancaire** avec journal en direct (SSE).
- **Réglages** : serveur, thème système / clair / sombre (enregistré dans le profil),
  biométrie, notification push de test.
- **Notifications push** (APNs) : synchronisation, dépense importante, règle surveillée,
  budget atteint ; badge = transactions à vérifier.
- **Langues** : français, anglais, allemand, espagnol, italien et portugais, comme le
  portail web (celle du téléphone).

## Prérequis

- **Xcode 26** (Swift 6), iOS **26.0** minimum, iPhone uniquement, en portrait.
- Un serveur Carbure (ou le serveur de démo) ; pour développer en local, le serveur se
  lance avec `./start.sh` dans le dépôt [Carbure](https://github.com/carbure-org/Carbure)
  (`http://<ip-du-mac>:8000/api/`).
- Dépendance (Swift Package Manager) : [Alamofire](https://github.com/Alamofire/Alamofire).

## Compiler et tester

```bash
# Compiler
xcodebuild build -project carbure.xcodeproj -scheme carbure

# Tests unitaires (modèles, ViewModels, rendu des tendances)
xcodebuild test -project carbure.xcodeproj -scheme carbure -configuration Debug
```

Dans Xcode : ouvrir `carbure.xcodeproj`, schéma **carbure**, ⌘R pour lancer, ⌘U pour les
tests. Xcode Cloud est configuré (`carbure.xcodeproj/xcshareddata/xcodecloud/`).

Avant une release, vérifier la compatibilité avec le serveur (vrai serveur Carbure dans
Docker, voir [e2e/README.md](e2e/README.md)) :

```bash
e2e/run.sh
```

## Organisation du code

Architecture **MVVM** stricte (SwiftUI + Combine) : View passive → ViewModel
(`@Published`) → `CarbureDataManager` (données du mois, en mémoire) →
`CarbureNetworkService` (Alamofire).

| Dossier | Contenu |
|---|---|
| `carbure/App/` | Point d'entrée (`CarbureApp`), `AppDelegate` (notifications push) |
| `carbure/Features/<Écran>/` | `Models/`, `ViewModels/`, `Views/` de chaque écran : Login, SplashScreen, Main, Transaction, Category, Budget, Insight, Trend, BankSync, Setting, Menu, About, Logout |
| `carbure/Core/` | `Data/` (`CarbureDataManager`), `Networking/` (API, configuration du serveur, liens de connexion), `Services/` (biométrie, trousseau, appareil), `Theme/` |
| `carbure/Shared/` | Composants (`Typography`, montants, effet *Liquid Glass*) et extensions |
| `carbure/Resources/` | Images et traductions (`Base`, `en`, `fr`, `de`, `es`, `it`, `pt`) |
| `carbureTests/UnitTests/` | Tests des modèles, des ViewModels et des vues |
| `store/` | Visuels de l'App Store |

Les règles de code (pas de nombres magiques, jetons de typographie, textes localisés,
accessibilité, structure des vues) sont dans [AGENTS.md](AGENTS.md).

## Configuration

- **Serveur** : saisi dans l'app (bouton ⚙ de l'écran de connexion, ou **Réglages**) ;
  la valeur par défaut est `ServerConfiguration.defaultBaseURL`.
- **Identifiant** : `org.carbure.app`, équipe Apple `M5QBT9H9V7`, capacités **Push
  Notifications** et **Associated Domains** (`applinks:carbure.org`), voir
  `carbure/carbure.entitlements`.
- **Notifications push** : le jeton APNs est envoyé au serveur à chaque connexion ;
  le serveur passe par le relais Carbure Push, dont le sujet APNs doit être
  `org.carbure.app` (relais `production` pour l'App Store et TestFlight, `sandbox` pour
  une app lancée depuis Xcode).
- **Universal Links** : le site `carbure.org` doit servir
  `/.well-known/apple-app-site-association` (JSON, HTTP 200, sans redirection) pour que
  les liens `https://carbure.org/app/…` ouvrent l'app ; le fichier est publié par le dépôt
  [Carbure-docs](https://github.com/carbure-org/Carbure-docs) (`docs/.well-known/`).
- **Compatibilité** : le serveur n'est pas mis à jour en même temps que l'app ; il
  n'ajoute que des routes et des paramètres facultatifs, et publie la version minimale de
  l'app dans `GET /health`.

## Visuels de l'App Store

Les captures brutes (mode démo, en français, barre d'état à 9:41) sont dans `store/raw/` ;
les visuels titrés de l'App Store (1320 × 2868, iPhone 6,9") se génèrent avec Pillow, sur
macOS (police SF du système) :

```bash
cd store && python generate.py ios   # → store/fr/01-transactions.png … 06-votre-serveur.png
```

## État

Tâches restantes (synchronisation bancaire interactive…) : [TODO.md](TODO.md).

## Assistance

<p>
  <a href="https://discord.gg/QsxYw4Rx9D"><img src="https://img.shields.io/badge/Discord-Rejoindre%20le%20serveur-5865F2?style=for-the-badge&logo=discord&logoColor=white" alt="Rejoindre le serveur Discord de Carbure"></a>
  <a href="https://www.youtube.com/@carbure-org"><img src="https://img.shields.io/badge/YouTube-Voir%20les%20vid%C3%A9os-FF0000?style=for-the-badge&logo=youtube&logoColor=white" alt="Voir les vidéos de Carbure sur YouTube"></a>
</p>

Questions et entraide sur le [Discord](https://discord.gg/QsxYw4Rx9D), FAQ dans
l'[assistance](https://carbure.org/assistance/). Un bug de l'app ?
[Ouvrez une issue](https://github.com/carbure-org/Carbure-app-ios/issues) ; un bug du serveur va
dans le dépôt [Carbure](https://github.com/carbure-org/Carbure/issues). Une faille de sécurité se
signale en privé ([SECURITY.md](SECURITY.md)).

## Contribuer

Les contributions sont les bienvenues : lisez [AGENTS.md](AGENTS.md) (règles du code,
issues, branches et pull requests) et choisissez une tâche dans [TODO.md](TODO.md). Si
Carbure vous est utile, une ⭐ sur le [dépôt principal](https://github.com/carbure-org/Carbure)
aide d'autres personnes à le découvrir.

## Licence

[MIT](LICENSE) © 2023-2026 Ludovic Toinel, comme le serveur Carbure.
