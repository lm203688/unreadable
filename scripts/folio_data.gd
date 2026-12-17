extends RefCounted
## Static content and tuning for Hidden Ones: The Unreadable (G04).
## Chapter I is the playable M0 vertical slice; the remaining five chapters
## are outlined and gated until their folios are bound.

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

const CHAPTERS := [
	{
		"id": "ch1", "roman": "I", "title": "The Wet Ink",
		"tagline": "A leaf that refuses to dry.",
		"folios": 4, "playable": true, "key_word": "SPINE",
		"translation": [
			"Ink outlives its hand.",
			"The binder turned the leaf, not the reader.",
			"Every thread ends at the spine.",
			"What is written is not a warning. It is an invitation.",
		],
	},
	{
		"id": "ch2", "roman": "II", "title": "The Spine Reads",
		"tagline": "Every binding opens from the inside.",
		"folios": 4, "playable": false, "key_word": "",
	},
	{
		"id": "ch3", "roman": "III", "title": "A Hand in the Gutter",
		"tagline": "What the margin kept for itself.",
		"folios": 4, "playable": false, "key_word": "",
	},
	{
		"id": "ch4", "roman": "IV", "title": "The Palimpsest",
		"tagline": "Beneath the writing, older writing.",
		"folios": 4, "playable": false, "key_word": "",
	},
	{
		"id": "ch5", "roman": "V", "title": "What the Vellum Remembers",
		"tagline": "The page remembers being a living thing.",
		"folios": 4, "playable": false, "key_word": "",
	},
	{
		"id": "ch6", "roman": "VI", "title": "The Last Blank Leaf",
		"tagline": "The only page that was never written.",
		"folios": 4, "playable": false, "key_word": "",
	},
]

