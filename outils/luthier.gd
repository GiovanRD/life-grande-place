extends SceneTree
## Atelier : fabrique les sons des instruments du Théâtre des Ailes, par le calcul (aucun enregistrement).
##   outils\tester.ps1 -Script res://outils/luthier.gd [-Suite "piano violon …"]
## Cordes pincées : une corde qui vibre dans une boucle (Karplus-Strong) et sa caisse. Piano, harpe, marimba : une somme
## de modes qui s'éteignent chacun à son rythme. Violon et flûte : une note tenue, avec son vibrato, qui boucle.

const C := 32000                          # échantillons par seconde

var alea := RandomNumberGenerator.new()


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(Sonorites.DOSSIER)
	var choix := Array(OS.get_cmdline_user_args())
	for quoi: String in Sonorites.BASES:
		if not choix.is_empty() and quoi not in choix:
			continue
		var t0 := Time.get_ticks_msec()
		for b: int in Sonorites.BASES[quoi]:
			alea.seed = b * 131 + quoi.hash() % 9973
			var boucle := Vector2i.ZERO
			var v: PackedFloat32Array
			match quoi:
				"piano": v = _piano(b)
				"harpe": v = _harpe(b)
				"marimba": v = _marimba(b)
				"guitare": v = _pincee(b, 2.5, 3.2, 0.50, 0.17, [[104.0, 26.0, 0.9], [205.0, 22.0, 0.7], [390.0, 14.0, 0.35]], 0.55)
				"contrebasse": v = _pincee(b, 1.9, 1.9, 0.50, 0.21, [[62.0, 16.0, 1.0], [104.0, 14.0, 0.9], [190.0, 10.0, 0.5]], 0.26)
				"violon":
					var r := _violon(b)
					v = r[0]
					boucle = r[1]
				"flute":
					var r := _flute(b)
					v = r[0]
					boucle = r[1]
				"batterie": v = _percussion(b)
				_:
					if b == 0:
						v = _clic()
					else:
						v = _applaudissements()
						boucle = Vector2i(0, v.size())
			_enregistrer(quoi, b, v, boucle, {"piano": 0.155, "harpe": 0.15, "marimba": 0.17, "guitare": 0.15, "contrebasse": 0.20, "violon": 0.13, "flute": 0.14, "batterie": 0.0, "divers": 0.0}[quoi])
		print("%-12s %6d ms" % [quoi, Time.get_ticks_msec() - t0])
	quit(0)


