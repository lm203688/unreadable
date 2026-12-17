extends RefCounted
## Static content and tuning for Hidden Ones: The Unreadable (G04).
## Six chapters, 24 folios, 102 interactive marks. Chapter I keeps the exact
## M0 vertical-slice layout; chapters II-VI follow the same tactile grammar
## with different lights, rotations, threads and five-letter key words.

const TITLE := "The Unreadable"
const SERIES := "The Hidden Ones"
const PROJECT_TITLE := "Hidden Ones: The Unreadable"
const SAVE_VERSION := 1

const SHEET_W := 300.0
const SHEET_H := 430.0

const LIGHTS := ["visible", "uv", "raking"]
const LIGHT_LABELS := {"visible": "VISIBLE", "uv": "UV", "raking": "RAKING"}
const LIGHT_ACCENTS := {
	"visible": Color(0.93, 0.72, 0.41),
	"uv": Color(0.52, 0.90, 0.82),
	"raking": Color(0.96, 0.66, 0.37),
}

const ZOOM_MIN := 0.85
const ZOOM_MAX := 2.40
const ZOOM_STEP := 1.25
const ANGLE_TOL := 24.0

const THREAD_X := 0.10
const THREAD_YS := [0.16, 0.33, 0.50, 0.67, 0.84]

