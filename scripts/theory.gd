extends Control

# Unofficial practice questions written for this app. Not IMT exam questions.
# [topic, level 1-3, PT, EN, [[PT, EN]...], correct index, Bangla explanation]
const Q := [
["Velocidade", 1, "Limite geral de um ligeiro de passageiros dentro das localidades?", "General limit for a passenger car inside towns?", [["30 km/h","30"],["50 km/h","50"],["70 km/h","70"]], 1, "শহর বা লোকালয়ের ভিতরে সাধারণ সর্বোচ্চ গতি ৫০ কিমি/ঘণ্টা (সাইনে অন্য কিছু না থাকলে)।"],
["Velocidade", 1, "Limite geral na autoestrada para um ligeiro sem reboque?", "General motorway limit for a car without trailer?", [["100 km/h","100"],["120 km/h","120"],["130 km/h","130"]], 1, "অটোএস্ত্রাদায় ট্রেলার ছাড়া হালকা গাড়ির সর্বোচ্চ গতি ১২০।"],
["Velocidade", 2, "Fora das localidades, nas restantes vias, o limite geral é:", "Outside towns, on ordinary roads, the general limit is:", [["80 km/h","80"],["90 km/h","90"],["100 km/h","100"]], 1, "লোকালয়ের বাইরের সাধারণ রাস্তায় সর্বোচ্চ ৯০।"],
["Autoestrada", 2, "Velocidade mínima na autoestrada:", "Minimum speed on a motorway:", [["40 km/h","40"],["50 km/h","50"],["70 km/h","70"]], 1, "অটোএস্ত্রাদায় ৫০ কিমি/ঘণ্টার কমে চালানো যায় না (যানজট ইত্যাদি ছাড়া)।"],
["Autoestrada", 1, "Na autoestrada é permitido fazer marcha atrás?", "May you reverse on a motorway?", [["Sim, na berma","Yes, on the shoulder"],["Não","No"],["Sim, até à saída","Yes, up to the exit"]], 1, "অটোএস্ত্রাদায় রিভার্স করা নিষিদ্ধ। এক্সিট মিস করলে পরের এক্সিট দিয়ে বের হোন।"],
["Álcool", 1, "Taxa de álcool a partir da qual um condutor comum está sob influência:", "Alcohol level at which an ordinary driver is over the limit:", [["0,2 g/l","0.2 g/l"],["0,5 g/l","0.5 g/l"],["0,8 g/l","0.8 g/l"]], 1, "সাধারণ চালকের জন্য ০.৫ গ্রাম/লিটার বা তার বেশি হলে অপরাধ।"],
["Álcool", 2, "Limite para condutores em regime probatório:", "Limit for probationary drivers:", [["0,0 g/l","0.0"],["0,2 g/l","0.2"],["0,5 g/l","0.5"]], 1, "নতুন চালক (প্রথম তিন বছর) এবং পেশাদার চালকদের সীমা ০.২।"],
["Álcool", 3, "Conduzir com 1,2 g/l ou mais é:", "Driving with 1.2 g/l or more is:", [["Contraordenação leve","A minor offence"],["Contraordenação grave","A serious offence"],["Crime","A crime"]], 2, "১.২ গ্রাম/লিটার বা তার বেশি হলে সেটা ফৌজদারি অপরাধ।"],
["Prioridade", 1, "Num cruzamento sem sinalização, cede passagem aos veículos:", "At an unsigned junction you give way to vehicles from:", [["Da esquerda","The left"],["Da direita","The right"],["Mais rápidos","Faster ones"]], 1, "সাইন না থাকলে ডান দিক থেকে আসা গাড়িকে আগে যেতে দিতে হয়।"],
["Prioridade", 1, "Este sinal obriga a:", "This sign requires you to:", [["Parar e ceder passagem","Stop and give way"],["Abrandar apenas","Only slow down"],["Apitar","Sound the horn"]], 0, "STOP সাইনে গাড়ি পুরোপুরি থামাতে হবে, তারপর অন্যদের যেতে দিয়ে এগোবেন।", "stop"],
["Prioridade", 1, "Este sinal significa:", "This sign means:", [["Cedência de passagem","Give way"],["Perigo de obras","Road works"],["Sentido proibido","No entry"]], 0, "উল্টো ত্রিভুজ মানে অন্যদের আগে যেতে দিন।", "yield"],
["Sinais", 1, "Este sinal indica:", "This sign indicates:", [["Sentido proibido","No entry"],["Estacionamento proibido","No parking"],["Fim de prioridade","End of priority"]], 0, "লাল গোলের ভিতরে সাদা দাগ মানে এই দিক দিয়ে ঢোকা নিষেধ।", "noentry"],
["Sinais", 2, "Este sinal proíbe:", "This sign prohibits:", [["Parar e estacionar","Stopping and parking"],["Apenas estacionar","Parking only"],["Ultrapassar","Overtaking"]], 1, "নীল গোলে একটি লাল দাগ মানে পার্কিং নিষেধ। দুটি দাগ (ক্রস) হলে থামাও নিষেধ।", "noparking"],
["Sinais", 1, "Este sinal indica:", "This sign indicates:", [["Rotunda obrigatória","Mandatory roundabout"],["Inversão de marcha","U-turn"],["Curva perigosa","Dangerous bend"]], 0, "তীরসহ নীল গোল মানে সামনে রাউন্ডঅ্যাবাউট, তীরের দিকে ঘুরতে হবে।", "roundabout"],
["Rotundas", 1, "Ao entrar numa rotunda deve:", "When entering a roundabout you must:", [["Ceder passagem a quem nela circula","Give way to traffic already on it"],["Ter prioridade","Take priority"],["Parar sempre","Always stop"]], 0, "রাউন্ডঅ্যাবাউটের ভিতরে থাকা গাড়ির অগ্রাধিকার।"],
["Rotundas", 2, "Quando deve sinalizar à direita numa rotunda?", "When do you signal right on a roundabout?", [["Ao entrar, sempre","Always on entry"],["Depois de passar a saída anterior à sua","After passing the exit before yours"],["Não se sinaliza","Never"]], 1, "আপনার বের হওয়ার রাস্তার আগের এক্সিট পার হলেই ডান ইন্ডিকেটর দিন।"],
["Rotundas", 3, "Para sair na terceira saída, deve evitar:", "To take the third exit, you should avoid:", [["A via da direita até passar a saída anterior","The right lane until past the previous exit"],["As vias interiores","Inner lanes"],["Sinalizar","Signalling"]], 0, "পরের এক্সিটেই বের না হলে সবচেয়ে ডানের (বাইরের) লেন ব্যবহার করবেন না।"],
["Estacionamento", 2, "É proibido parar antes de uma passagem de peões a menos de:", "Stopping is banned before a pedestrian crossing within:", [["3 m","3 m"],["5 m","5 m"],["10 m","10 m"]], 1, "পথচারী পারাপারের আগে ৫ মিটারের মধ্যে থামা বা পার্ক করা নিষেধ।"],
["Estacionamento", 1, "É permitido parar numa rotunda?", "May you stop on a roundabout?", [["Sim","Yes"],["Não","No"],["Só à noite","Only at night"]], 1, "রাউন্ডঅ্যাবাউট, ব্রিজ ও টানেলে থামা বা পার্ক করা নিষেধ।"],
["Ultrapassagem", 1, "Em regra, a ultrapassagem faz-se:", "As a rule, overtaking is done:", [["Pela esquerda","On the left"],["Pela direita","On the right"],["Por qualquer lado","Either side"]], 0, "পর্তুগালে গাড়ি ডান পাশে চলে, তাই ওভারটেক বাম দিক দিয়ে।"],
["Ultrapassagem", 2, "Pode ultrapassar imediatamente antes de uma passagem de peões?", "May you overtake just before a pedestrian crossing?", [["Sim","Yes"],["Não","No"],["Se apitar","If you sound the horn"]], 1, "ক্রসিংয়ের ঠিক আগে বা ক্রসিংয়ে ওভারটেক করা যাবে না।"],
["Peões", 1, "Ao aproximar-se de uma passagem com peões a atravessar:", "Approaching a crossing with people on it you must:", [["Apitar e passar","Honk and pass"],["Abrandar e, se necessário, parar","Slow and stop if needed"],["Contornar os peões","Steer around them"]], 1, "গতি কমান, দরকার হলে থামুন এবং পথচারীকে আগে যেতে দিন।"],
["Segurança", 2, "Profundidade mínima do relevo dos pneus de um ligeiro:", "Minimum tyre tread depth for a car:", [["1,0 mm","1.0 mm"],["1,6 mm","1.6 mm"],["3,0 mm","3.0 mm"]], 1, "টায়ারের খাঁজের গভীরতা অন্তত ১.৬ মিমি থাকতে হবে।"],
["Segurança", 2, "O triângulo de pré-sinalização coloca-se atrás do veículo a pelo menos:", "The warning triangle goes behind the car at least:", [["10 m","10 m"],["30 m","30 m"],["200 m","200 m"]], 1, "গাড়ির অন্তত ৩০ মিটার পেছনে ত্রিভুজ রাখুন এবং রিফ্লেক্টিভ জ্যাকেট পরুন।"],
["Segurança", 1, "O cinto de segurança é obrigatório:", "Seat belts are compulsory:", [["Só à frente","Front only"],["Em todos os lugares com cinto","In every seat fitted with one"],["Só na autoestrada","Motorways only"]], 1, "যেসব সিটে বেল্ট আছে, সবাইকে পরতে হবে।"],
]

