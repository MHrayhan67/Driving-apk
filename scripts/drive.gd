extends Node3D

signal finished(score: int, log: Array, distance: float)
signal points_changed(points: int)

const Hud = preload("res://scripts/hud.gd")
const World = preload("res://scripts/world.gd")
const Sounds = preload("res://scripts/sounds.gd")
const ROADS := [-120.0, 0.0, 120.0]
const HALF := 6.0
const RING_OUT := 22.0
const RING_IN := 9.0
const JUNCTIONS := [
	[Vector2(0, 120), [Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1)]],
	[Vector2(0, -120), [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1)]],
	[Vector2(120, 0), [Vector2(0, 1), Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0)]],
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
var belt := false
var game_over := false
var stop_done := false
var halt_time := 0.0
var slow_time := 0.0
var left_lane_time := 0.0
var was_on_motorway_lane := false
var log_entries: Array = []
var clock := 0.0

var car: Node3D
var car_roof: Array = []
var camera: Camera3D
var blinkers: Array = []
var buildings: Array = []
var ai: Array = []
var peds: Array = []
var light_mats: Array = []
var world: Node3D
var sounds: Node
var settings := {}
var lane_warn_time := 0.0
var buzz_time := 0.0
var lane_state := ""
var tick_on := false
var cockpit_parts: Node3D
var cockpit_wheel: Node3D
var cooldown := {}
var junction_state := {}
var ring_signalled := false
var speeding_time := 0.0
var wrong_time := 0.0
var off_road := false
var speeding := false
var parked := false
var dark_time := 0.0

func _ready() -> void:
	score = int(settings.get("points", 100))
	_build_world()
	_build_car()
	_build_traffic()
	sounds = Sounds.new()
	sounds.enabled = settings.get("sound", true)
	add_child(sounds)
	if mode == "parking":
		pos = Vector2(3, 70)
	elif mode == "motorway":
		pos = Vector2(134, 3)
		heading = PI / 2
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.drive = self
	hud.theme = ui_theme
	layer.add_child(hud)
	_update_camera(1.0)

# ---------- world ----------
func _mat(color: Color, glow := false) -> ShaderMaterial:
	return world.mat(color, 0, glow)

func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	return world.node(parent, world.box_mesh(size), at, material)

func _cyl(parent: Node3D, radius: float, height: float, at: Vector3, material: Material) -> MeshInstance3D:
	return world.node(parent, world.cyl_mesh(radius, radius, height), at, material)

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

# Road sign facing drivers who travel in direction d.
func _sign(at: Vector2, d: Vector2, kind: String) -> void:
	var yaw := atan2(-d.x, -d.y)
	var base := Vector3(at.x, 0, at.y)
	var front := Vector3(-d.x, 0, -d.y)
	world.add(world.cyl_mesh(0.07, 0.07, 2.4, 6), base + Vector3(0, 1.2, 0), Color("#8a8f94"))
	var face := Node3D.new()
	face.position = base + Vector3(0, 2.8, 0)
	face.rotation.y = yaw
	add_child(face)
	if kind == "yield":
		var red: MeshInstance3D = world.node(face, world.taper_mesh(0.06, 0.06, 1.7, 0.06, 1.45), Vector3(0, -0.8, 0), _mat(Color("#d62828")))
		red.name = "red"
		world.node(face, world.taper_mesh(0.04, 0.04, 1.05, 0.04, 0.9), Vector3(0, -0.45, 0.04), _mat(Color.WHITE))
	elif kind == "crossing":
		_box(face, Vector3(1.3, 1.3, 0.08), Vector3.ZERO, _mat(Color("#1d4ed8")))
		world.node(face, world.taper_mesh(1.0, 0.04, 0.02, 0.04, 0.9), Vector3(0, -0.45, 0.06), _mat(Color.WHITE))
		_box(face, Vector3(0.14, 0.34, 0.02), Vector3(0, -0.14, 0.1), _mat(Color.BLACK))
		_box(face, Vector3(0.16, 0.16, 0.02), Vector3(0, 0.12, 0.1), _mat(Color.BLACK))
	elif kind == "stop":
		var plate: MeshInstance3D = world.node(face, world.cyl_mesh(0.85, 0.85, 0.08, 8), Vector3.ZERO, _mat(Color("#c8102e")))
		plate.rotation = Vector3(PI / 2, PI / 8, 0)
		_text("STOP", base + Vector3(0, 2.8, 0) + front * 0.1, 56, Color.WHITE, yaw)
	elif kind == "roundabout":
		var disc := _cyl(face, 0.75, 0.08, Vector3.ZERO, _mat(Color("#1d4ed8")))
		disc.rotation.x = PI / 2
		_text("\u21BB", base + Vector3(0, 2.8, 0) + front * 0.12, 120, Color.WHITE, yaw)
	else:
		var red := _cyl(face, 0.8, 0.08, Vector3.ZERO, _mat(Color("#d62828")))
		red.rotation.x = PI / 2
		var white := _cyl(face, 0.62, 0.1, Vector3.ZERO, _mat(Color.WHITE))
		white.rotation.x = PI / 2
		_text(kind, base + Vector3(0, 2.8, 0) + front * 0.1, 72, Color.BLACK, yaw)

# Green direction board, as used in Portugal.
func _board(at: Vector2, d: Vector2, text: String, color: Color) -> void:
	var yaw := atan2(-d.x, -d.y)
	var base := Vector3(at.x, 0, at.y)
	world.add(world.cyl_mesh(0.08, 0.08, 3.0, 6), base + Vector3(0, 1.5, 0), Color("#8a8f94"))
	world.add(world.box_mesh(Vector3(3.6, 1.2, 0.1)), base + Vector3(0, 3.4, 0), color, 0, false, yaw)
	_text(text, base + Vector3(0, 3.4, 0) - Vector3(d.x, 0, d.y) * 0.1, 46, Color.WHITE, yaw)

