extends Control
## Procedural parchment, ink-bloom growth, three light modes and touch gestures.
## All visuals are drawn in code; no raster paper textures or external art.

const Data = preload("res://scripts/folio_data.gd")
const FONT_SERIF = preload("res://assets/fonts/DejaVuSerif.ttf")
const FONT_SERIF_BOLD = preload("res://assets/fonts/DejaVuSerif-Bold.ttf")
const FONT_SERIF_ITALIC = preload("res://assets/fonts/DejaVuSerif-Italic.ttf")

const SHEET_W := 300.0
const SHEET_H := 430.0

signal tapped(uv: Vector2)
signal drag_rotated(delta_deg: float)
signal drag_finished
signal zoom_gesture(ratio: float)
signal gesture_ended

var state = null
var menu_mode := true
var reduce_motion := false
var high_contrast := false
var anim_clock := 0.0
var wrong_flash_clock := -10.0
var visible_since: Dictionary = {}

var _fibers: Array = []
var _stains: Array = []
var _dust: Array = []
var _grain: Array = []
var _script: Array = []
var _sheet_center := Vector2.ZERO
var _fit_scale := 1.0

var _touches: Dictionary = {}
var _drag_active := false
var _drag_pointer := -1
var _drag_last := Vector2.ZERO
var _drag_moved := 0.0
var _drag_angle := 0.0
var _pinch_active := false
var _pinch_last_dist := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	_build_procedural()
	set_process(true)


func _build_procedural() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 72072
	_fibers.clear()
	for i in range(130):
		var p := Vector2(rng.randf_range(-142.0, 142.0), rng.randf_range(-204.0, 204.0))
		var ang := rng.randf_range(-0.55, 0.55)
		var ln := rng.randf_range(6.0, 26.0)
		var v := Vector2(cos(ang), sin(ang)) * ln
		_fibers.append({
			"p": p, "v": v,
			"a": rng.randf_range(0.035, 0.11),
			"w": rng.randf_range(0.6, 1.35),
			"light": rng.randf() > 0.45,
		})
	_stains.clear()
	for i in range(18):
		_stains.append({
			"p": Vector2(rng.randf_range(-125.0, 125.0), rng.randf_range(-195.0, 195.0)),
			"r": rng.randf_range(14.0, 52.0),
			"tint": rng.randf(),
		})
	_dust.clear()
	for i in range(46):
		_dust.append({
			"uv": Vector2(rng.randf(), rng.randf()),
			"speed": rng.randf_range(0.25, 0.85),
			"phase": rng.randf_range(0.0, TAU),
			"r": rng.randf_range(0.7, 2.1),
			"a": rng.randf_range(0.12, 0.40),
		})
	_grain.clear()
	for i in range(26):
		_grain.append({
			"y": rng.randf_range(0.0, 1.0),
			"slope": rng.randf_range(-0.045, 0.045),
			"a": rng.randf_range(0.015, 0.050),
		})
	# Faux manuscript script: short word-like strokes in rows.
	_script.clear()
	var rows := [-158.0, -132.0, -104.0, -78.0, -50.0, -22.0, 6.0, 34.0, 62.0, 90.0, 118.0, 146.0, 172.0]
	for row in rows:
		var x := -104.0 + rng.randf_range(0.0, 10.0)
		while x < 100.0:
			var seg_len := rng.randf_range(7.0, 22.0)
			if x + seg_len > 106.0:
				break
			var pts := PackedVector2Array([
				Vector2(x, row),
				Vector2(x + seg_len * 0.35, row + rng.randf_range(-1.6, 1.6)),
				Vector2(x + seg_len * 0.68, row + rng.randf_range(-1.6, 1.6)),
				Vector2(x + seg_len, row),
			])
			_script.append({"pts": pts, "a": rng.randf_range(0.65, 1.0)})
			x += seg_len + rng.randf_range(3.0, 6.5)


func _process(delta: float) -> void:
	if reduce_motion:
		return
	anim_clock += delta
	queue_redraw()


func flash_wrong() -> void:
	wrong_flash_clock = anim_clock
	queue_redraw()


