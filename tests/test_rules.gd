extends SceneTree
## Headless pure-rules tests for The Unreadable (six chapters, 24 folios).

const Data = preload("res://scripts/folio_data.gd")
const FolioState = preload("res://scripts/folio_state.gd")
const MetaState = preload("res://scripts/meta_state.gd")

const META_PATH := "user://unreadable_rules_meta_test.json"

var checks := 0
var fails := 0


func ok(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		printerr("FAIL: " + msg)


func near(a: float, b: float, eps: float = 0.001) -> bool:
	return abs(a - b) <= eps


func _initialize() -> void:
	_test_data()
	_test_fresh_state()
	_test_view_controls()
	_test_folio_1()
	_test_folio_2()
	_test_folio_3()
	_test_folio_4_and_chapter()
	_test_all_chapters_playable()
	_test_chapter_isolation_and_snapshots()
	_test_hints()
	_test_save_mid_sequence()
	_test_save_choice_and_corrupt()
	_test_meta()
	print("RULES %s : %d checks" % ["PASS" if fails == 0 else "FAIL", checks])
	quit(1 if fails > 0 else 0)


func _test_data() -> void:
	ok(Data.TITLE == "The Unreadable", "game title")
	ok(Data.SERIES == "The Hidden Ones", "series title")
	ok(Data.PROJECT_TITLE == "Hidden Ones: The Unreadable", "project title")
	ok(Data.CHAPTERS.size() == 6, "six chapters")
	ok(Data.chapter_count() == 6, "chapter_count helper")
	ok(Data.chapter()["key_word"] == "SPINE", "chapter I key word SPINE")
	ok((Data.chapter()["translation"] as Array).size() == 4, "four translation lines")
	ok(str(Data.chapter()["title"]) == "The Wet Ink", "chapter I title")
	ok(Data.chapter(-3)["id"] == "ch1" and Data.chapter(99)["id"] == "ch6", "chapter index clamps")
	ok(Data.LIGHTS == ["visible", "uv", "raking"], "three light modes")
	for mode in Data.LIGHTS:
		ok(Data.LIGHT_LABELS.has(mode) and str(Data.LIGHT_LABELS[mode]) != "", "light label " + mode)
		ok(Data.LIGHT_ACCENTS.has(mode), "light accent " + mode)
	ok(Data.ZOOM_MIN < Data.ZOOM_MAX, "zoom range valid")
	ok(Data.ZOOM_STEP > 1.0, "zoom step magnifies")
	ok(Data.ANGLE_TOL > 0.0 and Data.ANGLE_TOL < 45.0, "angle tolerance sane")
	ok(Data.folio_count() == 4, "four folios per chapter")
	ok(Data.folio(0)["leaf"] == "1v" and Data.folio(1)["leaf"] == "2r", "leaf numbering")
	ok(Data.folio(2)["leaf"] == "3r" and Data.folio(3)["leaf"] == "4v", "leaf numbering 3/4")
	ok(Data.folio(-5)["id"] == "folio_1", "folio clamps low")
	ok(Data.folio(99)["id"] == "folio_4", "folio clamps high")
	var expected_counts := [3, 4, 5, 5]
	var expected_styles := ["watermark", "relief", "thread_hole", "letter"]
	var expected_leaves := [
		["1v", "2r", "3r", "4v"], ["5r", "6v", "7r", "8v"], ["9r", "10v", "11r", "12v"],
		["13r", "14v", "15r", "16v"], ["17r", "18v", "19r", "20v"], ["21r", "22v", "23r", "24v"],
	]
	var expected_keys := ["SPINE", "BOUND", "VOICE", "UNDER", "FLESH", "BLANK"]
	var expected_romans := ["I", "II", "III", "IV", "V", "VI"]
	var all_folio_ids := {}
	var grand_total := 0
	for c in range(Data.chapter_count()):
		var ch := Data.chapter(c)
		ok(bool(ch.get("playable", false)) == true, "chapter %d playable" % (c + 1))
		ok(str(ch.get("id", "")) == "ch%d" % (c + 1), "chapter %d id" % (c + 1))
		ok(str(ch.get("roman", "")) == expected_romans[c], "chapter %d roman" % (c + 1))
		ok(str(ch.get("title", "")) != "", "chapter %d title" % (c + 1))
		ok(str(ch.get("tagline", "")) != "", "chapter %d tagline" % (c + 1))
		ok(str(ch.get("key_word", "")) == expected_keys[c], "chapter %d key word" % (c + 1))
		var tr: Array = ch.get("translation", [])
		ok(tr.size() == 4, "chapter %d four translation lines" % (c + 1))
		for line in tr:
			ok(str(line).strip_edges() != "", "chapter %d translation non-empty" % (c + 1))
		var choices: Array = ch.get("choices", [])
		ok(choices.size() == 3, "chapter %d three choices" % (c + 1))
		ok(choices.has(str(ch["key_word"])), "chapter %d answer in choices" % (c + 1))
		ok(choices[0] != choices[1] and choices[1] != choices[2] and choices[0] != choices[2], "chapter %d choices distinct" % (c + 1))
		ok(Data.folio_count(c) == 4, "chapter %d four folios" % (c + 1))
		ok(Data.total_marks(c) == 17, "chapter %d seventeen marks" % (c + 1))
		ok(Data.folio(99, c)["id"] == "folio_%d" % (c * 4 + 4), "chapter %d high clamp" % (c + 1))
		var chapter_total := 0
		for i in range(Data.folio_count(c)):
			var f := Data.folio(i, c)
			for key in ["id", "leaf", "title", "prompt", "hint", "success_note", "fragment"]:
				ok(str(f.get(key, "")) != "", "ch%d folio %d has %s" % [c + 1, i, key])
			ok(str(f["leaf"]) == expected_leaves[c][i], "ch%d folio %d leaf" % [c + 1, i])
			ok(not all_folio_ids.has(str(f["id"])), "folio id unique: " + str(f["id"]))
			all_folio_ids[str(f["id"])] = true
			ok(str(f["hint"]).length() <= 170, "hint short enough ch%d folio %d" % [c + 1, i])
			ok(str(f["prompt"]).length() <= 100, "prompt fits caption ch%d folio %d" % [c + 1, i])
			ok(str(f["success_note"]).length() <= 100, "success note concise ch%d folio %d" % [c + 1, i])
			var items: Array = f["interactions"]
			ok(items.size() == expected_counts[i], "interaction count ch%d folio %d" % [c + 1, i])
			chapter_total += items.size()
			var sol: Dictionary = f["solution"]
			var required: Array = sol.get("ids", [])
			ok(required.size() == expected_counts[i], "required count ch%d folio %d" % [c + 1, i])
			ok(str(sol.get("type", "")) in ["collect_all", "sequence", "collect_then_choice"], "solution type ch%d folio %d" % [c + 1, i])
			var local_ids := {}
			for item in items:
				var id := str(item.get("id", ""))
				ok(id != "", "interaction id ch%d folio %d" % [c + 1, i])
				ok(not local_ids.has(id), "interaction id unique in folio: ch%d/%d/%s" % [c + 1, i, id])
				local_ids[id] = true
				ok(str(item.get("style", "")) == expected_styles[i], "style ch%d folio %d item %s" % [c + 1, i, id])
				ok(required.has(id), "interaction required: " + id)
				var pos: Vector2 = item.get("pos", Vector2(-1, -1))
				ok(pos.x > 0.05 and pos.x < 0.95 and pos.y > 0.05 and pos.y < 0.95, "pos on sheet: " + id)
				ok(float(item.get("r", 0.0)) >= 0.05 and float(item.get("r", 0.0)) <= 0.1, "hit radius sane: " + id)
				ok(not (item.get("lights", []) as Array).is_empty(), "lights defined: " + id)
				for mode in item.get("lights", []):
					ok(Data.LIGHTS.has(mode), "valid light on " + id)
				ok(str(item.get("label", "")) != "", "label on " + id)
				ok(not (item.get("angles", []) as Array).is_empty() or i != 1, "relief carries angle ch%d folio %d" % [c + 1, i])
			ok(local_ids.size() == expected_counts[i], "all interaction ids present ch%d folio %d" % [c + 1, i])
		ok(chapter_total == 17, "chapter %d seventeen interactive marks" % (c + 1))
		grand_total += chapter_total
		# Folio-specific constraints for every chapter.
		var watermark_zoom := 0
		for item in Data.folio(0, c)["interactions"]:
			ok(item["lights"] == ["uv"], "ch%d watermark UV: %s" % [c + 1, str(item["id"])])
			ok(str(item["glyph"]) in ["I", "II", "III"], "ch%d watermark glyph" % (c + 1))
			if float(item["min_zoom"]) > 1.0:
				watermark_zoom += 1
		ok(watermark_zoom == 1, "ch%d one watermark needs zoom" % (c + 1))
		var relief_angle := float(Data.folio(1, c)["interactions"][0].get("angles", [0.0])[0])
		ok(relief_angle in [0.0, 90.0, 180.0, 270.0], "ch%d relief angle quarter-turn" % (c + 1))
		ok(Data.folio(1, c)["solution"]["ids"] == ["m_1", "m_2", "m_3", "m_4"], "ch%d relief ascending order" % (c + 1))
		var dots := {}
		for item in Data.folio(1, c)["interactions"]:
			ok(item["lights"] == ["raking"], "ch%d relief raking: %s" % [c + 1, str(item["id"])])
			ok(item["angles"] == [relief_angle], "ch%d relief angle same: %s" % [c + 1, str(item["id"])])
			ok(int(item["dots"]) in [1, 2, 3, 4], "ch%d pip count" % (c + 1))
			dots[item["id"]] = int(item["dots"])
		for n in range(1, 5):
			ok(dots[Data.folio(1, c)["solution"]["ids"][n - 1]] == n, "ch%d sequence pip %d order" % [c + 1, n])
		var thread_ids: Array = Data.folio(2, c)["solution"]["ids"]
		ok(Data.folio(2, c)["thread"] == thread_ids, "ch%d thread matches solution order" % (c + 1))
		ok(thread_ids.size() == 5, "ch%d thread has five holes" % (c + 1))
		var seen_holes := {}
		for item in Data.folio(2, c)["interactions"]:
			ok(item["lights"] == ["uv"], "ch%d holes UV: %s" % [c + 1, str(item["id"])])
			ok(near(float(item["pos"].x), Data.THREAD_X), "ch%d holes on gutter" % (c + 1))
			seen_holes[item["id"]] = true
		for hid in thread_ids:
			ok(seen_holes.has(hid), "ch%d thread refers to real hole %s" % [c + 1, str(hid)])
		ok(seen_holes.size() == 5, "ch%d five holes exist" % (c + 1))
		var sol4: Dictionary = Data.folio(3, c)["solution"]
		ok(sol4["type"] == "collect_then_choice", "ch%d choice solution" % (c + 1))
		ok((sol4["choices"] as Array).size() == 3, "ch%d three choices" % (c + 1))
		ok((sol4["choices"] as Array).has(sol4["answer"]), "ch%d answer in choices" % (c + 1))
		ok(str(sol4["answer"]) == expected_keys[c], "ch%d answer is key word" % (c + 1))
		var letters := ""
		var used_lights := {}
		for item in Data.folio(3, c)["interactions"]:
			letters += str(item["glyph"])
			ok(str(item["id"]) == "l_" + str(item["glyph"]).to_lower(), "ch%d letter id matches glyph" % (c + 1))
			for lm in item["lights"]:
				used_lights[lm] = true
		ok(letters == expected_keys[c], "ch%d letters spell key word" % (c + 1))
		for lm in Data.LIGHTS:
			ok(used_lights.has(lm), "ch%d letters use light %s" % [c + 1, lm])
	ok(grand_total == 102, "102 interactive marks in total")
	ok(Data.all_marks() == 102, "all_marks helper 102")
	ok(Data.total_marks() == 17, "total_marks default chapter I is 17")
	ok(Data.required_count(Data.folio(0)) == 3, "required_count helper")
	ok(Data.interaction(Data.folio(0), "w_b")["glyph"] == "II", "interaction lookup")
	ok(Data.interaction(Data.folio(0), "missing").is_empty(), "interaction lookup missing")
	ok(Data.is_collect_style("watermark") and Data.is_collect_style("letter"), "collect styles")
	ok(not Data.is_collect_style("relief") and not Data.is_collect_style("thread_hole"), "non-collect styles")
	# Exact M0 Chapter I constraints retained.
	for item in Data.folio(0)["interactions"]:
		ok(item["lights"] == ["uv"], "folio1 watermark UV: " + str(item["id"]))
	ok(float(Data.interaction(Data.folio(0), "w_c")["min_zoom"]) > 1.0, "one watermark needs zoom")
	for item in Data.folio(1)["interactions"]:
		ok(item["lights"] == ["raking"], "folio2 relief raking: " + str(item["id"]))
		ok(item["angles"] == [180.0], "folio2 relief upside down: " + str(item["id"]))
		ok(int(item["dots"]) in [1, 2, 3, 4], "folio2 pip count")
	ok(Data.folio(1)["solution"]["ids"] == ["m_1", "m_2", "m_3", "m_4"], "folio2 ascending pips")
	ok(Data.folio(2)["thread"] == Data.folio(2)["solution"]["ids"], "thread matches solution order")
	for item in Data.folio(2)["interactions"]:
		ok(item["lights"] == ["uv"], "folio3 holes UV: " + str(item["id"]))
		ok(near(float(item["pos"].x), 0.10), "folio3 holes on gutter")
	var light_map := {}
	for item in Data.folio(3)["interactions"]:
		light_map[item["glyph"]] = item["lights"][0]
	ok(light_map["I"] == "visible", "letter I visible")
	ok(light_map["P"] == "uv" and light_map["N"] == "uv", "letters P,N UV")
	ok(light_map["S"] == "raking" and light_map["E"] == "raking", "letters S,E raking")
	ok((Data.folio(3)["solution"]["choices"] as Array).has("SPINE"), "folio4 choices include SPINE")
	# Chapters IV and VI gate one letter behind an extra rotation.
	ok(Data.interaction(Data.folio(3, 3), "l_d")["angles"] == [180.0], "chapter IV D needs half turn")
	ok(Data.interaction(Data.folio(3, 5), "l_a")["angles"] == [90.0], "chapter VI A needs quarter turn")
	ok(Data.chapter(4)["title"] == "What the Vellum Remembers", "chapter V title")
	ok(Data.chapter(5)["title"] == "The Last Blank Leaf", "chapter VI title")


func _test_fresh_state() -> void:
	var s := FolioState.new()
	ok(s.folio_index == 0, "fresh folio 0")
	ok(s.light == "visible", "fresh visible light")
	ok(near(s.rotation, 0.0) and near(s.zoom, 1.0), "fresh rotation/zoom")
	ok(s.message == "", "fresh message empty")
	ok(not s.is_solved() and not s.is_choice_active(), "fresh unsolved")
	ok(s.marks_lifted() == 0, "fresh marks 0")
	ok(s.all_solved() == false, "fresh not all solved")
	ok(s.chapter_complete == false and s.chapter_key == "", "fresh chapter open")
	ok(s.folio_states.size() == 4, "four folio states")
	ok(s.prompt_text() == str(Data.folio(0)["prompt"]), "fresh prompt")
	ok(s.request_hint() == str(Data.folio(0)["hint"]), "hint returns text")
	ok(s.last_event.get("type", "") == "hint", "hint event emitted")
	ok(s.can_turn_next() == false and s.next_folio() == false, "cannot turn before solving")
	var saved := s.serialize()
	ok(int(saved["version"]) == Data.SAVE_VERSION, "serialize version")
	ok(int(saved["folio_index"]) == 0, "serialize index")
	ok((saved["folio_states"] as Array).size() == 4, "serialize four states")
	ok(not s.set_folio(0), "set same folio no-op after event history")
	s.last_event = {}
	ok(s.set_folio(0), "set same folio with empty history allowed")


func _test_view_controls() -> void:
	var s := FolioState.new()
	ok(not s.set_light("infrared"), "invalid light rejected")
	ok(not s.set_light("visible"), "same light rejected")
	ok(s.set_light("uv"), "switch to uv")
	ok(s.light == "uv" and s.last_event.get("type", "") == "light", "uv active + event")
	ok(s.message == "", "light switch clears message")
	s.message = "Something"
	ok(s.set_light("raking"), "switch to raking clears")
	ok(s.message == "", "message cleared on light switch")
	s.rotate_by(90.0)
	ok(near(s.rotation, 90.0), "rotate +90")
	s.rotate_by(90.0)
	ok(near(s.rotation, 180.0), "rotate to 180")
	s.rotate_by(180.0)
	ok(near(s.rotation, 0.0), "rotation wraps to 0")
	s.set_rotation(-30.0)
	ok(near(s.rotation, 330.0), "negative rotation wraps 330")
	s.set_rotation(-30.0)
	s.set_rotation(45.0)
	ok(near(s.rotation, 45.0), "set_rotation direct")
	s.message = "x"
	s.set_zoom(1.25)
	ok(near(s.zoom, 1.25) and s.message == "", "zoom sets and clears message")
	s.zoom_by(1.25)
	ok(near(s.zoom, 1.5625), "zoom step multiplies")
	s.set_zoom(99.0)
	ok(near(s.zoom, Data.ZOOM_MAX), "zoom clamps max")
	s.set_zoom(0.01)
	ok(near(s.zoom, Data.ZOOM_MIN), "zoom clamps min")
	s.set_zoom(1.0)
	s.zoom_by(1.25)
	ok(near(s.zoom, 1.25), "zoom_by applies")
	# visibility helper: first watermark under UV anywhere, any zoom
	var w_a := Data.interaction(Data.folio(0), "w_a")
	s.set_light("visible")
	ok(s.visibility_problem(w_a) == "light", "w_a wrong light")
	s.set_light("uv")
	ok(s.visibility_problem(w_a) == "", "w_a visible under UV")
	ok(s.is_visible(w_a), "is_visible true")
	# relief mark angle tolerance
	var m_1 := Data.interaction(Data.folio(1), "m_1")
	s.set_light("raking")
	s.set_rotation(180.0)
	ok(s.is_visible(m_1), "relief visible at 180")
	s.set_rotation(180.0 - Data.ANGLE_TOL + 1.0)
	ok(s.is_visible(m_1), "relief visible inside tolerance")
	s.set_rotation(180.0 - Data.ANGLE_TOL - 1.0)
	ok(s.visibility_problem(m_1) == "turn", "relief hidden outside tolerance")
	s.set_rotation(180.0 + Data.ANGLE_TOL - 1.0)
	ok(s.is_visible(m_1), "relief visible other side tolerance")
	# zoom gated mark
	var w_c := Data.interaction(Data.folio(0), "w_c")
	s.set_light("uv")
	s.set_zoom(1.0)
	ok(s.visibility_problem(w_c) == "zoom", "w_c zoom gated")
	s.set_zoom(1.35)
	ok(s.is_visible(w_c), "w_c visible at threshold")
	s.set_zoom(1.2)
	ok(s.visibility_problem(w_c) == "zoom", "w_c hidden below threshold")


func _solve_folio_1(s: FolioState) -> void:
	s.set_light("uv")
	s.set_zoom(1.6)
	s.tap_at(Data.interaction(Data.folio(0), "w_a")["pos"])
	s.tap_at(Data.interaction(Data.folio(0), "w_b")["pos"])
	s.tap_at(Data.interaction(Data.folio(0), "w_c")["pos"])


func _test_folio_1() -> void:
	var s := FolioState.new()
	var ev := s.tap_at(Vector2(0.5, 0.9))
	ok(ev["type"] == "miss", "empty tap misses")
	ok(s.message == "Nothing answers your touch.", "miss message")
	ok(not s.is_solved(), "miss does not solve")
	var w_a := Data.interaction(Data.folio(0), "w_a")
	ev = s.tap_at(w_a["pos"])
	ok(ev["type"] == "hidden" and ev["reason"] == "light", "watermark hidden in daylight")
	ev = s.tap_at(Data.interaction(Data.folio(0), "w_c")["pos"])
	ok(ev["type"] == "hidden" and ev["reason"] == "light", "tiny watermark hidden in daylight")
	s.set_light("uv")
	s.tap_at(Data.interaction(Data.folio(0), "w_a")["pos"])
	ok(s.last_event["type"] == "lift", "w_a lifted")
	ok(s.marks_lifted() == 1, "marks 1")
	ok(s.message.contains("First watermark"), "lift message names mark")
	s.tap_at(Data.interaction(Data.folio(0), "w_a")["pos"])
	ok(s.last_event["type"] == "already", "same mark already lifted")
	ok(s.marks_lifted() == 1, "marks unchanged on repeat")
	var ev_c := s.tap_at(Data.interaction(Data.folio(0), "w_c")["pos"])
	ok(ev_c["type"] == "hidden" and ev_c["reason"] == "zoom", "tiny watermark needs zoom")
	ok(s.message.contains("Move closer"), "zoom hint message")
	s.set_zoom(1.25)
	ev_c = s.tap_at(Data.interaction(Data.folio(0), "w_c")["pos"])
	ok(ev_c["type"] == "hidden" and ev_c["reason"] == "zoom", "still too small at 1.25")
	s.set_zoom(1.5625)
	ev_c = s.tap_at(Data.interaction(Data.folio(0), "w_c")["pos"])
	ok(ev_c["type"] == "lift", "w_c lift at 1.56")
	ok(s.marks_lifted() == 2, "marks 2")
	ok(not s.is_solved(), "not solved with 2/3")
	var ev_b := s.tap_at(Data.interaction(Data.folio(0), "w_b")["pos"])
	ok(ev_b["type"] == "solved" and ev_b["chapter_complete"] == false, "w_b solves folio1")
	ok(s.is_solved(), "folio1 solved")
	ok(s.message == str(Data.folio(0)["success_note"]), "solved message")
	ok(s.marks_lifted() == 3, "folio1 progress 3")
	ok(s.progress_for_folio(0) == 3, "progress helper full")
	ok(s.chapter_complete == false and s.chapter_key == "", "chapter not complete after folio1")
	ev = s.tap_at(w_a["pos"])
	ok(ev["type"] == "idle", "solved folio ignores taps")
	ok(s.message == "The leaf is already read.", "idle message")
	s.set_light("raking")
	ok(s.message == str(Data.folio(0)["success_note"]), "solved message preserved on light change")
	ok(s.can_turn_next(), "can turn after folio1")
	ok(s.next_folio(), "turn to folio2")
	ok(s.folio_index == 1, "index 1")
	ok(s.light == "visible" and near(s.rotation, 0.0) and near(s.zoom, 1.0), "view reset on turn")
	ok(s.message == "", "message cleared on turn")
	ok(s.last_event["type"] == "turn", "turn event")


func _test_folio_2() -> void:
	var s := FolioState.new()
	s.set_folio(1)
	ok(s.folio_index == 1, "set folio 2")
	var m_1 := Data.interaction(Data.folio(1), "m_1")
	var m_2 := Data.interaction(Data.folio(1), "m_2")
	var m_3 := Data.interaction(Data.folio(1), "m_3")
	var m_4 := Data.interaction(Data.folio(1), "m_4")
	var ev := s.tap_at(m_1["pos"])
	ok(ev["type"] == "hidden" and ev["reason"] == "light", "relief hidden in visible")
	s.set_light("raking")
	ev = s.tap_at(m_1["pos"])
	ok(ev["type"] == "hidden" and ev["reason"] == "turn", "relief hidden upright")
	ok(s.message.contains("Turn the leaf"), "turn message")
	s.rotate_by(90.0)
	ev = s.tap_at(m_1["pos"])
	ok(ev["type"] == "hidden" and ev["reason"] == "turn", "relief still hidden at 90")
	s.rotate_by(90.0)
	ok(near(s.rotation, 180.0), "folio2 at 180")
	ev = s.tap_at(m_1["pos"])
	ok(ev["type"] == "step" and int(ev["index"]) == 1, "m_1 step 1")
	ok(s.marks_lifted() == 1, "sequence progress 1")
	ok(s.message == "The mark holds (1/4).", "step message")
	ev = s.tap_at(m_3["pos"])
	ok(ev["type"] == "slip", "wrong second mark slips")
	ok((s.current_state()["sequence"] as Array).is_empty(), "sequence reset after slip")
	ok(int(s.current_state()["wrong"]) == 1, "wrong count increment")
	ok(s.message.contains("order slips"), "slip message")
	ok(s.marks_lifted() == 0, "progress resets with sequence")
	ok(s.tap_at(m_1["pos"])["type"] == "step", "restart m1")
	ok(s.tap_at(m_2["pos"])["type"] == "step", "restart m2")
	ok(s.tap_at(m_3["pos"])["type"] == "step", "restart m3")
	ev = s.tap_at(m_4["pos"])
	ok(ev["type"] == "solved", "m4 solves folio2")
	ok(s.is_solved() and int(s.current_state()["wrong"]) == 1, "folio2 solved with wrong history kept")
	# Folio 1 is unsolved in this fresh state, so chapter marks equal 4.
	ok(s.marks_lifted() == 4, "chapter marks 4")
	ok(s.next_folio() and s.folio_index == 2, "turn to folio3")


func _test_folio_3() -> void:
	var s := FolioState.new()
	s.set_folio(2)
	ok(s.folio_index == 2, "set folio3")
	var h := {}
	for item in Data.folio(2)["interactions"]:
		h[item["id"]] = item
	ok(h.size() == 5, "five binding holes")
	var ev := s.tap_at(h["h_2"]["pos"])
	ok(ev["type"] == "hidden" and ev["reason"] == "light", "holes hidden in visible")
	s.set_light("uv")
	# Tap position of h_1 but object at x .10 y .16 — nearby h_2? Ensure hit maps to h_1.
	ev = s.tap_at(h["h_1"]["pos"])
	ok(ev["type"] == "slip", "wrong first hole slips")
	ok(int(s.current_state()["wrong"]) == 1, "hole wrong counted")
	var order := ["h_2", "h_4", "h_1", "h_5", "h_3"]
	for i in range(order.size()):
		ev = s.tap_at(h[order[i]]["pos"])
		if i < order.size() - 1:
			ok(ev["type"] == "step" and int(ev["index"]) == i + 1, "hole step %d" % (i + 1))
		else:
			ok(ev["type"] == "solved", "last hole solves folio3")
	ok(s.progress_for_folio(2) == 5, "folio3 progress 5")
	ok(s.chapter_complete == false, "chapter not complete after folio3")
	ok(s.next_folio() and s.folio_index == 3, "turn to folio4")


func _test_folio_4_and_chapter() -> void:
	var s := FolioState.new()
	_solve_folio_1(s)
	s.next_folio()
	s.set_light("raking")
	s.rotate_by(90)
	s.rotate_by(90)
	for id in ["m_1", "m_2", "m_3", "m_4"]:
		s.tap_at(Data.interaction(Data.folio(1), id)["pos"])
	s.next_folio()
	s.set_light("uv")
	for id in ["h_2", "h_4", "h_1", "h_5", "h_3"]:
		s.tap_at(Data.interaction(Data.folio(2), id)["pos"])
	ok(s.all_solved() == false, "three solved, one to go")
	s.next_folio()
	ok(s.folio_index == 3, "set folio4")
	var item := {}
	for it in Data.folio(3)["interactions"]:
		item[it["id"]] = it
	# visible letter only
	var ev := s.tap_at(item["l_p"]["pos"])
	ok(ev["type"] == "hidden" and ev["reason"] == "light", "P hidden visible")
	ev = s.tap_at(item["l_i"]["pos"])
	ok(ev["type"] == "lift" and s.progress_for_folio(3) == 1, "I lifted visible")
	s.set_light("uv")
	ev = s.tap_at(item["l_p"]["pos"])
	ok(ev["type"] == "lift", "P lifted UV")
	ev = s.tap_at(item["l_n"]["pos"])
	ok(ev["type"] == "lift", "N lifted UV")
	ok(s.progress_for_folio(3) == 3 and not s.is_choice_active(), "3/5 no choice yet")
	s.set_light("raking")
	ev = s.tap_at(item["l_s"]["pos"])
	ok(ev["type"] == "lift", "S lifted raking")
	ev = s.tap_at(item["l_e"]["pos"])
	ok(ev["type"] == "choice", "E lift activates choice")
	ok(s.is_choice_active(), "choice active")
	ok(s.progress_for_folio(3) == 5, "five letters lifted")
	ok(s.message.contains("Choose the word"), "choice message")
	ok(not s.is_solved() and not s.can_turn_next(), "not solved before choice")
	ev = s.choose("WRONGWORD")
	ok(ev["type"] == "invalid", "unknown word rejected")
	ok(s.is_choice_active(), "still choosing")
	ev = s.choose("SPENT")
	ok(ev["type"] == "wrong_choice", "wrong word rejected")
	ok(not s.is_solved() and s.is_choice_active(), "still choosing after wrong")
	ok(int(s.current_state()["wrong"]) == 1, "wrong choice counted")
	ok(s.message.contains("rejects"), "wrong message")
	ev = s.choose("spine")
	ok(ev["type"] == "solved" and ev["chapter_complete"] == true, "case-insensitive answer solves chapter")
	ok(s.is_solved() and s.chapter_complete, "folio4 and chapter solved")
	ok(s.chapter_key == "SPINE", "chapter key SPINE")
	ok(s.chapter_id == "ch1", "chapter id ch1")
	ok(s.all_solved(), "all four solved")
	ok(s.marks_lifted() == Data.total_marks(), "all 17 marks")
	ok(not s.is_choice_active(), "choice closed when solved")
	ok(s.message == str(Data.folio(3)["success_note"]), "final success message")
	ok(not s.can_turn_next() and not s.next_folio(), "cannot turn past final")
	ok(s.choose("SPINE")["type"] == "invalid", "choose ignored after solved")
	ok(s.set_folio(0), "review goto first folio")
	ok(s.folio_index == 0 and s.is_solved(), "review folio1 still solved")
	ok(s.message == str(Data.folio(0)["success_note"]), "review shows success note")
	ok(s.next_folio() and s.folio_index == 1, "can turn forward in solved review")
	ok(not s.set_folio(1), "same folio no-op nonempty history")


func _solve_folio_scripted(s: FolioState, c: int, fi: int) -> void:
	var f := Data.folio(fi, c)
	var sol: Dictionary = f["solution"]
	var typ := str(sol.get("type", ""))
	var ids: Array = sol.get("ids", [])
	if typ == "collect_all":
		s.set_light("uv")
		s.set_zoom(1.5625)
		for id in ids:
			s.tap_at(Data.interaction(f, str(id))["pos"])
	elif typ == "sequence":
		var style := str(Data.interaction(f, str(ids[0]))["style"])
		if style == "relief":
			s.set_light("raking")
			s.set_rotation(float(Data.interaction(f, str(ids[0]))["angles"][0]))
		else:
			s.set_light("uv")
		for id in ids:
			s.tap_at(Data.interaction(f, str(id))["pos"])
	elif typ == "collect_then_choice":
		for id in ids:
			var item := Data.interaction(f, str(id))
			s.set_light(str(item["lights"][0]))
			s.set_zoom(maxf(1.0, float(item.get("min_zoom", 0.0))))
			var ang: Array = item.get("angles", [])
			if not ang.is_empty():
				s.set_rotation(float(ang[0]))
			s.tap_at(item["pos"])
		s.choose(str(sol["answer"]))


func _test_all_chapters_playable() -> void:
	for c in range(Data.chapter_count()):
		var key := str(Data.chapter(c)["key_word"])
		var s := FolioState.new(0, c)
		ok(s.chapter_index == c, "chapter %d state index" % (c + 1))
		ok(s.chapter_id == str(Data.chapter(c)["id"]), "chapter %d state id" % (c + 1))
		ok(s.current_folio()["leaf"] == str(Data.folio(0, c)["leaf"]), "chapter %d starts at first leaf" % (c + 1))
		ok(s.marks_lifted() == 0 and not s.chapter_complete, "chapter %d starts fresh" % (c + 1))
		for fi in range(Data.folio_count(c)):
			ok(s.folio_index == fi, "chapter %d folio index %d" % [c + 1, fi])
			_solve_folio_scripted(s, c, fi)
			ok(s.is_solved(), "chapter %d folio %d solves" % [c + 1, fi + 1])
			if fi < Data.folio_count(c) - 1:
				ok(s.chapter_complete == false, "chapter %d not complete after folio %d" % [c + 1, fi + 1])
				ok(s.next_folio(), "chapter %d turn to folio %d" % [c + 1, fi + 2])
			else:
				ok(s.chapter_complete == true, "chapter %d completes" % (c + 1))
				ok(s.chapter_key == key, "chapter %d key word recorded" % (c + 1))
				ok(s.chapter_id == "ch%d" % (c + 1), "chapter %d id kept" % (c + 1))
		ok(s.marks_lifted() == 17, "chapter %d marks 17/17" % (c + 1))
		ok(s.all_solved(), "chapter %d all solved" % (c + 1))
		# Serialization round-trip keeps the chapter binding.
		var saved := s.serialize()
		ok(int(saved.get("chapter_index", -1)) == c, "chapter %d serialized index" % (c + 1))
		ok(str(saved.get("chapter_id", "")) == "ch%d" % (c + 1), "chapter %d serialized id" % (c + 1))
		var back := FolioState.new()
		ok(back.load_dict(saved), "chapter %d snapshot loads" % (c + 1))
		ok(back.chapter_index == c and back.chapter_id == "ch%d" % (c + 1), "chapter %d snapshot keeps chapter" % (c + 1))
		ok(back.chapter_complete and back.chapter_key == key and back.marks_lifted() == 17, "chapter %d snapshot restores completion" % (c + 1))
		ok(back.current_folio()["leaf"] == str(Data.folio(back.folio_index, c)["leaf"]), "chapter %d snapshot current folio" % (c + 1))
		# Review helper marks every leaf solved without touching other chapters.
		var rev := FolioState.new(0, c)
		rev.mark_chapter_solved()
		ok(rev.chapter_complete and rev.all_solved() and rev.chapter_key == key, "chapter %d mark_chapter_solved" % (c + 1))
		ok(rev.chapter_index == c and rev.folio_index == 0 and rev.marks_lifted() == 17, "chapter %d review state" % (c + 1))
	# Rotation-gated letter in Chapter IV.
	var s4 := FolioState.new(3, 3)
	s4.set_light("visible")
	s4.set_rotation(0.0)
	var ev := s4.tap_at(Data.interaction(Data.folio(3, 3), "l_d")["pos"])
	ok(ev["type"] == "hidden" and ev["reason"] == "turn", "chapter IV D resists upright angle")
	s4.set_rotation(180.0)
	ev = s4.tap_at(Data.interaction(Data.folio(3, 3), "l_d")["pos"])
	ok(ev["type"] == "lift", "chapter IV D lifts at half turn")
	# Rotation-gated raking letter in Chapter VI.
	var s6 := FolioState.new(3, 5)
	s6.set_light("raking")
	s6.set_rotation(0.0)
	ev = s6.tap_at(Data.interaction(Data.folio(3, 5), "l_a")["pos"])
	ok(ev["type"] == "hidden" and ev["reason"] == "turn", "chapter VI A resists upright angle")
	s6.set_rotation(90.0)
	ev = s6.tap_at(Data.interaction(Data.folio(3, 5), "l_a")["pos"])
	ok(ev["type"] == "lift", "chapter VI A lifts at quarter turn")
	# Other chapters do not leak their chapter into state.
	var s2 := FolioState.new(0, 1)
	ok(str(s2.current_folio()["leaf"]) == "5r" and s2.chapter_id == "ch2", "chapter II starts at 5r")
	var old_save := s2.serialize()
	old_save.erase("chapter_index")
	old_save["chapter_id"] = "ch2"
	var legacy := FolioState.new()
	ok(legacy.load_dict(old_save) and legacy.chapter_index == 1, "chapter_id recovers missing index")


func _test_chapter_isolation_and_snapshots() -> void:
	var s1 := FolioState.new(0, 0)
	_solve_folio_scripted(s1, 0, 0)
	s1.next_folio()
	var s2 := FolioState.new(0, 1)
	_solve_folio_scripted(s2, 1, 0)
	var path := "user://unreadable_rules_meta2_test.json"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var m := MetaState.new(path)
	ok(not m.chapter_unlocked(1), "chapter II locked before chapter I done")
	ok(m.chapter_unlocked(0) and not m.chapter_unlocked(-1), "chapter I always unlocked")
	m.store_reading(s1)
	m.store_reading(s2)
	ok(m.reading["chapter_index"] == 1, "reading points at latest stored chapter")
	ok(m.has_snapshot(0) and m.has_snapshot(1), "both chapter snapshots kept")
	var snap0 := m.snapshot_for(0)
	ok(int(snap0["folio_index"]) == 1 and not bool(snap0["chapter_complete"]), "chapter I snapshot keeps mid-progress")
	ok(m.unfinished_chapter_index() == 0, "locked chapter II snapshot is not offered as unfinished")
	ok(m.completed_count() == 0, "no chapters completed yet")
	m.mark_chapter_done("ch1", "SPINE")
	ok(m.chapter_unlocked(1) and not m.chapter_unlocked(2), "chapter II opens after chapter I")
	ok(m.completed_count() == 1, "completed count one")
	ok(m.unfinished_chapter_index() == 1, "unfinished picks unlocked chapter II snapshot")
	ok(m.save(), "multi snapshot save")
	var m2 := MetaState.new(path)
	ok(m2.load_save(), "multi snapshot load")
	ok(m2.has_snapshot(0) and m2.has_snapshot(1), "snapshots persisted")
	ok(int(m2.snapshot_for(0)["folio_index"]) == 1, "chapter I mid progress persisted")
	ok(m2.chapter_done("ch1") and m2.chapter_unlocked(1), "ledger persisted")
	var a := FolioState.new()
	ok(a.load_dict(m2.snapshot_for(0)) and a.chapter_index == 0 and a.folio_index == 1, "snapshot 0 loads into rules")
	var b := FolioState.new()
	ok(b.load_dict(m2.snapshot_for(1)) and b.chapter_index == 1 and b.progress_for_folio(0) == 3, "snapshot 1 loads into rules")
	# Completing chapter II updates ledger and unlocks chapter III.
	_solve_folio_scripted(s2, 1, 0)
	s2.next_folio()
	_solve_folio_scripted(s2, 1, 1)
	s2.next_folio()
	_solve_folio_scripted(s2, 1, 2)
	s2.next_folio()
	_solve_folio_scripted(s2, 1, 3)
	m2.store_reading(s2)
	ok(m2.chapter_done("ch2") and m2.chapter_key("ch2") == "BOUND", "chapter II completion recorded")
	ok(m2.chapter_unlocked(2) and not m2.chapter_unlocked(3), "chapter III opens after chapter II")
	ok(m2.unfinished_chapter_index() == -1, "no unfinished chapters after completing both")
	ok(m2.completed_count() == 2, "completed count two")
	# Legacy save without snapshots seeds from reading.
	var payload := JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary
	payload.erase("chapter_snapshots")
	payload["reading"] = {"chapter_index": 1, "chapter_id": "ch2", "folio_index": 0, "chapter_complete": false, "folio_states": [{}, {}, {}, {}]}
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(payload))
	f.close()
	var m3 := MetaState.new(path)
	ok(m3.load_save(), "legacy save loads")
	ok(m3.has_snapshot(1) and int(m3.snapshot_for(1)["folio_index"]) == 0, "legacy reading seeds snapshot")
	# Corrupt snapshots field is ignored safely.
	payload["chapter_snapshots"] = "bad"
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(payload))
	f.close()
	var m4 := MetaState.new(path)
	ok(m4.load_save(), "bad snapshots field still loads")
	ok(not m4.has_snapshot(0), "bad snapshots field ignored")
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _test_hints() -> void:
	var s := FolioState.new()
	for i in range(Data.folio_count()):
		s.set_folio(i)
		var hint := s.request_hint()
		ok(hint == str(Data.folio(i)["hint"]), "hint text folio %d" % i)
		ok(s.last_event["type"] == "hint", "hint event folio %d" % i)
		ok(s.folio_index == i, "hint leaves state folio %d" % i)
	# hint overlay does not advance state
	var before := s.serialize()
	s.request_hint()
	ok(JSON.stringify(s.serialize()) == JSON.stringify(before), "hint does not mutate saved state")


