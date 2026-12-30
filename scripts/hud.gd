extends Control

# All driving controls are drawn here so several fingers can be used at once.
var drive
var touches := {}
var wheel_angle := 0.0
var last_touch_angle := 0.0
var neutral := 0.0
var message := ""
var message_time := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func flash(text: String) -> void:
	message = text
	message_time = 5.0

static func roll_of(g: Vector3) -> float:
	return atan2(g.x, Vector2(g.y, g.z).length())

# Phone tilt (gravity in screen coordinates) to a steering value from -1 (left) to 1 (right).
static func tilt_steer(g: Vector3, neutral: float, invert: bool, sensitivity := 4.0) -> float:
	var angle := roll_of(g) - neutral
	var full := deg_to_rad(lerpf(80.0, 28.0, clampf((sensitivity - 1.0) / 9.0, 0.0, 1.0)))
	var amount := clampf((absf(angle) - deg_to_rad(3.0)) / full, 0.0, 1.0)
	return pow(amount, 1.35) * signf(angle) * (-1.0 if invert else 1.0)

func gravity() -> Vector3:
	var g := Input.get_gravity()
	return g if g.length() > 1.0 else Input.get_accelerometer()

func tilting() -> bool:
	return drive.settings.get("tilt", true) and gravity().length() > 1.0

func wheel_center() -> Vector2:
	return Vector2(285, size.y - 160)

func buttons() -> Dictionary:
	var w := size.x
	var h := size.y
	var b := {
		"accel": Rect2(w - 130, h - 300, 114, 284),
		"brake": Rect2(w - 290, h - 250, 144, 234),
		"handbrake": Rect2(w - 405, h - 100, 100, 84),
		"left": Rect2(440, h - 100, 90, 84),
		"hazard": Rect2(540, h - 100, 90, 84),
		"right": Rect2(640, h - 100, 90, 84),
		"pause": Rect2(w - 106, 16, 90, 64),
		"camera": Rect2(w - 206, 16, 90, 64),
		"lights": Rect2(w - 306, 16, 90, 64),
		"horn": Rect2(w - 406, 16, 90, 64),
		"engine": Rect2(w - 506, 16, 90, 64),
		"belt": Rect2(750, h - 100, 90, 84),
		"steering": Rect2(w - 636, 16, 120, 64),
	}
	if tilting():
		b["centre"] = Rect2(w - 766, 16, 120, 64)
	var i := 0
	for g in ["P", "R", "N", "D"]:
		b[g] = Rect2(16, h - 336 + i * 80, 110, 74)
		i += 1
	return b

func pause_buttons() -> Dictionary:
	var c := size / 2
	var b := {}
	var i := 0
	for key in ["resume", "restart", "less", "finish", "quit"]:
		b[key] = Rect2(c.x - 200, c.y - 210 + i * 88, 400, 72)
		i += 1
	b["less"] = Rect2(c.x - 200, c.y - 34, 196, 72)
	b["more"] = Rect2(c.x + 4, c.y - 34, 196, 72)
	b["finish"] = Rect2(c.x - 200, c.y + 54, 400, 72)
	b["quit"] = Rect2(c.x - 200, c.y + 142, 400, 72)
	return b

func _input(event: InputEvent) -> void:
	if drive.paused:
		if event is InputEventScreenTouch and event.pressed:
			var p := pause_buttons()
			for key in p:
				if p[key].has_point(event.position):
					_press(key)
					return
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			var b := buttons()
			for key in b:
				if b[key].grow(4).has_point(event.position):
					touches[event.index] = key
					_press(key)
					return
			if not tilting() and event.position.distance_to(wheel_center()) < 175:
				touches[event.index] = "wheel"
				last_touch_angle = (event.position - wheel_center()).angle()
		else:
			touches.erase(event.index)
	elif event is InputEventScreenDrag and touches.get(event.index, "") == "wheel":
		var a: float = (event.position - wheel_center()).angle()
		wheel_angle = clampf(wheel_angle + wrapf(a - last_touch_angle, -PI, PI), -2.4, 2.4)
		last_touch_angle = a