func _update_geometry() -> void:
	if menu_mode:
		var aw := maxf(100.0, size.x * 0.80)
		var ah := maxf(100.0, size.y * 0.58)
		_fit_scale = minf(aw / SHEET_W, ah / SHEET_H)
		_sheet_center = Vector2(size.x * 0.5, size.y * 0.365)
	else:
		var top := 64.0
		var bottom := 204.0
		var avail_h := maxf(100.0, size.y - top - bottom)
		var avail_w := maxf(100.0, size.x - 34.0)
		_fit_scale = minf(avail_w / SHEET_W, avail_h / SHEET_H) * 0.94
		_sheet_center = Vector2(size.x * 0.5, top + avail_h * 0.5)


func sheet_to_screen(uv: Vector2) -> Vector2:
	_update_geometry()
	var z := 1.0
	var rot := 0.0
	if state != null and not menu_mode:
		z = float(state.zoom)
		rot = deg_to_rad(float(state.rotation))
	var local := Vector2((uv.x - 0.5) * SHEET_W, (uv.y - 0.5) * SHEET_H)
	return _sheet_center + local.rotated(rot) * (_fit_scale * z)


func screen_to_sheet_uv(pos: Vector2) -> Vector2:
	_update_geometry()
	var z := 1.0
	var rot := 0.0
	if state != null and not menu_mode:
		z = float(state.zoom)
		rot = deg_to_rad(float(state.rotation))
	var local := (pos - _sheet_center).rotated(-rot) / (_fit_scale * z)
	return Vector2(local.x / SHEET_W + 0.5, local.y / SHEET_H + 0.5)


func is_on_sheet(pos: Vector2) -> bool:
	var uv := screen_to_sheet_uv(pos)
	return uv.x >= -0.02 and uv.x <= 1.02 and uv.y >= -0.02 and uv.y <= 1.02


func _gui_input(event: InputEvent) -> void:
	if menu_mode or state == null:
		return
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			_touches[e.index] = e.position
			if _touches.size() == 1:
				_begin_drag(e.index, e.position)
			else:
				_drag_active = false
				_drag_pointer = -1
				_pinch_active = true
				_pinch_last_dist = _touch_distance()
		else:
			_touches.erase(e.index)
			if _drag_active and _drag_pointer == e.index:
				_end_drag()
			if _pinch_active:
				if _touches.size() < 2:
					_pinch_active = false
					_pinch_last_dist = 0.0
			if _touches.is_empty():
				emit_signal("gesture_ended")
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if _touches.has(d.index):
			_touches[d.index] = d.position
		if _pinch_active and _touches.size() >= 2:
			var dist := _touch_distance()
			if _pinch_last_dist > 2.0 and dist > 2.0:
				var ratio := dist / _pinch_last_dist
				if absf(ratio - 1.0) > 0.003:
					emit_signal("zoom_gesture", clampf(ratio, 0.78, 1.28))
			_pinch_last_dist = dist
		elif _drag_active and _drag_pointer == d.index:
			_drag_to(d.position)
	elif event is InputEventMagnifyGesture:
		var m := event as InputEventMagnifyGesture
		emit_signal("zoom_gesture", clampf(m.factor, 0.78, 1.28))
		emit_signal("gesture_ended")


func _touch_distance() -> float:
	var keys := _touches.keys()
	if keys.size() < 2:
		return 0.0
	var a: Vector2 = _touches[keys[0]]
	var b: Vector2 = _touches[keys[1]]
	return a.distance_to(b)


func _begin_drag(index: int, pos: Vector2) -> void:
	if not is_on_sheet(pos):
		_drag_active = false
		_drag_pointer = -1
		return
	_drag_active = true
	_drag_pointer = index
	_drag_last = pos
	_drag_moved = 0.0
	_drag_angle = (pos - _sheet_center).angle()


func _drag_to(pos: Vector2) -> void:
	if not _drag_active:
		return
	_drag_moved += pos.distance_to(_drag_last)
	_drag_last = pos
	if _drag_moved < 8.0:
		return
	if (pos - _sheet_center).length() < 14.0:
		return
	var ang := (pos - _sheet_center).angle()
	var delta := wrapf(ang - _drag_angle, -PI, PI)
	_drag_angle = ang
	var deg := rad_to_deg(delta)
	if absf(deg) <= 28.0 and absf(deg) > 0.05:
		emit_signal("drag_rotated", deg)


