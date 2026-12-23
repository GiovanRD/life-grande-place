class_name ChantierLac
extends RefCounted
## Construit le Lac au papillon d'après PlanLac : rives, ponton, pavillons, barques, statue, pont, arbres, château,
## nénuphars et premier plan fleuri. Images de textures/feuillage_lac.png : 0 glycine, 1 rameau doré, 2 massif, 3 houppier.

const LUEUR := Color(1.0, 0.56, 0.22)

var f: Fabrique
var alea := RandomNumberGenerator.new()
var nature := ChantierNature.new()


func batir(atelier: Fabrique) -> void:
	f = atelier
	alea.seed = 1407
	nature.f = f
	nature.alea.seed = 88
	f.vers_soleil = Vector3(0.62, 0.34, -0.52)
	f.soleil_ = Color(1.10, 0.62, 0.40)
	f.ciel_haut = Color(0.30, 0.22, 0.46)
	f.ciel_bas = Color(0.62, 0.32, 0.40)
	f.ombrantes.append_array(["planches", "herbe", "galet", "coque", "allee", "pierre_usee"])
	f.feuilles.append_array(["feuillage_lac", "verdure", "dahlia", "lotus", "rideau", "feuilles", "herbes", "fleurs_nuit"])
	f.section = "rive"
	_rive()
	f.section = "fleurs"
	_bords_fleuris()
	f.section = "ponton"
	_ponton()
	for l in PlanLac.LANTERNES:
		_lanterne(Vector3(l.x, l.z, l.y), l.w, 0.72 if l.y > 28.0 else 0.3)
	for i in PlanLac.PAVILLONS.size():
		f.section = "pavillon%d" % i
		_pavillon(PlanLac.PAVILLONS[i], PlanLac.PAVILLONS_HAUT[i], i == 0)
	for i in PlanLac.BARQUES.size():
		f.section = "barque%d" % i
		_barque(PlanLac.BARQUES[i])
	f.section = "statue"
	_ilot()
	_statue()
	f.section = "pont"
	_pont()
	f.section = "arbres"
	for a in PlanLac.ARBRES:
		_arbre(a)
	f.section = "loin"
	_forets()
	_chateau()
	f.section = "nenuphars"
	for l in PlanLac.LOTUS:
		_nenuphar(l)
	f.section = "devant"
	_premier_plan()
	f.section = "piste"
	_piste()
	arche(f, Vector3(PlanLac.PORTAIL.x, PlanLac.ALLEE_H, PlanLac.PORTAIL.y), PI - 0.36, alea, "feuillage_lac")
	f.section = "sentier_lune"
	_vers_viperia()
	f.section = "peche"
	for i in PlanLac.PECHE.size():
		_coin_de_peche(i)


# --- Outils -----------------------------------------------------------------------------------------------------------------

## Une carte de végétation de `l` sur `h` mètres ; `p` est son milieu.
static func carte(f_: Fabrique, matiere: String, p: Vector3, l: float, h: float, n: Vector3, image: int, tourne := 0.0, face := Vector3.ZERO, vent := 1.0, clarte := 1.0) -> void:
	var s := f_.surface(matiere)
	var d := (face if face != Vector3.ZERO else n).normalized()
	var cote := Vector3.UP.cross(d).normalized() if absf(d.y) < 0.95 else Vector3.RIGHT
	var haut := d.cross(cote).normalized()
	var r := Basis(d, tourne)
	cote = r * cote * l * 0.5
	haut = r * haut * h * 0.5
	var coin := Vector2(image % 2, image / 2) * 0.5
	var debut := s.v.size()
	for q: Vector2 in [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]:
		f_.sommet(s, p + cote * (q.x * 2 - 1) + haut * (1 - q.y * 2), n.normalized(), coin + Vector2(0.006, 0.006) + q * 0.488)
		s.uv2[s.uv2.size() - 1] = Vector2(vent * (q.y if image == 0 else 1.0 - q.y * 0.7), fposmod(p.x * 0.37 + p.z * 0.73, 1.0))
		s.clarte[s.clarte.size() - 1] = clarte * (1.0 if image == 0 else 1.0 - 0.3 * q.y)
	s.idx.append_array([debut, debut + 1, debut + 2, debut, debut + 2, debut + 3])


func _carte(p: Vector3, t: float, n: Vector3, image: int, tourne := 0.0, face := Vector3.ZERO, vent := 1.0, clarte := 1.0) -> void:
	carte(f, "verdure" if image in [1, 3] else "feuillage_lac", p, t, t, n, image, tourne, face, vent, clarte)


func _au_hasard(r: float) -> Vector3:
	return Vector3(alea.randf_range(-1, 1), alea.randf_range(-1, 1), alea.randf_range(-1, 1)) * r


## Une grappe de glycine pendue à `p`, longue de `t` mètres : deux cartes croisées.
static func glycine(f_: Fabrique, matiere: String, p: Vector3, t: float, angle: float, clarte := 1.0) -> void:
	for k in 2:
		var d := Vector3(sin(angle + k * 1.57), 0, cos(angle + k * 1.57))
		carte(f_, matiere, p + Vector3(0, -t * 0.5, 0), t * 0.92, t, d + Vector3(0, 0.3, 0), 0, 0.0, d, 1.0, clarte)


## Volume arrondi (coussin, matelas, rocher) : `e` va de 0,3 (boîte douce) à 1 (œuf). `bosse` le cabosse.
func _galbe(m: String, c: Vector3, b: Basis, r: Vector3, e := 1.0, nu := 12, nv := 8, bosse := 0.0) -> void:
	var s := f.surface(m)
	var debut := s.v.size()
	var sel := alea.randf() * 40.0
	for j in nv + 1:
		var v := lerpf(-PI * 0.5, PI * 0.5, float(j) / nv)
		for i in nu + 1:
			var u := TAU * i / nu
			var p := Vector3(_puis(cos(v), e) * _puis(cos(u), e), _puis(sin(v), e), _puis(cos(v), e) * _puis(sin(u), e))
			var n := Vector3(_puis(cos(v), 2.0 - e) * _puis(cos(u), 2.0 - e) / r.x, _puis(sin(v), 2.0 - e) / r.y, _puis(cos(v), 2.0 - e) * _puis(sin(u), 2.0 - e) / r.z)
			if n.length_squared() < 0.000001:
				n = Vector3(0, signf(v), 0)
			if bosse > 0.0:
				var d := p.normalized()
				var h := sin(d.x * 3.1 + sel) * sin(d.y * 2.7 + sel * 1.3) + sin(d.z * 3.7 + sel * 0.7) * 0.7
				p *= 1.0 + bosse * h
			f.sommet(s, c + b * (p * r), (b * n).normalized(), Vector2(float(i) / nu * (r.x + r.z) * 3.0, float(j) / nv * r.y * 3.0) if bosse > 0.0 else Vector2(float(i) / nu, 0.5))
	for j in nv:
		for i in nu:
			var k := debut + j * (nu + 1) + i
			f.carre(s, k, k + 1, k + nu + 2, k + nu + 1)


static func _puis(x: float, e: float) -> float:
	return signf(x) * pow(absf(x), e)


## Coussin carré à quatre pointes, dans le plan xy de `b`.
func _coussin(m: String, c: Vector3, b: Basis, l: float) -> void:
	for face: float in [-1.0, 1.0]:
		var forme := func(u: float, v: float) -> Vector3:
			var x := u * 2.0 - 1.0
			var y := v * 2.0 - 1.0
			var g := pow(maxf((1.0 - x * x) * (1.0 - y * y), 0.0), 0.42)
			return c + b * Vector3(x * (0.90 + 0.10 * y * y) * l * 0.5, y * (0.90 + 0.10 * x * x) * l * 0.5, face * g * l * 0.21)
		f.nappe(m, forme, 6, 6, Vector2(1, 1), b.z * face)


## Vitre carrée portant toute l'image.
func _vitre(m: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, u0 := 0.0, u1 := 1.0) -> void:
	var s := f.surface(m)
	var o := f.sommet(s, a, n, Vector2(u0, 1))
	f.sommet(s, b, n, Vector2(u1, 1))
	f.sommet(s, c, n, Vector2(u1, 0))
	f.sommet(s, d, n, Vector2(u0, 0))
	f.carre(s, o, o + 1, o + 2, o + 3)


func _disque(m: String, c: Vector3, r: float, anneaux := 6, cotes := 40) -> void:
	var s := f.surface(m)
	var debut := s.v.size()
	f.nappe(m, func(u: float, v: float) -> Vector3: return c + Vector3(sin(u * TAU), 0, cos(u * TAU)) * r * v, cotes, anneaux, Vector2.ONE, Vector3.UP)
	for i in range(debut, s.v.size()):
		s.uv[i] = Vector2(s.v[i].x, s.v[i].z)


static func _cercle(c: Vector3, r: float, n := 48, a0 := 0.0, a1 := TAU) -> PackedVector3Array:
	var p := PackedVector3Array()
	for i in n + (0 if is_equal_approx(a1 - a0, TAU) else 1):
		var a := lerpf(a0, a1, float(i) / n)
		p.append(c + Vector3(sin(a), 0, cos(a)) * r)
	return p


# --- Lanternes ----------------------------------------------------------------------------------------------------------------

## Grande lanterne d'or à quatre vitres ; `t` : hauteur.
func _lanterne(p: Vector3, t: float, lacet := 0.0) -> void:
	var base := f.pose
	f.pose = Transform3D(Basis(Vector3.UP, lacet), p)
	f.boite("laiton", Vector3(0, 0.03, 0) * t, Vector3(0.50, 0.06, 0.50) * t, 1.0)
	f.boite("laiton", Vector3(0, 0.08, 0) * t, Vector3(0.43, 0.04, 0.43) * t, 1.0)
	var q := 0.178 * t
	for k in 4:
		var b := Basis(Vector3.UP, PI * 0.5 * k)
		_vitre("lanterne", b * Vector3(-q, 0.10 * t, q), b * Vector3(q, 0.10 * t, q), b * Vector3(q, 0.66 * t, q), b * Vector3(-q, 0.66 * t, q), b * Vector3.BACK)
		f.boite("laiton", b * Vector3(q, 0.38 * t, q), Vector3(0.042, 0.58, 0.042) * t, 1.0)
		f.boite("laiton", b * Vector3(q, 0.71 * t, q), Vector3(0.035, 0.09, 0.035) * t, 1.0)       # petits pinacles
	f.boite("laiton", Vector3(0, 0.675, 0) * t, Vector3(0.45, 0.04, 0.45) * t, 1.0, true)
	f.tour("laiton", Vector3.ZERO, PackedVector2Array([Vector2(0.30, 0.69) * t, Vector2(0.29, 0.71) * t, Vector2(0.19, 0.79) * t, Vector2(0.155, 0.84) * t, Vector2(0.10, 0.865) * t, Vector2(0.045, 0.88) * t, Vector2(0.075, 0.915) * t, Vector2(0.03, 0.95) * t, Vector2(0.0, 1.0) * t]), 4, false, PI * 0.25, TAU + PI * 0.25)
	f.ampoule(Vector3(0, 0.40, 0) * t, 0.55 * t, Color(1.0, 0.55, 0.18) * 0.40)
	f.lampe(Vector3(0, 0.42, 0) * t, LUEUR * (1.9 + 1.9 * t), 2.0 + 2.6 * t)
	f.pose = base


## Lanterne pendue à une chaînette ; `p` est le point d'accroche.
func _suspendue(p: Vector3, t := 0.42, fil := 0.18) -> void:
	f.moulure("or", PackedVector3Array([p, p + Vector3(0, -fil, 0)]), Fabrique.rond(0.012, 4), Vector3.RIGHT)
	var q := p + Vector3(0, -fil - t, 0)
	f.tour("vitre_lampe", q, PackedVector2Array([Vector2(0.17, 0.12) * t, Vector2(0.24, 0.70) * t]), 6)
	f.tour("or", q, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.03) * t, Vector2(0.18, 0.08) * t, Vector2(0.19, 0.13) * t]), 6)
	f.tour("or", q, PackedVector2Array([Vector2(0.29, 0.70) * t, Vector2(0.28, 0.75) * t, Vector2(0.10, 0.90) * t, Vector2(0.05, 0.92) * t, Vector2(0.0, 1.0) * t]), 6)
	for k in 6:
		var d := Vector3(sin(TAU * k / 6.0), 0, cos(TAU * k / 6.0))
		f.moulure("or", PackedVector3Array([q + d * 0.18 * t + Vector3(0, 0.12 * t, 0), q + d * 0.25 * t + Vector3(0, 0.71 * t, 0)]), Fabrique.rond(0.02 * t, 3), Vector3(d.z, 0, -d.x))
	f.ampoule(q + Vector3(0, 0.42 * t, 0), 0.95 * t, Color(1.0, 0.55, 0.18) * 0.7)
	f.lampe(q + Vector3(0, 0.42 * t, 0), LUEUR * 3.2, 3.4)


func _reverbere(p: Vector3, h: float) -> void:
	f.tour("bronze", p, PackedVector2Array([Vector2(0.13, 0), Vector2(0.12, 0.12), Vector2(0.05, 0.2), Vector2(0.04, h - 0.5), Vector2(0.09, h - 0.46), Vector2(0.04, h - 0.42)]), 7)
	f.tour("vitre_lampe", p + Vector3(0, h - 0.42, 0), PackedVector2Array([Vector2(0.08, 0), Vector2(0.14, 0.28)]), 6)
	f.tour("or", p + Vector3(0, h - 0.14, 0), PackedVector2Array([Vector2(0.18, 0), Vector2(0.06, 0.12), Vector2(0.0, 0.26)]), 6)
	f.ampoule(p + Vector3(0, h - 0.28, 0), 0.5)
	f.lampe(p + Vector3(0, h - 0.28, 0), LUEUR * 3.6, 5.0)