func _press(key: String) -> void:
	match key:
		"P", "R", "N", "D": drive.set_gear(key)
		"left": drive.set_indicator(-1)
		"right": drive.set_indicator(1)
		"hazard", "lights", "engine", "camera", "handbrake", "belt": drive.toggle(key)
		"horn": drive.horn()
		"pause":
			drive.paused = true
			touches.clear()
			drive.sounds.play("click")
		"resume": drive.paused = false
		"restart": drive.restart_requested.emit.call_deferred()
		"finish": drive.finish.call_deferred()
		"quit": drive.quit_requested.emit.call_deferred()
		"less": drive.settings["sensitivity"] = maxf(1.0, drive.settings.get("sensitivity", 4.0) - 1.0)
		"more": drive.settings["sensitivity"] = minf(10.0, drive.settings.get("sensitivity", 4.0) + 1.0)
		"steering": drive.settings["tilt"] = not drive.settings.get("tilt", true)
		"centre":
			neutral = roll_of(gravity())
			flash("Steering centred.\nস্টিয়ারিং মাঝখানে সেট হয়েছে।")

func _process(delta: float) -> void:
	var held := touches.values()
	if tilting():
		var target := tilt_steer(gravity(), neutral, drive.settings.get("invert", false), drive.settings.get("sensitivity", 4.0))
		wheel_angle = lerpf(wheel_angle, target * 2.4, minf(1.0, delta * 6.0))
	elif not "wheel" in held:
		wheel_angle = move_toward(wheel_angle, 0.0, delta * 5.0)
	drive.steer_input = wheel_angle / 2.4
	drive.throttle = move_toward(drive.throttle, 1.0 if "accel" in held else 0.0, delta * 2.5)
	drive.brake = move_toward(drive.brake, 1.0 if "brake" in held else 0.0, delta * 5.0)
	message_time -= delta
	queue_redraw()