func _end_drag() -> void:
	if not _drag_active:
		return
	_drag_active = false
	_drag_pointer = -1
	if _drag_moved <= 8.0 and is_on_sheet(_drag_last):
		emit_signal("tapped", screen_to_sheet_uv(_drag_last))
	else:
		emit_signal("drag_finished")


func _a(c: Color, alpha: float) -> Color:
	return Color(c.r, c.g, c.b, clampf(alpha, 0.0, 1.0))


func _palette() -> Dictionary:
	if menu_mode or state == null:
		return {
			"bg": Color(0.045, 0.034, 0.025),
			"glow": Color(0.86, 0.58, 0.30),
			"paper": Color(0.80, 0.69, 0.52),
			"paper2": Color(0.90, 0.81, 0.65),
			"edge": Color(0.12, 0.08, 0.05),
			"script": Color(0.27, 0.18, 0.11, 0.24),
			"ink": Color(0.10, 0.075, 0.06),
			"accent": Color(0.93, 0.72, 0.41),
		}
	match str(state.light):
		"uv":
			return {
				"bg": Color(0.016, 0.018, 0.052),
				"glow": Color(0.25, 0.38, 0.82),
				"paper": Color(0.105, 0.105, 0.190),
				"paper2": Color(0.155, 0.150, 0.255),
				"edge": Color(0.015, 0.015, 0.040),
				"script": Color(0.44, 0.62, 0.74, 0.22),
				"ink": Color(0.030, 0.028, 0.085),
				"accent": Color(0.55, 0.92, 0.84),
			}
		"raking":
			return {
				"bg": Color(0.050, 0.036, 0.025),
				"glow": Color(0.96, 0.63, 0.29),
				"paper": Color(0.70, 0.57, 0.39),
				"paper2": Color(0.83, 0.70, 0.49),
				"edge": Color(0.11, 0.070, 0.038),
				"script": Color(0.23, 0.145, 0.085, 0.25),
				"ink": Color(0.16, 0.10, 0.06),
				"accent": Color(0.96, 0.66, 0.37),
			}
		_:
			return {
				"bg": Color(0.062, 0.048, 0.034),
				"glow": Color(0.86, 0.58, 0.30),
				"paper": Color(0.82, 0.72, 0.56),
				"paper2": Color(0.90, 0.81, 0.65),
				"edge": Color(0.15, 0.10, 0.06),
				"script": Color(0.28, 0.19, 0.11, 0.23),
				"ink": Color(0.105, 0.075, 0.05),
				"accent": Color(0.93, 0.72, 0.41),
			}


func _sheet_polygon(inset: float = 0.0) -> PackedVector2Array:
	var x0 := -150.0 + inset
	var y0 := -215.0 + inset
	var x1 := 150.0 - inset
	var y1 := 215.0 - inset
	return PackedVector2Array([
		Vector2(x0, y0 + 8.0), Vector2(x0 + 9.0, y0),
		Vector2(x1 - 6.0, y0), Vector2(x1, y0 + 8.0),
		Vector2(x1, y1 - 8.0), Vector2(x1 - 8.0, y1),
		Vector2(x0 + 7.0, y1), Vector2(x0, y1 - 8.0),
	])


func _sheet_pos(uv: Vector2) -> Vector2:
	return Vector2((uv.x - 0.5) * SHEET_W, (uv.y - 0.5) * SHEET_H)


func _hash_seed(text: String) -> int:
	var h := 17
	for i in range(text.length()):
		h = (h * 31 + text.unicode_at(i)) % 100003
	return h


func _draw() -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return
	_update_geometry()
	_draw_backdrop()
	if menu_mode:
		_draw_menu_leaf()
	else:
		_draw_reading_leaf()
		_draw_edge_scrims()