# --- Rives --------------------------------------------------------------------------------------------------------------------

func _rive() -> void:
	var bruit := FastNoiseLite.new()
	bruit.seed = 5
	bruit.frequency = 0.03
	var sol := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var e := -3.0 + 9.0 * minf(v / 0.45, 1.0) + 104.0 * pow(maxf(v - 0.45, 0.0) / 0.55, 1.7)
		var p := PlanLac.sur_la_rive(a, e)
		return Vector3(p.x, PlanLac.terrain(a, e) - 0.03 + bruit.get_noise_2d(p.x, p.y) * 5.0 * smoothstep(12.0, 60.0, e), p.y)
	f.nappe("herbe", sol, 120, 30, Vector2(250, 60), Vector3.UP, true)
	var allee := func(u: float, v: float) -> Vector3:
		var p := PlanLac.sur_la_rive(u * TAU, PlanLac.ALLEE_RECUL + (v * 2.0 - 1.0) * PlanLac.ALLEE_DEMI)
		return Vector3(p.x, PlanLac.ALLEE_H + 0.012, p.y)
	f.nappe("allee", allee, 280, 4, Vector2(258, 2.5), Vector3.UP, true)
	for cote: float in [-1.0, 1.0]:
		var c := PackedVector3Array()
		for i in 181:
			var p := PlanLac.sur_la_rive(TAU * i / 180.0, PlanLac.ALLEE_RECUL + cote * (PlanLac.ALLEE_DEMI + 0.07))
			c.append(Vector3(p.x, PlanLac.ALLEE_H + 0.02, p.y))
		f.moulure("galet", c, Fabrique.rect(0.16, 0.10), Vector3.UP)
	# Rochers au bord de l'eau, sauf devant le ponton.
	for k in 260:
		var a := TAU * (k + alea.randf() * 0.8) / 260.0
		var d := fposmod(rad_to_deg(a) + 180.0, 360.0) - 180.0
		if d > -9.5 and d < -4.0:
			continue
		var p := PlanLac.sur_la_rive(a, alea.randf_range(-0.25, 0.7))
		if _pres_du_ponton(p, 1.5):
			continue
		var r := alea.randf_range(0.20, 0.52)
		var bas := r * 0.22 if not _sur_un_coin(p, 0.25) else -2.0            # sous un ponton de pêche, il reste au fond
		_galbe("galet", Vector3(p.x, bas, p.y), Basis(Vector3.UP, alea.randf() * TAU), Vector3(r * 1.25, r * 0.85, r), 0.9, 7, 5, 0.13)
	for k in 34:
		var a := TAU * (k + 0.5) / 34.0
		var p := PlanLac.sur_la_rive(a, PlanLac.ALLEE_RECUL + (1.75 if k % 2 else -1.7))
		if not _pres_du_ponton(p, 2.4) and not _dans_un_pavillon(p):
			_lanterne(Vector3(p.x, PlanLac.ALLEE_H, p.y), 0.42, a)


func _pres_du_ponton(p: Vector2, marge: float) -> bool:
	for i in 2:
		if Geometry2D.get_closest_point_to_segment(p, PlanLac.PONTON[i], PlanLac.PONTON[i + 1]).distance_to(p) < marge:
			return true
	return _dans_un_pavillon(p)


func _dans_un_pavillon(p: Vector2, marge := 1.2) -> bool:
	for q in PlanLac.PAVILLONS:
		if p.distance_to(Vector2(q.x, q.y)) < q.z + marge:
			return true
	return p.distance_to(PlanLac.PISTE) < PlanLac.PISTE_R + 0.4 or p.distance_to(PlanLac.PORTAIL) < 2.2


## Fleurs et buissons des deux côtés de l'allée.
func _bords_fleuris() -> void:
	for k in 1150:
		var a := alea.randf() * TAU
		var cote := 1.0 if alea.randf() < 0.55 else -1.0
		var e := PlanLac.ALLEE_RECUL + cote * (PlanLac.ALLEE_DEMI + (alea.randf_range(0.35, 2.6) if cote > 0.0 else alea.randf_range(0.3, 1.5)))
		var p := PlanLac.sur_la_rive(a, e)
		if _pres_du_ponton(p, 1.7) or (absf(rad_to_deg(a) - 101.5) < 3.5):
			continue
		var t := alea.randf_range(0.55, 1.0) * (1.25 if cote > 0.0 else 0.8)
		var vers := Vector3(-p.x, 0, -p.y).normalized()
		if _sur_le_sentier(p, 1.25) or _sur_un_coin(p, 0.25):
			t = 0.0                         # rien n'y pousse (et le hasard du reste ne change pas)
		_carte(Vector3(p.x, PlanLac.terrain(a, e) + t * 0.36, p.y), t, vers * 0.5 + Vector3(0, 0.8, 0), 2, alea.randf_range(-0.2, 0.2), vers + _au_hasard(0.7) * Vector3(1, 0.15, 1), 1.0, alea.randf_range(0.5, 1.1))
	for k in 420:        # verdure sombre derrière les fleurs
		var a := alea.randf() * TAU
		var e := PlanLac.ALLEE_RECUL + alea.randf_range(3.0, 6.0)
		var p := PlanLac.sur_la_rive(a, e)
		if _dans_un_pavillon(p, 0.6):
			continue
		var t := alea.randf_range(1.0, 2.0)
		var vers := Vector3(-p.x, 0, -p.y).normalized()
		if _sur_le_sentier(p, 1.7) or _sur_un_coin(p, 0.5):
			t = 0.0
		_carte(Vector3(p.x, PlanLac.terrain(a, e) + t * 0.34, p.y), t, vers * 0.4 + Vector3(0, 0.7, 0), 3, alea.randf() * TAU, vers + _au_hasard(0.5), 0.6, alea.randf_range(0.7, 1.2))


# --- Ponton --------------------------------------------------------------------------------------------------------------------

func _ponton() -> void:
	# Un angle adouci entre les deux morceaux.
	var brut := PackedVector2Array([PlanLac.PONTON[0] + (PlanLac.PONTON[0] - PlanLac.PONTON[1]).normalized() * 1.2])
	brut.append(PlanLac.PONTON[1].lerp(PlanLac.PONTON[0], 0.10))
	brut.append(PlanLac.PONTON[1])
	brut.append(PlanLac.PONTON[2])
	var axe := PackedVector3Array()
	for i in brut.size() - 1:
		var n := maxi(int(brut[i].distance_to(brut[i + 1]) / 0.35), 1)
		for k in n:
			var q := brut[i].lerp(brut[i + 1], float(k) / n)
			axe.append(Vector3(q.x, PlanLac.PONTON_H, q.y))
	axe.append(Vector3(brut[3].x, PlanLac.PONTON_H, brut[3].y))
	var long := Fabrique.longueurs(axe)
	var total := long[long.size() - 1]
	var cote := func(d: float) -> Vector3:
		var t: Vector3 = Fabrique.le_long(axe, long, minf(d + 0.5, total)) - Fabrique.le_long(axe, long, maxf(d - 0.5, 0.0))
		return Vector3(-t.z, 0, t.x).normalized()       # à droite en avançant
	var dem := PlanLac.PONTON_DEMI
	f.nappe("planches", func(u: float, v: float) -> Vector3: return Fabrique.le_long(axe, long, u * total) + (cote.call(u * total) as Vector3) * (v * 2.0 - 1.0) * dem, int(total / 0.3), 7, Vector2(total, dem * 2.0), Vector3.UP)
	for c: float in [-1.0, 1.0]:
		var bord := PackedVector3Array()
		for i in 41:
			bord.append(Fabrique.le_long(axe, long, total * i / 40.0) + (cote.call(total * i / 40.0) as Vector3) * dem * c)
		f.moulure("bois", bord, Fabrique.rect(0.14, 0.12, 0, -0.03), Vector3.UP)
		f.moulure("bois", bord, Fabrique.rect(0.08, 0.34, 0, -0.22), Vector3.UP)
		# Poteaux et cordages.
		var d := 8.04 if c > 0.0 else 10.0
		var avant := Vector3.INF
		while d < total - 0.4:
			var p: Vector3 = Fabrique.le_long(axe, long, d) + (cote.call(d) as Vector3) * (dem - 0.04) * c
			f.tour("bois", p + Vector3(0, -0.9, 0), PackedVector2Array([Vector2(0.074, 0), Vector2(0.070, 1.55), Vector2(0.084, 1.565), Vector2(0.084, 1.61), Vector2(0.066, 1.655), Vector2(0.0, 1.69)]), 8)
			for y: float in [0.10, 0.52]:
				f.tour("or", p + Vector3(0, y, 0), PackedVector2Array([Vector2(0.076, 0), Vector2(0.088, 0.015), Vector2(0.076, 0.03)]), 8)
			if avant != Vector3.INF:
				for y: float in [0.56, 0.28]:
					var corde := PackedVector3Array()
					for i in 11:
						var t := i / 10.0
						corde.append(avant.lerp(p, t) + Vector3(0, y - 0.20 * sin(PI * t), 0))
					f.moulure("corde", corde, Fabrique.rond(0.017, 5), Vector3.UP)
			avant = p
			d += 1.17
	for i in 9:        # pilotis
		var p := Fabrique.le_long(axe, long, total * (i + 0.5) / 9.0)
		for c: float in [-0.7, 0.7]:
			f.tour("bois", p + (cote.call(total * (i + 0.5) / 9.0) as Vector3) * c + Vector3(0, -1.6, 0), PackedVector2Array([Vector2(0.10, 0), Vector2(0.10, 1.5)]), 6)


# --- Pavillons -------------------------------------------------------------------------------------------------------------------