func _build_world() -> void:
	world = World.new()
	world.night = mode == "night"
	world.rng.seed = 7
	add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#070b18") if world.night else Color("#a9cbea")
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	world.sky()

	var asphalt := Color("#46494f")
	var paint := Color("#eeeeea")
	var cobble := Color("#d9d2c0")
	var kerb := Color("#a8a397")
	world.box(Vector3(760, 0.2, 760), Vector3(0, -0.2, 0), Color("#7b9a4a"), World.GRASS)
	for i in 3:
		var c: float = ROADS[i]
		world.box(Vector3(252, 0.1, 12), Vector3(0, -0.06 + i * 0.001, c), asphalt, World.ASPHALT)
		world.box(Vector3(12, 0.1, 252), Vector3(c, -0.058 + i * 0.001, 0), asphalt, World.ASPHALT)
		for k in range(-118, 119, 6):
			if _junction_distance(Vector2(k, c)) > 11.0:
				world.box(Vector3(3, 0.02, 0.15), Vector3(k, 0.01, c), paint)
			if _junction_distance(Vector2(c, k)) > 11.0:
				world.box(Vector3(0.15, 0.02, 3), Vector3(c, 0.01, k), paint)
		# edge lines, kerbs and calçada pavements
		for k in range(-123, 124, 3):
			for side in [-1.0, 1.0]:
				for axis in [Vector2(1, 0), Vector2(0, 1)]:
					var at: Vector2 = axis * k + Vector2(axis.y, axis.x) * (c + side * 7.6)
					if not _pavement_allowed(at):
						continue
					var along: bool = axis.x != 0
					var p := Vector3(at.x, 0.0, at.y)
					world.box(Vector3(3.02, 0.16, 3.0) if along else Vector3(3.0, 0.16, 3.02), p, cobble, World.COBBLE)
					var edge := Vector3(0, 0, -side * 1.6) if along else Vector3(-side * 1.6, 0, 0)
					world.box(Vector3(3.02, 0.22, 0.22) if along else Vector3(0.22, 0.22, 3.02), p + edge, kerb)
					world.box(Vector3(3.02, 0.02, 0.14) if along else Vector3(0.14, 0.02, 3.02), p + edge * 1.3 + Vector3(0, 0.012, 0), paint)
		for k in range(-105, 106, 30):
			for side in [-1.0, 1.0]:
				var a := Vector2(k, c + side * 8.6)
				var b := Vector2(c + side * 8.6, k)
				if _pavement_allowed(a):
					world.street_lamp(Vector3(a.x, 0, a.y), Vector2(0, -side))
				if _pavement_allowed(b):
					world.street_lamp(Vector3(b.x, 0, b.y), Vector2(-side, 0))

	# roundabout with a small garden and a monument
	world.add(world.cyl_mesh(RING_OUT, RING_OUT, 0.1, 48), Vector3(0, -0.045, 0), asphalt, World.ASPHALT)
	world.add(world.cyl_mesh(RING_IN, RING_IN, 0.35, 40), Vector3(0, 0.1, 0), cobble, World.COBBLE)
	world.add(world.cyl_mesh(RING_IN - 1.0, RING_IN - 1.0, 0.5, 40), Vector3(0, 0.15, 0), Color("#5f9240"), World.GRASS)
	for i in 16:
		var a := i * TAU / 16
		world.add(world.ball_mesh(0.5, 0.8), Vector3(cos(a) * 6.6, 0.6, sin(a) * 6.6), Color("#c8385a") if i % 2 == 0 else Color("#e8b92e"))
	world.box(Vector3(2.6, 1.0, 2.6), Vector3(0, 0.8, 0), Color("#d8cfbb"))
	world.add(world.taper_mesh(1.3, 1.3, 0.5, 0.5, 6.0), Vector3(0, 1.3, 0), Color("#e8e2d2"))
	world.add(world.ball_mesh(0.7, 1.4), Vector3(0, 7.9, 0), Color("#c9a227"))
	for a in 4:
		var dir := Vector2.from_angle(a * PI / 2)
		var p := dir * 25.0
		for k in range(-5, 5, 2):
			var off := Vector2(-dir.y, dir.x) * (k + 0.5)
			world.box(Vector3(0.9, 0.02, 0.5) if dir.x == 0 else Vector3(0.5, 0.02, 0.9), Vector3(p.x + off.x, 0.012, p.y + off.y), paint)
		var right := Vector2(dir.y, -dir.x)
		_sign(dir * 27.0 + right * 7.4, -dir, "yield")
		_sign(dir * 34.0 + right * 7.4, -dir, "roundabout")

	for j in JUNCTIONS:
		var center: Vector2 = j[0]
		for arm in j[1]:
			var side := Vector2(-arm.y, arm.x)
			var d: Vector2 = -arm
			var right := Vector2(-d.y, d.x)
			var sl: Vector2 = center + arm * 12.0 + right * 3.0
			world.box(Vector3(0.4, 0.02, 6) if arm.x != 0 else Vector3(6, 0.02, 0.4), Vector3(sl.x, 0.015, sl.y), paint)
			for k in range(-5, 6, 2):
				var z: Vector2 = center + arm * 9.0 + side * k
				world.box(Vector3(2.5, 0.02, 0.9) if arm.x != 0 else Vector3(0.9, 0.02, 2.5), Vector3(z.x, 0.012, z.y), paint)
			var tl: Vector2 = center + arm * 12.0 + right * 7.0
			world.add(world.cyl_mesh(0.1, 0.13, 4.0, 8), Vector3(tl.x, 2, tl.y), Color("#3b4046"))
			world.box(Vector3(0.7, 1.8, 0.7), Vector3(tl.x, 4.4, tl.y), Color("#141414"))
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
			world.box(Vector3(3, 0.02, 0.9) if axis.x != 0 else Vector3(0.9, 0.02, 3), Vector3(p.x + axis.y * k, 0.012, p.y + axis.x * k), paint)
		for d in [axis, -axis]:
			_sign(p - d * 3.0 + Vector2(-d.y, d.x) * 7.4, d, "crossing")

	_sign(Vector2(7.5, 92), Vector2(0, -1), "30")
	_sign(Vector2(-7.5, 30), Vector2(0, 1), "30")
	_sign(Vector2(-7.5, -38), Vector2(0, 1), "50")
	_sign(Vector2(7.5, -38), Vector2(0, -1), "50")
	_sign(Vector2(40, 7.5), Vector2(1, 0), "50")
	_sign(Vector2(-40, -7.5), Vector2(-1, 0), "50")
	_sign(Vector2(-90, -112.5), Vector2(1, 0), "90")
	_sign(Vector2(90, -127.5), Vector2(-1, 0), "90")
	for x in [-112.5, 127.5]:
		_sign(Vector2(x, -90), Vector2(0, -1), "50")
		_sign(Vector2(x, 90), Vector2(0, -1), "50")
	_sign(Vector2(-90, 127.5), Vector2(1, 0), "50")
	_sign(Vector2(90, 112.5), Vector2(-1, 0), "50")
	_board(Vector2(9.5, 78), Vector2(0, -1), "Centro \u2191", Color("#f4f4f4").darkened(0.6))
	_board(Vector2(-9.5, -90), Vector2(0, 1), "Lisboa \u2192", Color("#046a38"))
	_board(Vector2(90, 9.5), Vector2(1, 0), "Porto \u2191", Color("#046a38"))

	_build_motorway()
	for x in [-85.0, -40.0, 40.0, 85.0]:
		for z in [-85.0, -40.0, 40.0, 85.0]:
			world.block(x, z)
			buildings.append(Rect2(x - 10, z - 10, 20, 20))
	world.church(Vector3(-63, 0, -63))
	buildings.append(Rect2(-71.5, -70, 17, 14))
	world.tram(Vector3(63, 0, -62))
	buildings.append(Rect2(61.8, -65.8, 2.4, 7.6))
	world.cafe(Vector3(-65, 0, 60))
	world.cafe(Vector3(59, 0, 60))
	for x in [-100.0, -63.0, -20.0, 20.0, 63.0, 100.0]:
		for z in [-100.0, -63.0, -20.0, 20.0, 63.0, 100.0]:
			if PARKING.grow(5).has_point(Vector2(x, z)) or (absf(x) == 63.0 and absf(z) == 63.0) or Vector2(x, z).length() < 30:
				continue
			world.tree(Vector3(x, 0, z), [0, 1, 2, 3][world.rng.randi() % 4])
			if world.rng.randf() < 0.4:
				world.bench(Vector3(x + 3, 0, z))
	for k in range(-110, 111, 11):
		for off in [-134.0, 134.0]:
			world.tree(Vector3(k, 0, off), 2 if off > 0 else 0)
			if off < 0 or (absf(k) > 14 and k < 104):
				world.tree(Vector3(off, 0, k), 0 if off > 0 else 3)
	world.countryside()
	# gardens along the streets: bushes, small trees and low white walls
	for c in ROADS:
		for k in range(-112, 113, 8):
			for side in [-12.5, 12.5]:
				for at in [Vector2(k, c + side), Vector2(c + side, k)]:
					if not _garden_allowed(at):
						continue
					var p := Vector3(at.x, 0, at.y)
					if posmod(k, 24) == 0:
						world.tree(p, 1)
					else:
						world.add(world.ball_mesh(0.7, 1.0), p + Vector3(0, 0.4, 0), Color("#4f7d36") if posmod(k, 16) == 0 else Color("#6a9440"))

	world.box(Vector3(PARKING.size.x, 0.1, PARKING.size.y), Vector3(PARKING.get_center().x, -0.04, PARKING.get_center().y), asphalt, World.ASPHALT)
	for dz in [-2.2, 2.2]:
		world.box(Vector3(6, 0.02, 0.15), Vector3(BAY.x, 0.03, BAY.y + dz), Color("#ffd000"), World.PLAIN, true)
	world.box(Vector3(0.15, 0.02, 4.4), Vector3(BAY.x + 3, 0.03, BAY.y), Color("#ffd000"), World.PLAIN, true)
	_board(Vector2(11, 38.5), Vector2(0, -1), "P  Parque", Color("#1d4ed8"))
	for dz in [-4.0, 4.0]:
		var other := _make_car(Color("#8d99a6"))
		other.position = Vector3(BAY.x, 0, BAY.y + dz)
		other.rotation.y = -PI / 2
		buildings.append(Rect2(BAY.x - 2.1, BAY.y + dz - 0.9, 4.2, 1.8))
	_parked_cars()
	world.commit()

