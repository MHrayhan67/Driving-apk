extends RefCounted

# Shared look for every screen.
const ACCENT := Color("#19d3ff")
const HOT := Color("#ff7a18")

# Outline of a rounded rectangle, clockwise from the top left corner.
static func rounded(rect: Rect2, radius: float) -> PackedVector2Array:
	var r := minf(radius, minf(rect.size.x, rect.size.y) / 2.0 - 1.0)
	var points := PackedVector2Array()
	var corners := [rect.position + Vector2(r, r), Vector2(rect.end.x - r, rect.position.y + r), rect.end - Vector2(r, r), Vector2(rect.position.x + r, rect.end.y - r)]
	for i in 4:
		for k in 7:
			points.append(corners[i] + Vector2.from_angle(PI + i * PI / 2 + k * PI / 12) * r)
	return points

static func _gradient(item: CanvasItem, rect: Rect2, radius: float, top: Color, bottom: Color) -> void:
	var points := rounded(rect, radius)
	var colors := PackedColorArray()
	for p in points:
		colors.append(top.lerp(bottom, clampf((p.y - rect.position.y) / rect.size.y, 0.0, 1.0)))
	item.draw_polygon(points, colors)

# A glossy button body: shadow, metal rim, colour gradient and a highlight.
static func paint(item: CanvasItem, rect: Rect2, color: Color, down: bool) -> void:
	if rect.size.x < 8 or rect.size.y < 8:
		return
	var a := color.a
	_gradient(item, Rect2(rect.position + Vector2(0, 6), rect.size), 18, Color(0, 0, 0, 0.35), Color(0, 0, 0, 0.15))
	_gradient(item, rect, 18, Color(color.lightened(0.75), 0.95), Color(color.lightened(0.15), 0.85))
	var inner := rect.grow(-2.0)
	var top := color.lightened(0.22)
	var bottom := color.darkened(0.45)
	if down:
		top = color.darkened(0.25)
		bottom = color.lightened(0.15)
	_gradient(item, inner, 16, Color(top, a), Color(bottom, a))
	_gradient(item, Rect2(inner.position + Vector2(5, 3), Vector2(inner.size.x - 10, inner.size.y * 0.42)), 13, Color(1, 1, 1, 0.22), Color(1, 1, 1, 0.03))

# Gives a Button the premium body and a press animation.
static func dress(b: Button, color: Color, shine := false) -> void:
	for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	b.add_theme_constant_override("outline_size", 5)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.85))
	var skin := Gloss.new()
	skin.color = color
	skin.shine = shine
	b.add_child(skin)
	b.move_child(skin, 0)
	b.draw.connect(skin.queue_redraw)
	b.button_down.connect(func():
		b.pivot_offset = b.size / 2
		b.create_tween().tween_property(b, "scale", Vector2(0.96, 0.96), 0.07))
	b.button_up.connect(func(): b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK))

class Gloss extends Control:
	var color := Color.GRAY
	var shine := false
	var t := 0.0

	func _ready() -> void:
		show_behind_parent = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		t = randf() * 4.0
		set_process(shine)

	func _process(delta: float) -> void:
		t = fmod(t + delta, 4.0)
		queue_redraw()

	func _draw() -> void:
		var b := get_parent() as Button
		var rect := Rect2(Vector2.ZERO, size)
		load("res://scripts/ui.gd").paint(self, rect, b.get_meta("tint", color), b.button_pressed or b.get_draw_mode() == BaseButton.DRAW_PRESSED)
		if shine and t < 0.8:
			var x := lerpf(10.0, size.x - 60.0, t / 0.8)
			draw_colored_polygon(PackedVector2Array([Vector2(x + 22, 4), Vector2(x + 48, 4), Vector2(x + 26, size.y - 4), Vector2(x, size.y - 4)]), Color(1, 1, 1, 0.11))

# A settings row with a sliding on/off switch.
class Switch extends Control:
	signal flipped(value: bool)
	var title := ""
	var subtitle := ""
	var on := false
	var knob := -1.0
	var from := Vector2.ZERO

	func _ready() -> void:
		custom_minimum_size = Vector2(0, 72)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_PASS
		knob = 1.0 if on else 0.0

	# a tap flips the switch; a swipe scrolls the page
	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				from = event.global_position
			elif event.global_position.distance_to(from) < 14:
				on = not on
				flipped.emit(on)

	func _process(delta: float) -> void:
		knob = move_toward(knob, 1.0 if on else 0.0, delta * 7.0)
		queue_redraw()

	func _draw() -> void:
		var font := get_theme_default_font()
		draw_string(font, Vector2(4, 30), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 130, 25)
		draw_string(font, Vector2(4, 60), subtitle, HORIZONTAL_ALIGNMENT_LEFT, size.x - 130, 19, Color("#8ba0bf"))
		var track := Rect2(size.x - 112, 14, 106, 46)
		load("res://scripts/ui.gd").paint(self, track, Color("#26324a").lerp(Color("#0fa968"), knob), true)
		var c := Vector2(track.position.x + 25 + knob * 56, track.get_center().y)
		draw_circle(c + Vector2(0, 3), 21, Color(0, 0, 0, 0.35))
		draw_circle(c, 21, Color("#c9d6e8"))
		draw_circle(c - Vector2(0, 2), 16, Color.WHITE)

static func _dot(radius: int) -> ImageTexture:
	var image := Image.create(radius * 2, radius * 2, false, Image.FORMAT_RGBA8)
	for x in radius * 2:
		for y in radius * 2:
			var d := Vector2(x - radius + 0.5, y - radius + 0.5).length()
			var c := Color.WHITE if d < radius * 0.62 else ACCENT
			image.set_pixel(x, y, Color(c, clampf(radius - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(image)

static func _bar(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(8)
	s.content_margin_top = 7
	s.content_margin_bottom = 7
	return s

static func dress_slider(slider: Slider) -> void:
	slider.add_theme_stylebox_override("slider", _bar(Color("#26324a")))
	slider.add_theme_stylebox_override("grabber_area", _bar(ACCENT.darkened(0.15)))
	slider.add_theme_stylebox_override("grabber_area_highlight", _bar(ACCENT))
	var dot := _dot(22)
	slider.add_theme_icon_override("grabber", dot)
	slider.add_theme_icon_override("grabber_highlight", dot)

static func box(color: Color, border: Color, radius := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(10)
	return s

static func panel() -> StyleBoxFlat:
	var s := box(Color(0.07, 0.12, 0.22, 0.92), Color(0.3, 0.5, 0.8, 0.5), 20)
	s.set_content_margin_all(20)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 12
	s.shadow_offset = Vector2(0, 6)
	return s

static func apply(theme: Theme) -> void:
	var scroll := _bar(Color(0.1, 0.83, 1.0, 0.45))
	theme.set_stylebox("grabber", "VScrollBar", scroll)
