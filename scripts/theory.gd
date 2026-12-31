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
const EU := preload("res://scripts/theory_eu.gd")
const UI := preload("res://scripts/ui.gd")
const TOPICS_BN := {"Speed": "গতি", "Motorway": "মোটরওয়ে", "Alcohol": "অ্যালকোহল", "Priority": "অগ্রাধিকার", "Road signs": "সাইন", "Roundabouts": "রাউন্ডঅ্যাবাউট", "Parking": "পার্কিং", "Overtaking": "ওভারটেক", "Pedestrians": "পথচারী", "Safety": "নিরাপত্তা", "EU basics": "সাধারণ EU নিয়ম", "Lanes": "লেন", "Cyclists": "সাইকেল", "Tunnels": "টানেল", "Rail crossings": "রেল ক্রসিং", "Equipment": "সরঞ্জাম", "Winter": "শীতকাল", "Environment": "পরিবেশ ও টোল", "Lights": "বাতি", "Accidents": "দুর্ঘটনা"}
const TOPICS := {"Velocidade": "Speed", "Autoestrada": "Motorway", "Álcool": "Alcohol", "Prioridade": "Priority", "Sinais": "Road signs", "Rotundas": "Roundabouts", "Estacionamento": "Parking", "Ultrapassagem": "Overtaking", "Peões": "Pedestrians", "Segurança": "Safety"}

var app
var exam := false
var europe := false
var bank: Array = []
var queue: Array = []
var index := 0
var right := 0
var wrong: Array = []
var time_left := 900.0
var clock: Label = null
var done := false

# Both question sets in one shape.
static func build(eu: bool) -> Array:
	var out: Array = []
	if eu:
		for q in EU.Q:
			var opts: Array = []
			for o in q[4]:
				opts.append(o.replace("|", "\n"))
			out.append({"topic": q[0], "level": q[1], "en": q[2], "bn": q[3], "pt": "", "opts": opts, "correct": q[5], "why": q[6], "whybn": q[7], "sign": q[8] if q.size() > 8 else ""})
	else:
		for i in Q.size():
			var q: Array = Q[i]
			var opts: Array = []
			for o in q[4]:
				opts.append(o[1] if o[0] == o[1] else "%s   (PT: %s)" % [o[1], o[0]])
			out.append({"topic": TOPICS.get(q[0], q[0]), "level": q[1], "en": q[3], "bn": BNQ[i], "pt": q[2], "opts": opts, "correct": q[5], "why": WHY[i], "whybn": q[6], "sign": q[7] if q.size() > 7 else ""})
	return out

func _exam_size() -> int:
	return 30 if europe else 20

func _ready() -> void:
	theme = app.theme_res
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bank = build(europe)
	if exam:
		time_left = _exam_size() * 45.0
		queue = bank.duplicate()
		queue.shuffle()
		queue = queue.slice(0, _exam_size())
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
		clock.text = "Time / সময়  %02d:%02d" % [int(time_left) / 60, int(time_left) % 60]

func _page(title: String) -> VBoxContainer:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var p: Array = app.page(title)
	add_child(p[0])
	return p[1]

func _grid(box: Node, columns: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 14)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(g)
	return g

func _topics() -> void:
	var box := _page("EUROPE THEORY  |  ইউরোপ থিওরি" if europe else "PORTUGAL THEORY  |  পর্তুগাল থিওরি")
	app.label(box, "%d unofficial practice questions. National rules differ and change.\nঅনানুষ্ঠানিক অনুশীলন প্রশ্ন। দেশভেদে নিয়ম আলাদা ও বদলায়।" % bank.size(), 20, Color("#8ba0bf"))
	var top := _grid(box, 3)
	app.button(top, "MENU\nমেনু", app.show_menu, UI.HOT)
	app.button(top, "ALL QUESTIONS\nসব প্রশ্ন", _start.bind("", 0), Color("#1f9d63"))
	app.button(top, "RULE BOOK\nনিয়মের বই", _book, Color("#2563c9"))
	var levels := _grid(box, 3)
	for level in [1, 2, 3]:
		app.button(levels, ["BEGINNER\nসহজ", "INTERMEDIATE\nমাঝারি", "ADVANCED\nকঠিন"][level - 1], _start.bind("", level))
	var grid := _grid(box, 3)
	var seen: Array = []
	for q in bank:
		if not q.topic in seen:
			seen.append(q.topic)
			app.button(grid, "%s\n%s" % [q.topic, TOPICS_BN.get(q.topic, "")], _start.bind(q.topic, 0))

