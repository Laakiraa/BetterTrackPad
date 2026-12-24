# BetterTrackPad

App macOS de barre de menus qui transforme les bords et les coins du trackpad en commandes : son, luminosité, vidéo et boutons personnalisés.

## Gestes par défaut

| Geste | Action |
|---|---|
| Glisser sur le bord droit | Volume |
| Glisser sur le bord gauche | Luminosité |
| Glisser sur le bord haut | Avancer / reculer la vidéo (flèches ← →) |
| Toucher deux fois le coin haut droit | Lecture / pause |
| Toucher deux fois le coin haut gauche | Couper le son |

Chaque bord et chaque coin se configure dans les réglages. Un coin peut aussi ouvrir une app ou un lien, envoyer un raccourci clavier, ou lancer un raccourci Apple ou une commande Terminal.

La sensibilité, la largeur des bords et une touche à maintenir (fn, ⌃, ⌥, ⌘) sont réglables.

## Installation

### Avec le .dmg

Télécharge [BetterTrackPad.dmg](https://github.com/Laakiraa/BetterTrackPad/releases/latest/download/BetterTrackPad.dmg), ouvre-le et fais glisser l'app dans Applications (macOS 14 ou plus récent, Intel ou Apple Silicon).

L'app n'est pas notariée par Apple, donc macOS la bloque au premier lancement. Pour l'autoriser, va dans **Réglages Système → Confidentialité et sécurité**, puis clique **Ouvrir quand même**.

### Depuis le code

Il faut macOS 14 ou plus récent, et Xcode ou les Command Line Tools.

```bash
./build.sh --install
```

Le script compile l'app, lance les tests et installe `BetterTrackPad.app` dans `/Applications`. Sans `--install`, l'app reste dans `build/`. Avec `--dmg`, il crée `build/BetterTrackPad.dmg`.

### Autorisation

Autorise ensuite BetterTrackPad dans **Réglages Système → Confidentialité et sécurité → Accessibilité**. Cette autorisation sert à la vidéo, à la lecture / pause, aux raccourcis clavier et au blocage des clics parasites. Le son et la luminosité fonctionnent sans elle.

## Limites

- L'app utilise les frameworks privés `MultitouchSupport` et `DisplayServices` : une mise à jour de macOS peut la casser, et elle ne peut pas être distribuée sur l'App Store.
- La luminosité ne règle que l'écran intégré.
- La signature est locale (ad hoc) et repose sur le seul identifiant de l'app, pour que l'autorisation Accessibilité survive aux recompilations. Pour distribuer l'app compilée, utilise plutôt un certificat Developer ID.

## Code

- `Sources/GestureEngine.swift` : reconnaissance des gestes, sans dépendance système
- `Sources/Controller.swift` : lecture du trackpad et lien avec les actions
- `Sources/System.swift` : volume, luminosité, touches et boutons
- `Sources/SettingsView.swift`, `Sources/HUD.swift` : interface
- `Tests/main.swift` : tests du moteur de gestes

## Licence

[MIT](LICENSE)
