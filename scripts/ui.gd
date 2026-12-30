extends RefCounted

# Shared look for every screen.
const ACCENT := Color("#19d3ff")
const HOT := Color("#ff7a18")
const PANEL := Color(0.05, 0.09, 0.17, 0.92)

static func box(color: Color, border: Color, skew := 0.0, radius := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = border
	s.set_border_width_all(2)
	s.border_width_bottom = 5
	s.set_corner_radius_all(radius)
	s.skew = Vector2(skew, 0)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 8
	s.shadow_offset = Vector2(0, 4)
	s.set_content_margin_all(10)
	return s

static func apply(theme: Theme) -> void:
	theme.set_stylebox("normal", "Button", box(Color("#132441"), Color("#2b4c80"), 0.12))
	theme.set_stylebox("hover", "Button", box(Color("#19315a"), ACCENT, 0.12))
	theme.set_stylebox("pressed", "Button", box(Color("#0e7fb0"), Color.WHITE, 0.12))
	theme.set_stylebox("disabled", "Button", box(Color("#101a2e"), Color("#223355"), 0.12))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