# English explanations, in the same order as Q.
const WHY := [
"In built-up areas the general limit is 50 km/h unless a sign says otherwise.",
"A car without a trailer may do up to 120 km/h on a motorway.",
"On ordinary roads outside towns the general limit is 90 km/h.",
"You may not drive below 50 km/h on a motorway unless traffic or conditions require it.",
"Reversing on a motorway is forbidden. Continue to the next exit.",
"For ordinary drivers, 0.5 g/l or more counts as driving under the influence.",
"Probationary (first three years) and professional drivers are limited to 0.2 g/l.",
"At 1.2 g/l or more, drink driving is a criminal offence.",
"With no signs, priority goes to the vehicle coming from the right.",
"At a STOP sign you must come to a full stop and give way.",
"An inverted triangle means give way.",
"A red disc with a white bar means you may not enter from this side.",
"One red bar on blue bans parking; a red cross also bans stopping.",
"A blue disc with arrows marks a roundabout; follow the arrows.",
"Vehicles already on the roundabout have priority.",
"Signal right once you have passed the exit before yours.",
"Stay out of the outer lane unless you are taking the next exit.",
"No stopping or parking within 5 m before a pedestrian crossing.",
"Stopping and parking are banned on roundabouts, bridges and in tunnels.",
"Traffic keeps right in Portugal, so you overtake on the left.",
"Never overtake on or just before a pedestrian crossing.",
"Slow down, stop if necessary and let pedestrians cross.",
"Car tyres need at least 1.6 mm of tread.",
"Place the triangle at least 30 m behind the car and wear a reflective vest.",
"Everyone in a seat fitted with a belt must wear it.",
]
# Bangla translation of each question, in the same order as Q.
const BNQ := [
"লোকালয়ের ভিতরে প্রাইভেট গাড়ির সাধারণ গতিসীমা কত?",
"ট্রেলার ছাড়া গাড়ির জন্য মোটরওয়ের সাধারণ গতিসীমা কত?",
"লোকালয়ের বাইরে সাধারণ রাস্তায় গতিসীমা কত?",
"মোটরওয়েতে সর্বনিম্ন গতি কত?",
"মোটরওয়েতে কি রিভার্স করা যায়?",
"সাধারণ চালক রক্তে কত অ্যালকোহল থাকলে প্রভাবিত ধরা হয়?",
"নতুন (প্রবেশনারি) চালকের অ্যালকোহল সীমা কত?",
"১.২ গ্রাম/লিটার বা বেশি নিয়ে গাড়ি চালানো কী?",
"সাইনবিহীন মোড়ে কোন দিকের গাড়িকে আগে যেতে দেবেন?",
"এই সাইন আপনাকে কী করতে বলে?",
"এই সাইনের অর্থ কী?",
"এই সাইন কী বোঝায়?",
"এই সাইন কী নিষেধ করে?",
"এই সাইন কী বোঝায়?",
"রাউন্ডঅ্যাবাউটে ঢোকার সময় কী করবেন?",
"রাউন্ডঅ্যাবাউটে কখন ডান ইন্ডিকেটর দেবেন?",
"তৃতীয় এক্সিট দিয়ে বের হতে হলে কী এড়াবেন?",
"পথচারী পারাপারের আগে কত মিটারের মধ্যে থামা নিষেধ?",
"রাউন্ডঅ্যাবাউটে কি থামা যায়?",
"সাধারণত কোন দিক দিয়ে ওভারটেক করা হয়?",
"পথচারী পারাপারের ঠিক আগে কি ওভারটেক করা যায়?",
"পথচারী পার হচ্ছে এমন ক্রসিংয়ের কাছে গেলে কী করবেন?",
"গাড়ির টায়ারের খাঁজ কমপক্ষে কত গভীর হতে হবে?",
"সতর্কতা ত্রিভুজ গাড়ির অন্তত কত পেছনে রাখবেন?",
"সিট বেল্ট কখন বাধ্যতামূলক?",
]
const TOPICS := {"Velocidade": "Speed", "Autoestrada": "Motorway", "Álcool": "Alcohol", "Prioridade": "Priority", "Sinais": "Road signs", "Rotundas": "Roundabouts", "Estacionamento": "Parking", "Ultrapassagem": "Overtaking", "Peões": "Pedestrians", "Segurança": "Safety"}

