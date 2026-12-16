<div align="center">

![RECOIL — The rIQ](store_assets/feature_graphic_1024x500.png)

# RECOIL — The rIQ

**1 Law. Equal & Opposite Physics. Pure Minimalist Strategy.**

[![Play Store](https://img.shields.io/badge/Google_Play-RECOIL-black?style=for-the-badge)](https://play.google.com/store/apps/details?id=com.undooming.recoil)
[![Latest APK](https://img.shields.io/badge/Download-Android_APK-d63838?style=for-the-badge)](../../releases/latest)
[![Leaderboard](https://img.shields.io/badge/Web-recoilpuzzle.web.app-111111?style=for-the-badge)](https://recoilpuzzle.web.app)

</div>

---

Every arrow obeys **Newton's 3rd Law (`Equal & Opposite Kick`)**:
1. **Clear Runway Ahead** — Nothing can block the arrow's nose to the board edge.
2. **Solid Traction Behind** — Another tile must touch `1` cell behind its tail to kick off. Lone arrows in open space have zero traction!

---

## 8 Tactile Mechanics

| Mechanic | Behavior |
| :--- | :--- |
| **Arrow & Pair Kick** | Fires forward and kicks its rear neighbor 1 cell back. Opposite tail-to-tail arrows launch together cleanly. |
| **Twin-Shot (`2×`)** | Fires forward once and flips **180° in place** for a second counter-shot. |
| **Steel Bumper (`#`)** | Immovable iron anchor — kick off from any angle without sliding or breaking. |
| **Fragile Glass (`X`)** | Shatters on kick-off or when smashed into by a recoiling block. |
| **Reinforced Ice (`2`)** | Two-hit crystal: 1st hit cracks it into Fragile Glass; 2nd hit shatters it. |
| **Bomb Core (`*`)** | Triggers a 4-way shockwave pushing adjacent arrows outward and shattering glass. |
| **Rotator Gear (`↻` / `↺`)** | Spins orthogonally adjacent arrows **90° CW or CCW** on kick-off. |
| **Quantum Portals (`A ↔ B`)** | Warps any recoiling or Bomb-blasted arrow straight out its matching twin Portal. |

---

## Features & Modes

- **Playable Sandbox Guide (`8/8`)** — Interactive mini-boards right inside How to Play so you learn every tile by tapping it live.
- **Zen Studio Canvas** — Minimalist header, dot-matrix architectural board, responsive **REX** companion, 3-voice generative chord audio, and a one-tap **Zen Canvas** focus toggle.
- **75 Hand-Crafted & Solver-Verified Stages (`8 Chapters`)** — *First Impulse* through *Folded Space*.
- **Daily & Extreme Challenges** — Shared global daily boards with streak tracking.
- **Weekly 5-Stage Gauntlet (`WEEK-`)** — Refreshed every week from *Warmup* to *Apex*.
- **`∞ Endless` & `Mega Grid` (`10×10` / `12×12`)** — Pinch/scroll zoom up to `3.2×`, blind-tap trap validation, and marathon boards.
- **Seed & Creator Studio (`RCUST-`)** — Shareable deterministic puzzle codes and an in-game level editor with live BFS verification.
- **`VS` Race (`2–4` Players)** — Live simultaneous seed races over LAN (`ENet`) or relay (`server/recoil_relay.py`).
- **True Recoil IQ (`rIQ`) & Global Cloud Ladder** — Skill/speed scoring, unique handle claiming, rival ladder, and cross-device sync via [recoilpuzzle.web.app](https://recoilpuzzle.web.app).
- **10 Ink & Paper Palettes** — Light & Dark adaptive themes including *Ink Paper*, *Chalk Slate*, *Blueprint*, *Warm Kraft*, *Phosphor CRT*, *OLED Pure*, *Sakura Ink*, and *Gold Obsidian*.

---

## Running Locally & Tests (Godot 4.7.2)

1. Open the project folder in **Godot 4.7.2** (`project.godot`).
2. To run the headless verification suite (`75` Campaign stages, `30` Endless boards, `8` Playable Guide sandboxes, trap density & UI smoke tests):

```bash
godot --headless --path . res://tests/TestSolver.tscn
```

To build for Android, duplicate your local Godot Android export preset (`export_presets.cfg`, excluded from git to keep signing keystores private) and configure your keystore credentials locally.

---

## Community & Downloads

- **Android APK:** [Latest GitHub Release](../../releases/latest)
- **Google Play:** [RECOIL on Play Store](https://play.google.com/store/apps/details?id=com.undooming.recoil)
- **Global Leaderboard & Sync:** [recoilpuzzle.web.app](https://recoilpuzzle.web.app)
- **Community / Testers:** `themadbrogrammers@googlegroups.com`
