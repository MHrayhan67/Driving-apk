extends Node

const Drive = preload("res://scripts/drive.gd")
const Theory = preload("res://scripts/theory.gd")
const UI = preload("res://scripts/ui.gd")
const Showroom = preload("res://scripts/showroom.gd")
const Sounds = preload("res://scripts/sounds.gd")
const SAVE := "user://history.json"
# The owner's name for the start screen and copyright line.
const OWNER_NAME := "MH Rayhan"
const VERSION := "0.4"
const CAR_COLORS := [["#c1121f", "Lisbon Red"], ["#0a58ca", "Atlantic Blue"], ["#046a38", "Douro Green"], ["#f5b700", "Tram Yellow"], ["#e8ecef", "Algarve White"], ["#16181d", "Night Black"], ["#ff6a00", "Sunset Orange"], ["#6a1fb0", "Fado Purple"]]

var sounds: Node

var screen: Node = null
var theme_res: Theme
const SETTINGS := "user://settings.json"
var settings := {"tilt": true, "invert": false, "sound": true, "vibrate": true, "points": 100, "volume": 0.8, "music": true, "sensitivity": 4.0, "camera": 0, "low_graphics": false, "car_color": "#c1121f"}

func _ready() -> void:
	if FileAccess.file_exists(SETTINGS):
		var saved = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS))
		if saved is Dictionary:
			settings.merge(saved, true)
	theme_res = Theme.new()
	theme_res.default_font_size = 24
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	if ResourceLoader.exists("res://fonts/NotoSansBengali.ttf"):
		font.fallbacks = [load("res://fonts/NotoSansBengali.ttf")]
	theme_res.default_font = font
	UI.apply(theme_res)
	sounds = Sounds.new()
	add_child(sounds)
	apply_settings()
	if "--smoke" in OS.get_cmdline_user_args():
		_smoke()
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots(arg.trim_prefix("--shots="))
			return
	show_splash()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if screen != null and screen.name == "Menu":
			get_tree().quit()
		else:
			show_menu()

func _set_screen(node: Node) -> void:
	if screen != null:
		screen.queue_free()
		remove_child(screen)
	screen = node
	add_child(node)

func page(title: String) -> Array:
	var root := Control.new()
	root.theme = theme_res
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := TextureRect.new()
	var gradient := Gradient.new()
	gradient.set_color(0, Color("#0b1b36"))
	gradient.set_color(1, Color("#04070f"))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_to = Vector2(0.6, 1)
	bg.texture = texture
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 40
	scroll.offset_right = -40
	scroll.offset_top = 16
	scroll.offset_bottom = -16
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	scroll.add_child(box)
	if title != "":
		label(box, title, 36, Color.WHITE)
		var bar := ColorRect.new()
		bar.color = UI.HOT
		bar.custom_minimum_size = Vector2(0, 4)
		box.add_child(bar)
	root.modulate.a = 0.0
	root.ready.connect(func(): root.create_tween().tween_property(root, "modulate:a", 1.0, 0.25))
	return [root, box]

func label(box: Node, text: String, size := 24, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	box.add_child(l)
	return l

func button(box: Node, text: String, action: Callable, color := Color("#1c3a6b")) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 84 if "\n" in text else 68)
	if "\n" in text:
		b.add_theme_font_size_override("font_size", 22)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.pressed.connect(func(): sounds.play("click"))
	b.pressed.connect(action)
	box.add_child(b)
	UI.dress(b, color)
	return b

func save_settings() -> void:
	var f := FileAccess.open(SETTINGS, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(settings))

func apply_settings() -> void:
	sounds.set_volume(settings.volume if settings.sound else 0.0)
	get_viewport().scaling_3d_scale = 0.65 if settings.low_graphics else 1.0

func _music(on: bool) -> void:
	var player: AudioStreamPlayer = sounds.players["music"]
	if on and settings.music and settings.sound and not player.playing:
		sounds.play("music")
	elif not (on and settings.music and settings.sound):
		player.stop()

func _changed(key: String, value: Variant) -> void:
	settings[key] = value
	save_settings()
	apply_settings()
	_music(true)