const FOLIOS := [
	{
		"id": "folio_1", "leaf": "1v", "title": "First Stain",
		"prompt": "Daylight shows only a warning. Something else is hiding in the grain.",
		"hint": "Choose UV. Two watermarks bloom in plain sight. The third hides beside the gutter: zoom in with + until it can be read.",
		"success_note": "The watermarks gather into one line: Ink outlives its hand.",
		"fragment": "Ink outlives its hand.",
		"interactions": [
			{
				"id": "w_a", "kind": "collect", "style": "watermark",
				"pos": Vector2(0.27, 0.30), "r": 0.078, "lights": ["uv"], "angles": [], "min_zoom": 0.0,
				"glyph": "I", "label": "First watermark",
			},
			{
				"id": "w_b", "kind": "collect", "style": "watermark",
				"pos": Vector2(0.73, 0.43), "r": 0.068, "lights": ["uv"], "angles": [], "min_zoom": 0.0,
				"glyph": "II", "label": "Second watermark",
			},
			{
				"id": "w_c", "kind": "collect", "style": "watermark",
				"pos": Vector2(0.225, 0.735), "r": 0.060, "lights": ["uv"], "angles": [], "min_zoom": 1.35,
				"glyph": "III", "label": "Gutter watermark",
			},
		],
		"solution": {"type": "collect_all", "ids": ["w_a", "w_b", "w_c"]},
		"thread": [],
	},
	{
		"id": "folio_2", "leaf": "2r", "title": "The Margin Bites",
		"prompt": "Raking light catches what ink cannot. The binder wrote upside down.",
		"hint": "Turn the leaf half a turn: tap ROTATE twice, or drag around the page. Then choose RAKING and tap the raised marks from one pip to four.",
		"success_note": "The binder turned the leaf, not the reader.",
		"fragment": "The binder turned the leaf, not the reader.",
		"interactions": [
			{
				"id": "m_2", "kind": "sequence", "style": "relief",
				"pos": Vector2(0.24, 0.27), "r": 0.095, "lights": ["raking"], "angles": [180.0], "min_zoom": 0.0,
				"dots": 2, "label": "Raised mark, two pips",
			},
			{
				"id": "m_4", "kind": "sequence", "style": "relief",
				"pos": Vector2(0.76, 0.29), "r": 0.095, "lights": ["raking"], "angles": [180.0], "min_zoom": 0.0,
				"dots": 4, "label": "Raised mark, four pips",
			},
			{
				"id": "m_1", "kind": "sequence", "style": "relief",
				"pos": Vector2(0.25, 0.73), "r": 0.095, "lights": ["raking"], "angles": [180.0], "min_zoom": 0.0,
				"dots": 1, "label": "Raised mark, one pip",
			},
			{
				"id": "m_3", "kind": "sequence", "style": "relief",
				"pos": Vector2(0.75, 0.72), "r": 0.095, "lights": ["raking"], "angles": [180.0], "min_zoom": 0.0,
				"dots": 3, "label": "Raised mark, three pips",
			},
		],
		"solution": {"type": "sequence", "ids": ["m_1", "m_2", "m_3", "m_4"]},
		"thread": [],
	},
	{
		"id": "folio_3", "leaf": "3r", "title": "The Binding Remembers",
		"prompt": "Every hole still carries a thread. Only ultraviolet shows where it went.",
		"hint": "Choose UV. Start at the double-knotted hole and follow the glowing thread, tapping each hole in the order the thread passes through.",
		"success_note": "Every thread ends at the spine.",
		"fragment": "Every thread ends at the spine.",
		"interactions": [
			{
				"id": "h_1", "kind": "sequence", "style": "thread_hole",
				"pos": Vector2(0.10, 0.16), "r": 0.078, "lights": ["uv"], "angles": [], "min_zoom": 0.0,
				"label": "Top binding hole",
			},
			{
				"id": "h_2", "kind": "sequence", "style": "thread_hole",
				"pos": Vector2(0.10, 0.33), "r": 0.078, "lights": ["uv"], "angles": [], "min_zoom": 0.0,
				"label": "Second binding hole",
			},
			{
				"id": "h_3", "kind": "sequence", "style": "thread_hole",
				"pos": Vector2(0.10, 0.50), "r": 0.078, "lights": ["uv"], "angles": [], "min_zoom": 0.0,
				"label": "Middle binding hole",
			},
			{
				"id": "h_4", "kind": "sequence", "style": "thread_hole",
				"pos": Vector2(0.10, 0.67), "r": 0.078, "lights": ["uv"], "angles": [], "min_zoom": 0.0,
				"label": "Fourth binding hole",
			},
			{
				"id": "h_5", "kind": "sequence", "style": "thread_hole",
				"pos": Vector2(0.10, 0.84), "r": 0.078, "lights": ["uv"], "angles": [], "min_zoom": 0.0,
				"label": "Bottom binding hole",
			},
		],
		"solution": {"type": "sequence", "ids": ["h_2", "h_4", "h_1", "h_5", "h_3"]},
		"thread": ["h_2", "h_4", "h_1", "h_5", "h_3"],
	},
	{
		"id": "folio_4", "leaf": "4v", "title": "What the Ink Wants",
		"prompt": "Three lights, five letters. Lift every mark the manuscript left under the wrong eye.",
		"hint": "Use all three lights: VISIBLE, UV and RAKING. Tap each glowing letter, then choose the word the five letters spell.",
		"success_note": "The five letters settle into a word the manuscript has been waiting to say.",
		"fragment": "What is written is not a warning. It is an invitation.",
		"interactions": [
			{
				"id": "l_s", "kind": "collect", "style": "letter",
				"pos": Vector2(0.25, 0.31), "r": 0.080, "lights": ["raking"], "angles": [], "min_zoom": 0.0,
				"glyph": "S", "label": "Ink letter S",
			},
			{
				"id": "l_p", "kind": "collect", "style": "letter",
				"pos": Vector2(0.71, 0.26), "r": 0.080, "lights": ["uv"], "angles": [], "min_zoom": 0.0,
				"glyph": "P", "label": "Ink letter P",
			},
			{
				"id": "l_i", "kind": "collect", "style": "letter",
				"pos": Vector2(0.50, 0.50), "r": 0.080, "lights": ["visible"], "angles": [], "min_zoom": 0.0,
				"glyph": "I", "label": "Ink letter I",
			},
			{
				"id": "l_n", "kind": "collect", "style": "letter",
				"pos": Vector2(0.27, 0.70), "r": 0.080, "lights": ["uv"], "angles": [], "min_zoom": 0.0,
				"glyph": "N", "label": "Ink letter N",
			},
			{
				"id": "l_e", "kind": "collect", "style": "letter",
				"pos": Vector2(0.73, 0.72), "r": 0.080, "lights": ["raking"], "angles": [], "min_zoom": 0.0,
				"glyph": "E", "label": "Ink letter E",
			},
		],
		"solution": {
			"type": "collect_then_choice",
			"ids": ["l_s", "l_p", "l_i", "l_n", "l_e"],
			"choices": ["SPINE", "SPINDLE", "SPENT"],
			"answer": "SPINE",
		},
		"thread": [],
	},
]


static func chapter() -> Dictionary:
	return CHAPTERS[0]


static func folio(index: int) -> Dictionary:
	return FOLIOS[clampi(index, 0, FOLIOS.size() - 1)]


static func folio_count() -> int:
	return FOLIOS.size()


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


static func total_marks() -> int:
	var n := 0
	for f in FOLIOS:
		n += required_count(f)
	return n


static func is_collect_style(style: String) -> bool:
	return style == "watermark" or style == "letter"