const CHAPTER_SPECS := [
	{
		"id": "ch1", "roman": "I", "title": "The Wet Ink",
		"tagline": "A leaf that refuses to dry.",
		"key_word": "SPINE",
		"translation": [
			"Ink outlives its hand.",
			"The binder turned the leaf, not the reader.",
			"Every thread ends at the spine.",
			"What is written is not a warning. It is an invitation.",
		],
		"choices": ["SPINE", "SPINDLE", "SPENT"],
		"leaves": ["1v", "2r", "3r", "4v"],
		"titles": ["First Stain", "The Margin Bites", "The Binding Remembers", "What the Ink Wants"],
		"prompts": [
			"Daylight shows only a warning. Something else is hiding in the grain.",
			"Raking light catches what ink cannot. The binder wrote upside down.",
			"Every hole still carries a thread. Only ultraviolet shows where it went.",
			"Three lights, five letters. Lift every mark the manuscript left under the wrong eye.",
		],
		"hints": [
			"Choose UV. Two watermarks bloom in plain sight. The third hides beside the gutter: zoom in with + until it can be read.",
			"Turn the leaf half a turn: tap ROTATE twice, or drag around the page. Then choose RAKING and tap the raised marks from one pip to four.",
			"Choose UV. Start at the double-knotted hole and follow the glowing thread, tapping each hole in the order the thread passes through.",
			"Use all three lights: VISIBLE, UV and RAKING. Tap each glowing letter, then choose the word the five letters spell.",
		],
		"success_notes": [
			"The watermarks gather into one line: Ink outlives its hand.",
			"The binder turned the leaf, not the reader.",
			"Every thread ends at the spine.",
			"The five letters settle into a word the manuscript has been waiting to say.",
		],
		"watermarks": [
			{"pos": Vector2(0.27, 0.30), "r": 0.078, "glyph": "I", "label": "First watermark", "min_zoom": 0.0},
			{"pos": Vector2(0.73, 0.43), "r": 0.068, "glyph": "II", "label": "Second watermark", "min_zoom": 0.0},
			{"pos": Vector2(0.225, 0.735), "r": 0.060, "glyph": "III", "label": "Gutter watermark", "min_zoom": 1.35},
		],
		"relief_angle": 180.0,
		"relief": [Vector2(0.25, 0.73), Vector2(0.24, 0.27), Vector2(0.75, 0.72), Vector2(0.76, 0.29)],
		"thread": ["h_2", "h_4", "h_1", "h_5", "h_3"],
		"letters": [
			{"glyph": "S", "pos": Vector2(0.25, 0.31), "lights": ["raking"]},
			{"glyph": "P", "pos": Vector2(0.71, 0.26), "lights": ["uv"]},
			{"glyph": "I", "pos": Vector2(0.50, 0.50), "lights": ["visible"]},
			{"glyph": "N", "pos": Vector2(0.27, 0.70), "lights": ["uv"]},
			{"glyph": "E", "pos": Vector2(0.73, 0.72), "lights": ["raking"]},
		],
	},
	{
		"id": "ch2", "roman": "II", "title": "The Spine Reads",
		"tagline": "Every binding opens from the inside.",
		"key_word": "BOUND",
		"translation": [
			"A knot is a sentence tied in thread.",
			"The spine reads every hand that opens it.",
			"What is bound together learns to listen.",
			"Turn the page and the page turns you.",
		],
		"choices": ["BOUND", "BONDS", "BLEND"],
		"leaves": ["5r", "6v", "7r", "8v"],
		"titles": ["The Knot Listens", "Beneath the Headband", "What the Thread Knows", "The Reader's Hand"],
		"prompts": [
			"UV wakes paired knots tied beneath the script. One sits low and very small.",
			"Raking light bares four blind stamps. The leaf is turned a quarter turn.",
			"The thread remembers an older path. UV shows where it doubled back.",
			"Five letters surface under three lights. What does the binding become when it reads?",
		],
		"hints": [
			"Choose UV. Two knots bloom in plain sight. The small knot near the gutter only resolves up close: zoom in with + until it can be read.",
			"Tap ROTATE once (a quarter turn), or drag the leaf. Choose RAKING, then lift the raised marks from one pip to four.",
			"Choose UV. Start at the double-knotted hole and follow the glowing arrows through all five holes.",
			"Use VISIBLE, UV and RAKING to lift all five letters, then choose the word the spine is spelling.",
		],
		"success_notes": [
			"The marks gather into one line: A knot is a sentence tied in thread.",
			"The spine reads every hand that opens it.",
			"What is bound together learns to listen.",
			"The five letters settle into one word the spine has been holding.",
		],
		"watermarks": [
			{"pos": Vector2(0.28, 0.27), "r": 0.078, "glyph": "I", "label": "Knot watermark", "min_zoom": 0.0},
			{"pos": Vector2(0.72, 0.46), "r": 0.068, "glyph": "II", "label": "Second knot", "min_zoom": 0.0},
			{"pos": Vector2(0.24, 0.72), "r": 0.060, "glyph": "III", "label": "Tiny knot", "min_zoom": 1.35},
		],
		"relief_angle": 90.0,
		"relief": [Vector2(0.26, 0.72), Vector2(0.25, 0.28), Vector2(0.74, 0.70), Vector2(0.75, 0.30)],
		"thread": ["h_4", "h_1", "h_5", "h_2", "h_3"],
		"letters": [
			{"glyph": "B", "pos": Vector2(0.26, 0.28), "lights": ["visible"]},
			{"glyph": "O", "pos": Vector2(0.72, 0.27), "lights": ["uv"]},
			{"glyph": "U", "pos": Vector2(0.73, 0.70), "lights": ["raking"]},
			{"glyph": "N", "pos": Vector2(0.50, 0.50), "lights": ["uv"]},
			{"glyph": "D", "pos": Vector2(0.28, 0.72), "lights": ["visible"]},
		],
	},
	{
		"id": "ch3", "roman": "III", "title": "A Hand in the Gutter",
		"tagline": "What the margin kept for itself.",
		"key_word": "VOICE",
		"translation": [
			"A second hand answered in the margin.",
			"It wrote the same word from the other side.",
			"Every gloss is a voice kept beside the text.",
			"The gutter is where two readers meet.",
		],
		"choices": ["VOICE", "VICES", "CHOIR"],
		"leaves": ["9r", "10v", "11r", "12v"],
		"titles": ["The Other Ink", "Marks in the Margin", "The Long Loop", "Two Hands, One Word"],
		"prompts": [
			"UV shows three marks in a hand that is not the scribe's. One is cramped small.",
			"Raking light finds four relief dots pressed into the outer margin. Turn the leaf three-quarters.",
			"UV shows a thread that starts at the bottom and refuses to go straight.",
			"Five letters, written by two hands under three lights.",
		],
		"hints": [
			"Choose UV and tap the three glowing margin blooms. The cramped third mark needs + to magnify before it can be read.",
			"Tap ROTATE three times (a three-quarter turn), choose RAKING, then lift the raised marks from one pip to four.",
			"Choose UV. Start at the double-knotted hole and follow the glowing arrows through all five holes.",
			"Use VISIBLE, UV and RAKING to lift the five letters, then choose the word the margin keeps repeating.",
		],
		"success_notes": [
			"The marks gather into one line: A second hand answered in the margin.",
			"It wrote the same word from the other side.",
			"Every gloss is a voice kept beside the text.",
			"The five letters settle into one word two hands can share.",
		],
		"watermarks": [
			{"pos": Vector2(0.26, 0.32), "r": 0.078, "glyph": "I", "label": "Margin watermark", "min_zoom": 0.0},
			{"pos": Vector2(0.74, 0.30), "r": 0.068, "glyph": "II", "label": "Second margin mark", "min_zoom": 0.0},
			{"pos": Vector2(0.73, 0.72), "r": 0.060, "glyph": "III", "label": "Cramped margin mark", "min_zoom": 1.35},
		],
		"relief_angle": 270.0,
		"relief": [Vector2(0.25, 0.70), Vector2(0.27, 0.29), Vector2(0.75, 0.72), Vector2(0.74, 0.30)],
		"thread": ["h_5", "h_2", "h_4", "h_1", "h_3"],
		"letters": [
			{"glyph": "V", "pos": Vector2(0.28, 0.30), "lights": ["visible"]},
			{"glyph": "O", "pos": Vector2(0.72, 0.28), "lights": ["raking"]},
			{"glyph": "I", "pos": Vector2(0.50, 0.50), "lights": ["uv"]},
			{"glyph": "C", "pos": Vector2(0.27, 0.71), "lights": ["visible"]},
			{"glyph": "E", "pos": Vector2(0.73, 0.72), "lights": ["uv"]},
		],
	},
	{
		"id": "ch4", "roman": "IV", "title": "The Palimpsest",
		"tagline": "Beneath the writing, older writing.",
		"key_word": "UNDER",
		"translation": [
			"One page can carry more than one time.",
			"The older hand shows through the newer ink.",
			"What was scraped away was never gone.",
			"Read under the page and the book opens.",
		],
		"choices": ["UNDER", "ORDER", "UNDUE"],
		"leaves": ["13r", "14v", "15r", "16v"],
		"titles": ["Scraped But Not Gone", "Four Nails Under", "The Second Binding", "What Lies Below"],
		"prompts": [
			"UV wakes three older marks beneath the newer text. One is almost rubbed away.",
			"Raking light exposes four early binding nails hidden by the new text. The leaf waits upside down.",
			"The first binding left its own thread beneath the second. UV shows the older line.",
			"Five letters surface under three lights. One hides on the underside of the turn.",
		],
		"hints": [
			"Choose UV and lift the three under-marks. The faint third mark only resolves when magnified with +.",
			"Turn the leaf half a turn (ROTATE twice), choose RAKING, then lift the raised marks from one pip to four.",
			"Choose UV. Start at the double-knotted hole and follow the arrows through all five holes.",
			"Use VISIBLE, UV and RAKING. One visible letter only answers when the leaf is turned half a turn; then choose the word beneath.",
		],
		"success_notes": [
			"The marks gather into one line: One page can carry more than one time.",
			"The older hand shows through the newer ink.",
			"What was scraped away was never gone.",
			"The five letters settle into one word from beneath the page.",
		],
		"watermarks": [
			{"pos": Vector2(0.26, 0.30), "r": 0.078, "glyph": "I", "label": "Under-mark", "min_zoom": 0.0},
			{"pos": Vector2(0.73, 0.50), "r": 0.068, "glyph": "II", "label": "Second under-mark", "min_zoom": 0.0},
			{"pos": Vector2(0.23, 0.73), "r": 0.060, "glyph": "III", "label": "Faint under-mark", "min_zoom": 1.35},
		],
		"relief_angle": 180.0,
		"relief": [Vector2(0.25, 0.73), Vector2(0.24, 0.29), Vector2(0.75, 0.71), Vector2(0.76, 0.30)],
		"thread": ["h_3", "h_1", "h_4", "h_2", "h_5"],
		"letters": [
			{"glyph": "U", "pos": Vector2(0.27, 0.30), "lights": ["visible"]},
			{"glyph": "N", "pos": Vector2(0.71, 0.28), "lights": ["uv"]},
			{"glyph": "D", "pos": Vector2(0.50, 0.52), "lights": ["visible"], "angles": [180.0]},
			{"glyph": "E", "pos": Vector2(0.73, 0.71), "lights": ["raking"]},
			{"glyph": "R", "pos": Vector2(0.28, 0.70), "lights": ["uv"]},
		],
	},
	{
		"id": "ch5", "roman": "V", "title": "What the Vellum Remembers",
		"tagline": "The page remembers being a living thing.",
		"key_word": "FLESH",
		"translation": [
			"Before it was a page, it was skin.",
			"The grain still remembers the animal.",
			"Flesh keeps what ink was taught to forget.",
			"Read with your hands and the page breathes.",
		],
		"choices": ["FLESH", "FRESH", "FLASK"],
		"leaves": ["17r", "18v", "19r", "20v"],
		"titles": ["Still Breathing", "Grain and Bone", "The Vein Tracks", "What the Skin Knows"],
		"prompts": [
			"UV lights three soft marks that rise like pores in living vellum. One sits very low.",
			"Raking light catches four ridges in the grain like knuckles under skin. One quarter-turn shows them.",
			"UV shows veins branching through the five binding holes like a second thread.",
			"Five letters lift from the grain under three lights.",
		],
		"hints": [
			"Choose UV and lift the three glowing marks. The smallest one sits low by the gutter and needs + to magnify.",
			"Tap ROTATE once (a quarter turn), choose RAKING, then lift the raised marks from one pip to four.",
			"Choose UV. Start at the double-knotted hole and follow the glowing arrows through all five holes.",
			"Use VISIBLE, UV and RAKING to lift all five letters, then choose the word the vellum remembers.",
		],
		"success_notes": [
			"The marks gather into one line: Before it was a page, it was skin.",
			"The grain still remembers the animal.",
			"Flesh keeps what ink was taught to forget.",
			"The five letters settle into one word the skin still knows.",
		],
		"watermarks": [
			{"pos": Vector2(0.29, 0.29), "r": 0.078, "glyph": "I", "label": "Pore watermark", "min_zoom": 0.0},
			{"pos": Vector2(0.70, 0.41), "r": 0.068, "glyph": "II", "label": "Second pore", "min_zoom": 0.0},
			{"pos": Vector2(0.24, 0.70), "r": 0.060, "glyph": "III", "label": "Low pore", "min_zoom": 1.35},
		],
		"relief_angle": 90.0,
		"relief": [Vector2(0.26, 0.70), Vector2(0.26, 0.29), Vector2(0.74, 0.71), Vector2(0.74, 0.28)],
		"thread": ["h_1", "h_4", "h_2", "h_5", "h_3"],
		"letters": [
			{"glyph": "F", "pos": Vector2(0.26, 0.30), "lights": ["visible"]},
			{"glyph": "L", "pos": Vector2(0.72, 0.29), "lights": ["uv"]},
			{"glyph": "E", "pos": Vector2(0.50, 0.50), "lights": ["raking"]},
			{"glyph": "S", "pos": Vector2(0.28, 0.71), "lights": ["visible"]},
			{"glyph": "H", "pos": Vector2(0.72, 0.72), "lights": ["uv"]},
		],
	},
	{
		"id": "ch6", "roman": "VI", "title": "The Last Blank Leaf",
		"tagline": "The only page that was never written.",
		"key_word": "BLANK",
		"translation": [
			"The last leaf was left empty on purpose.",
			"Nothing written there could be misread.",
			"It waits for a hand willing to answer.",
			"Close the book gently. It is still writing you.",
		],
		"choices": ["BLANK", "BLINK", "BLACK"],
		"leaves": ["21r", "22v", "23r", "24v"],
		"titles": ["The Quiet Page", "Nothing Pressed Here", "The Thread That Waits", "What You Will Write"],
		"prompts": [
			"The leaf looks blank. UV shows three pale marks where words almost were.",
			"Nothing was written here, yet raking light finds four shallow presses. Turn the leaf three-quarters.",
			"UV shows a loose thread waiting through all five holes, never tied off.",
			"The last five letters are not written yet. Lift them from light and grain.",
		],
		"hints": [
			"Choose UV and lift the three pale watermarks. The faintest mark near the gutter needs + to magnify.",
			"Tap ROTATE three times (a three-quarter turn), choose RAKING, then lift the pressed marks from one pip to four.",
			"Choose UV. Start at the double-knotted hole and follow the glowing arrows through all five holes.",
			"Use VISIBLE, UV and RAKING. Turn the leaf a quarter turn for one raking letter; then choose the word the blank leaf asks for.",
		],
		"success_notes": [
			"The marks gather into one line: The last leaf was left empty on purpose.",
			"Nothing written there could be misread.",
			"It waits for a hand willing to answer.",
			"The five letters settle into one word the blank leaf has kept for you.",
		],
		"watermarks": [
			{"pos": Vector2(0.27, 0.31), "r": 0.078, "glyph": "I", "label": "Pale mark", "min_zoom": 0.0},
			{"pos": Vector2(0.73, 0.32), "r": 0.068, "glyph": "II", "label": "Second pale mark", "min_zoom": 0.0},
			{"pos": Vector2(0.25, 0.72), "r": 0.060, "glyph": "III", "label": "Faintest mark", "min_zoom": 1.35},
		],
		"relief_angle": 270.0,
		"relief": [Vector2(0.25, 0.71), Vector2(0.26, 0.29), Vector2(0.74, 0.72), Vector2(0.75, 0.28)],
		"thread": ["h_2", "h_5", "h_3", "h_1", "h_4"],
		"letters": [
			{"glyph": "B", "pos": Vector2(0.26, 0.29), "lights": ["visible"]},
			{"glyph": "L", "pos": Vector2(0.72, 0.30), "lights": ["uv"]},
			{"glyph": "A", "pos": Vector2(0.50, 0.50), "lights": ["raking"], "angles": [90.0]},
			{"glyph": "N", "pos": Vector2(0.28, 0.72), "lights": ["visible"]},
			{"glyph": "K", "pos": Vector2(0.72, 0.70), "lights": ["uv"]},
		],
	},
]

