<p align="center">
  <img src="icon.png" alt="Carbure" width="96">
</p>

<h1 align="center">Carbure pour iPhone et iPad</h1>

<p align="center">
  <a href="README.md">English</a> · <strong>Français</strong>
</p>

<p align="center">
  <strong>Reprenez le contrôle de votre budget.</strong><br>
  L'application iPhone et iPad de <a href="https://github.com/carbure-org/Carbure">Carbure</a>,
  le gestionnaire de budget du foyer auto-hébergé.
</p>

<p align="center">
  <strong>🔐 Face ID ou Touch ID · 🔔 Notifications push · 🌍 Six langues</strong>
</p>

<p align="center">
  <a href="https://apps.apple.com/fr/app/carbure/id6824057363"><img src="https://img.shields.io/badge/App_Store-iPhone_et_iPad-000000?style=for-the-badge&logo=apple&logoColor=white" alt="Télécharger sur l'App Store (iPhone et iPad)"></a><br>
  <sub>📱 Gratuite, sans publicité ni collecte de données, connectée à <strong>votre</strong> serveur</sub>
</p>

<p align="center">
  <a href="https://github.com/carbure-org/Carbure-app-ios/actions/workflows/ci.yml"><img src="https://github.com/carbure-org/Carbure-app-ios/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://apps.apple.com/fr/app/carbure/id6824057363"><img src="https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fitunes.apple.com%2Flookup%3Fid%3D6824057363%26country%3Dfr&query=%24.results%5B0%5D.version&label=App%20Store&logo=apple&color=blue" alt="Version sur l'App Store"></a>
  <a href="https://apps.apple.com/fr/app/carbure/id6824057363"><img src="https://img.shields.io/badge/iOS-26%2B-black?logo=apple" alt="iOS 26 et plus"></a>
  <a href="https://developer.apple.com/swift/"><img src="https://img.shields.io/badge/Swift-SwiftUI-F05138?logo=swift&logoColor=white" alt="Swift, SwiftUI"></a>
  <a href="https://carbure.org/applications-mobiles/"><img src="https://img.shields.io/badge/docs-carbure.org-EF4860" alt="Documentation"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="Licence MIT"></a>
</p>

<p align="center">
  <a href="https://www.youtube.com/watch?v=YqSUd7L9fPg"><img src="https://carbure.org/assets/mobile-apps-youtube-play.jpg" alt="Voir la vidéo « Carbure sur iPhone et Android : votre budget, dans votre poche » sur YouTube" width="100%"></a>
</p>

<p align="center">
  <img src="store/raw/tx.png" alt="Transactions du mois" width="22%">
  <img src="store/raw/budget.png" alt="Budgets du mois" width="22%">
  <img src="store/raw/insights.png" alt="Aperçus du mois" width="22%">
  <img src="store/raw/trend.png" alt="Tendances sur 24 mois" width="22%">
</p>