func _draw_backdrop() -> void:
	var pal := _palette()
	draw_rect(Rect2(Vector2.ZERO, size), pal.bg)
	var light_center := _sheet_center
	if not menu_mode and state != null and str(state.light) == "raking":
		light_center += Vector2(-size.x * 0.16, -size.y * 0.18)
	var base_r := maxf(size.x, size.y) * 0.72
	for i in range(16):
		var t := 1.0 - float(i) / 16.0
		draw_circle(light_center, base_r * t, _a(pal.glow, 0.016))
	for g in _grain:
		var y: float = float(g.y) * size.y
		draw_line(Vector2(0.0, y), Vector2(size.x, y + float(g.slope) * size.x), _a(pal.glow, float(g.a)), 1.0)
	var clock := 0.0 if reduce_motion else anim_clock
	for d in _dust:
		var uv: Vector2 = d.uv
		var x := uv.x * size.x
		var y := fposmod(uv.y * size.y + clock * float(d.speed) * 11.0, size.y)
		var tw := 1.0 if reduce_motion else (0.55 + 0.45 * sin(clock * 0.9 + float(d.phase)))
		draw_circle(Vector2(x, y), float(d.r), _a(pal.glow, float(d.a) * tw))


func _draw_paper_body(pal: Dictionary, leaf_mark: String) -> void:
	var paper: Color = pal.paper
	var paper2: Color = pal.paper2
	var edge: Color = pal.edge
	draw_colored_polygon(_sheet_polygon(), paper)
	# Broad vertical washes, like uneven sizing in old vellum.
	for i in range(6):
		var bx := -138.0 + float(i) * 48.0
		draw_rect(Rect2(bx, -202.0, 26.0, 404.0), _a(paper2, 0.055), true)
	# Edge darkening: nested outlines approximate a soft vignette.
	for i in range(12):
		var inset := float(i) * 1.8
		draw_rect(Rect2(-150.0 + inset, -215.0 + inset, 300.0 - inset * 2.0, 430.0 - inset * 2.0),
			_a(edge, 0.020), false, 2.2)
	# Stains and bloom marks.
	for st in _stains:
		var p: Vector2 = st.p
		var r := float(st.r)
		draw_circle(p, r, _a(edge, 0.028 + 0.018 * float(st.tint)))
		draw_circle(p + Vector2(r * 0.24, -r * 0.14), r * 0.56, _a(edge, 0.032 + 0.012 * float(st.tint)))
		draw_arc(p, r * 0.86, 0.0, TAU, 20, _a(edge, 0.045), 1.0)
	# Fibers.
	for fib in _fibers:
		var fp: Vector2 = fib.p
		var fv: Vector2 = fib.v
		var col := _a(paper2 if bool(fib.light) else edge, float(fib.a))
		draw_line(fp, fp + fv, col, float(fib.w))
	# Faux script lines.
	var script_col: Color = pal.script
	for line in _script:
		draw_polyline(line.pts, _a(script_col, script_col.a * float(line.a)), 1.25)
	# Binding gutter and five sewing holes.
	draw_line(Vector2(-127.0, -202.0), Vector2(-127.0, 202.0), _a(edge, 0.22), 1.2)
	for hy in [-146.2, -73.1, 0.0, 73.1, 146.2]:
		var hp := Vector2(-120.0, hy)
		draw_circle(hp, 5.4, _a(edge, 0.82))
		draw_circle(hp, 3.3, _a(pal.bg, 0.96))
		draw_arc(hp, 6.2, 0.0, TAU, 16, _a(paper2, 0.42), 1.0)
	# Leaf mark top right.
	var fs := 14
	var tw := FONT_SERIF_ITALIC.get_string_size(leaf_mark, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(FONT_SERIF_ITALIC, Vector2(128.0 - tw, -184.0), leaf_mark, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, _a(edge, 0.78))
	draw_line(Vector2(-100.0, -176.0), Vector2(106.0, -176.0), _a(edge, 0.30), 1.0)
	# Curled lower-right corner.
	draw_colored_polygon(PackedVector2Array([
		Vector2(150.0, 194.0), Vector2(150.0, 215.0), Vector2(129.0, 215.0),
	]), _a(edge, 0.20))
	draw_line(Vector2(129.0, 215.0), Vector2(150.0, 194.0), _a(paper2, 0.38), 1.2)


func _draw_uv_watermark() -> void:
	var c := Vector2(0.0, -24.0)
	var cyan := Color(0.55, 0.94, 0.86)
	for r in [96.0, 74.0]:
		draw_arc(c, r, 0.0, TAU, 56, _a(cyan, 0.11), 1.4)
	for i in range(8):
		var ang := float(i) * TAU / 8.0 + 0.22
		var dir := Vector2(cos(ang), sin(ang))
		draw_line(c + dir * 38.0, c + dir * 92.0, _a(cyan, 0.09), 1.0)
	draw_circle(c, 7.0, _a(cyan, 0.10))
	draw_arc(c, 14.0, 0.0, TAU, 24, _a(cyan, 0.13), 1.0)


func _draw_raking_wash() -> void:
	for i in range(14):
		var x := -170.0 + float(i) * 24.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, -215.0), Vector2(x + 15.0, -215.0),
			Vector2(x + 104.0, 215.0), Vector2(x + 89.0, 215.0),
		]), Color(1.0, 0.86, 0.60, 0.018))
	draw_line(Vector2(-146.0, -208.0), Vector2(144.0, -208.0), Color(1.0, 0.90, 0.68, 0.30), 2.0)


