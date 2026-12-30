extends Node

const Drive = preload("res://scripts/drive.gd")
const Theory = preload("res://scripts/theory.gd")
const SAVE := "user://history.json"

var screen: Node = null
var theme_res: Theme

func _ready() -> void:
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
	b.custom_minimum_size = Vector2(0, 68)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.pressed.connect(action)
	box.add_child(b)
	return b

func show_menu() -> void:
	var p := page("Portugal Driving Master")
	var root: Control = p[0]
	var box: VBoxContainer = p[1]
	root.name = "Menu"
	label(box, "Conteúdo educativo, não oficial (não é do IMT). / Unofficial practice. / অনানুষ্ঠানিক অনুশীলন।", 20, Color("#9fb3c8"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(grid)
	button(grid, "Condução: Principiante (sem trânsito)", start_drive.bind("beginner"))
	button(grid, "Condução: Intermédio (cidade)", start_drive.bind("city"))
	button(grid, "Condução: Avançado (noite)", start_drive.bind("night"))
	button(grid, "Desafio de estacionamento", start_drive.bind("parking"))
	button(grid, "Código: praticar / Practice", show_theory.bind(false))
	button(grid, "Código: exame cronometrado", show_theory.bind(true))
	button(grid, "Histórico / Progress", show_history)
	button(grid, "Como jogar / How to play", show_help)
	_set_screen(root)

func start_drive(mode: String) -> void:
	var d: Node3D = Drive.new()
	d.mode = mode
	d.ui_theme = theme_res
	d.finished.connect(show_drive_results)
	_set_screen(d)

func show_theory(exam: bool) -> void:
	var t = Theory.new()
	t.app = self
	t.exam = exam
	_set_screen(t)

func show_drive_results(score: int, log: Array, distance: float) -> void:
	add_history("Condução", "%d/100, %d m, %d erros" % [score, int(distance), log.filter(func(e): return e.points < 0).size()])
	var p := page("Resultado / Result: %d/100" % score)
	var box: VBoxContainer = p[1]
	label(box, "Aprovado no treino / Passed practice" if score >= 70 else "Precisa de melhorar / Needs improvement", 30)
	button(box, "Menu", show_menu)
	if log.is_empty():
		label(box, "Sem infrações. / No violations. / কোনো ভুল হয়নি।")
	for e in log:
		label(box, "%+d  %s\n%s\n%s" % [e.points, e.pt, e.en, e.bn], 22)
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
	var p := page("Histórico / Progress / অগ্রগতি")
	var box: VBoxContainer = p[1]
	button(box, "Menu", show_menu)
	var h := load_history()
	if h.is_empty():
		label(box, "Ainda sem sessões. / No sessions yet.")
	for e in h:
		label(box, "%s  |  %s  |  %s" % [e.date, e.kind, e.result], 22)
	_set_screen(p[0])

func show_help() -> void:
	var p := page("Como jogar / How to play / কীভাবে খেলবেন")
	var box: VBoxContainer = p[1]
	button(box, "Menu", show_menu)
	label(box, "EN: Turn the wheel with your left thumb. Choose D, release the handbrake (H), then press the green pedal. Red pedal brakes. Change P/R/D only when stopped with the brake held. FIM ends the session.")
	label(box, "বাংলা: বাম হাতে স্টিয়ারিং ঘোরান। D গিয়ার দিন, হ্যান্ডব্রেক (H) ছাড়ুন, তারপর সবুজ প্যাডেল চাপুন। লাল প্যাডেল ব্রেক। P/R/D বদলাতে গাড়ি থামিয়ে ব্রেক চেপে রাখুন। FIM চাপলে সেশন শেষ হয়।")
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
	for m in ["beginner", "city", "night", "parking"]:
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
	print("SMOKE FAILED" if failed else "SMOKE PASSED")
	get_tree().quit(1 if failed else 0)
