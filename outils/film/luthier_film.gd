extends SceneTree
## Atelier du film : fabrique les sons que le jeu n'a pas (ensemble de cordes, chœur, cors, timbales, cymbale, cloches, pas,
## papier, ailes…). Tout est calculé ici, rien n'est enregistré. Résultat : outils/film/modeles/sons/

const C := 44100
const D := "res://outils/film/modeles/sons/"
const TAB := 2048
const BOUCLE := 4                           # secondes : les tenues tournent en rond, sans raccord
const TENUES := {"cordes": [36, 43, 50, 57, 64, 71, 78, 85, 92], "choeur": [48, 55, 62, 69, 76, 83], "cors": [41, 48, 55, 62, 69]}


func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(D)
	var a := OS.get_cmdline_user_args()
	var taches: Array[Callable] = []
	for quoi: String in TENUES:
		if a.is_empty() or quoi in a:
			for m: int in TENUES[quoi]:
				taches.append(_tenue.bind(quoi, m))
	for quoi: String in ["timbale", "cymbale", "souffle", "clochette", "boum", "pas_0", "pas_1", "pas_2", "pas_3", "tapis_0", "tapis_1", "tapis_2", "talon_0", "talon_1", "papier_0", "papier_1", "ailes", "tissu_0", "tissu_1", "piece", "vent", "roulement"]:
		if a.is_empty() or quoi in a:
			taches.append(_coup.bind(quoi))
	var g := WorkerThreadPool.add_group_task(func(i: int) -> void: taches[i].call(), taches.size(), 4, true)
	WorkerThreadPool.wait_for_group_task_completion(g)
	print(taches.size(), " sons en ", Time.get_ticks_msec() - t0, " ms")
	quit(0)


# --- Les tenues : plusieurs musiciens qui jouent la même note, chacun à sa façon --------------------------------------------------------------

func _tenue(quoi: String, midi: int) -> void:
	var f0 := 440.0 * pow(2.0, (midi - 69) / 12.0)
	var n := BOUCLE * C
	var alea := RandomNumberGenerator.new()
	alea.seed = midi * 7 + quoi.length()
	# Une période, avec ses harmoniques.
	var nb := mini(int(11000.0 / f0), 60)
	var table := PackedFloat32Array()
	table.resize(TAB + 1)
	for h in range(1, nb + 1):
		var f := f0 * h
		var g := 0.0
		match quoi:
			"cordes":                                               # archets : riches, adoucis par la caisse
				g = pow(h, -1.02) / (1.0 + pow(f / 3000.0, 3.0)) * (1.0 + 0.55 * _bosse(f, 480.0, 160.0) + 0.45 * _bosse(f, 1150.0, 350.0))
			"choeur":                                               # « aah » : les formants de la voix
				g = pow(h, -0.75) * (0.035 + _bosse(f, 720.0, 190.0) + 0.55 * _bosse(f, 1150.0, 230.0) + 0.17 * _bosse(f, 2850.0, 420.0) + 0.45 * _bosse(f, 330.0, 220.0))
			"cors":                                                 # cuivres doux, de loin
				g = pow(h, -0.55) / (1.0 + pow(f / 950.0, 3.2)) * (0.75 + 0.5 * _bosse(f, 520.0, 260.0))
		var phase := alea.randf() * TAU
		for i in TAB + 1:
			table[i] += sin(TAU * h * i / TAB + phase) * g
	var voix: int = {"cordes": 9, "choeur": 8, "cors": 3}[quoi]
	var ecart: float = {"cordes": 9.0, "choeur": 13.0, "cors": 4.0}[quoi]          # centièmes de demi-ton
	var vibrato: float = {"cordes": 10.0, "choeur": 22.0, "cors": 3.0}[quoi]
	var gauche := PackedFloat32Array()
	var droite := PackedFloat32Array()
	gauche.resize(n)
	droite.resize(n)
	for k in voix:
		var u := (k + 0.5) / voix * 2.0 - 1.0
		var f := f0 * pow(2.0, (ecart * u + alea.randf_range(-1.5, 1.5)) / 1200.0)
		var tours := roundf(f * BOUCLE)                             # un nombre entier de périodes : la boucle se referme
		var pas := tours / n
		var vite := roundf(alea.randf_range(4.6, 5.9) * BOUCLE)
		var prof := f0 * (pow(2.0, vibrato / 1200.0) - 1.0) / (TAU * vite / BOUCLE)
		var ph := alea.randf() * TAU
		var souffle := float(alea.randi_range(1, 3))
		var ph2 := alea.randf() * TAU
		var place := (float((k * 5) % voix) + 0.5) / voix            # d'un côté à l'autre de la salle
		var gg := cos(place * PI * 0.5)
		var gd := sin(place * PI * 0.5)
		var x0 := alea.randf()
		for i in n:
			var s := float(i) / n
			var x := x0 + pas * i + prof * sin(TAU * vite * s + ph)
			x = (x - floorf(x)) * TAB
			var j := int(x)
			var y := lerpf(table[j], table[j + 1], x - j) * (1.0 + 0.16 * sin(TAU * souffle * s + ph2))
			gauche[i] += y * gg
			droite[i] += y * gd
	# Le souffle des archets, ou des chanteurs.
	var part: float = {"cordes": 0.030, "choeur": 0.050, "cors": 0.006}[quoi]
	var fort := _force(gauche)
	var b1 := _bruit_rond(n, 2600.0 if quoi == "cordes" else 1700.0, alea)
	var b2 := _bruit_rond(n, 2900.0 if quoi == "cordes" else 1900.0, alea)
	for i in n:
		gauche[i] += b1[i] * fort * part
		droite[i] += b2[i] * fort * part
	_ranger("%s_%d" % [quoi, midi], gauche, droite, 0.115, true)