static var CHAPTERS: Array = _build_chapters()
static var FOLIOS_BY_CHAPTER: Array = _build_folios()


static func _build_chapters() -> Array:
	var out: Array = []
	for spec in CHAPTER_SPECS:
		out.append({
			"id": str(spec["id"]),
			"roman": str(spec["roman"]),
			"title": str(spec["title"]),
			"tagline": str(spec["tagline"]),
			"folios": 4,
			"playable": true,
			"key_word": str(spec["key_word"]),
			"translation": (spec["translation"] as Array).duplicate(),
			"choices": (spec["choices"] as Array).duplicate(),
		})
	return out


static func _build_folios() -> Array:
	var all: Array = []
	var global_no := 0
	for c in range(CHAPTER_SPECS.size()):
		var spec: Dictionary = CHAPTER_SPECS[c]
		var key_word := str(spec["key_word"])
		var leaves: Array = spec["leaves"]
		var titles: Array = spec["titles"]
		var prompts: Array = spec["prompts"]
		var hints: Array = spec["hints"]
		var notes: Array = spec["success_notes"]
		var translation: Array = spec["translation"]
		var chapter_folios: Array = []
		for fi in range(4):
			global_no += 1
			var f := {
				"id": "folio_%d" % global_no,
				"leaf": str(leaves[fi]),
				"title": str(titles[fi]),
				"prompt": str(prompts[fi]),
				"hint": str(hints[fi]),
				"success_note": str(notes[fi]),
				"fragment": str(translation[fi]),
				"interactions": [],
				"solution": {},
				"thread": [],
			}
			if fi == 0:
				_build_watermark_folio(f, spec)
			elif fi == 1:
				_build_relief_folio(f, spec)
			elif fi == 2:
				_build_thread_folio(f, spec)
			else:
				_build_letter_folio(f, spec, key_word)
			chapter_folios.append(f)
		all.append(chapter_folios)
	return all