func _pavillon(pav: Vector4, mesures: Vector2, premier: bool) -> void:
	var r := pav.z
	var rc := r * PlanLac.PAVILLON_COLONNES
	var haut := mesures.x
	var repere := Transform3D(Basis(Vector3.UP, deg_to_rad(pav.w)), Vector3(pav.x, PlanLac.PAVILLON_H, pav.y))
	f.pose = repere
	# Deux gradins ronds et leur jupe dans l'eau.
	_disque("planches", Vector3.ZERO, r, 8, 48)
	f.tour("marbre", Vector3.ZERO, PackedVector2Array([Vector2(r + 0.03, -0.25), Vector2(r + 0.03, -0.05), Vector2(r + 0.09, -0.03), Vector2(r + 0.09, 0.02), Vector2(r - 0.12, 0.022)]), 48)
	var large := r + 1.15
	f.nappe("planches", func(u: float, v: float) -> Vector3: return Vector3(sin(u * TAU), 0, cos(u * TAU)) * lerpf(r, large, v) + Vector3(0, -0.195, 0), 56, 3, Vector2(TAU * r, 1.15), Vector3.UP)
	f.tour("marbre", Vector3.ZERO, PackedVector2Array([Vector2(large, -1.6), Vector2(large, -0.24), Vector2(large + 0.06, -0.22), Vector2(large + 0.06, -0.17), Vector2(large - 0.14, -0.168)]), 56)
	f.guirlande(_cercle(Vector3(0, -0.10, 0), r + 0.12, 56), 0.7, 0.06, 0.8)
	# Huit colonnes, huit arches.
	var l := 2.0 * rc * sin(PI / 8.0)
	var plat := rc * cos(PI / 8.0)
	for k in 8:
		var pied := Vector3(sin(PI * 0.25 * (k + 0.5)), 0, cos(PI * 0.25 * (k + 0.5))) * rc
		f.pose = repere * Transform3D(Basis(Vector3.UP, PI * 0.25 * (k + 0.5)), pied)
		f.boite("marbre", Vector3(0, 0.30, 0), Vector3(0.40, 0.60, 0.40), 0.4)
		f.boite("marbre", Vector3(0, 0.64, 0), Vector3(0.46, 0.08, 0.46), 0.5, true)
		f.tour("marbre", Vector3.ZERO, PackedVector2Array([Vector2(0.17, 0.68), Vector2(0.135, 0.80), Vector2(0.125, 1.6), Vector2(0.12, haut - 0.42), Vector2(0.17, haut - 0.36), Vector2(0.13, haut - 0.30), Vector2(0.24, haut)]), 10)
		f.tour("or", Vector3.ZERO, PackedVector2Array([Vector2(0.14, haut - 1.34), Vector2(0.17, haut - 1.31), Vector2(0.14, haut - 1.28)]), 10)
		f.tour("or", Vector3.ZERO, PackedVector2Array([Vector2(0.13, 0.80), Vector2(0.18, 0.84), Vector2(0.13, 0.88)]), 10)
		_suspendue(Vector3(0, haut - 0.42, 0.42), 0.50, 0.34)
		f.moulure("or", PackedVector3Array([Vector3(0, haut - 0.62, 0.12), Vector3(0, haut - 0.46, 0.26), Vector3(0, haut - 0.42, 0.44)]), Fabrique.rond(0.025, 5), Vector3.RIGHT)
		# La travée : le côté 0 est l'entrée.
		f.pose = repere * Transform3D(Basis(Vector3.UP, PI * 0.25 * k), Vector3(sin(PI * 0.25 * k), 0, cos(PI * 0.25 * k)) * plat)
		_travee(l, haut, k, premier)
	f.pose = repere
	# Entablement et coupole.
	f.tour("marbre", Vector3.ZERO, PackedVector2Array([Vector2(rc - 0.14, haut - 0.02), Vector2(rc + 0.18, haut), Vector2(rc + 0.18, haut + 0.24), Vector2(rc + 0.36, haut + 0.30), Vector2(rc + 0.40, haut + 0.42), Vector2(rc + 0.10, haut + 0.46)]), 8, false, PI / 8.0, TAU + PI / 8.0)
	f.tour("or", Vector3.ZERO, PackedVector2Array([Vector2(rc + 0.40, haut + 0.40), Vector2(rc + 0.45, haut + 0.44), Vector2(rc + 0.38, haut + 0.48)]), 8, false, PI / 8.0, TAU + PI / 8.0)
	f.tour("or", Vector3.ZERO, PackedVector2Array([Vector2(rc + 0.19, haut + 0.06), Vector2(rc + 0.22, haut + 0.09), Vector2(rc + 0.19, haut + 0.12)]), 8, false, PI / 8.0, TAU + PI / 8.0)
	var bas := haut + 0.44
	var fl := mesures.y
	var dome := func(a: float, v: float, plus: float) -> Vector3:
		var t := v * PI * 0.5
		var octo := 1.0 / cos(fposmod(a, PI * 0.25) - PI * 0.125) * cos(PI * 0.125)       # plus rond vers le sommet
		return Vector3(sin(a), 0, cos(a)) * (rc + 0.16 + plus) * pow(cos(t), 0.86) * lerpf(octo, 1.0, v) + Vector3(0, bas + sin(t) * (fl + plus), 0)
	for k in 8:
		var a0 := PI * 0.25 * (k - 0.5)
		f.lueur_propre = 1.0
		f.nappe("coupole", func(u: float, v: float) -> Vector3: return dome.call(a0 + u * PI * 0.25, v * 0.97, 0.0), 6, 10, Vector2(0.5, -1.0), Vector3(sin(a0 + PI / 8.0), 0.5, cos(a0 + PI / 8.0)))
		var c := PackedVector3Array()
		for i in 13:
			c.append(dome.call(a0, i / 12.0 * 0.97, 0.02))
		f.moulure("marbre", c, Fabrique.rect(0.15, 0.09), Vector3(cos(a0), 0, -sin(a0)))
		f.moulure("or", c, Fabrique.rect(0.06, 0.15), Vector3(cos(a0), 0, -sin(a0)))
		f.ampoule(dome.call(a0, 0.0, 0.12), 0.16)
	var cime := bas + fl
	f.tour("or", Vector3(0, cime - 0.06, 0), PackedVector2Array([Vector2(0.40, 0), Vector2(0.44, 0.06), Vector2(0.30, 0.12), Vector2(0.18, 0.16), Vector2(0.10, 0.28), Vector2(0.14, 0.34), Vector2(0.0, 0.5)]), 10)
	if not premier:       # lanternon, comme celui de droite sur le visuel
		f.tour("vitre_lampe", Vector3(0, cime + 0.02, 0), PackedVector2Array([Vector2(0.26, 0), Vector2(0.34, 0.42)]), 8)
		f.tour("or", Vector3(0, cime + 0.44, 0), PackedVector2Array([Vector2(0.42, 0), Vector2(0.38, 0.06), Vector2(0.14, 0.26), Vector2(0.05, 0.32), Vector2(0.08, 0.40), Vector2(0.0, 0.95)]), 8)
		f.ampoule(Vector3(0, cime + 0.24, 0), 0.8)
	# Lumière du dedans.
	f.lampe(Vector3(0, haut - 0.5, 0), Color(1.0, 0.58, 0.26) * 13.0, 7.5)
	f.lampe(Vector3(0, 1.2, 0), Color(1.0, 0.55, 0.25) * 6.0, 5.0)
	_suspendue(Vector3(0, haut + 0.9, 0), 0.7, 0.9)
	_salon(rc, premier)
	_glycines_du_pavillon(rc, haut, premier)
	f.pose = Transform3D.IDENTITY


## Une arche entre deux colonnes : écoinçons, vitrail rond, voilages, garde-corps. Repère : x en travers, z dehors.
func _travee(l: float, haut: float, k: int, premier: bool) -> void:
	var o := Fabrique.ouverture(0, l * 0.5 - 0.13, haut - 1.55, haut - 1.35, 1.12)
	f.mur("marbre", -l * 0.5, l * 0.5, haut - 1.55, func(_x: float) -> float: return haut + 0.02, [o], 0.07, 0.14, 0.6)
	f.mur("marbre", -l * 0.5, l * 0.5, haut - 0.20, func(_x: float) -> float: return haut + 0.02, [], 0.071, 0.14, 0.6)
	f.moulure("or", Fabrique.contour(o, 0.03, 0.10), Fabrique.rond(0.032, 5), Vector3.BACK)
	f.moulure("or", Fabrique.contour(o, 0.10, 0.085), Fabrique.rond(0.016, 4), Vector3.BACK)
	f.guirlande(Fabrique.contour(o, -0.05, 0.02), 0.42, 0.06, 0.7)
	# Le grand éventail de verre rouge, dans l'angle d'une travée sur deux de chaque côté.
	var cote := 1.0 if k % 2 == 0 else -1.0
	var rv := 0.60
	var c := Vector3(cote * (l * 0.5 - 0.13 - rv * 0.98), haut - 1.02, 0.0)
	var s := f.surface("eventail")
	var debut := s.v.size()
	f.nappe("eventail", func(u: float, v: float) -> Vector3: return c + Vector3(sin(u * TAU), cos(u * TAU), 0) * rv * v, 24, 2, Vector2.ONE, Vector3.BACK)
	for i in range(debut, s.v.size()):
		var j := i - debut
		var a := TAU * (j % 25) / 24.0
		var v := float(j / 25) / 2.0
		s.uv[i] = Vector2(0.75 + 0.245 * sin(a) * v, 0.5 - 0.49 * cos(a) * v)
	var cercle := PackedVector3Array()
	for i in 28:
		cercle.append(c + Vector3(sin(TAU * i / 28.0), cos(TAU * i / 28.0), 0) * rv)
	f.moulure("or", cercle, Fabrique.rond(0.035, 5), Vector3.BACK, true)
	f.lampe(c + Vector3(0, 0, -0.5), Color(1.0, 0.45, 0.25) * 1.5, 2.0)
	for bord: float in [-1.0, 1.0]:
		_voilage(o, l, bord)
	if k != 0 and not (premier and k == 7):          # garde-corps doré
		for y: float in [0.80, 0.14]:
			f.moulure("or", PackedVector3Array([Vector3(-l * 0.5 + 0.2, y, 0.05), Vector3(l * 0.5 - 0.2, y, 0.05)]), Fabrique.rect(0.05, 0.05), Vector3.UP)
		var nb := 11
		for i in nb:
			var x := lerpf(-l * 0.5 + 0.25, l * 0.5 - 0.25, i / (nb - 1.0))
			f.moulure("or", PackedVector3Array([Vector3(x, 0.14, 0.05), Vector3(x + 0.03 * (1 if i % 2 else -1), 0.47, 0.05), Vector3(x, 0.80, 0.05)]), Fabrique.rond(0.012, 4), Vector3.BACK)


## Voilage crème : il part de l'arche, se resserre dans une embrasse, puis retombe jusqu'au sol.
func _voilage(o: Dictionary, l: float, cote: float) -> void:
	var s := f.surface("rideau")
	var debut := s.v.size()
	var forme := func(u: float, v: float) -> Vector3:
		var xh := cote * (l * 0.5 - 0.17 - u * 1.02)
		var yh := Fabrique.arc(o, xh) - 0.02
		var xm := cote * (l * 0.5 - 0.20 - u * 0.13)
		var xb := cote * (l * 0.5 - 0.10 - u * 0.44)
		var x: float
		var y: float
		var amp: float
		if v < 0.62:
			var t := v / 0.62
			x = lerpf(xh, xm, pow(t, 1.9))
			y = lerpf(yh, 1.12, t) - 0.16 * u * sin(PI * t)
			amp = lerpf(0.055, 0.018, t)
		else:
			var t := (v - 0.62) / 0.38
			x = lerpf(xm, xb, sqrt(t) * 0.7 + t * 0.3)
			y = lerpf(1.12, 0.02, t)
			amp = lerpf(0.018, 0.06, t)
		return Vector3(x, y, -0.06 + sin(u * TAU * 5.5 + 0.6 * v) * amp)
	f.nappe("rideau", forme, 26, 14, Vector2(1, 1), Vector3.BACK)
	for i in range(debut, s.v.size()):
		var u := s.uv[i].x
		s.uv2[i] = Vector2(1.0, clampf(0.42 - 0.5 * sin(u * TAU * 5.5 + 0.6 * s.uv[i].y), 0.0, 0.8))
	f.tour("or", Vector3(cote * (l * 0.5 - 0.265), 1.09, -0.06), PackedVector2Array([Vector2(0.085, 0), Vector2(0.10, 0.03), Vector2(0.085, 0.06)]), 10)


## Banquette en arc de cercle, coussins orangés et crème, table basse.
func _salon(rc: float, premier: bool) -> void:
	var r := rc - 0.72
	var n := 9 if premier else 7
	var a0 := deg_to_rad(82.0)
	var a1 := deg_to_rad(278.0)
	for i in n:
		var a := lerpf(a0, a1, (i + 0.5) / n)
		var b := Basis(Vector3.UP, a + PI)
		var p := Vector3(sin(a), 0, cos(a)) * r
		var large := (a1 - a0) * r / n * 0.5
		_galbe("etoffe_creme", p + Vector3(0, 0.36, 0), b, Vector3(large * 1.06, 0.11, 0.42), 0.38, 12, 8)
		_galbe("etoffe_creme", p + b * Vector3(0, 0.66, -0.40), b * Basis(Vector3.RIGHT, -0.16), Vector3(large * 1.10, 0.26, 0.10), 0.42, 12, 8)
		f.pose = f.pose * Transform3D(b, p)
		f.boite("bois", Vector3(0, 0.14, 0), Vector3(large * 2.0, 0.22, 0.74), 0.8)
		f.boite("or", Vector3(0, 0.25, 0.375), Vector3(large * 2.0, 0.03, 0.02), 1.0)
		f.pose = f.pose * Transform3D(b, p).affine_inverse()
		for k in 2:
			var ton: String = ["etoffe_orange", "etoffe_creme", "etoffe_orange", "etoffe_rose"][(i * 2 + k) % 4]
			var x := (k - 0.5) * large * 0.95
			_coussin(ton, p + b * Vector3(x, 0.68, -0.22), b * Basis(Vector3.RIGHT, -0.30) * Basis(Vector3.BACK, alea.randf_range(-0.12, 0.12)), alea.randf_range(0.40, 0.48))
	f.tour("or", Vector3.ZERO, PackedVector2Array([Vector2(0.34, 0), Vector2(0.30, 0.04), Vector2(0.08, 0.10), Vector2(0.07, 0.30), Vector2(0.30, 0.36)]), 12)
	f.tour("marbre", Vector3.ZERO, PackedVector2Array([Vector2(0.60, 0.36), Vector2(0.62, 0.39), Vector2(0.60, 0.42), Vector2(0.0, 0.42)]), 24)
	for q: Vector3 in [Vector3(0.12, 0.42, 0.1), Vector3(-0.16, 0.42, -0.05), Vector3(0.02, 0.42, -0.2)]:
		f.tour("vitre_lampe", q, PackedVector2Array([Vector2(0.035, 0), Vector2(0.045, 0.08)]), 8)
		f.ampoule(q + Vector3(0, 0.1, 0), 0.22)
	f.lampe(Vector3(0, 0.75, 0), LUEUR * 2.2, 2.6)


func _glycines_du_pavillon(rc: float, haut: float, premier: bool) -> void:
	# Une treille sur l'entablement ; sur le visuel elle déborde surtout à gauche et à droite de l'entrée.
	for k in (170 if premier else 70):
		var a := alea.randf() * TAU
		if premier:
			var vers := wrapf(a, -PI, PI)
			if absf(vers) < 0.55 and alea.randf() < 0.85:
				continue
		var d := Vector3(sin(a), 0, cos(a))
		var p := d * (rc + alea.randf_range(0.15, 0.5)) + Vector3(0, haut + alea.randf_range(0.18, 0.62), 0)
		_carte(p, alea.randf_range(0.42, 0.78), d + Vector3(0, 0.6, 0), [2, 3, 3, 1][alea.randi() % 4], alea.randf() * TAU, d + _au_hasard(0.6), 0.7, alea.randf_range(0.65, 1.15))
	for k in (30 if premier else 14):
		var a := alea.randf() * TAU
		if premier and absf(wrapf(a, -PI, PI)) < 0.6:
			continue
		var d := Vector3(sin(a), 0, cos(a)) * (rc + alea.randf_range(0.38, 0.6))
		glycine(f, "feuillage_lac", d + Vector3(0, haut + 0.30, 0), alea.randf_range(0.6, 1.35), alea.randf() * PI, alea.randf_range(0.8, 1.15))
	if premier:           # lierre et glycines sur la colonne de droite
		for c: float in [0.5, 7.5, 1.5]:
			var d := Vector3(sin(PI * 0.25 * c), 0, cos(PI * 0.25 * c)) * (rc + 0.12)
			if c == 7.5:
				continue
			for i in 26:
				_carte(d + Vector3(0, haut * i / 26.0 * (1.0 if c == 1.5 else 0.0) + 0.2, 0) + _au_hasard(0.10), alea.randf_range(0.22, 0.36), d.normalized() + Vector3(0, 0.3, 0), 3, alea.randf() * TAU, d.normalized() + _au_hasard(0.6), 0.5)
		for i in 9:
			var a := deg_to_rad(alea.randf_range(48.0, 82.0))
			glycine(f, "feuillage_lac", Vector3(sin(a), 0, cos(a)) * (rc + 0.55) + Vector3(0, haut + 0.36, 0), alea.randf_range(1.1, 1.9), alea.randf() * PI, 1.15)
		for i in 9:
			var a := deg_to_rad(alea.randf_range(-78.0, -42.0))
			glycine(f, "feuillage_lac", Vector3(sin(a), 0, cos(a)) * (rc + 0.5) + Vector3(0, haut + 0.36, 0), alea.randf_range(0.8, 1.7), alea.randf() * PI, 1.05)