var app
var exam := false
var queue: Array = []
var index := 0
var right := 0
var wrong: Array = []
var time_left := 900.0
var clock: Label = null
var done := false

func _ready() -> void:
	theme = app.theme_res
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if exam:
		queue = Q.duplicate()
		queue.shuffle()
		queue = queue.slice(0, 20)
		_question()
	else:
		_topics()

func _process(delta: float) -> void:
	if not exam or done:
		return
	time_left -= delta
	if time_left <= 0:
		_finish()
	elif is_instance_valid(clock):
		clock.text = "Time: %02d:%02d" % [int(time_left) / 60, int(time_left) % 60]

func _page(title: String) -> VBoxContainer:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var p: Array = app.page(title)
	add_child(p[0])
	return p[1]

func _topics() -> void:
	var box := _page("Topics")
	app.button(box, "Menu", app.show_menu)
	app.button(box, "All questions", _start.bind("", 0))
	for level in [1, 2, 3]:
		app.button(box, "Level: %s" % ["Beginner", "Intermediate", "Advanced"][level - 1], _start.bind("", level))
	var seen: Array = []
	for q in Q:
		if not q[0] in seen:
			seen.append(q[0])
			app.button(box, TOPICS.get(q[0], q[0]), _start.bind(q[0], 0))

