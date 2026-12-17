extends Node2D
## Hidden Ones: The Unreadable — scene shell, UI, overlays, audio and input.

const Data = preload("res://scripts/folio_data.gd")
const FolioState = preload("res://scripts/folio_state.gd")
const MetaState = preload("res://scripts/meta_state.gd")
const PaperView = preload("res://scripts/paper_view.gd")

const FONT_SERIF = preload("res://assets/fonts/DejaVuSerif.ttf")
const FONT_SERIF_BOLD = preload("res://assets/fonts/DejaVuSerif-Bold.ttf")
const FONT_SERIF_ITALIC = preload("res://assets/fonts/DejaVuSerif-Italic.ttf")

const COL_TEXT := Color(0.94, 0.89, 0.79)
const COL_DIM := Color(0.65, 0.58, 0.47)
const COL_FAINT := Color(0.48, 0.42, 0.35)
const COL_ACCENT := Color(0.94, 0.73, 0.42)
const COL_CARD := Color(0.072, 0.055, 0.041, 0.975)
const COL_BORDER := Color(0.43, 0.34, 0.23, 0.92)
const COL_SEAL := Color(0.62, 0.16, 0.12)

var state: FolioState
var meta: MetaState
var paper_view: Control
var anim_time := 0.0

var screen := "menu"
var overlay_kind := ""
var overlay_layer: CanvasLayer
var overlay_root: Control
var overlay_card: Panel
var ui_layer: CanvasLayer
var ui_root: Control

var chapter_label: Label
var folio_title: Label
var marks_label: Label
var caption_label: Label
var footer_label: Label
var menu_btn: Button
var light_buttons: Dictionary = {}
var choice_buttons: Array = []
var zoom_out_btn: Button
var zoom_in_btn: Button
var rotate_btn: Button
var hint_btn: Button
var turn_btn: Button

var howto_from := "menu"
var settings_from := "menu"
var chapters_from := "menu"
var menu_primary_text := "BEGIN READING"
var capture_mode := false
var test_mode := false

var drone_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var sfx_cache: Dictionary = {}
var last_sfx := ""


func _ready() -> void:
	capture_mode = OS.get_environment("UNREADABLE_CAPTURE") == "1"
	test_mode = OS.get_environment("UNREADABLE_TEST") == "1"
	var save_path := MetaState.DEFAULT_SAVE_PATH
	if capture_mode:
		save_path = "user://unreadable_capture_save.json"
	elif test_mode:
		save_path = "user://unreadable_test_save.json"
	meta = MetaState.new(save_path)
	if not (capture_mode or test_mode):
		meta.load_save()
	state = null
	_build_scene()
	_build_reading_ui()
	_build_audio()
	_layout_ui()
	get_viewport().size_changed.connect(_on_view_resized)
	_apply_settings()
	show_title()


func _build_scene() -> void:
	paper_view = PaperView.new()
	paper_view.name = "PaperView"
	paper_view.position = Vector2.ZERO
	paper_view.size = get_viewport_rect().size
	add_child(paper_view)
	paper_view.tapped.connect(_on_paper_tapped)
	paper_view.drag_rotated.connect(_on_drag_rotated)
	paper_view.drag_finished.connect(_on_drag_finished)
	paper_view.zoom_gesture.connect(_on_zoom_gesture)
	paper_view.gesture_ended.connect(_on_gesture_ended)
	overlay_layer = CanvasLayer.new()
	overlay_layer.layer = 4
	add_child(overlay_layer)


func _build_reading_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 2
	add_child(ui_layer)
	ui_root = Control.new()
	ui_root.name = "ReadingUI"
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(ui_root)

	chapter_label = _make_label("CHAPTER I · THE WET INK", 9, COL_ACCENT, FONT_SERIF_BOLD)
	ui_root.add_child(chapter_label)
	marks_label = _make_label("MARKS 0/17", 9, COL_DIM, FONT_SERIF)
	marks_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ui_root.add_child(marks_label)
	folio_title = _make_label("Folio 1v · First Stain", 16, COL_TEXT, FONT_SERIF)
	ui_root.add_child(folio_title)
	menu_btn = Button.new()
	menu_btn.text = "MENU"
	menu_btn.focus_mode = Control.FOCUS_NONE
	menu_btn.pressed.connect(_on_menu_pressed)
	ui_root.add_child(menu_btn)

	caption_label = _make_label("", 11, COL_TEXT, FONT_SERIF)
	caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ui_root.add_child(caption_label)

	for mode in Data.LIGHTS:
		var b := Button.new()
		b.text = str(Data.LIGHT_LABELS[mode])
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_on_light_pressed.bind(mode))
		ui_root.add_child(b)
		light_buttons[mode] = b

	var first_choices: Array = Data.folio(3)["solution"]["choices"]
	for i in range(first_choices.size()):
		var cb := Button.new()
		cb.text = str(first_choices[i])
		cb.focus_mode = Control.FOCUS_NONE
		cb.visible = false
		cb.pressed.connect(_on_choice_button_pressed.bind(i))
		ui_root.add_child(cb)
		choice_buttons.append(cb)

	zoom_out_btn = _make_action_button("−", _on_zoom_out)
	zoom_in_btn = _make_action_button("+", _on_zoom_in)
	rotate_btn = _make_action_button("ROTATE", _on_rotate_pressed)
	hint_btn = _make_action_button("HINT", _on_hint_pressed)
	turn_btn = _make_action_button("TURN ›", _on_turn_pressed)
	footer_label = _make_label("DRAG TO TURN · PINCH TO MAGNIFY", 8, COL_FAINT, FONT_SERIF)
	footer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui_root.add_child(footer_label)


func _make_action_button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	ui_root.add_child(b)
	return b


func _make_label(text: String, fs: int, color: Color, font: Font) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _fs(base: int) -> int:
	return base + (2 if meta != null and meta.get_setting("large_text") else 0)


func _build_audio() -> void:
	drone_player = _make_audio("desk_drone.wav", true)
	sfx_player = _make_audio("lift.wav", false)
	for n in ["lift", "step", "slip", "solve", "turn", "click", "light", "seal"]:
		var path := "res://assets/audio/%s.wav" % n
		if ResourceLoader.exists(path):
			sfx_cache[n] = load(path)


func _make_audio(file_name: String, loop: bool) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	add_child(p)
	var path := "res://assets/audio/" + file_name
	if ResourceLoader.exists(path):
		var st = load(path)
		if loop and st is AudioStreamWAV:
			st.loop_mode = AudioStreamWAV.LOOP_FORWARD
			st.loop_begin = 0
			st.loop_end = int(st.get_length() * st.mix_rate)
		p.stream = st
	return p