func show_settings() -> void:
	var p := page("SETTINGS  |  সেটিংস")
	var box: VBoxContainer = p[1]
	button(box, "◀  BACK  •  ফিরে যান", show_menu, UI.HOT)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 22)
	box.add_child(columns)
	var left := VBoxContainer.new()
	var right := VBoxContainer.new()
	for side in [left, right]:
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		side.add_theme_constant_override("separation", 18)
		columns.add_child(side)
	var controls := _panel(left, "CONTROLS  •  কন্ট্রোল")
	_toggle_row(controls, "tilt", "Tilt steering", "ফোন কাত করে স্টিয়ারিং")
	_slider(controls, "sensitivity", "Sensitivity / সংবেদনশীলতা", 1.0, 10.0, 1.0)
	_toggle_row(controls, "invert", "Reverse tilt", "কাতের দিক উল্টানো")
	_toggle_row(controls, "vibrate", "Vibration", "ভাইব্রেশন")
	var audio := _panel(right, "SOUND  •  শব্দ")
	_toggle_row(audio, "sound", "Sound", "সব শব্দ")
	_toggle_row(audio, "music", "Menu music", "মেনুর মিউজিক")
	_slider(audio, "volume", "Volume / ভলিউম", 0.0, 1.0, 0.1)
	var display := _panel(right, "DISPLAY  •  ডিসপ্লে")
	_toggle_row(display, "low_graphics", "Performance mode", "দুর্বল ফোনের জন্য")
	button(display, "Start camera:  %s" % ("Cockpit" if settings.camera == 1 else "Chase"), func():
		_changed("camera", 0 if settings.camera == 1 else 1)
		show_settings.call_deferred())
	var game := _panel(left, "GAME  •  খেলা")
	label(game, "Points now / এখন পয়েন্ট: %d" % int(settings.points), 24, Color("#5ff2a8"))
	button(game, "Reset points to 100", func():
		_changed("points", 100)
		show_settings.call_deferred(), Color("#8a1f2b"))
	_set_screen(p[0])

func _panel(parent: Node, title: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.panel())
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	label(box, title, 24, UI.ACCENT)
	return box

func _toggle_row(box: Node, key: String, title: String, subtitle: String) -> void:
	var row := UI.Switch.new()
	row.title = title
	row.subtitle = subtitle
	row.on = settings[key]
	row.flipped.connect(func(value: bool):
		sounds.play("click")
		_changed(key, value))
	box.add_child(row)

func _slider(box: Node, key: String, title: String, low: float, high: float, step: float) -> void:
	var caption := label(box, "%s:  %s" % [title, str(settings[key])], 22)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.value = settings[key]
	slider.custom_minimum_size = Vector2(0, 52)
	UI.dress_slider(slider)
	slider.value_changed.connect(func(v: float):
		caption.text = "%s:  %s" % [title, str(snappedf(v, step))]
		_changed(key, v))
	box.add_child(slider)

# An invisible full-screen layer to place things by hand.
func _layer() -> Control:
	var root := Control.new()
	root.theme = theme_res
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return root

func _place(parent: Control, child: Control, anchor: Vector2, offset: Vector2, size: Vector2) -> Control:
	child.anchor_left = anchor.x
	child.anchor_right = anchor.x
	child.anchor_top = anchor.y
	child.anchor_bottom = anchor.y
	child.offset_left = offset.x
	child.offset_top = offset.y
	child.offset_right = offset.x + size.x
	child.offset_bottom = offset.y + size.y
	parent.add_child(child)
	return child

func _text(text: String, font_size: int, color := Color.WHITE, center := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("outline_size", 6)
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _card(text: String, color: Color, action: Callable, shine := false) -> Button:
	var b := Button.new()
	b.text = text
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 23)
	b.pressed.connect(func(): sounds.play("click"))
	b.pressed.connect(action)
	UI.dress(b, color.darkened(0.35), shine)
	return b

