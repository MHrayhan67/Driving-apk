extends Node3D

# Builds the scenery. Static geometry is merged per material to keep draw calls low.
const SHADER = preload("res://scripts/world.gdshader")
enum { PLAIN, ASPHALT, COBBLE, FACADE, ROOF, AZULEJO, GRASS, SKY }

var night := false
var materials: Array = []
var _batches := {}
var rng := RandomNumberGenerator.new()

func mat(color: Color, style := PLAIN, glow := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("style", style)
	m.set_shader_parameter("glow", 1.0 if glow else 0.0)
	m.set_shader_parameter("night", 1.0 if night else 0.0)
	materials.append(m)
	return m

func box_mesh(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m

func cyl_mesh(top: float, bottom: float, height: float, sides := 10) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = sides
	m.rings = 1
	return m

func ball_mesh(radius: float, height: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 10
	m.rings = 5
	return m

# A block whose top can be smaller than its bottom: roofs, car cabins, hills.
func taper_mesh(bw: float, bl: float, tw: float, tl: float, h: float, shift := 0.0) -> ArrayMesh:
	var v := [
		Vector3(-bw / 2, 0, -bl / 2), Vector3(bw / 2, 0, -bl / 2), Vector3(bw / 2, 0, bl / 2), Vector3(-bw / 2, 0, bl / 2),
		Vector3(-tw / 2, h, -tl / 2 + shift), Vector3(tw / 2, h, -tl / 2 + shift), Vector3(tw / 2, h, tl / 2 + shift), Vector3(-tw / 2, h, tl / 2 + shift)]
	var faces := [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
	var middle := Vector3(0, h / 2, 0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in faces:
		for tri in [[f[0], f[1], f[2]], [f[0], f[2], f[3]]]:
			var a: Vector3 = v[tri[0]]
			var b: Vector3 = v[tri[1]]
			var c: Vector3 = v[tri[2]]
			var normal := (c - a).cross(b - a)
			if normal.length() < 0.0001:
				continue
			if normal.dot((a + b + c) / 3.0 - middle) < 0:
				var swap := b
				b = c
				c = swap
				normal = -normal
			for p in [a, b, c]:
				st.set_normal(normal.normalized())
				st.set_uv(Vector2.ZERO)
				st.add_vertex(p)
	st.index()
	return st.commit()

func node(parent: Node3D, mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = at
	parent.add_child(mi)
	return mi

func add(mesh: Mesh, at: Vector3, color: Color, style := PLAIN, glow := false, yaw := 0.0) -> void:
	var key := "%s/%d/%s" % [color.to_html(), style, glow]
	if not _batches.has(key):
		var st := SurfaceTool.new()
		_batches[key] = [st, mat(color, style, glow)]
	_batches[key][0].append_from(mesh, 0, Transform3D(Basis(Vector3.UP, yaw), at))

func box(size: Vector3, at: Vector3, color: Color, style := PLAIN, glow := false) -> void:
	add(box_mesh(size), at, color, style, glow)

func commit() -> void:
	for key in _batches:
		node(self, _batches[key][0].commit(), Vector3.ZERO, _batches[key][1])
	_batches.clear()

# ---------- Portuguese scenery ----------
const WALLS := ["#f7f3e8", "#f2c14e", "#e9a6a0", "#a9c9e0", "#f4efe2", "#e8b77a", "#bcd8b8", "#f7f3e8"]
const ROOFS := ["#b5523b", "#a8442f", "#c0663f"]

func sky() -> void:
	var m := ball_mesh(1100, 2200)
	m.radial_segments = 24
	m.rings = 14
	m.flip_faces = true
	node(self, m, Vector3.ZERO, mat(Color.WHITE, SKY))

func house(center: Vector3, w: float, l: float, h: float) -> void:
	var wall := Color(WALLS[rng.randi() % WALLS.size()])
	var tiled := rng.randf() < 0.28
	if tiled:
		wall = Color("#2f6fa8") if rng.randf() < 0.6 else Color("#3d8c7a")
	add(box_mesh(Vector3(w, h, l)), center + Vector3(0, h / 2, 0), wall, AZULEJO if tiled else FACADE)
	box(Vector3(w + 0.3, 0.25, l + 0.3), center + Vector3(0, h + 0.1, 0), Color("#efe8da"))
	var ridge := taper_mesh(w + 0.6, l + 0.6, 0.15 if w < l else w * 0.45, l * 0.45 if w < l else 0.15, 2.0)
	add(ridge, center + Vector3(0, h + 0.2, 0), Color(ROOFS[rng.randi() % ROOFS.size()]), ROOF)
	box(Vector3(0.6, 1.4, 0.6), center + Vector3(w * 0.22, h + 1.6, l * 0.22), Color("#f4efe2"))

func block(x: float, z: float) -> void:
	box(Vector3(20, 0.12, 20), Vector3(x, -0.05, z), Color("#bfb6a4"), COBBLE)
	for dx in [-5.0, 5.0]:
		for dz in [-5.0, 5.0]:
			house(Vector3(x + dx, 0, z + dz), 9.8, 9.8, rng.randf_range(5.8, 11.5))

func tree(at: Vector3, kind: int) -> void:
	var s := rng.randf_range(0.8, 1.25)
	add(cyl_mesh(1.5 * s, 1.5 * s, 0.02, 8), at + Vector3(0.4, -0.06, 0.3), Color("#40642e"))
	if kind == 0:  # stone pine (pinheiro-manso)
		add(cyl_mesh(0.18, 0.3, 4.6 * s, 6), at + Vector3(0, 2.3 * s, 0), Color("#7a5236"))
		add(ball_mesh(2.6 * s, 2.2 * s), at + Vector3(0, 5.0 * s, 0), Color("#35632f"))
	elif kind == 1:  # olive
		add(cyl_mesh(0.2, 0.34, 1.6 * s, 6), at + Vector3(0, 0.8 * s, 0), Color("#6d5a45"))
		add(ball_mesh(1.5 * s, 2.4 * s), at + Vector3(0, 2.4 * s, 0), Color("#7f9465"))
	elif kind == 2:  # palm
		add(cyl_mesh(0.18, 0.3, 6.0 * s, 8), at + Vector3(0, 3.0 * s, 0), Color("#8a6a45"))
		for i in 6:
			var a := i * TAU / 6
			add(taper_mesh(0.8, 3.2, 0.1, 2.2, 0.15), at + Vector3(sin(a) * 1.4, 6.0 * s - 0.2, cos(a) * 1.4), Color("#3f8a3a"), PLAIN, false, a)
	else:  # cypress
		add(cyl_mesh(0.05, 0.9 * s, 6.0 * s, 8), at + Vector3(0, 3.0 * s, 0), Color("#2c4f2c"))

func street_lamp(at: Vector3, toward: Vector2) -> void:
	add(cyl_mesh(0.07, 0.11, 4.6, 6), at + Vector3(0, 2.3, 0), Color("#1f2a2a"))
	box(Vector3(0.5 + absf(toward.x) * 0.9, 0.1, 0.5 + absf(toward.y) * 0.9), at + Vector3(toward.x * 0.6, 4.6, toward.y * 0.6), Color("#1f2a2a"))
	box(Vector3(0.36, 0.4, 0.36), at + Vector3(toward.x, 4.35, toward.y), Color("#ffe9a8"), PLAIN, night)

func church(at: Vector3) -> void:
	add(box_mesh(Vector3(11, 9, 14)), at + Vector3(0, 4.5, 0), Color("#f7f3e8"), FACADE)
	add(taper_mesh(11.6, 14.6, 0.2, 14.6, 3.5), at + Vector3(0, 9, 0), Color("#a8442f"), ROOF)
	for x in [-6.6, 6.6]:
		box(Vector3(3.4, 15, 3.4), at + Vector3(x, 7.5, 5.4), Color("#f7f3e8"))
		box(Vector3(1.4, 2.0, 3.5), at + Vector3(x, 12.8, 5.4), Color("#3a3f45"))
		box(Vector3(3.8, 0.3, 3.8), at + Vector3(x, 15.1, 5.4), Color("#d8cfbb"))
		add(taper_mesh(3.4, 3.4, 0.2, 0.2, 3.2), at + Vector3(x, 15.2, 5.4), Color("#a8442f"), ROOF)

func tram(at: Vector3) -> void:
	var yellow := Color("#f5c000")
	box(Vector3(2.4, 1.3, 7.4), at + Vector3(0, 1.05, 0), yellow)
	box(Vector3(2.32, 1.0, 7.0), at + Vector3(0, 2.2, 0), Color("#24384a"))
	for z in [-3.4, -1.7, 0.0, 1.7, 3.4]:
		box(Vector3(2.4, 1.0, 0.18), at + Vector3(0, 2.2, z), yellow)
	box(Vector3(2.45, 0.45, 7.5), at + Vector3(0, 2.92, 0), Color("#f7f3e8"))
	box(Vector3(1.8, 0.3, 6.0), at + Vector3(0, 3.28, 0), Color("#d8cfbb"))
	for z in [-2.6, 2.6]:
		box(Vector3(1.9, 0.5, 1.4), at + Vector3(0, 0.25, z), Color("#1a1a1a"))
	for z in [-5.0, 5.0]:
		pass
	for x in [-0.7, 0.7]:
		box(Vector3(0.1, 0.05, 30), at + Vector3(x, 0.0, 0), Color("#6b6f73"))

func bench(at: Vector3) -> void:
	box(Vector3(2.0, 0.12, 0.6), at + Vector3(0, 0.5, 0), Color("#8a5a32"))
	box(Vector3(2.0, 0.6, 0.1), at + Vector3(0, 0.9, 0.3), Color("#8a5a32"))
	for x in [-0.8, 0.8]:
		box(Vector3(0.1, 0.5, 0.5), at + Vector3(x, 0.25, 0), Color("#222222"))

func cafe(at: Vector3) -> void:
	for i in 4:
		var p := at + Vector3((i % 2) * 3.0, 0, (i / 2) * 3.0)
		add(cyl_mesh(0.04, 0.04, 2.2, 5), p + Vector3(0, 1.1, 0), Color("#dddddd"))
		add(cyl_mesh(0.05, 1.3, 0.5, 8), p + Vector3(0, 2.4, 0), Color("#c8102e") if i % 2 == 0 else Color("#046a38"))
		add(cyl_mesh(0.45, 0.45, 0.06, 8), p + Vector3(0, 0.8, 0), Color("#e8e8e8"))

func countryside() -> void:
	for i in 70:
		var a := i * TAU / 70 + rng.randf_range(-0.03, 0.03)
		var at := Vector3(cos(a), 0, sin(a)) * rng.randf_range(188, 235)
		if at.x > 150 and at.x < 196:
			continue
		tree(at, [0, 0, 1, 3][rng.randi() % 4])
	for i in 28:
		var a := i * TAU / 28
		var at := Vector3(cos(a), 0, sin(a)) * rng.randf_range(760, 860)
		var w := rng.randf_range(220, 330)
		# keep the hills well away from the motorway
		if absf(at.x - 175) < w / 2 + 70:
			continue
		add(taper_mesh(w, w, w * 0.15, w * 0.15, rng.randf_range(45, 100)), at + Vector3(0, -1, 0), Color("#6f8f5a") if i % 2 == 0 else Color("#8a9a62"), GRASS, false, -a)
	for i in 26:
		var a := i * TAU / 26 + 0.07
		var at := Vector3(cos(a), 0, sin(a)) * rng.randf_range(160, 180)
		if at.x > 145 and at.x < 200:
			continue
		house(at, rng.randf_range(6, 9), rng.randf_range(6, 9), rng.randf_range(3.5, 6.5))

func motorway_scenery() -> void:
	for k in range(-590, 591, 13):
		tree(Vector3(197 + rng.randf_range(0, 12), 0, k), [0, 0, 1, 3][rng.randi() % 4])
		if absi(k) > 150:
			tree(Vector3(151 - rng.randf_range(0, 12), 0, k), [0, 0, 2, 3][rng.randi() % 4])
	for k in range(-560, 561, 70):
		house(Vector3(228 + rng.randf_range(0, 25), 0, k), 9, 11, rng.randf_range(4, 7))
		if absi(k) > 180:
			house(Vector3(122 - rng.randf_range(0, 25), 0, k + 30), 9, 11, rng.randf_range(4, 7))
	for k in range(-600, 601, 90):
		for x in [118.0, 262.0]:
			add(taper_mesh(90, 120, 20, 30, 22), Vector3(x + (x - 175) * 0.7, -1, k), Color("#7e9658"), GRASS)
	for z in [-330.0, 330.0]:  # road bridges
		box(Vector3(46, 1.0, 9), Vector3(177.5, 7.0, z), Color("#c9c2b4"))
		box(Vector3(46, 0.9, 0.3), Vector3(177.5, 7.9, z - 4.4), Color("#8f959b"))
		box(Vector3(46, 0.9, 0.3), Vector3(177.5, 7.9, z + 4.4), Color("#8f959b"))
		for x in [160.0, 177.5, 195.0]:
			box(Vector3(1.0, 7.0, 6), Vector3(x, 3.5, z), Color("#b7b0a2"))

# The player car and the traffic cars.
func car_model(parent: Node3D, color: Color) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	var paint := mat(color)
	var shine := mat(color.lightened(0.18))
	var glass := mat(Color("#1b2f45"))
	var dark := mat(Color("#101113"))
	var chrome := mat(Color("#d5dade"))
	node(n, box_mesh(Vector3(2.1, 0.02, 4.55)), Vector3(0, 0.03, 0), mat(Color("#232427")))
	node(n, box_mesh(Vector3(1.86, 0.4, 4.2)), Vector3(0, 0.56, 0), paint)
	node(n, box_mesh(Vector3(1.94, 0.14, 3.4)), Vector3(0, 0.36, 0), dark)
	node(n, taper_mesh(1.86, 4.2, 1.6, 3.75, 0.2), Vector3(0, 0.76, 0), shine)
	var cabin := node(n, taper_mesh(1.6, 2.4, 1.3, 1.15, 0.5, 0.2), Vector3(0, 0.95, 0.2), glass)
	var roof := node(n, taper_mesh(1.34, 1.2, 1.16, 0.95, 0.08), Vector3(0, 1.45, 0.4), paint)
	n.set_meta("roof", [cabin, roof])
	node(n, box_mesh(Vector3(0.22, 0.015, 1.4)), Vector3(0, 0.965, -1.15), chrome)
	node(n, box_mesh(Vector3(1.7, 0.06, 0.34)), Vector3(0, 1.12, 1.9), dark)
	for x in [-0.6, 0.6]:
		node(n, box_mesh(Vector3(0.1, 0.16, 0.2)), Vector3(x, 1.02, 1.9), dark)
	for x in [-0.86, 0.86]:
		for z in [-1.38, 1.38]:
			for part in [[0.4, 0.27, dark], [0.25, 0.29, chrome], [0.08, 0.31, dark]]:
				var w := node(n, cyl_mesh(part[0], part[0], part[1], 18), Vector3(x, 0.4, z), part[2])
				w.rotation.z = PI / 2
		node(n, box_mesh(Vector3(0.22, 0.13, 0.12)), Vector3(x * 1.14, 1.03, -0.8), paint)
	for x in [-0.62, 0.62]:
		node(n, box_mesh(Vector3(0.46, 0.12, 0.06)), Vector3(x, 0.7, -2.11), mat(Color("#fff8d6"), PLAIN, true))
		node(n, box_mesh(Vector3(0.5, 0.12, 0.06)), Vector3(x, 0.72, 2.11), mat(Color("#d01212"), PLAIN, true))
	node(n, box_mesh(Vector3(0.56, 0.16, 0.04)), Vector3(0, 0.55, 2.12), mat(Color("#f4f4f4"), PLAIN, true))
	node(n, box_mesh(Vector3(0.9, 0.2, 0.05)), Vector3(0, 0.52, -2.12), dark)
	return n
