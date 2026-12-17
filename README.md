# Hidden Ones: The Unreadable

Godot 4.8 vertical slice of **Hidden Ones G04 — The Unreadable**, a tactile manuscript room-escape for iOS (iPhone/iPad).

A seventy-second leaf is still writing itself. You have three lights — VISIBLE, UV and RAKING — and two hands. Relight, rotate and magnify four living folios to lift every mark the manuscript left under the wrong eye, recover each leaf's line of translation, and find the key word that opens Chapter II.

## Run locally

Requires Godot 4.8 (standard build). Open the folder in Godot or run headless:

```bash
godot --headless --path . --import
godot --headless --path . -s res://tests/test_rules.gd
godot --headless --fixed-fps 60 --path . -s res://tests/test_playthrough.gd
```

Screenshots (needs Xvfb on Linux):

```bash
xvfb-run -a -s "-screen 0 720x1280x24" godot --path . --rendering-driver opengl3 --audio-driver Dummy -s res://scripts/capture_shots.gd -- --capture
UNREADABLE_SHOT_DIR=$PWD/shots-tall xvfb-run -a -s "-screen 0 1320x2868x24" godot --path . --resolution 1320x2868 --rendering-driver opengl3 --audio-driver Dummy -s res://scripts/capture_shots.gd -- --capture
UNREADABLE_SHOT_DIR=$PWD/shots-ipad xvfb-run -a -s "-screen 0 2100x2800x24" godot --path . --resolution 2064x2752 --rendering-driver opengl3 --audio-driver Dummy -s res://scripts/capture_shots.gd -- --capture
python3 tools/make_store_shots.py shots-tall shots-ipad store/shots
```

## How to play

- **VISIBLE** light shows the warm parchment. **UV** wakes hidden watermarks and binding threads in cold indigo and mint. **RAKING** light rakes across the page so embossed relief marks cast highlights and shadows.
- **Tap** a glowing mark to lift it from the leaf. Some marks only answer UV, some only answer raking light. Some wait upside down; one waits until you zoom in.
- **Drag** the leaf, or press **ROTATE**, to turn it. **Pinch**, or use **− / +**, to magnify between 0.85× and 2.4×.
- Sequences reset if the order slips, but **HINT** always costs nothing and nothing is timed.
- Read all four leaves to recover the Chapter I translation and its key word. Every lifted mark and view change is saved immediately — close the app mid-sequence and **CONTINUE** restores the exact leaf, light, rotation, zoom and partial progress.

## Project layout

- `scripts/folio_data.gd` — content and tuning: chapter outline, four Chapter I folios, 17 interaction points, lights, zoom limits, translation, hints.
- `scripts/folio_state.gd` — deterministic pure rules: lights, rotation, zoom, tap/sequence/choice resolution, hints, serialization and dirty-data sanitising.
- `scripts/meta_state.gd` — JSON v1 save: comfort settings, how-to flag, chapter ledger, mid-reading snapshot, lifetime lift/wrong counters.
- `scripts/paper_view.gd` — fully procedural `_draw()` parchment, ink growth, UV/raking palettes, relief marks, binding thread, wax seal, and multi-touch drag/pinch gestures.
- `scripts/main.gd` — scene shell: reading HUD, dock, overlays (menu, how-to, settings, pause, hint, leaf read, chapter complete), audio and flow.
- `scripts/capture_shots.gd` — deterministic 13-shot screenshot lane (phone, tall iPhone, iPad).
- `tests/test_rules.gd` — 538 pure-rules checks. `tests/test_playthrough.gd` — real-scene integration checks through the complete Chapter I.
- `tools/gen_assets.py` — icon and WAV generator. `tools/make_store_shots.py` — 6 iPhone + 6 iPad store canvases.
- `index.html`, `privacy.html`, `support.html` — GitHub Pages site (English only).

## iOS export

`export_presets.cfg` is configured for Godot 4.8 iOS: bundle `com.lixing.hiddenones.unreadable`, team `98KA35Y747`, min iOS 16.0, arm64, export project only. Signing/archive/upload reuses the `xcode-27` archive workflow pattern used for the earlier Hidden Ones titles.

## Links

- Repository: https://github.com/lm203688/unreadable
- Landing / privacy / support: https://lm203688.github.io/unreadable/

## Design & scope

See [GDD.md](GDD.md). M0 delivered the complete playable Chapter I vertical slice: four folios, three lights, rotate/zoom touch controls, 17 marks, mid-state saves, procedural paper and ink, tests, CI and store screenshots. GitHub Actions `godot-ci` passed import, both test suites (538 rules + 253 playthrough checks), three screenshot resolutions and store composition; GitHub Pages serves the English landing, privacy and support pages with HTTP 200. The App Store Connect record and submission are next, after the M1 content pass expands the book to six chapters.