func _start(topic: String, level: int) -> void:
	queue = Q.filter(func(q): return (topic == "" or q[0] == topic) and (level == 0 or q[1] == level))
	queue.shuffle()
	index = 0
	right = 0
	wrong = []
	_question()

func _question() -> void:
	var q: Array = queue[index]
	var box := _page("%d/%d  %s" % [index + 1, queue.size(), TOPICS.get(q[0], q[0])])
	var top := HBoxContainer.new()
	box.add_child(top)
	app.button(top, "Exit", app.show_menu)
	if exam:
		clock = app.label(top, "")
	if q.size() > 7:
		var sign_view := SignView.new()
		sign_view.kind = q[7]
		sign_view.custom_minimum_size = Vector2(0, 130)
		box.add_child(sign_view)
	app.label(box, q[3], 30)
	app.label(box, BNQ[Q.find(q)], 26, Color("#ffd166"))
	app.label(box, "PT: " + q[2], 20, Color("#9fb3c8"))
	var order: Array = range(q[4].size())
	order.shuffle()
	var buttons: Array = []
	for i in order:
		var b: Button = app.button(box, q[4][i][1] if q[4][i][0] == q[4][i][1] else "%s   (PT: %s)" % [q[4][i][1], q[4][i][0]], func(): pass)
		b.set_meta("option", i)
		buttons.append(b)
	for b in buttons:
		b.pressed.connect(_answer.bind(b, buttons))

