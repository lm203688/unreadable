extends SceneTree
## Integration tests driving the real Main scene through Chapter I and the
## multi-chapter flow (chapter ledger, contents overlay, snapshots, Ch II/IV/VI).

const Data = preload("res://scripts/folio_data.gd")
const MetaState = preload("res://scripts/meta_state.gd")

const SAVE_PATH := "user://unreadable_test_save.json"

var main: Node
var checks := 0
var fails := 0


func ok(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		printerr("FAIL: " + msg)


func _wait(frames: int = 2) -> void:
	for i in range(frames):
		await process_frame


func _find_button(root: Node, text_part: String) -> Button:
	if root is Button and (root as Button).text.to_upper().contains(text_part.to_upper()):
		return root
	for c in root.get_children():
		var r := _find_button(c, text_part)
		if r != null:
			return r
	return null


func _press_overlay(text_part: String) -> Button:
	var b: Button = _find_button(main.overlay_root, text_part) if main.overlay_root != null else null
	ok(b != null, "overlay button exists: " + text_part)
	if b != null:
		b.pressed.emit()
		await _wait(2)
	return b


func _all_labels(root: Node) -> Array:
	var out: Array = []
	if root is Label:
		out.append((root as Label).text)
	for c in root.get_children():
		out.append_array(_all_labels(c))
	return out


func _overlay_text() -> String:
	if main.overlay_root == null:
		return ""
	return "\n".join(_all_labels(main.overlay_root))


func _touch(pos: Vector2, pressed: bool, index: int = 0) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = pos
	ev.pressed = pressed
	main.paper_view._gui_input(ev)


func _tap_uv(uv: Vector2) -> void:
	var p: Vector2 = main.paper_view.sheet_to_screen(uv)
	_touch(p, true)
	_touch(p, false)


func _tap_interaction(id: String) -> void:
	var f: Dictionary = main.state.current_folio()
	_tap_uv(Data.interaction(f, id)["pos"])


func _drag_rotate(total_deg: float) -> void:
	var center: Vector2 = main.paper_view.sheet_to_screen(Vector2(0.5, 0.5))
	var radius := 110.0
	var start_angle := -PI * 0.5
	_touch(center + Vector2(0.0, -radius), true)
	var steps := 9
	for i in range(1, steps + 1):
		var a := start_angle + deg_to_rad(total_deg) * float(i) / float(steps)
		var d := InputEventScreenDrag.new()
		d.index = 0
		d.position = center + Vector2(cos(a), sin(a)) * radius
		main.paper_view._gui_input(d)
	_touch(center + Vector2(0.0, radius), false)


func _initialize() -> void:
	OS.set_environment("UNREADABLE_TEST", "1")
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	_run.call_deferred()


func _run() -> void:
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await _wait(4)

	# ---------- boot / menu
	ok(main.screen == "menu", "boot lands on menu")
	ok(main.overlay_kind == "menu", "menu overlay built")
	ok(main.paper_view.menu_mode == true, "paper view in menu mode")
	ok(main.state == null, "no reading state on boot")
	ok(main.meta.has_reading() == false, "fresh meta has no reading")
	var menu_text := _overlay_text()
	ok(menu_text.contains("THE\nUNREADABLE"), "menu shows title")
	ok(menu_text.contains("seventy-second leaf"), "menu shows subtitle")
	ok(_find_button(main.overlay_root, "BEGIN READING") != null, "fresh menu shows begin")
	ok(_find_button(main.overlay_root, "HOW TO READ") != null, "menu has how-to button")
	ok(_find_button(main.overlay_root, "SETTINGS") != null, "menu has settings button")
	ok(_find_button(main.overlay_root, "CHAPTERS · 0/6 READ") != null, "menu has chapter contents button")
	ok(menu_text.contains("SIX CHAPTERS · 24 FOLIOS · 102 MARKS"), "menu footer reflects full book")
	# contents overlay from fresh boot: only chapter I open
	await _press_overlay("CHAPTERS")
	ok(main.overlay_kind == "chapters", "menu opens chapter contents overlay")
	var ch1_row := _find_button(main.overlay_root, "I · The Wet Ink")
	var ch2_row := _find_button(main.overlay_root, "II · The Spine Reads")
	ok(ch1_row != null and not ch1_row.disabled, "contents lists open chapter I")
	ok(ch2_row != null and ch2_row.disabled, "contents locks chapter II fresh")
	ok(_find_button(main.overlay_root, "VI · The Last Blank Leaf — LOCKED") != null, "contents lists locked chapter VI")
	await _press_overlay("BACK")
	ok(main.overlay_kind == "menu", "contents back returns to menu")

	# menu -> how to read -> back to menu without starting
	await _press_overlay("HOW TO READ")
	ok(main.overlay_kind == "howto", "menu how-to opens")
	ok(main.screen == "overlay", "how-to is an overlay screen")
	var howto_text := _overlay_text()
	ok(howto_text.contains("A leaf is a room."), "how-to headline")
	ok(howto_text.contains("Three lights reveal different ink"), "how-to explains lights")
	ok(howto_text.contains("HINT costs nothing"), "how-to mentions free hints")
	ok(main.meta.seen_howto == false, "browsing how-to does not mark it seen")
	await _press_overlay("UNDERSTOOD")
	ok(main.overlay_kind == "menu", "how-to from menu returns to menu")
	ok(main.state == null, "no reading started from menu how-to")

	# menu -> settings -> back, defaults untouched
	await _press_overlay("SETTINGS")
	ok(main.overlay_kind == "settings", "settings opens from menu")
	var st_text := _overlay_text()
	ok(st_text.contains("Reading comfort"), "settings title")
	ok(_find_button(main.overlay_root, "REDUCE MOTION · OFF") != null, "reduce motion default off")
	ok(_find_button(main.overlay_root, "HIGH CONTRAST · OFF") != null, "high contrast default off")
	ok(_find_button(main.overlay_root, "LARGE TEXT · OFF") != null, "large text default off")
	ok(_find_button(main.overlay_root, "SOUND · ON") != null, "sound default on")
	await _press_overlay("BACK")
	ok(main.overlay_kind == "menu", "settings closes back to menu")

	# ---------- first run flow: BEGIN -> how-to gate -> reading
	await _press_overlay("BEGIN READING")
	ok(main.overlay_kind == "howto", "first BEGIN opens how-to gate")
	ok(main.state == null, "reading not started before how-to acknowledged")
	await _press_overlay("UNDERSTOOD")
	ok(main.screen == "reading", "understood enters reading")
	ok(main.overlay_root == null, "overlay cleared in reading")
	ok(main.paper_view.menu_mode == false, "paper view in reading mode")
	ok(main.paper_view.state == main.state, "paper view bound to reading state")
	ok(main.meta.seen_howto == true, "how-to marked seen")
	ok(main.state.folio_index == 0, "starts on folio 0")
	ok(main.state.light == "visible", "starts in visible light")
	ok(main.chapter_label.text == "CHAPTER I · THE WET INK", "chapter label")
	ok(main.marks_label.text == "MARKS 0/17", "marks 0/17 at start")
	ok(main.folio_title.text == "Folio 1v · First Stain", "folio 1 title")
	ok(main.caption_label.text == Data.folio(0)["prompt"], "folio prompt in caption")
	ok(main.turn_btn.disabled == true, "turn disabled before solving")
	ok(main.turn_btn.text == "TURN ›", "turn label on early folio")
	ok(main.hint_btn.disabled == false, "hint enabled before solving")
	ok(main.zoom_out_btn.disabled == false, "zoom out enabled above minimum")
	ok(main.zoom_in_btn.disabled == false, "zoom in enabled at 1.0")
	for cb in main.choice_buttons:
		ok((cb as Button).visible == false, "choice hidden on folio 1")

	# layout bounds sanity
	var vp: Vector2 = main.get_viewport().get_visible_rect().size
	for b in [main.menu_btn, main.zoom_out_btn, main.zoom_in_btn, main.rotate_btn, main.hint_btn, main.turn_btn]:
		var btn: Button = b
		ok(btn.position.x >= -0.5 and btn.position.x + btn.size.x <= vp.x + 0.5, "HUD button inside width: " + btn.text)
		ok(btn.position.y >= -0.5 and btn.position.y + btn.size.y <= vp.y + 0.5, "HUD button inside height: " + btn.text)
	for mode in Data.LIGHTS:
		var lb: Button = main.light_buttons[mode]
		ok(lb.visible == true, "light button visible: " + mode)
		ok(lb.position.x >= -0.5 and lb.position.x + lb.size.x <= vp.x + 0.5, "light button inside width: " + mode)

	# ---------- folio 1v: wrong light, UV, zoom-gated third mark, mid-state save
	_tap_interaction("w_a")
	ok(main.state.progress_for_folio(0) == 0, "watermark hidden in visible light")
	ok(main.state.message == "Not under this light.", "visible light explains hidden mark")
	ok(main.meta.total_lifts == 0, "hidden tap does not count as lift")
	_tap_uv(Vector2(0.52, 0.52))
	ok(main.state.message == "Nothing answers your touch.", "empty paper tap is a miss")

	main.light_buttons["uv"].pressed.emit()
	await _wait(1)
	ok(main.state.light == "uv", "UV button switches light")
	ok(main.last_sfx == "light", "UV switch plays light cue")
	ok(main.state.message == "", "light switch clears transient message")
	_tap_interaction("w_a")
	ok(main.state.progress_for_folio(0) == 1, "tap lifts first watermark")
	ok(main.meta.total_lifts == 1, "lift counted")
	ok(main.last_sfx == "lift", "lift cue")
	ok(main.marks_label.text == "MARKS 1/17", "marks label updates 1/17")
	_tap_interaction("w_b")
	ok(main.state.progress_for_folio(0) == 2, "tap lifts second watermark")
	_tap_interaction("w_c")
	ok(main.state.progress_for_folio(0) == 2, "third watermark needs zoom")
	ok(main.state.message == "A speck, too small to read. Move closer.", "zoom hint message")
	ok(main.overlay_root == null, "no overlay yet")

	main.zoom_in_btn.pressed.emit()
	await _wait(1)
	ok(absf(main.state.zoom - 1.25) < 0.001, "zoom + steps to 1.25")
	ok(main.zoom_out_btn.disabled == false, "zoom out enabled after zoom in")
	main.zoom_in_btn.pressed.emit()
	await _wait(1)
	ok(absf(main.state.zoom - 1.5625) < 0.001, "zoom + steps to 1.5625")
	ok(main.zoom_in_btn.disabled == false, "can still zoom further")

	# arbitrary intermediate state must already be on disk
	var disk_mid := MetaState.new(SAVE_PATH)
	ok(disk_mid.load_save() == true, "mid-chapter save file readable")
	ok(str(disk_mid.reading.get("light", "")) == "uv", "saved mid-state light uv")
	ok(absf(float(disk_mid.reading.get("zoom", 0.0)) - 1.5625) < 0.001, "saved mid-state zoom")
	var saved_states: Array = disk_mid.reading.get("folio_states", [])
	ok(saved_states.size() == 4, "saved mid-state keeps all folio states")
	if saved_states.size() == 4:
		var f0: Array = saved_states[0].get("found", [])
		ok(f0.has("w_a") and f0.has("w_b") and not f0.has("w_c"), "saved mid-state keeps lifted marks")
	ok(disk_mid.total_lifts == 2, "saved mid-state lift count")

	_tap_interaction("w_c")
	ok(main.state.is_solved() == true, "third watermark at zoom solves folio 1")
	ok(main.overlay_kind == "folio_solved", "solve opens leaf-read overlay")
	ok(main.last_sfx == "seal", "solve plays seal cue")
	ok(main.marks_label.text == "MARKS 3/17", "marks 3/17 after folio 1")
	var solved_text := _overlay_text()
	ok(solved_text.contains("LEAF READ · FOLIO 1V"), "solve overlay kicker")
	ok(solved_text.contains("First Stain"), "solve overlay title")
	ok(solved_text.contains("Ink outlives its hand."), "solve overlay fragment")
	ok(_find_button(main.overlay_root, "TURN THE LEAF") != null, "solve primary button")
	ok(_find_button(main.overlay_root, "KEEP LOOKING") != null, "solve secondary button")

	# overlay blocks paper input
	_tap_uv(Vector2(0.1, 0.9))
	ok(main.state.folio_index == 0, "paper input ignored behind overlay")
	await _press_overlay("KEEP LOOKING")
	ok(main.overlay_root == null, "keep looking closes overlay")
	ok(main.screen == "reading", "still reading after keep looking")
	ok(main.hint_btn.disabled == true, "hint disabled once solved")
	ok(main.turn_btn.disabled == false, "turn enabled once solved")
	ok(main.footer_label.text.contains("LEAF READ"), "footer reflects solved leaf")
	main.turn_btn.pressed.emit()
	await _wait(2)

	# ---------- folio 2r: manual touch rotation, raking light, ordered relief marks
	ok(main.state.folio_index == 1, "turn advances to folio 2")
	ok(main.state.light == "visible", "new folio resets light")
	ok(main.state.rotation == 0.0, "new folio resets rotation")
	ok(main.state.zoom == 1.0, "new folio resets zoom")
	ok(main.folio_title.text == "Folio 2r · The Margin Bites", "folio 2 title")
	ok(main.marks_label.text == "MARKS 3/17", "marks carry over")
	ok(main.turn_btn.disabled == true, "turn disabled on new folio")

	main.light_buttons["raking"].pressed.emit()
	await _wait(1)
	ok(main.state.light == "raking", "raking light selected")
	_tap_interaction("m_1")
	ok(main.state.progress_for_folio(1) == 0, "relief mark resists wrong angle")
	ok(main.state.message.contains("Turn the leaf"), "angle message guides rotation")
	_drag_rotate(180.0)
	await _wait(2)
	ok(absf(wrapf(main.state.rotation - 180.0, -180.0, 180.0)) < 2.0, "touch drag rotates leaf about 180 degrees")
	var disk_rot := MetaState.new(SAVE_PATH)
	disk_rot.load_save()
	ok(absf(wrapf(float(disk_rot.reading.get("rotation", 0.0)) - 180.0, -180.0, 180.0)) < 2.0, "rotation committed to save")

	# two-finger pinch zoom through the real touch path
	var pinch_center: Vector2 = main.paper_view.sheet_to_screen(Vector2(0.5, 0.5))
	_touch(pinch_center + Vector2(-40.0, 0.0), true, 0)
	_touch(pinch_center + Vector2(40.0, 0.0), true, 1)
	var pinch_drag := InputEventScreenDrag.new()
	pinch_drag.index = 1
	pinch_drag.position = pinch_center + Vector2(60.0, 0.0)
	main.paper_view._gui_input(pinch_drag)
	_touch(pinch_center + Vector2(60.0, 0.0), false, 1)
	_touch(pinch_center + Vector2(-40.0, 0.0), false, 0)
	await _wait(2)
	ok(absf(main.state.zoom - 1.25) < 0.01, "two-finger pinch magnifies the leaf")
	main.zoom_out_btn.pressed.emit()
	await _wait(1)
	ok(absf(main.state.zoom - 1.0) < 0.001, "zoom out button returns to 1.0")

	# wrong order resets the sequence but keeps the folio unsolved
	_tap_interaction("m_2")
	ok(main.state.progress_for_folio(1) == 0, "out-of-order mark resets sequence")
	ok(main.state.message == "The order slips. The marks settle and wait again.", "slip message shown")
	ok(main.meta.total_wrong >= 1, "wrong tap counted")
	ok(main.last_sfx == "slip", "slip cue")

	_tap_interaction("m_1")
	ok(main.state.progress_for_folio(1) == 1, "first pip accepted")
	_tap_interaction("m_2")
	ok(main.state.progress_for_folio(1) == 2, "second pip accepted")
	ok(main.marks_label.text == "MARKS 5/17", "marks in-progress 5/17")
	_tap_interaction("m_3")
	ok(main.state.progress_for_folio(1) == 3, "third pip accepted")
	_tap_interaction("m_4")
	ok(main.state.is_solved() == true, "fourth pip solves folio 2")
	ok(main.overlay_kind == "folio_solved", "folio 2 solve overlay")
	ok(_overlay_text().contains("The binder turned the leaf, not the reader."), "folio 2 fragment")
	ok(main.marks_label.text == "MARKS 7/17", "marks 7/17 after folio 2")
	await _press_overlay("TURN THE LEAF")

	# ---------- folio 3r: UV binding thread
	ok(main.state.folio_index == 2, "turn advances to folio 3")
	ok(main.folio_title.text == "Folio 3r · The Binding Remembers", "folio 3 title")
	main.light_buttons["uv"].pressed.emit()
	await _wait(1)
	_tap_interaction("h_2")
	ok(main.state.progress_for_folio(2) == 1, "first thread hole accepted")
	_tap_interaction("h_4")
	ok(main.state.progress_for_folio(2) == 2, "second thread hole accepted")
	_tap_interaction("h_1")
	_tap_interaction("h_5")
	_tap_interaction("h_3")
	ok(main.state.is_solved() == true, "thread sequence solves folio 3")
	ok(main.overlay_kind == "folio_solved", "folio 3 solve overlay")
	ok(_overlay_text().contains("Every thread ends at the spine."), "folio 3 fragment")
	ok(main.marks_label.text == "MARKS 12/17", "marks 12/17 after folio 3")
	await _press_overlay("TURN THE LEAF")

	# ---------- folio 4v: five letters across three lights, wrong then right reading
	ok(main.state.folio_index == 3, "turn advances to folio 4")
	ok(main.folio_title.text == "Folio 4v · What the Ink Wants", "folio 4 title")
	ok(main.turn_btn.disabled == true, "finish disabled before solving")
	_tap_interaction("l_i")
	ok(main.state.progress_for_folio(3) == 1, "visible letter lifts")
	main.light_buttons["uv"].pressed.emit()
	await _wait(1)
	_tap_interaction("l_p")
	_tap_interaction("l_n")
	ok(main.state.progress_for_folio(3) == 3, "UV letters lift")
	main.light_buttons["raking"].pressed.emit()
	await _wait(1)
	_tap_interaction("l_s")
	_tap_interaction("l_e")
	ok(main.state.progress_for_folio(3) == 5, "all five letters lifted")
	ok(main.state.is_choice_active() == true, "choice phase active")
	ok(main.overlay_root == null, "choice happens on page, not overlay")
	for mode in Data.LIGHTS:
		ok((main.light_buttons[mode] as Button).visible == false, "light buttons hidden during choice")
	var visible_choices: Array = []
	for cb in main.choice_buttons:
		if (cb as Button).visible:
			visible_choices.append((cb as Button).text)
	ok(visible_choices == ["SPINE", "SPINDLE", "SPENT"], "three reading choices shown")
	var spent_btn := _find_button(main.ui_root, "SPENT")
	ok(spent_btn != null, "SPENT choice button exists")
	if spent_btn != null:
		spent_btn.pressed.emit()
		await _wait(1)
	ok(main.state.is_solved() == false, "wrong reading not solved")
	ok(main.state.is_choice_active() == true, "choices remain after wrong reading")
	ok(main.state.message == "The ink rejects that reading. The letters remain.", "wrong reading message")
	ok(main.last_sfx == "slip", "wrong reading slip cue")
	ok(main.meta.total_wrong >= 2, "wrong reading counted")
	var spine_btn := _find_button(main.ui_root, "SPINE")
	ok(spine_btn != null, "SPINE choice button exists")
	if spine_btn != null:
		spine_btn.pressed.emit()
		await _wait(2)
	ok(main.state.is_solved() == true, "right reading solves folio 4")
	ok(main.overlay_kind == "folio_solved", "folio 4 solve overlay")
	ok(_overlay_text().contains("What is written is not a warning. It is an invitation."), "folio 4 fragment")
	ok(main.marks_label.text == "MARKS 17/17", "marks 17/17 after folio 4")
	ok(main.turn_btn.text == "FINISH ›", "finish label on last folio")
	await _press_overlay("READ THE TRANSLATION")

	# ---------- chapter complete overlay
	ok(main.overlay_kind == "chapter_complete", "translation overlay opens")
	ok(main.state.chapter_complete == true, "chapter marked complete in state")
	ok(main.state.chapter_key == "SPINE", "chapter key word recorded")
	var cc_text := _overlay_text()
	ok(cc_text.contains("CHAPTER I · READ"), "chapter overlay kicker")
	ok(cc_text.contains("THE WET INK"), "chapter overlay title")
	for line in Data.chapter()["translation"]:
		ok(cc_text.contains(str(line)), "chapter overlay translation line: " + str(line))
	ok(cc_text.contains("KEY WORD"), "chapter overlay key label")
	ok(cc_text.contains("SPINE"), "chapter overlay key word")
	ok(cc_text.contains("This word opens Chapter II — The Spine Reads."), "chapter overlay points to chapter II")
	ok(cc_text.contains("Chapter II is ready to open."), "chapter overlay says chapter II ready")
	ok(_find_button(main.overlay_root, "TURN TO CHAPTER II ›") != null, "chapter overlay has next chapter CTA")
	ok(_find_button(main.overlay_root, "RETURN TO TITLE") != null, "chapter overlay has return to title")
	ok(main.meta.chapter_done("ch1") == true, "meta records chapter done")
	ok(main.meta.chapter_key("ch1") == "SPINE", "meta records key word")
	var disk_done := MetaState.new(SAVE_PATH)
	ok(disk_done.load_save() == true, "chapter completion saved to disk")
	ok(disk_done.chapter_done("ch1") and disk_done.chapter_key("ch1") == "SPINE", "disk save stores chapter ledger")
	ok(bool(disk_done.reading.get("chapter_complete", false)) == true, "disk reading snapshot marks complete")

	await _press_overlay("REVIEW THE LEAVES")
	ok(main.overlay_root == null, "review leaves closes overlay")
	ok(main.screen == "reading", "review leaves returns to reading")
	ok(main.state.folio_index == 0, "review leaves jumps to folio 0")
	ok(main.state.all_solved() == true, "all folios remain solved in review")
	ok(main.folio_title.text == "Folio 1v · First Stain", "review shows folio 1 title")
	ok(main.marks_label.text == "MARKS 17/17", "review shows 17/17")
	ok(main.turn_btn.disabled == false, "solved review leaf can turn")

	# ---------- pause, settings, large text, persistence
	main.menu_btn.pressed.emit()
	await _wait(2)
	ok(main.overlay_kind == "pause", "menu button opens pause")
	ok(main.screen == "overlay", "pause switches to overlay screen")
	var pause_text := _overlay_text()
	ok(pause_text.contains("PAUSED"), "pause kicker")
	ok(pause_text.contains("First Stain"), "pause shows folio title")
	ok(pause_text.contains("Folio 1v · 3 of 3 marks"), "pause shows folio progress")
	var zoom_before: float = main.state.zoom
	var light_before: String = main.state.light
	main._on_zoom_in()
	main._on_light_pressed("uv")
	main._on_rotate_pressed()
	_tap_interaction("w_a")
	ok(main.state.zoom == zoom_before and main.state.light == light_before, "view controls ignored while paused")
	ok(main.state.folio_index == 0, "tap ignored while paused")

	await _press_overlay("SETTINGS")
	ok(main.overlay_kind == "settings", "pause -> settings")
	await _press_overlay("LARGE TEXT · OFF")
	ok(main.meta.get_setting("large_text") == true, "large text toggled on")
	ok(_find_button(main.overlay_root, "LARGE TEXT · ON") != null, "large text reflects on")
	ok(main.caption_label.get_theme_font_size("font_size") == 13, "large text enlarges caption")
	var card: Panel = main.overlay_card
	ok(card.position.y >= -0.5 and card.position.y + card.size.y <= vp.y + 0.5, "large-text settings card fits viewport")
	await _press_overlay("REDUCE MOTION · OFF")
	ok(main.meta.get_setting("reduce_motion") == true and main.paper_view.reduce_motion == true, "reduce motion applied")
	await _press_overlay("HIGH CONTRAST · OFF")
	ok(main.meta.get_setting("high_contrast") == true and main.paper_view.high_contrast == true, "high contrast applied")
	await _press_overlay("SOUND · ON")
	ok(main.meta.get_setting("sound_on") == false, "sound toggled off")
	ok(main.drone_player.volume_db <= -79.0, "drone muted")
	await _press_overlay("BACK")
	ok(main.overlay_kind == "pause", "settings back to pause")
	await _press_overlay("HOW TO READ")
	ok(main.overlay_kind == "howto", "pause -> how to read")
	card = main.overlay_card
	ok(card.position.y >= -0.5 and card.position.y + card.size.y <= vp.y + 0.5, "large-text how-to card fits viewport")
	await _press_overlay("UNDERSTOOD")
	ok(main.overlay_kind == "pause", "how-to returns to pause")
	await _press_overlay("RESUME")
	ok(main.screen == "reading" and main.overlay_root == null, "resume closes pause")
	ok(main.state.folio_index == 0 and main.state.marks_lifted() == 17, "resume keeps reading state")

	# save -> title: chapter II is now the next open chapter
	main.menu_btn.pressed.emit()
	await _wait(2)
	await _press_overlay("SAVE & RETURN TO TITLE")
	ok(main.screen == "menu", "pause save returns to menu")
	ok(main.overlay_kind == "menu", "menu overlay after saving")
	ok(main.state == null, "state nulled at title")
	ok(main.paper_view.menu_mode == true, "paper view menu mode after title")
	ok(_find_button(main.overlay_root, "READ CHAPTER II") != null, "completed chapter I shows read chapter II CTA")
	ok(_find_button(main.overlay_root, "CHAPTERS · 1/6 READ") != null, "menu shows one chapter read")
	ok(main.open_chapter(3) == false, "locked chapter IV cannot open")
	await _press_overlay("CHAPTERS")
	ok(main.overlay_kind == "chapters", "contents opens after chapter I")
	ok(_find_button(main.overlay_root, "I · The Wet Ink — READ") != null, "contents marks chapter I read")
	ok(_find_button(main.overlay_root, "II · The Spine Reads — OPEN") != null, "contents marks chapter II open")
	var ch3_row := _find_button(main.overlay_root, "III · A Hand in the Gutter — LOCKED")
	ok(ch3_row != null and ch3_row.disabled, "contents locks chapter III until II read")
	await _press_overlay("BACK")

	# ---------- Chapter II: all four leaf types with new data/choices
	await _press_overlay("READ CHAPTER II")
	ok(main.screen == "reading" and main.state != null, "read chapter II enters reading")
	ok(main.state.chapter_index == 1 and main.state.chapter_id == "ch2", "state bound to chapter II")
	ok(main.chapter_label.text == "CHAPTER II · THE SPINE READS", "chapter II header")
	ok(main.folio_title.text == "Folio 5r · The Knot Listens", "chapter II starts at 5r")
	ok(main.marks_label.text == "MARKS 0/17", "chapter II starts 0/17")
	ok(main.caption_label.text == Data.folio(0, 1)["prompt"], "chapter II prompt")
	for cb in main.choice_buttons:
		ok((cb as Button).visible == false, "chapter II choices hidden on folio 1")

	main.light_buttons["uv"].pressed.emit()
	await _wait(1)
	main.zoom_in_btn.pressed.emit()
	await _wait(1)
	main.zoom_in_btn.pressed.emit()
	await _wait(1)
	for id in ["w_a", "w_b", "w_c"]:
		_tap_interaction(id)
	ok(main.state.is_solved(), "chapter II folio 1 solved under UV")
	ok(main.overlay_kind == "folio_solved", "chapter II folio 1 overlay")
	await _press_overlay("TURN THE LEAF")

	main.light_buttons["raking"].pressed.emit()
	await _wait(1)
	main.rotate_btn.pressed.emit()
	await _wait(1)
	ok(absf(wrapf(main.state.rotation - 90.0, -180.0, 180.0)) < 0.01, "chapter II relief turns quarter turn")
	_tap_interaction("m_2")
	ok(main.state.progress_for_folio(1) == 0, "chapter II relief rejects wrong order")
	for id in ["m_1", "m_2", "m_3", "m_4"]:
		_tap_interaction(id)
	ok(main.state.is_solved(), "chapter II relief solved at 90 degrees")
	await _press_overlay("TURN THE LEAF")

	main.light_buttons["uv"].pressed.emit()
	await _wait(1)
	for id in ["h_4", "h_1", "h_5", "h_2", "h_3"]:
		_tap_interaction(id)
	ok(main.state.is_solved(), "chapter II thread solved")
	ok(main.marks_label.text == "MARKS 12/17", "chapter II marks 12/17 before letters")
	await _press_overlay("TURN THE LEAF")

	# Five letters across three lights; choice buttons update to chapter II words.
	_tap_interaction("l_b")
	main.light_buttons["uv"].pressed.emit()
	await _wait(1)
	_tap_interaction("l_o")
	_tap_interaction("l_n")
	main.light_buttons["raking"].pressed.emit()
	await _wait(1)
	_tap_interaction("l_u")
	main.light_buttons["visible"].pressed.emit()
	await _wait(1)
	_tap_interaction("l_d")
	ok(main.state.is_choice_active(), "chapter II choice phase active")
	var ch2_choices: Array = []
	for cb in main.choice_buttons:
		if (cb as Button).visible:
			ch2_choices.append((cb as Button).text)
	ok(ch2_choices == ["BOUND", "BONDS", "BLEND"], "chapter II choice labels updated")
	var wrong_ch2 := _find_button(main.ui_root, "BLEND")
	ok(wrong_ch2 != null, "chapter II wrong choice exists")
	if wrong_ch2 != null:
		wrong_ch2.pressed.emit()
		await _wait(1)
	ok(not main.state.is_solved() and main.state.is_choice_active(), "chapter II wrong choice rejected")
	var bound_btn := _find_button(main.ui_root, "BOUND")
	ok(bound_btn != null, "chapter II right choice exists")
	if bound_btn != null:
		bound_btn.pressed.emit()
		await _wait(2)
	ok(main.state.is_solved() and main.state.chapter_complete, "chapter II completes")
	ok(main.state.chapter_key == "BOUND", "chapter II key word")
	ok(main.marks_label.text == "MARKS 17/17", "chapter II marks 17/17")
	await _press_overlay("READ THE TRANSLATION")

	ok(main.overlay_kind == "chapter_complete", "chapter II translation overlay")
	var cc2 := _overlay_text()
	ok(cc2.contains("CHAPTER II · READ"), "chapter II overlay kicker")
	ok(cc2.contains("THE SPINE READS"), "chapter II overlay title")
	for line in Data.chapter(1)["translation"]:
		ok(cc2.contains(str(line)), "chapter II translation line: " + str(line))
	ok(cc2.contains("BOUND"), "chapter II overlay key word")
	ok(cc2.contains("This word opens Chapter III — A Hand in the Gutter."), "chapter II points to chapter III")
	ok(cc2.contains("Chapter III is ready to open."), "chapter II overlay says III ready")
	ok(_find_button(main.overlay_root, "TURN TO CHAPTER III ›") != null, "chapter II overlay has chapter III CTA")
	ok(_find_button(main.overlay_root, "REVIEW THE LEAVES") != null, "chapter II overlay has review")
	ok(_find_button(main.overlay_root, "RETURN TO TITLE") != null, "chapter II overlay has title")
	ok(main.meta.chapter_done("ch2") and main.meta.chapter_key("ch2") == "BOUND", "meta records chapter II")
	ok(main.meta.chapter_unlocked(2) and not main.meta.chapter_unlocked(3), "chapter III unlocked, IV still locked")

	await _press_overlay("REVIEW THE LEAVES")
	ok(main.state.chapter_index == 1 and main.state.folio_index == 0, "chapter II review starts at 5r")
	ok(main.state.marks_lifted() == 17 and main.state.chapter_complete, "chapter II review remains solved")

	# Review chapter I via pause -> CONTENTS; chapter II snapshot is preserved.
	main.menu_btn.pressed.emit()
	await _wait(2)
	await _press_overlay("CHAPTERS")
	ok(main.overlay_kind == "chapters", "pause opens contents overlay")
	ok(_find_button(main.overlay_root, "II · The Spine Reads — READ") != null, "contents marks chapter II read")
	await _press_overlay("I · The Wet Ink")
	ok(main.screen == "reading" and main.state.chapter_index == 0, "contents opens chapter I for review")
	ok(main.chapter_label.text == "CHAPTER I · THE WET INK", "chapter I header restored")
	ok(main.folio_title.text == "Folio 1v · First Stain", "chapter I review folio 1")
	ok(main.state.marks_lifted() == 17 and main.state.chapter_complete, "chapter I review fully solved")
	main.menu_btn.pressed.emit()
	await _wait(2)
	await _press_overlay("CHAPTERS")
	await _press_overlay("II · The Spine Reads")
	ok(main.state.chapter_index == 1 and main.state.marks_lifted() == 17, "chapter II snapshot survives chapter I review")
	ok(main.meta.has_snapshot(0) and main.meta.has_snapshot(1), "both completed snapshots kept")

	main.menu_btn.pressed.emit()
	await _wait(2)
	await _press_overlay("SAVE & RETURN TO TITLE")
	ok(_find_button(main.overlay_root, "READ CHAPTER III") != null, "menu offers chapter III after II read")
	ok(_find_button(main.overlay_root, "CHAPTERS · 2/6 READ") != null, "menu shows two chapters read")
	var disk2 := MetaState.new(SAVE_PATH)
	ok(disk2.load_save() == true, "final save file loads with fresh MetaState")
	ok(disk2.seen_howto == true, "persisted how-to seen")
	ok(disk2.get_setting("large_text") == true, "persisted large text")
	ok(disk2.get_setting("reduce_motion") == true, "persisted reduce motion")
	ok(disk2.get_setting("high_contrast") == true, "persisted high contrast")
	ok(disk2.get_setting("sound_on") == false, "persisted sound off")
	ok(disk2.chapter_done("ch1") and disk2.chapter_key("ch1") == "SPINE", "persisted chapter I completion")
	ok(disk2.chapter_done("ch2") and disk2.chapter_key("ch2") == "BOUND", "persisted chapter II completion")
	ok(disk2.has_reading(), "persisted reading snapshot")
	ok(int(disk2.reading.get("chapter_index", -1)) == 1, "persisted reading points at chapter II")
	var fresh = load("res://scripts/folio_state.gd").new()
	ok(fresh.load_dict(disk2.reading) == true, "persisted snapshot loads back into rules state")
	ok(fresh.chapter_index == 1 and fresh.marks_lifted() == 17 and fresh.chapter_complete == true, "persisted snapshot restores chapter II 17/17")
	var fresh1 = load("res://scripts/folio_state.gd").new()
	ok(fresh1.load_dict(disk2.snapshot_for(0)) and fresh1.chapter_index == 0 and fresh1.marks_lifted() == 17, "persisted chapter I snapshot remains complete")

	# ---------- Chapter III mid-progress survives switching to chapter I and title
	await _press_overlay("READ CHAPTER III")
	ok(main.state.chapter_index == 2 and main.chapter_label.text == "CHAPTER III · A HAND IN THE GUTTER", "chapter III opens")
	ok(main.folio_title.text == "Folio 9r · The Other Ink", "chapter III starts at 9r")
	main.light_buttons["uv"].pressed.emit()
	await _wait(1)
	main.zoom_in_btn.pressed.emit()
	await _wait(1)
	main.zoom_in_btn.pressed.emit()
	await _wait(1)
	_tap_interaction("w_a")
	ok(main.state.progress_for_folio(0) == 1, "chapter III first mark lifted")
	main.menu_btn.pressed.emit()
	await _wait(2)
	await _press_overlay("CHAPTERS")
	ok(_find_button(main.overlay_root, "III · A Hand in the Gutter — LEAF 9r") != null, "contents shows chapter III leaf progress")
	await _press_overlay("I · The Wet Ink")
	ok(main.state.chapter_index == 0, "switched away to chapter I review")
	main.menu_btn.pressed.emit()
	await _wait(2)
	await _press_overlay("SAVE & RETURN TO TITLE")
	ok(_find_button(main.overlay_root, "CONTINUE · CH III · LEAF 9r") != null, "menu resumes unfinished chapter III")
	await _press_overlay("CONTINUE · CH III · LEAF 9r")
	ok(main.state.chapter_index == 2 and main.state.folio_index == 0, "continue restores chapter III")
	ok(main.state.light == "uv" and absf(main.state.zoom - 1.5625) < 0.001, "continue restores chapter III view")
	ok(main.state.progress_for_folio(0) == 1 and main.marks_label.text == "MARKS 1/17", "continue restores chapter III progress")
	ok(main.meta.snapshot_for(1)["chapter_complete"] == true, "chapter II completion snapshot preserved")
	ok(main.capture_mode == false and main.test_mode == true, "running in test save mode")

	# ---------- Chapter IV: rotation-gated visible letter and dynamic choices
	main.debug_start_fresh(3, 3)
	ok(main.state.chapter_index == 3, "debug start binds chapter IV")
	ok(main.chapter_label.text == "CHAPTER IV · THE PALIMPSEST", "chapter IV header")
	ok(main.folio_title.text == "Folio 16v · What Lies Below", "chapter IV folio 4 title")
	_tap_interaction("l_u")
	main.light_buttons["uv"].pressed.emit()
	await _wait(1)
	_tap_interaction("l_n")
	_tap_interaction("l_r")
	main.light_buttons["visible"].pressed.emit()
	await _wait(1)
	_tap_interaction("l_d")
	ok(main.state.progress_for_folio(3) == 3, "chapter IV visible D gated at upright angle")
	main.rotate_btn.pressed.emit()
	await _wait(1)
	main.rotate_btn.pressed.emit()
	await _wait(1)
	_tap_interaction("l_d")
	ok(main.state.progress_for_folio(3) == 4, "chapter IV D lifts after half turn")
	main.light_buttons["raking"].pressed.emit()
	await _wait(1)
	_tap_interaction("l_e")
	ok(main.state.is_choice_active(), "chapter IV choice phase")
	var ch4_choices: Array = []
	for cb in main.choice_buttons:
		if (cb as Button).visible:
			ch4_choices.append((cb as Button).text)
	ok(ch4_choices == ["UNDER", "ORDER", "UNDUE"], "chapter IV choice labels updated")
	var under_btn := _find_button(main.ui_root, "UNDER")
	if under_btn != null:
		under_btn.pressed.emit()
		await _wait(2)
	ok(main.state.chapter_complete and main.state.chapter_key == "UNDER", "chapter IV completes with UNDER")
	await _press_overlay("READ THE TRANSLATION")
	var cc4 := _overlay_text()
	ok(cc4.contains("CHAPTER IV · READ") and cc4.contains("KEY WORD") and cc4.contains("UNDER"), "chapter IV completion overlay")
	ok(cc4.contains("This word opens Chapter V — What the Vellum Remembers."), "chapter IV points to chapter V")
	ok(_find_button(main.overlay_root, "TURN TO CHAPTER V ›") != null, "chapter IV has chapter V CTA")

	# ---------- Chapter VI: raking letter at quarter-turn, final chapter branch
	main.debug_start_fresh(3, 5)
	ok(main.chapter_label.text == "CHAPTER VI · THE LAST BLANK LEAF", "chapter VI header")
	ok(main.folio_title.text == "Folio 24v · What You Will Write", "chapter VI folio 4 title")
	_tap_interaction("l_b")
	main.light_buttons["uv"].pressed.emit()
	await _wait(1)
	_tap_interaction("l_l")
	_tap_interaction("l_k")
	main.light_buttons["raking"].pressed.emit()
	await _wait(1)
	_tap_interaction("l_a")
	ok(main.state.progress_for_folio(3) == 3, "chapter VI raking A gated at upright angle")
	main.rotate_btn.pressed.emit()
	await _wait(1)
	_tap_interaction("l_a")
	ok(main.state.progress_for_folio(3) == 4, "chapter VI A lifts at quarter turn")
	main.light_buttons["visible"].pressed.emit()
	await _wait(1)
	_tap_interaction("l_n")
	ok(main.state.is_choice_active(), "chapter VI choice phase")
	var ch6_choices: Array = []
	for cb in main.choice_buttons:
		if (cb as Button).visible:
			ch6_choices.append((cb as Button).text)
	ok(ch6_choices == ["BLANK", "BLINK", "BLACK"], "chapter VI choice labels updated")
	var blank_btn := _find_button(main.ui_root, "BLANK")
	if blank_btn != null:
		blank_btn.pressed.emit()
		await _wait(2)
	ok(main.state.chapter_complete and main.state.chapter_key == "BLANK", "chapter VI completes with BLANK")
	await _press_overlay("READ THE TRANSLATION")
	var cc6 := _overlay_text()
	ok(cc6.contains("CHAPTER VI · READ") and cc6.contains("BLANK"), "chapter VI completion overlay")
	ok(cc6.contains("The last word seals the book. Every chapter is now read."), "final chapter closing note")
	ok(_find_button(main.overlay_root, "TURN TO CHAPTER") == null, "final chapter has no next chapter CTA")
	var ret_btn := _find_button(main.overlay_root, "RETURN TO TITLE")
	ok(ret_btn != null, "final chapter has return to title")
	if ret_btn != null:
		ret_btn.pressed.emit()
		await _wait(2)
	ok(main.overlay_kind == "menu", "final chapter returns to title")
	ok(_find_button(main.overlay_root, "READ CHAPTER I") != null, "debug-started chapter VI leaves chapter I as next open")
	ok(_find_button(main.overlay_root, "CHAPTERS · 1/6 READ") != null, "debug book ledger has one chapter")

	print("PLAYTHROUGH %s : %d checks, %d fails" % ["PASS" if fails == 0 else "FAIL", checks, fails])
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	quit(0 if fails == 0 else 1)