func show_splash() -> void:
	var p := page("")
	var root: Control = p[0]
	root.name = "Splash"
	var mid := _layer()
	root.add_child(mid)
	var center := Vector2(0.5, 0.5)
	if OWNER_NAME != "":
		_place(mid, _text(OWNER_NAME.to_upper() + "  PRESENTS", 28, UI.ACCENT, true), center, Vector2(-500, -170), Vector2(1000, 40))
	_place(mid, _text("PORTUGAL", 84, Color.WHITE, true), center, Vector2(-500, -120), Vector2(1000, 100))
	_place(mid, _text("DRIVING MASTER", 52, UI.HOT, true), center, Vector2(-500, -16), Vector2(1000, 70))
	var progress := ProgressBar.new()
	progress.show_percentage = false
	progress.add_theme_stylebox_override("background", UI.box(Color("#13203a"), Color("#2b4c80")))
	progress.add_theme_stylebox_override("fill", UI.box(UI.ACCENT, UI.ACCENT))
	_place(mid, progress, center, Vector2(-240, 100), Vector2(480, 18))
	if OWNER_NAME != "":
		_place(mid, _text("© 2026 %s. All rights reserved." % OWNER_NAME, 18, Color("#8ba0bf"), true), Vector2(0.5, 1), Vector2(-500, -46), Vector2(1000, 30))
	_set_screen(root)
	_music(true)
	var tween := progress.create_tween()
	tween.tween_property(progress, "value", 100.0, 2.4)
	tween.tween_callback(show_menu)

func _showroom() -> Node3D:
	var room: Node3D = Showroom.new()
	room.setup(Color(str(settings.car_color)))
	return room

func show_menu() -> void:
	var holder := Node.new()
	holder.name = "Menu"
	holder.add_child(_showroom())
	var ui := _layer()
	holder.add_child(ui)
	_place(ui, _text("PORTUGAL", 46), Vector2.ZERO, Vector2(28, 14), Vector2(400, 56))
	_place(ui, _text("DRIVING MASTER", 28, UI.HOT), Vector2.ZERO, Vector2(30, 68), Vector2(400, 40))
	_place(ui, _text("POINTS / পয়েন্ট   %d" % int(settings.points), 28, Color("#5ff2a8")), Vector2(1, 0), Vector2(-420, 24), Vector2(400, 40))
	var side := [["GARAGE\nগ্যারেজ", show_garage], ["SETTINGS\nসেটিংস", show_settings], ["PROGRESS\nঅগ্রগতি", show_history], ["HOW TO PLAY\nকীভাবে খেলবেন", show_help]]
	for i in side.size():
		_place(ui, _card(side[i][0], UI.ACCENT, side[i][1]), Vector2(1, 0), Vector2(-236, 84 + i * 90), Vector2(212, 78))
	var green := Color("#2ecc71")
	var gold := Color("#e0a921")
	var theory := [["EUROPE THEORY\nইউরোপ থিওরি", gold, show_theory.bind(false, true)], ["EUROPE EXAM\nইউরোপ পরীক্ষা", gold, show_theory.bind(true, true)], ["PORTUGAL THEORY\nপর্তুগাল থিওরি", green, show_theory.bind(false, false)], ["PORTUGAL EXAM\nপর্তুগাল পরীক্ষা", green, show_theory.bind(true, false)]]
	for i in theory.size():
		_place(ui, _card(theory[i][0], theory[i][1], theory[i][2]), Vector2.ZERO, Vector2(24, 132 + i * 94), Vector2(270, 82))
	var modes := [["BEGINNER\nquiet roads\nনতুন চালক", "beginner", Color("#19d3ff")], ["TOWN\nbusy traffic\nব্যস্ত শহর", "city", Color("#ff7a18")], ["MOTORWAY\nramp and A1\nমোটরওয়ে", "motorway", Color("#3f7bff")], ["NIGHT\nheadlights\nরাতের ড্রাইভ", "night", Color("#a35cff")], ["PARKING\nchallenge\nপার্কিং", "parking", Color("#ffcc00")]]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.anchor_top = 1.0
	row.anchor_bottom = 1.0
	row.anchor_right = 1.0
	row.offset_left = 28
	row.offset_right = -28
	row.offset_top = -190
	row.offset_bottom = -48
	for m in modes:
		var card := _card(m[0], m[2], start_drive.bind(m[1]), true)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(card)
	ui.add_child(row)
	var foot := "Unofficial practice, not from IMT   |   v%s" % VERSION
	if OWNER_NAME != "":
		foot += "   |   © 2026 " + OWNER_NAME
	_place(ui, _text(foot, 17, Color("#8ba0bf"), true), Vector2(0.5, 1), Vector2(-500, -34), Vector2(1000, 26))
	_set_screen(holder)
	_music(true)

