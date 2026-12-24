# BetterTrackPad

[Français](README.md) · **English**

Control your Mac's volume, brightness and video by sliding a finger along the edges of the trackpad. The corners work as custom buttons.

**[Download BetterTrackPad.dmg](https://github.com/Laakiraa/BetterTrackPad/releases/latest/download/BetterTrackPad.dmg)** · macOS 14 or later · Intel and Apple Silicon · free, MIT license

> The app's interface is in French only for now. This page gives the French labels next to their English meaning.

<p align="center">
  <img src="docs/reglages.png" width="420" alt="Settings window: a drawing of the trackpad with its edges and corners, followed by the options">
</p>

A small indicator appears at the bottom of the screen during a gesture:

<p align="center">
  <img src="docs/indicateur.png" width="330" alt="Volume indicator at 60">
</p>

## Contents

- [Default gestures](#default-gestures)
- [Installation](#installation)
- [Customization](#customization)
- [Permission and privacy](#permission-and-privacy)
- [Troubleshooting](#troubleshooting)
- [Limitations](#limitations)
- [Updating and uninstalling](#updating-and-uninstalling)
- [Development](#development)

## Default gestures

| Gesture | Action |
|---|---|
| Slide along the right edge | Volume |
| Slide along the left edge | Brightness |
| Slide along the top edge | Skip forward / back in the video |
| Double-tap the top right corner | Play / pause |
| Double-tap the top left corner | Mute |

The bottom edge and both bottom corners are free.

Use **one finger**, and start on the edge. Once the gesture has begun, your finger can drift away from the edge. The pointer stays in place in the meantime.

## Installation

1. Download [BetterTrackPad.dmg](https://github.com/Laakiraa/BetterTrackPad/releases/latest/download/BetterTrackPad.dmg), open it and drag the app to Applications.
2. Open the app. macOS blocks it the first time because it is not notarized by Apple: go to **System Settings → Privacy & Security** and click **Open Anyway**.
3. In the settings window, click **Autoriser…** (Allow) and turn on BetterTrackPad under **Accessibility**.

The app lives in the menu bar and has no Dock icon. To reopen the settings, click its icon and choose **Réglages…** (Settings), or launch the app again.

## Customization

Click a zone on the trackpad drawing to choose its action. Your fingers are shown on it live.

**Edges:** volume, brightness, skip forward / back in the video, or no action (*Aucune*).

**Corners:**

| Action | Label in the app | Details |
|---|---|---|
| Media | *Lecture / pause*, *Piste suivante*, *Piste précédente*, *Couper le son* | Play / pause, next track, previous track, mute |
| System | *Verrouiller l'écran*, *Capture d'écran* | Lock the screen, take a screenshot |
| Open an app or a link | *Ouvrir une app…*, *Ouvrir un lien…* | For example `youtube.com` |
| Keyboard shortcut | *Raccourci clavier…* | Recorded by pressing the keys |
| Apple shortcut | *Raccourci Apple (Shortcuts)…* | By its exact name in the Shortcuts app |
| Terminal command | *Commande Terminal…* | Run with `zsh`, for example `open ~/Downloads` |

**Options:**

| Setting | Label in the app | Effect |
|---|---|---|
| Gestures on | *Gestes activés* | Turns all gestures on or off |
| Sensitivity | *Sensibilité* | How far you slide for the same change |
| Edge width | *Largeur des bords* | From 3 to 14 mm, drawn to scale |
| Key to hold | *Touche à maintenir* | Gestures only work while fn, ⌃, ⌥ or ⌘ is held |
| Ignore while typing | *Ignorer pendant la frappe* | Prevents accidental palm gestures (has no effect when a key to hold is set) |
| On-screen indicator | *Afficher l'indicateur à l'écran* | Shows or hides the level bar |
| Open at login | *Ouvrir au démarrage du Mac* | Starts the app when you log in |

## Permission and privacy

The Accessibility permission is optional:

| Without the permission | With the permission |
|---|---|
| Volume, brightness, mute, opening an app or a link, screenshots, Apple shortcuts, Terminal commands | Everything else: video, play / pause, tracks, screen lock, keyboard shortcuts, and blocking stray clicks during a gesture |

BetterTrackPad collects nothing and does not connect to the internet. Finger positions are processed on the fly and never recorded. Only your settings are saved, on your Mac.

## Troubleshooting

**The app is missing from the Accessibility list.** Check that it is in Applications, then add it with the **+** button under the list.

**The permission is on, but video control does nothing.** Turn BetterTrackPad off and on again in the list. This is often needed after an update.

**Skipping does not work in a player.** The app sends the ← → arrow keys to the frontmost app. Click inside the video first, and check that the player supports those keys.

**Gestures trigger by accident.** Reduce the edge width or set a key to hold.

**"Non réglable sur cet appareil" (not adjustable on this device).** Some audio outputs, such as HDMI, do not let macOS set their volume.

**Tapping a corner no longer clicks.** This is intended: with "Tap to click" on, a corner that has an action no longer clicks. Choose *Aucune* (None) to free it.

## Limitations

- Brightness only works on the built-in display, not on external monitors.
- The app was tested on an Intel MacBook Pro running macOS 26. It is built for Apple Silicon too, but has not been tested there yet.
- Magic Trackpad should work, but has not been tested. Magic Mouse is ignored.
- The app uses private Apple frameworks (`MultitouchSupport` and `DisplayServices`): a macOS update may break it, and it cannot be distributed on the App Store.
- The interface is in French only.

## Updating and uninstalling

**Updating:** quit the app, then replace it in Applications with the one from the new .dmg. Your settings are kept, but macOS may ask for the Accessibility permission again.

**Uninstalling:** turn off *Ouvrir au démarrage du Mac* (open at login), quit the app, move it to the Trash, then remove it from the Accessibility list. To erase your settings too:

```bash
defaults delete local.bettertrackpad.app
```

## Development

You need Xcode or the Command Line Tools. The project has no dependencies.

```bash
git clone https://github.com/Laakiraa/BetterTrackPad.git
cd BetterTrackPad
./build.sh --install
```

| Command | Result |
|---|---|
| `./build.sh` | Builds the app in `build/` and runs the tests |
| `./build.sh --install` | Builds, tests and installs to `/Applications` |
| `./build.sh --dmg` | Creates `build/BetterTrackPad.dmg` for Intel and Apple Silicon |

| File | Role |
|---|---|
| `Sources/GestureEngine.swift` | Gesture recognition, with no system dependency |
| `Sources/Controller.swift` | Reads the trackpad and connects gestures to actions |
| `Sources/System.swift` | Volume, brightness, keys and buttons |
| `Sources/Config.swift` | Settings and how they are saved |
| `Sources/SettingsView.swift`, `Sources/HUD.swift` | Interface |
| `Tests/main.swift` | Gesture engine tests using simulated fingers |

The executable also accepts `--diagnostic`, which checks the trackpad, volume and brightness (the levels change briefly), and `--snapshot <folder>`, which regenerates the images on this page.

The app is signed locally (ad hoc). With `./build.sh --install`, the signature relies only on the app's identifier, so that the Accessibility permission survives rebuilds. The .dmg uses a stricter signature.

Found a bug or have an idea? Open an [issue](https://github.com/Laakiraa/BetterTrackPad/issues) with your Mac model and macOS version.

## License

[MIT](LICENSE)