func _sfx(name: String) -> void:
	last_sfx = name
	if meta == null or not meta.get_setting("sound_on"):
		return
	if sfx_cache.has(name) and sfx_player != null:
		sfx_player.stream = sfx_cache[name]
		sfx_player.play()


func _apply_settings() -> void:
	if paper_view != null:
		paper_view.reduce_motion = meta.get_setting("reduce_motion")
		paper_view.high_contrast = meta.get_setting("high_contrast")
	if drone_player != null:
		drone_player.volume_db = -17.0 if meta.get_setting("sound_on") else -80.0
		if drone_player.stream != null and not drone_player.playing and meta.get_setting("sound_on"):
			drone_player.play()
	if ui_root != null:
		_layout_ui()
	if state != null and screen == "reading":
		_refresh_reading_ui()
	if paper_view != null:
		paper_view.queue_redraw()


func _on_view_resized() -> void:
	_layout_ui()
	if overlay_kind != "":
		_open_overlay(overlay_kind)


func _stylebox(bg: Color, border: Color, bw: int = 1, radius: int = 3, pad_h: int = 10, pad_v: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


func _style_button(btn: Button, primary: bool = false, font_size: int = 11, accent: Color = COL_ACCENT, bold: bool = false) -> void:
	var normal_bg := Color(0.11, 0.085, 0.06, 0.94)
	var hover_bg := Color(0.19, 0.14, 0.095, 0.96)
	var pressed_bg := Color(0.07, 0.055, 0.04, 1.0)
	var font_col := COL_TEXT
	if primary:
		normal_bg = Color(accent.r * 0.30, accent.g * 0.24, accent.b * 0.16, 0.97)
		hover_bg = Color(accent.r * 0.42, accent.g * 0.34, accent.b * 0.22, 0.99)
		pressed_bg = Color(accent.r * 0.20, accent.g * 0.16, accent.b * 0.10, 1.0)
		font_col = Color(1.0, 0.93, 0.80)
	btn.add_theme_stylebox_override("normal", _stylebox(normal_bg, COL_BORDER, 1, 3, 8, 4))
	btn.add_theme_stylebox_override("hover", _stylebox(hover_bg, accent, 1, 3, 8, 4))
	btn.add_theme_stylebox_override("pressed", _stylebox(pressed_bg, accent, 1, 3, 8, 4))
	btn.add_theme_stylebox_override("focus", _stylebox(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 3, 8, 4))
	btn.add_theme_stylebox_override("disabled", _stylebox(Color(0.065, 0.052, 0.04, 0.78), Color(0.22, 0.18, 0.13, 0.6), 1, 3, 8, 4))
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.84))
	btn.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
	btn.add_theme_color_override("font_focus_color", font_col)
	btn.add_theme_color_override("font_disabled_color", Color(0.38, 0.34, 0.29))
	btn.add_theme_font_override("font", FONT_SERIF_BOLD if (bold or primary) else FONT_SERIF)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.focus_mode = Control.FOCUS_NONE


func _layout_ui() -> void:
	if paper_view == null or ui_root == null:
		return
	var vp := get_viewport_rect().size
	paper_view.position = Vector2.ZERO
	paper_view.size = vp
	ui_root.position = Vector2.ZERO
	ui_root.size = vp
	chapter_label.position = Vector2(14.0, 8.0)
	chapter_label.size = Vector2(vp.x - 134.0, 16.0)
	chapter_label.add_theme_font_size_override("font_size", _fs(8))
	marks_label.position = Vector2(vp.x - 112.0, 8.0)
	marks_label.size = Vector2(98.0, 16.0)
	marks_label.add_theme_font_size_override("font_size", _fs(9))
	folio_title.position = Vector2(14.0, 23.0)
	folio_title.size = Vector2(vp.x - 72.0, 28.0)
	folio_title.add_theme_font_size_override("font_size", _fs(16))
	menu_btn.position = Vector2(vp.x - 54.0, 24.0)
	menu_btn.size = Vector2(42.0, 24.0)
	_style_button(menu_btn, false, _fs(8))

	var dock_w := minf(vp.x - 24.0, 420.0)
	var dock_x := (vp.x - dock_w) * 0.5
	caption_label.position = Vector2(12.0, vp.y - 200.0)
	caption_label.size = Vector2(vp.x - 24.0, 44.0)
	caption_label.add_theme_font_size_override("font_size", _fs(11))

	var row1_y := vp.y - 150.0
	var light_w := (dock_w - 12.0) / 3.0
	var i := 0
	for mode in Data.LIGHTS:
		var lb: Button = light_buttons[mode]
		lb.position = Vector2(dock_x + float(i) * (light_w + 6.0), row1_y)
		lb.size = Vector2(light_w, 38.0)
		i += 1
	var choice_w := (dock_w - 12.0) / 3.0
	for j in range(choice_buttons.size()):
		var cb: Button = choice_buttons[j]
		cb.position = Vector2(dock_x + float(j) * (choice_w + 6.0), row1_y)
		cb.size = Vector2(choice_w, 38.0)

	var row2_y := vp.y - 104.0
	zoom_out_btn.position = Vector2(dock_x, row2_y)
	zoom_out_btn.size = Vector2(38.0, 38.0)
	zoom_in_btn.position = Vector2(dock_x + 44.0, row2_y)
	zoom_in_btn.size = Vector2(38.0, 38.0)
	rotate_btn.position = Vector2(dock_x + 88.0, row2_y)
	rotate_btn.size = Vector2(76.0, 38.0)
	hint_btn.position = Vector2(dock_x + 170.0, row2_y)
	hint_btn.size = Vector2(70.0, 38.0)
	turn_btn.position = Vector2(dock_x + 246.0, row2_y)
	turn_btn.size = Vector2(maxf(60.0, dock_w - 246.0), 38.0)
	_style_button(zoom_out_btn, false, _fs(18))
	_style_button(zoom_in_btn, false, _fs(18))
	_style_button(rotate_btn, false, _fs(10))
	_style_button(hint_btn, false, _fs(10))
	_style_button(turn_btn, true, _fs(10), COL_ACCENT, true)
	footer_label.position = Vector2(12.0, vp.y - 58.0)
	footer_label.size = Vector2(vp.x - 24.0, 16.0)
	footer_label.add_theme_font_size_override("font_size", _fs(8))
	if overlay_root != null:
		_layout_overlay()


