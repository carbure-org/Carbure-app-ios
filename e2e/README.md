# Tests de compatibilité avec le serveur

À lancer avant chaque release de l'app : ils vérifient que l'app et le serveur Carbure
s'accordent toujours (routes, paramètres, réponses), sur un **vrai serveur** et non un
serveur simulé comme les tests unitaires.

```bash
e2e/run.sh                          # le dépôt serveur ../Carbure, tel quel (branche courante)
e2e/run.sh --server-ref v1.13.0     # un tag ou une branche du dépôt serveur (worktree)
e2e/run.sh --server-dir ~/Carbure   # un autre clone du serveur
e2e/run.sh --build                  # reconstruire d'abord l'image du serveur (carbure:dev)
e2e/run.sh --keep                   # laisser le serveur tourner après les tests
```

Le script :

1. démarre dans Docker l'API du dépôt serveur (`php -S` avec son routeur de test
   `tests/e2e/server/router.php`, `APP_ENV=e2e`) et une base MariaDB, avec les images du
   serveur (voir [Images Docker](#images-docker)) ;
2. lance dans le simulateur `ServerCompatibilityTests` et les tests d'interface
   (`carbureUITests`), avec l'URL du serveur (`TEST_RUNNER_CARBURE_E2E_SERVER`) ;
3. arrête le serveur. Le résultat détaillé est dans `build/ServerCompatibility.xcresult`.

Avant chaque test, la base est recréée avec le jeu de données du serveur
(`tests/e2e/server/seed.php` : utilisateurs `admin` et `marie`, mot de passe
`<utilisateur>-password`, catégories, budgets et transactions du mois).

## Images Docker

Ce dépôt n'a pas d'image à lui : les tests réutilisent celles du serveur, déjà présentes
pour sa pile de développement, au lieu d'en construire et d'en télécharger d'autres
versions.

| Service | Image | Origine |
|---|---|---|
| API | `carbure:dev` (`CARBURE_IMAGE`) | `docker/Dockerfile` du serveur (PHP, mysqli, APCu comme en production), construite par `./start.sh` ou par ce script ; l'API y tourne avec `php -S` et le routeur de test, à la place de nginx et PHP-FPM |
| Base | MariaDB du serveur (`CARBURE_DB_IMAGE`) | lue dans `docker/docker-compose.yml` du clone serveur |

Après un changement de `docker/` côté serveur (nouvelle version de PHP…) : `e2e/run.sh
--build`, ou `./start.sh --build` dans le serveur.

## Ce qui est vérifié

Les tests passent par le code réseau de l'app (`CarbureNetworkService`,
`CarbureDataManager`) :

| Domaine | Vérification |
|---|---|
| Version | Le serveur accepte cette version de l'app (`min_mobile_version` de `/health`), et il n'est pas plus ancien que la version minimale de l'app (`ServerHealth.minimumServerVersion`, 1.5.0) ; devise des montants (`currency`, serveur 1.14.0 et suivants) |
| Connexion | Connexion, profil, mauvais mot de passe (message affichable) |
| Double authentification | Enrôlement d'une app d'authentification quand le serveur l'exige, codes de secours, connexion suivante ; code faux refusé (401), puis le bon accepté |
| Lecture | Données du mois (catégories, transactions, budgets, indicateurs), sous-budgets, tendances |
| Écriture | Pointage, recatégorisation, budget, thème : relus sur le serveur |
| Modifications | Versions des données sur chaque réponse (`X-Carbure-Changes`), types modifiés par une écriture (`X-Carbure-Changed`), `GET /changes` |
| Synchronisation | Flux SSE de `bank/sync` avec le faux woob du serveur : un compte synchronisé, un compte en erreur (`fail@bank`), fin de la synchronisation ; refus à un membre en lecture seule |
| Notification de test | Réponse du service de push pour chaque appareil (le serveur de test n'a pas de clé : aucune notification ne part) |
| Lecture seule | Un membre `viewer` lit le mois ; ses écritures sont refusées en `403 read_only` (serveur 1.14.0 et suivants) |

### Tests d'interface

`carbureUITests` pilote l'app comme un utilisateur : elle est lancée en anglais, pointée
sur le serveur de test par ses arguments de lancement (`-serverURL`, sans identifiant
enregistré ni Face ID), sur le jeu de données recréé avant chaque test.

| Parcours | Vérification |
|---|---|
| Connexion | Le formulaire ouvre le mois : transactions, budgets et aperçus du jeu de données ; un mauvais mot de passe affiche l'erreur |
| Pointage | La transaction pointée quitte la liste des transactions à vérifier, après un « tirer pour actualiser » |
| Catégorisation | La transaction prend la sous-catégorie choisie dans l'arborescence |
| Mois | Le mois précédent montre ses transactions |
| Menu | Tendances, réglages, puis déconnexion jusqu'à l'écran de connexion |

Sans `CARBURE_E2E_SERVER`, ces tests sont ignorés ; la CI ne les lance pas
(`-skip-testing:carbureUITests`).

## Prérequis

- Docker Desktop démarré (le script trouve sa commande `docker` même hors du `PATH`).
- Un clone du [serveur Carbure](https://github.com/carbure-org/Carbure) à côté de ce dépôt
  (`../Carbure`), ou `--server-dir`.
- Une version du serveur qui a le routeur de test : toutes depuis 1.0.2.

Avant une release, tester au moins la dernière version publiée du serveur (ce
qu'ont les utilisateurs), `main` (la prochaine) et la version minimale de l'app
(`--server-ref v1.5.0`, voir `ServerHealth.minimumServerVersion`) : avant 1.5.0, le
serveur refuse la connexion de l'app, qui l'explique dès l'ouverture. Une fonction arrivée plus tard
côté serveur est vérifiée selon la version : par exemple, avant 1.14.0 le profil n'a
pas de rôle et l'app doit alors laisser tout faire.

## Dans Xcode

Démarrer le serveur (`e2e/run.sh --keep`, ou `CARBURE_SERVER_DIR=../Carbure docker
compose -f e2e/server/compose.yml up -d`, une fois l'image `carbure:dev` construite), puis
ajouter la variable
d'environnement `CARBURE_E2E_SERVER=http://127.0.0.1:8091/api/` à l'action Test du
schéma. Sans cette variable, la suite est ignorée : ⌘U ne lance que les tests unitaires.
