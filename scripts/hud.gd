extends Control

# All driving controls are drawn here so several fingers can be used at once.
var drive
var touches := {}
var wheel_angle := 0.0
var last_touch_angle := 0.0
var message := ""
var message_time := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func flash(text: String) -> void:
	message = text
	message_time = 5.0

func wheel_center() -> Vector2:
	return Vector2(170, size.y - 170)

func buttons() -> Dictionary:
	var w := size.x
	var h := size.y
	var b := {
		"accel": Rect2(w - 130, h - 290, 110, 270),
		"brake": Rect2(w - 265, h - 220, 120, 200),
		"handbrake": Rect2(w - 465, h - 100, 90, 80),
		"left": Rect2(350, h - 100, 90, 80),
		"hazard": Rect2(450, h - 100, 90, 80),
		"right": Rect2(550, h - 100, 90, 80),
		"end": Rect2(w - 110, 16, 90, 64),
		"camera": Rect2(w - 210, 16, 90, 64),
		"lights": Rect2(w - 310, 16, 90, 64),
		"horn": Rect2(w - 410, 16, 90, 64),
		"engine": Rect2(w - 510, 16, 90, 64),
	}
	var i := 0
	for g in ["P", "R", "N", "D"]:
		b[g] = Rect2(w - 360, h - 335 + i * 80, 80, 72)
		i += 1
	return b

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.distance_to(wheel_center()) < 190:
				touches[event.index] = "wheel"
				last_touch_angle = (event.position - wheel_center()).angle()
				return
			var b := buttons()
			for key in b:
				if b[key].grow(4).has_point(event.position):
					touches[event.index] = key
					_press(key)
					return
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
		"hazard", "lights", "engine", "camera", "handbrake": drive.toggle(key)
		"horn": drive.horn_player.play()
		"end": drive.finish.call_deferred()

func _process(delta: float) -> void:
	var held := touches.values()
	if not "wheel" in held:
		wheel_angle = move_toward(wheel_angle, 0.0, delta * 5.0)
	drive.steer_input = wheel_angle / 2.4
	drive.throttle = move_toward(drive.throttle, 1.0 if "accel" in held else 0.0, delta * 2.5)
	drive.brake = move_toward(drive.brake, 1.0 if "brake" in held else 0.0, delta * 5.0)
	message_time -= delta
	queue_redraw()

func _text(pos: Vector2, text: String, font_size := 22, color := Color.WHITE, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(get_theme_default_font(), pos, text, align, width, font_size, color)

func _button(rect: Rect2, text: String, color: Color, font_size := 24) -> void:
	draw_rect(rect, color)
	draw_rect(rect, Color(1, 1, 1, 0.6), false, 2.0)
	_text(Vector2(rect.position.x, rect.get_center().y + font_size * 0.35), text, font_size, Color.WHITE, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)

func _draw() -> void:
	var off := Color(0.05, 0.08, 0.12, 0.65)
	var b := buttons()
	var blink: bool = fmod(drive.clock, 0.8) < 0.4
	_button(b.accel, "GAS", Color(0.1, 0.6, 0.25, 0.75))
	_button(b.brake, "TRAVÃO", Color(0.75, 0.15, 0.15, 0.75))
	for g in ["P", "R", "N", "D"]:
		_button(b[g], g, Color(0.9, 0.6, 0.0, 0.9) if drive.gear == g else off, 34)
	_button(b.handbrake, "(P) H", Color(0.8, 0.1, 0.1, 0.85) if drive.handbrake else off)
	_button(b.left, "◀", Color(0.1, 0.7, 0.2, 0.9) if blink and (drive.indicator == -1 or drive.hazard) else off, 36)
	_button(b.right, "▶", Color(0.1, 0.7, 0.2, 0.9) if blink and (drive.indicator == 1 or drive.hazard) else off, 36)
	_button(b.hazard, "▲!", Color(0.8, 0.1, 0.1, 0.9) if drive.hazard else off, 30)
	_button(b.lights, "LUZ", Color(0.1, 0.35, 0.8, 0.9) if drive.lights else off)
	_button(b.horn, "BUZ", off)
	_button(b.engine, "ON" if drive.engine else "OFF", off if drive.engine else Color(0.8, 0.1, 0.1, 0.85))
	_button(b.camera, "CAM", off)
	_button(b.end, "FIM", Color(0.6, 0.1, 0.1, 0.85))

	var c := wheel_center()
	draw_arc(c, 130, 0, TAU, 64, Color(0.08, 0.08, 0.1, 0.9), 34, true)
	for k in [0.0, PI / 2, PI]:
		draw_line(c, c + Vector2.from_angle(wheel_angle + k) * 120, Color(0.08, 0.08, 0.1, 0.9), 22)
	draw_circle(c, 34, Color("#333a45"))
	draw_circle(c + Vector2.from_angle(wheel_angle - PI / 2) * 130, 10, Color("#ffd166"))

	draw_rect(Rect2(16, 16, 330, 170), off)
	_text(Vector2(30, 82), "%d" % roundi(absf(drive.speed) * 3.6), 64)
	_text(Vector2(34, 110), "km/h", 20)
	draw_circle(Vector2(210, 66), 40, Color("#d62828"))
	draw_circle(Vector2(210, 66), 31, Color.WHITE)
	_text(Vector2(170, 77), str(drive.speed_limit()), 30, Color.BLACK, 80, HORIZONTAL_ALIGNMENT_CENTER)
	_text(Vector2(275, 82), drive.gear, 56, Color("#ffd166"))
	_text(Vector2(30, 142), "Pontos %d    %.2f km" % [drive.score, drive.distance / 1000.0], 22)
	_text(Vector2(30, 172), "Comb. %d%%   Motor %s   Luz %s" % [int(drive.fuel), "ON" if drive.engine else "OFF", "ON" if drive.lights else "OFF"], 19)

	if message_time > 0:
		var x := 362.0
		var width := maxf(300.0, size.x - x - 20)
		var font := get_theme_default_font()
		var area := font.get_multiline_string_size(message, HORIZONTAL_ALIGNMENT_CENTER, width - 20, 22)
		draw_rect(Rect2(x, 92, width, area.y + 20), Color(0.45, 0.05, 0.05, 0.85) if message.begins_with("-") else Color(0.05, 0.2, 0.35, 0.85))
		draw_multiline_string(font, Vector2(x + 10, 92 + 10 + font.get_ascent(22)), message, HORIZONTAL_ALIGNMENT_CENTER, width - 20, 22)