func _answer(chosen: Button, buttons: Array) -> void:
	var q: Array = queue[index]
	var ok: bool = chosen.get_meta("option") == q[5]
	if ok:
		right += 1
	else:
		wrong.append(q)
	if exam:
		_next()
		return
	for b in buttons:
		b.disabled = true
		if b.get_meta("option") == q[5]:
			b.add_theme_color_override("font_disabled_color", Color("#6ee7a0"))
		elif b == chosen:
			b.add_theme_color_override("font_disabled_color", Color("#ff6b6b"))
	var box: Node = chosen.get_parent()
	app.label(box, "Correct!" if ok else "Wrong", 28, Color("#6ee7a0") if ok else Color("#ff6b6b"))
	app.label(box, WHY[Q.find(q)], 24)
	app.label(box, q[6], 24, Color("#ffd166"))
	app.button(box, "Next", _next)
	var scroll: ScrollContainer = box.get_parent()
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(scroll):
		scroll.scroll_vertical = 100000

func _next() -> void:
	index += 1
	if index >= queue.size():
		_finish()
	else:
		_question()

func _finish() -> void:
	done = true
	var total: int = queue.size()
	app.add_history("Theory exam" if exam else "Theory practice", "%d/%d" % [right, total])
	var box := _page("Score: %d/%d" % [right, total])
	app.button(box, "Menu", app.show_menu)
	if exam:
		app.label(box, "Passed (practice)" if right * 10 >= total * 9 else "Not passed (90% needed here)", 28)
		if index < total:
			app.label(box, "Unanswered: %d" % (total - index))
	var areas: Array = []
	for q in wrong:
		if not TOPICS.get(q[0], q[0]) in areas:
			areas.append(TOPICS.get(q[0], q[0]))
	if not areas.is_empty():
		app.label(box, "To improve: " + ", ".join(areas), 26, Color("#ffd166"))
	for q in wrong:
		app.label(box, "%s\n%s\n✔ %s\n%s\n%s" % [q[3], BNQ[Q.find(q)], q[4][q[5]][1], WHY[Q.find(q)], q[6]], 22)

func self_test() -> void:
	if not exam:
		_start("", 0)
	while index < queue.size() - 1:
		_next()
	_next()

class SignView extends Control:
	var kind := ""
	func _draw() -> void:
		var c := Vector2(size.x / 2, 65)
		var red := Color("#d62828")
		var blue := Color("#1d4ed8")
		match kind:
			"stop":
				var pts := PackedVector2Array()
				for i in 8:
					pts.append(c + Vector2.from_angle(PI / 8 + i * PI / 4) * 62)
				draw_colored_polygon(pts, red)
				draw_string(ThemeDB.fallback_font, c + Vector2(-44, 13), "STOP", HORIZONTAL_ALIGNMENT_LEFT, -1, 36)
			"yield":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-66, -55), c + Vector2(66, -55), c + Vector2(0, 62)]), red)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-44, -42), c + Vector2(44, -42), c + Vector2(0, 36)]), Color.WHITE)
			"noentry":
				draw_circle(c, 62, red)
				draw_rect(Rect2(c - Vector2(42, 11), Vector2(84, 22)), Color.WHITE)
			"noparking":
				draw_circle(c, 62, red)
				draw_circle(c, 49, blue)
				draw_line(c - Vector2(38, 38), c + Vector2(38, 38), red, 12)
			"roundabout":
				draw_circle(c, 62, blue)
				for i in 3:
					var a := i * TAU / 3
					draw_arc(c, 34, a, a + 1.5, 16, Color.WHITE, 10)
					var tip := c + Vector2.from_angle(a) * 34
					var t := Vector2.from_angle(a - PI / 2)
					var n := Vector2.from_angle(a)
					draw_colored_polygon(PackedVector2Array([tip + t * 18, tip + n * 12, tip - n * 12]), Color.WHITE)