static func _bosse(f: float, centre: float, large: float) -> float:
	return exp(-pow((f - centre) / large, 2.0))


static func _force(v: PackedFloat32Array) -> float:
	var s := 0.0
	for i in range(0, v.size(), 7):
		s += v[i] * v[i]
	return sqrt(s * 7.0 / v.size())


## Un bruit autour d'une fréquence, qui se referme sur lui-même. De force 1.
func _bruit_rond(n: int, f: float, alea: RandomNumberGenerator) -> PackedFloat32Array:
	var fondu := C / 4
	var v := _filtrer(n + fondu, f, 0.7, alea)
	var r := PackedFloat32Array()
	r.resize(n)
	for i in n:
		r[i] = v[i]
		if i < fondu:
			var k := float(i) / fondu
			r[i] = v[i] * sqrt(k) + v[n + i] * sqrt(1.0 - k)
	var g := 1.0 / maxf(_force(r), 0.00001)
	for i in n:
		r[i] *= g
	return r


## Du bruit passé dans un filtre de bande (à variables d'état).
func _filtrer(n: int, f: float, q: float, alea: RandomNumberGenerator, vers := -1.0) -> PackedFloat32Array:
	var v := PackedFloat32Array()
	v.resize(n)
	var bas := 0.0
	var bande := 0.0
	for i in n:
		var fi := f if vers < 0.0 else f * pow(vers / f, float(i) / n)
		var w := 2.0 * sin(PI * minf(fi, 9000.0) / (C * 2.0))
		var x := alea.randf_range(-1.0, 1.0)
		for k in 2:
			bas += w * bande
			var haut := x - bas - q * bande
			bande += w * haut
		v[i] = bande
	return v


# --- Les coups et les bruits ------------------------------------------------------------------------------------------------------------------