# Every question with its answer, for reading.
func _book() -> void:
	var box := _page("RULE BOOK  |  নিয়মের বই")
	app.button(box, "BACK / ফিরে যান", _topics, UI.HOT)
	var seen: Array = []
	for q in bank:
		if not q.topic in seen:
			seen.append(q.topic)
	for topic in seen:
		app.label(box, "%s  •  %s" % [topic.to_upper(), TOPICS_BN.get(topic, "")], 28, UI.ACCENT)
		for q in bank:
			if q.topic == topic:
				app.label(box, "%s\n✔ %s\n%s\n%s" % [q.en, q.opts[q.correct].replace("\n", "  •  "), q.why, q.whybn], 21)

func _start(topic: String, level: int) -> void:
	queue = bank.filter(func(q): return (topic == "" or q.topic == topic) and (level == 0 or q.level == level))
	queue.shuffle()
	index = 0
	right = 0
	wrong = []
	_question()

func _question() -> void:
	var q: Dictionary = queue[index]
	var box := _page("%d / %d   %s  •  %s" % [index + 1, queue.size(), q.topic, TOPICS_BN.get(q.topic, "")])
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 20)
	box.add_child(top)
	var leave: Button = app.button(top, "EXIT", app.show_menu, UI.HOT)
	leave.size_flags_horizontal = 0
	leave.custom_minimum_size = Vector2(180, 60)
	if exam:
		clock = app.label(top, "", 26, UI.ACCENT)
	if q.sign != "":
		var sign_view := SignView.new()
		sign_view.kind = q.sign
		sign_view.custom_minimum_size = Vector2(0, 134)
		box.add_child(sign_view)
	app.label(box, q.en, 30)
	app.label(box, q.bn, 26, Color("#ffd166"))
	if q.pt != "":
		app.label(box, "PT: " + q.pt, 20, Color("#9fb3c8"))
	var order: Array = range(q.opts.size())
	order.shuffle()
	var buttons: Array = []
	for i in order:
		var b: Button = app.button(box, q.opts[i], func(): pass)
		b.set_meta("option", i)
		buttons.append(b)
	for b in buttons:
		b.pressed.connect(_answer.bind(b, buttons))

func _answer(chosen: Button, buttons: Array) -> void:
	var q: Dictionary = queue[index]
	var ok: bool = chosen.get_meta("option") == q.correct
	if ok:
		right += 1
	else:
		wrong.append(q)
	if exam:
		_next()
		return
	app.sounds.play("success" if ok else "penalty")
	for b in buttons:
		b.disabled = true
		if b.get_meta("option") == q.correct:
			b.set_meta("tint", Color("#12a35a"))
		elif b == chosen:
			b.set_meta("tint", Color("#c42b35"))
		b.queue_redraw()
	var box: Node = chosen.get_parent()
	app.label(box, "✔ CORRECT  •  সঠিক" if ok else "✘ WRONG  •  ভুল হয়েছে", 34, Color("#6ee7a0") if ok else Color("#ff6b6b"))
	if not ok:
		app.label(box, "Right answer / সঠিক উত্তর:  " + q.opts[q.correct].replace("\n", "  •  "), 24, Color("#6ee7a0"))
	app.label(box, q.why, 24)
	app.label(box, q.whybn, 24, Color("#ffd166"))
	app.button(box, "NEXT  •  পরের প্রশ্ন", _next, Color("#1f9d63"))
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
	app.add_history(("Europe " if europe else "Portugal ") + ("exam" if exam else "practice"), "%d/%d" % [right, total])
	var box := _page("SCORE / স্কোর: %d/%d" % [right, total])
	app.button(box, "MENU / মেনু", app.show_menu, UI.HOT)
	if exam:
		var passed := right * 10 >= total * 9
		app.label(box, "PASSED (practice)  •  পাস" if passed else "NOT PASSED (90% needed here)  •  ফেল", 32, Color("#6ee7a0") if passed else Color("#ff6b6b"))
		if index < total:
			app.label(box, "Unanswered / উত্তর দেননি: %d" % (total - index))
	var areas: Array = []
	for q in wrong:
		if not q.topic in areas:
			areas.append(q.topic)
	if not areas.is_empty():
		app.label(box, "To improve / আরও পড়ুন: " + ", ".join(areas), 26, Color("#ffd166"))
	for q in wrong:
		app.label(box, "%s\n%s\n✔ %s\n%s\n%s" % [q.en, q.bn, q.opts[q.correct].replace("\n", "  •  "), q.why, q.whybn], 22)