# --- Barques ----------------------------------------------------------------------------------------------------------------------

const COQUE_L := 2.75        # demi-longueur
const COQUE_B := 0.94        # demi-largeur


static func _bordage(t: float) -> float:
	return 0.56 + (0.92 if t > 0.0 else 0.62) * pow(absf(t), 3.0)


## Un point de la coque : t de -1 (poupe) à 1 (proue), q de -1 à 1 d'un plat-bord à l'autre en passant par la quille.
static func _coque(t: float, q: float, e := 1.0) -> Vector3:
	var fi := q * PI * 0.5
	var l := COQUE_B * pow(maxf(1.0 - pow(absf(t), 2.5), 0.0), 0.72) * e
	var quille := -0.30 + (0.85 if t > 0.0 else 0.62) * pow(absf(t), 3.6)
	var monte := 1.0 - pow(maxf(cos(fi), 0.0), 0.95)
	return Vector3(l * signf(q) * pow(absf(sin(fi)), 0.8), lerpf(quille, _bordage(t), monte) + (1.0 - e) * 0.4 * (1.0 - monte), COQUE_L * t + 0.42 * signf(t) * pow(absf(t), 4.0) * monte)


func _barque(b: Vector4) -> void:
	f.pose = Transform3D(Basis(Vector3.UP, deg_to_rad(b.z)).scaled_local(Vector3.ONE * b.w), Vector3(b.x, 0, b.y))
	f.nappe("coque", func(u: float, v: float) -> Vector3: return _coque(lerpf(-0.999, 0.999, u), v * 2.0 - 1.0), 40, 18, Vector2(5.5, 2.4), Vector3.DOWN)
	f.nappe("coque", func(u: float, v: float) -> Vector3: return _coque(lerpf(-0.985, 0.985, u), v * 2.0 - 1.0, 0.94), 30, 12, Vector2(5.5, 2.4), Vector3.UP)
	f.nappe("planches", func(u: float, v: float) -> Vector3:
		var t := lerpf(-0.80, 0.80, u)
		return Vector3(COQUE_B * 0.86 * pow(1.0 - pow(absf(t), 2.5), 0.72) * (v * 2.0 - 1.0), 0.10, COQUE_L * t), 14, 4, Vector2(4.4, 1.7), Vector3.UP)
	for c: float in [-1.0, 1.0]:
		var bord := PackedVector3Array()
		var lisse := PackedVector3Array()
		var vague := PackedVector3Array()
		for i in 45:
			var t := lerpf(-1.0, 1.0, i / 44.0)
			bord.append(_coque(t, c) + Vector3(0, 0.02, 0))
			lisse.append(_coque(t * 0.99, c * 0.70, 1.015))
			vague.append(_coque(t * 0.97, c * (0.83 + 0.05 * sin(i * 1.9)), 1.02))
		f.moulure("or", bord, Fabrique.rect(0.11, 0.09), Vector3.UP)
		f.moulure("or", lisse, Fabrique.rond(0.022, 5), Vector3.UP)
		f.moulure("or", vague, Fabrique.rond(0.016, 4), Vector3.UP)
		f.guirlande(lisse, 0.9, 0.05, 0.5)
	# Étrave dorée et grandes volutes.
	for sens: float in [1.0, -1.0]:
		var etrave := PackedVector3Array()
		for i in 12:
			etrave.append(_coque(sens * lerpf(0.55, 0.999, i / 11.0), 0.0) + Vector3(0, -0.01, 0))
		var tete := _coque(sens, 0.999)
		for i in 6:
			etrave.append((etrave[11] as Vector3).lerp(tete, (i + 1) / 6.0))
		f.moulure("or", etrave, Fabrique.rect(0.09, 0.09), Vector3.RIGHT)
		var volute := PackedVector3Array()
		var ech := PackedFloat32Array()
		var r0 := 0.25 if sens > 0.0 else 0.17
		var centre := tete + Vector3(0, r0 + 0.02, -0.02 * sens)
		for i in 26:
			var t := i / 25.0
			var a := lerpf(-0.6 * PI, 2.1 * PI, t)
			var rr := r0 * (1.0 - 0.72 * t)
			volute.append(centre + Vector3(0, sin(a) * rr, cos(a) * rr * sens))
			ech.append(lerpf(1.0, 0.55, t) * (1.0 if sens > 0.0 else 0.75))
		f.moulure("or", volute, Fabrique.rond(0.075, 8), Vector3.RIGHT, false, ech)
	_dais()
	_canape(Vector3(0, 0.10, -1.02), 0.0, ["etoffe_creme", "etoffe_violette", "etoffe_orange", "etoffe_violette"])
	_canape(Vector3(0, 0.10, 0.98), PI, ["etoffe_rose", "etoffe_violette", "etoffe_creme"])
	f.lampe(Vector3(0, 1.7, 0), LUEUR * 5.0, 3.6)
	f.lampe(Vector3(0.0, 0.9, 2.1), LUEUR * 2.4, 2.4)
	for c: float in [-1.6, 1.6]:
		f.lampe(Vector3(c, 0.5, 0.2), LUEUR * 2.0, 2.6)
	f.pose = Transform3D.IDENTITY


## Le dais de verre violet, ses mâts, ses lanternes et sa treille.
func _dais() -> void:
	var toit := func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		var z := v * 2.0 - 1.0
		var feston := 0.13 * absf(sin(z * PI)) * absf(x)
		return Vector3(x * 1.16, 2.08 + 0.52 * (1.0 - pow(absf(x), 2.1)) * (1.0 - 0.42 * z * z) + feston + 0.05 * pow(absf(x), 6.0), z * 1.92)
	f.nappe("coupole", toit, 12, 20, Vector2(0.5, 1.0), Vector3.UP)
	for v: float in [0.0, 0.5, 1.0]:
		var c := PackedVector3Array()
		for i in 15:
			c.append((toit.call(i / 14.0, v) as Vector3) + Vector3(0, 0.02, 0))
		f.moulure("or", c, Fabrique.rect(0.08, 0.07), Vector3.UP)
	for u: float in [0.0, 0.5, 1.0]:
		var c := PackedVector3Array()
		for i in 21:
			c.append((toit.call(u, i / 20.0) as Vector3) + Vector3(0, 0.02, 0))
		f.moulure("or", c, Fabrique.rect(0.07, 0.06), Vector3.UP)
	for z: float in [-1.72, 0.0, 1.72]:
		for x: float in [-1.0, 1.0]:
			var bas := Vector3(x * (0.72 if z != 0.0 else 0.90), 0.45, z * 0.86)
			var ht := Vector3(x * 1.02, 2.12, z)
			f.moulure("or", PackedVector3Array([bas, bas.lerp(ht, 0.5) + Vector3(x * -0.03, 0, 0), ht]), Fabrique.rond(0.032, 7), Vector3.BACK)
			f.tour("or", bas.lerp(ht, 0.12), PackedVector2Array([Vector2(0.035, 0), Vector2(0.06, 0.03), Vector2(0.035, 0.06)]), 7)
			_suspendue(ht + Vector3(x * 0.10, -0.04, 0), 0.40, 0.08)
	for k in 26:           # fleurs sur le dais
		var v := alea.randf_range(0.30, 0.66)
		_carte((toit.call(0.5 + alea.randf_range(-0.16, 0.16), v) as Vector3) + Vector3(0, 0.12, 0), alea.randf_range(0.26, 0.42), Vector3(0, 1, 0.2), 2, alea.randf_range(-0.3, 0.3), Vector3(alea.randf_range(-1, 1), 0.6, alea.randf_range(-1, 1)), 0.6, 1.1)
	for k in 34:
		var x := 0.0 if alea.randf() < 0.5 else 1.0
		var v := alea.randf()
		var p: Vector3 = toit.call(x, v)
		if k % 2:
			glycine(f, "feuillage_lac", p + Vector3(0, -0.02, 0), alea.randf_range(0.20, 0.42), alea.randf() * PI, 1.2)
		else:
			_carte(p + Vector3(0, 0.03, 0), alea.randf_range(0.20, 0.32), Vector3((x - 0.5) * 2.0, 0.8, 0), [2, 3][k % 4 / 2], alea.randf() * TAU, Vector3((x - 0.5) * 2.0, 0.4, 0) + _au_hasard(0.5), 0.6, 1.1)


func _canape(p: Vector3, lacet: float, tons: Array) -> void:
	var avant := f.pose
	f.pose = f.pose * Transform3D(Basis(Vector3.UP, lacet), p)
	f.boite("bois", Vector3(0, 0.12, 0), Vector3(1.22, 0.22, 0.62), 0.6)
	_galbe("etoffe_creme", Vector3(-0.31, 0.32, 0.02), Basis.IDENTITY, Vector3(0.31, 0.10, 0.34), 0.38, 12, 8)
	_galbe("etoffe_creme", Vector3(0.31, 0.32, 0.02), Basis.IDENTITY, Vector3(0.31, 0.10, 0.34), 0.38, 12, 8)
	_galbe("etoffe_creme", Vector3(0, 0.56, -0.30), Basis(Vector3.RIGHT, -0.18), Vector3(0.62, 0.24, 0.09), 0.40, 14, 8)
	for x: float in [-0.64, 0.64]:
		f.moulure("or", PackedVector3Array([Vector3(x, 0.1, 0.30), Vector3(x, 0.52, 0.30), Vector3(x, 0.56, 0.10), Vector3(x, 0.62, -0.34)]), Fabrique.rect(0.05, 0.04), Vector3.RIGHT)
	for i in tons.size():
		var x := lerpf(-0.44, 0.44, i / maxf(tons.size() - 1.0, 1.0))
		_coussin(tons[i], Vector3(x, 0.59, -0.12 + 0.04 * (i % 2)), Basis(Vector3.RIGHT, -0.32) * Basis(Vector3.BACK, alea.randf_range(-0.2, 0.2)), alea.randf_range(0.34, 0.42))
	f.pose = avant


# --- Îlot et statue ---------------------------------------------------------------------------------------------------------------

func _ilot() -> void:
	var r := PlanLac.ILE
	var h := PlanLac.ILE_H
	var sol := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var d := lerpf(r + 0.6, 0.0, v)
		var y := lerpf(-0.8, h, smoothstep(r + 0.6, r - 1.0, d)) + 0.55 * smoothstep(6.0, 3.4, d)
		return Vector3(sin(a) * d, y - 0.02, cos(a) * d)
	f.nappe("herbe", sol, 56, 18, Vector2(36, 9), Vector3.UP, true)
	f.nappe("allee", func(u: float, v: float) -> Vector3: return Vector3(sin(u * TAU), 0, cos(u * TAU)) * (PlanLac.ILE_ALLEE + (v * 2.0 - 1.0) * 0.95) + Vector3(0, h + 0.015, 0), 72, 3, Vector2(44, 1.9), Vector3.UP, true)
	for k in 78:
		var a := TAU * (k + alea.randf() * 0.5) / 78.0
		var t := alea.randf_range(0.38, 0.72)
		var d := alea.randf_range(r - 0.55, r + 0.1)
		_galbe("galet", Vector3(sin(a) * d, alea.randf_range(0.05, 0.40), cos(a) * d), Basis(Vector3.UP, alea.randf() * TAU), Vector3(t * 1.15, t * 0.85, t), 0.9, 8, 6, 0.12)
	for k in 26:           # petites flammes entre les pierres
		var a := TAU * (k + 0.5) / 26.0
		var p := Vector3(sin(a) * (r + 0.30), 0.30, cos(a) * (r + 0.30))
		f.tour("vitre_lampe", p, PackedVector2Array([Vector2(0.08, 0), Vector2(0.10, 0.22)]), 6)
		f.ampoule(p + Vector3(0, 0.12, 0), 0.75, Color(1.0, 0.60, 0.22) * 0.9)
		f.lampe(p + Vector3(sin(a), 0.35, cos(a)) * 0.6, LUEUR * 1.9, 2.4)
	for k in 330:
		var a := alea.randf() * TAU
		var dehors := alea.randf() < 0.5
		var d := alea.randf_range(8.05, 8.75) if dehors else alea.randf_range(2.6, 5.7)
		var t := alea.randf_range(0.5, 0.85) * (1.0 if dehors else 1.35)
		var y := (sol.call(a / TAU, 1.0 - d / (r + 0.6)) as Vector3).y
		var n := Vector3(sin(a), 0.7, cos(a))
		if absf(wrapf(a - atan2(5.8, -3.9), -PI, PI)) < 0.13 and dehors:
			continue
		_carte(Vector3(sin(a) * d, y + t * 0.34, cos(a) * d), t, n, 2 if alea.randf() < 0.30 else 3, alea.randf_range(-0.2, 0.2), n * Vector3(1, 0.2, 1) + _au_hasard(0.5), 1.0, alea.randf_range(0.65, 1.1))
	# Digue vers le pont.
	var digue := [Vector2(5.8, -3.9), Vector2(10.2, -5.9), PlanLac.PONT_A + Vector2(0.4, 0)]
	for i in 2:
		var a := Vector3(digue[i].x, h, digue[i].y)
		var b := Vector3(digue[i + 1].x, h, digue[i + 1].y)
		var n := (b - a).normalized().cross(Vector3.UP) * 1.15
		f.pan("allee", a - n + Vector3(0, 0.02, 0), b - n + Vector3(0, 0.02, 0), b + n + Vector3(0, 0.02, 0), a + n + Vector3(0, 0.02, 0), Vector3.UP, 0.7)
		for c: float in [-1.0, 1.0]:
			f.pan("marbre", a + n * c + Vector3(0, -1.6, 0), b + n * c + Vector3(0, -1.6, 0), b + n * c + Vector3(0, 0.05, 0), a + n * c + Vector3(0, 0.05, 0), n.normalized() * c, 0.8)
	f.balustrade(PackedVector3Array([Vector3(9.4, h, -4.4), Vector3(10.4, h, -4.85), Vector3(14.4, h, -5.85)]), 0.85, 2.4, false)
	f.balustrade(PackedVector3Array([Vector3(9.0, h, -6.65), Vector3(10.0, h, -7.05), Vector3(14.4, h, -8.15)]), 0.85, 2.4, false)
	# Vasque sous le corps du papillon.
	f.tour("marbre", Vector3(0, h + 0.45, 0), PackedVector2Array([Vector2(2.5, 0), Vector2(2.5, 0.35), Vector2(2.62, 0.40), Vector2(2.62, 0.52), Vector2(2.35, 0.52), Vector2(2.35, 0.30), Vector2(0.0, 0.30)]), 36)
	f.guirlande(_cercle(Vector3(0, h + 1.02, 0), 2.48, 36), 0.5, 0.10, 1.4)
	f.lampe(Vector3(0, h + 1.8, 0), Color(1.0, 0.62, 0.40) * 12.0, 8.0)