func _coup(quoi: String) -> void:
	var alea := RandomNumberGenerator.new()
	alea.seed = quoi.hash()
	var v := PackedFloat32Array()
	var w := PackedFloat32Array()
	var base := quoi.get_slice("_", 0)
	var force := 0.0
	match base:
		"timbale":                                                # sol grave (43)
			v.resize(int(2.6 * C))
			for q: Array in [[1.0, 1.0, 1.5], [1.504, 0.62, 1.1], [1.742, 0.28, 0.6], [2.0, 0.42, 0.8], [2.245, 0.16, 0.5], [2.494, 0.20, 0.5], [2.98, 0.10, 0.3]]:
				_mode(v, 98.0 * q[0], q[1], q[2], 0.05)
			_claque(v, 0.5, 420.0, 0.018, alea)
		"boum":                                                   # le coup très grave du titre
			v.resize(int(3.6 * C))
			var ph := 0.0
			for i in v.size():
				var t := float(i) / C
				ph += TAU * (36.0 + 46.0 * exp(-t * 9.0)) / C
				v[i] = sin(ph) * exp(-t * 1.5) * minf(t * 300.0, 1.0) + 0.35 * sin(ph * 2.0) * exp(-t * 5.0)
			_claque(v, 0.35, 160.0, 0.05, alea)
		"clochette":                                              # une lame de célesta (mi 88)
			v.resize(int(2.2 * C))
			for q: Array in [[1.0, 1.0, 1.9], [2.0, 0.10, 0.9], [3.01, 0.20, 0.55], [5.4, 0.10, 0.18], [8.2, 0.05, 0.08]]:
				_mode(v, 1318.5 * q[0], q[1], q[2], 0.002)
		"cymbale":                                                # un frémissement qui monte trois secondes, puis s'ouvre
			v = _metal(5.6, alea)
			w = _metal(5.6, alea)
			for i in v.size():
				var t := float(i) / C
				var e := pow(clampf(t / 3.0, 0.0, 1.0), 3.2) if t < 3.0 else exp(-(t - 3.0) * 1.5)
				v[i] *= e
				w[i] *= e
			force = 0.42
		"roulement":                                              # timbales roulées, trois secondes
			v.resize(int(3.5 * C))
			var t := 0.0
			while t < 3.0:
				var un := PackedFloat32Array()
				un.resize(int(0.45 * C))
				for q: Array in [[1.0, 1.0, 0.9], [1.504, 0.6, 0.7], [2.0, 0.4, 0.5]]:
					_mode(un, 98.0 * q[0], q[1], q[2], 0.12)
				var g := (0.06 + 0.94 * pow(t / 3.0, 2.2)) * alea.randf_range(0.8, 1.0)
				var j := int(t * C)
				for i in un.size():
					if j + i < v.size():
						v[j + i] += un[i] * g * (1.0 - float(i) / un.size())
				t += alea.randf_range(0.060, 0.072)
		"souffle":                                                # un grand souffle d'air qui passe
			v = _filtrer(int(2.4 * C), 260.0, 0.9, alea, 1900.0)
			w = _filtrer(int(2.4 * C), 300.0, 0.9, alea, 1700.0)
			for i in v.size():
				var u := float(i) / v.size()
				var e := pow(sin(PI * pow(u, 1.6)), 2.0)
				v[i] *= e
				w[i] *= e
		"pas", "talon":                                           # le marbre : le talon, puis la semelle
			v.resize(int(0.34 * C))
			var talon := base == "talon"
			var h := alea.randf_range(0.92, 1.08) * (1.35 if talon else 1.0)
			for q: Array in [[172.0, 0.9, 0.09], [410.0, 0.5, 0.05], [1130.0, 0.32 if talon else 0.20, 0.035], [2350.0, 0.22 if talon else 0.09, 0.022]]:
				_mode(v, q[0] * h, q[1], q[2], 0.0008)
			_claque(v, 0.9, 1500.0 * h, 0.012, alea)
			if not talon:
				_claque(v, 0.30, 700.0 * h, 0.05, alea, alea.randf_range(0.075, 0.10))
		"tapis":                                                  # sur le tapis : presque rien, un poids
			v.resize(int(0.30 * C))
			_mode(v, 92.0 * alea.randf_range(0.93, 1.07), 1.0, 0.10, 0.006)
			_claque(v, 0.55, 330.0, 0.045, alea)
			_claque(v, 0.25, 900.0, 0.05, alea, 0.07)
		"papier":                                                 # un parchemin qu'on soulève : des craquements serrés
			v.resize(int(0.9 * C))
			for k in 46:
				var ou := pow(alea.randf(), 0.8) * 0.72
				_claque(v, alea.randf_range(0.15, 0.9) * sin(PI * clampf(ou / 0.74, 0.04, 0.96)), alea.randf_range(1500.0, 5200.0), alea.randf_range(0.004, 0.030), alea, ou)
			_froisse(v, 0.16, 3200.0, alea)
		"tissu":                                                  # une robe qui bouge
			v.resize(int(1.3 * C))
			_froisse(v, 1.0, 1500.0, alea)
		"ailes":                                                  # un papillon qui s'envole, tout près
			v = _filtrer(int(1.6 * C), 620.0, 1.1, alea)
			for i in v.size():
				var t := float(i) / C
				v[i] *= pow(maxf(sin(TAU * (15.0 - 2.0 * t) * t), 0.0), 2.0) * exp(-t * 1.9) * minf(t * 60.0, 1.0)
		"piece":                                                  # une pièce d'or qui glisse sur une autre
			v.resize(int(1.1 * C))
			for d: Array in [[0.0, 1.0, 1.0], [0.085, 0.5, 1.03], [0.14, 0.28, 0.98]]:
				for q: Array in [[3120.0, 1.0, 0.75], [5230.0, 0.7, 0.5], [7410.0, 0.45, 0.32], [9870.0, 0.25, 0.2]]:
					_mode(v, q[0] * d[2], q[1] * d[1], q[2], 0.0004, int(float(d[0]) * C))
		"vent":                                                   # l'air du soir, qui tourne en rond
			v = _bruit_rond(BOUCLE * C, 420.0, alea)
			w = _bruit_rond(BOUCLE * C, 470.0, alea)
			for i in v.size():
				var e := 0.7 + 0.3 * sin(TAU * i / v.size())
				v[i] *= e
				w[i] *= e
	if w.is_empty():
		w = v
	if force == 0.0:
		force = {"vent": 0.10, "souffle": 0.5, "tissu": 0.45, "ailes": 0.5}.get(base, 0.8)
	_ranger(quoi, v, w, force, base == "vent", base != "vent")