static func _build_watermark_folio(f: Dictionary, spec: Dictionary) -> void:
	var ids: Array = []
	var n := 0
	for wm in spec["watermarks"]:
		n += 1
		var id := "w_%s" % ["a", "b", "c"][n - 1]
		ids.append(id)
		(f["interactions"] as Array).append({
			"id": id, "kind": "collect", "style": "watermark",
			"pos": wm["pos"], "r": float(wm["r"]),
			"lights": ["uv"], "angles": [], "min_zoom": float(wm.get("min_zoom", 0.0)),
			"glyph": str(wm["glyph"]), "label": str(wm["label"]),
		})
	f["solution"] = {"type": "collect_all", "ids": ids}


static func _build_relief_folio(f: Dictionary, spec: Dictionary) -> void:
	var angle := float(spec["relief_angle"])
	var positions: Array = spec["relief"]
	for i in range(4):
		var n := i + 1
		(f["interactions"] as Array).append({
			"id": "m_%d" % n, "kind": "sequence", "style": "relief",
			"pos": positions[i], "r": 0.095,
			"lights": ["raking"], "angles": [angle], "min_zoom": 0.0,
			"dots": n, "label": "Raised mark, %s" % ["one pip", "two pips", "three pips", "four pips"][i],
		})
	f["solution"] = {"type": "sequence", "ids": ["m_1", "m_2", "m_3", "m_4"]}