func _test_save_mid_sequence() -> void:
	var s := FolioState.new()
	_solve_folio_1(s)
	ok(s.is_solved(), "setup folio1 solved")
	s.next_folio()
	s.set_light("raking")
	s.rotate_by(90)
	s.rotate_by(90)
	s.set_zoom(1.25)
	s.tap_at(Data.interaction(Data.folio(1), "m_1")["pos"])
	s.tap_at(Data.interaction(Data.folio(1), "m_2")["pos"])
	ok((s.current_state()["sequence"] as Array).size() == 2, "setup partial sequence 2/4")
	ok(s.marks_lifted() == 5, "marks 3+2")
	var mid := s.serialize()
	var t := FolioState.new()
	ok(t.load_dict(mid), "mid-sequence load ok")
	ok(t.folio_index == 1, "mid index restored")
	ok(t.light == "raking", "mid light restored")
	ok(near(t.rotation, 180.0), "mid rotation restored")
	ok(near(t.zoom, 1.25), "mid zoom restored")
	ok(t.progress_for_folio(0) == 3 and t.is_solved() == false, "folio0 restored solved")
	ok((t.current_state()["sequence"] as Array).size() == 2, "partial sequence restored")
	ok(t.progress_for_folio(1) == 2, "folio1 progress restored")
	ok(not t.is_solved(), "folio2 still unsolved after load")
	ok(t.marks_lifted() == 5, "mid marks total restored")
	ok(t.tap_at(Data.interaction(Data.folio(1), "m_3")["pos"])["type"] == "step", "continue sequence 3/4")
	ok(t.tap_at(Data.interaction(Data.folio(1), "m_4")["pos"])["type"] == "solved", "continue sequence solves")
	ok(t.next_folio() and t.folio_index == 2, "advance after restored solve")
	ok(t.chapter_complete == false, "mid chapter open")