func _statue() -> void:
	var coeur := Vector3(0, PlanLac.STATUE_H, 0)
	var t := PlanLac.STATUE_AILE
	for cote: float in [-1.0, 1.0]:
		for haute: bool in [true, false]:
			var brut: Array[Vector2] = PlanLac.AILE_HAUTE if haute else PlanLac.AILE_BASSE
			var cadre: Rect2 = PlanLac.CADRE_HAUTE if haute else PlanLac.CADRE_BASSE
			var en3d := func(p: Vector2) -> Vector3: return coeur + Vector3(p.x * cote * t, -p.y * t, (0.10 if haute else -0.10) + 0.10 * p.x * t)
			var contour := Peintre.lisse(PackedVector2Array(brut), true, 5)
			var s := f.surface("statue_haute" if haute else "statue_basse")
			var o := s.v.size()
			for p in contour:
				f.sommet(s, en3d.call(p), Vector3.BACK, (p - cadre.position) / cadre.size)
			for i in Geometry2D.triangulate_polygon(contour):
				s.idx.append(o + i)
			var bord := PackedVector3Array()
			for p in contour:
				bord.append(en3d.call(p))
			f.moulure("or", bord, Fabrique.rond(0.17, 7), Vector3.BACK, true)
			# Grosses nervures en relief, devant et derrière le verre.
			var racine := Vector2(0.06, -0.04 if haute else 0.03)
			var n := contour.size()
			for k in range(1, 7):
				var bout := contour[int(n * lerpf(0.03, 0.97 if haute else 0.95, k / 7.0)) % n]
				var m := racine.lerp(bout, 0.5) + (bout - racine).orthogonal() * (0.05 if k < 4 else -0.05)
				var c := PackedVector3Array()
				var ech := PackedFloat32Array()
				for i in 9:
					var u := i / 8.0
					c.append(en3d.call(racine.lerp(m, u).lerp(m.lerp(bout, u), u)))
					ech.append(lerpf(1.0, 0.45, u))
				f.moulure("or", c, Fabrique.rond(0.085, 5), Vector3.BACK, false, ech)
			for i in range(0, contour.size(), 6):
				f.ampoule(bord[i] + Vector3(0, 0, 0.2), 0.24, Color(1.0, 0.68, 0.30) * 0.7)
		# Antennes : une tige, une crosse, et la fine dentelle qui la suit.
		for fine in 2:
			var c := PackedVector3Array()
			var ech := PackedFloat32Array()
			var pts: Array[Vector2] = [Vector2(0.02, -0.18), Vector2(0.055, -0.29), Vector2(0.115, -0.39), Vector2(0.165, -0.445), Vector2(0.195, -0.455), Vector2(0.200, -0.425), Vector2(0.185, -0.40)]
			if fine == 1:
				pts = [Vector2(0.02, -0.18), Vector2(0.085, -0.26), Vector2(0.12, -0.31), Vector2(0.135, -0.36), Vector2(0.175, -0.385), Vector2(0.195, -0.43)]
			for p in Peintre.lisse(PackedVector2Array(pts), false, 5):
				c.append(coeur + Vector3(p.x * cote * t, -p.y * t, 0.25))
				ech.append(1.0 if fine == 0 else 0.5)
			f.moulure("or", c, Fabrique.rond(0.055, 5), Vector3.BACK, false, ech)
		f.ampoule(coeur + Vector3(0.19 * cote * t, 0.445 * t, 0.25), 0.3)
	# Le corps : tête, thorax ciselé, abdomen annelé qui finit en pointe.
	f.tour("or", coeur, PackedVector2Array([Vector2(0.0, -3.15), Vector2(0.10, -2.85), Vector2(0.17, -2.45), Vector2(0.15, -2.40), Vector2(0.24, -1.95), Vector2(0.21, -1.90), Vector2(0.31, -1.40), Vector2(0.28, -1.34), Vector2(0.37, -0.80), Vector2(0.33, -0.74), Vector2(0.42, -0.30),
		Vector2(0.50, 0.15), Vector2(0.48, 0.62), Vector2(0.34, 0.98), Vector2(0.24, 1.08), Vector2(0.36, 1.22), Vector2(0.40, 1.44), Vector2(0.32, 1.66), Vector2(0.16, 1.80), Vector2(0.0, 1.84)]), 14, true)
	f.lampe(coeur + Vector3(0, 0, 3.0), Color(1.0, 0.58, 0.22) * 9.0, 9.0)
	f.lampe(coeur + Vector3(0, 0, -3.0), Color(1.0, 0.58, 0.22) * 9.0, 9.0)
	for x: float in [-5.5, 5.5]:
		for z: float in [-2.6, 2.6]:
			f.lampe(Vector3(x, 3.0, z), Color(1.0, 0.55, 0.30) * 9.0, 7.0)
	# Les ailes éclairent aussi l'eau et les pierres.
	for x: float in [-7.0, 0.0, 7.0]:
		f.lampe(Vector3(x, 1.8, 7.8), Color(1.0, 0.56, 0.30) * 6.0, 6.0)


# --- Pont -----------------------------------------------------------------------------------------------------------------------------

func _pont() -> void:
	var a := PlanLac.PONT_A
	var b := PlanLac.PONT_B
	var tablier := func(t: float, z: float) -> Vector3: return Vector3(lerpf(a.x, b.x, t), PlanLac.pont(t), a.y + z)
	var voute := func(t: float) -> float:
		var x := (t - 0.5) / 0.34
		return -0.9 if absf(x) >= 1.0 else maxf(-0.9, -0.35 + 2.85 * pow(1.0 - x * x, 0.55))
	var ts: Array[float] = []
	for i in 61:
		ts.append(i / 60.0)
	for c: float in [-1.0, 1.0]:
		var z := c * PlanLac.PONT_DEMI
		f.nappe("marbre", func(u: float, v: float) -> Vector3:
			var h: Vector3 = tablier.call(u, z)
			return Vector3(h.x, lerpf(voute.call(u), h.y + 0.02, v), h.z), 75, 4, Vector2(18, 3), Vector3(0, 0, c))
		var cours := PackedVector3Array()
		var arche_ := PackedVector3Array()
		var filet := PackedVector3Array()
		for t in ts:
			cours.append((tablier.call(t, z) as Vector3) + Vector3(0, 0.0, 0.06 * c))
			filet.append((tablier.call(t, z) as Vector3) + Vector3(0, -0.24, 0.05 * c))
			if t > 0.172 and t < 0.828:
				arche_.append(Vector3(lerpf(a.x, b.x, t), voute.call(t), a.y + z + 0.05 * c))
		f.moulure("marbre", cours, Fabrique.rect(0.30, 0.20), Vector3.UP)
		f.moulure("or", filet, Fabrique.rond(0.03, 5), Vector3.UP)
		f.moulure("marbre", arche_, Fabrique.rect(0.12, 0.34), Vector3(0, 0, 1))
		f.guirlande(arche_, 0.42, 0.12, 1.5)
		_garde_corps(cours, 0.88)
		for t: float in [0.03, 0.30, 0.70, 0.97]:
			_reverbere((tablier.call(t, z) as Vector3) + Vector3(0, 0.95, 0.02 * c), 1.05)
	f.nappe("marbre", func(u: float, v: float) -> Vector3: return tablier.call(u, (v * 2.0 - 1.0) * PlanLac.PONT_DEMI), 48, 4, Vector2(18, 2.5), Vector3.UP)
	f.nappe("marbre", func(u: float, v: float) -> Vector3:
		var t := lerpf(0.16, 0.84, u)
		return Vector3(lerpf(a.x, b.x, t), voute.call(t), a.y + (v * 2.0 - 1.0) * PlanLac.PONT_DEMI), 51, 3, Vector2(12, 2.5), Vector3.DOWN)
	for x: float in [18.6, 23.6, 28.6]:       # lumière chaude sous l'arche
		f.lampe(Vector3(x, 0.5, a.y), LUEUR * 2.4, 5.0)
	f.lampe(Vector3(16.0, 0.4, a.y + 2.4), LUEUR * 5.0, 3.6)
	f.lampe(Vector3(31.4, 0.4, a.y + 2.4), LUEUR * 5.0, 3.6)


## Rampe de pierre ajourée d'un treillis d'or.
func _garde_corps(chemin: PackedVector3Array, h: float) -> void:
	var haut := PackedVector3Array()
	for p in chemin:
		haut.append(p + Vector3(0, h, 0))
	f.moulure("marbre", haut, Fabrique.rect(0.22, 0.12), Vector3.UP)
	var long := Fabrique.longueurs(chemin)
	var total := long[long.size() - 1]
	var n := int(total / 0.42)
	for i in n:
		var p := Fabrique.le_long(chemin, long, total * (i + 0.5) / n)
		var q := Fabrique.le_long(chemin, long, total * (i + 1.5) / n) if i < n - 1 else p
		f.moulure("or", PackedVector3Array([p + Vector3(0, 0.08, 0), q + Vector3(0, h - 0.05, 0)]), Fabrique.rond(0.022, 4), Vector3.BACK)
		f.moulure("or", PackedVector3Array([q + Vector3(0, 0.08, 0), p + Vector3(0, h - 0.05, 0)]), Fabrique.rond(0.022, 4), Vector3.BACK)
	var des := int(total / 3.0)
	for i in des + 1:
		var p := Fabrique.le_long(chemin, long, total * i / des)
		f.boite("marbre", p + Vector3(0, h * 0.52, 0), Vector3(0.30, h * 1.14, 0.30), 0.6)
		f.tour("marbre", p + Vector3(0, h * 1.09, 0), PackedVector2Array([Vector2(0.21, 0), Vector2(0.21, 0.05), Vector2(0.08, 0.10), Vector2(0.12, 0.20), Vector2(0.0, 0.30)]), 7)


# --- Arbres, lointain ---------------------------------------------------------------------------------------------------------------------

func _arbre(a: Vector4) -> void:
	var angle := atan2(a.x, a.y)
	var e := Vector2(a.x, a.y).length() - PlanLac.rive(angle)
	var p := Vector3(a.x, maxf(PlanLac.terrain(angle, e), 0.0) - 0.2, a.y)
	var t := a.z
	var bouts: Array[Vector3] = []
	var penche := _au_hasard(0.4) * Vector3(1, 0, 1) * t
	nature._branche(p, p + Vector3(0, 3.0 * t, 0) + penche, 0.28 * t, 0.17 * t, 0 if a.y > 24.0 else 1, t, bouts)
	var centre := p + Vector3(0, 4.9 * t, 0) + penche
	var nb := 8 if a.y > 24.0 else 15
	for b in bouts:
		for k in nb:
			var q := b + _au_hasard((0.75 if a.y > 24.0 else 1.25) * t)
			var n := (q - centre).normalized() + Vector3(0, 0.25, 0)
			var loin := q.distance_to(centre) / (3.2 * t)
			var clair := lerpf(0.40, 1.15, smoothstep(0.25, 1.0, loin)) * lerpf(0.55, 1.0, smoothstep(-0.8, 0.7, n.y))
			_carte(q, alea.randf_range(1.0, 1.6) * t, n, 3, alea.randf_range(-0.5, 0.5), n * Vector3(1, 0.4, 1) + _au_hasard(0.7), 0.8, clair)
		if a.w > 0.5:
			for k in 3:
				glycine(f, "feuillage_lac", b + _au_hasard(0.6 * t) + Vector3(0, -0.2 * t, 0), alea.randf_range(0.8, 1.7) * t, alea.randf() * PI, alea.randf_range(0.7, 1.1))


## Un point du terrain à `e` mètres de la rive.
func _sol(a: float, e: float) -> Vector3:
	var p := PlanLac.sur_la_rive(a, e)
	return Vector3(p.x, PlanLac.terrain(a, e), p.y)


