extends RefCounted
## Pure, deterministic rules for The Unreadable (all six chapters).
## Holds every intermediate folio state so a reading can be saved mid-puzzle:
## light, rotation, zoom, lifted marks, partial sequences and pending choices.

const Data = preload("res://scripts/folio_data.gd")

var chapter_index := 0
var folio_index := 0
var folio_states: Array = []
var light := "visible"
var rotation := 0.0
var zoom := 1.0
var message := ""
var last_event: Dictionary = {}
var chapter_id := "ch1"
var chapter_key := ""
var chapter_complete := false


func _init(start_index: int = 0, start_chapter: int = 0) -> void:
	chapter_index = clampi(start_chapter, 0, Data.chapter_count() - 1)
	reset()
	if start_index > 0:
		set_folio(start_index)


func reset() -> void:
	folio_index = 0
	folio_states = []
	for i in range(Data.folio_count(chapter_index)):
		folio_states.append(_empty_state())
	light = "visible"
	rotation = 0.0
	zoom = 1.0
	message = ""
	last_event = {}
	chapter_id = str(Data.chapter(chapter_index).get("id", "ch1"))
	chapter_key = ""
	chapter_complete = false


func _empty_state() -> Dictionary:
	return {"found": {}, "sequence": [], "phase": "working", "choice": "", "wrong": 0}


func current_folio() -> Dictionary:
	return Data.folio(folio_index, chapter_index)


func current_state() -> Dictionary:
	return folio_states[folio_index]


func is_solved() -> bool:
	return str(current_state().get("phase", "working")) == "solved"


func is_choice_active() -> bool:
	if is_solved():
		return false
	var sol: Dictionary = current_folio().get("solution", {})
	return str(current_state().get("phase", "working")) == "choice" and str(sol.get("type", "")) == "collect_then_choice"


func all_solved() -> bool:
	for i in range(folio_states.size()):
		if str(folio_states[i].get("phase", "working")) != "solved":
			return false
	return true


func marks_lifted() -> int:
	var total := 0
	for i in range(Data.folio_count(chapter_index)):
		total += progress_for_folio(i)
	return total


func progress_for_folio(index: int) -> int:
	if index < 0 or index >= Data.folio_count(chapter_index):
		return 0
	var f := Data.folio(index, chapter_index)
	var st: Dictionary = folio_states[index]
	var sol: Dictionary = f.get("solution", {})
	var required := Data.required_ids(f).size()
	if str(st.get("phase", "working")) == "solved":
		return required
	if str(sol.get("type", "")) == "sequence":
		return mini((st.get("sequence", []) as Array).size(), required)
	return mini((st.get("found", {}) as Dictionary).size(), required)


func prompt_text() -> String:
	if message != "":
		return message
	return str(current_folio().get("prompt", ""))


func request_hint() -> String:
	last_event = {"type": "hint", "folio": str(current_folio().get("id", ""))}
	return str(current_folio().get("hint", ""))


func set_light(mode: String) -> bool:
	if not Data.LIGHTS.has(mode) or mode == light:
		return false
	light = mode
	message = str(current_folio().get("success_note", "")) if is_solved() else ""
	last_event = {"type": "light", "mode": mode}
	return true


func rotate_by(delta_deg: float) -> void:
	set_rotation(rotation + delta_deg)


func set_rotation(deg: float) -> void:
	var next := fposmod(deg, 360.0)
	if absf(next - rotation) < 0.001:
		return
	rotation = next
	message = str(current_folio().get("success_note", "")) if is_solved() else ""
	last_event = {"type": "rotate", "rotation": rotation}


func zoom_by(factor: float) -> void:
	set_zoom(zoom * factor)


func set_zoom(value: float) -> void:
	var next := clampf(value, Data.ZOOM_MIN, Data.ZOOM_MAX)
	if absf(next - zoom) < 0.0001:
		return
	zoom = next
	message = str(current_folio().get("success_note", "")) if is_solved() else ""
	last_event = {"type": "zoom", "zoom": zoom}