func show_garage() -> void:
	var holder := Node.new()
	holder.name = "Garage"
	var room := _showroom()
	holder.add_child(room)
	var ui := _layer()
	holder.add_child(ui)
	_place(ui, _text("GARAGE  |  গ্যারেজ", 40), Vector2.ZERO, Vector2(28, 20), Vector2(600, 50))
	var current := _text("", 26, UI.ACCENT, true)
	_place(ui, current, Vector2(0.5, 0), Vector2(-300, 90), Vector2(600, 40))
	for c in CAR_COLORS:
		if c[0] == settings.car_color:
			current.text = c[1]
	_place(ui, _card("BACK", UI.HOT, show_menu), Vector2(1, 0), Vector2(-236, 20), Vector2(212, 70))
	for i in CAR_COLORS.size():
		var entry: Array = CAR_COLORS[i]
		var swatch := _card("", Color(entry[0]), func():
			_changed("car_color", entry[0])
			room.set_color(Color(entry[0]))
			current.text = entry[1])
		(swatch.get_child(0) as Control).set("color", Color(entry[0]))
		_place(ui, swatch, Vector2(0.5, 1), Vector2(-476 + i * 120, -130), Vector2(100, 84))
	_set_screen(holder)

func start_drive(mode: String) -> void:
	_music(false)
	get_viewport().scaling_3d_scale = 0.65 if settings.low_graphics else 1.0
	var d: Node3D = Drive.new()
	d.mode = mode
	d.ui_theme = theme_res
	d.settings = settings
	d.finished.connect(show_drive_results)
	d.quit_requested.connect(show_menu)
	d.restart_requested.connect(start_drive.bind(mode))
	d.points_changed.connect(func(points):
		settings.points = points
		save_settings())
	_set_screen(d)

func show_theory(exam: bool, europe := false) -> void:
	var t = Theory.new()
	t.europe = europe
	t.app = self
	t.exam = exam
	_set_screen(t)

func show_drive_results(points: int, log: Array, distance: float) -> void:
	var mistakes := log.filter(func(e): return e.points < 0).size()
	add_history("Driving", "%d points left, %d m, %d mistakes" % [points, int(distance), mistakes])
	var over := points <= 0
	if over:
		settings.points = 100
		save_settings()
	var p := page("GAME OVER / খেলা শেষ" if over else "Points left / বাকি পয়েন্ট: %d" % points)
	var box: VBoxContainer = p[1]
	if over:
		p[0].name = "GameOver"
		label(box, "All 100 points are used. A new game starts with 100 points.\n১০০ পয়েন্টই শেষ। নতুন খেলা আবার ১০০ পয়েন্ট দিয়ে শুরু হবে।", 28)
	else:
		label(box, "Mistakes this drive / এবারের ভুল: %d" % mistakes, 28)
	button(box, "Menu / মেনু", show_menu)
	if log.is_empty():
		label(box, "No violations. / কোনো ভুল হয়নি।")
	for e in log:
		label(box, "%+d  %s\n%s" % [e.points, e.en, e.bn], 22)
	_set_screen(p[0])

func load_history() -> Array:
	if not FileAccess.file_exists(SAVE):
		return []
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	return data if data is Array else []

func add_history(kind: String, result: String) -> void:
	var h := load_history()
	h.push_front({"date": Time.get_datetime_string_from_system(false, true), "kind": kind, "result": result})
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(h.slice(0, 50)))

func show_history() -> void:
	var p := page("Progress / অগ্রগতি")
	var box: VBoxContainer = p[1]
	button(box, "Menu", show_menu)
	var h := load_history()
	if h.is_empty():
		label(box, "No sessions yet.")
	for e in h:
		label(box, "%s  |  %s  |  %s" % [e.date, e.kind, e.result], 22)
	_set_screen(p[0])