func _forets() -> void:
	for k in 240:            # lisière : de vrais arbres ronds, avec leur tronc
		var a := alea.randf() * TAU
		var devant := cos(a) > 0.55
		var p := _sol(a, alea.randf_range(11.0 if devant else 7.5, 26.0))
		var t := alea.randf_range(2.6, 4.2)
		var h := alea.randf_range(4.6, 7.2) * (1.0 if cos(a) > 0.0 else 1.35)
		if absf(wrapf(a - deg_to_rad(140.0), -PI, PI)) < 0.30:
			h *= 0.72           # le château reste visible
		var vers := Vector3(-p.x, 0, -p.z).normalized()
		f.moulure("ecorce", PackedVector3Array([p, p + Vector3(0.2, h * 0.5, 0), p + Vector3(0, h, 0)]), Fabrique.rond(0.16, 5), Vector3.RIGHT)
		for i in 9:
			var d := _au_hasard(1.0)
			var q := p + Vector3(d.x * t * 0.62, h + d.y * t * 0.38, d.z * t * 0.62)
			_carte(q, t * alea.randf_range(0.75, 1.1), Vector3(d.x, 0.55 + d.y, d.z) + vers * 0.3, 3, alea.randf_range(-0.6, 0.6), vers + _au_hasard(0.5) * Vector3(1, 0.3, 1), 0.4, lerpf(0.55, 1.15, smoothstep(-0.6, 0.8, d.y)))
	for k in 900:            # au loin, une seule masse
		var a := alea.randf() * TAU
		var p := _sol(a, 22.0 + 80.0 * pow(alea.randf(), 0.8))
		var t := alea.randf_range(4.0, 7.0)
		var vers := Vector3(-p.x, 0, -p.z).normalized()
		_carte(p + Vector3(0, t * 0.42, 0), t, vers * 0.6 + Vector3(0.2, 0.7, 0), 3, alea.randf_range(-0.5, 0.5), vers + _au_hasard(0.3) * Vector3(1, 0.3, 1), 0.2, alea.randf_range(0.75, 1.1))


## Le château de conte de fées sur sa colline ; les tours sont relevées sur le visuel (unité : sa hauteur).
func _chateau() -> void:
	var p := PlanLac.devant(1105, 216, 122.0)
	var h := 14.6
	f.pose = Transform3D(Basis(Vector3.UP, -0.55).scaled_local(Vector3.ONE * h), p)
	f.boite("marbre", Vector3(0, 0.05, 0), Vector3(0.66, 0.42, 0.30), 0.12)
	f.boite("marbre", Vector3(0, 0.22, 0.05), Vector3(0.30, 0.42, 0.24), 0.12)
	f.boite("marbre", Vector3(-0.20, 0.18, 0.04), Vector3(0.16, 0.26, 0.20), 0.12)
	f.boite("marbre", Vector3(0.22, 0.20, 0.04), Vector3(0.16, 0.24, 0.20), 0.12)
	for g: Array in [[0.0, 0.43, 0.15, 0.12], [-0.20, 0.31, 0.08, 0.10], [0.22, 0.32, 0.08, 0.10]]:      # pignons
		var s := f.surface("toit_violet")
		for face: float in [-1.0, 1.0]:
			var x: float = g[0]
			var y: float = g[1]
			var l: float = g[2]
			f.pan("toit_violet", Vector3(x + l * face, y, 0.17), Vector3(x + l * face, y, -0.07), Vector3(x, y + g[3], -0.07), Vector3(x, y + g[3], 0.17), Vector3(face, 1.2, 0).normalized(), 0.2)
		var o := f.sommet(s, Vector3(g[0] - g[2], g[1], 0.17), Vector3.BACK, Vector2.ZERO)
		f.sommet(s, Vector3(g[0] + g[2], g[1], 0.17), Vector3.BACK, Vector2.RIGHT)
		f.sommet(s, Vector3(g[0], g[1] + g[3], 0.17), Vector3.BACK, Vector2.ONE)
		s.idx.append_array([o, o + 2, o + 1])
	for t: Array in [[0.0, 0.02, 0.055, 1.0], [-0.155, 0.10, 0.028, 0.56], [-0.095, 0.02, 0.030, 0.72], [0.066, 0.08, 0.024, 0.66], [0.195, 0.06, 0.036, 0.70], [0.33, 0.05, 0.028, 0.56], [-0.32, 0.06, 0.030, 0.55], [0.05, 0.14, 0.018, 0.50],
			[0.45, 0.02, 0.026, 0.44], [-0.47, 0.02, 0.026, 0.42], [-0.24, 0.12, 0.022, 0.50], [0.27, 0.12, 0.022, 0.50], [0.12, -0.08, 0.030, 0.78], [-0.13, -0.10, 0.034, 0.62], [-0.40, 0.08, 0.020, 0.36], [0.39, 0.10, 0.020, 0.40], [-0.055, 0.15, 0.018, 0.47]]:
		var r: float = t[2]
		var y: float = t[3]
		var fut := y - r * 4.6
		var c := Vector3(t[0], 0, t[1])
		f.tour("marbre", c, PackedVector2Array([Vector2(r, -0.12), Vector2(r, fut * 0.55), Vector2(r * 0.86, fut * 0.58), Vector2(r * 0.86, fut - r), Vector2(r * 1.2, fut - r * 0.5), Vector2(r * 1.2, fut)]), 9)
		f.tour("toit_violet", c, PackedVector2Array([Vector2(r * 1.32, fut - r * 0.05), Vector2(r * 0.72, fut + r * 1.5), Vector2(0.0, y)]), 9)
		for k in 4:
			f.ampoule(c + Vector3(alea.randf_range(-0.4, 0.4) * r, fut * (0.35 + 0.18 * k), r * 1.05), 0.55, Color(1.0, 0.60, 0.26) * 0.9)
		f.lampe(c + Vector3(0, 0.02, r + 0.14), Color(1.0, 0.50, 0.24) * 1.5, 7.0)
	f.ampoule(Vector3(0, 0.62, 0.10), 1.7, Color(1.0, 0.62, 0.34))
	f.ampoule(Vector3(0, 0.02, 0.24), 2.4, Color(0.75, 0.35, 1.0) * 0.8)
	f.pose = Transform3D.IDENTITY
	for k in 90:             # massifs mauves au pied du château
		var q := p + Vector3(alea.randf_range(-15, 13), alea.randf_range(-6.5, -1.6), alea.randf_range(3, 9))
		_carte(q, alea.randf_range(1.4, 2.8), Vector3(-0.3, 0.5, 0.8), 2 if k % 3 == 0 else 3, alea.randf_range(-0.3, 0.3), Vector3(-0.4, 0.1, 0.9) + _au_hasard(0.3), 0.2)


# --- Fleurs en volume --------------------------------------------------------------------------------------------------------------------------

## Un pétale : de `base` vers `dir`, relevé de `leve` radians vers `axe`, qui se courbe vers l'intérieur.
func _petale(m: String, base: Vector3, dir: Vector3, axe: Vector3, long: float, large: float, leve: float, courbe: float, pointe := false) -> void:
	var cote := axe.cross(dir).normalized()
	var forme := func(u: float, v: float) -> Vector3:
		var a := leve + courbe * v
		var x := u * 2.0 - 1.0
		var l := large * (pow(sin(PI * clampf(v * 0.90 + 0.06, 0.0, 1.0)), 0.8) if pointe else pow(sin(PI * (0.10 + 0.72 * v)), 0.7) * (1.0 - 0.25 * smoothstep(0.85, 1.0, v)))
		return base + (dir * cos(a) + axe * sin(a)) * long * v + cote * x * l + (axe * cos(a) - dir * sin(a)) * x * x * l * 0.45
	f.nappe(m, forme, 2, 4, Vector2.ONE, axe)


## Dahlia pompon du premier plan.
func _dahlia(p: Vector3, r: float, axe: Vector3) -> void:
	axe = axe.normalized()
	var t := axe.cross(Vector3.RIGHT if absf(axe.x) < 0.8 else Vector3.BACK).normalized()
	var nb := [7, 11, 15, 18, 20, 19, 16]
	for k in 7:             # une boule de petits pétales serrés, plus sombres vers le dessous
		var q := k / 6.0
		for i in nb[k]:
			var a: float = TAU * (i + 0.5 * (k % 2) + alea.randf_range(-0.16, 0.16)) / nb[k]
			var dir := t.rotated(axe, a)
			var s := f.surface("dahlia")
			var debut := s.v.size()
			_petale("dahlia", p + axe * r * lerpf(0.50, -0.10, q) + dir * r * 0.16, dir, axe, r * lerpf(0.40, 0.84, q) * alea.randf_range(0.90, 1.08), r * lerpf(0.10, 0.19, q), lerpf(1.40, -0.35, pow(q, 0.85)), lerpf(-0.3, 0.55, q))
			var ombre := alea.randf_range(0.70, 1.05) * lerpf(1.0, 0.62, q)
			for j in range(debut, s.v.size()):
				s.clarte[j] = ombre * lerpf(0.35, 1.0, s.uv[j].y)


func _nenuphar(l: Vector4) -> void:
	var p := Vector3(l.x, 0.02, l.y)
	var s := f.surface("nenuphar")
	var debut := s.v.size()
	var tourne := alea.randf() * TAU
	var r := l.z * 1.12
	f.nappe("nenuphar", func(u: float, v: float) -> Vector3:
		var a := tourne + 0.16 + u * (TAU - 0.32)
		var d := r * v
		return p + Vector3(sin(a) * d, 0.025 * v * v * (1.0 + 0.6 * sin(a * 5.0)) + 0.004, cos(a) * d), 28, 4, Vector2.ONE, Vector3.UP)
	for i in range(debut, s.v.size()):       # nervures, en creux
		s.uv2[i] = Vector2(1.0, 0.5 if (i - debut) % 29 % 2 else 0.0)
	if l.w < 0.5:
		return
	var h := p + Vector3(0, 0.05, 0)
	for k in 4:
		var n: int = [5, 7, 9, 10][k]
		var q := k / 3.0
		for i in n:
			var a := TAU * (i + 0.5 * (k % 2)) / n + alea.randf_range(-0.05, 0.05)
			_petale("lotus", h, Vector3(sin(a), 0, cos(a)), Vector3.UP, l.z * lerpf(0.72, 1.05, q) * alea.randf_range(0.94, 1.05), l.z * 0.17, lerpf(1.30, 0.22, q), lerpf(0.10, 0.34, q), true)
	f.tour("etamine", h, PackedVector2Array([Vector2(l.z * 0.14, 0.0), Vector2(l.z * 0.16, l.z * 0.22), Vector2(0, l.z * 0.26)]), 8)
	f.ampoule(h + Vector3(0, l.z * 0.35, 0), l.z * 0.8, Color(1.0, 0.62, 0.36) * 0.35)
	f.lampe(h + Vector3(0, l.z * 0.8, 0), Color(1.0, 0.62, 0.50) * 0.9, 1.3)


