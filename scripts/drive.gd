extends Node3D

signal finished(score: int, log: Array, distance: float)

const Hud = preload("res://scripts/hud.gd")
const ROADS := [-120.0, 0.0, 120.0]
const HALF := 6.0
const RING_OUT := 22.0
const RING_IN := 9.0
const JUNCTIONS := [
	[Vector2(0, 120), [Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1)]],
	[Vector2(0, -120), [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1)]],
	[Vector2(120, 0), [Vector2(0, 1), Vector2(0, -1), Vector2(-1, 0)]],
	[Vector2(-120, 0), [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0)]],
]
# [position, road axis]
const CROSSINGS := [[Vector2(60, 0), Vector2(1, 0)], [Vector2(-60, 0), Vector2(1, 0)], [Vector2(0, 60), Vector2(0, 1)], [Vector2(120, -60), Vector2(0, 1)]]
const PARKING := Rect2(6, 40, 24, 16)
const BAY := Vector2(20, 48)

var mode := "city"
var ui_theme: Theme
var hud: Control

# player state: position in the XZ plane, heading 0 = north, clockwise positive
var pos := Vector2(3, 100)
var heading := 0.0
var speed := 0.0
var steer := 0.0
var steer_input := 0.0
var throttle := 0.0
var brake := 0.0
var gear := "P"
var handbrake := true
var indicator := 0
var hazard := false
var lights := false
var engine := true
var cockpit := false
var fuel := 100.0
var distance := 0.0
var score := 100
var log_entries: Array = []
var clock := 0.0

var car: Node3D
var car_roof: Array = []
var camera: Camera3D
var lamps: Array = []
var blinkers: Array = []
var buildings: Array = []
var ai: Array = []
var peds: Array = []
var light_mats: Array = []
var cooldown := {}
var junction_state := {}
var ring_signalled := false
var speeding_time := 0.0
var wrong_time := 0.0
var off_road := false
var speeding := false
var parked := false
var dark_time := 0.0
var horn_player: AudioStreamPlayer

func _ready() -> void:
	_build_world()
	_build_car()
	_build_traffic()
	_build_horn()
	if mode == "parking":
		pos = Vector2(3, 70)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.drive = self
	hud.theme = ui_theme
	layer.add_child(hud)
	_update_camera(1.0)

# ---------- world ----------
func _mat(color: Color, glow := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	if glow:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 1.5
	return m

func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)
	return mi

func _cyl(parent: Node3D, radius: float, height: float, at: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 40 if radius > 2 else 12
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)
	return mi

func _text(text: String, at: Vector3, size: int, color: Color, yaw: float) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.01
	l.modulate = color
	l.outline_size = 0
	l.position = at
	l.rotation.y = yaw
	l.double_sided = false
	add_child(l)

# Speed-limit sign facing drivers who travel in direction d.
func _sign(at: Vector2, d: Vector2, limit: int) -> void:
	var yaw := atan2(-d.x, -d.y)
	var base := Vector3(at.x, 0, at.y)
	_cyl(self, 0.08, 2.4, base + Vector3(0, 1.2, 0), _mat(Color(0.5, 0.5, 0.5)))
	var face := Node3D.new()
	face.position = base + Vector3(0, 2.8, 0)
	face.rotation.y = yaw
	add_child(face)
	var red := _cyl(face, 0.8, 0.08, Vector3.ZERO, _mat(Color("#d62828")))
	red.rotation.x = PI / 2
	var white := _cyl(face, 0.62, 0.1, Vector3.ZERO, _mat(Color.WHITE))
	white.rotation.x = PI / 2
	_text(str(limit), base + Vector3(-d.x * 0.1, 2.8, -d.y * 0.1), 72, Color.BLACK, yaw)