func _text(pos: Vector2, text: String, font_size := 22, color := Color.WHITE, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(get_theme_default_font(), pos, text, align, width, font_size, color)

var styles := {}

func _button(rect: Rect2, text: String, color: Color, font_size := 24) -> void:
	var key := color.to_html()
	if not styles.has(key):
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.border_color = Color(color.lightened(0.55), 0.95)
		style.set_border_width_all(2)
		style.border_width_bottom = 5
		style.set_corner_radius_all(16)
		style.shadow_color = Color(0, 0, 0, 0.35)
		style.shadow_size = 6
		styles[key] = style
	draw_style_box(styles[key], rect)
	draw_rect(Rect2(rect.position + Vector2(10, 5), Vector2(rect.size.x - 20, minf(14.0, rect.size.y * 0.18))), Color(1, 1, 1, 0.09))
	_text(Vector2(rect.position.x, rect.get_center().y + font_size * 0.35), text, font_size, Color.WHITE, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)

func _draw() -> void:
	var off := Color(0.04, 0.08, 0.16, 0.72)
	var b := buttons()
	var blink: bool = fmod(drive.clock, 0.8) < 0.4
	_button(b.accel, "GAS", Color(0.05, 0.65, 0.35, 0.55 + 0.4 * drive.throttle), 30)
	for k in 5:
		draw_rect(Rect2(b.accel.position + Vector2(28, 40 + k * 34), Vector2(b.accel.size.x - 56, 8)), Color(1, 1, 1, 0.25))
	_button(b.brake, "BRAKE", Color(0.85, 0.12, 0.16, 0.55 + 0.4 * drive.brake), 30)
	for k in 3:
		draw_rect(Rect2(b.brake.position + Vector2(30, 40 + k * 24), Vector2(b.brake.size.x - 60, 8)), Color(1, 1, 1, 0.25))
	for g in ["P", "R", "N", "D"]:
		_button(b[g], g, Color(0.9, 0.6, 0.0, 0.9) if drive.gear == g else off, 34)
	_button(b.handbrake, "(P) H", Color(0.8, 0.1, 0.1, 0.85) if drive.handbrake else off)
	_button(b.left, "◀", Color(0.1, 0.7, 0.2, 0.9) if blink and (drive.indicator == -1 or drive.hazard) else off, 36)
	_button(b.right, "▶", Color(0.1, 0.7, 0.2, 0.9) if blink and (drive.indicator == 1 or drive.hazard) else off, 36)
	_button(b.belt, "BELT", Color(0.1, 0.6, 0.25, 0.9) if drive.belt else Color(0.8, 0.45, 0.0, 0.9))
	_button(b.hazard, "▲!", Color(0.8, 0.1, 0.1, 0.9) if drive.hazard else off, 30)
	_button(b.lights, "LIGHT", Color(0.1, 0.35, 0.8, 0.9) if drive.lights else off)
	_button(b.horn, "HORN", off)
	_button(b.engine, "ON" if drive.engine else "OFF", off if drive.engine else Color(0.8, 0.1, 0.1, 0.85))
	_button(b.camera, "CAM", off)
	_button(b.pause, "II", Color(0.95, 0.45, 0.05, 0.9), 30)

	_button(b.steering, "TILT" if tilting() else "WHEEL", Color(0.1, 0.35, 0.8, 0.9))
	if b.has("centre"):
		_button(b.centre, "CENTRE", off)

	var c := wheel_center()
	var radius := 70.0 if tilting() else 130.0
	var rim := Color(0.08, 0.08, 0.1, 0.9)
	draw_arc(c, radius, 0, TAU, 64, rim, radius * 0.26, true)
	for k in [0.0, PI / 2, PI]:
		draw_line(c, c + Vector2.from_angle(wheel_angle + k) * radius * 0.92, rim, radius * 0.17)
	draw_circle(c, radius * 0.26, Color("#333a45"))
	draw_circle(c + Vector2.from_angle(wheel_angle - PI / 2) * radius, radius * 0.09, Color("#ffd166"))

	var panel: StyleBoxFlat = styles.get("panel")
	if panel == null:
		panel = StyleBoxFlat.new()
		panel.bg_color = off
		panel.border_color = Color("#19d3ff")
		panel.border_width_left = 4
		panel.set_corner_radius_all(18)
		styles["panel"] = panel
	draw_style_box(panel, Rect2(16, 16, 330, 170))
	var kmh: float = absf(drive.speed) * 3.6
	var limit: int = drive.speed_limit()
	var gauge := Vector2(90, 80)
	draw_arc(gauge, 52, PI * 0.75, PI * 2.25, 48, Color(1, 1, 1, 0.15), 9, true)
	var sweep := PI * 1.5 * clampf(kmh / 160.0, 0.0, 1.0)
	if sweep > 0.02:
		draw_arc(gauge, 52, PI * 0.75, PI * 0.75 + sweep, 48, Color("#ff3b3b") if kmh > limit + 3 else Color("#19d3ff"), 9, true)
	_text(Vector2(30, 94), "%d" % roundi(kmh), 40, Color.WHITE, 120, HORIZONTAL_ALIGNMENT_CENTER)
	_text(Vector2(30, 118), "km/h", 17, Color("#8ba0bf"), 120, HORIZONTAL_ALIGNMENT_CENTER)
	draw_circle(Vector2(202, 72), 36, Color("#d62828"))
	draw_circle(Vector2(202, 72), 28, Color.WHITE)
	_text(Vector2(162, 82), str(limit), 27, Color.BLACK, 80, HORIZONTAL_ALIGNMENT_CENTER)
	_text(Vector2(272, 90), drive.gear, 56, Color("#ffb020"))
	_text(Vector2(30, 148), "Points %d    %.2f km" % [drive.score, drive.distance / 1000.0], 22, Color("#5ff2a8"))
	_text(Vector2(30, 176), "Fuel %d%%  Engine %s  Light %s" % [int(drive.fuel), "ON" if drive.engine else "OFF", "ON" if drive.lights else "OFF"], 18)

	if message_time > 0:
		var x := 362.0
		var width := maxf(300.0, size.x - x - 20)
		var font := get_theme_default_font()
		var area := font.get_multiline_string_size(message, HORIZONTAL_ALIGNMENT_CENTER, width - 20, 22)
		draw_rect(Rect2(x, 92, width, area.y + 20), Color(0.45, 0.05, 0.05, 0.85) if message.begins_with("-") else Color(0.05, 0.2, 0.35, 0.85))
		draw_multiline_string(font, Vector2(x + 10, 92 + 10 + font.get_ascent(22)), message, HORIZONTAL_ALIGNMENT_CENTER, width - 20, 22)

	if drive.paused:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.03, 0.08, 0.82))
		_text(Vector2(0, size.y / 2 - 250), "PAUSED", 48, Color("#19d3ff"), size.x, HORIZONTAL_ALIGNMENT_CENTER)
		var p := pause_buttons()
		_button(p.resume, "RESUME", Color(0.05, 0.6, 0.4, 0.95), 28)
		_button(p.restart, "RESTART", Color(0.08, 0.25, 0.5, 0.95), 28)
		_button(p.less, "TILT  -", Color(0.08, 0.25, 0.5, 0.95))
		_button(p.more, "TILT  +  (%d)" % int(drive.settings.get("sensitivity", 4.0)), Color(0.08, 0.25, 0.5, 0.95))
		_button(p.finish, "FINISH DRIVE", Color(0.85, 0.4, 0.05, 0.95), 28)
		_button(p.quit, "MAIN MENU", Color(0.55, 0.1, 0.12, 0.95), 28)