func self_test() -> void:
	if not exam:
		_book()
		_topics()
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
			"speed50":
				draw_circle(c, 62, red)
				draw_circle(c, 49, Color.WHITE)
				draw_string(ThemeDB.fallback_font, c + Vector2(-27, 17), "50", HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Color.BLACK)
			"priority":
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -64), c + Vector2(64, 0), c + Vector2(0, 64), c + Vector2(-64, 0)]), Color.WHITE)
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -47), c + Vector2(47, 0), c + Vector2(0, 47), c + Vector2(-47, 0)]), Color("#f6c700"))
			"noovertaking":
				draw_circle(c, 62, red)
				draw_circle(c, 49, Color.WHITE)
				for k in [[-24.0, Color("#d62828")], [24.0, Color("#111111")]]:
					var o := c + Vector2(k[0], 0)
					draw_rect(Rect2(o + Vector2(-17, -2), Vector2(34, 16)), k[1])
					draw_rect(Rect2(o + Vector2(-11, -15), Vector2(22, 14)), k[1])
					for wx in [-10.0, 10.0]:
						draw_circle(o + Vector2(wx, 16), 5, k[1])
			"parking", "motorway", "crossing":
				draw_rect(Rect2(c - Vector2(60, 60), Vector2(120, 120)), blue)
				if kind == "parking":
					draw_string(ThemeDB.fallback_font, c + Vector2(-27, 30), "P", HORIZONTAL_ALIGNMENT_LEFT, -1, 86)
				elif kind == "motorway":
					for side in [-1.0, 1.0]:
						draw_colored_polygon(PackedVector2Array([c + Vector2(side * 6, -38), c + Vector2(side * 16, -38), c + Vector2(side * 42, 46), c + Vector2(side * 14, 46)]), Color.WHITE)
					draw_rect(Rect2(c + Vector2(-48, -20), Vector2(96, 9)), Color.WHITE)
				else:
					draw_colored_polygon(PackedVector2Array([c + Vector2(0, -50), c + Vector2(52, 42), c + Vector2(-52, 42)]), Color.WHITE)
					draw_circle(c + Vector2(2, -18), 8, Color.BLACK)
					draw_polyline(PackedVector2Array([c + Vector2(2, -10), c + Vector2(-2, 10), c + Vector2(-15, 30)]), Color.BLACK, 6)
					draw_polyline(PackedVector2Array([c + Vector2(-2, 10), c + Vector2(13, 30)]), Color.BLACK, 6)
					draw_line(c + Vector2(-14, 4), c + Vector2(15, 2), Color.BLACK, 5)
					for i in 5:
						draw_rect(Rect2(c + Vector2(-38 + i * 17, 34), Vector2(9, 5)), Color.BLACK)
			"level":
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -62), c + Vector2(68, 56), c + Vector2(-68, 56)]), red)
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -40), c + Vector2(48, 44), c + Vector2(-48, 44)]), Color.WHITE)
				for y in [6.0, 24.0]:
					draw_line(c + Vector2(-26, y), c + Vector2(26, y), Color.BLACK, 6)
				for x in [-18.0, 0.0, 18.0]:
					draw_line(c + Vector2(x, -4), c + Vector2(x, 36), Color.BLACK, 6)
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
