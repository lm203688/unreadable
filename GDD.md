# Hidden Ones: The Unreadable (G04) — GDD

**One-liner:** A tactile manuscript room-escape. Four living folios per chapter, three lights (visible, ultraviolet, raking), and a page you can turn and magnify in your hands. Lift every hidden mark, recover the chapter's translation, and find the key word that opens the next chapter.

**Platform & business:** Godot 4.8 (GL Compatibility) → iOS 16+, iPhone/iPad, English only, $4.99 planned one-time purchase, no ads/IAP/accounts, offline, mainland China excluded from supply.

## Pillars

1. **The page is the room.** There are no inventory grids or dialogue trees. Every puzzle is a single physical manuscript leaf: ink blooms, relief catches grazing light, thread runs through binding holes, and a wax seal closes a solved leaf.
2. **Three lights, three ways of seeing.** Visible light shows warm parchment and the everyday ink. UV turns the page deep indigo and wakes mint-cyan watermarks, invisible letters and a glowing binding thread. Raking light throws an amber wash and sculpts embossed marks from highlights and shadows. A mark hidden under one light is simply not there under another.
3. **Hands on the paper.** Drag to rotate the leaf, pinch or tap − / + to magnify from 0.85× to 2.4×. Some marks need the leaf turned upside down; one watermark only resolves when magnified. Rotation tolerance is ±24°, so near enough feels intentional.
4. **Nothing is timed and nothing is lost.** Wrong sequence? It slips and resets, with a soft slip cue and a counter. Hints cost nothing. Every intermediate state — light, angle, zoom, lifted marks, partial sequence, pending choice — is saved as it changes.

## Core loop

- Enter a leaf: read the prompt, choose a light, inspect the page.
- Some marks glow when visible under the right light/angle/zoom. Tapping a mark that is not visible gives a specific nudge: wrong light, wrong angle, too small, still hidden, nothing there.
- **Solution types:**
  - **collect_all** — lift every required mark; the last one solves the leaf.
  - **sequence** — lift marks in the right order. A wrong next mark resets the sequence but leaves the leaf unsolved and keeps a wrong-tap count.
  - **collect_then_choice** — lift every letter, then choose the word they spell from three candidates. A wrong word resets the choice while all letters remain lifted.
- Solving opens the **Leaf Read** card with that leaf's fragment line. Choose **TURN THE LEAF** or **KEEP LOOKING**.
- After the fourth leaf, **READ THE TRANSLATION** opens the chapter card: four fragment lines gathered into the chapter translation, the **KEY WORD**, and what it opens next.
- **REVIEW THE LEAVES** lets the reader revisit solved folios; the chapter state stays complete.

## Content — six chapters, 24 folios, 102 marks

All six chapters are playable. Each chapter has four folios and 17 marks using the same four tactile leaf patterns: a UV watermark leaf (`collect_all`, three watermarks, one requiring zoom ≥ 1.35×), a raking-light relief leaf (`sequence`, four pips at 90°/180°/270° rotation), a UV binding-thread leaf (`sequence`, five gutter holes in a chapter-specific order), and a three-light letter leaf (`collect_then_choice`, five letters spelling the chapter key word, with three candidate words). Chapters IV and VI add an extra rotation gate to one letter: the visible letter D in Chapter IV needs half a turn, and the raking letter A in Chapter VI needs a quarter turn.

| Chapter | Title | Key word | Relief angle | Thread order | Letter twist |
|---|---|---|---|---|---|
| I | The Wet Ink | SPINE | 180° | 2→4→1→5→3 | — |
| II | The Spine Reads | BOUND | 90° | 4→1→5→2→3 | — |
| III | A Hand in the Gutter | VOICE | 270° | 5→2→4→1→3 | — |
| IV | The Palimpsest | UNDER | 180° | 3→1→4→2→5 | D needs 180° turn |
| V | What the Vellum Remembers | FLESH | 90° | 1→4→2→5→3 | — |
| VI | The Last Blank Leaf | BLANK | 270° | 2→5→3→1→4 | A needs 90° turn, raking |

Folio leaf numbering runs continuously from 1v to 24v: chapter I 1v–4v, II 5r–8v, III 9r–12v, IV 13r–16v, V 17r–20v, VI 21r–24v. Each chapter's four translation lines are shown on its completion card, and its key word opens the next chapter. Chapter VI closes the book instead of opening a next chapter.