func _draw_binding_thread(folio: Dictionary) -> void:
	var thread: Array = folio.get("thread", [])
	if thread.is_empty() or state == null or str(state.light) != "uv":
		return
	var cyan := Color(0.56, 0.97, 0.86)
	var points: Array = []
	for id in thread:
		var item := Data.interaction(folio, id)
		if not item.is_empty():
			points.append(_sheet_pos(item.pos))
	if points.size() < 2:
		return
	var thick := 2.4 if high_contrast else 1.9
	for i in range(points.size() - 1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		draw_line(a, b, _a(cyan, 0.20), 9.0, true)
		draw_line(a, b, _a(cyan, 0.92), thick, true)
		var mid := a.lerp(b, 0.52)
		var dir := (b - a).normalized()
		var perp := Vector2(-dir.y, dir.x)
		draw_colored_polygon(PackedVector2Array([
			mid + dir * 6.0, mid - dir * 3.5 + perp * 4.2, mid - dir * 3.5 - perp * 4.2,
		]), _a(cyan, 0.95))
	# Rings around all five sewing holes.
	for item in folio.get("interactions", []):
		if str(item.get("style", "")) != "thread_hole":
			continue
		var p := _sheet_pos(item.pos)
		draw_arc(p, 11.0, 0.0, TAU, 24, _a(cyan, 0.58), thick)
	# Starting knot: double ring.
	draw_arc(points[0], 16.0, 0.0, TAU, 28, _a(cyan, 0.92), thick)
	draw_arc(points[0], 13.0, 0.0, TAU, 28, _a(cyan, 0.54), 1.2)
	# Progress dots and the next expected hole.
	var seq: Array = state.current_state().get("sequence", [])
	var target: Array = folio.get("solution", {}).get("ids", [])
	var id_by_pos := {}
	for item in folio.get("interactions", []):
		id_by_pos[_sheet_pos(item.pos)] = str(item.id)
	for id in seq:
		var item := Data.interaction(folio, id)
		if not item.is_empty():
			draw_circle(_sheet_pos(item.pos), 4.2, Color(1.0, 0.86, 0.50, 0.95))
	if seq.size() < target.size():
		var next_id := str(target[seq.size()])
		var next_item := Data.interaction(folio, next_id)
		if not next_item.is_empty():
			var np := _sheet_pos(next_item.pos)
			var pulse := 1.0 if reduce_motion else (0.55 + 0.45 * sin(anim_clock * 3.2))
			draw_arc(np, 18.0, 0.0, TAU, 28, _a(Color(1.0, 0.88, 0.52), 0.35 + 0.45 * pulse), 1.8)


func _draw_interactions(folio: Dictionary) -> void:
	var st: Dictionary = state.current_state()
	var seq: Array = st.get("sequence", [])
	var solved := str(st.get("phase", "")) == "solved"
	for item in folio.get("interactions", []):
		var id := str(item.id)
		var key := str(folio.id) + ":" + id
		var visible: bool = state.is_visible(item)
		if visible:
			if not visible_since.has(key):
				visible_since[key] = anim_clock
		else:
			visible_since.erase(key)
			continue
		var age := anim_clock - float(visible_since.get(key, anim_clock))
		var t := 1.0 if reduce_motion else clampf(age / 1.15, 0.0, 1.0)
		var grow := 1.0 - pow(1.0 - t, 3.0)
		var p := _sheet_pos(item.pos)
		var r := float(item.r) * Data.SHEET_W
		var found := (st.get("found", {}) as Dictionary).has(id)
		match str(item.get("style", "")):
			"watermark":
				_draw_watermark(p, r, grow, item, found)
			"relief":
				_draw_relief_mark(p, r, grow, item, seq, found, solved)
			"letter":
				_draw_letter_mark(p, r, grow, item, found)
			_:
				pass


func _draw_watermark(p: Vector2, r: float, grow: float, item: Dictionary, found: bool) -> void:
	var col := Color(0.56, 0.97, 0.86)
	var base := r * (0.50 + 0.50 * grow)
	var seed := _hash_seed(str(item.id))
	draw_circle(p, base * 2.0, _a(col, 0.06 * grow))
	draw_circle(p, base * 1.45, _a(col, 0.11 * grow))
	_draw_ink_blob(p, base, col, grow, seed)
	var glyph := str(item.get("glyph", ""))
	if glyph != "":
		var fs := 13
		var sz := FONT_SERIF_BOLD.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var baseline := p + Vector2(-sz.x * 0.5, (FONT_SERIF_BOLD.get_ascent(fs) - FONT_SERIF_BOLD.get_descent(fs)) * 0.5)
		draw_string(FONT_SERIF_BOLD, baseline, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.03, 0.07, 0.075, 0.86 * grow))
	if found:
		var gold := Color(1.0, 0.86, 0.50)
		draw_arc(p, base * 1.22 + 4.0, 0.0, TAU, 28, _a(gold, 0.92), 2.0)
		draw_arc(p, base * 1.22 + 8.0, 0.0, TAU, 28, _a(gold, 0.32), 1.0)


