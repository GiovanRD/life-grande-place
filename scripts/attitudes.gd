class_name Attitudes
## Les gestes et les danses en solo, écrits comme des suites d'attitudes (voir Pose). Le poids passe d'une jambe à
## l'autre, le buste répond au bassin et la tête suit : c'est ce qui rend un geste naturel.
##
## `t` : secondes depuis le début du geste ; `b` : temps de la musique ; `k` : taille du personnage (1 : épaules à 1,40 m).

const CONNUES: Array[String] = ["reverence", "hourra", "coeur", "reflechir", "inviter", "accepter", "refuser",
	"valse", "papillon", "balancier", "disco", "toupie", "vague"]


static func remplir(nom: String, t: float, b: float, k: float, dame: bool, p: Pose) -> void:
	p.debout()
	match nom:
		"reverence": reverence(p, smoothstep(0.0, 0.95, t) - smoothstep(1.9, 2.9, t), dame)
		"hourra": _hourra(p, t)
		"coeur": _coeur(p, t, k)
		"reflechir": _reflechir(p, t, k)
		"inviter": inviter(p, t, k)
		"accepter": accepter(p, t, k)
		"refuser": _refuser(p, t, k)
		"valse": _valse(p, b)
		"papillon": _papillon(p, b)
		"balancier": _balancier(p, b)
		"disco": _disco(p, b)
		"toupie": _toupie(p, b)
		"vague": _vague(p, b)


# --- Pas ---------------------------------------------------------------------------------------------------------------------

## Pose les pieds selon une suite de pas qui se répète, un par temps : [pied, x, z, lacet en degrés]. Le pied décolle
## peu avant le temps suivant et se pose pile dessus.
static func pas(p: Pose, suite: Array, b: float, vol := 0.6, leve := 0.05) -> void:
	var n := suite.size()
	var i := floori(b)
	for c in 2:
		var de := i
		while int(suite[posmod(de, n)][0]) != c:
			de -= 1
		var vers := i + 1
		while int(suite[posmod(vers, n)][0]) != c:
			vers += 1
		var a: Array = suite[posmod(de, n)]
		var z: Array = suite[posmod(vers, n)]
		var u := clampf((b - (vers - vol)) / vol, 0.0, 1.0)
		var s := smoothstep(0.0, 1.0, u)
		var pa := Vector3(a[1], 0, a[2])
		var pz := Vector3(z[1], 0, z[2])
		p.pied[c] = pa.lerp(pz, s) + Vector3(0, leve * sin(PI * u), 0)
		p.pied_lacet[c] = lerp_angle(deg_to_rad(a[3]), deg_to_rad(z[3]), s)
		# Le talon quitte le sol le premier, puis la pointe se pose avant le talon.
		p.pied_leve[c] = 0.55 * smoothstep(-0.30, 0.25, (b - (vers - vol)) / vol) * (1.0 - smoothstep(0.45, 1.0, u)) + 0.16 * smoothstep(0.7, 1.0, u) * (1.0 - smoothstep(0.0, 0.18, b - de))


## Rebond des genoux à chaque temps, de 0 à 1.
static func _rebond(b: float) -> float:
	return 0.5 - 0.5 * cos(TAU * b)


# --- Émotions ------------------------------------------------------------------------------------------------------------------

## Révérence d'une dame, ou salut incliné. `a` : de 0 (debout) à 1 (au plus bas).
static func reverence(p: Pose, a: float, dame: bool) -> void:
	if dame:
		p.pied[1] = Vector3(-0.10, 0, 0).lerp(Vector3(0.09, 0, -0.30), smoothstep(0.0, 0.5, a))
		p.pied_leve[1] = 0.75 * a
		p.pied_lacet[1] = -0.35 * a
		p.genou[0] = 0.35
		p.genou[1] = 0.6
		p.bassin += Vector3(0.02, -0.22, -0.10) * a
		p.b_bassin = Pose.tourne(0.0, 0.06 * a)
		p.b_buste = Pose.tourne(0.10 * a, 0.20 * a, 0.05 * a)
		p.b_tete = Pose.tourne(0.05 * a, 0.52 * a, 0.10 * a)
		for c in 2:                                              # elle tient sa robe
			p.haut[c] = p.haut[c].lerp(Vector3(0.62, -0.85, 0.0), a)
			p.avant[c] = p.avant[c].lerp(Vector3(0.55, -0.80, 0.30), a)
		return
	p.pied[1] = Vector3(-0.10, 0, 0).lerp(Vector3(-0.09, 0, -0.20), smoothstep(0.0, 0.5, a))
	p.pied_lacet[1] = -0.5 * a - 0.14 * (1.0 - a)
	p.bassin += Vector3(0.02, -0.035, -0.13) * a
	p.b_bassin = Pose.tourne(0.0, 0.34 * a)
	p.b_buste = Pose.tourne(0.0, 0.78 * a)
	p.b_tete = Pose.tourne(0.0, 0.92 * a)
	p.haut[1] = p.haut[1].lerp(Vector3(0.25, -0.75, 0.62), a)     # une main sur le cœur
	p.avant[1] = p.avant[1].lerp(Vector3(-0.92, 0.22, 0.35), a)
	p.haut[0] = p.haut[0].lerp(Vector3(0.55, -0.70, -0.55), a)    # l'autre s'ouvre en arrière
	p.avant[0] = p.avant[0].lerp(Vector3(0.55, -0.55, -0.35), a)