func _garden_allowed(p: Vector2) -> bool:
	if absf(p.x) > 110 or absf(p.y) > 110 or p.length() < 32 or PARKING.grow(4).has_point(p):
		return false
	for c in ROADS:
		if absf(p.x - c) < 11.5 or absf(p.y - c) < 11.5:
			return false
	for cr in CROSSINGS:
		if p.distance_to(cr[0]) < 15:
			return false
	return true

func _build_motorway() -> void:
	var asphalt := Color("#3f4247")
	var paint := Color("#eeeeea")
	for i in [-1, 1]:  # link road and exit road
		var z := 0.0 if i < 0 else 120.0
		world.box(Vector3(40, 0.1, 12), Vector3(146, -0.055, z), Color("#46494f"), World.ASPHALT)
		for k in range(132, 160, 6):
			world.box(Vector3(3, 0.02, 0.15), Vector3(k, 0.01, z), paint)
	world.box(Vector3(9, 0.1, 480), Vector3(172.5, -0.054, 0), asphalt, World.ASPHALT)
	world.box(Vector3(9, 0.1, 480), Vector3(182.5, -0.054, 0), asphalt, World.ASPHALT)
	world.box(Vector3(7, 0.1, 135), Vector3(164.6, -0.052, 59.5), asphalt, World.ASPHALT)
	for x in [168.2, 176.3, 178.7, 186.8]:
		for k in range(-234, 235, 12):
			if x == 168.2 and k > -8 and k < 127:
				continue
			world.box(Vector3(0.2, 0.02, 12), Vector3(x, 0.012, k), paint)
	for k in range(-234, 235, 8):
		world.box(Vector3(0.18, 0.02, 3), Vector3(172.2, 0.012, k), paint)
		world.box(Vector3(0.18, 0.02, 3), Vector3(182.8, 0.012, k), paint)
		world.box(Vector3(0.7, 0.8, 8.05), Vector3(177.5, 0.4, k), Color("#b9bcc0"))
	for k in range(-4, 126, 5):
		world.box(Vector3(0.35, 0.02, 2.6), Vector3(168.1, 0.013, k), paint)
	for k in range(-230, 231, 6):
		world.box(Vector3(0.15, 0.7, 6.02), Vector3(188.4, 0.55, k), Color("#8f959b"))
	# blue motorway boards
	_board(Vector2(150, 9.5), Vector2(1, 0), "A1  Lisboa \u2192", Color("#1351a8"))
	_board(Vector2(159, 62), Vector2(0, 1), "Sa\u00edda  Centro", Color("#1351a8"))
	_sign(Vector2(159.5, 16), Vector2(0, 1), "120")
	_sign(Vector2(147, 127.4), Vector2(-1, 0), "stop")
	world.box(Vector3(0.4, 0.02, 6), Vector3(134, 0.016, 117), paint)

