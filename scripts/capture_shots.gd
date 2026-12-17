extends SceneTree
## Deterministic screenshot lane for README / store material.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 -s res://scripts/capture_shots.gd -- --capture

const Data = preload("res://scripts/folio_data.gd")

var main: Node
var out_dir := ""
var anim := 0.0


func _initialize() -> void:
	OS.set_environment("UNREADABLE_CAPTURE", "1")
	out_dir = OS.get_environment("UNREADABLE_SHOT_DIR")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("res://shots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	_capture.call_deferred()


func _snap(file_name: String, grow: bool = true) -> void:
	if main != null:
		main.anim_time = anim
		main.debug_refresh()
	await process_frame
	if main != null:
		main.paper_view.anim_clock += 4.0 if grow else 0.0
		main.paper_view.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var path := out_dir.path_join(file_name)
	var err := img.save_png(path)
	print("SHOT ", path, " ", img.get_size(), " err=", err)
	anim += 0.6


func _tap(id: String) -> void:
	var f: Dictionary = main.state.current_folio()
	var pos: Vector2 = Data.interaction(f, id).get("pos", Vector2(0.5, 0.5))
	main.state.tap_at(pos)


func _solve_all_scripted() -> void:
	main.debug_start_fresh(0)
	main.state.set_light("uv")
	main.state.set_zoom(1.6)
	for id in ["w_a", "w_b", "w_c"]:
		_tap(id)
	main.state.next_folio()
	main.state.set_light("raking")
	main.state.rotate_by(90)
	main.state.rotate_by(90)
	for id in ["m_1", "m_2", "m_3", "m_4"]:
		_tap(id)
	main.state.next_folio()
	main.state.set_light("uv")
	for id in ["h_2", "h_4", "h_1", "h_5", "h_3"]:
		_tap(id)
	main.state.next_folio()
	main.state.set_light("visible")
	_tap("l_i")
	main.state.set_light("uv")
	_tap("l_p")
	_tap("l_n")
	main.state.set_light("raking")
	_tap("l_s")
	_tap("l_e")
	main.state.choose("SPINE")


func _capture() -> void:
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await create_timer(0.25).timeout
	main.paper_view.set_process(false)
	main.paper_view.anim_clock = 2.4
	main.paper_view.queue_redraw()
	await _snap("01-menu.png", false)

	# ---- 02: Folio 1v in daylight
	main.debug_start_fresh(0)
	main.state.message = ""
	main.paper_view.visible_since.clear()
	main.paper_view.anim_clock = 2.0
	await _snap("02-first-stain-daylight.png")

	# ---- 03: Folio 1v under UV, zoomed in, two watermarks lifted
	main.debug_start_fresh(0)
	main.state.set_light("uv")
	main.state.set_zoom(1.5625)
	_tap("w_a")
	_tap("w_b")
	main.paper_view.visible_since.clear()
	main.paper_view.anim_clock = 3.0
	await _snap("03-first-stain-uv.png")

	# ---- 04: Folio 2r upside down under raking light, partial sequence
	main.debug_start_fresh(1)
	main.state.set_light("raking")
	main.state.set_rotation(180.0)
	_tap("m_1")
	_tap("m_2")
	main.paper_view.visible_since.clear()
	main.paper_view.anim_clock = 4.0
	await _snap("04-margin-bites-raking.png")

	# ---- 05: Folio 3r ultraviolet binding thread, two holes followed
	main.debug_start_fresh(2)
	main.state.set_light("uv")
	_tap("h_2")
	_tap("h_4")
	main.paper_view.visible_since.clear()
	main.paper_view.anim_clock = 5.0
	await _snap("05-binding-remembers-uv.png")

	# ---- 06: Folio 4v under visible light, one ink letter showing
	main.debug_start_fresh(3)
	main.state.message = ""
	main.paper_view.visible_since.clear()
	main.paper_view.anim_clock = 6.0
	await _snap("06-what-ink-wants-visible.png")

	# ---- 07: Folio 4v under UV, a letter lifted
	main.debug_start_fresh(3)
	main.state.set_light("uv")
	_tap("l_p")
	main.paper_view.visible_since.clear()
	main.paper_view.anim_clock = 7.0
	await _snap("07-what-ink-wants-uv.png")

	# ---- 08: Folio 4v all five letters lifted, choice row active
	main.debug_start_fresh(3)
	_tap("l_i")
	main.state.set_light("uv")
	_tap("l_p")
	_tap("l_n")
	main.state.set_light("raking")
	_tap("l_s")
	_tap("l_e")
	main.state.set_light("raking")
	main.state.message = "Five letters lift from the page. Choose the word they spell."
	main.paper_view.visible_since.clear()
	main.paper_view.anim_clock = 8.0
	await _snap("08-what-ink-wants-choice.png")

	# ---- 09: Folio 2r solved overlay
	main.debug_start_fresh(1)
	main.state.set_light("raking")
	main.state.set_rotation(180.0)
	for id in ["m_1", "m_2", "m_3", "m_4"]:
		_tap(id)
	main.paper_view.visible_since.clear()
	main._open_overlay("folio_solved")
	main.paper_view.anim_clock = 9.0
	await _snap("09-leaf-read-overlay.png")

	# ---- 10: Hint overlay
	main.debug_start_fresh(0)
	main._open_overlay("hint")
	main.paper_view.visible_since.clear()
	main.paper_view.anim_clock = 10.0
	await _snap("10-hint.png")

	# ---- 11: How to read
	main.show_title()
	main.howto_from = "menu"
	main._open_overlay("howto")
	main.paper_view.anim_clock = 11.0
	await _snap("11-how-to-read.png")

	# ---- 12: Settings
	main.show_title()
	main.settings_from = "menu"
	main._open_overlay("settings")
	main.paper_view.anim_clock = 12.0
	await _snap("12-settings.png")

	# ---- 13: Chapter complete translation + key word
	_solve_all_scripted()
	main.paper_view.visible_since.clear()
	main._open_overlay("chapter_complete")
	main.paper_view.anim_clock = 13.0
	await _snap("13-chapter-complete.png")

	# ---- 14: Chapter II, Folio 5r under UV
	main.debug_start_fresh(0, 1)
	main.state.set_light("uv")
	main.state.set_zoom(1.5625)
	_tap("w_a")
	main.paper_view.visible_since.clear()
	main.paper_view.anim_clock = 14.0
	await _snap("14-chapter2-knots-uv.png")

	# ---- 15: Chapter II, Folio 6v quarter-turn relief under raking light
	main.debug_start_fresh(1, 1)
	main.state.set_light("raking")
	main.state.set_rotation(90.0)
	_tap("m_1")
	_tap("m_2")
	main.paper_view.visible_since.clear()
	main.paper_view.anim_clock = 15.0
	await _snap("15-chapter2-headband-raking.png")

	# ---- 16: Chapter III, Folio 11r gutter thread under UV
	main.debug_start_fresh(2, 2)
	main.state.set_light("uv")
	_tap("h_5")
	_tap("h_2")
	_tap("h_4")
	main.paper_view.visible_since.clear()
	main.paper_view.anim_clock = 16.0
	await _snap("16-chapter3-thread-uv.png")

	# ---- 17: Chapter IV, Folio 16v turned half a turn, rotated visible D lifted
	main.debug_start_fresh(3, 3)
	main.state.set_rotation(180.0)
	_tap("l_u")
	main.state.set_light("uv")
	_tap("l_n")
	_tap("l_r")
	main.state.set_light("visible")
	_tap("l_d")
	main.paper_view.visible_since.clear()
	main.paper_view.anim_clock = 17.0
	await _snap("17-chapter4-what-lies-below.png")

	# ---- 18: Chapter V, Folio 17r vellum pores under UV
	main.debug_start_fresh(0, 4)
	main.state.set_light("uv")
	main.state.set_zoom(1.5625)
	_tap("w_a")
	_tap("w_b")
	main.paper_view.visible_since.clear()
	main.paper_view.anim_clock = 18.0
	await _snap("18-chapter5-still-breathing-uv.png")

	# ---- 19: Chapter VI, Folio 24v all five letters lifted, choices active
	main.debug_start_fresh(3, 5)
	_tap("l_b")
	_tap("l_n")
	main.state.set_light("uv")
	_tap("l_l")
	_tap("l_k")
	main.state.set_light("raking")
	main.state.set_rotation(90.0)
	_tap("l_a")
	main.state.message = "Five letters lift from the page. Choose the word they spell."
	main.paper_view.visible_since.clear()
	main.paper_view.anim_clock = 19.0
	await _snap("19-chapter6-blank-choice.png")

	# ---- 20: Contents overlay with two chapters read and chapter III in progress
	main.meta.reset_defaults()
	main.meta.seen_howto = true
	main.meta.mark_chapter_done("ch1", "SPINE")
	main.meta.mark_chapter_done("ch2", "BOUND")
	var s3 = load("res://scripts/folio_state.gd").new(0, 2)
	s3.set_light("uv")
	s3.set_zoom(1.5625)
	for wid in ["w_a", "w_b", "w_c"]:
		s3.tap_at(Data.interaction(Data.folio(0, 2), wid)["pos"])
	s3.next_folio()
	main.meta.store_reading(s3)
	main.state = null
	main.show_title()
	main.chapters_from = "menu"
	main._open_overlay("chapters")
	main.paper_view.anim_clock = 20.0
	await _snap("20-chapters-overlay.png")

	# ---- 21: Final chapter complete card
	main.debug_start_fresh(0, 5)
	main.state.mark_chapter_solved()
	main.meta.store_reading(main.state)
	main.meta.save()
	main.paper_view.visible_since.clear()
	main._open_overlay("chapter_complete")
	main.paper_view.anim_clock = 21.0
	await _snap("21-chapter6-complete.png")
	quit()