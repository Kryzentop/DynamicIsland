# Dynamic Island pour Mac

Une « Dynamic Island » native pour les MacBook à encoche, écrite en Swift (SwiftUI + AppKit), sans Xcode project : un simple script de build.

## Fonctions

- **Musique** : morceau en cours de n'importe quelle app (Music, Spotify, navigateurs…), pochette, couleur d'accent tirée de la pochette, barre de progression, contrôles.
- **Égaliseur réactif** : les barres suivent le vrai son (tap audio Core Audio + FFT).
- **Écran verrouillé** : lecteur en Liquid Glass avec pochette, au-dessus de la photo de profil.
- **Volume et luminosité** : affichés dans l'île à la place du carré de macOS (⌥⇧ pour un réglage fin).
- **Batterie** : animation de recharge et alerte batterie faible.
- **Étagère à fichiers** : glisse un fichier ou dossier vers l'encoche (depuis le Finder, le Dock…), garde-le sous la main, envoie-le par AirDrop.
- **Presse-papiers** : historique des 12 derniers copiés (en mémoire seulement, mots de passe ignorés).
- **Micro et caméra** : point orange / vert et nom de l'app quand ils sont utilisés.
- **AirPods** : animation à la connexion avec la batterie de chaque écouteur et du boîtier.
- **Discrétion** : se cache en plein écran, option pour être invisible dans les captures d'écran.
- **Réglages** façon Réglages Système (clic droit sur l'île → Réglages…) : 17 pages, aperçu en direct de l'île, une trentaine d'options (couleurs, contour, ombre, tailles, disposition, égaliseur, volume…), 6 thèmes (Apple, Minimal, Néon, Grand, Compact, Rebond), export / import des réglages en JSON.

## Compiler

Nécessite macOS 14.2+ et Xcode (Swift 6).

```bash
zsh build.sh
open ~/Applications/"Dynamic Island.app"
```

Le script compile l'app dans `~/Applications/Dynamic Island.app`. S'il trouve dans le trousseau un certificat de signature nommé « Dynamic Island Local Signing », il l'utilise pour que macOS garde les autorisations entre deux compilations ; sinon il signe en ad hoc.

## Autorisations demandées

- **Enregistrement audio** : pour l'égaliseur réactif.
- **Accessibilité** : pour remplacer l'affichage du volume et de la luminosité.

## Fichiers

| Fichier | Rôle |
| --- | --- |
| `main.swift` | App, île, réglages |
| `NowPlayingBridge.m` | Lecture « À l'écoute » universelle |
| `AudioMeter.swift` | Égaliseur réactif |
| `LockScreenPlayer.swift` | Lecteur de l'écran verrouillé |
| `SystemHUD.swift` | Volume, luminosité, batterie, discrétion |
| `Shelf.swift` | Étagère à fichiers et AirDrop |
| `Monitors.swift` | Micro/caméra, presse-papiers, AirPods |
| `Settings.swift` | Fenêtre de réglages, aperçu, thèmes |

Utilise des API privées de macOS (MediaRemote, SkyLight, DisplayServices) : l'app n'est pas faite pour le Mac App Store.