static func _hourra(p: Pose, t: float) -> void:
	var u := fposmod(t, 0.78) / 0.78
	var plie := smoothstep(0.0, 0.22, u) * (1.0 - smoothstep(0.22, 0.36, u)) + smoothstep(0.80, 0.90, u) * (1.0 - smoothstep(0.90, 1.0, u))
	var vol := clampf((u - 0.34) / 0.48, 0.0, 1.0)
	var h := 0.60 * vol * (1.0 - vol)
	p.bassin.y += h * 1.1 - 0.11 * plie
	for c in 2:
		p.pied[c].y = h
		p.pied_leve[c] = 0.75 * sin(PI * vol) + 0.25 * smoothstep(0.24, 0.36, u) * (1.0 - vol)
		var s := sin(t * 11.0 + c) * 0.16
		p.haut[c] = Vector3(0.50 + s * 0.4, 0.85 - 0.25 * plie, 0.12)
		p.avant[c] = Vector3(0.16 + s, 1.0, 0.10 + 0.2 * plie)
	p.b_buste = Pose.tourne(0.10 * sin(t * 4.0), -0.10 + 0.20 * plie)
	p.b_tete = Pose.tourne(0.12 * sin(t * 4.0), -0.22)


static func _coeur(p: Pose, t: float, k: float) -> void:
	var a := smoothstep(0.0, 0.7, t)
	var s := sin(t * 2.6)
	p.bassin += Vector3(0.035 * s, -0.01, 0)
	p.b_bassin = Pose.tourne(0.0, 0.0, 0.04 * s)
	p.b_buste = Pose.tourne(0.0, -0.04, -0.05 * s)
	p.b_tete = Pose.tourne(0.0, 0.05, 0.13 * s)
	for c in 2:
		var x := 1.0 if c == 0 else -1.0
		p.main[c] = Vector3(0.085 * x + 0.03 * s, 1.27 * k, 0.36 + 0.03 * sin(t * 5.2))
		p.main_force[c] = a
		p.coude[c] = Vector3(x, -0.45, -0.1)
		p.doigts[c] = Vector3(-0.42 * x, 0.90, 0.10)
		p.paume[c] = Vector3(-0.75 * x, -0.25, 0.55)
		p.paume_force[c] = a


static func _reflechir(p: Pose, t: float, k: float) -> void:
	var a := smoothstep(0.0, 0.8, t)
	var s := sin(t * 1.1)
	p.bassin += Vector3(0.05, -0.015, 0) * a                       # tout le poids sur une jambe
	p.b_bassin = Pose.tourne(-0.06, 0.0, -0.06 * a)
	p.pied[1] += Vector3(-0.03, 0, 0.09) * a
	p.pied_lacet[1] = -0.42
	p.b_buste = Pose.tourne(0.04 * s, 0.05, 0.03 * a)
	p.b_tete = Pose.tourne(0.16 * s, 0.05 + 0.05 * sin(t * 0.7), -0.10 * a)
	p.main[1] = Vector3(-0.045, 1.37 * k, 0.155 + 0.004 * s)
	p.main_force[1] = a
	p.coude[1] = Vector3(-0.25, -1.0, 0.25)
	p.doigts[1] = Vector3(0.25, 0.95, 0.05)
	p.paume[1] = Vector3(0.45, 0.1, -0.9)
	p.paume_force[1] = a
	p.main[0] = Vector3(-0.13, 1.06 * k, 0.21)
	p.main_force[0] = a
	p.coude[0] = Vector3(0.7, -0.9, -0.1)
	p.doigts[0] = Vector3(-1.0, 0.1, 0.1)
	p.paume[0] = Vector3(0.0, -0.2, -1.0)
	p.paume_force[0] = a