### Chapter I: The Wet Ink

Key word: **SPINE**. 4 folios, 17 marks. Translation lines:

1. *Ink outlives its hand.*
2. *The binder turned the leaf, not the reader.*
3. *Every thread ends at the spine.*
4. *What is written is not a warning. It is an invitation.*

| Folio | Title | Light & view | Interactions | Rule | Fragment |
|---|---|---|---|---|---|
| 1v | First Stain | UV; zoom ≥ 1.35× for the third mark | 3 watermarks: I `(0.27,0.30)`, II `(0.73,0.43)`, III `(0.225,0.735)` | collect_all | Ink outlives its hand. |
| 2r | The Margin Bites | Raking; leaf at ~180° (±24°) | 4 relief marks with 1–4 pips: 1 `(0.25,0.73)`, 2 `(0.24,0.27)`, 3 `(0.75,0.72)`, 4 `(0.76,0.29)` | sequence `1→2→3→4` | The binder turned the leaf, not the reader. |
| 3r | The Binding Remembers | UV | 5 binding holes down the gutter at x=0.10, y=0.16/0.33/0.50/0.67/0.84 | sequence `2→4→1→5→3` | Every thread ends at the spine. |
| 4v | What the Ink Wants | S visible `(0.25,0.31)`, P UV `(0.71,0.26)`, I visible `(0.50,0.50)`, N UV `(0.27,0.70)`, E raking `(0.73,0.72)` | 5 ink letters across three lights | collect_then_choice: `SPINE / SPINDLE / SPENT` | What is written is not a warning. It is an invitation. |

### Full book (all six chapters playable)

- I — **The Wet Ink**: visible, UV and raking ink; key word **SPINE**.
- II — **The Spine Reads**: the book reads the reader back; key word **BOUND**.
- III — **A Hand in the Gutter**: marginalia in another hand; key word **VOICE**.
- IV — **The Palimpsest**: older writing under the surface; key word **UNDER**.
- V — **What the Vellum Remembers**: the page as a living material; key word **FLESH**.
- VI — **The Last Blank Leaf**: the only page that was never written; key word **BLANK**.

Chapters unlock in order as the previous chapter's key is recovered. The title and pause menus expose a CHAPTERS contents overlay listing each chapter as READ, in-progress LEAF xx, OPEN or LOCKED; locked rows are disabled. Each chapter keeps its own snapshot in the save file, so reviewing an earlier chapter never overwrites unfinished progress in a later one. Legacy M0 saves without `chapter_index` or `chapter_snapshots` load as Chapter I and seed snapshots from the old `reading` field.

## Art & audio

Everything on the desk and page is procedural `_draw()` in `scripts/paper_view.gd`: radial desk glow, dust motes, parchment fibres, stains and ruled manuscript lines, gutter punch holes, folded corner, ink blobs with multi-frequency edge noise and satellite droplets, UV watermark blobs, embossed relief pips with highlight/shadow crescents, glowing binding thread with arrowheads and start double-rings, fitted gold lift rings, red wax seal, and leaf-number folio stamps. Ink growth runs ~1.15 s ease-out per mark; solved leaves can be inspected freely.

Three palette families: visible (warm brown parchment, sepia ink, amber accents), UV (deep indigo desk, violet-black page, mint-cyan marks and gold rings), raking (dark umber, amber wash and strong side highlights). `reduce_motion` disables drifting dust/ink growth animation; `high_contrast` strengthens borders and text contrast; `large_text` scales all UI text.

Audio is nine generated WAVs (`tools/gen_assets.py`): looping desk drone plus `lift`, `step`, `slip`, `solve`, `turn`, `click`, `light`, `seal`. `sound_on` mutes both drone and SFX.

## UI & screens

