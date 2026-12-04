# CHARGE. — application Flutter

Réécriture complète du frontend Angular en **Flutter** (Android, iOS, web, desktop), branchée sur le backend Spring Boot existant (`/api/...`).

## Démarrage

```bash
# 1. Générer les dossiers de plateformes (android/, ios/, web/…) sans toucher à lib/ ni pubspec.yaml
flutter create . --project-name charge_app --org com.charge --platforms=android,ios,web

# 2. Dépendances
flutter pub get

# 3. Lancer (l'URL de l'API est configurable)
flutter run                                           # API de prod (Render)
flutter run --dart-define=API_URL=http://10.0.2.2:8080  # backend local depuis l'émulateur Android
```

### Réglages plateformes à vérifier après `flutter create`

* **Android** — `android/app/src/main/AndroidManifest.xml` : ajouter `<uses-permission android:name="android.permission.INTERNET"/>` (nécessaire en release) et, pour l'ouverture des vidéos YouTube, dans `<manifest>` :
  ```xml
  <queries><intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent></queries>
  ```
  `minSdkVersion` ≥ 23 (stockage sécurisé du jeton).
* **iOS** — `Info.plist` : ajouter `LSApplicationQueriesSchemes` avec `https` pour `url_launcher`.
* **CORS (web uniquement)** — le backend lit `app.cors.allowed-origins` : ajouter l'origine de ton build web.

## Architecture

```
lib/
  main.dart, app.dart            point d'entrée, providers, MaterialApp.router
  core/
    api/                         client HTTP JSON (jeton, erreurs, 401 → déconnexion)
    router/app_router.dart       go_router : redirections selon connexion et rôle
    theme/                       design system (couleurs « disques », Oswald / Inter / Space Mono)
    utils/                       formats FR, disques, YouTube, export PDF
  data/
    models/                      modèles alignés sur les DTO du backend
    repositories/charge_api.dart tous les appels API
  state/                         AuthController, PlayerSessionController (séance + minuteur), notifications
  ui/
    widgets/                     composants partagés (cartes, graphiques, échelles RPE…)
    screens/                     landing, auth, coach, player, account
```

## Points d'attention

* Le frontend Angular d'origine appelait des routes `fiche` sans préfixe `/api` et utilisait l'ancien champ `sessionType` ;
  le Flutter suit le backend actuel (`blockMethod`, `tempo`, `regime`, `referenceExerciseName`, échauffement, ACWR…).
* Le bien-être du jour reste obligatoire avant d'accéder aux exercices (le backend répond 428 sinon).
* Les verrous d'ateliers / minuteurs de récupération sont persistés localement : fermer l'app ne les réinitialise pas.