## Met au bon volume (force moyenne des 400 premières millisecondes, sans jamais saturer), ajoute le silence du début.
func _enregistrer(quoi: String, b: int, v: PackedFloat32Array, boucle: Vector2i, but: float) -> void:
	var crete := 0.0001
	var somme := 0.0
	var n := mini(v.size(), int(0.4 * C))
	for i in v.size():
		crete = maxf(crete, absf(v[i]))
	for i in n:
		somme += v[i] * v[i]
	var gain := 0.92 / crete
	if but > 0.0:
		gain = but / sqrt(somme / n)
	var avance := int(Sonorites.AVANCE * C)
	var o := PackedByteArray()
	o.resize((v.size() + avance) * 2)
	o.fill(0)
	var queue := int(v.size() * 0.14)
	for i in v.size():
		var g := gain
		if boucle.y == 0 and i > v.size() - queue:
			g *= smoothstep(0.0, 1.0, float(v.size() - i) / queue)
		var x := v[i] * g
		if absf(x) > 0.6:                                      # les pointes s'arrondissent au lieu de saturer
			x = signf(x) * (0.6 + 0.35 * tanh((absf(x) - 0.6) / 0.35))
		o.encode_s16((i + avance) * 2, int(x * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = C
	s.data = o
	if boucle.y > 0:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = avance + boucle.x
		s.loop_end = avance + boucle.y
	ResourceSaver.save(s, Sonorites.DOSSIER + "%s_%d.res" % [quoi, b], ResourceSaver.FLAG_COMPRESS)


static func _hz(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)


## Ajoute à `v` une sinusoïde qui s'éteint : fréquence, force, durée pour perdre 60 dB, phase, début.
func _mode(v: PackedFloat32Array, f: float, a: float, t60: float, phase := 0.0, debut := 0) -> void:
	if f > C * 0.46 or absf(a) < 0.00001:
		return
	var w := TAU * f / C
	var r := pow(10.0, -3.0 / (t60 * C))
	var k := 2.0 * r * cos(w)
	var r2 := r * r
	var y1 := a * sin(phase)
	var y2 := a * sin(phase - w) / r
	var fin := mini(v.size(), debut + int(t60 * 1.35 * C))
	for i in range(debut, fin):
		v[i] += y1
		var y := k * y1 - r2 * y2
		y2 = y1
		y1 = y


## Un souffle court : `doux` de 0 (clair) à 1 (sourd).
func _souffle(v: PackedFloat32Array, a: float, t60: float, doux: float, montee := 0.0006) -> void:
	var y := 0.0
	var f := 1.0 - doux * 0.97
	var r := pow(10.0, -3.0 / (t60 * C))
	var e := a
	for i in mini(v.size(), int(t60 * 1.3 * C)):
		y += (alea.randf_range(-1.0, 1.0) - y) * f
		v[i] += y * e * minf(i / (montee * C), 1.0)
		e *= r


# --- Cordes frappées, cordes pincées ------------------------------------------------------------------------------------------------------

func _piano(b: int) -> PackedFloat32Array:
	var v := PackedFloat32Array()
	var h := clampf((b - 28) / 64.0, 0.0, 1.0)                # 0 : grave, 1 : aigu
	v.resize(int(C * lerpf(3.2, 2.0, h)))
	var f0 := _hz(b)
	var raideur := 0.00022 * pow(2.0, (b - 45) / 11.0)
	var long := lerpf(11.0, 2.2, pow(h, 0.7))
	var nb := mini(int(lerpf(34.0, 7.0, h)), int(11500.0 / f0))
	for n in range(1, nb + 1):
		var f := f0 * n * sqrt(1.0 + raideur * n * n)
		var a := absf(sin(PI * n * 0.121)) * pow(n, -0.72) * exp(-f / lerpf(1900.0, 4200.0, h))
		if b < 40 and n == 1:
			a *= 0.55                                          # une corde grave fait surtout entendre ses harmoniques
		var vite := long / (1.0 + 0.34 * n)
		var p := alea.randf_range(-0.4, 0.4)
		# Deux cordes presque à l'unisson : la note s'éteint vite, puis longuement.
		_mode(v, f * 1.00016, a * 0.62, vite * 0.36, p)
		_mode(v, f * 0.99978, a * 0.42, vite, p + 0.5)
	var bois := PackedFloat32Array()                              # le marteau et la table
	bois.resize(v.size())
	_souffle(bois, 0.16, 0.05, lerpf(0.90, 0.60, h))
	for m: Array in [[88.0, 0.10, 0.16], [143.0, 0.07, 0.12], [262.0, 0.05, 0.09], [510.0, 0.03, 0.06]]:
		_mode(bois, m[0], m[1], m[2])
	for i in v.size():
		v[i] = (v[i] * minf(i / (0.0016 * C), 1.0)) + bois[i]
	return v


func _harpe(b: int) -> PackedFloat32Array:
	var v := PackedFloat32Array()
	var h := clampf((b - 36) / 52.0, 0.0, 1.0)
	v.resize(int(C * lerpf(3.2, 2.0, h)))
	var f0 := _hz(b)
	var long := lerpf(6.5, 2.4, h)
	for n in range(1, mini(int(lerpf(22.0, 8.0, h)), int(10000.0 / f0)) + 1):
		var a := absf(sin(PI * n * 0.36)) * pow(n, -1.25) * exp(-f0 * n / 5200.0)
		var p := alea.randf_range(-0.2, 0.2)
		_mode(v, f0 * n * sqrt(1.0 + 0.00006 * n * n), a, long / (1.0 + 0.42 * (n - 1)), p)
		_mode(v, f0 * n * 1.0007, a * 0.25, long * 0.7 / (1.0 + 0.42 * (n - 1)), p)
	var doigt := PackedFloat32Array()
	doigt.resize(v.size())
	_souffle(doigt, 0.10, 0.028, 0.72)
	_mode(doigt, 172.0, 0.05, 0.11)
	_mode(doigt, 318.0, 0.035, 0.08)
	for i in v.size():
		v[i] = v[i] * minf(i / (0.0011 * C), 1.0) + doigt[i]
	return v


## Corde pincée. `t60` : durée ; `terne` : filtre dans la boucle ; `ou` : où l'on pince (part de la corde) ; `caisse` :
## résonances du bois [Hz, largeur, force] ; `clair` : le doigt (0 sourd, 1 net).
func _pincee(b: int, duree: float, t60: float, terne: float, ou: float, caisse: Array, clair: float) -> PackedFloat32Array:
	var f0 := _hz(b)
	var n_ := int(C * duree)
	var v := PackedFloat32Array()
	v.resize(n_)
	var p := C / f0
	var d := terne * clampf(0.55 + 0.45 * (330.0 / f0), 0.25, 1.0) * 0.5
	var n := int(floorf(p - d - 0.1))
	var reste := p - d - n
	var c := (1.0 - reste) / (1.0 + reste)
	var g := pow(10.0, -3.0 * p / (C * t60 * clampf(pow(260.0 / f0, 0.35), 0.45, 1.6)))
	# Le doigt tire la corde à cet endroit (d'où ses harmoniques), l'arrondit, et y laisse un peu de grain.
	var ligne := PackedFloat32Array()
	ligne.resize(n + 1)
	for i in n + 1:
		ligne[i] = (1.0 if float(i) / (n + 1) < ou else -ou / (1.0 - ou)) + alea.randf_range(-0.10, 0.10)
	var rondeur := clampf(clair * pow(f0 / 196.0, 0.35), 0.05, 0.9)
	var y := 0.0
	var z := 0.0
	for passe in 3:                                         # la corde est une boucle : on lisse jusqu'à ce que les bouts se rejoignent
		for i in n + 1:
			y += (ligne[i] - y) * rondeur
			z += (y - z) * rondeur
			if passe == 2:
				ligne[i] = z
	var k := 0
	var avant := 0.0
	var ax := 0.0
	var ay := 0.0
	for i in n_:
		var x := ligne[k]
		v[i] = x
		var q := (1.0 - d) * x + d * avant
		avant = x
		var s := c * q + ax - c * ay
		ax = q
		ay = s
		ligne[k] = s * g
		k += 1
		if k >= n:
			k = 0
	return _dans_la_caisse(v, caisse)


## Fait résonner le bois autour d'un son.
func _dans_la_caisse(v: PackedFloat32Array, caisse: Array) -> PackedFloat32Array:
	var r := v.duplicate()
	for m: Array in caisse:
		var w: float = TAU * float(m[0]) / C
		var a := exp(-PI * float(m[1]) / C)
		var k := 2.0 * a * cos(w)
		var a2 := a * a
		var g: float = float(m[2]) * (1.0 - a) * 2.2
		var y1 := 0.0
		var y2 := 0.0
		for i in v.size():
			var y := g * v[i] + k * y1 - a2 * y2
			r[i] += y
			y2 = y1
			y1 = y
	return r


func _marimba(b: int) -> PackedFloat32Array:
	var v := PackedFloat32Array()
	var h := clampf((b - 45) / 34.0, 0.0, 1.0)
	v.resize(int(C * lerpf(1.7, 1.0, h)))
	var f0 := _hz(b)
	_mode(v, f0, 1.0, lerpf(1.9, 0.75, h))
	_mode(v, f0 * 2.003, 0.035, lerpf(0.6, 0.3, h))
	_mode(v, f0 * 3.98, 0.26, lerpf(0.34, 0.14, h))
	_mode(v, f0 * 9.72, 0.09, 0.055)
	_mode(v, f0 * 15.6, 0.03, 0.03)
	_souffle(v, 0.30, 0.018, 0.86)
	for i in v.size():
		v[i] *= minf(i / (0.0013 * C), 1.0)
	return v


# --- Notes tenues ---------------------------------------------------------------------------------------------------------------------------------

## Une longueur de boucle qui contient un nombre entier de vibrations : [échantillons, fréquence exacte].
func _boucle_juste(f0: float, duree: float) -> Array:
	var mieux := INF
	var r := [0, f0]
	for n in range(int(duree * C * 0.97), int(duree * C * 1.03)):
		var tours := f0 * n / C
		var e := absf(tours - roundf(tours)) / tours
		if e < mieux:
			mieux = e
			r = [n, roundf(tours) * C / n]
	return r


## Un souffle filtré autour de `f`, long de `n`, qui se raccorde à lui-même sur les `boucle` derniers échantillons.
func _souffle_de(n: int, boucle: int, f: float, largeur: float) -> PackedFloat32Array:
	var fondu := mini(int(0.05 * C), boucle / 4)
	var w := TAU * f / C
	var a := exp(-PI * largeur / C)
	var k := 2.0 * a * cos(w)
	var brut := PackedFloat32Array()
	brut.resize(n)
	var y1 := 0.0
	var y2 := 0.0
	for i in n:
		var y := alea.randf_range(-1.0, 1.0) * (1.0 - a) * 3.0 + k * y1 - a * a * y2
		brut[i] = y
		y2 = y1
		y1 = y
	for i in fondu:                                       # la fin ressemble à ce qui précède le début de la boucle
		var u := float(i) / fondu
		var j := n - fondu + i
		brut[j] = brut[j] * sqrt(1.0 - u) + brut[j - boucle] * sqrt(u)
	return brut


## Ce que la caisse du violon laisse passer, en force.
static func _bois_du_violon(f: float) -> float:
	var r := 0.16 * exp(-f / 5200.0)
	for m: Array in [[278.0, 60.0, 0.9], [452.0, 90.0, 1.0], [555.0, 90.0, 0.95], [830.0, 170.0, 0.55], [1180.0, 260.0, 0.55], [1700.0, 420.0, 0.32], [2650.0, 850.0, 0.62], [3700.0, 1100.0, 0.20]]:
		var x := (f - float(m[0])) / float(m[1])
		r += float(m[2]) / (1.0 + x * x)
	return r / (1.0 + pow(f / 5200.0, 4.0))


func _violon(b: int) -> Array:
	var debut := int(0.34 * C)
	var juste := _boucle_juste(_hz(b), 0.72)
	var boucle: int = juste[0]
	var f0: float = juste[1]
	var n := debut + boucle
	var v := PackedFloat32Array()
	v.resize(n)
	var nb := mini(int(12500.0 / f0), 46)
	var a := PackedFloat32Array()
	var da := PackedFloat32Array()
	var ecart := 0.0105                                   # vibrato : dix-huit centièmes de demi-ton de chaque côté
	for h in range(1, nb + 1):
		var g := pow(h, -0.92)
		var haut := _bois_du_violon(f0 * h * (1.0 + ecart)) * g
		var bas := _bois_du_violon(f0 * h * (1.0 - ecart)) * g
		a.append((haut + bas) * 0.5)
		da.append((haut - bas) * 0.5)
	var vib := 4.0 / (float(boucle) / C)                      # quatre balancements par boucle
	var phase := 0.0
	var archet := _souffle_de(n, boucle, minf(f0 * 4.0, 3400.0), 2600.0)
	for i in n:
		var t := float(i) / C
		var x := sin(TAU * vib * (t - float(debut) / C))
		var pris := smoothstep(0.08, 0.30, t)                   # le vibrato vient après l'attaque
		x *= pris
		phase += TAU * f0 * (1.0 + ecart * x + 0.004 * exp(-t * 40.0)) / C
		var c2 := 2.0 * cos(phase)
		var s1 := sin(phase)
		var s0 := 0.0
		var y := 0.0
		var mord := smoothstep(0.0, 0.11, t)
		for h in nb:
			y += s1 * (a[h] + da[h] * x) * (1.0 if h < 4 else mord)
			var s := c2 * s1 - s0
			s0 = s1
			s1 = s
		var gratte := 0.05 + 0.34 * exp(-t * 26.0)
		v[i] = (y + archet[i] * gratte * 1.3) * smoothstep(0.0, 0.055, t)
	# La phase au bout de la boucle est exactement celle du début : le vibrato est nul en moyenne.
	return [v, Vector2i(debut, n)]


func _flute(b: int) -> Array:
	var debut := int(0.32 * C)
	var juste := _boucle_juste(_hz(b), 0.80)
	var boucle: int = juste[0]
	var f0: float = juste[1]
	var n := debut + boucle
	var v := PackedFloat32Array()
	v.resize(n)
	var h := clampf((b - 70) / 18.0, 0.0, 1.0)
	var force: Array[float] = [1.0, lerpf(0.46, 0.20, h), lerpf(0.20, 0.07, h), lerpf(0.075, 0.02, h), 0.022, 0.008]
	var vib := 4.0 / (float(boucle) / C)
	var phase := 0.0
	var air := _souffle_de(n, boucle, f0, 520.0)
	var air_haut := _souffle_de(n, boucle, f0 * 2.6, 3000.0)
	for i in n:
		var t := float(i) / C
		var x := sin(TAU * vib * (t - float(debut) / C)) * smoothstep(0.12, 0.32, t)
		phase += TAU * f0 * (1.0 + 0.0030 * x - 0.010 * exp(-t * 45.0)) / C
		var y := 0.0
		for k in force.size():
			y += force[k] * (1.0 + x * (0.10 + 0.13 * k)) * sin(phase * (k + 1) + 0.6 * k)
		y += 0.22 * exp(-t * 30.0) * sin(phase * 2.0)
		var pris := smoothstep(0.0, 0.060, t)
		v[i] = y * pris + (air[i] * 0.09 + air_haut[i] * 0.030) * (0.6 + 1.8 * exp(-t * 22.0)) * smoothstep(0.0, 0.02, t)
	return [v, Vector2i(debut, n)]


# --- Percussions -----------------------------------------------------------------------------------------------------------------------------------

func _percussion(b: int) -> PackedFloat32Array:
	match b:
		0: return _peau(0.55, 126.0, 49.0, 0.030, 0.42, 0.18, 0.012, 1.0)
		3: return _peau(0.60, 205.0, 138.0, 0.045, 0.46, 0.14, 0.02, 0.75)
		4: return _peau(0.85, 122.0, 78.0, 0.055, 0.70, 0.14, 0.02, 0.85)
		1:
			var v := PackedFloat32Array()
			v.resize(int(0.42 * C))
			for m: Array in [[186.0, 0.55, 0.16], [331.0, 0.34, 0.11], [470.0, 0.16, 0.07]]:
				_mode(v, m[0], m[1], m[2])
			var timbre := _souffle_aigu(v.size(), 0.62)
			var e := 0.0
			for i in v.size():
				var t := float(i) / C
				e = 0.62 * exp(-t * 26.0) + 0.42 * exp(-t * 11.0)
				v[i] = v[i] * minf(t / 0.0009, 1.0) + timbre[i] * e * minf(t / 0.0012, 1.0)
			return v
		2: return _metal(0.16, 62.0, 0.0, 0.80)
		5: return _metal(0.75, 7.5, 0.0, 0.72)
		6:
			var v := _metal(1.9, 2.4, 0.004, 0.34)
			for m: Array in [[2310.0, 0.10, 1.4], [3170.0, 0.13, 1.1], [4480.0, 0.09, 0.9], [5230.0, 0.05, 0.7], [812.0, 0.04, 0.8]]:
				_mode(v, m[0], m[1], m[2])
			return v
	return _metal(2.4, 2.0, 0.012, 0.85)


## Une peau tendue : la note glisse de `f1` à `f2`.
func _peau(duree: float, f1: float, f2: float, glisse: float, t60: float, claque: float, sec: float, corps: float) -> PackedFloat32Array:
	var v := PackedFloat32Array()
	v.resize(int(duree * C))
	var phase := 0.0
	var y := 0.0
	for i in v.size():
		var t := float(i) / C
		phase += TAU * (f2 + (f1 - f2) * exp(-t / glisse)) / C
		y += (alea.randf_range(-1.0, 1.0) - y) * 0.35
		v[i] = (corps * sin(phase) * exp(-6.9 * t / t60) + 0.22 * sin(phase * 1.59) * exp(-6.9 * t / (t60 * 0.45)) + y * claque * exp(-t / sec) * 2.4) * minf(t / 0.0012, 1.0)
	return v


func _souffle_aigu(n: int, garde: float) -> PackedFloat32Array:
	var v := PackedFloat32Array()
	v.resize(n)
	var bas := 0.0
	var bas2 := 0.0
	for i in n:
		var x := alea.randf_range(-1.0, 1.0)
		bas += (x - bas) * garde * 0.35
		bas2 += (x - bas - bas2) * 0.20
		v[i] = x - bas - bas2
	return v


## Une cymbale : un faisceau de sons qui ne s'accordent pas, et du souffle aigu. `vite` : à quelle vitesse elle s'éteint.
func _metal(duree: float, vite: float, montee: float, souffle: float) -> PackedFloat32Array:
	var n := int(duree * C)
	var v := _souffle_aigu(n, 0.9)
	var f: Array[float] = []
	var ph: Array[float] = []
	for k in 9:
		f.append([2050.0, 2790.0, 3410.0, 4150.0, 5230.0, 6100.0, 7270.0, 8420.0, 9760.0][k] * alea.randf_range(0.985, 1.015))
		ph.append(alea.randf() * TAU)
	for i in n:
		var t := float(i) / C
		var s := 0.0
		if vite > 20.0 or i % 1 == 0:
			for k in 9:
				ph[k] += TAU * f[k] / C
				s += sin(ph[k] + 1.6 * sin(ph[(k + 3) % 9] * 0.37)) * (1.0 - 0.06 * k)
		var e := exp(-t * vite) * 0.75 + exp(-t * vite * 5.0) * 0.6
		v[i] = (v[i] * souffle + s * 0.10) * e * (1.0 if montee <= 0.0 else lerpf(0.55, 1.0, smoothstep(0.0, montee * 8.0, t))) * minf(t / 0.0008, 1.0)
	return v


func _clic() -> PackedFloat32Array:
	var v := PackedFloat32Array()
	v.resize(int(0.12 * C))
	for m: Array in [[1980.0, 0.7, 0.07], [3260.0, 0.4, 0.05], [4710.0, 0.2, 0.03]]:
		_mode(v, m[0], m[1], m[2])
	_souffle(v, 0.3, 0.01, 0.3)
	return v


## Des centaines de mains, qui bouclent.
func _applaudissements() -> PackedFloat32Array:
	var n := int(4.0 * C)
	var v := PackedFloat32Array()
	v.resize(n)
	for k in 760:
		var de := alea.randi() % n
		var f := alea.randf_range(750.0, 2100.0)
		var g := alea.randf_range(0.10, 0.55) * alea.randf_range(0.4, 1.0)
		var w := TAU * f / C
		var a := exp(-PI * f * 0.75 / C)
		var c := 2.0 * a * cos(w)
		var y1 := 0.0
		var y2 := 0.0
		for i in int(0.022 * C):
			var y := alea.randf_range(-1.0, 1.0) * g * exp(-i / (0.0035 * C)) + c * y1 - a * a * y2
			v[(de + i) % n] += y
			y2 = y1
			y1 = y
	return v