- **Title menu:** series kicker, `THE UNREADABLE`, subtitle, dynamic primary CTA (BEGIN READING / CONTINUE · CH II · LEAF 5r / READ CHAPTER II / REVIEW CHAPTER VI), HOW TO READ, SETTINGS, `CHAPTERS · n/6 READ`, footer `SIX CHAPTERS · 24 FOLIOS · 102 MARKS`, "No ads · No in-app purchases · Plays offline".
- **Reading HUD:** chapter label (`CHAPTER II · THE SPINE READS`), marks counter (`MARKS n/17` for the active chapter), folio title, MENU; caption/prompt strip; first dock row VISIBLE / UV / RAKING (or the active chapter's three reading choices during a letter choice); second dock row − / + / ROTATE / HINT / TURN › (or FINISH ›); footer gesture hint.
- **Overlays:** How to Read, Settings (Reduce Motion, High Contrast, Large Text, Sound), Pause (Resume, Chapters, How to Read, Settings, Save & Return to Title), Contents, Hint, Leaf Read, Chapter Complete. Chapter Complete shows the active chapter's translation/key word and, for chapters I–V, `TURN TO CHAPTER [next] ›`, `REVIEW THE LEAVES` and `RETURN TO TITLE`; chapter VI ends with `RETURN TO TITLE` and `REVIEW THE LEAVES`.
- **Touch & desktop:** multi-touch drag rotation, two-finger pinch zoom, `InputEventMagnifyGesture` for trackpad pinch, mouse drag/click via `emulate_touch_from_mouse`; all buttons have explicit press handlers. Viewport is 360×640 logical with expand aspect, designed for phone and iPad.

## Save format

JSON v1 at `user://unreadable_save.json` (separate `capture` and `test` paths for CI):

- `settings`: `reduce_motion`, `high_contrast`, `large_text`, `sound_on`.
- `seen_howto`, `chapters_completed`, `chapter_keys` (e.g. `"ch1": "SPINE"`, `"ch2": "BOUND"`).
- `chapter_snapshots`: map of chapter id to that chapter's full `FolioState.serialize()` snapshot, so each unlocked chapter keeps its own partial progress.
- `reading`: full snapshot of the most recently open chapter — `version`, `chapter_index`, `chapter_id`, `folio_index`, `light`, `rotation`, `zoom`, `chapter_key`, `chapter_complete`, `folio_states` (per-folio found keys, sequence, phase, choice, wrong count).
- `total_lifts`, `total_wrong`.

`FolioState.load_dict()` sanitises anything unexpected: recovers `chapter_index` (falling back to `chapter_id` for legacy saves, then Chapter I), clamps folio index, rejects invalid light/zoom, normalises rotation, drops unknown mark ids or out-of-order sequence entries, recomputes `chapter_complete`, and falls back to defaults on malformed data. `MetaState.load_save()` resets defaults and accepts only correctly typed values from disk; unknown chapter snapshot fields are ignored safely.

## M0 + M1 acceptance (delivered)

- **M0** delivered the Chapter I vertical slice: four folios, three lights, rotate/zoom touch controls, 17 marks, mid-state saves, procedural paper and ink, tests, CI and store screenshots.
- **M1** binds the full six-chapter book: 20 additional folios / 85 additional marks (total 24 folios, 102 marks), chapter-specific relief angles and thread orders, rotation-gated letters in Chapters IV and VI, dynamic choice labels, chapter unlock ledger, per-chapter snapshots, contents/review navigation, legacy-save compatibility and updated English pages.
- `tests/test_rules.gd`: **2,386 checks** covering data integrity for all six chapters, every chapter solution path, chapter isolation, snapshot persistence, legacy saves, sanitising, hints and meta state.
- `tests/test_playthrough.gd`: **372 checks** driving the real scene through Chapter I, Chapter II, chapter contents/review, cross-chapter snapshot preservation, Chapter IV's rotation-gated letter and Chapter VI's final-card branch.
- **21 screenshots** captured at 720×1280 (phone), 1320×2868 (tall iPhone) and 2064×2752 (iPad 13"), one or more per chapter plus contents and final card; 6 iPhone + 6 iPad store canvases composed by `tools/make_store_shots.py`.
- GitHub Actions `godot-ci` runs import, both test suites, all three screenshot passes and store composition; GitHub Pages serves the English landing, privacy and support pages at `https://lm203688.github.io/unreadable/`.
- Repository: `lm203688/unreadable`, branch `main`.

## Next steps

1. **Platform pass:** create App Store Connect record (bundle `com.lixing.hiddenones.unreadable`, SKU `HIDDEN04UNREADABLE`), $4.99 price, 174-region supply excluding mainland China, App Privacy "No Data Collected", 6+6 screenshots, review notes, iOS archive workflow, TestFlight, submission.
2. Keep store copy and screenshots aligned with the six-chapter feature set as the platform pass proceeds.
