extends Node

# All sounds are synthesised at start-up, so no audio files are needed.
const RATE := 22050
var enabled := true
var players := {}
var base_volume := {}
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 3
	_add("click", 0.05, -10.0, false, func(t, _i): return sin(TAU * (900.0 + 9000.0 * t) * t) * (1.0 - t / 0.05))
	_add("music", 8.0, -17.0, true, func(t, _i):
		var bar := int(t / 2.0) % 4
		var root: float = [110.0, 87.31, 130.81, 98.0][bar]
		var beat := fmod(t, 0.5)
		var step: int = int(t * 8.0) % 4
		var arp: float = root * [4.0, 5.0, 6.0, 8.0][step] * (0.944 if bar == 0 and step == 1 else 1.0)
		return 0.5 * sin(TAU * 55.0 * beat * (1.0 + 2.0 * exp(-beat * 30.0))) * exp(-beat * 12.0) + 0.22 * sin(TAU * root * t) + 0.12 * sin(TAU * arp * t) * exp(-fmod(t, 0.125) * 14.0))
	_add("engine", 0.4, -13.0, true, func(t, _i): return 0.45 * sin(TAU * 55 * t) + 0.3 * sin(TAU * 110 * t) + 0.18 * sin(TAU * 165 * t + sin(TAU * 27.5 * t)) + 0.06 * rng.randf_range(-1, 1))
	_add("brake", 0.5, -15.0, true, func(t, _i): return 0.25 * sin(TAU * 2400 * t + 2.0 * sin(TAU * 8 * t)) + 0.2 * rng.randf_range(-1, 1))
	_add("rumble", 0.5, -5.0, true, func(t, _i): return (0.5 * sin(TAU * 40 * t) + 0.5 * rng.randf_range(-1, 1)) * (0.6 + 0.4 * sin(TAU * 14 * t)))
	_add("lane", 0.3, -6.0, false, func(t, _i): return 0.6 * sin(TAU * 880 * t) if fmod(t, 0.15) < 0.09 else 0.0)
	_add("tick", 0.03, -8.0, false, func(t, _i): return sin(TAU * 1500 * t) * (1.0 - t / 0.03))
	_add("crash", 0.5, -2.0, false, func(t, _i): return rng.randf_range(-1, 1) * exp(-t * 9.0))
	_add("penalty", 0.4, -8.0, false, func(t, _i): return 0.6 * sin(TAU * (660.0 if t < 0.2 else 440.0) * t))
	_add("success", 0.45, -6.0, false, func(t, _i): return 0.6 * sin(TAU * [523.0, 659.0, 784.0][mini(2, int(t / 0.15))] * t))
	_add("horn", 0.6, -4.0, false, func(t, _i): return 0.45 * (sin(TAU * 420 * t) + sin(TAU * 520 * t)))
	_add("clunk", 0.08, -6.0, false, func(t, _i): return (sin(TAU * 130 * t) + 0.4 * rng.randf_range(-1, 1)) * exp(-t * 45.0))

func _add(key: String, seconds: float, volume: float, loop: bool, wave: Callable) -> void:
	var count := int(seconds * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var v: float = wave.call(float(i) / RATE, i)
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 30000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = count
	var p := AudioStreamPlayer.new()
	p.stream = wav
	p.volume_db = volume
	add_child(p)
	players[key] = p
	base_volume[key] = volume

func play(key: String) -> void:
	if enabled:
		players[key].play()

func set_volume(amount: float) -> void:
	enabled = amount > 0.01
	for key in players:
		players[key].volume_db = base_volume[key] + linear_to_db(maxf(amount, 0.01))

func stop_loops() -> void:
	for key in ["engine", "brake", "rumble"]:
		players[key].stop()

func _loop(key: String, on: bool) -> void:
	var p: AudioStreamPlayer = players[key]
	if on and enabled and not p.playing:
		p.play()
	elif not on and p.playing:
		p.stop()

func update_drive(running: bool, speed: float, throttle: float, brake: float, off_road: bool) -> void:
	_loop("engine", running)
	players["engine"].pitch_scale = 0.85 + fmod(speed, 9.0) / 14.0 + speed / 40.0 + throttle * 0.25
	_loop("brake", brake > 0.4 and speed > 3.0)
	_loop("rumble", off_road)
