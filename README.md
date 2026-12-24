# BetterTrackPad

**Français** · [English](README.en.md)

Contrôle le son, la luminosité et la vidéo de ton Mac en glissant un doigt sur les bords du trackpad. Les coins servent de boutons personnalisés.

**[Télécharger BetterTrackPad.dmg](https://github.com/Laakiraa/BetterTrackPad/releases/latest/download/BetterTrackPad.dmg)** · macOS 14 ou plus récent · Intel et Apple Silicon · gratuit, licence MIT

<p align="center">
  <img src="docs/reglages.png" width="420" alt="Fenêtre de réglages : le trackpad dessiné avec ses bords et ses coins, puis les options">
</p>

Un indicateur discret s'affiche en bas de l'écran pendant le geste :

<p align="center">
  <img src="docs/indicateur.png" width="330" alt="Indicateur de volume à 60">
</p>

## Sommaire

- [Gestes par défaut](#gestes-par-défaut)
- [Installation](#installation)
- [Personnaliser](#personnaliser)
- [Autorisation et vie privée](#autorisation-et-vie-privée)
- [Problèmes courants](#problèmes-courants)
- [Limites](#limites)
- [Mettre à jour ou désinstaller](#mettre-à-jour-ou-désinstaller)
- [Développement](#développement)

## Gestes par défaut

| Geste | Action |
|---|---|
| Glisser sur le bord droit | Volume |
| Glisser sur le bord gauche | Luminosité |
| Glisser sur le bord haut | Avancer / reculer la vidéo |
| Toucher deux fois le coin haut droit | Lecture / pause |
| Toucher deux fois le coin haut gauche | Couper le son |

Le bord bas et les deux coins du bas sont libres.

Le geste se fait avec **un seul doigt**, posé d'abord sur le bord. Une fois le geste commencé, le doigt peut s'écarter du bord. Le curseur reste en place pendant ce temps.

## Installation

1. Télécharge [BetterTrackPad.dmg](https://github.com/Laakiraa/BetterTrackPad/releases/latest/download/BetterTrackPad.dmg), ouvre-le et fais glisser l'app dans Applications.
2. Ouvre l'app. macOS la bloque au premier lancement, car elle n'est pas notariée par Apple : va dans **Réglages Système → Confidentialité et sécurité**, puis clique **Ouvrir quand même**.
3. Dans la fenêtre de réglages, clique **Autoriser…** et active BetterTrackPad dans **Accessibilité**.

L'app vit dans la barre de menus, sans icône dans le Dock. Pour rouvrir les réglages, clique son icône puis **Réglages…**, ou relance l'app.

## Personnaliser

Clique une zone du trackpad dessiné pour choisir son action. Tes doigts s'y affichent en direct.

**Bords :** volume, luminosité, avancer / reculer la vidéo, ou aucune action.

**Coins :**

| Action | Détail |
|---|---|
| Média | Lecture / pause, piste suivante, piste précédente, couper le son |
| Système | Verrouiller l'écran, capture d'écran |
| Ouvrir une app ou un lien | Par exemple `youtube.com` |
| Raccourci clavier | Enregistré en appuyant sur les touches |
| Raccourci Apple | Par son nom exact dans l'app Raccourcis |
| Commande Terminal | Exécutée avec `zsh`, par exemple `open ~/Downloads` |

**Options :**

| Réglage | Effet |
|---|---|
| Gestes activés | Active ou coupe tous les gestes |
| Sensibilité | Distance à parcourir pour un même changement |
| Largeur des bords | De 3 à 14 mm, affichée à l'échelle sur le dessin |
| Touche à maintenir | Les gestes ne marchent que si fn, ⌃, ⌥ ou ⌘ est enfoncée |
| Ignorer pendant la frappe | Évite les gestes involontaires de la paume (sans effet avec une touche à maintenir) |
| Afficher l'indicateur à l'écran | Montre ou cache la barre de niveau |
| Ouvrir au démarrage du Mac | Lance l'app à l'ouverture de session |

**Langue :** l'app est en français ou en anglais, selon la langue du Mac. Pour en choisir une autre seulement pour l'app, va dans **Réglages Système → Général → Langue et région → Applications**.

## Autorisation et vie privée

L'autorisation Accessibilité est facultative :

| Sans autorisation | Avec autorisation |
|---|---|
| Volume, luminosité, couper le son, ouvrir une app ou un lien, capture d'écran, raccourcis Apple, commandes Terminal | Tout le reste : vidéo, lecture / pause, pistes, verrouillage, raccourcis clavier, et blocage des clics parasites pendant un geste |

BetterTrackPad ne collecte rien et ne se connecte pas à Internet. Les positions des doigts sont traitées sur le moment et ne sont jamais enregistrées. Seuls tes réglages sont gardés, sur ton Mac.

## Problèmes courants

**L'app n'apparaît pas dans Accessibilité.** Vérifie qu'elle est dans Applications, puis ajoute-la avec le bouton **+** de la liste.

**L'autorisation est activée, mais la vidéo ne répond pas.** Désactive puis réactive BetterTrackPad dans la liste. C'est souvent nécessaire après une mise à jour.

**Avancer / reculer ne marche pas dans un lecteur.** L'app envoie les flèches ← → à l'app au premier plan. Clique d'abord dans la vidéo, et vérifie que le lecteur accepte ces touches.

**Des gestes partent tout seuls.** Réduis la largeur des bords ou choisis une touche à maintenir.

**« Non réglable sur cet appareil ».** Certaines sorties audio, comme le HDMI, ne laissent pas macOS régler leur volume.

**Toucher un coin ne clique plus.** C'est voulu : si « toucher pour cliquer » est actif, un coin qui a une action ne fait plus de clic. Choisis **Aucune** pour le libérer.

## Limites

- La luminosité ne règle que l'écran intégré, pas un moniteur externe.
- L'app a été testée sur un MacBook Pro Intel sous macOS 26. Elle est compilée pour Apple Silicon, mais n'y a pas encore été testée.
- Le Magic Trackpad devrait fonctionner, mais n'a pas été testé. La Magic Mouse est ignorée.
- L'app utilise des frameworks privés d'Apple (`MultitouchSupport` et `DisplayServices`) : une mise à jour de macOS peut la casser, et elle ne peut pas être distribuée sur l'App Store.

## Mettre à jour ou désinstaller

**Mettre à jour :** quitte l'app, puis remplace-la dans Applications par celle du nouveau .dmg. Tes réglages sont conservés, mais macOS peut redemander l'autorisation Accessibilité.

**Désinstaller :** désactive « Ouvrir au démarrage du Mac », quitte l'app, mets-la à la corbeille, puis retire-la de la liste Accessibilité. Pour effacer aussi les réglages :

```bash
defaults delete local.bettertrackpad.app
```

## Développement

Il faut Xcode ou les Command Line Tools. Le projet n'a aucune dépendance.

```bash
git clone https://github.com/Laakiraa/BetterTrackPad.git
cd BetterTrackPad
./build.sh --install
```

| Commande | Résultat |
|---|---|
| `./build.sh` | Compile l'app dans `build/` et lance les tests |
| `./build.sh --install` | Compile, teste et installe dans `/Applications` |
| `./build.sh --dmg` | Crée `build/BetterTrackPad.dmg`, pour Intel et Apple Silicon |

| Fichier | Rôle |
|---|---|
| `Sources/GestureEngine.swift` | Reconnaissance des gestes, sans dépendance système |
| `Sources/Controller.swift` | Lecture du trackpad et lien avec les actions |
| `Sources/System.swift` | Volume, luminosité, touches et boutons |
| `Sources/Config.swift` | Réglages et leur sauvegarde |
| `Sources/SettingsView.swift`, `Sources/HUD.swift` | Interface |
| `Sources/Language.swift` | Choix du français ou de l'anglais pour chaque texte |
| `Tests/main.swift` | Tests du moteur de gestes avec des doigts simulés |

L'exécutable accepte aussi `--diagnostic`, qui vérifie le trackpad, le son et la luminosité (ils varient un court instant), et `--snapshot <dossier>`, qui régénère les images de ce README (ajoute `-AppleLanguages "(fr)"` ou `"(en)"` pour choisir la langue).

La signature est locale (ad hoc). Avec `./build.sh --install`, elle repose sur le seul identifiant de l'app, pour que l'autorisation Accessibilité survive aux recompilations. Le .dmg utilise une signature plus stricte.

Un bug ou une idée ? Ouvre une [issue](https://github.com/Laakiraa/BetterTrackPad/issues), en précisant ton modèle de Mac et ta version de macOS.

## Licence

[MIT](LICENSE)