## Ce qui encadre le visuel : branches dorées en haut, glycines à gauche, dahlias en bas à gauche, fleurs à droite.
func _premier_plan() -> void:
	# Les chemins sont donnés en pixels du visuel et en mètres devant la caméra.
	_bois([Vector3(-160, 150, 5.2), Vector3(30, 72, 5.2), Vector3(170, 22, 5.0), Vector3(330, -20, 4.9), Vector3(520, -60, 4.8)] as Array[Vector3], 0.20, 0.012, Vector3(-15.6, 2.9, 37.6))
	_bois([Vector3(170, 22, 5.0), Vector3(300, 34, 4.9), Vector3(420, 40, 4.8), Vector3(480, 96, 4.8)] as Array[Vector3], 0.035, 0.008)
	_bois([Vector3(330, -20, 4.9), Vector3(470, 10, 4.8), Vector3(600, 26, 4.8)] as Array[Vector3], 0.03, 0.008)
	_bois([Vector3(1620, -50, 4.4), Vector3(1420, -60, 4.6), Vector3(1250, -30, 4.6), Vector3(1060, 6, 4.5)] as Array[Vector3], 0.13, 0.012, Vector3(1.3, 2.5, 39.7))
	_bois([Vector3(1420, -60, 4.8), Vector3(1300, 30, 4.6), Vector3(1180, 58, 4.5)] as Array[Vector3], 0.03, 0.008)
	for q: Vector3 in [Vector3(285, 56, 0.50), Vector3(318, 30, 0.50), Vector3(360, 60, 0.46), Vector3(395, 30, 0.50), Vector3(440, 78, 0.46), Vector3(470, 110, 0.36), Vector3(505, 30, 0.46), Vector3(560, 40, 0.44), Vector3(600, 34, 0.34), Vector3(460, 10, 0.5), Vector3(540, 6, 0.44),
			Vector3(1030, 14, 0.42), Vector3(1085, 22, 0.44), Vector3(1130, 60, 0.42), Vector3(1175, 78, 0.40), Vector3(1215, 40, 0.50), Vector3(1262, 90, 0.50), Vector3(1240, 10, 0.50), Vector3(1150, 14, 0.44), Vector3(1275, 50, 0.50), Vector3(700, -14, 0.36)]:
		var p := PlanLac.devant(q.x, q.y, alea.randf_range(4.4, 4.9))
		_carte(p, q.z * alea.randf_range(1.25, 1.55), Vector3(0.1, 0.5, 0.9), 1, alea.randf_range(-0.9, 0.7), Vector3(0.1, 0, 1) + _au_hasard(0.25), 1.0, alea.randf_range(0.45, 1.0))
	f.lampe(PlanLac.devant(330, 130, 4.0), Color(1.0, 0.62, 0.30) * 1.0, 4.6)          # l'or du couchant sur les feuilles
	f.lampe(PlanLac.devant(1180, 120, 3.8), Color(1.0, 0.62, 0.30) * 1.0, 4.6)
	for q: Vector3 in [Vector3(28, -6, 1.02), Vector3(-14, -20, 0.9), Vector3(62, -30, 0.5), Vector3(190, -20, 0.52), Vector3(-60, 0, 1.0), Vector3(5, 40, 0.75)]:
		glycine(f, "feuillage_lac", PlanLac.devant(q.x, q.y, 4.4), q.z, alea.randf() * 0.5, 0.9)
	# Le massif de dahlias : du feuillage, puis les pompons à leur place exacte.
	for k in 60:
		var q := Vector2(alea.randf_range(-160, 300), 0)
		q.y = lerpf(560.0, 745.0, clampf((q.x + 20.0) / 330.0, 0.0, 1.0)) + alea.randf_range(20, 210)
		_carte(PlanLac.devant(q.x, q.y, alea.randf_range(2.9, 3.6)), alea.randf_range(0.34, 0.5), Vector3(0.2, 0.7, 0.6), 3 if k % 3 else 1, alea.randf() * TAU, Vector3(0, 0.3, 1) + _au_hasard(0.5), 0.6, alea.randf_range(0.8, 1.3))
	for q: Vector4 in [Vector4(70, 665, 56, 2.7), Vector4(18, 585, 32, 3.0), Vector4(118, 588, 38, 3.0), Vector4(170, 620, 42, 2.9), Vector4(277, 644, 32, 3.0), Vector4(236, 694, 42, 2.7), Vector4(12, 520, 24, 3.4), Vector4(48, 528, 22, 3.5), Vector4(64, 560, 22, 3.3), Vector4(322, 678, 20, 2.9), Vector4(345, 694, 18, 2.9), Vector4(8, 725, 40, 2.6), Vector4(150, 730, 34, 2.6), Vector4(-60, 640, 50, 2.8), Vector4(220, 640, 16, 3.1)]:
		var p := PlanLac.devant(q.x, q.y, q.w)
		_dahlia(p, q.z / 772.0 * q.w * 1.05, Vector3(alea.randf_range(-0.2, 0.3), 0.75, 0.8) + _au_hasard(0.2))
		f.moulure("ecorce", PackedVector3Array([p, Vector3(p.x, 0.2, p.z - 0.05)]), Fabrique.rond(0.009, 4), Vector3.RIGHT)
		for k in 6:           # chaque tige a son feuillage, du sol à la fleur
			var h := lerpf(0.25, maxf(p.y - 0.16, 0.3), k / 5.0)
			var d := _au_hasard(1.0)
			_carte(Vector3(p.x + d.x * 0.14, h, p.z + d.z * 0.14), alea.randf_range(0.38, 0.55), d + Vector3(0, 0.8, 0), 3, alea.randf() * TAU, d * Vector3(1, 0.3, 1), 0.6, lerpf(0.55, 1.1, k / 5.0))
	f.lampe(PlanLac.devant(180, 480, 2.4), Color(1.0, 0.60, 0.46) * 1.6, 2.6)
	# À droite, des fleurs roses au bord de l'eau, un peu floues.
	for q: Vector4 in [Vector4(1215, 682, 24, 3.2), Vector4(1262, 640, 22, 3.4), Vector4(1140, 668, 16, 3.5), Vector4(1190, 700, 18, 3.2), Vector4(1275, 700, 24, 3.1)]:
		_dahlia(PlanLac.devant(q.x, q.y, q.w), q.z / 772.0 * q.w, Vector3(-0.2, 0.7, 0.8))
	# Elles poussent sur un petit rocher, le long du ponton.
	var roc := Vector3(-4.05, 0, 37.75)
	for q: Vector4 in [Vector4(0, 0.12, 0, 0.75), Vector4(0.75, 0.05, 0.25, 0.55), Vector4(-0.62, 0.02, 0.15, 0.45), Vector4(0.25, 0.02, -0.65, 0.5), Vector4(1.3, 0.0, 0.1, 0.42), Vector4(0.4, 0.02, 0.75, 0.42)]:
		_galbe("galet", roc + Vector3(q.x, q.y, q.z), Basis(Vector3.UP, alea.randf() * TAU), Vector3(q.w * 1.1, q.w * 0.75, q.w), 0.9, 10, 7, 0.11)
	for k in 60:
		var d := _au_hasard(1.0)
		_carte(roc + Vector3(0.25 + d.x * 0.85, 0.42 + 0.34 * absf(d.y), d.z * 0.6), alea.randf_range(0.34, 0.55), d + Vector3(0, 0.8, 0), 2 if k % 4 == 0 else 3, alea.randf_range(-0.4, 0.4), d * Vector3(1, 0.2, 1), 0.8, alea.randf_range(0.6, 1.1))
	for k in 34:
		var q := Vector2(alea.randf_range(1010, 1420), 0)
		q.y = lerpf(735.0, 610.0, clampf((q.x - 1010.0) / 260.0, 0.0, 1.0)) + alea.randf_range(0, 150)
		_carte(PlanLac.devant(q.x, q.y, alea.randf_range(3.2, 3.8)), alea.randf_range(0.30, 0.46), Vector3(-0.1, 0.7, 0.6), 2 if k % 3 == 0 else 3, alea.randf_range(-0.4, 0.4), Vector3(0, 0.2, 1) + _au_hasard(0.4), 0.8, alea.randf_range(0.7, 1.2))


## Une branche dont les points sont (pixel x, pixel y, mètres devant la caméra) ; `tronc` : d'où elle part, dans le monde.
func _bois(pixels: Array[Vector3], r0: float, r1: float, tronc := Vector3.INF) -> void:
	var points: Array[Vector3] = []
	if tronc != Vector3.INF:
		points.append(tronc)
	for q in pixels:
		points.append(PlanLac.devant(q.x, q.y, q.z))
	var c := PackedVector3Array()
	var e := PackedFloat32Array()
	var n := (points.size() - 1) * 4
	for i in n + 1:
		var x := float(i) / 4.0
		var k := mini(int(x), points.size() - 2)
		c.append(points[k].cubic_interpolate(points[k + 1], points[maxi(k - 1, 0)], points[mini(k + 2, points.size() - 1)], x - k))
		e.append(lerpf(r0, r1, float(i) / n))
	f.moulure("ecorce", c, Fabrique.rond(1.0, 8), Vector3.BACK, false, e)


# --- Piste de danse et arche -------------------------------------------------------------------------------------------------------------------------

func _piste() -> void:
	var c := Vector3(PlanLac.PISTE.x, PlanLac.PISTE_H, PlanLac.PISTE.y)
	var r := PlanLac.PISTE_R
	_disque("dalle", c, r, 10, 56)
	f.tour("marbre", c, PackedVector2Array([Vector2(r + 0.16, -0.3), Vector2(r + 0.16, 0.0), Vector2(r + 0.1, 0.03), Vector2(r - 0.04, 0.03), Vector2(r - 0.06, 0.0)]), 56)
	for d: float in [0.55, 1.6, 1.72, 3.3, 3.42]:
		f.tour("or", c, PackedVector2Array([Vector2(d + 0.03, 0.004), Vector2(d - 0.03, 0.006)]), 48)
	for k in 8:             # huit pétales d'or incrustés
		var a := TAU * k / 8.0
		var d := Vector3(sin(a), 0, cos(a))
		var n := Vector3(d.z, 0, -d.x)
		for cote: float in [-1.0, 1.0]:
			var p := PackedVector3Array()
			for i in 13:
				var t := i / 12.0
				p.append(c + d * lerpf(0.6, 3.3, t) + n * cote * sin(PI * t) * 0.42 + Vector3(0, 0.003, 0))
			f.moulure("or", p, Fabrique.rect(0.035, 0.008), Vector3.UP)
	# Dallage de l'allée jusqu'à l'arche, bordé de fleurs.
	var de := PlanLac.sur_la_rive(deg_to_rad(-11.0), PlanLac.ALLEE_RECUL)
	var fin := PlanLac.PORTAIL + (PlanLac.PORTAIL - de).normalized() * 1.6
	var cote_ := (fin - de).normalized().orthogonal() * 1.2
	f.nappe("allee", func(u: float, v: float) -> Vector3:
		var q := de.lerp(fin, u) + cote_ * (v * 2.0 - 1.0)
		return Vector3(q.x, PlanLac.ALLEE_H + 0.02 + 0.02 * u, q.y), 12, 4, Vector2(6.4, 2.4), Vector3.UP)
	for k in 26:
		var q := de.lerp(fin, 0.28 + 0.72 * (k / 2) / 12.0) + cote_ * (1.28 if k % 2 else -1.28)
		_carte(Vector3(q.x, PlanLac.ALLEE_H + 0.26, q.y), alea.randf_range(0.5, 0.8), Vector3(0, 1, 0.3), 2, alea.randf_range(-0.3, 0.3), Vector3(cote_.x, 0.1, cote_.y) + _au_hasard(0.8), 1.0, alea.randf_range(0.6, 1.0))
	for k in 9:             # couronne de lanternes, ouverte côté allée
		var a := deg_to_rad(-100.0 + 25.0 * k)
		if absf(rad_to_deg(a)) < 100.0:
			_lanterne(c + Vector3(sin(a), 0, cos(a)) * (r + 0.55) + Vector3(0, -0.06, 0), 0.62, a)


## Le long du sentier de l'arche à la lune ?
func _sur_le_sentier(p: Vector2, marge: float) -> bool:
	var fin := PlanLac.VIPERIA + (PlanLac.VIPERIA - PlanLac.vers_viperia()).normalized() * 2.4
	return Geometry2D.get_closest_point_to_segment(p, PlanLac.vers_viperia(), fin).distance_to(p) < marge


## Un sentier de pierres moussues qui s'enfonce entre les arbres, jusqu'à l'arche à la lune : la nuit de Vipéria en déborde.
func _vers_viperia() -> void:
	var de := PlanLac.vers_viperia()
	var axe := (PlanLac.VIPERIA - de).normalized()
	var cote := axe.orthogonal()
	var fin := PlanLac.VIPERIA + axe * 1.3
	f.nappe("allee", func(u: float, v: float) -> Vector3:
		var q := de.lerp(fin, u) + cote * (v * 2.0 - 1.0) * lerpf(1.15, 0.98, u)
		return Vector3(q.x, PlanLac.ALLEE_H + 0.02 + 0.03 * u, q.y), 12, 4, Vector2(5.6, 2.1), Vector3.UP)
	var ou := Transform3D(Basis(Vector3.UP, deg_to_rad(PlanLac.VIPERIA_LACET)), Vector3(PlanLac.VIPERIA.x, PlanLac.ALLEE_H, PlanLac.VIPERIA.y))
	ChantierViperia.arche_de_lune(f, ou, alea)
	f.lampe(ou * Vector3(0, 1.7, 1.1), Color(0.74, 0.44, 1.0) * 3.2, 5.0)      # la lueur de la forêt passe à travers l'arche
	f.lampe(ou * Vector3(0, 1.7, -1.1), Color(0.74, 0.44, 1.0) * 1.8, 4.0)
	for s: float in [-1.0, 1.0]:
		_lanterne(Vector3(de.x, PlanLac.ALLEE_H, de.y) + Vector3(axe.x, 0, axe.y) * 1.9 + Vector3(cote.x, 0, cote.y) * 1.32 * s, 0.50, 0.4 * s)
	var long := de.distance_to(fin)
	for k in 34:                # fougères et fleurs violettes, de plus en plus serrées vers l'arche
		var s := 1.0 if k % 2 else -1.0
		var u := lerpf(0.36, 1.0, sqrt((k / 2 + alea.randf()) / 17.0))
		var q := de + axe * u * long + cote * s * alea.randf_range(1.35, 2.3)
		var t := alea.randf_range(0.5, 0.95)
		var n := Vector3(-cote.x * s, 1.0, -cote.y * s)
		ChantierViperia.carte(f, Vector3(q.x, PlanLac.ALLEE_H + t * 0.40, q.y), t, t, n, [11, 0, 3, 12][k % 4] if k % 4 != 1 else 2, alea.randf_range(-0.2, 0.2), Vector3(-cote.x * s, 0.1, -cote.y * s) + _au_hasard(0.8), 0.8, alea.randf_range(0.7, 1.2))
	for k in 5:                 # quelques champignons de lune au pied des pierres
		var s := 1.0 if k % 2 else -1.0
		var q := PlanLac.VIPERIA + cote * s * alea.randf_range(1.75, 2.2) - axe * alea.randf_range(-0.3, 1.2)
		ChantierViperia.champignon(f, Vector3(q.x, PlanLac.ALLEE_H, q.y), alea.randf_range(0.30, 0.52), 0.24, alea)


# --- Les coins de pêche ---------------------------------------------------------------------------------------------------------

func _sur_un_coin(p: Vector2, marge: float) -> bool:
	for i in PlanLac.PECHE.size():
		var q := PlanLac.peche(i).affine_inverse() * Vector3(p.x, 0, p.y)
		if q.x > -PlanLac.PECHE_DEMI - 0.55 - marge and q.x < PlanLac.PECHE_DEMI + PlanLac.PECHE[i].y + marge and q.z > -PlanLac.PECHE_ARRIERE - 0.4 and q.z < PlanLac.PECHE_AVANCE + marge:
			return true
	return false