# --- Invitation à danser ---------------------------------------------------------------------------------------------------------

## Il s'incline, une main dans le dos, l'autre tendue ; puis il attend, la main offerte.
static func inviter(p: Pose, t: float, k: float) -> void:
	var a := smoothstep(0.0, 0.8, t)
	var salut := smoothstep(0.1, 0.9, t) - 0.72 * smoothstep(1.5, 2.3, t)
	var attente := smoothstep(2.0, 3.0, t)
	var souffle := sin(t * 1.7) * attente
	p.pied[0] = Vector3(0.10, 0, 0.13 * smoothstep(0.0, 0.5, t)) + Vector3(0, 0.04 * sin(PI * clampf(t * 2.0, 0.0, 1.0)), 0)
	p.pied_leve[1] = 0.22 * a
	p.bassin += Vector3(0.0, -0.03 * a, 0.045 * a - 0.05 * salut)
	p.b_bassin = Pose.tourne(-0.10 * a, 0.20 * salut)
	p.b_buste = Pose.tourne(-0.16 * a, 0.46 * salut + 0.012 * souffle)
	p.b_tete = Pose.tourne(0.02, 0.40 * salut - 0.03 * attente, 0.05 * souffle)
	p.main[0] = Vector3(0.10, (1.00 + 0.012 * souffle) * k, 0.53)
	p.main_force[0] = a
	p.coude[0] = Vector3(0.55, -0.9, -0.2)
	p.doigts[0] = Vector3(-0.18, 0.12, 1.0)
	p.paume[0] = Vector3(-0.12, 1.0, 0.0)
	p.paume_force[0] = a
	p.haut[1] = p.haut[1].lerp(Vector3(0.38, -0.80, -0.50), a)     # l'autre main au creux du dos
	p.avant[1] = p.avant[1].lerp(Vector3(-0.90, -0.12, -0.32), a)


## Une petite révérence, un sourire de la tête, et la main se pose dans celle qui est tendue.
static func accepter(p: Pose, t: float, k: float) -> void:
	var a := smoothstep(0.0, 0.5, t) - smoothstep(0.75, 1.35, t)
	reverence(p, a * 0.45, true)
	var m := smoothstep(0.35, 1.2, t)
	p.main[1] = Vector3(-0.09, 1.045 * k, 0.52)
	p.main_force[1] = m
	p.coude[1] = Vector3(-0.6, -0.8, -0.2)
	p.doigts[1] = Vector3(0.1, -0.15, 1.0)
	p.paume[1] = Vector3(0.0, -1.0, -0.1)
	p.paume_force[1] = m


static func _refuser(p: Pose, t: float, k: float) -> void:
	var a := smoothstep(0.0, 0.5, t) - smoothstep(1.8, 2.5, t)
	p.bassin += Vector3(0.03, -0.01, -0.03) * a
	p.b_buste = Pose.tourne(0.10 * a, 0.16 * a)
	p.b_tete = Pose.tourne(0.10 * a + 0.24 * sin(t * 7.0) * a, 0.22 * a, 0.10 * a)
	p.main[1] = Vector3(0.03, 1.24 * k, 0.17)                      # la main sur le cœur, en excuse
	p.main_force[1] = a
	p.coude[1] = Vector3(-0.9, -0.6, 0.0)
	p.doigts[1] = Vector3(0.95, 0.30, 0.0)
	p.paume[1] = Vector3(0.0, 0.0, -1.0)
	p.paume_force[1] = a


# --- Danses ------------------------------------------------------------------------------------------------------------------------

