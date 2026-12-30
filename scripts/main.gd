extends Node

const Drive = preload("res://scripts/drive.gd")
const Theory = preload("res://scripts/theory.gd")
const SAVE := "user://history.json"

var screen: Node = null
var theme_res: Theme
const SETTINGS := "user://settings.json"
var settings := {"tilt": true, "invert": false, "sound": true, "vibrate": true, "points": 100}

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
	if "--smoke" in OS.get_cmdline_user_args():
		_smoke()
		return
	show_menu()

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
	var bg := ColorRect.new()
	bg.color = Color("#10202c")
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
	label(box, title, 36, Color("#ffd166"))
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

func button(box: Node, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 84 if "\n" in text else 68)
	if "\n" in text:
		b.add_theme_font_size_override("font_size", 22)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.pressed.connect(action)
	box.add_child(b)
	return b

func save_settings() -> void:
	var f := FileAccess.open(SETTINGS, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(settings))

func show_settings() -> void:
	var p := page("Settings")
	var box: VBoxContainer = p[1]
	button(box, "Back to menu", show_menu)
	for item in [["tilt", "Steering", "Tilt the phone", "On-screen wheel"], ["invert", "Tilt direction", "Reversed", "Normal"], ["sound", "Sound", "On", "Off"], ["vibrate", "Vibration", "On", "Off"]]:
		var key: String = item[0]
		button(box, "%s: %s" % [item[1], item[2] if settings[key] else item[3]], func():
			settings[key] = not settings[key]
			save_settings()
			show_settings.call_deferred())
	_set_screen(p[0])

func show_menu() -> void:
	var p := page("Portugal Driving Master")
	var root: Control = p[0]
	var box: VBoxContainer = p[1]
	root.name = "Menu"
	label(box, "Unofficial educational practice, not from IMT. / অনানুষ্ঠানিক অনুশীলন।", 20, Color("#9fb3c8"))
	label(box, "Points / পয়েন্ট: %d" % int(settings.points), 28, Color("#6ee7a0"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(grid)
	button(grid, "Drive: Beginner (quiet)\nনতুন চালক (কম গাড়ি)", start_drive.bind("beginner"))
	button(grid, "Drive: Town (busy)\nশহর (ব্যস্ত রাস্তা)", start_drive.bind("city"))
	button(grid, "Drive: Night\nরাতে চালানো", start_drive.bind("night"))
	button(grid, "Drive: Motorway and ramp\nমোটরওয়ে ও র‍্যাম্প", start_drive.bind("motorway"))
	button(grid, "Parking challenge\nপার্কিং অনুশীলন", start_drive.bind("parking"))
	button(grid, "Theory practice\nথিওরি অনুশীলন", show_theory.bind(false))
	button(grid, "Timed theory exam\nসময় ধরে পরীক্ষা", show_theory.bind(true))
	button(grid, "Progress\nঅগ্রগতি", show_history)
	button(grid, "How to play\nকীভাবে খেলবেন", show_help)
	button(grid, "Settings\nসেটিংস", show_settings)
	_set_screen(root)

func start_drive(mode: String) -> void:
	var d: Node3D = Drive.new()
	d.mode = mode
	d.ui_theme = theme_res
	d.settings = settings
	d.finished.connect(show_drive_results)
	d.points_changed.connect(func(points):
		settings.points = points
		save_settings())
	_set_screen(d)

func show_theory(exam: bool) -> void:
	var t = Theory.new()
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
	label(box, "Hold the phone like a steering wheel and tilt it to steer. Tap CENTRE to set the straight-ahead position, or WHEEL to use the on-screen wheel instead. Fasten the BELT first. Gears are on the left, pedals on the right. You start with 100 points and lose 1 for each mistake; at 0 the game is over. Hold BRAKE, tap D, release the handbrake (P) H, then press GAS. The phone vibrates if you leave your lane or the road. END finishes the session.")
	label(box, "ফোনটা স্টিয়ারিংয়ের মতো ধরে কাত করে গাড়ি ঘোরান। CENTRE চাপলে বর্তমান অবস্থান সোজা ধরা হবে। WHEEL চাপলে স্ক্রিনের স্টিয়ারিং পাবেন। আগে BELT চেপে সিট বেল্ট বাঁধুন। গিয়ার বামে, প্যাডেল ডানে। ১০০ পয়েন্ট দিয়ে শুরু, প্রতি ভুলে ১ কাটা যায়, শূন্য হলে খেলা শেষ। BRAKE চেপে ধরে D দিন, হ্যান্ডব্রেক (P) H ছাড়ুন, তারপর GAS চাপুন। লেন বা রাস্তা ছাড়লে ফোন কাঁপবে। END চাপলে সেশন শেষ।")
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
	for m in ["beginner", "city", "night", "parking", "motorway"]:
		start_drive(m)
		for i in 120:
			await get_tree().physics_frame
		failed = not screen.self_test() or failed
	for exam in [false, true]:
		show_theory(exam)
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