func show_help() -> void:
	var p := page("How to play / কীভাবে খেলবেন")
	var box: VBoxContainer = p[1]
	button(box, "Menu", show_menu)
	label(box, "PAUSE stops the game. Set tilt sensitivity in SETTINGS.")
	label(box, "Hold the phone like a steering wheel and tilt it to steer. Tap CENTRE to set the straight-ahead position, or WHEEL to use the on-screen wheel instead. Fasten the BELT first. Gears are on the left, pedals on the right. You start with 100 points and lose 1 for each mistake; at 0 the game is over. Hold BRAKE, tap D, release the handbrake (P) H, then press GAS. The phone vibrates if you leave your lane or the road. PAUSE, then FINISH DRIVE, ends the session.")
	label(box, "ফোনটা স্টিয়ারিংয়ের মতো ধরে কাত করে গাড়ি ঘোরান। CENTRE চাপলে বর্তমান অবস্থান সোজা ধরা হবে। WHEEL চাপলে স্ক্রিনের স্টিয়ারিং পাবেন। আগে BELT চেপে সিট বেল্ট বাঁধুন। গিয়ার বামে, প্যাডেল ডানে। ১০০ পয়েন্ট দিয়ে শুরু, প্রতি ভুলে ১ কাটা যায়, শূন্য হলে খেলা শেষ। BRAKE চেপে ধরে D দিন, হ্যান্ডব্রেক (P) H ছাড়ুন, তারপর GAS চাপুন। লেন বা রাস্তা ছাড়লে ফোন কাঁপবে। PAUSE চেপে FINISH DRIVE দিলে সেশন শেষ।")
	label(box, "Parking: stop in the yellow bay facing sideways, select P and apply the handbrake.\nপার্কিং: হলুদ ঘরে গাড়ি থামান, P দিন এবং হ্যান্ডব্রেক লাগান।")
	_set_screen(p[0])

func _smoke() -> void:
	var failed := false
	if not ResourceLoader.exists("res://fonts/NotoSansBengali.ttf"):
		print("SMOKE FAIL font missing")
		failed = true
	for q in Theory.Q:
		if q.size() < 7 or q[5] < 0 or q[5] >= q[4].size():
			print("SMOKE FAIL question ", q[2])
			failed = true
	show_splash()
	show_menu()
	show_garage()
	for m in ["beginner", "city", "night", "parking", "motorway"]:
		start_drive(m)
		for i in 120:
			await get_tree().physics_frame
		failed = not screen.self_test() or failed
	for q in Theory.EU.Q:
		if q.size() < 8 or q[5] < 0 or q[5] >= q[4].size():
			print("SMOKE FAIL EU question ", q[2])
			failed = true
		for o in q[4]:
			if not "|" in o:
				print("SMOKE FAIL EU option ", o)
				failed = true
	for europe in [false, true]:
		for exam in [false, true]:
			show_theory(exam, europe)
			await get_tree().process_frame
			screen.self_test()
			await get_tree().process_frame
	show_history()
	show_help()
	show_settings()
	start_drive("city")
	screen.score = 1
	screen.penalty("test", -1, "test", "test")
	for i in 4:
		await get_tree().process_frame
	if screen.name != "GameOver" or settings.points != 100:
		print("SMOKE FAIL game over")
		failed = true
	print("SMOKE FAILED" if failed else "SMOKE PASSED")
	get_tree().quit(1 if failed else 0)

# Renders screens to PNG files for checking the look (used on the build server).
func _shots(folder: String) -> void:
	show_splash()
	await get_tree().create_timer(1.0).timeout
	await _shot(folder, "a-splash")
	show_menu()
	await _shot(folder, "b-menu")
	show_garage()
	await _shot(folder, "c-garage")
	show_settings()
	await _shot(folder, "d-settings")
	show_theory(false, true)
	await _shot(folder, "j-eu-topics")
	screen._start("Priority", 1)
	await _shot(folder, "k-eu-question")
	var answers: Array = screen.find_children("*", "Button", true, false).filter(func(n): return n.has_meta("option") and not n.is_queued_for_deletion())
	answers[0].pressed.emit()
	await _shot(folder, "l-eu-answer")
	start_drive("city")
	screen.penalty("demo", -1, "Red light. Stop before the white line.", "লাল বাতি অমান্য করেছেন। সাদা দাগের আগে থামুন।")
	await _shot(folder, "m-mistake")
	start_drive("motorway")
	for spot in [["e-ramp", Vector2(164.5, 10)], ["f-motorway", Vector2(170, 180)], ["g-motorway-far", Vector2(170, 470)], ["h-motorway-end", Vector2(170, 555)]]:
		screen.pos = spot[1]
		screen.heading = PI
		screen.speed = 0.0
		for i in 20:
			await get_tree().process_frame
		await _shot(folder, spot[0])
	screen.hud._press("pause")
	await _shot(folder, "i-pause")
	get_tree().quit()

func _shot(folder: String, shot: String) -> void:
	for i in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, shot])