## Le carré de la valse, comme si un partenaire était là.
static func _valse(p: Pose, b: float) -> void:
	pas(p, [[0, 0.10, 0.36, 4], [1, -0.42, 0.36, -6], [0, -0.22, 0.36, 4], [1, -0.42, 0.0, -6], [0, 0.10, 0.0, 4], [1, -0.10, 0.0, -6]], b)
	var x := (p.pied[0] + p.pied[1]) * 0.5
	var mesure := fposmod(b, 3.0)
	var monte := smoothstep(0.5, 1.8, mesure) * (1.0 - smoothstep(2.3, 3.0, mesure))
	p.bassin = Vector3(x.x, -0.045 + 0.075 * monte, x.z - 0.02)
	for c in 2:
		p.pied_leve[c] = maxf(p.pied_leve[c], 0.42 * monte)
	var cote := sin(TAU * b / 6.0)
	p.b_bassin = Pose.tourne(0.10 * cote, 0.0, 0.03 * cote)
	p.b_buste = Pose.tourne(0.14 * cote, -0.04, 0.09 * cote * monte)
	p.b_tete = Pose.tourne(0.30 + 0.14 * cote, -0.06, 0.05 * cote)
	p.haut[0] = Vector3(0.95, -0.05, 0.25)
	p.avant[0] = Vector3(0.62, 0.52, 0.58)
	p.haut[1] = Vector3(0.80, -0.28, 0.52)
	p.avant[1] = Vector3(-0.62, 0.02, 0.78)


## Les bras battent comme des ailes, le corps passe d'un pied à l'autre.
static func _papillon(p: Pose, b: float) -> void:
	pas(p, [[1, -0.30, 0.02, -14], [0, -0.10, -0.06, 6], [1, -0.30, 0.02, -14], [0, 0.30, 0.02, 14], [1, 0.10, -0.06, -6], [0, 0.30, 0.02, 14]], b, 0.62, 0.06)
	var s := sin(TAU * (b + 1.6) / 6.0)
	var m := fposmod(b, 3.0)
	var monte := smoothstep(0.4, 1.6, m) * (1.0 - smoothstep(2.2, 3.0, m))
	p.bassin = Vector3(0.20 * s, -0.05 + 0.06 * monte, -0.01)
	for c in 2:
		p.pied_leve[c] = maxf(p.pied_leve[c], 0.40 * monte)
	p.b_bassin = Pose.tourne(0.20 * s, 0.0, -0.05 * s)
	p.b_buste = Pose.tourne(0.28 * s, -0.10 * monte, 0.13 * s)
	p.b_tete = Pose.tourne(0.40 * s, -0.12 * monte, 0.16 * s)
	var aile := cos(TAU * (b - 0.55) / 3.0)
	var suite := cos(TAU * (b - 0.95) / 3.0)                          # l'avant-bras et la main suivent avec un retard
	for c in 2:
		var d := (0.14 if c == 0 else -0.14) * s
		p.haut[c] = Vector3(1.0, -0.30 - 0.62 * aile + d, 0.06)
		p.avant[c] = Vector3(1.0, 0.05 - 0.85 * suite + d, 0.18)


## Un balancement tranquille : pas de côté, hanches et épaules qui se répondent.
static func _balancier(p: Pose, b: float) -> void:
	pas(p, [[1, -0.26, 0.0, -10], [0, -0.04, 0.03, 6], [0, 0.26, 0.0, 10], [1, 0.04, 0.03, -6]], b, 0.58, 0.045)
	var s := sin(TAU * (b + 0.72) / 4.0)
	var r := _rebond(b)
	p.bassin = Vector3(0.15 * s, -0.035 - 0.030 * r, 0.0)
	p.b_bassin = Pose.tourne(0.16 * s, 0.03, 0.09 * s)
	p.b_buste = Pose.tourne(-0.14 * s, 0.05 + 0.03 * r, -0.07 * s)
	p.b_tete = Pose.tourne(0.10 * s, 0.04 + 0.05 * r, 0.10 * s)
	for c in 2:
		var x := 1.0 if c == 0 else -1.0
		p.haut[c] = Vector3(0.42, -0.88, 0.18 - 0.34 * s * x)
		p.avant[c] = Vector3(-0.10 + 0.20 * r, 0.30 + 0.12 * s * x, 0.92)