func _parked_cars() -> void:
	var colors := [Color("#f1f1f1"), Color("#343a40"), Color("#1d4ed8"), Color("#8d99a6"), Color("#7a1f1f")]
	var n := 0
	for k in [-96.0, -78.0, -52.0, -34.0, 34.0, 52.0, 78.0, 96.0]:
		for spot in [Vector2(k, 131.0), Vector2(k, -131.0), Vector2(-131.0, k), Vector2(10.6, k)]:
			if PARKING.grow(4).has_point(spot) or n % 3 == 2:
				n += 1
				continue
			var car_node := _traffic_car(colors[n % colors.size()])
			car_node.position = Vector3(spot.x, 0, spot.y)
			var along_x: bool = absf(spot.y) > 130
			car_node.rotation.y = PI / 2 if along_x else 0.0
			var half := Vector2(2.1, 0.9) if along_x else Vector2(0.9, 2.1)
			buildings.append(Rect2(spot - half, half * 2))
			n += 1

func _pavement_allowed(p: Vector2) -> bool:
	if absf(p.x) > 129 or absf(p.y) > 129 or p.length() < RING_OUT + 2 or PARKING.grow(2.5).has_point(p):
		return false
	for c in ROADS:
		if absf(p.x - c) < 7.4 or absf(p.y - c) < 7.4:
			return false
	return true

var car_meshes := {}

# Traffic cars are merged into one mesh per colour, so that many of them stay cheap to draw.
func _traffic_car(color: Color) -> Node3D:
	var key := color.to_html()
	if not car_meshes.has(key):
		var model := _make_car(color)
		var batches := {}
		for part in model.get_children():
			var m: ShaderMaterial = part.material_override
			var k := "%s%s" % [m.get_shader_parameter("color"), m.get_shader_parameter("glow")]
			if not batches.has(k):
				batches[k] = [SurfaceTool.new(), m]
			batches[k][0].append_from(part.mesh, 0, part.transform)
		var mesh := ArrayMesh.new()
		for k in batches:
			batches[k][0].commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, batches[k][1])
		car_meshes[key] = mesh
		remove_child(model)
		model.free()
	var n := MeshInstance3D.new()
	n.mesh = car_meshes[key]
	add_child(n)
	return n

func _make_car(color: Color) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var paint := _mat(color)
	var glass := _mat(Color("#23394d"))
	var dark := _mat(Color("#101113"))
	var chrome := _mat(Color("#c9ced3"))
	_box(n, Vector3(2.1, 0.02, 4.5), Vector3(0, 0.03, 0), _mat(Color("#232427")))
	_box(n, Vector3(1.82, 0.42, 4.2), Vector3(0, 0.6, 0), paint)
	_box(n, Vector3(1.86, 0.16, 4.3), Vector3(0, 0.4, 0), dark)
	world.node(n, world.taper_mesh(1.82, 4.2, 1.6, 3.9, 0.2), Vector3(0, 0.81, 0), paint)
	var cabin: MeshInstance3D = world.node(n, world.taper_mesh(1.62, 2.5, 1.36, 1.35, 0.55, 0.15), Vector3(0, 1.0, 0.2), glass)
	var roof: MeshInstance3D = world.node(n, world.taper_mesh(1.4, 1.42, 1.24, 1.2, 0.09), Vector3(0, 1.55, 0.35), paint)
	n.set_meta("roof", [cabin, roof])
	for x in [-0.86, 0.86]:
		for z in [-1.35, 1.35]:
			var w := _cyl(n, 0.37, 0.26, Vector3(x, 0.37, z), dark)
			w.rotation.z = PI / 2
			var hub := _cyl(n, 0.2, 0.28, Vector3(x, 0.37, z), chrome)
			hub.rotation.z = PI / 2
		_box(n, Vector3(0.22, 0.14, 0.12), Vector3(x * 1.14, 1.08, -0.85), paint)
	for x in [-0.6, 0.6]:
		_box(n, Vector3(0.42, 0.16, 0.06), Vector3(x, 0.72, -2.11), _mat(Color("#fff8d6"), true))
		_box(n, Vector3(0.42, 0.16, 0.06), Vector3(x, 0.72, 2.11), _mat(Color("#b00f0f"), true))
	_box(n, Vector3(0.6, 0.18, 0.04), Vector3(0, 0.6, 2.16), _mat(Color("#f4f4f4"), true))
	_box(n, Vector3(0.9, 0.2, 0.05), Vector3(0, 0.58, -2.12), dark)
	return n