func _draw_relief_mark(p: Vector2, r: float, grow: float, item: Dictionary, seq: Array, found: bool, solved: bool) -> void:
	var base := r * (0.60 + 0.40 * grow)
	var off := Vector2.ZERO
	if not reduce_motion and anim_clock - wrong_flash_clock < 0.30:
		var k := 1.0 - (anim_clock - wrong_flash_clock) / 0.30
		off.x += sin(anim_clock * 58.0) * 2.2 * k
	var hi := Color(0.995, 0.91, 0.72, 0.78 * grow)
	var lo := Color(0.075, 0.048, 0.028, 0.58 * grow)
	var mid := Color(0.20, 0.14, 0.08, 0.32 * grow)
	draw_circle(p + off + Vector2(2.4, 3.0), base, lo)
	draw_circle(p + off - Vector2(1.6, 2.0), base, hi)
	draw_circle(p + off, base, mid)
	draw_arc(p + off, base, 0.0, TAU, 32, _a(Color(0.16, 0.10, 0.055), 0.62 * grow), 1.7 if not high_contrast else 2.6)
	draw_arc(p + off, base * 0.70, 0.0, TAU, 26, _a(Color(0.99, 0.90, 0.70), 0.40 * grow), 1.1)
	var n := int(item.get("dots", 1))
	var spacing := base * 0.36
	for i in range(n):
		var px := (float(i) - float(n - 1) * 0.5) * spacing
		draw_circle(p + off + Vector2(px + 1.2, 3.4), base * 0.135, lo)
		draw_circle(p + off + Vector2(px, 0.0), base * 0.135, Color(0.995, 0.93, 0.78, 0.94 * grow))
	var idx := seq.find(str(item.id))
	if idx >= 0:
		draw_arc(p + off, base + 6.0, 0.0, TAU, 32, _a(Color(1.0, 0.86, 0.50), 0.95), 2.6)
	elif solved:
		draw_arc(p + off, base + 5.0, 0.0, TAU, 32, _a(Color(1.0, 0.86, 0.50), 0.54), 1.8)