func _mode(v: PackedFloat32Array, f: float, a: float, t60: float, montee: float, debut := 0) -> void:
	var w := TAU * f / C
	var perte := exp(-6.9 / (t60 * C))
	var e := a
	for i in v.size() - debut:
		v[debut + i] += sin(w * i) * e * minf(float(i) / C / montee, 1.0)
		e *= perte


## Un choc de bruit filtré : force, hauteur, durée.
func _claque(v: PackedFloat32Array, a: float, f: float, duree: float, alea: RandomNumberGenerator, quand := 0.0) -> void:
	var n := mini(int(duree * 6.0 * C), v.size() - int(quand * C))
	if n <= 0:
		return
	var b := _filtrer(n, f, 1.0, alea)
	for i in n:
		v[int(quand * C) + i] += b[i] * a * exp(-float(i) / C / duree) * minf(i / 30.0, 1.0)


func _froisse(v: PackedFloat32Array, a: float, f: float, alea: RandomNumberGenerator) -> void:
	var b := _filtrer(v.size(), f, 1.2, alea)
	var g := 0.0
	var but := 0.0
	for i in v.size():
		if i % 900 == 0:
			but = pow(alea.randf(), 2.0)
		g += (but - g) * 0.004
		v[i] += b[i] * a * g * pow(sin(PI * i / v.size()), 1.4)


## Du métal : un souffle aigu mêlé à des dizaines de fréquences sans rapport entre elles.
func _metal(duree: float, alea: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(duree * C)
	var v := _filtrer(n, 6200.0, 1.3, alea)
	for k in 34:
		var f := 2300.0 * pow(4.2, alea.randf())
		var w := TAU * f / C
		var ph := alea.randf() * TAU
		var c2 := 2.0 * cos(w)
		var s0 := sin(ph - w)
		var s1 := sin(ph)
		var a := 0.045
		for i in n:
			v[i] += s1 * a
			var s := c2 * s1 - s0
			s0 = s1
			s1 = s
	return v


## Au bon volume : `but` est la force moyenne des tenues, ou la crête des coups. Un silence d'avance devant les coups.
func _ranger(nom: String, g: PackedFloat32Array, d: PackedFloat32Array, but: float, boucle: bool, crete := false) -> void:
	var haut := 0.00001
	for i in g.size():
		haut = maxf(haut, maxf(absf(g[i]), absf(d[i])))
	var gain := but / haut if crete else minf(but / maxf(sqrt((pow(_force(g), 2.0) + pow(_force(d), 2.0)) * 0.5), 0.00001), 0.95 / haut)
	var avance := 0 if boucle else int(Sonorites.AVANCE * C)
	var o := PackedByteArray()
	o.resize((g.size() + avance) * 4)
	o.fill(0)
	var queue := int(g.size() * 0.12)
	for i in g.size():
		var k := gain
		if not boucle and i > g.size() - queue:
			k *= float(g.size() - i) / queue
		o.encode_s16((i + avance) * 4, int(clampf(g[i] * k, -1.0, 1.0) * 32000.0))
		o.encode_s16((i + avance) * 4 + 2, int(clampf(d[i] * k, -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = C
	s.stereo = true
	s.data = o
	if boucle:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = g.size()
	ResourceSaver.save(s, D + nom + ".res", ResourceSaver.FLAG_COMPRESS)
