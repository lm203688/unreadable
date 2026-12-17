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

## M0 content — Chapter I: The Wet Ink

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

### Planned full book (6 chapters × 4 folios, ~24 folios / ~120 marks)

- I — **The Wet Ink** (playable in M0): visible, UV and raking ink; key word **SPINE**.
- II — **The Spine Reads** (locked outline; key word gate from Chapter I): the book reads the reader back.
- III — **A Hand in the Gutter** (locked outline): marginalia in another hand.
- IV — **The Palimpsest** (locked outline): older writing under the surface.
- V — **What the Vellum Remembers** (locked outline): the page as a living material.
- VI — **The Last Blank Leaf** (locked outline): the only page that was never written.

Chapter II is intentionally not bound in the M0 preview; the chapter-complete card says so and records `SPINE` as the key. M1 will bind chapters II–VI, expanding each chapter to the same four-folio, seventeen-ish-mark structure while preserving existing saves.

## Art & audio

Everything on the desk and page is procedural `_draw()` in `scripts/paper_view.gd`: radial desk glow, dust motes, parchment fibres, stains and ruled manuscript lines, gutter punch holes, folded corner, ink blobs with multi-frequency edge noise and satellite droplets, UV watermark blobs, embossed relief pips with highlight/shadow crescents, glowing binding thread with arrowheads and start double-rings, fitted gold lift rings, red wax seal, and leaf-number folio stamps. Ink growth runs ~1.15 s ease-out per mark; solved leaves can be inspected freely.

Three palette families: visible (warm brown parchment, sepia ink, amber accents), UV (deep indigo desk, violet-black page, mint-cyan marks and gold rings), raking (dark umber, amber wash and strong side highlights). `reduce_motion` disables drifting dust/ink growth animation; `high_contrast` strengthens borders and text contrast; `large_text` scales all UI text.

Audio is nine generated WAVs (`tools/gen_assets.py`): looping desk drone plus `lift`, `step`, `slip`, `solve`, `turn`, `click`, `light`, `seal`. `sound_on` mutes both drone and SFX.

## UI & screens

- **Title menu:** series kicker, `THE UNREADABLE`, subtitle, BEGIN/ CONTINUE leaf / REVIEW CHAPTER I, HOW TO READ, SETTINGS, chapter line, "No ads · No in-app purchases · Plays offline".
- **Reading HUD:** chapter label, marks counter (`MARKS n/17`), folio title, MENU; caption/prompt strip; first dock row VISIBLE / UV / RAKING (or SPINE / SPINDLE / SPENT during choice); second dock row − / + / ROTATE / HINT / TURN › (or FINISH ›); footer gesture hint.
- **Overlays:** How to Read, Settings (Reduce Motion, High Contrast, Large Text, Sound), Pause (Resume, How to Read, Settings, Save & Return to Title), Hint, Leaf Read, Chapter Complete.
- **Touch & desktop:** multi-touch drag rotation, two-finger pinch zoom, `InputEventMagnifyGesture` for trackpad pinch, mouse drag/click via `emulate_touch_from_mouse`; all buttons have explicit press handlers. Viewport is 360×640 logical with expand aspect, designed for phone and iPad.

## Save format

JSON v1 at `user://unreadable_save.json` (separate `capture` and `test` paths for CI):

- `settings`: `reduce_motion`, `high_contrast`, `large_text`, `sound_on`.
- `seen_howto`, `chapters_completed`, `chapter_keys` (`"ch1": "SPINE"`).
- `reading`: full `FolioState.serialize()` snapshot — `version`, `chapter_id`, `folio_index`, `light`, `rotation`, `zoom`, `chapter_key`, `chapter_complete`, `folio_states` (per-folio found keys, sequence, phase, choice, wrong count).
- `total_lifts`, `total_wrong`.

`FolioState.load_dict()` sanitises anything unexpected: clamps folio index, rejects invalid light/zoom, normalises rotation, drops unknown mark ids or out-of-order sequence entries, recomputes `chapter_complete`, and falls back to defaults on malformed data. `MetaState.load_save()` resets defaults and accepts only correctly typed values from disk.

## M0 acceptance (delivered)

- 538 pure-rules checks in `tests/test_rules.gd` cover data integrity, every folio solution path, wrong-order/wrong-word resets, hints, dirty save sanitising and meta persistence.
- Real-scene playthrough in `tests/test_playthrough.gd` drives title → how-to gate → reading → all four folios via synthetic touch events → translation card → pause/settings → save & continue persistence.
- 13 screenshots captured at 720×1280 (phone), 1320×2868 (tall iPhone) and 2064×2752 (iPad 13"); 6 iPhone + 6 iPad store canvases composed by `tools/make_store_shots.py`.
- GitHub Actions `godot-ci` run `50017827088` passed import, both test suites (538 rules + 253 playthrough checks), all three screenshot passes and store composition; GitHub Pages serves the English landing, privacy and support pages at `https://lm203688.github.io/unreadable/` (all 200).
- Repository: `lm203688/unreadable`, branch `main`, commit `56649ba`.

## Next steps (after M0 sign-off)

1. **M1 content pass:** bind Chapters II–VI (20 additional folios, ~100 additional marks) reusing the same deterministic rule types plus 2–3 new tactile mechanics (fold-out plate, mirror/verso reading, cut-edge alignment), while keeping every new save field optional.
2. **Platform pass:** create App Store Connect record (bundle `com.lixing.hiddenones.unreadable`, SKU `HIDDEN04UNREADABLE`), $4.99 price, 174-region supply excluding mainland China, App Privacy "No Data Collected", 6+6 screenshots, review notes, iOS archive workflow, TestFlight, submission.
3. Keep the in-app copy honest until M1 ships: the preview tells readers Chapter II is not yet bound.