func visibility_problem(item: Dictionary) -> String:
	if not (item.get("lights", []) as Array).has(light):
		return "light"
	var angles: Array = item.get("angles", [])
	if not angles.is_empty():
		var ok := false
		for target in angles:
			if absf(wrapf(rotation - float(target), -180.0, 180.0)) <= Data.ANGLE_TOL:
				ok = true
				break
		if not ok:
			return "turn"
	var min_zoom := float(item.get("min_zoom", 0.0))
	if min_zoom > 0.0 and zoom + 0.0001 < min_zoom:
		return "zoom"
	return ""


func is_visible(item: Dictionary) -> bool:
	return visibility_problem(item) == ""


func find_hit(uv: Vector2) -> Dictionary:
	for item in current_folio().get("interactions", []):
		var pos: Vector2 = item.get("pos", Vector2(0.5, 0.5))
		var r := float(item.get("r", 0.07))
		var dx := uv.x - pos.x
		var dy := (uv.y - pos.y) * (Data.SHEET_H / Data.SHEET_W)
		if dx * dx + dy * dy <= r * r:
			return item
	return {}


func tap_at(uv: Vector2) -> Dictionary:
	if is_solved():
		message = "The leaf is already read."
		return _emit("idle", {})
	var hit := find_hit(uv)
	if hit.is_empty():
		message = "Nothing answers your touch."
		return _emit("miss", {})
	var id := str(hit.get("id", ""))
	var problem := visibility_problem(hit)
	if problem != "":
		match problem:
			"light":
				message = "Not under this light."
			"turn":
				message = "The mark resists this angle. Turn the leaf."
			"zoom":
				message = "A speck, too small to read. Move closer."
			_:
				message = "The page keeps this mark hidden."
		return _emit("hidden", {"reason": problem, "id": id})
	var st: Dictionary = current_state()
	var kind := str(hit.get("kind", ""))
	if kind == "collect":
		return _tap_collect(hit, st, id)
	if kind == "sequence":
		return _tap_sequence(hit, st, id)
	message = "Nothing answers your touch."
	return _emit("miss", {})


func _tap_collect(hit: Dictionary, st: Dictionary, id: String) -> Dictionary:
	var found: Dictionary = st["found"]
	if found.has(id):
		message = "Already lifted from the page."
		return _emit("already", {"id": id})
	found[id] = true
	var f := current_folio()
	var req := Data.required_ids(f)
	var sol: Dictionary = f.get("solution", {})
	var count := found.size()
	message = "%s — lifted (%d/%d)." % [str(hit.get("label", "Mark")), count, req.size()]
	if str(sol.get("type", "")) == "collect_then_choice" and _all_required_found(found, sol):
		st["phase"] = "choice"
		message = "Five letters lift from the page. Choose the word they spell."
		return _emit("choice", {"id": id})
	if str(sol.get("type", "")) == "collect_all" and _all_required_found(found, sol):
		_solve()
		return _emit("solved", {"folio": str(f.get("id", "")), "chapter_complete": chapter_complete})
	return _emit("lift", {
		"id": id,
		"style": str(hit.get("style", "")),
		"found": count,
		"required": req.size(),
	})


func _tap_sequence(hit: Dictionary, st: Dictionary, id: String) -> Dictionary:
	var f := current_folio()
	var sol: Dictionary = f.get("solution", {})
	var target: Array = sol.get("ids", [])
	var seq: Array = st["sequence"]
	seq.append(id)
	var ok := seq.size() <= target.size()
	if ok:
		for i in range(seq.size()):
			if seq[i] != target[i]:
				ok = false
				break
	if not ok:
		st["sequence"] = []
		st["wrong"] = int(st.get("wrong", 0)) + 1
		message = "The order slips. The marks settle and wait again."
		return _emit("slip", {"id": id})
	if seq.size() == target.size():
		_solve()
		return _emit("solved", {"folio": str(f.get("id", "")), "chapter_complete": chapter_complete})
	message = "The mark holds (%d/%d)." % [seq.size(), target.size()]
	return _emit("step", {"id": id, "index": seq.size(), "required": target.size()})