static func _build_thread_folio(f: Dictionary, spec: Dictionary) -> void:
	var names := ["First binding hole", "Second binding hole", "Middle binding hole", "Fourth binding hole", "Bottom binding hole"]
	for i in range(5):
		(f["interactions"] as Array).append({
			"id": "h_%d" % (i + 1), "kind": "sequence", "style": "thread_hole",
			"pos": Vector2(THREAD_X, float(THREAD_YS[i])), "r": 0.078,
			"lights": ["uv"], "angles": [], "min_zoom": 0.0,
			"label": names[i],
		})
	var thread: Array = (spec["thread"] as Array).duplicate()
	f["solution"] = {"type": "sequence", "ids": thread.duplicate()}
	f["thread"] = thread


static func _build_letter_folio(f: Dictionary, spec: Dictionary, key_word: String) -> void:
	var ids: Array = []
	for letter in spec["letters"]:
		var glyph := str(letter["glyph"])
		var id := "l_" + glyph.to_lower()
		ids.append(id)
		var lights: Array = letter["lights"]
		var angles: Array = letter.get("angles", [])
		(f["interactions"] as Array).append({
			"id": id, "kind": "collect", "style": "letter",
			"pos": letter["pos"], "r": 0.080,
			"lights": lights, "angles": angles.duplicate(), "min_zoom": float(letter.get("min_zoom", 0.0)),
			"glyph": glyph, "label": "Ink letter %s" % glyph,
		})
	var choices: Array = (spec["choices"] as Array).duplicate()
	f["solution"] = {
		"type": "collect_then_choice",
		"ids": ids,
		"choices": choices,
		"answer": key_word,
	}