## Le bras monte en diagonale et redescend à la hanche, le bassin marque chaque temps.
static func _disco(p: Pose, b: float) -> void:
	pas(p, [[1, -0.24, 0.0, -16], [0, 0.16, 0.04, 26], [1, -0.24, 0.0, -16], [0, 0.16, 0.04, 26]], b, 0.45, 0.05)
	var haut_ := 0.5 - 0.5 * cos(PI * b)                               # un temps en haut, un temps en bas
	haut_ = smoothstep(0.12, 0.88, haut_)
	var r := _rebond(b)
	p.bassin = Vector3(-0.05 + 0.07 * sin(PI * b), -0.045 - 0.025 * r, 0.0)
	p.b_bassin = Pose.tourne(lerpf(0.26, -0.16, haut_), 0.02, 0.10 * sin(PI * b))
	p.b_buste = Pose.tourne(lerpf(0.44, -0.30, haut_), lerpf(0.10, -0.08, haut_), lerpf(0.10, -0.10, haut_))
	p.b_tete = Pose.tourne(lerpf(0.35, -0.42, haut_), lerpf(0.16, -0.16, haut_))
	p.haut[1] = Vector3(lerpf(-0.30, 0.62, haut_), lerpf(-0.78, 0.76, haut_), lerpf(0.55, 0.10, haut_))
	p.avant[1] = Vector3(lerpf(-0.72, 0.58, haut_), lerpf(-0.45, 0.86, haut_), lerpf(0.55, 0.08, haut_))
	p.haut[0] = Vector3(0.72, -0.62, -0.18)                            # l'autre main sur la hanche
	p.avant[0] = Vector3(-0.66, -0.52, 0.42)


## Tours enchaînés sur les pointes, bras en couronne ; le regard reste devant puis rattrape le corps.
static func _toupie(p: Pose, b: float) -> void:
	var tour := -PI * b
	for c in 2:
		var n := floori(b)
		if posmod(n, 2) != c:
			n -= 1
		var x := 0.075 if c == 0 else -0.075
		var u := clampf((b - (n + 2 - 0.62)) / 0.62, 0.0, 1.0)
		var s := smoothstep(0.0, 1.0, u)
		p.pied[c] = (Basis(Vector3.UP, -PI * n) * Vector3(x, 0, 0)).lerp(Basis(Vector3.UP, -PI * (n + 2)) * Vector3(x, 0, 0), s) + Vector3(0, 0.05 * sin(PI * u), 0)
		p.pied_lacet[c] = tour + (0.10 if c == 0 else -0.10)
		p.pied_leve[c] = 0.55 + 0.15 * sin(PI * u)
	p.bassin = Vector3(0, 0.045 + 0.012 * _rebond(b), 0)
	var vite := fposmod(b * 0.5, 1.0)
	var regard := -TAU * (floorf(b * 0.5) + smoothstep(0.42, 0.92, vite))
	p.b_bassin = Pose.tourne(tour)
	p.b_buste = Pose.tourne(tour - 0.10, -0.05)
	p.b_tete = Pose.tourne(tour + clampf(regard - tour, -1.15, 1.15), -0.06)
	for c in 2:
		p.haut[c] = Vector3(0.72, 0.72, 0.30)
		p.avant[c] = Vector3(-0.52, 0.86, 0.12)


## Une onde qui part d'une main, traverse les épaules et ressort par l'autre.
static func _vague(p: Pose, b: float) -> void:
	var a := TAU * b / 3.0
	p.pied[0] = Vector3(0.19, 0, 0)
	p.pied[1] = Vector3(-0.19, 0, 0)
	p.pied_lacet[0] = 0.28
	p.pied_lacet[1] = -0.28
	var s := sin(a * 0.5)
	p.bassin = Vector3(0.09 * s, -0.045 - 0.02 * cos(a), 0.012 * sin(a))
	p.pied_leve[0] = 0.30 * maxf(-s, 0.0)
	p.pied_leve[1] = 0.30 * maxf(s, 0.0)
	p.b_bassin = Pose.tourne(0.08 * s, 0.05 * sin(a), 0.06 * s)
	p.b_buste = Pose.tourne(0.0, -0.06 * sin(a - 0.8), -0.10 * sin(a - 0.5))
	p.b_tete = Pose.tourne(0.32 * s, -0.04 * sin(a - 1.4), 0.10 * sin(a - 1.1))
	p.haut[0] = Vector3(1.0, 0.10 + 0.42 * sin(a + 1.2), 0.12)
	p.avant[0] = Vector3(1.0, 0.10 + 0.70 * sin(a + 2.1), 0.16)
	p.haut[1] = Vector3(1.0, 0.10 + 0.42 * sin(a - 1.2), 0.12)
	p.avant[1] = Vector3(1.0, 0.10 + 0.70 * sin(a - 2.1), 0.16)