func _draw_letter_mark(p: Vector2, r: float, grow: float, item: Dictionary, found: bool) -> void:
	var mode := "visible"
	if state != null:
		mode = str(state.light)
	var col := Color(0.10, 0.07, 0.05)
	if mode == "uv":
		col = Color(0.56, 0.97, 0.86)
	elif mode == "raking":
		col = Color(0.99, 0.83, 0.56)
	var base := r * (0.56 + 0.44 * grow)
	var seed := _hash_seed(str(item.id))
	if mode != "visible":
		draw_circle(p, base * 1.9, _a(col, 0.10 * grow))
	_draw_ink_blob(p, base, col, grow, seed)
	var glyph := str(item.get("glyph", ""))
	var fs := int(clampf(base * 1.42, 20.0, 32.0))
	var sz := FONT_SERIF_BOLD.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var text_col := Color(0.94, 0.85, 0.67) if mode == "visible" else Color(0.025, 0.045, 0.055)
	var baseline := p + Vector2(-sz.x * 0.5, (FONT_SERIF_BOLD.get_ascent(fs) - FONT_SERIF_BOLD.get_descent(fs)) * 0.5)
	draw_string(FONT_SERIF_BOLD, baseline, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, _a(text_col, 0.96 * grow))
	if found:
		var gold := Color(1.0, 0.85, 0.49)
		draw_arc(p, base + 5.0, 0.0, TAU, 30, _a(gold, 0.92), 2.0)
		draw_circle(p + Vector2(base * 0.84, -base * 0.84), 4.8, Color(0.17, 0.10, 0.06))
		draw_arc(p + Vector2(base * 0.84, -base * 0.84), 4.8, 0.0, TAU, 16, _a(gold, 0.95), 1.4)


func _draw_ink_blob(center: Vector2, radius: float, color: Color, grow: float, seed: int) -> void:
	var steps := 22
	var pts := PackedVector2Array()
	var wobble_clock := 0.0 if reduce_motion else anim_clock
	for i in range(steps):
		var ang := TAU * float(i) / float(steps)
		var wob := 1.0 + 0.12 * sin(ang * 3.0 + float(seed % 17)) + 0.07 * sin(ang * 5.0 - float(seed % 11) * 1.7) + 0.035 * sin(ang * 8.0 + wobble_clock * 0.35)
		var rr := radius * wob * (0.86 + 0.14 * grow)
		pts.append(center + Vector2(cos(ang), sin(ang)) * rr)
	draw_colored_polygon(pts, _a(color, 0.56 + 0.32 * grow))
	draw_arc(center, radius * 0.94, 0.0, TAU, 24, _a(color, 0.70 * grow), 1.2)
	# Satellite droplets, deterministic per mark.
	for i in range(6):
		var ang2 := float(seed % 31) * 0.7 + float(i) * 2.399
		var dist := radius * (1.18 + 0.52 * absf(sin(float(seed) + float(i) * 1.7))) * (0.72 + 0.28 * grow)
		var dr := radius * (0.035 + 0.055 * absf(sin(float(seed) * 0.31 + float(i) * 2.1))) * grow
		draw_circle(center + Vector2(cos(ang2), sin(ang2)) * dist, maxf(0.5, dr), _a(color, 0.46 * grow))


func _draw_solved_seal(folio: Dictionary) -> void:
	if state == null or not state.is_solved():
		return
	var c := Vector2(96.0, 168.0)
	draw_circle(c + Vector2(2.0, 3.0), 26.0, Color(0.0, 0.0, 0.0, 0.28))
	var pts := PackedVector2Array()
	var steps := 28
	for i in range(steps):
		var ang := TAU * float(i) / float(steps)
		var rr := 23.0 + 1.8 * sin(ang * 7.0 + 0.6) + 1.0 * sin(ang * 11.0)
		pts.append(c + Vector2(cos(ang), sin(ang)) * rr)
	draw_colored_polygon(pts, Color(0.46, 0.105, 0.085))
	draw_circle(c, 19.0, Color(0.58, 0.155, 0.12))
	draw_arc(c, 20.5, 0.0, TAU, 32, Color(1.0, 0.80, 0.56, 0.42), 1.2)
	var glyph := str(Data.chapter(state.chapter_index).get("roman", "I"))
	var fs := 20
	var sz := FONT_SERIF_BOLD.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var baseline := c + Vector2(-sz.x * 0.5, (FONT_SERIF_BOLD.get_ascent(fs) - FONT_SERIF_BOLD.get_descent(fs)) * 0.5)
	draw_string(FONT_SERIF_BOLD, baseline, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.94, 0.77, 0.50, 0.92))


