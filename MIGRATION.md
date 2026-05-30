# Migration iOS 26 — Cocotte

Ce document décrit la migration du projet (initialement Swift 3 / iOS 9, 2017)
vers une base compatible avec les SDK modernes (Xcode 26 / iOS 26).

> ⚠️ La migration du code a été réalisée **hors d'un environnement macOS/Xcode**
> (impossible de compiler ici). Les étapes ci-dessous (`pod install`, ouverture
> dans Xcode 26, build, exécution) **doivent être effectuées sur un Mac** pour
> finaliser et valider. Le code a été migré de façon rigoureuse mais n'a pas pu
> être compilé.

## Ce qui a été fait

### Langage
- Migration **Swift 3 → Swift 5** de l'ensemble des 28 fichiers source.
- `SWIFT_VERSION` passé de `3.0` à `5.0`.
- APIs renommées : `UIFontWeightMedium`→`.medium`, `NSFontAttributeName`→`.font`,
  `UIActivityType`→`UIActivity.ActivityType`, `UITableViewCellEditingStyle`→
  `UITableViewCell.EditingStyle`, `UIApplicationLaunchOptionsKey`→
  `UIApplication.LaunchOptionsKey`, `openURL(_:)`→`open(_:)`,
  `index(of:)`→`firstIndex(of:)`, `flatMap`→`compactMap`, `(Void) -> Void`→
  `() -> Void`, `protocol X: class`→`: AnyObject`.
- Ajout des `@objc` requis par Swift 4+ sur toutes les méthodes cibles de
  `#selector` (target/action, gestures, notifications).

### Réglages projet
- `IPHONEOS_DEPLOYMENT_TARGET` : `9.3` → **`15.0`**.
- Suppression de la capacité `armv7` (32 bits) de `UIRequiredDeviceCapabilities`
  (incompatible avec les appareils arm64 uniquement).
- Suppression de la phase de build **Fabric** (script `Fabric/run`).
- Suppression de la capacité **Push** du projet et de l'`entitlements`
  (le push ne servait qu'au tracking, désormais retiré).

### Tracking retiré (à la demande)
Tout le tracking / analytics / crash reporting a été supprimé :
- **Fabric / Crashlytics** (SDK mort, éteint par Google),
- **Facebook SDK** (FBSDKCoreKit),
- **Mixpanel**, **Amplitude**,
- **Reveal-SDK** (outil de debug),
- fichier `Analytics.swift` supprimé et tous ses appels retirés,
- enregistrement push supprimé (il dépendait de Mixpanel),
- clés `Fabric`, `FacebookAppID`, `FacebookDisplayName` et schémas `fb…`
  retirés de `Info.plist`.

### Dépendances
Le `Podfile` est réduit à **une seule dépendance** : `SnapKit` (mise en page).
Les autres pods ont été retirés ou remplacés par du code natif :
- **SwiftHelpers** (pod perso figé en Swift 3, ne compilait plus) → remplacé par
  un fichier local `Cocotte/SwiftHelpersCompat.swift` qui ré-implémente
  uniquement la surface utilisée : `CoreDataStack`, `SHOperation`,
  `SHCommonInit*` (vues/cellules), `SHKeyboardViewController`, `NamedEntity`,
  `L()`, `appVersion()`, `DeviceType`, et les extensions
  `String.UIColor` / `String.firstLetterCapitalization` / `UIColor(r:g:b:a:)` /
  `Sequence.each`.
- **Alamofire** → remplacé par `URLSession` (téléchargement de `foods.json`).
- **SwiftyJSON** → remplacé par `JSONSerialization` (parsing natif).
- **BrightFutures / Result** → non utilisés, retirés.

> `SwiftHelpersCompat.swift` fait `@_exported import SnapKit` pour exposer `.snp`
> à tout le module sans avoir à `import SnapKit` dans chaque fichier (comme le
> faisait SwiftHelpers). Si le compilateur s'en plaint, le repli est d'ajouter
> `import SnapKit` dans les fichiers qui utilisent `.snp`.

## À faire sur Mac (pour finaliser)

1. **Outils** : utiliser un Ruby moderne + CocoaPods récent (le `Gemfile` /
   `.ruby-version` pinnent Ruby 2.4.1, trop ancien). Par ex. `gem install cocoapods`
   ou `bundle update`.
2. `pod install` (régénère `Podfile.lock`, `Pods/` et les phases CocoaPods du
   projet — l'ancien `Podfile.lock` a été retiré car obsolète).
3. Ouvrir **`Cocotte.xcworkspace`** dans Xcode 26.
4. Régler la **signature** (équipe / certificat — l'ancienne config référence
   « iPhone Developer », à remplacer par « Apple Development » via signature
   automatique).
5. **Compiler** et corriger les éventuels avertissements/erreurs résiduels
   (certaines APIs UIKit peuvent demander de menus ajustements selon la version
   exacte du SDK).
6. **Tester** : navigation catégories, recherche, favoris (Core Data),
   partage, page « Plus ».

## Points d'attention connus

- Le backend distant `pregnant-foods.herokuapp.com` (rafraîchissement de la
  liste d'aliments) est très probablement **hors service** (dynos Heroku
  gratuits arrêtés). L'app retombe sur le `foods.json` **embarqué** : le
  fonctionnement hors-ligne reste assuré par `LocalImportOperation`.
- `UIScreen.main` (dans `DeviceType`) est « soft-deprecated » sous iOS récent
  mais reste fonctionnel ; les cas iPhone 4/5 ne se déclencheront jamais sur
  iOS 15+ (ces appareils ne supportent pas iOS 15).