func _build_car() -> void:
	car = _make_car(Color("#c1121f"))
	car_roof = car.get_meta("roof")
	for x in [-0.85, 0.85]:
		var group: Array = []
		for z in [-2.1, 2.1]:
			var b := _box(car, Vector3(0.2, 0.18, 0.14), Vector3(x, 0.8, z), _mat(Color("#ff9500"), true))
			b.visible = false
			group.append(b)
		blinkers.append(group)
	# interior shown in the cockpit camera
	cockpit_parts = Node3D.new()
	cockpit_parts.visible = false
	car.add_child(cockpit_parts)
	var trim := _mat(Color("#1b1d21"))
	_box(cockpit_parts, Vector3(1.75, 0.14, 0.4), Vector3(0, 0.98, -0.95), trim)
	for x in [-0.86, 0.86]:
		var pillar := _box(cockpit_parts, Vector3(0.08, 0.95, 0.08), Vector3(x, 1.45, -0.7), trim)
		pillar.rotation.x = 0.45
	_box(cockpit_parts, Vector3(1.75, 0.08, 0.1), Vector3(0, 1.88, -0.48), trim)
	cockpit_wheel = Node3D.new()
	cockpit_wheel.position = Vector3(-0.35, 0.98, -0.66)
	cockpit_parts.add_child(cockpit_wheel)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.13
	rim.outer_radius = 0.165
	var ring: MeshInstance3D = world.node(cockpit_wheel, rim, Vector3.ZERO, _mat(Color("#0b0b0c")))
	ring.rotation.x = PI / 2
	_box(cockpit_wheel, Vector3(0.27, 0.035, 0.03), Vector3.ZERO, trim)
	camera = Camera3D.new()
	camera.far = 900
	add_child(camera)
	camera.current = true