func _build_world() -> void:
	var night := mode == "night"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#070b18") if night else Color("#8ecae6")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.4, 0.6) if night else Color(0.8, 0.82, 0.85)
	env.ambient_light_energy = 0.25 if night else 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	sun.light_energy = 0.08 if night else 0.9
	add_child(sun)

	_box(self, Vector3(320, 0.2, 320), Vector3(0, -0.2, 0), _mat(Color("#5a8f3c")))
	var asphalt := _mat(Color("#3a3d42"))
	var paint := _mat(Color("#e8e8e8"))
	var kerb := _mat(Color("#b9b4aa"))
	for i in 3:
		var c: float = ROADS[i]
		_box(self, Vector3(252, 0.1, 12), Vector3(0, -0.06 + i * 0.001, c), asphalt)
		_box(self, Vector3(12, 0.1, 252), Vector3(c, -0.058 + i * 0.001, 0), asphalt)
		for k in range(-118, 119, 6):
			if _junction_distance(Vector2(k, c)) > 11.0:
				_box(self, Vector3(3, 0.02, 0.15), Vector3(k, 0.01, c), paint)
			if _junction_distance(Vector2(c, k)) > 11.0:
				_box(self, Vector3(0.15, 0.02, 3), Vector3(c, 0.01, k), paint)
	_cyl(self, RING_OUT, 0.1, Vector3(0, -0.045, 0), asphalt)
	_cyl(self, RING_IN, 0.35, Vector3(0, 0.1, 0), kerb)
	_cyl(self, RING_IN - 0.6, 0.5, Vector3(0, 0.15, 0), _mat(Color("#3f7d2c")))
	for a in 4:
		var dir := Vector2.from_angle(a * PI / 2)
		var p := dir * 25.0
		for k in range(-5, 5, 2):
			var off := Vector2(-dir.y, dir.x) * (k + 0.5)
			if (dir.x * off.y - dir.y * off.x) != 0.0:
				_box(self, Vector3(0.9, 0.02, 0.5) if dir.x == 0 else Vector3(0.5, 0.02, 0.9), Vector3(p.x + off.x, 0.012, p.y + off.y), paint)

	for j in JUNCTIONS:
		var center: Vector2 = j[0]
		for arm in j[1]:
			var side := Vector2(-arm.y, arm.x)
			# stop line on the incoming (right-hand) lane
			var d: Vector2 = -arm
			var right := Vector2(-d.y, d.x)
			var sl: Vector2 = center + arm * 12.0 + right * 3.0
			_box(self, Vector3(0.4, 0.02, 6) if arm.x != 0 else Vector3(6, 0.02, 0.4), Vector3(sl.x, 0.015, sl.y), paint)
			for k in range(-5, 6, 2):
				var z: Vector2 = center + arm * 9.0 + side * k
				_box(self, Vector3(2.5, 0.02, 0.9) if arm.x != 0 else Vector3(0.9, 0.02, 2.5), Vector3(z.x, 0.012, z.y), paint)
			var tl: Vector2 = center + arm * 12.0 + right * 7.0
			_cyl(self, 0.12, 4.0, Vector3(tl.x, 2, tl.y), _mat(Color(0.2, 0.2, 0.2)))
			_box(self, Vector3(0.7, 1.8, 0.7), Vector3(tl.x, 4.4, tl.y), _mat(Color(0.08, 0.08, 0.08)))
			var mats: Array = []
			for k in 3:
				var m := _mat(Color(0.2, 0.2, 0.2), true)
				_box(self, Vector3(0.82, 0.4, 0.4) if arm.x != 0 else Vector3(0.4, 0.4, 0.82), Vector3(tl.x, 5.0 - k * 0.55, tl.y), m)
				mats.append(m)
			light_mats.append([mats, "x" if arm.x != 0 else "z"])

	for cr in CROSSINGS:
		var p: Vector2 = cr[0]
		var axis: Vector2 = cr[1]
		for k in range(-5, 6, 2):
			_box(self, Vector3(3, 0.02, 0.9) if axis.x != 0 else Vector3(0.9, 0.02, 3), Vector3(p.x + axis.y * k, 0.012, p.y + axis.x * k), paint)

	_sign(Vector2(7.5, 92), Vector2(0, -1), 30)
	_sign(Vector2(-7.5, 30), Vector2(0, 1), 30)
	_sign(Vector2(-7.5, -35), Vector2(0, 1), 50)
	_sign(Vector2(7.5, -35), Vector2(0, -1), 50)
	_sign(Vector2(30, 7.5), Vector2(1, 0), 50)
	_sign(Vector2(-30, -7.5), Vector2(-1, 0), 50)
	_sign(Vector2(-90, -112.5), Vector2(1, 0), 90)
	_sign(Vector2(90, -127.5), Vector2(-1, 0), 90)
	for x in [-112.5, 127.5]:
		_sign(Vector2(x, -90), Vector2(0, -1), 50)
		_sign(Vector2(x, 90), Vector2(0, -1), 50)
	_sign(Vector2(-90, 127.5), Vector2(1, 0), 50)
	_sign(Vector2(90, 112.5), Vector2(-1, 0), 50)

	var colors := [Color("#e9c46a"), Color("#f4a261"), Color("#f1faee"), Color("#a8dadc"), Color("#e76f51")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for x in [-85.0, -40.0, 40.0, 85.0]:
		for z in [-85.0, -40.0, 40.0, 85.0]:
			var h := rng.randf_range(7, 16)
			_box(self, Vector3(20, h, 20), Vector3(x, h / 2, z), _mat(colors[rng.randi() % colors.size()]))
			_box(self, Vector3(21, 1.2, 21), Vector3(x, h + 0.6, z), _mat(Color("#a44a3f")))
			for floor_y in range(2, int(h) - 1, 3):
				_box(self, Vector3(20.1, 1.2, 14), Vector3(x, floor_y, z), _mat(Color("#ffe8a3") if night else Color("#457b9d"), night))
			buildings.append(Rect2(x - 10, z - 10, 20, 20))
	for k in range(-100, 101, 25):
		for off in [-133.0, 133.0]:
			for at in [Vector2(k, off), Vector2(off, k)]:
				_cyl(self, 0.3, 2.5, Vector3(at.x, 1.2, at.y), _mat(Color("#6b4226")))
				_cyl(self, 1.6, 2.6, Vector3(at.x, 3.6, at.y), _mat(Color("#2d6a2e")))

	_box(self, Vector3(PARKING.size.x, 0.1, PARKING.size.y), Vector3(PARKING.get_center().x, -0.04, PARKING.get_center().y), asphalt)
	var yellow := _mat(Color("#ffd000"), true)
	for dz in [-2.2, 2.2]:
		_box(self, Vector3(6, 0.02, 0.15), Vector3(BAY.x, 0.03, BAY.y + dz), yellow)
	_box(self, Vector3(0.15, 0.02, 4.4), Vector3(BAY.x + 3, 0.03, BAY.y), yellow)
	_text("P", Vector3(8, 2.5, 39), 200, Color("#1d4ed8"), 0)
	for dz in [-4.0, 4.0]:
		var other := _make_car(Color("#6c757d"))
		other.position = Vector3(BAY.x, 0, BAY.y + dz)
		other.rotation.y = -PI / 2
		buildings.append(Rect2(BAY.x - 2.1, BAY.y + dz - 0.9, 4.2, 1.8))

func _make_car(color: Color) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var paint := _mat(color)
	paint.roughness = 0.3
	paint.metallic = 0.3
	var dark := _mat(Color(0.05, 0.05, 0.06))
	_box(n, Vector3(1.8, 0.6, 4.2), Vector3(0, 0.65, 0), paint)
	var cabin := _box(n, Vector3(1.66, 0.55, 2.1), Vector3(0, 1.22, 0.25), _mat(Color("#27445c")))
	var roof := _box(n, Vector3(1.7, 0.1, 1.7), Vector3(0, 1.54, 0.35), paint)
	n.set_meta("roof", [cabin, roof])
	for x in [-0.88, 0.88]:
		for z in [-1.35, 1.35]:
			var w := _cyl(n, 0.36, 0.28, Vector3(x, 0.36, z), dark)
			w.rotation.z = PI / 2
	for x in [-0.6, 0.6]:
		_box(n, Vector3(0.35, 0.16, 0.05), Vector3(x, 0.72, -2.11), _mat(Color("#fff8d6"), true))
		_box(n, Vector3(0.35, 0.16, 0.05), Vector3(x, 0.72, 2.11), _mat(Color("#8b0000"), true))
	return n

func _build_car() -> void:
	car = _make_car(Color("#d62828"))
	car_roof = car.get_meta("roof")
	for x in [-0.6, 0.6]:
		var s := SpotLight3D.new()
		s.position = Vector3(x, 0.8, -2.2)
		s.rotation.x = -0.08
		s.spot_range = 35
		s.spot_angle = 28
		s.light_energy = 5
		s.visible = false
		car.add_child(s)
		lamps.append(s)
	for x in [-0.85, 0.85]:
		var group: Array = []
		for z in [-2.1, 2.1]:
			var b := _box(car, Vector3(0.18, 0.18, 0.12), Vector3(x, 0.8, z), _mat(Color("#ff9500"), true))
			b.visible = false
			group.append(b)
		blinkers.append(group)
	camera = Camera3D.new()
	camera.far = 400
	add_child(camera)
	camera.current = true

# ---------- traffic ----------
func _build_traffic() -> void:
	var loops := []
	if mode != "beginner" and mode != "parking":
		var outer := PackedVector2Array([Vector2(-123, 123), Vector2(123, 123), Vector2(123, -123), Vector2(-123, -123)])
		var inner := PackedVector2Array([Vector2(-117, 117), Vector2(-117, -117), Vector2(117, -117), Vector2(117, 117)])
		var ring := PackedVector2Array()
		for i in 48:
			var a := i * TAU / 48
			ring.append(Vector2(cos(a), -sin(a)) * 15.5)
		for f in [0.1, 0.45, 0.8]:
			loops.append([outer, f, false])
		for f in [0.25, 0.7]:
			loops.append([inner, f, false])
		for f in [0.0, 0.5]:
			loops.append([ring, f, true])
	var colors := [Color("#1d4ed8"), Color("#f1f1f1"), Color("#2a9d8f"), Color("#ffb703"), Color("#343a40"), Color("#7b2cbf"), Color("#80b918")]
	for i in loops.size():
		var pts: PackedVector2Array = loops[i][0]
		var total := 0.0
		for k in pts.size():
			total += pts[k].distance_to(pts[(k + 1) % pts.size()])
		var c := {"path": pts, "len": total, "s": total * loops[i][1], "ring": loops[i][2], "v": 8.0, "pos": Vector2.ZERO, "dir": Vector2.RIGHT, "node": _make_car(colors[i % colors.size()])}
		_place(c)
		ai.append(c)
	for i in CROSSINGS.size():
		var n := Node3D.new()
		add_child(n)
		_cyl(n, 0.28, 1.1, Vector3(0, 0.75, 0), _mat(Color.from_hsv(i * 0.23, 0.7, 0.9)))
		_cyl(n, 0.2, 0.35, Vector3(0, 1.55, 0), _mat(Color("#e0ac69")))
		peds.append({"node": n, "cross": i, "state": "idle", "t": 2.0 + i * 3.0, "o": 7.0, "side": 1.0, "pos": Vector2.ZERO})

func _place(c: Dictionary) -> void:
	var s: float = fposmod(c.s, c.len)
	var pts: PackedVector2Array = c.path
	for k in pts.size():
		var a := pts[k]
		var b := pts[(k + 1) % pts.size()]
		var d := a.distance_to(b)
		if s <= d:
			c.pos = a.lerp(b, s / d)
			c.dir = (b - a) / d
			break
		s -= d
	var n: Node3D = c.node
	n.position = Vector3(c.pos.x, 0, c.pos.y)
	n.rotation.y = -atan2(c.dir.x, -c.dir.y)

func light_state(axis: String) -> int:
	# 0 red, 1 yellow, 2 green; 28 s cycle with all-red gaps
	var t := fmod(clock + 2.0, 28.0)
	if axis == "z":
		t = fmod(t + 14.0, 28.0)
	if t < 10.0:
		return 2
	if t < 12.0:
		return 1
	return 0

func _blocked(c: Dictionary) -> bool:
	var obstacles: Array = [pos]
	for o in ai:
		if not is_same(o, c):
			obstacles.append(o.pos)
	for p in peds:
		if p.state == "crossing":
			obstacles.append(p.pos)
	for o in obstacles:
		var rel: Vector2 = o - c.pos
		var ahead := rel.dot(c.dir)
		if ahead > 0.5 and ahead < 9.0 and absf(rel.cross(c.dir)) < 2.4:
			return true
	if not c.ring:
		for j in JUNCTIONS:
			for arm in j[1]:
				if c.dir.dot(-arm) < 0.9:
					continue
				var rel: Vector2 = c.pos - j[0]
				var along := rel.dot(arm)
				if along > 14.0 and along < 18.0 and absf(rel.cross(arm)) < HALF and light_state("x" if arm.x != 0 else "z") != 2:
					return true
	return false

func _step_traffic(delta: float) -> void:
	for c in ai:
		var target := 0.0 if _blocked(c) else 8.0
		c.v = move_toward(c.v, target, delta * (20.0 if target == 0.0 else 3.0))
		c.s += c.v * delta
		_place(c)
	for p in peds:
		var cr: Array = CROSSINGS[p.cross]
		var across := Vector2(-cr[1].y, cr[1].x)
		p.t -= delta
		if p.state == "idle" and p.t <= 0:
			p.state = "waiting"
			p.t = 5.0
		elif p.state == "waiting" and p.t <= 0:
			var near: bool = pos.distance_to(cr[0]) < 14.0 and absf(speed) > 1.0
			if not near:
				p.state = "crossing"
		elif p.state == "crossing":
			p.o = move_toward(p.o, -7.0 * p.side, delta * 1.6)
			if is_equal_approx(p.o, -7.0 * p.side):
				p.side = -p.side
				p.state = "idle"
				p.t = 8.0
		var far := 10.0 if p.state == "idle" else 7.0
		var offset: float = p.o if p.state == "crossing" else far * p.side
		if p.state != "crossing":
			p.o = 7.0 * p.side
		p.pos = cr[0] + across * offset
		p.node.position = Vector3(p.pos.x, 0, p.pos.y)

# ---------- player ----------
func forward() -> Vector2:
	return Vector2(sin(heading), -cos(heading))

func set_gear(g: String) -> void:
	if g == gear:
		return
	if g != "N":
		if absf(speed) > 0.3:
			hud.flash("Pare o veículo primeiro. / Stop first. / আগে গাড়ি থামান।")
			return
		if brake < 0.5:
			hud.flash("Carregue no travão para engrenar. / Hold the brake. / ব্রেক চেপে ধরুন।")
			return
	gear = g

func set_indicator(side: int) -> void:
	hazard = false
	indicator = 0 if indicator == side else side

func toggle(what: String) -> void:
	match what:
		"hazard":
			hazard = not hazard
			indicator = 0
		"lights":
			lights = not lights
			for l in lamps:
				l.visible = lights
		"engine":
			if absf(speed) < 0.3:
				engine = not engine
		"camera":
			cockpit = not cockpit
			for n in car_roof:
				n.visible = not cockpit
		"handbrake":
			handbrake = not handbrake

func speed_limit() -> int:
	if absf(pos.y + 120) < 8 and absf(pos.x) < 112:
		return 90
	if absf(pos.x) < 8 and pos.y > RING_OUT and pos.y < 112:
		return 30
	return 50

func penalty(key: String, points: int, pt: String, en: String, bn: String, wait := 4.0) -> void:
	if cooldown.get(key, -100.0) > clock:
		return
	cooldown[key] = clock + wait
	score = clampi(score + points, 0, 100)
	log_entries.append({"key": key, "points": points, "pt": pt, "en": en, "bn": bn})
	hud.flash("%+d  %s\n%s\n%s" % [points, pt, en, bn])

func _junction_distance(p: Vector2) -> float:
	var best := 1000.0
	for x in ROADS:
		for z in ROADS:
			var d := maxf(absf(p.x - x), absf(p.y - z))
			if x == 0.0 and z == 0.0:
				d = p.length() - (RING_OUT - 8.0)
			best = minf(best, d)
	return best

func on_road(p: Vector2) -> bool:
	if PARKING.has_point(p) or p.length() <= RING_OUT:
		return true
	for c in ROADS:
		if absf(p.y - c) <= HALF + 0.6 and absf(p.x) <= 127:
			return true
		if absf(p.x - c) <= HALF + 0.6 and absf(p.y) <= 127:
			return true
	return false

func _circle_hits(p: Vector2) -> String:
	var f := forward()
	for offset in [1.25, -1.25]:
		var c: Vector2 = p + f * offset
		for b in buildings:
			var near := Vector2(clampf(c.x, b.position.x, b.end.x), clampf(c.y, b.position.y, b.end.y))
			if c.distance_to(near) < 0.9:
				return "wall"
		if c.length() < RING_IN + 0.8:
			return "wall"
		for o in ai:
			for k in [1.25, -1.25]:
				if c.distance_to(o.pos + o.dir * k) < 1.8:
					return "car"
		for ped in peds:
			if ped.state == "crossing" and c.distance_to(ped.pos) < 1.2:
				return "ped"
	return ""

func _physics_process(delta: float) -> void:
	clock += delta
	_step_traffic(delta)
	steer = move_toward(steer, steer_input * 0.6, delta * 1.8)
	var drive_dir := 1.0 if gear == "D" else (-1.0 if gear == "R" else 0.0)
	var top := 36.0 if gear == "D" else 6.0
	if engine and fuel > 0 and not handbrake and drive_dir != 0 and brake < 0.1:
		var target_accel := 4.2 * throttle * maxf(0.0, 1.0 - absf(speed) / top)
		if throttle < 0.05 and absf(speed) < 1.6:
			target_accel = 0.8
		speed += drive_dir * target_accel * delta
	var drag := 0.25 + 0.0008 * speed * speed + brake * 9.0 + (6.0 if handbrake else 0.0)
	if gear == "P" and absf(speed) < 0.5:
		drag = 100.0
	speed = move_toward(speed, 0.0, drag * delta)

	var old := pos
	var old_heading := heading
	heading = wrapf(heading + speed / 2.7 * tan(steer) * delta / (1.0 + absf(speed) / 18.0), -PI, PI)
	pos += forward() * speed * delta
	pos = pos.clamp(Vector2(-140, -140), Vector2(140, 140))
	var hit := _circle_hits(pos)
	if hit != "":
		if absf(speed) > 0.5:
			if hit == "ped":
				penalty("ped_hit", -50, "Atropelamento de peão", "You hit a pedestrian. Stop at crossings.", "পথচারীকে ধাক্কা দিয়েছেন। ক্রসিংয়ে থামতে হবে।")
			else:
				penalty("hit", -30, "Colisão", "Collision. Keep a safe distance and control your speed.", "সংঘর্ষ হয়েছে। নিরাপদ দূরত্ব রাখুন ও গতি নিয়ন্ত্রণ করুন।")
		pos = old
		heading = old_heading
		speed = -speed * 0.2
	distance += old.distance_to(pos)
	fuel = maxf(0.0, fuel - old.distance_to(pos) * 0.004)
	_check_rules(old, delta)
	_update_visuals(delta)

func _check_rules(old: Vector2, delta: float) -> void:
	var moving := absf(speed) > 1.0
	var vel := forward() * signf(speed)
	var kmh := absf(speed) * 3.6
	var limit := speed_limit()

	speeding_time = speeding_time + delta if kmh > limit + 3 else 0.0
	if speeding_time == 0.0:
		speeding = false
	if speeding_time > 1.5 and not speeding:
		speeding = true
		penalty("speed", -10, "Excesso de velocidade (limite %d)" % limit, "Speeding. Stay at or below the limit.", "গতিসীমা পার করেছেন। সাইনের সীমার মধ্যে থাকুন।")

	if indicator != 0 and absf(steer) < 0.05 and absf(speed) > 1.0:
		var t: float = cooldown.get("auto_cancel", 0.0)
		if t > 0.0 and clock > t:
			indicator = 0
			cooldown["auto_cancel"] = 0.0
	elif indicator != 0 and absf(steer) > 0.25:
		cooldown["auto_cancel"] = clock + 1.5

	for i in JUNCTIONS.size():
		var center: Vector2 = JUNCTIONS[i][0]
		var d := pos.distance_to(center)
		if d > 30.0:
			junction_state.erase(i)
			continue
		if not junction_state.has(i):
			junction_state[i] = {"left": false, "right": false, "entry": null}
		var st: Dictionary = junction_state[i]
		st.left = st.left or indicator == -1
		st.right = st.right or indicator == 1
		for arm in JUNCTIONS[i][1]:
			var before := (old - center).dot(arm)
			var after := (pos - center).dot(arm)
			if before > 12.0 and after <= 12.0 and absf((pos - center).cross(arm)) < HALF and vel.dot(-arm) > 0.5:
				if light_state("x" if arm.x != 0 else "z") == 0:
					penalty("red", -25, "Passou o sinal vermelho", "Red light. Stop before the white line.", "লাল বাতি অমান্য করেছেন। সাদা দাগের আগে থামুন।")
		var inside := d < 12.0
		if inside and st.entry == null:
			st.entry = heading
		elif not inside and st.entry != null:
			var turn := wrapf(heading - st.entry, -PI, PI)
			if (turn > 1.0 and turn < 2.2 and not st.right) or (turn < -1.0 and turn > -2.2 and not st.left):
				penalty("signal", -5, "Mudança de direção sem pisca", "Turned without indicating. Signal before turning.", "ইন্ডিকেটর ছাড়া মোড় নিয়েছেন। ঘোরার আগে সিগন্যাল দিন।")
			st.entry = null
			st.left = false
			st.right = false

	var r := pos.length()
	var r_old := old.length()
	if r_old > RING_OUT and r <= RING_OUT:
		ring_signalled = false
		var mine := atan2(-pos.y, pos.x)
		for c in ai:
			if c.ring:
				var gap := wrapf(mine - atan2(-c.pos.y, c.pos.x), 0.0, TAU)
				if gap < 1.3:
					penalty("yield", -15, "Não cedeu passagem na rotunda", "Give way to traffic already on the roundabout.", "রাউন্ডঅ্যাবাউটের ভিতরের গাড়িকে আগে যেতে দিন।")
	if r < RING_OUT:
		ring_signalled = ring_signalled or indicator == 1
		if moving and r > RING_IN:
			var tangent := Vector2(pos.y, -pos.x) / r
			if vel.dot(tangent) < -0.6:
				penalty("ringway", -25, "Sentido contrário na rotunda", "Wrong way. Keep the island on your left.", "রাউন্ডঅ্যাবাউটে উল্টো দিকে যাচ্ছেন। মাঝের গোল অংশ বামে রাখুন।")
	if r_old <= RING_OUT and r > RING_OUT and not ring_signalled:
		penalty("ringsignal", -5, "Saiu da rotunda sem pisca", "Signal right before leaving a roundabout.", "রাউন্ডঅ্যাবাউট থেকে বের হওয়ার আগে ডান ইন্ডিকেটর দিন।")

	var wrong := false
	if moving and r > RING_OUT + 3 and _junction_distance(pos) > 9.0:
		for c in ROADS:
			for axis in [Vector2(1, 0), Vector2(0, 1)]:
				var lateral_pos := pos.y if axis.x != 0 else pos.x
				var align := vel.dot(axis)
				if absf(lateral_pos - c) < HALF and absf(align) > 0.8:
					var d: Vector2 = axis * signf(align)
					var rel := pos - (Vector2(pos.x, c) if axis.x != 0 else Vector2(c, pos.y))
					wrong = wrong or rel.dot(Vector2(-d.y, d.x)) < -0.9
	wrong_time = wrong_time + delta if wrong else 0.0
	if wrong_time > 1.5:
		penalty("side", -15, "Circulação em sentido contrário", "Drive on the right-hand side.", "রাস্তার ডান পাশ দিয়ে চালান।", 8.0)

	var off := not on_road(pos)
	if off and not off_road:
		penalty("off", -10, "Saiu da faixa de rodagem", "You left the road.", "রাস্তা থেকে বের হয়ে গেছেন।")
	off_road = off

	for p in peds:
		if p.state == "idle":
			continue
		var cr: Array = CROSSINGS[p.cross]
		var before: float = (old - cr[0]).dot(cr[1])
		var after: float = (pos - cr[0]).dot(cr[1])
		if moving and signf(before) != signf(after) and absf((pos - cr[0]).cross(cr[1])) < HALF:
			penalty("zebra", -20, "Não cedeu passagem ao peão", "Stop for pedestrians at crossings.", "ক্রসিংয়ে পথচারীর জন্য থামতে হবে।")

	dark_time = dark_time + delta if mode == "night" and moving and not lights else 0.0
	if dark_time > 3.0:
		penalty("lights", -10, "Circulação sem luzes", "Switch your headlights on at night.", "রাতে হেডলাইট জ্বালান।", 20.0)

	if not parked and gear == "P" and handbrake and pos.distance_to(BAY) < 1.3 and absf(sin(heading)) > 0.96:
		parked = true
		log_entries.append({"key": "parked", "points": 0, "pt": "Estacionamento correto", "en": "Parked correctly.", "bn": "সঠিকভাবে পার্ক করেছেন।"})
		hud.flash("Estacionamento correto!\nParked correctly.\nসঠিকভাবে পার্ক করেছেন।")

# ---------- visuals ----------
func _update_visuals(delta: float) -> void:
	car.position = Vector3(pos.x, 0, pos.y)
	car.rotation.y = -heading
	var blink := fmod(clock, 0.8) < 0.4
	for i in 2:
		var on := blink and (hazard or indicator == (-1 if i == 0 else 1))
		for b in blinkers[i]:
			b.visible = on
	for entry in light_mats:
		var state := light_state(entry[1])
		var colors := [Color.RED, Color.ORANGE, Color.GREEN]
		for k in 3:
			var on := state == k
			var m: StandardMaterial3D = entry[0][k]
			m.albedo_color = colors[k] if on else Color(0.15, 0.15, 0.15)
			m.emission = m.albedo_color if on else Color.BLACK
	_update_camera(delta)

func _update_camera(delta: float) -> void:
	var f := forward()
	var f3 := Vector3(f.x, 0, f.y)
	var here := Vector3(pos.x, 0, pos.y)
	if cockpit:
		var left := Vector3(f.y, 0, -f.x)
		camera.position = here + Vector3(0, 1.5, 0) + left * 0.35
		camera.rotation = Vector3(-0.07, -heading, 0)
		camera.fov = 78
	else:
		var want := here - f3 * 9.5 + Vector3(0, 5.0, 0)
		camera.position = camera.position.lerp(want, minf(1.0, delta * 6.0))
		camera.look_at(here + f3 * 4.0 + Vector3(0, 0.8, 0))
		camera.fov = 68

func _build_horn() -> void:
	var data := PackedByteArray()
	data.resize(22050)
	for i in 11025:
		var t := i / 22050.0
		var v := (sin(TAU * 420 * t) + sin(TAU * 520 * t)) * 0.4
		data.encode_s16(i * 2, int(v * 32000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	wav.data = data
	horn_player = AudioStreamPlayer.new()
	horn_player.stream = wav
	add_child(horn_player)

func finish() -> void:
	finished.emit(score, log_entries, distance)

func self_test() -> bool:
	var ok := true
	# drive forward through the real input path
	pos = Vector2(3, 100)
	heading = 0.0
	brake = 1.0
	set_gear("D")
	brake = 0.0
	handbrake = false
	throttle = 1.0
	var start := pos
	for i in 90:
		_physics_process(1.0 / 60.0)
	if pos.distance_to(start) < 3.0:
		print("SMOKE FAIL car did not move in ", mode)
		ok = false
	set_gear("R")
	if gear != "D":
		print("SMOKE FAIL reverse allowed while moving")
		ok = false
	for i in 600:
		_physics_process(1.0 / 60.0)
	if not log_entries.any(func(e): return e.key == "speed"):
		print("SMOKE FAIL no speeding penalty in ", mode)
		ok = false
	cockpit = false
	toggle("camera")
	toggle("lights")
	return ok