func choose(word: String) -> Dictionary:
	var f := current_folio()
	var sol: Dictionary = f.get("solution", {})
	if str(sol.get("type", "")) != "collect_then_choice" or not is_choice_active():
		return _emit("invalid", {})
	var upper := word.strip_edges().to_upper()
	var choices: Array = sol.get("choices", [])
	if not choices.has(upper):
		message = "That is not one of the readings."
		return _emit("invalid", {})
	current_state()["choice"] = upper
	if upper == str(sol.get("answer", "")).to_upper():
		_solve()
		return _emit("solved", {"folio": str(f.get("id", "")), "chapter_complete": chapter_complete})
	current_state()["wrong"] = int(current_state().get("wrong", 0)) + 1
	message = "The ink rejects that reading. The letters remain."
	return _emit("wrong_choice", {"choice": upper})


func _all_required_found(found: Dictionary, sol: Dictionary) -> bool:
	var ids: Array = sol.get("ids", [])
	if ids.is_empty():
		return false
	for id in ids:
		if not found.has(id):
			return false
	return true


func _solve() -> void:
	var st: Dictionary = current_state()
	st["phase"] = "solved"
	var f := current_folio()
	message = str(f.get("success_note", ""))
	if folio_index == Data.folio_count(chapter_index) - 1:
		chapter_complete = true
		chapter_key = str(Data.chapter(chapter_index).get("key_word", ""))
		chapter_id = str(Data.chapter(chapter_index).get("id", "ch1"))


func mark_chapter_solved() -> void:
	## Used when revisiting a chapter already recorded in the ledger.
	chapter_id = str(Data.chapter(chapter_index).get("id", "ch1"))
	chapter_key = str(Data.chapter(chapter_index).get("key_word", ""))
	chapter_complete = true
	for i in range(folio_states.size()):
		var f := Data.folio(i, chapter_index)
		var sol: Dictionary = f.get("solution", {})
		var st: Dictionary = folio_states[i]
		st["phase"] = "solved"
		st["wrong"] = 0
		st["found"] = {}
		st["sequence"] = []
		var ids: Array = Data.required_ids(f)
		if str(sol.get("type", "")) == "sequence":
			st["sequence"] = ids
		else:
			for id in ids:
				(st["found"] as Dictionary)[str(id)] = true
			if str(sol.get("type", "")) == "collect_then_choice":
				st["choice"] = str(sol.get("answer", ""))
	folio_index = 0
	light = "visible"
	rotation = 0.0
	zoom = 1.0
	message = str(current_folio().get("success_note", ""))
	last_event = {}


func can_turn_next() -> bool:
	return is_solved() and folio_index < Data.folio_count(chapter_index) - 1


func next_folio() -> bool:
	if not can_turn_next():
		return false
	set_folio(folio_index + 1)
	last_event = {"type": "turn", "folio_index": folio_index}
	return true


func set_folio(index: int) -> bool:
	var idx := clampi(index, 0, Data.folio_count(chapter_index) - 1)
	if idx == folio_index and not last_event.is_empty():
		return false
	folio_index = idx
	light = "visible"
	rotation = 0.0
	zoom = 1.0
	message = str(current_folio().get("success_note", "")) if is_solved() else ""
	return true


func _emit(kind: String, extra: Dictionary) -> Dictionary:
	last_event = {"type": kind}
	for k in extra.keys():
		last_event[k] = extra[k]
	return last_event


func serialize() -> Dictionary:
	var states: Array = []
	for st in folio_states:
		var found_keys: Array = (st.get("found", {}) as Dictionary).keys()
		found_keys.sort()
		states.append({
			"found": found_keys,
			"sequence": (st.get("sequence", []) as Array).duplicate(),
			"phase": str(st.get("phase", "working")),
			"choice": str(st.get("choice", "")),
			"wrong": int(st.get("wrong", 0)),
		})
	return {
		"version": Data.SAVE_VERSION,
		"chapter_index": chapter_index,
		"chapter_id": chapter_id,
		"folio_index": folio_index,
		"light": light,
		"rotation": rotation,
		"zoom": zoom,
		"chapter_key": chapter_key,
		"chapter_complete": chapter_complete,
		"folio_states": states,
	}