func _layout_overlay() -> void:
	if overlay_root == null:
		return
	var vp := get_viewport_rect().size
	overlay_root.position = Vector2.ZERO
	overlay_root.size = vp
	for c in overlay_root.get_children():
		if c is ColorRect and c.name == "Scrim":
			(c as ColorRect).position = Vector2.ZERO
			(c as ColorRect).size = vp
	if overlay_card != null and is_instance_valid(overlay_card):
		overlay_card.position = Vector2((vp.x - overlay_card.size.x) * 0.5, maxf(12.0, (vp.y - overlay_card.size.y) * 0.5))


func _on_paper_tapped(uv: Vector2) -> void:
	if screen != "reading" or overlay_root != null or state == null:
		return
	var ev: Dictionary = state.tap_at(uv)
	_handle_tap_event(ev)


func _handle_tap_event(ev: Dictionary) -> void:
	var kind := str(ev.get("type", ""))
	match kind:
		"hidden", "miss", "already", "idle":
			_sfx("click")
		"lift", "step":
			_sfx("lift")
			meta.total_lifts += 1
		"choice":
			_sfx("lift")
			meta.total_lifts += 1
		"slip":
			_sfx("slip")
			meta.total_wrong += 1
			paper_view.flash_wrong()
		"solved":
			_sfx("seal")
			meta.total_lifts += 1
			meta.store_reading(state)
			meta.save()
			_refresh_reading_ui()
			_open_overlay("folio_solved")
			return
		"wrong_choice":
			_sfx("slip")
			meta.total_wrong += 1
			paper_view.flash_wrong()
		_:
			pass
	meta.store_reading(state)
	meta.save()
	_refresh_reading_ui()
	paper_view.queue_redraw()


func _on_light_pressed(mode: String) -> void:
	if screen != "reading" or overlay_root != null or state == null:
		return
	if state.set_light(mode):
		_sfx("light")
		paper_view.visible_since.clear()
		meta.store_reading(state)
		meta.save()
		_refresh_reading_ui()
		paper_view.queue_redraw()


func _on_rotate_pressed() -> void:
	if screen != "reading" or overlay_root != null or state == null:
		return
	state.rotate_by(90.0)
	_sfx("click")
	_commit_view_change()


func _on_zoom_out() -> void:
	if screen != "reading" or overlay_root != null or state == null:
		return
	var before: float = state.zoom
	state.zoom_by(1.0 / Data.ZOOM_STEP)
	if absf(state.zoom - before) > 0.0001:
		_sfx("click")
		_commit_view_change()


func _on_zoom_in() -> void:
	if screen != "reading" or overlay_root != null or state == null:
		return
	var before: float = state.zoom
	state.zoom_by(Data.ZOOM_STEP)
	if absf(state.zoom - before) > 0.0001:
		_sfx("click")
		_commit_view_change()


func _commit_view_change() -> void:
	if state == null:
		return
	meta.store_reading(state)
	meta.save()
	_refresh_reading_ui()
	paper_view.queue_redraw()


func _on_drag_rotated(delta_deg: float) -> void:
	if screen != "reading" or overlay_root != null or state == null:
		return
	state.set_rotation(state.rotation + delta_deg)
	paper_view.queue_redraw()


func _on_drag_finished() -> void:
	if screen != "reading" or overlay_root != null or state == null:
		return
	_commit_view_change()


func _on_zoom_gesture(ratio: float) -> void:
	if screen != "reading" or overlay_root != null or state == null:
		return
	state.zoom_by(ratio)
	paper_view.queue_redraw()


func _on_gesture_ended() -> void:
	if screen != "reading" or overlay_root != null or state == null:
		return
	_commit_view_change()


func _on_hint_pressed() -> void:
	if screen != "reading" or overlay_root != null or state == null or state.is_solved():
		return
	_sfx("click")
	_open_overlay("hint")


func _on_choice_button_pressed(index: int) -> void:
	if screen != "reading" or overlay_root != null or state == null:
		return
	var choices: Array = state.current_folio().get("solution", {}).get("choices", [])
	if index < 0 or index >= choices.size():
		return
	_on_choice_pressed(str(choices[index]))


func _on_choice_pressed(word: String) -> void:
	if screen != "reading" or overlay_root != null or state == null:
		return
	var ev: Dictionary = state.choose(word)
	match str(ev.get("type", "")):
		"invalid":
			_sfx("click")
			meta.store_reading(state)
			meta.save()
			_refresh_reading_ui()
		"wrong_choice":
			_sfx("slip")
			meta.total_wrong += 1
			paper_view.flash_wrong()
			meta.store_reading(state)
			meta.save()
			_refresh_reading_ui()
		"solved":
			_sfx("seal")
			meta.total_lifts += 1
			meta.store_reading(state)
			meta.save()
			_refresh_reading_ui()
			_open_overlay("folio_solved")
		_:
			pass


func _on_turn_pressed() -> void:
	if screen != "reading" or overlay_root != null or state == null or not state.is_solved():
		return
	if state.folio_index >= Data.folio_count(state.chapter_index) - 1:
		_open_overlay("chapter_complete")
		return
	state.next_folio()
	_sfx("turn")
	paper_view.visible_since.clear()
	meta.store_reading(state)
	meta.save()
	_refresh_reading_ui()
	paper_view.queue_redraw()


