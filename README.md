# Hidden Ones: The Unreadable

Godot 4.8 game **Hidden Ones G04 — The Unreadable**, a tactile manuscript room-escape for iOS (iPhone/iPad): six chapters, 24 folios and 102 hidden marks.

A seventy-second leaf is still writing itself. You have three lights — VISIBLE, UV and RAKING — and two hands. Relight, rotate and magnify four living folios per chapter across six chapters to lift every mark the manuscript left under the wrong eye, recover each leaf's line of translation, and find the key words that open the rest of the book.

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
- Read all four leaves of a chapter to recover its translation and key word; that word opens the next chapter. Every lifted mark and view change is saved immediately — close the app mid-sequence and **CONTINUE** restores the exact leaf, light, rotation, zoom and partial progress.
- **CHAPTERS** opens a contents list from the title or pause menu. Chapters unlock in order, completed chapters can be revisited, and every chapter keeps its own snapshot so switching chapters never loses progress.

## Project layout

- `scripts/folio_data.gd` — content and tuning: six chapters × four folios, 102 interaction points, key words, translations, lights, zoom limits, hints.
- `scripts/folio_state.gd` — chapter-aware deterministic pure rules: lights, rotation, zoom, tap/sequence/choice resolution, hints, review state, serialization and dirty-data sanitising.
- `scripts/meta_state.gd` — JSON v1 save: comfort settings, how-to flag, chapter ledger, per-chapter snapshots, current reading snapshot, lifetime lift/wrong counters.
- `scripts/paper_view.gd` — fully procedural `_draw()` parchment, ink growth, UV/raking palettes, relief marks, binding thread, wax seal, and multi-touch drag/pinch gestures.
- `scripts/main.gd` — scene shell: reading HUD, dock, overlays (menu, how-to, settings, pause, hint, chapters, leaf read, chapter complete), audio and multi-chapter flow.
- `scripts/capture_shots.gd` — deterministic 21-shot screenshot lane covering all six chapters, contents overlay and final card (phone, tall iPhone, iPad).
- `tests/test_rules.gd` — 2,386 pure-rules checks across all six chapters, chapter snapshots, legacy saves and sanitising. `tests/test_playthrough.gd` — 372 real-scene integration checks through Chapter I, Chapter II, contents/review, cross-chapter snapshots, Chapter IV and Chapter VI.
- `tools/gen_assets.py` — icon and WAV generator. `tools/make_store_shots.py` — 6 iPhone + 6 iPad store canvases.
- `index.html`, `privacy.html`, `support.html` — GitHub Pages site (English only).

## iOS export

`export_presets.cfg` is configured for Godot 4.8 iOS: bundle `com.lixing.hiddenones.unreadable`, team `98KA35Y747`, min iOS 16.0, arm64, export project only. Signing/archive/upload reuses the `xcode-27` archive workflow pattern used for the earlier Hidden Ones titles.

## Links

- Repository: https://github.com/lm203688/unreadable
- Landing / privacy / support: https://lm203688.github.io/unreadable/

## Design & scope

See [GDD.md](GDD.md). M0 delivered the Chapter I vertical slice; M1 binds the full six-chapter book: 24 folios, 102 marks, three lights, rotate/zoom touch controls, per-chapter snapshots, contents/review navigation, six translations and key words, procedural paper and ink, six-chapter tests, CI and store screenshots. GitHub Actions `godot-ci` runs import, both test suites (2,386 rules + 372 playthrough checks), all three screenshot resolutions and store composition; GitHub Pages serves the English landing, privacy and support pages. The App Store Connect record and submission are next.