func _draw_reading_leaf() -> void:
	if state == null:
		return
	var pal := _palette()
	var folio: Dictionary = state.current_folio()
	var rot := deg_to_rad(float(state.rotation))
	var sc := _fit_scale * float(state.zoom)
	var center := _sheet_center
	if not reduce_motion and anim_clock - wrong_flash_clock < 0.30:
		var k := 1.0 - (anim_clock - wrong_flash_clock) / 0.30
		center.x += sin(anim_clock * 55.0) * 4.0 * k
	# Drop shadow follows the sheet's rotation.
	draw_set_transform(center + Vector2(8.0, 12.0), rot, Vector2(sc, sc))
	draw_colored_polygon(_sheet_polygon(), Color(0.0, 0.0, 0.0, 0.44))
	draw_set_transform(center, rot, Vector2(sc, sc))
	_draw_paper_body(pal, str(folio.get("leaf", "")))
	if str(state.light) == "uv":
		_draw_uv_watermark()
	elif str(state.light) == "raking":
		_draw_raking_wash()
	_draw_binding_thread(folio)
	_draw_interactions(folio)
	_draw_solved_seal(folio)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_edge_scrims() -> void:
	var pal := _palette()
	var bg: Color = pal.bg
	draw_rect(Rect2(0.0, 0.0, size.x, 58.0), _a(bg, 0.88))
	draw_rect(Rect2(0.0, size.y - 200.0, size.x, 200.0), _a(bg, 0.84))


func _draw_menu_leaf() -> void:
	var pal := _palette()
	draw_set_transform(_sheet_center + Vector2(10.0, 14.0), -0.075, Vector2(_fit_scale, _fit_scale))
	draw_colored_polygon(_sheet_polygon(), Color(0.0, 0.0, 0.0, 0.46))
	draw_set_transform(_sheet_center, -0.09, Vector2(_fit_scale, _fit_scale))
	_draw_paper_body(pal, "72")
	# Decorative ink blooms, one of them faintly luminous.
	_draw_ink_blob(Vector2(-58.0, -58.0), 30.0, Color(0.10, 0.075, 0.06), 1.0, 41)
	_draw_ink_blob(Vector2(46.0, 4.0), 22.0, Color(0.56, 0.95, 0.85, 0.82), 1.0, 77)
	_draw_ink_blob(Vector2(-30.0, 74.0), 18.0, Color(0.10, 0.075, 0.06), 1.0, 19)
	draw_arc(Vector2(46.0, 4.0), 40.0, 0.0, TAU, 42, Color(0.56, 0.95, 0.85, 0.32), 1.6)
	draw_arc(Vector2(46.0, 4.0), 57.0, 0.0, TAU, 48, Color(0.56, 0.95, 0.85, 0.14), 1.2)
	# Wax seal.
	draw_circle(Vector2(96.0, 168.0), 25.0, Color(0.46, 0.105, 0.085))
	draw_circle(Vector2(96.0, 168.0), 19.0, Color(0.58, 0.155, 0.12))
	draw_arc(Vector2(96.0, 168.0), 20.5, 0.0, TAU, 32, Color(1.0, 0.80, 0.56, 0.38), 1.2)
	var glyph := "72"
	var fs := 17
	var sz := FONT_SERIF_BOLD.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(FONT_SERIF_BOLD, Vector2(96.0 - sz.x * 0.5, 168.0 + (FONT_SERIF_BOLD.get_ascent(fs) - FONT_SERIF_BOLD.get_descent(fs)) * 0.5),
		glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.94, 0.77, 0.50, 0.92))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)