func _test_save_choice_and_corrupt() -> void:
	var s := FolioState.new()
	_solve_folio_1(s)
	s.next_folio()
	s.set_light("raking")
	s.rotate_by(90)
	s.rotate_by(90)
	for id in ["m_1", "m_2", "m_3", "m_4"]:
		s.tap_at(Data.interaction(Data.folio(1), id)["pos"])
	s.next_folio()
	s.set_light("uv")
	for id in ["h_2", "h_4", "h_1", "h_5", "h_3"]:
		s.tap_at(Data.interaction(Data.folio(2), id)["pos"])
	s.next_folio()
	s.set_light("visible")
	s.tap_at(Data.interaction(Data.folio(3), "l_i")["pos"])
	s.set_light("uv")
	s.tap_at(Data.interaction(Data.folio(3), "l_p")["pos"])
	s.tap_at(Data.interaction(Data.folio(3), "l_n")["pos"])
	s.set_light("raking")
	s.tap_at(Data.interaction(Data.folio(3), "l_s")["pos"])
	s.tap_at(Data.interaction(Data.folio(3), "l_e")["pos"])
	ok(s.is_choice_active(), "setup choice active")
	s.choose("SPENT")
	var choice_dict := s.serialize()
	var t := FolioState.new()
	ok(t.load_dict(choice_dict), "choice load ok")
	ok(t.folio_index == 3 and t.is_choice_active(), "choice phase restored")
	ok(t.progress_for_folio(3) == 5 and t.marks_lifted() == 17, "choice marks restored")
	ok(str(t.current_state()["choice"]) == "SPENT", "wrong choice kept")
	ok(int(t.current_state()["wrong"]) == 1, "wrong count restored")
	ok(not t.is_solved() and not t.chapter_complete, "choice state not solved yet")
	ok(t.choose("SPINE")["type"] == "solved", "answer after restore solves")
	ok(t.chapter_complete and t.chapter_key == "SPINE", "chapter completed after restore")
	var final_dict := t.serialize()
	var u := FolioState.new()
	ok(u.load_dict(final_dict), "complete load ok")
	ok(u.chapter_complete and u.chapter_key == "SPINE" and u.all_solved(), "complete chapter restored")
	ok(u.marks_lifted() == 17, "complete marks restored")
	ok(u.message == str(Data.folio(3)["success_note"]), "complete message restored")
	# Missing / malformed dictionary
	var bad := FolioState.new()
	ok(not bad.load_dict({"foo": 1}), "missing folio_states rejected")
	ok(bad.folio_index == 0 and bad.light == "visible" and not bad.is_solved(), "bad load resets defaults")
	ok(not bad.load_dict({"folio_states": "nope"}), "non-array states rejected")
	# Sanitize malformed values
	var raw := {
		"folio_index": 99,
		"light": "infrared",
		"rotation": -30.0,
		"zoom": 999.0,
		"folio_states": [
			{"found": ["w_a", "bogus", "m_1"], "sequence": ["bad"], "phase": "solved", "choice": "SPINE", "wrong": -5},
			{"found": [], "sequence": ["m_1"], "phase": "solved", "choice": "", "wrong": "x"},
			{"found": ["h_1"], "sequence": ["h_2", "h_1"], "phase": "working", "choice": "", "wrong": 2},
			{"found": ["l_s", "l_p", "l_i", "l_n", "l_e"], "sequence": [], "phase": "solved", "choice": "", "wrong": 0},
		],
	}
	var z := FolioState.new()
	ok(z.load_dict(raw), "sanitize load accepted shape")
	ok(z.folio_index == 3, "index clamped to 3")
	ok(z.light == "visible", "invalid light falls back")
	ok(near(z.rotation, 330.0), "rotation normalized")
	ok(near(z.zoom, Data.ZOOM_MAX), "zoom clamped")
	ok(z.current_state()["found"].size() == 5, "only valid collect ids kept")
	ok(z.is_choice_active() and not z.is_solved(), "folio4 found all -> choice when no answer")
	ok(not z.folio_states[0]["found"].has("m_1") and not z.folio_states[0]["found"].has("bogus"), "foreign found dropped")
	ok(z.folio_states[0]["phase"] == "working", "forged phase recomputed")
	ok(int(z.folio_states[0]["wrong"]) == 0, "negative wrong clamped")
	ok(str(z.folio_states[0]["choice"]) == "", "invalid choice dropped")
	ok((z.folio_states[1]["sequence"] as Array).is_empty() == false, "valid prefix sequence kept")
	ok(z.folio_states[1]["phase"] == "working", "partial sequence stays working")
	ok(z.folio_states[2]["phase"] == "working", "mismatched sequence not solved")
	ok(z.folio_states[2]["sequence"].size() == 1, "matching prefix kept, mismatch dropped")
	ok(z.folio_states[3]["phase"] == "choice", "choice phase recomputed")
	ok(z.chapter_complete == false and z.chapter_key == "", "chapter not forged complete")
	ok(near(z.progress_for_folio(0), 1), "progress sanitized folio0")
	# String numeric parsing
	var strnum := FolioState.new()
	ok(strnum.load_dict({"folio_index": "2", "rotation": "90", "zoom": "1.5", "folio_states": [{}, {}, {}, {}]}), "string numbers accepted")
	ok(strnum.folio_index == 2 and near(strnum.rotation, 90.0) and near(strnum.zoom, 1.5), "string numbers parsed")
	ok(strnum.load_dict({"folio_index": "x", "rotation": "y", "zoom": "z", "folio_states": [{}, {}, {}, {}]}), "junk numerics load with defaults")
	ok(strnum.folio_index == 0 and near(strnum.rotation, 0.0) and near(strnum.zoom, 1.0), "junk numerics default")