# ---------- traffic ----------
func _arc(from: float, to: float, radius: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 17:
		var a := lerpf(from, to, i / 16.0)
		out.append(Vector2(cos(a), -sin(a)) * radius)
	return out

func _build_traffic() -> void:
	var outer := PackedVector2Array([Vector2(-123, 123), Vector2(123, 123), Vector2(123, -123), Vector2(-123, -123)])
	var inner := PackedVector2Array([Vector2(-117, 117), Vector2(-117, -117), Vector2(117, -117), Vector2(117, 117)])
	var ring := _arc(0, TAU * 15.0 / 16.0, 15.5)
	# two routes that cross the roundabout
	var south := PackedVector2Array([Vector2(3, 117), Vector2(3, 24)])
	south.append_array(_arc(-PI / 2 + 0.25, PI - 0.25, 15.5))
	south.append_array(PackedVector2Array([Vector2(-24, -3), Vector2(-117, -3), Vector2(-117, -117), Vector2(117, -117), Vector2(117, 117)]))
	var north := PackedVector2Array([Vector2(-3, -117), Vector2(-3, -24)])
	north.append_array(_arc(PI / 2 + 0.25, TAU - 0.25, 15.5))
	north.append_array(PackedVector2Array([Vector2(24, 3), Vector2(117, 3), Vector2(117, 117), Vector2(-117, 117), Vector2(-117, -117)]))
	var quiet := mode == "beginner" or mode == "parking"
	var routes := []  # [path, how many, speed in m/s, is a loop]
	routes.append([outer, 2 if quiet else 5, 9.0, true])
	routes.append([inner, 1 if quiet else 3, 8.0, true])
	routes.append([south, 1 if quiet else 3, 8.0, true])
	routes.append([north, 1 if quiet else 3, 8.0, true])
	routes.append([ring, 0 if quiet else 1, 7.0, true])
	# motorway: two lanes each way
	routes.append([PackedVector2Array([Vector2(170, -240), Vector2(170, 240)]), 4, 22.0, false])
	routes.append([PackedVector2Array([Vector2(174, -240), Vector2(174, 240)]), 2, 29.0, false])
	routes.append([PackedVector2Array([Vector2(181, 240), Vector2(181, -240)]), 2, 29.0, false])
	routes.append([PackedVector2Array([Vector2(185, 240), Vector2(185, -240)]), 3, 22.0, false])
	var colors := [Color("#1d4ed8"), Color("#f1f1f1"), Color("#2a9d8f"), Color("#ffb703"), Color("#343a40"), Color("#7b2cbf"), Color("#c9ced3")]
	var number := 0
	for r in routes.size():
		var pts: PackedVector2Array = routes[r][0]
		var loop: bool = routes[r][3]
		var total := 0.0
		for k in (pts.size() if loop else pts.size() - 1):
			total += pts[k].distance_to(pts[(k + 1) % pts.size()])
		for n in routes[r][1]:
			var start := total * fmod((n + 0.15 + 0.19 * r) / routes[r][1], 1.0)
			var c := {"path": pts, "loop": loop, "len": total, "s": start, "cruise": routes[r][2], "v": routes[r][2], "stuck": 0.0, "pos": Vector2.ZERO, "dir": Vector2.RIGHT, "node": _traffic_car(colors[number % colors.size()])}
			_place(c)
			ai.append(c)
			number += 1
	for i in CROSSINGS.size():
		var n := Node3D.new()
		add_child(n)
		for x in [-0.12, 0.12]:
			_box(n, Vector3(0.18, 0.75, 0.22), Vector3(x, 0.38, 0), _mat(Color("#2b3550")))
		_box(n, Vector3(0.52, 0.7, 0.3), Vector3(0, 1.1, 0), _mat(Color.from_hsv(i * 0.23, 0.65, 0.85)))
		world.node(n, world.ball_mesh(0.18, 0.38), Vector3(0, 1.65, 0), _mat(Color("#d9a577")))
		world.node(n, world.ball_mesh(0.19, 0.22), Vector3(0, 1.77, 0), _mat(Color("#3a2618")))
		peds.append({"node": n, "cross": i, "state": "idle", "t": 2.0 + i * 3.0, "o": 7.0, "side": 1.0, "pos": Vector2.ZERO})

func _place(c: Dictionary) -> void:
	var s: float = fposmod(c.s, c.len)
	var pts: PackedVector2Array = c.path
	for k in (pts.size() if c.loop else pts.size() - 1):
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
	var reach: float = 9.0 if c.cruise < 15 else 24.0
	var obstacles: Array = [pos]
	# a car that has been stuck for a long time creeps past other traffic, to avoid gridlock
	if c.stuck < 8.0:
		for o in ai:
			if not is_same(o, c):
				obstacles.append(o.pos)
	for p in peds:
		if p.state == "crossing":
			obstacles.append(p.pos)
	for o in obstacles:
		var rel: Vector2 = o - c.pos
		var ahead := rel.dot(c.dir)
		if ahead > 0.5 and ahead < reach and absf(rel.cross(c.dir)) < 2.4:
			return true
	if c.cruise > 15:
		return false
	var radius: float = c.pos.length()
	if radius > 21.0 and radius < 28.0 and c.dir.dot(-c.pos.normalized()) > 0.7 and c.stuck < 8.0:
		var mine := atan2(-c.pos.y, c.pos.x)
		for o in ai:
			if o.pos.length() < 18.0 and wrapf(mine - atan2(-o.pos.y, o.pos.x), 0.0, TAU) < 1.3:
				return true
	if radius > 20.0:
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
		var blocked := _blocked(c)
		c.stuck = c.stuck + delta if blocked and c.v < 0.5 else (0.0 if c.stuck < 8.0 or c.stuck > 11.0 else c.stuck + delta)
		var target: float = 0.0 if blocked else c.cruise
		c.v = move_toward(c.v, target, delta * (24.0 if blocked else 3.0))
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
	sounds.play("clunk")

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
		"engine":
			sounds.play("clunk")
			if absf(speed) < 0.3:
				engine = not engine
		"camera":
			cockpit = not cockpit
			for n in car_roof:
				n.visible = not cockpit
			cockpit_parts.visible = cockpit
		"handbrake":
			handbrake = not handbrake
		"belt":
			belt = not belt
			sounds.play("clunk")

func on_motorway() -> bool:
	return pos.x > 168.0 and pos.x < 177.0

func speed_limit() -> int:
	if pos.x > 161.0:
		return 120
	if absf(pos.y + 120) < 8 and absf(pos.x) < 112:
		return 90
	if absf(pos.x) < 8 and pos.y > RING_OUT and pos.y < 112:
		return 30
	return 50

# Every mistake costs one point. At zero the game is over and a new one starts with 100.
func penalty(key: String, _weight: int, en: String, bn: String, wait := 4.0) -> void:
	if game_over or cooldown.get(key, -100.0) > clock:
		return
	cooldown[key] = clock + wait
	score = maxi(score - 1, 0)
	points_changed.emit(score)
	log_entries.append({"key": key, "points": -1, "en": en, "bn": bn})
	sounds.play("crash" if key in ["hit", "ped_hit"] else "penalty")
	if key in ["hit", "ped_hit"]:
		buzz(350)
	hud.flash("-1  %s\n%s" % [en, bn])
	if score == 0:
		game_over = true
		finish.call_deferred()

func buzz(ms: int) -> void:
	if settings.get("vibrate", true):
		Input.vibrate_handheld(ms)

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
	if p.x >= 161.0 and p.x <= 177.0 and (absf(p.y) <= 240 and p.x >= 168.0 or p.y >= -8.0 and p.y <= 127.0):
		return true
	if p.x >= 120.0 and p.x <= 168.0 and (absf(p.y) <= HALF + 0.6 or absf(p.y - 120.0) <= HALF + 0.6):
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
		if c.x > 176.4 and c.x < 178.6:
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
	pos.x = clampf(pos.x, -140.0, 188.0)
	if pos.x < 160.0:
		pos.y = clampf(pos.y, -140.0, 140.0)
	elif absf(pos.y) > 225.0:
		pos.y = -signf(pos.y) * 215.0
		hud.flash("The motorway practice section repeats.\nঅনুশীলনের মোটরওয়ে অংশ আবার শুরু হলো।")
	var hit := _circle_hits(pos)
	if hit != "":
		if absf(speed) > 0.5:
			if hit == "ped":
				penalty("ped_hit", -50, "You hit a pedestrian. Stop at crossings.", "পথচারীকে ধাক্কা দিয়েছেন। ক্রসিংয়ে থামতে হবে।")
			else:
				penalty("hit", -30, "Collision. Keep a safe distance and control your speed.", "সংঘর্ষ হয়েছে। নিরাপদ দূরত্ব রাখুন ও গতি নিয়ন্ত্রণ করুন।")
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
		penalty("speed", -10, "Speeding: the limit is %d km/h." % limit, "গতিসীমা পার করেছেন। সাইনের সীমার মধ্যে থাকুন।")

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
					penalty("red", -25, "Red light. Stop before the white line.", "লাল বাতি অমান্য করেছেন। সাদা দাগের আগে থামুন।")
		var inside := d < 12.0
		if inside and st.entry == null:
			st.entry = heading
		elif not inside and st.entry != null:
			var turn := wrapf(heading - st.entry, -PI, PI)
			if (turn > 1.0 and turn < 2.2 and not st.right) or (turn < -1.0 and turn > -2.2 and not st.left):
				penalty("signal", -5, "Turned without indicating. Signal before turning.", "ইন্ডিকেটর ছাড়া মোড় নিয়েছেন। ঘোরার আগে সিগন্যাল দিন।")
			st.entry = null
			st.left = false
			st.right = false

	var r := pos.length()
	var r_old := old.length()
	if r_old > RING_OUT and r <= RING_OUT:
		ring_signalled = false
		var mine := atan2(-pos.y, pos.x)
		for c in ai:
			if c.pos.length() < 18.0:
				var gap := wrapf(mine - atan2(-c.pos.y, c.pos.x), 0.0, TAU)
				if gap < 1.3:
					penalty("yield", -15, "Give way to traffic already on the roundabout.", "রাউন্ডঅ্যাবাউটের ভিতরের গাড়িকে আগে যেতে দিন।")
	if r < RING_OUT:
		ring_signalled = ring_signalled or indicator == 1
		if moving and r > RING_IN:
			var tangent := Vector2(pos.y, -pos.x) / r
			if vel.dot(tangent) < -0.6:
				penalty("ringway", -25, "Wrong way. Keep the island on your left.", "রাউন্ডঅ্যাবাউটে উল্টো দিকে যাচ্ছেন। মাঝের গোল অংশ বামে রাখুন।")
	if r_old <= RING_OUT and r > RING_OUT and not ring_signalled:
		penalty("ringsignal", -5, "Signal right before leaving a roundabout.", "রাউন্ডঅ্যাবাউট থেকে বের হওয়ার আগে ডান ইন্ডিকেটর দিন।")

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
		penalty("side", -15, "Drive on the right-hand side.", "রাস্তার ডান পাশ দিয়ে চালান।", 8.0)

	var off := not on_road(pos)
	if off and not off_road:
		penalty("off", -10, "You left the road.", "রাস্তা থেকে বের হয়ে গেছেন।")
	off_road = off

	_warn_lane(delta, vel)
	_extra_rules(old, delta, vel)

	for p in peds:
		if p.state == "idle":
			continue
		var cr: Array = CROSSINGS[p.cross]
		var before: float = (old - cr[0]).dot(cr[1])
		var after: float = (pos - cr[0]).dot(cr[1])
		if moving and signf(before) != signf(after) and absf((pos - cr[0]).cross(cr[1])) < HALF:
			penalty("zebra", -20, "Stop for pedestrians at crossings.", "ক্রসিংয়ে পথচারীর জন্য থামতে হবে।")

	dark_time = dark_time + delta if mode == "night" and moving and not lights else 0.0
	if dark_time > 3.0:
		penalty("lights", -10, "Switch your headlights on at night.", "রাতে হেডলাইট জ্বালান।", 20.0)

	if not parked and gear == "P" and handbrake and pos.distance_to(BAY) < 1.3 and absf(sin(heading)) > 0.96:
		parked = true
		log_entries.append({"key": "parked", "points": 0, "en": "Parked correctly.", "bn": "সঠিকভাবে পার্ক করেছেন।"})
		sounds.play("success")
		hud.flash("Parked correctly!\nসঠিকভাবে পার্ক করেছেন।")

func _car_near(radius: float) -> bool:
	for c in ai:
		if pos.distance_to(c.pos) < radius:
			return true
	for p in peds:
		if pos.distance_to(p.pos) < radius:
			return true
	return false

func horn() -> void:
	sounds.play("horn")
	if pos.x < 150.0 and not _car_near(15.0):
		penalty("horn", -1, "Horn used in town without danger.", "শহরের ভিতরে বিপদ ছাড়া হর্ন দেওয়া নিষেধ।")

# Seat belt, STOP sign, stopping places and motorway rules.
func _extra_rules(old: Vector2, delta: float, vel: Vector2) -> void:
	if absf(speed) > 2.0 and not belt:
		penalty("belt", -1, "Seat belt not fastened.", "সিট বেল্ট বাঁধুন।", 30.0)

	# STOP sign where the motorway exit road meets the town
	if absf(pos.y - 120.0) < HALF and pos.x > 134.0 and pos.x < 142.0 and absf(speed) < 0.3:
		stop_done = true
	if absf(pos.y - 120.0) < HALF and old.x > 134.0 and pos.x <= 134.0:
		if not stop_done:
			penalty("stop", -1, "STOP sign: you must stop completely.", "STOP সাইনে গাড়ি পুরোপুরি থামাতে হবে।")
		stop_done = false

	var r := pos.length()
	var on_crossing := false
	for cr in CROSSINGS:
		on_crossing = on_crossing or pos.distance_to(cr[0]) < 6.0
	var forbidden := (r > RING_IN and r < RING_OUT) or on_crossing or (pos.x > 168.0)
	halt_time = halt_time + delta if forbidden and absf(speed) < 0.3 and not _car_near(11.0) else 0.0
	if halt_time > 5.0:
		penalty("halt", -1, "Do not stop on a roundabout, crossing or motorway.", "রাউন্ডঅ্যাবাউট, পথচারী পারাপার বা মোটরওয়েতে থামা নিষেধ।", 10.0)

	var lane := on_motorway()
	if lane:
		if gear == "R":
			penalty("reverse", -1, "Reversing on a motorway is forbidden.", "মোটরওয়েতে রিভার্স করা নিষেধ।", 8.0)
		if vel.y < -0.5 and absf(speed) > 2.0:
			penalty("wrongway", -1, "Wrong way on the motorway!", "মোটরওয়েতে উল্টো দিকে যাচ্ছেন!")
		slow_time = slow_time + delta if absf(speed) * 3.6 < 50.0 and not _car_near(25.0) else 0.0
		if slow_time > 8.0:
			penalty("slow", -1, "Too slow: the motorway minimum is 50 km/h.", "মোটরওয়েতে ৫০ কিমি/ঘণ্টার কমে চালাবেন না।", 12.0)
		var right_free := true
		for c in ai:
			if absf(c.pos.x - 170.0) < 1.0 and absf(c.pos.y - pos.y) < 30.0:
				right_free = false
		left_lane_time = left_lane_time + delta if pos.x > 172.3 and right_free else 0.0
		if left_lane_time > 6.0:
			penalty("keepright", -1, "Keep to the right lane when it is free.", "ডান লেন খালি থাকলে ডান লেনে চলুন।", 12.0)
	else:
		slow_time = 0.0
		left_lane_time = 0.0

	# joining and leaving the motorway (southbound: joining is a move to the left)
	if lane != was_on_motorway_lane and pos.y > -8.0 and pos.y < 127.0:
		if lane:
			if indicator != -1:
				penalty("join_signal", -1, "Indicate left when joining the motorway.", "মোটরওয়েতে ওঠার সময় বাম ইন্ডিকেটর দিন।")
			for c in ai:
				var behind: float = pos.y - c.pos.y
				if absf(c.pos.x - 170.0) < 1.0 and behind > -6.0 and behind < 22.0:
					penalty("merge", -1, "Give way to motorway traffic before joining.", "মোটরওয়ের গাড়িকে আগে যেতে দিয়ে তারপর উঠুন।")
		elif indicator != 1:
			penalty("exit_signal", -1, "Indicate right when leaving the motorway.", "মোটরওয়ে থেকে বের হওয়ার সময় ডান ইন্ডিকেটর দিন।")
	was_on_motorway_lane = lane

# Beep and vibrate when the car drifts over the centre line or the edge line without an indicator,
# and vibrate for as long as it is off the road.
func _warn_lane(delta: float, vel: Vector2) -> void:
	lane_warn_time -= delta
	buzz_time -= delta
	lane_state = ""
	if absf(speed) < 1.0:
		return
	if not off_road and pos.x > 160.0:
		return
	if off_road:
		lane_state = "off"
		if buzz_time <= 0:
			buzz(300)
			buzz_time = 0.5
		return
	if indicator != 0 or hazard or pos.length() < RING_OUT + 3 or _junction_distance(pos) < 10.0:
		return
	for c in ROADS:
		for axis in [Vector2(1, 0), Vector2(0, 1)]:
			var lateral_pos := pos.y if axis.x != 0 else pos.x
			var align := vel.dot(axis)
			if absf(lateral_pos - c) < HALF + 0.6 and absf(align) > 0.8:
				var d: Vector2 = axis * signf(align)
				var rel := pos - (Vector2(pos.x, c) if axis.x != 0 else Vector2(c, pos.y))
				var side := rel.dot(Vector2(-d.y, d.x))
				if side < 0.8 or side > HALF - 0.8:
					lane_state = "lane"
	if lane_state == "lane" and lane_warn_time <= 0:
		sounds.play("lane")
		buzz(120)
		lane_warn_time = 1.0

# ---------- visuals ----------
func _update_visuals(delta: float) -> void:
	car.position = Vector3(pos.x, 0, pos.y)
	car.rotation.y = -heading
	var blink := fmod(clock, 0.8) < 0.4
	if (indicator != 0 or hazard) and blink != tick_on:
		sounds.play("tick")
	tick_on = blink
	cockpit_wheel.rotation.z = -steer * 3.0
	sounds.update_drive(engine and fuel > 0, absf(speed), throttle, brake, lane_state == "off")
	for i in 2:
		var on := blink and (hazard or indicator == (-1 if i == 0 else 1))
		for b in blinkers[i]:
			b.visible = on
	for entry in light_mats:
		var state := light_state(entry[1])
		var colors := [Color.RED, Color.ORANGE, Color.GREEN]
		for k in 3:
			var on := state == k
			entry[0][k].set_shader_parameter("color", colors[k] if on else Color(0.15, 0.15, 0.15))
	if mode == "night":
		var f := forward()
		var nose := pos + f * 1.5
		for m in world.materials:
			m.set_shader_parameter("head", Vector4(nose.x, nose.y, f.x, f.y))
			m.set_shader_parameter("lamps", 1.0 if lights else 0.0)
	_update_camera(delta)

func _update_camera(delta: float) -> void:
	var f := forward()
	var f3 := Vector3(f.x, 0, f.y)
	var here := Vector3(pos.x, 0, pos.y)
	if cockpit:
		var left := Vector3(f.y, 0, -f.x)
		camera.position = here + Vector3(0, 1.72, 0) + left * 0.35
		camera.rotation = Vector3(-0.07, -heading, 0)
		camera.fov = 78
	else:
		var want := here - f3 * 9.5 + Vector3(0, 5.0, 0)
		camera.position = camera.position.lerp(want, minf(1.0, delta * 6.0))
		camera.look_at(here + f3 * 4.0 + Vector3(0, 0.8, 0))
		camera.fov = 68

func finish() -> void:
	finished.emit(score, log_entries, distance)

func self_test() -> bool:
	var ok := true
	# drive forward through the real input path
	pos = Vector2(3, 100)
	heading = 0.0
	belt = true
	for c in ai:
		c.s = 0.0 if not c.loop else c.s
	brake = 1.0
	set_gear("D")
	brake = 0.0
	handbrake = false
	throttle = 1.0
	var start := pos
	for i in 90:
		_physics_process(1.0 / 60.0)
	if Hud.tilt_steer(Vector3(3, -9, 0), 0.0, false) <= 0.0 or Hud.tilt_steer(Vector3(-3, -9, 0), 0.0, false) >= 0.0:
		print("SMOKE FAIL tilt steering sign")
		ok = false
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
	# drifting towards the centre line must warn, leaving the road must be detected
	heading = 0.0
	indicator = 0
	pos = Vector2(0.3, 80)
	speed = 5.0
	off_road = false
	_warn_lane(0.1, forward())
	if lane_state != "lane":
		print("SMOKE FAIL no lane warning in ", mode)
		ok = false
	pos = Vector2(15, 100)
	_check_rules(pos, 0.1)
	if lane_state != "off":
		print("SMOKE FAIL off road not detected in ", mode)
		ok = false
	# joining the motorway without signalling, right in front of a car
	indicator = 0
	was_on_motorway_lane = false
	cooldown.clear()
	ai.append({"pos": Vector2(170, 40), "dir": Vector2(0, 1)})
	pos = Vector2(169, 48)
	_extra_rules(Vector2(167, 46), 0.1, Vector2(0, 1))
	ai.pop_back()
	for key in ["merge", "join_signal"]:
		if not log_entries.any(func(e): return e.key == key):
			print("SMOKE FAIL no ", key, " penalty in ", mode)
			ok = false
	stop_done = false
	pos = Vector2(133.5, 117)
	_extra_rules(Vector2(134.5, 117), 0.1, Vector2(-1, 0))
	if not log_entries.any(func(e): return e.key == "stop"):
		print("SMOKE FAIL no stop penalty")
		ok = false
	cockpit = false
	toggle("camera")
	toggle("lights")
	return ok