static func chapter_count() -> int:
	return CHAPTERS.size()


static func chapter(index: int = 0) -> Dictionary:
	return CHAPTERS[clampi(index, 0, CHAPTERS.size() - 1)]


static func folios(chapter_index: int = 0) -> Array:
	return FOLIOS_BY_CHAPTER[clampi(chapter_index, 0, FOLIOS_BY_CHAPTER.size() - 1)]


static func folio(index: int, chapter_index: int = 0) -> Dictionary:
	var arr: Array = folios(chapter_index)
	return arr[clampi(index, 0, arr.size() - 1)]


static func folio_count(chapter_index: int = 0) -> int:
	return (folios(chapter_index) as Array).size()


static func interaction(folio_def: Dictionary, id: String) -> Dictionary:
	for item in folio_def.get("interactions", []):
		if str(item.get("id", "")) == id:
			return item
	return {}


static func required_ids(folio_def: Dictionary) -> Array:
	var sol: Dictionary = folio_def.get("solution", {})
	return sol.get("ids", []).duplicate()


static func required_count(folio_def: Dictionary) -> int:
	return required_ids(folio_def).size()


static func total_marks(chapter_index: int = 0) -> int:
	var n := 0
	for f in folios(chapter_index):
		n += required_count(f)
	return n


static func all_marks() -> int:
	var n := 0
	for c in range(chapter_count()):
		n += total_marks(c)
	return n


static func is_collect_style(style: String) -> bool:
	return style == "watermark" or style == "letter"