func _test_meta() -> void:
	if FileAccess.file_exists(META_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	var m := MetaState.new(META_PATH)
	ok(m.get_setting("sound_on") == true, "default sound on")
	ok(m.get_setting("reduce_motion") == false, "default reduce motion off")
	ok(m.get_setting("high_contrast") == false, "default high contrast off")
	ok(m.get_setting("large_text") == false, "default large text off")
	ok(m.get_setting("unknown") == false, "unknown setting false")
	ok(m.toggle_setting("reduce_motion") == true, "toggle reduce motion on")
	ok(m.toggle_setting("high_contrast") == true, "toggle high contrast on")
	ok(m.toggle_setting("large_text") == true, "toggle large text on")
	ok(m.toggle_setting("sound_on") == false, "toggle sound off")
	ok(m.toggle_setting("nope") == false, "toggle unknown false")
	m.set_setting("unknown", true)
	ok(not m.settings.has("unknown"), "unknown setting ignored")
	m.seen_howto = true
	m.total_lifts = 7
	m.total_wrong = 2
	m.mark_chapter_done("ch2", "GUTTER")
	m.chapters_completed = []
	m.chapter_keys = {}
	m.chapters_completed.append("ch1")
	m.chapter_keys["ch1"] = "SPINE"
	m.save()
	ok(FileAccess.file_exists(META_PATH), "meta save file exists")
	var m2 := MetaState.new(META_PATH)
	ok(m2.load_save(), "meta load returns true")
	ok(m2.get_setting("reduce_motion") == true, "persisted reduce motion")
	ok(m2.get_setting("high_contrast") == true, "persisted high contrast")
	ok(m2.get_setting("large_text") == true, "persisted large text")
	ok(m2.get_setting("sound_on") == false, "persisted sound off")
	ok(m2.seen_howto == true, "persisted seen howto")
	ok(m2.total_lifts == 7 and m2.total_wrong == 2, "persisted counters")
	ok(m2.chapter_done("ch1") and m2.chapter_key("ch1") == "SPINE", "persisted chapter ledger")
	ok(not m2.chapter_done("ch2") and m2.chapter_key("ch2") == "", "non-persisted chapter absent")
	ok(not m2.has_reading(), "no reading initially")
	# store mid-reading
	var s := FolioState.new()
	_solve_folio_1(s)
	s.next_folio()
	s.set_light("raking")
	s.rotate_by(90)
	s.rotate_by(90)
	s.tap_at(Data.interaction(Data.folio(1), "m_1")["pos"])
	m2.store_reading(s)
	ok(m2.has_reading(), "reading stored")
	ok(m2.save(), "meta save with reading")
	var m3 := MetaState.new(META_PATH)
	ok(m3.load_save() and m3.has_reading(), "reading persisted")
	var t := FolioState.new()
	ok(t.load_dict(m3.reading), "stored reading restores")
	ok(t.folio_index == 1 and t.light == "raking" and near(t.rotation, 180.0), "stored state fields")
	ok(t.progress_for_folio(0) == 3 and t.progress_for_folio(1) == 1, "stored progress")
	# completing chapter updates ledger
	s.set_light("raking")
	for id in ["m_2", "m_3", "m_4"]:
		s.tap_at(Data.interaction(Data.folio(1), id)["pos"])
	s.next_folio()
	s.set_light("uv")
	for id in ["h_2", "h_4", "h_1", "h_5", "h_3"]:
		s.tap_at(Data.interaction(Data.folio(2), id)["pos"])
	s.next_folio()
	s.set_light("visible")
	s.tap_at(Data.interaction(Data.folio(3), "l_i")["pos"])
	s.set_light("uv")
	s.tap_at(Data.interaction(Data.folio(3), "l_p")["pos"])
	s.tap_at(Data.interaction(Data.folio(3), "l_n")["pos"])
	s.set_light("raking")
	s.tap_at(Data.interaction(Data.folio(3), "l_s")["pos"])
	s.tap_at(Data.interaction(Data.folio(3), "l_e")["pos"])
	s.choose("SPINE")
	m3.chapters_completed = []
	m3.chapter_keys = {}
	m3.store_reading(s)
	ok(m3.chapter_done("ch1") and m3.chapter_key("ch1") == "SPINE", "store complete reading marks chapter")
	m3.store_reading(s)
	ok(m3.chapters_completed.size() == 1, "chapter ledger de-duplicated")
	# corrupt save file
	var file := FileAccess.open(META_PATH, FileAccess.WRITE)
	file.store_string("{not json")
	file.close()
	var m4 := MetaState.new(META_PATH)
	ok(not m4.load_save(), "corrupt save load false")
	ok(m4.get_setting("sound_on") == true and not m4.has_reading(), "corrupt save keeps defaults")
	# malformed fields sanitized
	var f2 := FileAccess.open(META_PATH, FileAccess.WRITE)
	f2.store_string(JSON.stringify({
		"settings": {"sound_on": "yes", "reduce_motion": true, "bogus": true},
		"seen_howto": "true",
		"chapters_completed": ["ch1", "ch1", 5],
		"chapter_keys": {"ch1": "SPINE", "ch2": 3},
		"reading": "bad",
		"total_lifts": -5,
		"total_wrong": "9",
	}))
	f2.close()
	var m5 := MetaState.new(META_PATH)
	ok(m5.load_save(), "malformed fields load true")
	ok(m5.get_setting("sound_on") == true, "non-bool setting keeps default")
	ok(m5.get_setting("reduce_motion") == true, "valid setting loads")
	ok(not m5.settings.has("bogus"), "unknown saved setting dropped")
	ok(m5.seen_howto == false, "non-bool seen_howto false")
	ok(m5.chapters_completed == ["ch1"], "chapter list keeps non-empty strings deduped")
	ok(m5.chapter_key("ch1") == "SPINE" and m5.chapter_key("ch2") == "", "chapter keys keep only string values")
	ok(not m5.has_reading(), "non-dict reading dropped")
	ok(m5.total_lifts == 0 and m5.total_wrong == 9, "counters sanitized")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))