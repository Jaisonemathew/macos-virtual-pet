# DesktopPet

A native macOS desktop companion app built with **SwiftUI**, **AppKit**, and **AVFoundation**. Spawn adorable animated pets that wander across your screen, interact with each other, chase your cursor, and react to your touch with synthesized animal voices.

![DesktopPet Lineup](screenshots/pets-lineup.png)

---

## Meet the 6 Pets

| Pet | Name | Species | Favorite Treat | Voice |
| :---: | :--- | :--- | :---: | :--- |
| 🐱 | **Mochi** | Cat | 🐟 | Expressive *m-e-o-w* |
| 🐕 | **Biscuit** | Shiba Inu | 🦴 | Snappy double *woof-woof!* |
| 🐰 | **Clover** | Bunny | 🥕 | Soft double *squeak* |
| 🦊 | **Rusty** | Fox | 🍇 | Playful *yip-yip!* |
| 🐧 | **Pebble** | Penguin | 🐟 | Nasal *noot-noot!* |
| 🐸 | **Sprout** | Frog | 🍓 | Bubbly *rib-bit!* croak |

Each pet also supports **4 color skins**: `Classic`, `Midnight`, `Pastel`, and `Golden`.

---

## Features

- **Transparent Floating Overlay**: Borderless, click-through-transparent `NSWindow` that floats above your apps across all macOS Spaces without cluttering the Dock (`LSUIElement = true`).
- **Multi-Pet & Social AI**: Spawn multiple pets (or all 6 at once) on your desktop—they autonomously walk over to greet each other, bounce together, play tag, share treats, and curl up for naps side-by-side.
- **Silky-Smooth Drag & Drop**: Pick up and drag any pet anywhere on screen using direct `NSEvent.mouseLocation` tracking, velocity-based spring tilt, and squash-and-stretch landing physics.
- **Vocal-Tract Pet Voices**: Real-time `AVAudioEngine` formant & glottal-pulse synthesis (no external audio assets required) when you click a pet, plus a global mute toggle.
- **Interactive Stats & Actions**: Directly adjust **Hunger**, **Happiness**, and **Energy** sliders, or trigger **Pet**, **Feed**, **Chase Cursor**, and **Nap / Wake**.
- **One-Click Hide/Show**: Use **Turn All Pets Off** in the menu bar to instantly hide all pets and pause their simulation loops, and **Turn Pets On** to bring them back.

---

## Menu Bar Controls

Click the `🐾` paw icon in the macOS menu bar (or right-click any pet) to manage your companions:

![Menu Bar Popover](screenshots/menu-bar.png)

---

## Requirements

- **macOS 14.0+** (Sonoma or later)
- **Swift 6.0+** / Xcode Command Line Tools

---

## Build & Run

### Build with Swift Package Manager
```bash
git clone https://github.com/Jaisonemathew/macos-virtual-pet.git
cd macos-virtual-pet
swift build -c release
```

### Run as a Native `.app` Bundle
```bash
mkdir -p build/DesktopPet.app/Contents/MacOS
cp .build/release/DesktopPet build/DesktopPet.app/Contents/MacOS/DesktopPet
chmod +x build/DesktopPet.app/Contents/MacOS/DesktopPet
open build/DesktopPet.app
```

*(Add a minimal `Contents/Info.plist` with `LSUIElement = true` if you want it to run as a menu-bar-only accessory app without a Dock icon.)*

---

## Project Structure

- `Package.swift` — Swift Package Manager manifest (`macOS .v14`, `swift-tools-version: 6.0`)
- `Sources/DesktopPet/DesktopPetApp.swift` — App entry point, `MenuBarExtra` popover UI, and `AppDelegate`
- `Sources/DesktopPet/PetModels.swift` — `PetSpecies`, `PetSkin`, `PetAction`, particles, and phrases
- `Sources/DesktopPet/PetViewModel.swift` — Autonomous AI loop, social interactions, cursor chasing, and drag physics
- `Sources/DesktopPet/PetCharacterView.swift` — SwiftUI vector character rendering, animations, and context menu
- `Sources/DesktopPet/PetWindowController.swift` — `PetManager` and transparent floating `NSWindow` controller
- `Sources/DesktopPet/PetSoundEngine.swift` — `AVFoundation` glottal-pulse + dual-formant vocal synthesizer