func load_dict(d: Dictionary) -> bool:
	if not d.has("folio_states") or not (d["folio_states"] is Array):
		reset()
		return false
	# New saves carry chapter_index; older M0 saves default to chapter I.
	chapter_index = clampi(_to_int(d.get("chapter_index", 0)), 0, Data.chapter_count() - 1)
	if not d.has("chapter_index") and d.has("chapter_id"):
		for c in range(Data.chapter_count()):
			if str(Data.chapter(c).get("id", "")) == str(d.get("chapter_id", "")):
				chapter_index = c
				break
	reset()
	folio_index = clampi(_to_int(d.get("folio_index", 0)), 0, Data.folio_count(chapter_index) - 1)
	var saved_light := str(d.get("light", "visible"))
	light = saved_light if Data.LIGHTS.has(saved_light) else "visible"
	rotation = fposmod(_to_float(d.get("rotation", 0.0)), 360.0)
	var raw_zoom = d.get("zoom", 1.0)
	var zoom_ok := raw_zoom is int or raw_zoom is float or (raw_zoom is String and (raw_zoom as String).is_valid_float())
	zoom = clampf(_to_float(raw_zoom) if zoom_ok else 1.0, Data.ZOOM_MIN, Data.ZOOM_MAX)
	var arr: Array = d.get("folio_states", [])
	for i in range(Data.folio_count(chapter_index)):
		var src: Dictionary = arr[i] if i < arr.size() and arr[i] is Dictionary else {}
		folio_states[i] = _sanitize_folio_state(i, src)
	chapter_complete = all_solved()
	chapter_id = str(Data.chapter(chapter_index).get("id", "ch1"))
	chapter_key = str(Data.chapter(chapter_index).get("key_word", "")) if chapter_complete else ""
	message = str(current_folio().get("success_note", "")) if is_solved() else ""
	last_event = {}
	return true


func _sanitize_folio_state(index: int, src: Dictionary) -> Dictionary:
	var f := Data.folio(index, chapter_index)
	var sol: Dictionary = f.get("solution", {})
	var out := _empty_state()
	var valid_items := {}
	for item in f.get("interactions", []):
		valid_items[str(item.get("id", ""))] = item
	var raw_found = src.get("found", [])
	if raw_found is Array:
		for id in raw_found:
			var key := str(id)
			if valid_items.has(key) and str(valid_items[key].get("kind", "")) == "collect":
				out["found"][key] = true
	var target: Array = sol.get("ids", [])
	var raw_seq = src.get("sequence", [])
	if raw_seq is Array:
		for id in raw_seq:
			var s := str(id)
			if out["sequence"].size() >= target.size():
				break
			if s == str(target[out["sequence"].size()]):
				out["sequence"].append(s)
			else:
				break
	var choices: Array = sol.get("choices", [])
	var raw_choice := str(src.get("choice", "")).to_upper()
	if choices.has(raw_choice):
		out["choice"] = raw_choice
	out["wrong"] = maxi(0, _to_int(src.get("wrong", 0)))
	var all_found := _all_required_found(out["found"], sol)
	var sol_type := str(sol.get("type", ""))
	if sol_type == "collect_all":
		out["phase"] = "solved" if all_found else "working"
	elif sol_type == "sequence":
		out["phase"] = "solved" if out["sequence"].size() == target.size() and out["sequence"].size() > 0 else "working"
	elif sol_type == "collect_then_choice":
		if all_found:
			out["phase"] = "solved" if out["choice"] == str(sol.get("answer", "")).to_upper() else "choice"
		else:
			out["phase"] = "working"
	return out


func _to_int(v) -> int:
	if v is int or v is float:
		return int(v)
	if v is String and v.is_valid_int():
		return int(v)
	return 0


func _to_float(v) -> float:
	if v is int or v is float:
		return float(v)
	if v is String and v.is_valid_float():
		return float(v)
	return 0.0