## Un ponton large et bas, ses poteaux encordés, l'enseigne au poisson d'or et de quoi pêcher.
func _coin_de_peche(i: int) -> void:
	var repere := PlanLac.peche(i)
	var g := PlanLac.PECHE_DEMI + PlanLac.PECHE[i].y
	var d := -PlanLac.PECHE_DEMI
	var av := PlanLac.PECHE_AVANCE
	var ar := -PlanLac.PECHE_ARRIERE
	var h := PlanLac.PECHE_H
	f.pose = repere
	f.nappe("planches", func(u: float, v: float) -> Vector3: return Vector3(lerpf(d, g, v), h, lerpf(ar, av, u)), 12, int((g - d) / 0.35), Vector2(av - ar, g - d), Vector3.UP)
	var tour_ := PackedVector3Array()
	for q: Vector2 in [Vector2(d, ar), Vector2(d, av), Vector2(g, av), Vector2(g, ar)]:
		tour_.append(Vector3(q.x, h, q.y))
	for k in 3:
		var bord := PackedVector3Array()
		for j in 9:
			bord.append(tour_[k].lerp(tour_[k + 1], j / 8.0))
		f.moulure("bois", bord, Fabrique.rect(0.14, 0.12, 0, -0.03), Vector3.UP)
		f.moulure("bois", bord, Fabrique.rect(0.08, 0.40, 0, -0.24), Vector3.UP)
	for x: float in [d + 0.35, (d + g) * 0.5, g - 0.35]:       # pilotis
		for z: float in [0.5, av - 0.2]:
			f.tour("bois", Vector3(x, -1.3, z), PackedVector2Array([Vector2(0.10, 0), Vector2(0.10, 1.6)]), 7)
	# De chaque côté, trois poteaux et leurs cordages ; le large reste ouvert.
	for x: float in [d + 0.05, g - 0.05]:
		var avant := Vector3.INF
		for z: float in [av - 0.06, 0.55, -0.85]:
			var p := Vector3(x, h, z)
			f.tour("bois", p + Vector3(0, -0.5, 0), PackedVector2Array([Vector2(0.072, 0), Vector2(0.066, 1.14), Vector2(0.105, 1.15), Vector2(0.105, 1.19), Vector2(0.0, 1.195)]), 8)
			f.tour("or", p + Vector3(0, 0.69, 0), PackedVector2Array([Vector2(0.075, 0), Vector2(0.075, 0.018), Vector2(0.030, 0.045), Vector2(0.0, 0.15)]), 8)
			for y: float in [0.10, 0.54]:
				f.tour("or", p + Vector3(0, y, 0), PackedVector2Array([Vector2(0.074, 0), Vector2(0.086, 0.015), Vector2(0.074, 0.03)]), 8)
			if avant != Vector3.INF:
				for y: float in [0.56, 0.28]:
					var corde := PackedVector3Array()
					for j in 9:
						var t := j / 8.0
						corde.append(avant.lerp(p, t) + Vector3(0, y - 0.17 * sin(PI * t), 0))
					f.moulure("corde", corde, Fabrique.rond(0.016, 5), Vector3.UP)
			avant = p
	_enseigne_de_peche(Vector3(d - 0.30, h - 0.05, ar + 0.35))
	_seau(Vector3(d + 0.42, h, -0.55), 1.0)
	if i == 0:                                                 # le coin du pêcheur du lac : ses cannes et ses caisses d'appâts
		_tonneau_de_cannes(Vector3(g - 0.42, h, -1.25))
		f.boite("bois", Vector3(g - 1.10, h + 0.17, -1.35), Vector3(0.62, 0.34, 0.42), 0.5)
		f.boite("bois", Vector3(g - 1.14, h + 0.42, -1.33), Vector3(0.44, 0.16, 0.32), 0.5)
		_seau(Vector3(g - 0.38, h, -0.55), 0.85)
	elif i == 3:                                               # la lune de Vipéria déborde jusqu'ici
		for k in 7:
			var s := -1.0 if k % 2 else 1.0
			var x := g + 0.25 + 0.55 * alea.randf() if s > 0.0 else d - 0.75 - 0.5 * alea.randf()
			var q := repere * Vector3(x, 0, ar + 0.35 + 1.0 * alea.randf())
			f.pose = Transform3D.IDENTITY
			var a := atan2(q.x, q.z)
			var e := Vector2(q.x, q.z).length() - PlanLac.rive(a)
			ChantierViperia.champignon(f, Vector3(q.x, PlanLac.terrain(a, e) - 0.02, q.z), alea.randf_range(0.26, 0.48), 0.22, alea)
			f.pose = repere
		f.lampe(Vector3(0, 0.9, 0.9), Color(0.62, 0.42, 1.0) * 2.6, 5.0)
	f.pose = Transform3D.IDENTITY
	_lanterne(repere * Vector3(g - 0.32, h, av - 0.36), 0.50, repere.basis.get_euler().y)
	if i != 0:
		_lanterne(repere * Vector3(d + 0.32, h, av - 0.36), 0.42, repere.basis.get_euler().y)


## L'enseigne : un poteau, une potence, et un poisson d'or sur sa planche.
func _enseigne_de_peche(p: Vector3) -> void:
	f.tour("bois", p, PackedVector2Array([Vector2(0.10, 0), Vector2(0.075, 0.10), Vector2(0.066, 2.32), Vector2(0.10, 2.34), Vector2(0.10, 2.40), Vector2(0.03, 2.50), Vector2(0.0, 2.52)]), 9)
	for y: float in [0.16, 1.42, 2.22]:
		f.tour("or", p + Vector3(0, y, 0), PackedVector2Array([Vector2(0.074, 0), Vector2(0.090, 0.02), Vector2(0.074, 0.04)]), 9)
	f.moulure("bois", PackedVector3Array([p + Vector3(-0.12, 2.14, 0), p + Vector3(0.52, 2.14, 0), p + Vector3(1.16, 2.14, 0)]), Fabrique.rect(0.07, 0.08), Vector3.UP)
	f.moulure("bois", PackedVector3Array([p + Vector3(0.03, 1.72, 0), p + Vector3(0.40, 2.12, 0)]), Fabrique.rect(0.05, 0.05), Vector3.BACK)
	var c := p + Vector3(0.64, 1.72, 0)
	for x: float in [-0.36, 0.36]:
		f.moulure("or", PackedVector3Array([c + Vector3(x, 0.24, 0), c + Vector3(x, 0.40, 0)]), Fabrique.rond(0.011, 4), Vector3.RIGHT)
	f.boite("bois", c, Vector3(0.94, 0.48, 0.05), 0.24, true)
	f.boite("bois", c + Vector3(0, -0.36, 0), Vector3(0.90, 0.20, 0.04), 0.24, true)                # dessous, le nom du coin (voir Lac)
	for x: float in [-0.34, 0.34]:
		f.moulure("or", PackedVector3Array([c + Vector3(x, -0.27, 0), c + Vector3(x, -0.23, 0)]), Fabrique.rond(0.008, 4), Vector3.RIGHT)
	for s: float in [-1.0, 1.0]:
		f.nappe("laiton", func(u: float, v: float) -> Vector3:
			var haut := 0.142 * pow(sin(PI * pow(clampf(u / 0.80, 0.0, 1.0), 0.72)), 0.85) + 0.022 * smoothstep(0.55, 0.78, u) + 0.120 * smoothstep(0.78, 1.0, u)
			var w := v * 2.0 - 1.0
			return c + Vector3(lerpf(-0.37, 0.37, u) + (0.05 * (1.0 - absf(w)) * -smoothstep(0.80, 1.0, u)), haut * w, s * (0.030 + 0.030 * sqrt(maxf(1.0 - w * w, 0.0)) * (1.0 - smoothstep(0.7, 0.95, u) * 0.8))), 26, 8, Vector2(0.7, 0.3), Vector3(0, 0, s))
		f.tour("ecorce", c + Vector3(-0.27, 0.012, s * 0.050), PackedVector2Array([Vector2(0.018, 0.0), Vector2(0.014, 0.012), Vector2(0.0, 0.016)]), 6)
	f.lampe(c + Vector3(0, 0.1, -0.7), Color(1.0, 0.66, 0.34) * 1.7, 2.6)


func _seau(p: Vector3, t: float) -> void:
	f.tour("bois", p, PackedVector2Array([Vector2(0.115, 0) * t, Vector2(0.155, 0.27) * t, Vector2(0.140, 0.27) * t, Vector2(0.125, 0.19) * t, Vector2(0.0, 0.19) * t]), 12)
	for y: float in [0.05, 0.21]:
		f.tour("laiton", p + Vector3(0, y * t, 0), PackedVector2Array([Vector2(0.118 + 0.148 * y, 0) * t, Vector2(0.131 + 0.148 * y, 0.012) * t, Vector2(0.122 + 0.148 * y, 0.024) * t]), 12)
	var anse := PackedVector3Array()
	for k in 9:
		var a := PI * k / 8.0
		anse.append(p + Vector3(cos(a) * 0.150, 0.26 + sin(a) * 0.14, 0.03 * sin(a)) * t)
	f.moulure("laiton", anse, Fabrique.rond(0.007, 4), Vector3.BACK)


func _tonneau_de_cannes(p: Vector3) -> void:
	f.tour("bois", p, PackedVector2Array([Vector2(0.20, 0), Vector2(0.255, 0.18), Vector2(0.265, 0.32), Vector2(0.255, 0.46), Vector2(0.21, 0.64), Vector2(0.185, 0.64), Vector2(0.20, 0.54), Vector2(0.0, 0.54)]), 14, true)
	for y: float in [0.09, 0.50]:
		f.tour("laiton", p + Vector3(0, y, 0), PackedVector2Array([Vector2(0.236, 0), Vector2(0.258, 0.02), Vector2(0.250, 0.05)]), 14)
	for k in 4:
		var a := 0.7 + k * 1.7
		var pied := p + Vector3(sin(a) * 0.09, 0.5, cos(a) * 0.09)
		var bout := pied + Vector3(sin(a) * 0.34, 1.75 + 0.14 * (k % 3), cos(a) * 0.20 - 0.05)
		f.moulure("bois", PackedVector3Array([pied, pied.lerp(bout, 0.5) + Vector3(0, 0.03, 0), bout]), Fabrique.rond(0.011, 5), Vector3.RIGHT, false, PackedFloat32Array([1.2, 0.8, 0.35]))
		f.tour("laiton", pied.lerp(bout, 0.12), PackedVector2Array([Vector2(0.016, 0), Vector2(0.026, 0.02), Vector2(0.016, 0.04)]), 6)


## L'arche fleurie qui relie les deux lieux. Sert aussi sur la Grande Place.
static func arche(f_: Fabrique, p: Vector3, lacet: float, alea_: RandomNumberGenerator, feuilles: String) -> void:
	var avant := f_.pose
	f_.pose = Transform3D(Basis(Vector3.UP, lacet), p)
	for x: float in [-1.55, 1.55]:
		f_.boite("marbre", Vector3(x, 0.32, 0), Vector3(0.62, 0.64, 0.62), 0.5)
		f_.boite("marbre", Vector3(x, 0.68, 0), Vector3(0.70, 0.09, 0.70), 0.6, true)
		f_.tour("marbre", Vector3(x, 0, 0), PackedVector2Array([Vector2(0.24, 0.72), Vector2(0.20, 0.84), Vector2(0.18, 1.9), Vector2(0.25, 1.98), Vector2(0.30, 2.08)]), 12)
		f_.tour("or", Vector3(x, 0, 0), PackedVector2Array([Vector2(0.20, 0.86), Vector2(0.25, 0.90), Vector2(0.20, 0.94)]), 12)
	var arc := PackedVector3Array()
	for i in 25:
		var a := PI * i / 24.0
		arc.append(Vector3(-cos(a) * 1.55, 2.05 + sin(a) * 1.35, 0))
	f_.moulure("marbre", arc, Fabrique.rect(0.34, 0.30), Vector3.BACK)
	for z: float in [-0.19, 0.19]:
		var c := PackedVector3Array()
		for q in arc:
			c.append(q + Vector3(0, 0, z))
		f_.moulure("or", c, Fabrique.rond(0.035, 5), Vector3.BACK)
		f_.guirlande(c, 0.32, 0.10, 1.2)
	f_.lampe(Vector3(0, 1.9, 0.9), Color(1.0, 0.58, 0.28) * 2.4, 5.0)
	f_.lampe(Vector3(0, 1.9, -0.9), Color(1.0, 0.58, 0.28) * 2.4, 5.0)
	for k in 110:
		var t := alea_.randf()
		var q := Fabrique.le_long(arc, Fabrique.longueurs(arc), t * Fabrique.longueurs(arc)[24])
		var d := (q - Vector3(0, 2.0, 0)).normalized()
		var h := Vector3(alea_.randf_range(-1, 1), alea_.randf_range(-1, 1), alea_.randf_range(-1, 1))
		carte(f_, feuilles, q + d * 0.16 + h * 0.18, alea_.randf_range(0.30, 0.52), alea_.randf_range(0.30, 0.52), d + Vector3(0, 0, h.z), 2 if k % 3 else 3, alea_.randf() * TAU, Vector3(d.x * 0.4, 0.2, signf(h.z)) + h * 0.4, 0.7, alea_.randf_range(0.7, 1.15))
	if feuilles == "feuillage_lac":
		for k in 12:
			var a := PI * (k + 0.5) / 12.0
			glycine(f_, feuilles, Vector3(-cos(a) * 1.6, 2.1 + sin(a) * 1.35, 0.1), alea_.randf_range(0.35, 0.75), alea_.randf() * PI, 1.1)
	f_.pose = avant