L'app se connecte à **votre** serveur Carbure, par son API REST : aucune donnée ne passe
par un service tiers, sauf les notifications push, désactivées par défaut : une fois
activées, elles passent par le relais [Carbure Push](https://carbure.org/applications-mobiles/#notifications-push), puis APNs. Elle
est disponible sur l'[**App Store**](https://apps.apple.com/fr/app/carbure/id6824057363)
(iOS 26) ; l'app [Android](https://github.com/carbure-org/Carbure-app-android) offre les
mêmes écrans.

👉 **Fonctionnalités détaillées, écran par écran : [carbure.org/applications-mobiles](https://carbure.org/applications-mobiles/)**

## Fonctionnalités

- 🔐 **Connexion** à son serveur (adresse de l'API), avec **Face ID / Touch ID** (identifiants
  dans le trousseau, limités à l'appareil), **double authentification** (code TOTP ou code
  de secours, enrôlement avec codes de secours) et **mode démo** sur
  [demo.carbure.org](https://demo.carbure.org/). Sous l'adresse du serveur, un lien vers
  [l'installation d'un serveur](https://carbure.org/installation/).
- 🔗 **Lien de connexion** (Universal Link `https://carbure.org/app/?server=…&user=…`, ou QR
  code scanné par l'appareil photo) : serveur et identifiant pré-remplis après confirmation.
- 🛡️ **Contrôle de version** : avant chaque connexion, `GET /health` ; l'app refuse un serveur
  antérieur à la 1.5.0, ou qui exige une version plus récente de l'app
  (`min_mobile_version`).
- 💳 **Transactions** du mois : catégorisation (arborescence des catégories), pointage, filtre
  des transactions déjà pointées, badge sur les transactions récurrentes.
- 🎯 **Budgets** : progression par catégorie, anneau du budget consommé, sous-budgets,
  transactions de la catégorie, modification du montant du mois.
- 📊 **Aperçus** : insights du serveur et graphique en carrés (dépensé, prévu, reste).
- 📈 **Tendances** sur 24 mois (Swift Charts) : revenus, dépenses, solde, sélection d'un mois,
  synthèse (moyennes, solde cumulé, mois en dépassement).
- 🔄 **Synchronisation bancaire** avec journal en direct (SSE).
- ♻️ **Données à jour**, sans interrogation périodique : chaque réponse du serveur donne les
  versions des données (`X-Carbure-Changes`, Carbure ≥ 1.11), et seules les données
  modifiées par un autre membre sont rechargées ; au retour au premier plan,
  `GET /changes` (tout le mois sur un serveur plus ancien) ; tirer pour actualiser recharge
  tout.
- ⚙️ **Réglages** : serveur, thème système / clair / sombre (enregistré dans le profil),
  biométrie, notification push de test.
- 🔔 **Notifications push** (APNs) : synchronisation, dépense importante, règle surveillée,
  budget atteint ; badge = transactions à vérifier.
- 🗣️ **Raccourcis Siri** : ouvrir un écran de l'app (transactions, transactions à
  pointer, budgets, aperçus, tendances, synchronisation) à la voix ou depuis l'app Raccourcis.
- 📤 **Partager** l'app avec ses contacts, depuis le menu.
- 💶 **Devise** : celle réglée sur le serveur (`currency` de `GET /health`), l'euro par défaut.
- 👀 **Membres en lecture seule** : les actions qui modifient les données sont masquées.
- 🌍 **Langues** : français, anglais, allemand, espagnol, italien et portugais, comme le
  portail web (celle du téléphone).

## Démarrer

1. Téléchargez **Carbure** sur l'[App Store](https://apps.apple.com/fr/app/carbure/id6824057363) (iPhone et iPad, iOS 26 ou plus).
2. Saisissez l'adresse de **votre** serveur Carbure (version 1.5.0 ou plus), ou touchez
   **Essayer la démo** pour découvrir l'app sur [demo.carbure.org](https://demo.carbure.org/).
3. Pas encore de serveur ? Installez-le chez vous en quelques minutes :
   [guide d'installation](https://carbure.org/installation/).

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

## Développement

### Prérequis

- **Xcode 27** (Swift 6), iOS **26.0** minimum, iPhone (en portrait) et iPad.
- Un serveur Carbure **1.5.0** ou plus récent (ou le serveur de démo) ; pour développer en
  local, le serveur se lance avec `./start.sh` dans le dépôt
  [Carbure](https://github.com/carbure-org/Carbure) (`http://<ip-du-mac>:8000/api/`).
- Aucune dépendance externe : le réseau passe par `URLSession` (async/await).

### Compiler et tester

```bash
# Compiler
xcodebuild build -project carbure.xcodeproj -scheme carbure

# Tests unitaires (modèles, ViewModels, rendu des tendances)
xcodebuild test -project carbure.xcodeproj -scheme carbure \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```

Dans Xcode : ouvrir `carbure.xcodeproj`, schéma **carbure**, ⌘R pour lancer, ⌘U pour les
tests. Xcode Cloud est configuré (`carbure.xcodeproj/xcshareddata/xcodecloud/`).

**Intégration continue** ([GitHub Actions](.github/workflows/ci.yml)), à chaque pull
request et sur `main` :

- tests unitaires sur le simulateur, avec la couverture de la logique dans le résumé du
  run (ViewModels, données, réseau, services et modèles, comme l'app Android ; les vues
  SwiftUI n'y entrent pas, voir [scripts/coverage.py](scripts/coverage.py)) ; la CI
  échoue sous 90 % ;
- compilation Release pour les appareils (arm64e, non signée), qui révèle les erreurs que
  le simulateur ne montre pas ;
- actions épinglées par SHA et mises à jour par Dependabot.

**Release** ([release.yml](.github/workflows/release.yml)) : fixer `MARKETING_VERSION` dans
le projet Xcode, puis pousser le tag `vX.Y.Z` de cette version (`v1.15.0` pour `1.15`). Le
workflow lance les tests unitaires, signe l'app, l'envoie sur TestFlight et crée la release
GitHub ; le numéro de build est celui du run. La soumission à l'App Store reste manuelle, dans
App Store Connect. Lancé à la main, le workflow signe l'app et la fait valider par Apple, sans
l'envoyer. Les secrets de signature sont listés en tête du fichier.

Avant une release, vérifier la compatibilité avec le serveur (vrai serveur Carbure dans
Docker, voir [e2e/README.md](e2e/README.md)) ; ces tests ne tournent pas dans la CI, les
machines macOS de GitHub n'ayant pas Docker :

```bash
e2e/run.sh
```

### Organisation du code

Architecture **MVVM** stricte (SwiftUI + Combine) : View passive → ViewModel
(`@Published`) → `CarbureDataManager` (données du mois, en mémoire) →
`CarbureNetworkService` (`URLSession`).

| Dossier | Contenu |
|---|---|
| `carbure/App/` | Point d'entrée (`CarbureApp`), `AppDelegate` (notifications push) |
| `carbure/Features/<Écran>/` | `Models/`, `ViewModels/`, `Views/` de chaque écran : Login, SplashScreen, Main, Transaction, Category, Budget, Insight, Trend, BankSync, Setting, Menu, About, Logout, Shortcuts |
| `carbure/Core/` | `Data/` (`CarbureDataManager`, devise du serveur, droits de l'utilisateur), `Networking/` (API, configuration du serveur, liens de connexion), `Navigation/`, `Services/` (biométrie, trousseau, appareil), `Theme/` |
| `carbure/Shared/` | Composants (`Typography`, montants, effet *Liquid Glass*) et extensions |
| `carbure/Resources/` | Images et traductions (6 langues) |
| `carbureTests/UnitTests/` | Tests des modèles, des ViewModels et des vues |
| `e2e/` | Tests de compatibilité avec un vrai serveur (Docker) |
| `store/` | Visuels de l'App Store |

Les règles de code (pas de nombres magiques, jetons de typographie, textes localisés,
accessibilité, structure des vues) sont dans [AGENTS.md](AGENTS.md).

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
issues, branches et pull requests) et choisissez une [issue ouverte](https://github.com/carbure-org/Carbure-app-ios/issues). Si
Carbure vous est utile, une ⭐ sur le [dépôt principal](https://github.com/carbure-org/Carbure)
aide d'autres personnes à le découvrir.

## Licence

[MIT](LICENSE) © 2023-2026 Ludovic Toinel, comme le serveur Carbure.