func _refresh_reading_ui() -> void:
	if state == null or caption_label == null:
		return
	var chapter_def: Dictionary = Data.chapter(state.chapter_index)
	chapter_label.text = "CHAPTER %s · %s" % [str(chapter_def["roman"]), str(chapter_def["title"]).to_upper()]
	marks_label.text = "MARKS %d/%d" % [state.marks_lifted(), Data.total_marks(state.chapter_index)]
	var f: Dictionary = state.current_folio()
	folio_title.text = "Folio %s · %s" % [str(f["leaf"]), str(f["title"])]
	var prompt := state.prompt_text()
	caption_label.text = prompt
	if state.message == "":
		caption_label.add_theme_font_override("font", FONT_SERIF_ITALIC)
		caption_label.add_theme_color_override("font_color", COL_DIM)
	else:
		caption_label.add_theme_font_override("font", FONT_SERIF)
		caption_label.add_theme_color_override("font_color", COL_TEXT)

	var choosing: bool = state.is_choice_active()
	for mode in Data.LIGHTS:
		var lb: Button = light_buttons[mode]
		lb.visible = not choosing
		var active: bool = str(state.light) == mode and not choosing
		_style_button(lb, active, _fs(10), Data.LIGHT_ACCENTS[mode], active)
	var cur_choices: Array = f.get("solution", {}).get("choices", [])
	for j in range(choice_buttons.size()):
		var cb: Button = choice_buttons[j]
		if j < cur_choices.size():
			cb.text = str(cur_choices[j])
			cb.visible = choosing
			_style_button(cb, true, _fs(14), COL_ACCENT, true)
		else:
			cb.visible = false

	zoom_out_btn.disabled = state.zoom <= Data.ZOOM_MIN + 0.001
	zoom_in_btn.disabled = state.zoom >= Data.ZOOM_MAX - 0.001
	hint_btn.disabled = state.is_solved()
	turn_btn.disabled = not state.is_solved()
	if state.folio_index >= Data.folio_count(state.chapter_index) - 1:
		turn_btn.text = "FINISH ›"
	else:
		turn_btn.text = "TURN ›"
	_style_button(turn_btn, state.is_solved(), _fs(10), COL_ACCENT, true)
	footer_label.text = "LEAF READ · DRAG TO INSPECT" if state.is_solved() else "DRAG TO TURN · PINCH TO MAGNIFY"


func _clear_overlay() -> void:
	if overlay_root != null and is_instance_valid(overlay_root):
		overlay_root.queue_free()
	overlay_root = null
	overlay_card = null
	overlay_kind = ""


func _new_overlay_root() -> Control:
	if overlay_root != null and is_instance_valid(overlay_root):
		overlay_root.queue_free()
	overlay_root = Control.new()
	overlay_root.name = "Overlay"
	overlay_root.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_root.position = Vector2.ZERO
	overlay_root.size = get_viewport_rect().size
	overlay_layer.add_child(overlay_root)
	overlay_card = null
	return overlay_root


func _add_scrim(alpha: float) -> ColorRect:
	var sc := ColorRect.new()
	sc.name = "Scrim"
	sc.color = Color(0.018, 0.013, 0.009, alpha)
	sc.position = Vector2.ZERO
	sc.size = get_viewport_rect().size
	sc.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_root.add_child(sc)
	return sc


func _add_card(cw: float, ch: float) -> Panel:
	var card := Panel.new()
	var sb := _stylebox(COL_CARD, COL_BORDER, 1, 5, 0, 0)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	sb.shadow_size = 12
	card.add_theme_stylebox_override("panel", sb)
	card.size = Vector2(cw, ch)
	var vp := get_viewport_rect().size
	card.position = Vector2((vp.x - cw) * 0.5, maxf(12.0, (vp.y - ch) * 0.5))
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_root.add_child(card)
	overlay_card = card
	return card


func _text_h(text: String, width: float, fs: int, font: Font) -> float:
	# Measure with a real wrapped Label in the tree. Font.get_multiline_string_size
	# ignores the theme line spacing and measures blank paragraph lines differently,
	# which under-sized cards and made buttons overlap the last lines.
	if overlay_root != null and is_instance_valid(overlay_root) and overlay_root.is_inside_tree():
		var probe := _make_label(text, fs, Color.WHITE, font)
		probe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		probe.size = Vector2(width, 10.0)
		overlay_root.add_child(probe)
		var h := probe.get_minimum_size().y
		overlay_root.remove_child(probe)
		probe.free()
		return h + 2.0
	return font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, fs).y + 4.0


func _add_overlay_label(parent: Control, text: String, pos: Vector2, sz: Vector2, fs: int, color: Color, font: Font, align: int = HORIZONTAL_ALIGNMENT_LEFT, wrap: bool = false) -> Label:
	var l := _make_label(text, fs, color, font)
	l.horizontal_alignment = align
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size = sz
	parent.add_child(l)
	# Position must be assigned after entering the tree: setting it earlier makes
	# wrapped Labels collapse back to one unwrapped line on the next layout pass.
	l.position = pos
	return l


func _add_overlay_button(parent: Control, text: String, pos: Vector2, sz: Vector2, primary: bool, fs: int, action: Callable, bold: bool = true) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	_style_button(b, primary, fs, COL_ACCENT, bold)
	b.pressed.connect(action)
	parent.add_child(b)
	# Apply geometry after entering the tree so a long label's cached minimum
	# width cannot leave the button wider than its card row.
	b.position = pos
	b.size = sz
	return b


func _add_divider(parent: Control, pos: Vector2, width: float) -> ColorRect:
	var line := ColorRect.new()
	line.color = Color(COL_BORDER.r, COL_BORDER.g, COL_BORDER.b, 0.55)
	line.position = pos
	line.size = Vector2(width, 1.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)
	return line


func _open_overlay(kind: String) -> void:
	overlay_kind = kind
	_new_overlay_root()
	if kind == "menu":
		_build_menu_overlay()
		screen = "menu"
	elif kind == "howto":
		_build_howto_overlay()
		screen = "overlay"
	elif kind == "settings":
		_build_settings_overlay()
		screen = "overlay"
	elif kind == "pause":
		_build_pause_overlay()
		screen = "overlay"
	elif kind == "hint":
		_build_hint_overlay()
		screen = "overlay"
	elif kind == "folio_solved":
		_build_folio_solved_overlay()
		screen = "overlay"
	elif kind == "chapter_complete":
		_build_chapter_complete_overlay()
		screen = "overlay"
	elif kind == "chapters":
		_build_chapters_overlay()
		screen = "overlay"
	_layout_overlay()
	paper_view.queue_redraw()


