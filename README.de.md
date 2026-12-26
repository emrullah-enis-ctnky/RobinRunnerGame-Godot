<p align="center">
  <a href="README.md">🇬🇧 English</a> •
  <a href="README.tr.md">🇹🇷 Türkçe</a> •
  <b>🇩🇪 Deutsch</b>
</p>

# RobinRunner

[![Engine](https://img.shields.io/badge/Engine-Godot%204.x-478cbf?logo=godotengine&logoColor=white)](https://godotengine.org)
[![Renderer](https://img.shields.io/badge/Renderer-GL%20Compatibility-green)](https://docs.godotengine.org)
[![Platform](https://img.shields.io/badge/Plattform-Desktop%20%7C%20Web%20%7C%20Android-orange)](https://godotengine.org)
[![Play Online](https://img.shields.io/badge/Im%20Browser%20spielen-GitHub%20Pages-2ea44f?logo=githubpages&logoColor=white)](https://emrullah-enis-ctnky.github.io/RobinRunnerGame-Godot/)
[![License: MIT](https://img.shields.io/badge/Lizenz-MIT-yellow.svg)](LICENSE)

**RobinRunner** ist ein actiongeladener, stilisierter 3D-Endless-Runner, entwickelt mit **Godot Engine 4**. Sprinte als Waldbogenschütze unter einem dynamischen 24-Stunden-Himmel durch dichte Wälder, felsige Schluchten, Bogenschützenlager und über Bachbrücken. Anders als passive Runner, bei denen man nur ausweicht, kombiniert RobinRunner schnelles 3-Spuren-Platforming mit aktivem Bogenschießen: Sammle normale und Flammenpfeile in deinem Köcher, schieße im Sprint, um Bäume zu verbrennen, Leiterbarrikaden umzuwerfen und Zielscheiben ins Schwarze zu treffen, während du Sternmünzen-Kombos für höhere Punktemultiplikatoren kettest.

> **Im Browser spielen (Web-Build):** [https://emrullah-enis-ctnky.github.io/RobinRunnerGame-Godot/](https://emrullah-enis-ctnky.github.io/RobinRunnerGame-Godot/)

---

## Screenshots & Gameplay

![RobinRunner Gameplay](docs/media/gameplay.gif)

| Gameplay & HUD | Start-Countdown | Game-Over-UI |
| :---: | :---: | :---: |
| ![Gameplay](docs/media/gameplay.png) | ![Countdown](docs/media/countdown.png) | ![Game Over](docs/media/game-over.png) |

**Vollständiges Gameplay-Video (720p H.264 mit Ton):** [`docs/media/gameplay.mp4` ansehen / herunterladen](docs/media/gameplay.mp4)

---

## Hauptfunktionen

- **Präzise 3-Spuren-Steuerung:** Schnelle Spurwechsel (Links, Mitte, Rechts), reaktionsfreudige Sprungbögen, schneller Sinkflug in der Luft (Fast-Fall) sowie Ducken/Rutschen unter Überkopfbögen.
- **Aktives Bogenschießen:** Sammle normale und Flammenpfeile in deinem Köcher und feuere geradlinige Schüsse im Lauf ab. Pfeile bleiben je nach Schussdistanz in Zielscheiben stecken (`100` Volltreffer bis `20` Außenring, mit Stapel-Neigung), werfen Leiterbarrikaden um, haften in hohen Strukturen und verbrennen tödliche Bäume als Flammenpfeile.
- **Abgestufte Gefahren & Schadensfenster:** Bäume und Leiterbarrikaden sind beim ersten Kontakt tödlich; umgestürzte Baumstämme, Felsen, Steine, Zäune und Überkopfbögen lassen den Schützen beim ersten Treffer stolpern, öffnen ein 5-sekündiges rot pulsierendes Schadensfenster und wenden temporär `-20 %` Punkteabzug an. Wer das Fenster überlebt, erholt sich vollständig; ein zweiter Treffer im Fenster beendet den Lauf.
- **Sternmünzen, Kombos & Live-Punkte:** Eigens modellierte rotierende Sternmünzen erscheinen in freien Spuren und Sprungbögen. Aufeinanderfolgende Münzen bauen eine Kombo auf, die alle 10 Münzen `+10 %` Bonus (`%10`, `%20`, ...) auf alle Punkte gewährt.
- **Gekrümmte Welt & 24-Stunden-Tag/Nacht-Zyklus:** Jeder Lauf startet zu einer zufälligen Tageszeit mit ziehenden Wolken, Sonne, Mond, funkelnden Sternen, dynamischem Licht und Horizontnebel. Gepoolte Streckenabschnitte fügen sich mit Biom-Dekorationen und einem sanften Curved-World-Shader nahtlos zusammen.
- **Waldforscher-Notizbuch-UI & Mehrsprachigkeit:** Einheitliche Holz- und Pergament-Menüs, 3-2-1-Countdown, Pause- und Game-Over-Overlays, Musik/SFX-Regler, frei belegbare Steuerung sowie direkter Sprachwechsel zwischen **English / Türkçe / Deutsch**.
- **Plattformübergreifend & Mobiler Hochformat-Modus:** Optimiert für Desktop (Linux, Windows), Web (HTML5/WebAssembly) und Android — inklusive Hochformat-Kamera, Wisch-/Doppeltipp-Steuerung, Notch-sicherem HUD und RAM-basiertem Objekt-Pooling (`WorldObjectPool`).

---

## Steuerung

### Desktop / Web
*(Alle Tasten können unter **Einstellungen → Steuerung** angepasst oder zurückgesetzt werden.)*

| Aktion | Primärtaste | Sekundärtaste |
| :--- | :--- | :--- |
| **Nach links** | `A` | `Pfeil links` |
| **Nach rechts** | `D` | `Pfeil rechts` |
| **Springen** | `Leertaste` / `W` | `Pfeil oben` |
| **Ducken / Fast-Fall** | `S` | `Pfeil unten` |
| **Pfeil schießen** | `F` | `Linke Maustaste` |
| **Pause / Fortsetzen** | `Escape` | `P` |

### Mobil (Android Hochformat)

| Aktion | Touch-Geste |
| :--- | :--- |
| **Spur wechseln** | Nach links / rechts wischen |
| **Springen** | Nach oben wischen |
| **Ducken / Fast-Fall** | Nach unten wischen |
| **Pfeil schießen** | Doppeltippen |
| **Pause** | Pause-Taste oben rechts |

---

## Erste Schritte

### Voraussetzungen
- [Godot Engine 4.x](https://godotengine.org/download) (Standard-Build, 4.8+ empfohlen)
- Git

### Projekt ausführen
```bash
git clone https://github.com/emrullah-enis-ctnky/RobinRunnerGame-Godot.git
cd RobinRunnerGame-Godot
```
Öffne Godot Engine, klicke auf **Import**, wähle `project.godot` aus und starte das Projekt mit `F5`.

---

## Automatisierte Builds & Releases (GitHub Actions)

Das Repository enthält zwei GitHub-Actions-Workflows unter `.github/workflows/`:

- **`ci-tests.yml` (`CI - Unit Tests`):** Führt bei jedem Push und Pull Request auf `main` alle 12 Headless-Unit-Tests aus.
- **`release.yml` (`Build & Release`):** Wird beim Pushen eines Versions-Tags (`v*`, z. B. `git tag v0.2.0 && git push origin v0.2.0`) oder manuell im Tab **Actions** ausgelöst. Führt Unit-Tests aus, baut **Linux**, **Windows**, **Web** und **Android (APK)**, veröffentlicht den Web-Build auf `gh-pages` und erstellt ein **GitHub Release** mit allen Plattform-Artefakten.

### Optionale Android-Release-Signierung (GitHub Secrets)
Standardmäßig baut `release.yml` ohne hinterlegte Secrets eine **Debug-APK** (`RobinRunner-Android-debug.apk`) mit temporärem Debug-Keystore, sodass dein privater Keystore lokal bleibt. Für signierte **Release-APKs** (`RobinRunner-Android-release.apk`) hinterlege später diese 3 Secrets unter **Settings → Secrets and variables → Actions**:

| Secret-Name | Wert |
| :--- | :--- |
| `ANDROID_KEYSTORE_BASE64` | Base64-kodierte `.keystore`- / `.jks`-Datei (`base64 -w 0 release.keystore`) |
| `ANDROID_KEYSTORE_USER` | Key-Alias im Keystore |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore-Passwort |

---

## Lizenz & Credits

- **3D-Assets:** [Kenney Mini-Forest Pack](https://kenney.nl/assets/mini-forest) ([CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)) sowie eigene Sternmünze (`coin-star.glb`)
- **Audio & Soundeffekte:** [Pixabay](https://pixabay.com/) ([Pixabay-Inhaltslizenz](https://pixabay.com/service/license-summary/))
- **Lizenz:** [MIT-Lizenz](LICENSE)
