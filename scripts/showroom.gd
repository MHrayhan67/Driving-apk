extends Node3D

# The turning car behind the main menu and in the garage.
const World = preload("res://scripts/world.gd")
var car: Node3D
var world: Node3D

func setup(color: Color) -> void:
	world = World.new()
	add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#070d1a")
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	world.node(self, world.cyl_mesh(3.6, 3.9, 0.3, 48), Vector3(0, -0.2, 0), world.mat(Color("#16294a")))
	world.node(self, world.cyl_mesh(3.3, 3.3, 0.04, 48), Vector3(0, -0.04, 0), world.mat(Color("#0c1830")))
	var glow: ShaderMaterial = world.mat(Color("#19d3ff"), World.PLAIN, true)
	for i in 48:
		var a := i * TAU / 48
		world.node(self, world.box_mesh(Vector3(0.28, 0.05, 0.08)), Vector3(sin(a) * 3.55, -0.02, cos(a) * 3.55), glow).rotation.y = a
	for i in 9:
		var strip: ShaderMaterial = world.mat(Color("#19d3ff") if i % 2 == 0 else Color("#ff7a18"), World.PLAIN, true)
		world.node(self, world.box_mesh(Vector3(0.12, 4.0 + (i % 3) * 1.4, 0.12)), Vector3(-12 + i * 3.0, 1.6, -9), strip)
	set_color(color)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.7, 7.4)
	cam.rotation.x = -0.25
	cam.fov = 52
	add_child(cam)
	cam.current = true

func set_color(color: Color) -> void:
	var yaw := 0.7
	if car != null:
		yaw = car.rotation.y
		remove_child(car)
		car.queue_free()
	car = world.car_model(self, color)
	car.rotation.y = yaw

func _process(delta: float) -> void:
	car.rotation.y += delta * 0.35
