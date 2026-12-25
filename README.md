<p align="center"><img src="docs/assets/icon-256.png" width="128" height="128" alt="LilBuddy icon"></p>

<h1 align="center">LilBuddy</h1>

<p align="center">A tiny pixel-art desktop pet that lives in your MacBook's notch and walks along its edge.<br>
A free, open-source menu bar app for MacBooks with a notch.</p>

<p align="center">
  <a href="https://github.com/rafabittt/lilbuddy/releases/latest/download/LilBuddy.dmg"><b>Download LilBuddy.dmg</b></a> ·
  <a href="https://rafabitt.com.br/lilbuddy/">Website</a> ·
  <a href="README.pt-BR.md">Português</a>
</p>

<p align="center"><img src="docs/assets/mascots.png" width="360" alt="The three LilBuddy pets (cat, robot and frog) in their four walking frames, on a dark and on a light background"></p>

LilBuddy puts a little friend around the notch at the top of your screen. It walks down the left side of the notch, across the bottom and up the right side, takes a short break at each end and walks back. That's it: no windows, no notifications, nothing to set up.

- **Three pets.** Gatinho (an orange cat), Robozinho (a blue robot) and Sapinho (a green frog). Pick one in the menu bar menu.
- **Stays out of the way.** Clicks go straight through it, so it never blocks what's under it.
- **Takes a break when your Mac is busy.** When the CPU stays at 85% or more, the pet fades out, and it comes back when the CPU drops below 80%. You can turn this off in the menu.
- **Opens when you log in.** You can turn this off in the menu too.

> **The app's interface is in Brazilian Portuguese for now.** This README and the website are in English.

## Requirements

- A Mac with Apple Silicon. Every MacBook with a notch has it: the notch arrived with the 14-inch and 16-inch MacBook Pro in 2021 and the MacBook Air with M2 in 2022.
- macOS 13 Ventura or newer.

## Install

1. Download [LilBuddy.dmg](https://github.com/rafabittt/lilbuddy/releases/latest/download/LilBuddy.dmg).
2. Open it and drag LilBuddy to Applications.
3. Open LilBuddy. The pet shows up at the notch and a small head icon appears in the menu bar.

The app is signed with a Developer ID and notarized. It checks for updates by itself (Sparkle) and you can also use **Procurar atualizações…** in its menu.

## The menu

| Item | What it does |
|---|---|
| Mascote | Choose the pet: Gatinho, Robozinho or Sapinho |
| Pausar com a CPU acima de 85% | Hide the pet while the CPU is busy (on by default) |
| Abrir ao ligar o Mac | Open LilBuddy when you log in (on by default) |
| Procurar atualizações… | Check for a new version |
| Sair do LilBuddy | Quit |

## Privacy

LilBuddy needs no permissions. No account, no analytics, no telemetry. The only network request is the update check, which downloads the update feed from this GitHub repository.

## Status and known limits

This is an early release (0.1). Please read before relying on it:

- **Tested** on one MacBook Pro with Apple Silicon and a notch: notch detection, the full walk with all three pets, the pause under heavy CPU load and the login item being registered.
- **Not tested yet:** opening after a real restart, clicking each menu item, a second screen or an external display, full-screen apps, Macs without a notch (LilBuddy draws a virtual notch in the middle of the menu bar there), older macOS versions, and long use on battery.

Bug reports are welcome in [Issues](https://github.com/rafabittt/lilbuddy/issues).

## Uninstall

1. In the menu, turn off **Abrir ao ligar o Mac**, then choose **Sair do LilBuddy**.
2. Drag LilBuddy from Applications to the Trash.
3. Optional: `defaults delete br.lilbuddy.app` removes its settings.

## Build from source

```bash
git clone https://github.com/rafabittt/lilbuddy.git
cd lilbuddy
swift test          # core tests
./build.sh --run    # builds LilBuddy.app (ad-hoc signed) and opens it
```

Handy flags with the debug build:

```bash
swift build
.build/debug/LilBuddy --print-notch                 # prints the detected notch and quits
.build/debug/LilBuddy --snapshot mascots.png        # draws the sheet with every pet
open LilBuddy.app --args --debug                    # outlines the window (red) and the notch (green)
```

Want to draw a new pet? See [CONTRIBUTING.md](CONTRIBUTING.md).

`scripts/release.sh` builds the signed, notarized DMG and updates `appcast.xml` (needs the maintainer's certificate and keys).

## More free apps

Other free, open-source Mac apps by the same author: [rafabitt.com.br](https://rafabitt.com.br/).

## License

[MIT](LICENSE). Made by [Rafael Bittencourt](https://github.com/rafabittt) · **by rafabittt**.

If LilBuddy makes you smile, a ⭐ on GitHub helps other people find it.