func _build_menu_overlay() -> void:
	var vp := get_viewport_rect().size
	_add_scrim(0.24)
	var kicker_y := vp.y * 0.075
	_add_overlay_label(overlay_root, "THE HIDDEN ONES · A READING IN SIX LEAVES", Vector2(12.0, kicker_y), Vector2(vp.x - 24.0, 18.0), _fs(9), COL_ACCENT, FONT_SERIF_BOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var title_y := kicker_y + 22.0
	_add_overlay_label(overlay_root, "THE\nUNREADABLE", Vector2(12.0, title_y), Vector2(vp.x - 24.0, 88.0), _fs(32), COL_TEXT, FONT_SERIF_BOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var sub_y := title_y + 98.0
	var sub_band := ColorRect.new()
	sub_band.color = Color(0.035, 0.026, 0.019, 0.80)
	sub_band.position = Vector2(34.0, sub_y - 5.0)
	sub_band.size = Vector2(vp.x - 68.0, 46.0)
	sub_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_root.add_child(sub_band)
	_add_overlay_label(overlay_root, "The seventy-second leaf is still writing itself.", Vector2(40.0, sub_y), Vector2(vp.x - 80.0, 40.0), _fs(12), COL_TEXT, FONT_SERIF_ITALIC, HORIZONTAL_ALIGNMENT_CENTER, true)

	var menu_info: Dictionary = _menu_info()
	menu_primary_text = str(menu_info.get("text", "BEGIN READING"))
	var bw := minf(250.0, vp.x - 80.0)
	var bx := (vp.x - bw) * 0.5
	var primary_y := vp.y - 210.0
	_add_overlay_button(overlay_root, menu_primary_text, Vector2(bx, primary_y), Vector2(bw, 46.0), true, _fs(13), _on_primary_menu_pressed, true)
	var sec_y := primary_y + 56.0
	var sec_w := (bw - 12.0) * 0.5
	_add_overlay_button(overlay_root, "HOW TO READ", Vector2(bx, sec_y), Vector2(sec_w, 40.0), false, _fs(10), _on_howto_pressed, false)
	_add_overlay_button(overlay_root, "SETTINGS", Vector2(bx + sec_w + 12.0, sec_y), Vector2(sec_w, 40.0), false, _fs(10), _on_settings_pressed, false)
	_add_overlay_button(overlay_root, "CHAPTERS · %d/%d READ" % [meta.completed_count(), Data.chapter_count()], Vector2(bx, sec_y + 46.0), Vector2(bw, 32.0), false, _fs(9), _on_chapters_pressed.bind("menu"), false)
	_add_overlay_label(overlay_root, "SIX CHAPTERS · 24 FOLIOS · 102 MARKS", Vector2(12.0, vp.y - 70.0), Vector2(vp.x - 24.0, 16.0), _fs(8), COL_DIM, FONT_SERIF, HORIZONTAL_ALIGNMENT_CENTER)
	_add_overlay_label(overlay_root, "NO ADS · NO IN-APP PURCHASES · PLAYS OFFLINE", Vector2(12.0, vp.y - 48.0), Vector2(vp.x - 24.0, 16.0), _fs(8), COL_FAINT, FONT_SERIF, HORIZONTAL_ALIGNMENT_CENTER)


func _build_howto_overlay() -> void:
	var vp := get_viewport_rect().size
	_add_scrim(0.68)
	var cw := minf(vp.x - 24.0, 342.0)
	var inner := cw - 40.0
	var body := "• Each leaf is a room. Tap a glowing mark to lift it from the page.\n\n• Three lights reveal different ink: VISIBLE, UV and RAKING.\n\n• Drag the leaf to turn it. Pinch, or use − and +, to magnify. Some marks wait upside down or up close.\n\n• A sequence resets if the order slips. HINT costs nothing.\n\n• Read all four leaves to recover the chapter translation and its key word."
	var body_fs := _fs(12)
	var body_h := _text_h(body, inner, body_fs, FONT_SERIF)
	var btn_y := 72.0 + body_h + 12.0
	var ch := btn_y + 40.0 + 20.0
	var card := _add_card(cw, ch)
	_add_overlay_label(card, "HOW TO READ", Vector2(20.0, 18.0), Vector2(inner, 14.0), _fs(9), COL_ACCENT, FONT_SERIF_BOLD)
	_add_overlay_label(card, "A leaf is a room.", Vector2(20.0, 36.0), Vector2(inner, 28.0), _fs(20), COL_TEXT, FONT_SERIF_BOLD)
	_add_overlay_label(card, body, Vector2(20.0, 72.0), Vector2(inner, body_h), body_fs, COL_TEXT, FONT_SERIF, HORIZONTAL_ALIGNMENT_LEFT, true)
	_add_overlay_button(card, "UNDERSTOOD", Vector2(20.0, btn_y), Vector2(inner, 40.0), true, _fs(11), _on_howto_understood, true)


func _build_settings_overlay() -> void:
	var vp := get_viewport_rect().size
	_add_scrim(0.68)
	var cw := minf(vp.x - 24.0, 342.0)
	var inner := cw - 40.0
	var defs := [
		["reduce_motion", "REDUCE MOTION"],
		["high_contrast", "HIGH CONTRAST"],
		["large_text", "LARGE TEXT"],
		["sound_on", "SOUND"],
	]
	var first_y := 72.0
	var btn_h := 38.0
	var gap := 8.0
	var back_y := first_y + float(defs.size()) * btn_h + float(defs.size() - 1) * gap + 14.0
	var ch := back_y + 40.0 + 20.0
	var card := _add_card(cw, ch)
	_add_overlay_label(card, "SETTINGS", Vector2(20.0, 18.0), Vector2(inner, 14.0), _fs(9), COL_ACCENT, FONT_SERIF_BOLD)
	_add_overlay_label(card, "Reading comfort", Vector2(20.0, 36.0), Vector2(inner, 28.0), _fs(19), COL_TEXT, FONT_SERIF_BOLD)
	for i in range(defs.size()):
		var key: String = defs[i][0]
		var label: String = defs[i][1]
		var on: bool = meta.get_setting(key)
		var text := "%s · %s" % [label, "ON" if on else "OFF"]
		var y := first_y + float(i) * (btn_h + gap)
		_add_overlay_button(card, text, Vector2(20.0, y), Vector2(inner, btn_h), on, _fs(11), _on_toggle_setting.bind(key), on)
	_add_overlay_button(card, "BACK", Vector2(20.0, back_y), Vector2(inner, 40.0), true, _fs(11), _on_settings_back, true)


func _build_pause_overlay() -> void:
	var vp := get_viewport_rect().size
	_add_scrim(0.68)
	var cw := minf(vp.x - 24.0, 342.0)
	var inner := cw - 40.0
	var first_y := 92.0
	var btn_h := 40.0
	var gap := 8.0
	var ch := first_y + 5.0 * btn_h + 4.0 * gap + 20.0
	var card := _add_card(cw, ch)
	_add_overlay_label(card, "PAUSED", Vector2(20.0, 18.0), Vector2(inner, 14.0), _fs(9), COL_ACCENT, FONT_SERIF_BOLD)
	var title := "Paused"
	var sub := ""
	if state != null:
		var f: Dictionary = state.current_folio()
		title = str(f["title"])
		sub = "Chapter %s · Folio %s · %d of %d marks" % [str(Data.chapter(state.chapter_index)["roman"]), str(f["leaf"]), state.progress_for_folio(state.folio_index), Data.required_count(f)]
	_add_overlay_label(card, title, Vector2(20.0, 36.0), Vector2(inner, 26.0), _fs(20), COL_TEXT, FONT_SERIF_BOLD)
	if sub != "":
		_add_overlay_label(card, sub, Vector2(20.0, 64.0), Vector2(inner, 20.0), _fs(10), COL_DIM, FONT_SERIF_ITALIC)
	_add_overlay_button(card, "RESUME", Vector2(20.0, first_y), Vector2(inner, btn_h), true, _fs(11), _on_pause_resume, true)
	_add_overlay_button(card, "CHAPTERS", Vector2(20.0, first_y + (btn_h + gap)), Vector2(inner, btn_h), false, _fs(11), _on_pause_chapters, false)
	_add_overlay_button(card, "HOW TO READ", Vector2(20.0, first_y + 2.0 * (btn_h + gap)), Vector2(inner, btn_h), false, _fs(11), _on_pause_howto, false)
	_add_overlay_button(card, "SETTINGS", Vector2(20.0, first_y + 3.0 * (btn_h + gap)), Vector2(inner, btn_h), false, _fs(11), _on_pause_settings, false)
	_add_overlay_button(card, "SAVE & RETURN TO TITLE", Vector2(20.0, first_y + 4.0 * (btn_h + gap)), Vector2(inner, btn_h), false, _fs(10), _on_pause_title, false)


func _build_hint_overlay() -> void:
	var vp := get_viewport_rect().size
	_add_scrim(0.62)
	var cw := minf(vp.x - 24.0, 342.0)
	var inner := cw - 40.0
	var hint := state.request_hint() if state != null else ""
	var fs := _fs(12)
	var body_h := _text_h(hint, inner, fs, FONT_SERIF_ITALIC)
	var btn_y := 68.0 + body_h + 14.0
	var ch := btn_y + 40.0 + 20.0
	var card := _add_card(cw, ch)
	_add_overlay_label(card, "HINT", Vector2(20.0, 18.0), Vector2(inner, 14.0), _fs(9), COL_ACCENT, FONT_SERIF_BOLD)
	_add_overlay_label(card, "The page offers a nudge.", Vector2(20.0, 36.0), Vector2(inner, 26.0), _fs(18), COL_TEXT, FONT_SERIF_BOLD)
	_add_overlay_label(card, hint, Vector2(20.0, 68.0), Vector2(inner, body_h), fs, COL_TEXT, FONT_SERIF_ITALIC, HORIZONTAL_ALIGNMENT_LEFT, true)
	_add_overlay_button(card, "GOT IT", Vector2(20.0, btn_y), Vector2(inner, 40.0), true, _fs(11), _on_hint_got_it, true)


func _build_folio_solved_overlay() -> void:
	if state == null:
		return
	var vp := get_viewport_rect().size
	_add_scrim(0.60)
	var cw := minf(vp.x - 24.0, 342.0)
	var inner := cw - 40.0
	var f: Dictionary = state.current_folio()
	var fragment := str(f["fragment"])
	var frag_fs := _fs(14)
	var frag_h := _text_h(fragment, inner, frag_fs, FONT_SERIF_ITALIC)
	var divider_y := 72.0 + frag_h + 14.0
	var primary_y := divider_y + 16.0
	var secondary_y := primary_y + 50.0
	var ch := secondary_y + 36.0 + 20.0
	var card := _add_card(cw, ch)
	_add_overlay_label(card, "LEAF READ · FOLIO %s" % str(f["leaf"]).to_upper(), Vector2(20.0, 18.0), Vector2(inner, 14.0), _fs(9), COL_ACCENT, FONT_SERIF_BOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_add_overlay_label(card, str(f["title"]), Vector2(20.0, 36.0), Vector2(inner, 30.0), _fs(21), COL_TEXT, FONT_SERIF_BOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_add_overlay_label(card, fragment, Vector2(20.0, 72.0), Vector2(inner, frag_h), frag_fs, COL_TEXT, FONT_SERIF_ITALIC, HORIZONTAL_ALIGNMENT_CENTER, true)
	_add_divider(card, Vector2(20.0, divider_y), inner)
	var last := state.folio_index >= Data.folio_count(state.chapter_index) - 1
	var primary_text := "READ THE TRANSLATION ›" if last else "TURN THE LEAF ›"
	_add_overlay_button(card, primary_text, Vector2(20.0, primary_y), Vector2(inner, 42.0), true, _fs(11), _on_solved_primary, true)
	_add_overlay_button(card, "KEEP LOOKING", Vector2(20.0, secondary_y), Vector2(inner, 36.0), false, _fs(10), _on_solved_keep_looking, false)


func _build_chapter_complete_overlay() -> void:
	var vp := get_viewport_rect().size
	_add_scrim(0.76)
	var cw := minf(vp.x - 20.0, 344.0)
	var inner := cw - 36.0
	var ci: int = state.chapter_index if state != null else 0
	var chapter_def: Dictionary = Data.chapter(ci)
	var has_next := ci < Data.chapter_count() - 1
	var next_def: Dictionary = Data.chapter(ci + 1) if has_next else {}
	var lines: Array = chapter_def.get("translation", [])
	var body := "\n\n".join(lines)
	var body_fs := _fs(12)
	var body_h := _text_h(body, inner, body_fs, FONT_SERIF_ITALIC)
	var y := 72.0
	var body_y := y
	y += body_h + 10.0
	var divider_y := y
	y += 12.0
	var key_label_y := y
	y += 16.0
	var key_word_y := y
	y += 42.0
	var note1 := ""
	var note2 := ""
	if has_next:
		note1 = "This word opens Chapter %s — %s." % [str(next_def.get("roman", "")), str(next_def.get("title", ""))]
		note2 = "Chapter %s is ready to open." % str(next_def.get("roman", ""))
	else:
		note1 = "The last word seals the book. Every chapter is now read."
		note2 = "Return to the title to revisit any leaf."
	var note1_fs := _fs(11)
	var note1_h := _text_h(note1, inner, note1_fs, FONT_SERIF)
	var note1_y := y
	y += note1_h + 2.0
	var note2_fs := _fs(10)
	var note2_h := _text_h(note2, inner, note2_fs, FONT_SERIF_ITALIC)
	var note2_y := y
	y += note2_h + 12.0
	var primary_y := y
	y += 42.0 + 8.0
	var secondary_y := y
	y += 36.0 + (6.0 if has_next else 18.0)
	var tertiary_y := y
	if has_next:
		y += 32.0 + 16.0
	var ch := y
	var card := _add_card(cw, ch)
	_add_overlay_label(card, "CHAPTER %s · READ" % str(chapter_def.get("roman", "I")), Vector2(18.0, 18.0), Vector2(inner, 14.0), _fs(9), COL_ACCENT, FONT_SERIF_BOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_add_overlay_label(card, str(chapter_def.get("title", "")).to_upper(), Vector2(18.0, 36.0), Vector2(inner, 28.0), _fs(21), COL_TEXT, FONT_SERIF_BOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_add_overlay_label(card, body, Vector2(18.0, body_y), Vector2(inner, body_h), body_fs, COL_TEXT, FONT_SERIF_ITALIC, HORIZONTAL_ALIGNMENT_CENTER, true)
	_add_divider(card, Vector2(18.0, divider_y), inner)
	_add_overlay_label(card, "KEY WORD", Vector2(18.0, key_label_y), Vector2(inner, 14.0), _fs(9), COL_ACCENT, FONT_SERIF_BOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_add_overlay_label(card, str(chapter_def.get("key_word", "")), Vector2(18.0, key_word_y), Vector2(inner, 42.0), _fs(32), COL_ACCENT, FONT_SERIF_BOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_add_overlay_label(card, note1, Vector2(18.0, note1_y), Vector2(inner, note1_h), note1_fs, COL_TEXT, FONT_SERIF, HORIZONTAL_ALIGNMENT_CENTER, true)
	_add_overlay_label(card, note2, Vector2(18.0, note2_y), Vector2(inner, note2_h), note2_fs, COL_DIM, FONT_SERIF_ITALIC, HORIZONTAL_ALIGNMENT_CENTER, true)
	if has_next:
		_add_overlay_button(card, "TURN TO CHAPTER %s ›" % str(next_def.get("roman", "")), Vector2(18.0, primary_y), Vector2(inner, 42.0), true, _fs(11), _on_chapter_next, true)
		_add_overlay_button(card, "REVIEW THE LEAVES", Vector2(18.0, secondary_y), Vector2(inner, 36.0), false, _fs(10), _on_chapter_review, false)
		_add_overlay_button(card, "RETURN TO TITLE", Vector2(18.0, tertiary_y), Vector2(inner, 32.0), false, _fs(9), _on_chapter_title, false)
	else:
		_add_overlay_button(card, "RETURN TO TITLE", Vector2(18.0, primary_y), Vector2(inner, 42.0), true, _fs(11), _on_chapter_title, true)
		_add_overlay_button(card, "REVIEW THE LEAVES", Vector2(18.0, secondary_y), Vector2(inner, 36.0), false, _fs(10), _on_chapter_review, false)


func _build_chapters_overlay() -> void:
	var vp := get_viewport_rect().size
	_add_scrim(0.72)
	var cw := minf(vp.x - 24.0, 342.0)
	var inner := cw - 40.0
	var first_y := 74.0
	var row_h := 44.0
	var gap := 6.0
	var back_y := first_y + float(Data.chapter_count()) * row_h + float(Data.chapter_count() - 1) * gap + 14.0
	var ch := back_y + 40.0 + 20.0
	var card := _add_card(cw, ch)
	_add_overlay_label(card, "CONTENTS", Vector2(20.0, 18.0), Vector2(inner, 14.0), _fs(9), COL_ACCENT, FONT_SERIF_BOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_add_overlay_label(card, "Six chapters", Vector2(20.0, 36.0), Vector2(inner, 28.0), _fs(20), COL_TEXT, FONT_SERIF_BOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var cur_index := state.chapter_index if state != null else -1
	for c in range(Data.chapter_count()):
		var cd: Dictionary = Data.chapter(c)
		var cid := str(cd.get("id", ""))
		var done: bool = meta.chapter_done(cid)
		var unlocked: bool = meta.chapter_unlocked(c)
		var status := "LOCKED"
		if done:
			status = "READ"
		elif unlocked:
			var snap: Dictionary = meta.snapshot_for(c)
			if not snap.is_empty() and not bool(snap.get("chapter_complete", false)):
				var fi := clampi(int(snap.get("folio_index", 0)), 0, Data.folio_count(c) - 1)
				status = "LEAF %s" % str(Data.folio(fi, c)["leaf"])
			else:
				status = "OPEN"
		var text := "%s · %s — %s" % [str(cd.get("roman", "")), str(cd.get("title", "")), status]
		var y := first_y + float(c) * (row_h + gap)
		var btn := _add_overlay_button(card, text, Vector2(20.0, y), Vector2(inner, row_h), (c == cur_index or done), _fs(9), _on_chapter_selected.bind(c), true)
		btn.clip_text = true
		if not unlocked:
			btn.disabled = true
	_add_overlay_button(card, "BACK", Vector2(20.0, back_y), Vector2(inner, 40.0), true, _fs(11), _on_chapters_back, true)



# --- flow actions -----------------------------------------------------------

func show_title() -> void:
	if state != null:
		meta.store_reading(state)
		meta.save()
	state = null
	ui_root.visible = false
	paper_view.state = null
	paper_view.menu_mode = true
	paper_view.visible_since.clear()
	overlay_kind = ""
	_open_overlay("menu")


func _menu_info() -> Dictionary:
	var unfinished := meta.unfinished_chapter_index()
	if unfinished >= 0:
		var snap: Dictionary = meta.snapshot_for(unfinished)
		var fi := clampi(int(snap.get("folio_index", 0)), 0, Data.folio_count(unfinished) - 1)
		var leaf := str(Data.folio(fi, unfinished)["leaf"])
		var roman := str(Data.chapter(unfinished)["roman"])
		return {"action": "continue", "chapter": unfinished, "text": "CONTINUE · CH %s · LEAF %s" % [roman, leaf]}
	var has_done := meta.completed_count() > 0
	for c in range(Data.chapter_count()):
		var cid := str(Data.chapter(c).get("id", ""))
		if meta.chapter_unlocked(c) and not meta.chapter_done(cid):
			if not has_done and c == 0:
				return {"action": "begin", "chapter": 0, "text": "BEGIN READING"}
			return {"action": "open", "chapter": c, "text": "READ CHAPTER %s" % str(Data.chapter(c)["roman"])}
	var last := Data.chapter_count() - 1
	return {"action": "review", "chapter": last, "text": "REVIEW CHAPTER %s" % str(Data.chapter(last)["roman"])}


func _on_primary_menu_pressed() -> void:
	_sfx("click")
	var info := _menu_info()
	var action := str(info.get("action", "begin"))
	if action == "begin":
		if not meta.seen_howto:
			howto_from = "menu_pending"
			_open_overlay("howto")
			return
		start_new_reading()
		return
	open_chapter(int(info.get("chapter", 0)))


func _on_howto_pressed() -> void:
	_sfx("click")
	howto_from = "menu"
	_open_overlay("howto")


func _on_settings_pressed() -> void:
	_sfx("click")
	settings_from = "menu"
	_open_overlay("settings")


func _on_howto_understood() -> void:
	_sfx("click")
	if howto_from == "menu_pending":
		meta.seen_howto = true
		meta.save()
		start_new_reading()
		return
	if howto_from == "pause":
		_open_overlay("pause")
	else:
		_open_overlay("menu")


func _on_toggle_setting(key: String) -> void:
	meta.toggle_setting(key)
	_sfx("click")
	meta.save()
	_apply_settings()
	_open_overlay("settings")


func _on_settings_back() -> void:
	_sfx("click")
	if settings_from == "menu":
		_open_overlay("menu")
	else:
		_open_overlay("pause")


func _on_chapters_pressed(from_kind: String) -> void:
	_sfx("click")
	chapters_from = from_kind
	_open_overlay("chapters")


func _on_pause_chapters() -> void:
	_on_chapters_pressed("pause")


func _on_chapters_back() -> void:
	_sfx("click")
	if chapters_from == "pause" and state != null:
		_open_overlay("pause")
	else:
		_open_overlay("menu")


func _on_chapter_selected(index: int) -> void:
	if not meta.chapter_unlocked(index):
		return
	_sfx("turn")
	open_chapter(index)


func _on_pause_resume() -> void:
	_sfx("click")
	_close_overlay_to_reading()


func _on_pause_howto() -> void:
	_sfx("click")
	howto_from = "pause"
	_open_overlay("howto")


func _on_pause_settings() -> void:
	_sfx("click")
	settings_from = "pause"
	_open_overlay("settings")


func _on_pause_title() -> void:
	_sfx("turn")
	show_title()


func _on_hint_got_it() -> void:
	_sfx("click")
	_close_overlay_to_reading()


func _on_solved_primary() -> void:
	_sfx("click")
	if state == null:
		return
	if state.folio_index >= Data.folio_count(state.chapter_index) - 1:
		_open_overlay("chapter_complete")
		return
	state.next_folio()
	_sfx("turn")
	paper_view.visible_since.clear()
	_close_overlay_to_reading()
	meta.store_reading(state)
	meta.save()
	_refresh_reading_ui()
	paper_view.queue_redraw()


func _on_solved_keep_looking() -> void:
	_sfx("click")
	_close_overlay_to_reading()


func _on_chapter_next() -> void:
	_sfx("turn")
	if state == null:
		return
	var next := state.chapter_index + 1
	if next < Data.chapter_count():
		open_chapter(next)


func _on_chapter_title() -> void:
	_sfx("click")
	show_title()


func _on_chapter_review() -> void:
	_sfx("turn")
	if state == null:
		return
	state.set_folio(0)
	paper_view.visible_since.clear()
	_close_overlay_to_reading()
	meta.store_reading(state)
	meta.save()
	_refresh_reading_ui()
	paper_view.queue_redraw()


func _on_menu_pressed() -> void:
	if screen != "reading" or overlay_root != null:
		return
	_sfx("click")
	_open_overlay("pause")


func _close_overlay_to_reading() -> void:
	_clear_overlay()
	screen = "reading"
	ui_root.visible = true
	paper_view.menu_mode = false
	_layout_ui()
	_refresh_reading_ui()
	paper_view.queue_redraw()


func start_new_reading() -> void:
	state = FolioState.new(0, 0)
	meta.store_reading(state)
	enter_reading()


func continue_reading() -> void:
	var idx := meta.unfinished_chapter_index()
	if idx >= 0 and open_chapter(idx):
		return
	var loaded := false
	if meta.has_reading():
		var fresh := FolioState.new(0, 0)
		loaded = fresh.load_dict(meta.reading)
		if loaded:
			state = fresh
	if not loaded:
		state = FolioState.new(0, 0)
	if state.chapter_complete:
		state.set_folio(0)
	enter_reading()


func open_chapter(index: int) -> bool:
	var ci := clampi(index, 0, Data.chapter_count() - 1)
	if not meta.chapter_unlocked(ci):
		return false
	var cid := str(Data.chapter(ci).get("id", "ch1"))
	var snap: Dictionary = meta.snapshot_for(ci)
	var loaded := false
	var candidate := FolioState.new(0, ci)
	if not snap.is_empty() and candidate.load_dict(snap):
		if candidate.chapter_index == ci:
			state = candidate
			loaded = true
	if not loaded:
		state = FolioState.new(0, ci)
	if meta.chapter_done(cid) and not state.chapter_complete:
		state.mark_chapter_solved()
	elif not loaded and meta.chapter_done(cid):
		state.mark_chapter_solved()
	if state.chapter_complete:
		state.set_folio(0)
	enter_reading()
	return true


func enter_reading() -> void:
	_clear_overlay()
	screen = "reading"
	ui_root.visible = true
	paper_view.menu_mode = false
	paper_view.state = state
	paper_view.visible_since.clear()
	meta.store_reading(state)
	meta.save()
	_layout_ui()
	_refresh_reading_ui()
	paper_view.queue_redraw()


# --- test / capture helpers -------------------------------------------------

func debug_start_fresh(folio_index: int = 0, chapter_index: int = 0) -> void:
	meta.reset_defaults()
	meta.seen_howto = true
	var ci := clampi(chapter_index, 0, Data.chapter_count() - 1)
	state = FolioState.new(0, ci)
	if folio_index > 0:
		state.set_folio(folio_index)
	meta.store_reading(state)
	enter_reading()


func debug_set_folio(index: int) -> void:
	if state == null:
		state = FolioState.new(0, 0)
	state.set_folio(index)
	paper_view.state = state
	paper_view.visible_since.clear()
	_refresh_reading_ui()
	paper_view.queue_redraw()


func debug_refresh() -> void:
	_refresh_reading_ui()
	paper_view.queue_redraw()


func debug_snap_redraw() -> void:
	paper_view.queue_redraw()