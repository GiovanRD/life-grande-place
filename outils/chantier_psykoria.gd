class_name ChantierPsykoria
extends ChantierViperia
## Construit Psykoria : la spirale, les cinq maisons-champignons, la cantine d'Ajjumma, la source, les deux arbres enlacés et
## les champignons géants qui entourent le village. Mêmes pierres, mêmes feuillages et même nuit que la Forêt de Vipéria.

const ROSE := Color(1.0, 0.32, 0.78)
const BLEU := Color(0.16, 0.86, 1.0)
const GRANDEUR := 1.36                     # des deux arbres enlacés


func batir(atelier: Fabrique) -> void:
	f = atelier
	alea.seed = 4242
	bandes = PlanPsykoria.bandes()
	_bosses.seed = 5
	_bosses.frequency = 1.0
	_bosses.fractal_octaves = 4
	lac.f = f
	lac.alea.seed = 77
	nuit(f)
	f.soleil_ = Color(0.66, 0.52, 0.95)
	f.ciel_bas = Color(0.46, 0.28, 0.58)
	f.vers_soleil = PlanPsykoria.vers_lune()
	f.ombrantes.append_array(["mur_champi", "planche", "porte", "chapeau_rose", "chapeau_bleu", "chapeau_or", "chapeau_violet"])
	f.feuilles.append_array(["fleurs_bleues", "fleurs_roses"])
	f.section = "sol"
	_sol_du_village()
	f.section = "spirale"
	_spirale()
	f.section = "maisons"
	for m in PlanPsykoria.MAISONS:
		_maison(m)
	f.section = "cantine"
	_cantine()
	f.section = "source"
	_source()
	f.section = "arbres"
	_arbres_enlaces()
	f.section = "geants"
	_geants()
	f.section = "porte"
	arche_de_lune(f, Transform3D(Basis(Vector3.UP, PI), Vector3(PlanPsykoria.PORTAIL.x, PlanPsykoria.PORTAIL_H, PlanPsykoria.PORTAIL.y)), alea)
	f.lampe(Vector3(PlanPsykoria.PORTAIL.x, 1.3, PlanPsykoria.PORTAIL.y - 1.1), Color(0.80, 0.26, 1.0) * 7.0, 4.6)
	f.section = "bougies"
	for b in ChantierPsykoriaPlaces.bougies():
		bougie(f, Vector3(b.x, b.y, b.z), b.w, 0.045, alea)
	f.section = "bancs"
	for b in PlanPsykoria.BANCS:
		_banc_de_pierre(b)
	f.section = "foret"
	_lisiere()
	f.section = "feuillage"
	_verdure()
	f.section = "fleurs"
	_fleurs_du_village()
	for l in f.lampes:
		l["c"] = (l["c"] as Color) * LAMPES


func _h(p: Vector2) -> float:
	return PlanPsykoria.sol(p, bandes)


func _eau(p: Vector2) -> float:
	return PlanPsykoria.etang(p)


# --- Sol, spirale, pas japonais ------------------------------------------------------------------------------------------------------

func _sol_du_village() -> void:
	var bosse := FastNoiseLite.new()
	bosse.seed = 12
	bosse.frequency = 0.22
	var au := func(u: float, v: float) -> Vector3:
		var r := 0.3 + 19.0 * v + 41.0 * pow(v, 5.0)
		var p := Vector2(sin(u * TAU), cos(u * TAU)) * r
		var libre := smoothstep(0.2, 1.8, _loin_des_chemins(p)) * smoothstep(0.2, 1.4, PlanPsykoria.etang(p))
		return Vector3(p.x, _h(p) + (bosse.get_noise_2d(p.x, p.y) * 0.30 + 1.6 * bosse.get_noise_2d(p.x * 0.3, p.y * 0.3) * smoothstep(13.0, 26.0, r)) * libre - 0.02, p.y)
	f.nappe("humus", au, 168, 84, Vector2(130, 40), Vector3.UP, true)
	var s := f.surface("humus")
	for i in s.v.size():
		s.uv[i] = Vector2(s.v[i].x + s.v[i].y * 0.7, s.v[i].z - s.v[i].y * 0.7)
	# Des pierres plates le long des sentiers.
	for b in bandes:
		if b["nom"] not in ["allee", "sentier", "rive"]:
			continue
		var pts: PackedVector3Array = b["points"]
		var l := Fabrique.longueurs(pts)
		var total := l[l.size() - 1]
		var d := 0.45
		var k := 0
		while d < total - 0.2:
			var q := Fabrique.le_long(pts, l, d)
			var ecart := alea.randf_range(-0.34, 0.34) * float(b["demi"]) + (0.30 if k % 2 else -0.30) * float(b["demi"])
			var a := Fabrique.le_long(pts, l, minf(d + 0.1, total)) - Fabrique.le_long(pts, l, maxf(d - 0.1, 0.0))
			var cote := Vector2(-a.z, a.x).normalized() * ecart
			var p := Vector2(q.x, q.z) + cote
			if p.length() > PlanPsykoria.SPIRALE_R + 0.35 and PlanPsykoria.etang(p) > 0.35:
				var t := alea.randf_range(0.24, 0.40)
				rocher(f, "pierre_usee", Vector3(p.x, _h(p) - 0.012, p.y), Vector3(t * 1.15, 0.055, t * 0.85), alea.randf() * TAU, alea.randf() * 60.0, 0.24, 14, 6, _bosses)
			d += alea.randf_range(0.42, 0.62)
			k += 1


func _loin_des_chemins(p: Vector2) -> float:
	var d := INF
	for b in bandes:
		var q := LieuEnBandes._sur(b, p)
		d = minf(d, Vector2(q.x, q.z).distance_to(p) - float(b["demi"]))
	return d


func _spirale() -> void:
	var r := PlanPsykoria.SPIRALE_R
	var s := f.surface("spirale")
	f.nappe("spirale", func(u: float, v: float) -> Vector3: return Vector3(sin(u * TAU), 0, cos(u * TAU)) * r * v + Vector3(0, 0.062, 0), 72, 22, Vector2.ONE, Vector3.UP, true)
	for i in s.v.size():
		s.uv[i] = Vector2(s.v[i].x, s.v[i].z) / r
	var n := 46
	for k in n:                                  # la bordure de pierres, ouverte sur chaque sentier
		var a := TAU * (k + 0.25 * sin(k * 2.7)) / n
		var d := Vector3(sin(a), 0, cos(a))
		_bloc(d * (r + 0.12) + Vector3(0, -0.055, 0), Vector3(TAU * r / n * alea.randf_range(0.92, 1.04), 0.24, 0.30), Basis(Vector3.UP, a), 0.09)
	for k in 10:                                 # sa lueur, sur tout ce qui l'entoure
		var a := TAU * k / 10.0
		f.lampe(Vector3(sin(a) * 3.0, 0.7, cos(a) * 3.0), Color.from_hsv(fmod(0.72 + 0.03 * k, 1.0), 0.62, 1.0) * 4.2, 4.2)


# --- Les maisons -----------------------------------------------------------------------------------------------------------------------

func _maison(m: Dictionary) -> void:
	var ou: Vector2 = m["ou"]
	var t: float = m["t"]
	var a := PlanPsykoria.porte(m)
	var y := PlanPsykoria.terrain(ou)
	var b := Basis(Vector3.UP, a)
	var r := PlanPsykoria.MUR_R * t
	var h: float = float(m["murs"]) * t
	var graine := alea.randf() * 50.0
	var lueur: Color = m["lueur"]
	var nom := str(m["chapeau"])
	f.pose = Transform3D(b, Vector3(ou.x, y, ou.y))
	# Le pied : une grosse tige ventrue, un peu de travers.
	var mur := func(u: float, v: float) -> Vector3:
		var q := lerpf(-0.35, h + 0.25, v)
		var x := u * TAU
		var e := r * (1.0 + 0.10 * pow(1.0 - clampf(q / h, 0.0, 1.0), 3.0) - 0.07 * sin(clampf(q / h, 0.0, 1.0) * PI)) * (1.0 + 0.030 * _bosses.get_noise_3d(sin(x) * 1.3 + graine, q * 0.8, cos(x) * 1.3))
		return Vector3(sin(x) * e, q, cos(x) * e)
	var s := f.surface("mur_champi")
	f.nappe("mur_champi", mur, 40, 16, Vector2(roundf(TAU * r * 0.8), h), Vector3.ONE)
	_vers_dehors(s, Vector3(ou.x, 0, ou.y), 41 * 17)
	# Le chapeau : large, pointu, penché, avec un bord roulé.
	var penche := Vector3(alea.randf_range(-0.30, 0.30), 0, alea.randf_range(-0.30, 0.30)) * t
	var profil: Array[Vector2] = [Vector2(2.24, -0.20), Vector2(2.36, -0.04), Vector2(2.30, 0.14), Vector2(2.02, 0.46), Vector2(1.58, 0.86), Vector2(1.08, 1.26), Vector2(0.66, 1.62), Vector2(0.38, 1.96), Vector2(0.20, 2.28), Vector2(0.0, 2.44)]
	var c := Peintre.lisse(PackedVector2Array(profil), false, 4)
	var dessus := func(u: float, v: float) -> Vector3:
		var i := v * (c.size() - 1)
		var q := c[int(i)].lerp(c[mini(int(i) + 1, c.size() - 1)], i - int(i)) * t
		var x := u * TAU
		var bord := 1.0 + 0.045 * sin(x * 3.0 + graine) + 0.03 * sin(x * 5.0 + graine * 2.0)
		return Vector3(sin(x) * q.x * bord, h + q.y + 0.07 * t * sin(x * 2.0 + graine) * q.x / (2.3 * t), cos(x) * q.x * bord) + penche * pow(maxf(q.y / (2.44 * t), 0.0), 1.6)
	f.nappe(nom, dessus, 56, 30, Vector2.ONE, Vector3.UP, true)
	f.tour(nom.replace("chapeau", "lames"), Vector3(0, h, 0), PackedVector2Array([Vector2(r * 0.88, 0.20 * t), Vector2(1.75 * t, 0.10 * t), Vector2(2.26 * t, -0.16 * t)]), 40, true)
	for k in 6:                                  # la lumière qui tombe de sous le chapeau
		var x := TAU * (k + 0.5) / 6.0
		f.lampe(Vector3(sin(x) * 1.95 * t, h - 0.30, cos(x) * 1.95 * t), lueur * 3.0, 2.9 * t)
	# La porte ronde : un cadre de bois, des planches, une petite vitre, une poignée, une marche.
	var l := 0.50
	var haut := 1.32
	var z := r * 1.11 + 0.02
	var cadre := PackedVector3Array([Vector3(-l, -0.05, z), Vector3(-l, haut * 0.5, z - 0.02)])
	for k in 13:
		cadre.append(Vector3(-cos(PI * k / 12.0) * l, haut + sin(PI * k / 12.0) * l, z - 0.05))
	cadre.append_array(PackedVector3Array([Vector3(l, haut * 0.5, z - 0.02), Vector3(l, -0.05, z)]))
	f.moulure("planche", cadre, Fabrique.rect(0.20, 0.15), Vector3.BACK)
	f.nappe("porte", func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 2.0
		return Vector3(x * l, lerpf(0.0, haut + sqrt(maxf(1.0 - x * x, 0.0)) * l, v), z - 0.045 + 0.018 * absf(sin(u * PI * 5.0))), 20, 10, Vector2(0.7, 1.6), Vector3.BACK)
	for ligne: float in [0.32, 1.12]:
		f.boite("laiton", Vector3(0.0, ligne, z - 0.015), Vector3(l * 1.8, 0.06, 0.03), 0.3)
	f.tour("laiton", Vector3(0.33, 0.78, z), PackedVector2Array([Vector2(0.0, -0.035), Vector2(0.035, 0.0), Vector2(0.0, 0.035)]), 8, true)
	_hublot(Vector3(0, 1.42, z - 0.012), Vector3.BACK, 0.17)
	f.lampe(Vector3(0, 1.55, z + 0.55), Color(1.0, 0.56, 0.26) * 5.0, 2.6)
	# Trois fenêtres rondes qui brillent.
	for q: Array in [[62.0, 0.98, 0.33], [-64.0, 1.06, 0.29], [168.0, 1.2, 0.33], [0.0, 2.20, 0.19]]:
		var x := deg_to_rad(q[0])
		var yf := float(q[1]) * (h / 2.1 if q[0] != 0.0 else 1.0)
		if q[0] == 0.0 and h < 2.70:
			continue
		var d := Vector3(sin(x), 0, cos(x))
		_hublot(d * (r * 0.965) + Vector3(0, yf, 0), d, float(q[2]) * lerpf(1.0, t, 0.5))
	# La cheminée, tordue.
	f.pose = Transform3D.IDENTITY
	var ch := ChantierPsykoriaPlaces.cheminee(m)
	var axe := Vector3(ou.x, ch.y, ou.y).direction_to(ch)
	f.moulure("pierre_usee", PackedVector3Array([ch - Vector3(0, 1.35 * t, 0) - axe * 0.10, ch - Vector3(0, 0.75 * t, 0) + axe * 0.05, ch - Vector3(0, 0.08, 0)]), Fabrique.rond(0.17 * t, 9), axe)
	f.tour("pierre_usee", ch - Vector3(0, 0.12, 0), PackedVector2Array([Vector2(0.17, 0.0), Vector2(0.25, 0.02), Vector2(0.25, 0.12), Vector2(0.14, 0.13), Vector2(0.12, 0.0)]), 9)
	# La marche, puis ce qui pousse au pied : lierre, petits champignons, lys.
	var seuil := PlanPsykoria.seuil(m)
	rocher(f, "pierre_usee", Vector3(seuil.x, 0.02, seuil.y) - b.z * 0.36, Vector3(0.62, 0.10, 0.36), a, graine, 0.16, 20, 7, _bosses)
	for k in 15:
		var x := a + deg_to_rad(alea.randf_range(38.0, 322.0))
		var d := Vector3(sin(x), 0, cos(x))
		var p := Vector2(ou.x, ou.y) + Vector2(d.x, d.z) * (r * 1.10 + alea.randf_range(0.05, 0.35))
		if k % 3 == 0:
			var hc := alea.randf_range(0.20, 0.44)
			champignon(f, Vector3(p.x, _h(p), p.y), hc, hc * 0.9, alea, LUNE if k % 2 else ROSE, "champi" if k % 2 else "rosee")
			continue
		var tc := alea.randf_range(0.38, 0.70)
		_carte(Vector3(p.x, _h(p) + tc * 0.42, p.y), tc, tc, d + Vector3(0, 0.6, 0), [HERBES, 2, 11, 3][k % 4], alea.randf_range(-0.2, 0.2), d + _au_hasard(0.2), 0.7, alea.randf_range(0.7, 1.15))
	for k in 12:
		var x := a + deg_to_rad(alea.randf_range(60.0, 300.0))
		var d := Vector3(sin(x), 0, cos(x))
		_carte(Vector3(ou.x, y + alea.randf_range(0.4, h * 0.8), ou.y) + d * (r + 0.07), alea.randf_range(0.42, 0.64), alea.randf_range(0.55, 0.95), d + Vector3(0, 0.3, 0), BRIN if k % 2 else LIERRE, alea.randf_range(-0.3, 0.3), d + _au_hasard(0.12), 0.2, alea.randf_range(0.7, 1.15))
	# Deux lanternes au bord du chapeau, de chaque côté de la porte.
	for c2: float in [-1.0, 1.0]:
		var x := a + c2 * 0.46
		lanterne(f, Vector3(ou.x + sin(x) * 1.98 * t, y + h - 0.10 * t, ou.y + cos(x) * 1.98 * t), 0.42, 0.12 + 0.05 * t, "vitre_lampe" if c2 < 0.0 else ("vitre_rose" if nom != "chapeau_rose" else "vitre_bleue"), FLAMME if c2 < 0.0 else (ROSE if nom != "chapeau_rose" else BLEU) * 0.6)


## Les faces d'une peau fermée regardent vers dehors (les `n` derniers sommets, autour d'un axe vertical).
func _vers_dehors(s: Fabrique.Surface, axe: Vector3, n: int) -> void:
	var debut := s.v.size() - n
	for i in range(debut, s.v.size()):
		var d := s.v[i] - axe
		if s.n[i].x * d.x + s.n[i].z * d.z < 0.0:
			s.n[i] = -s.n[i]
	var i := s.idx.size() - 3
	while i >= 0 and s.idx[i] >= debut:
		var face := (s.v[s.idx[i + 1]] - s.v[s.idx[i]]).cross(s.v[s.idx[i + 2]] - s.v[s.idx[i]])
		if face.dot(s.n[s.idx[i]]) > 0.0:
			var q := s.idx[i + 1]
			s.idx[i + 1] = s.idx[i + 2]
			s.idx[i + 2] = q
		i -= 3


## Une fenêtre ronde : son cercle de bois, sa croix et sa vitre allumée. Dans le repère de `f.pose`.
func _hublot(c: Vector3, n: Vector3, r: float) -> void:
	var cote := Vector3.UP.cross(n).normalized()
	var cercle := PackedVector3Array()
	for k in 20:
		cercle.append(c + (cote * cos(TAU * k / 20.0) + Vector3.UP * sin(TAU * k / 20.0)) * r + n * 0.02)
	f.moulure("planche", cercle, Fabrique.rond(0.028 + 0.06 * r, 6), n, true)
	var s := f.surface("vitre_lampe")
	var o := f.sommet(s, c + n * 0.05, n, Vector2(0.5, 0.5))
	for k in 21:
		var a := TAU * k / 20.0
		f.sommet(s, c + n * 0.025 + (cote * cos(a) + Vector3.UP * sin(a)) * r, n, Vector2(0.5 + cos(a) * 0.5, 0.5 - sin(a) * 0.5))
		if k > 0:
			var tri := [o, o + k, o + k + 1]
			if (s.v[tri[1]] - s.v[o]).cross(s.v[tri[2]] - s.v[o]).dot(s.n[o]) > 0.0:
				tri = [o, o + k + 1, o + k]
			s.idx.append_array(tri)
	for d: Vector3 in [cote, Vector3.UP]:
		f.moulure("planche", PackedVector3Array([c - d * r + n * 0.05, c + d * r + n * 0.05]), Fabrique.rond(0.012 + 0.03 * r, 5), n)
	f.ampoule(c + n * 0.12, r * 2.6, Color(1.0, 0.52, 0.20) * 0.30)
	f.lampe(c + n * 0.75 - Vector3(0, 0.15, 0), Color(1.0, 0.56, 0.26) * (6.0 * r + 1.2), 1.9)


# --- La cantine d'Ajjumma ---------------------------------------------------------------------------------------------------------------

func _cantine() -> void:
	var c := PlanPsykoria.CANTINE
	f.pose = Transform3D(Basis(Vector3.UP, deg_to_rad(PlanPsykoria.CANTINE_LACET)), Vector3(c.x, 0.05, c.y))
	# Le comptoir.
	for k in 11:
		var x := lerpf(-1.36, 1.36, k / 10.0)
		f.boite("planche", Vector3(x, 0.47, 0.20), Vector3(0.262, 0.94, 0.05), 0.35)
	for z: float in [-0.21, 0.0, 0.21]:
		f.boite("planche", Vector3(0, 0.965, z + 0.01), Vector3(3.06, 0.055, 0.20), 0.35, true)
	for x: float in [-1.48, 1.48]:
		f.boite("planche", Vector3(x, 0.47, -0.02), Vector3(0.05, 0.94, 0.42), 0.35)
	# Quatre poteaux, le toit de toile rayée et son bord en festons.
	for x: float in [-1.68, 1.68]:
		f.moulure("planche", PackedVector3Array([Vector3(x, -0.05, 0.32), Vector3(x, 1.2, 0.33), Vector3(x, 2.40, 0.32)]), Fabrique.rond(0.055, 7), Vector3.BACK)
		f.moulure("planche", PackedVector3Array([Vector3(x, -0.05, -1.46), Vector3(x, 1.4, -1.46), Vector3(x, 2.86, -1.46)]), Fabrique.rond(0.055, 7), Vector3.BACK)
		f.moulure("planche", PackedVector3Array([Vector3(x, 2.84, -1.50), Vector3(x, 2.36, 0.36)]), Fabrique.rond(0.04, 6), Vector3.UP)
	f.moulure("planche", PackedVector3Array([Vector3(-1.75, 2.38, 0.32), Vector3(1.75, 2.38, 0.32)]), Fabrique.rond(0.045, 6), Vector3.UP)
	var bandes_ := 11
	for k in bandes_:
		var x0 := lerpf(-1.95, 1.95, float(k) / bandes_)
		var x1 := lerpf(-1.95, 1.95, float(k + 1) / bandes_)
		var m := "toile_creme" if k % 2 else "toile_rouge"
		f.nappe(m, func(u: float, v: float) -> Vector3:
			return Vector3(lerpf(x0, x1, u), lerpf(2.98, 2.28, v) - 0.10 * sin(v * PI) + 0.03 * sin(u * PI), lerpf(-1.70, 0.86, v)), 3, 9, Vector2.ONE, Vector3.UP)
		f.nappe(m, func(u: float, v: float) -> Vector3:
			return Vector3(lerpf(x0, x1, u), 2.28 + 0.03 * sin(u * PI) - v * (0.10 + 0.13 * sin(u * PI)), 0.86 + 0.02 * v), 6, 3, Vector2.ONE, Vector3.BACK)
	# L'enseigne, au-dessus.
	f.boite("planche", Vector3(0, 2.86, 0.60), Vector3(2.36, 0.64, 0.05), 0.5, true)
	_affiche("enseigne_ajjumma", Vector3(0, 2.86, 0.632), Vector3.BACK, Vector3.UP, 2.20, 0.55)
	for x: float in [-0.9, 0.9]:
		f.moulure("planche", PackedVector3Array([Vector3(x, 2.34, 0.55), Vector3(x, 3.2, 0.57)]), Fabrique.rond(0.03, 5), Vector3.BACK)
	f.lampe(Vector3(0, 2.75, 1.35), Color(1.0, 0.70, 0.44) * 4.0, 1.8)
	# Le fond : une étagère, ses bocaux et ses piles de bols.
	for y: float in [0.55, 1.15, 1.70]:
		f.boite("planche", Vector3(0, y, -1.36), Vector3(3.1, 0.045, 0.34), 0.4, true)
	for k in 13:
		f.boite("planche", Vector3(lerpf(-1.55, 1.55, k / 12.0), 1.18, -1.55), Vector3(0.252, 2.36, 0.035), 0.5)
	for k in 9:
		var x := lerpf(-1.35, 1.35, k / 8.0) + alea.randf_range(-0.05, 0.05)
		if k % 3 == 1:
			for e in 4:
				_bol(Vector3(x, 1.725 + 0.045 * e, -1.36), 0.105, false)
		else:
			fiole(f, Vector3(x, 1.722, -1.36), alea.randf_range(0.22, 0.34), ["fiole_violette", "fiole_verte", "fiole_bleue"][k % 3])
		if k % 2:
			fiole(f, Vector3(x + 0.1, 1.172, -1.36), alea.randf_range(0.20, 0.30), ["fiole_bleue", "fiole_violette", "fiole_verte"][k % 3])
		else:
			for e in 3:
				_bol(Vector3(x, 1.172 + 0.05 * e, -1.36), 0.12, false)
	# La grande marmite et les bols servis.
	f.tour("fonte", Vector3(-0.72, 0.99, -0.06), Peintre.lisse(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.17, 0.005), Vector2(0.245, 0.09), Vector2(0.255, 0.22), Vector2(0.225, 0.31), Vector2(0.25, 0.335), Vector2(0.235, 0.35), Vector2(0.20, 0.33), Vector2(0.195, 0.27)]), false, 3), 24, true)
	f.tour("bouillon", Vector3(-0.72, 1.28, -0.06), PackedVector2Array([Vector2(0.21, 0.0), Vector2(0.10, 0.006), Vector2(0.0, 0.008)]), 20, true)
	f.moulure("laiton", PackedVector3Array([Vector3(-0.66, 1.26, -0.02), Vector3(-0.50, 1.52, 0.04), Vector3(-0.44, 1.60, 0.05)]), Fabrique.rond(0.012, 5), Vector3.BACK)
	for x: float in [-0.25, 0.28, 0.80]:
		_bol(Vector3(x, 0.993, 0.12), 0.125, true)
		f.moulure("planche", PackedVector3Array([Vector3(x + 0.16, 1.0, 0.0), Vector3(x + 0.19, 1.0, 0.24)]), Fabrique.rond(0.007, 4), Vector3.UP)
		f.moulure("planche", PackedVector3Array([Vector3(x + 0.19, 1.0, 0.0), Vector3(x + 0.205, 1.0, 0.24)]), Fabrique.rond(0.007, 4), Vector3.UP)
	# Trois tabourets : des petits troncs.
	for x: float in [-0.85, 0.0, 0.85]:
		f.tour("ecorce", Vector3(x, -0.04, 0.82), PackedVector2Array([Vector2(0.23, 0.0), Vector2(0.185, 0.10), Vector2(0.175, 0.34), Vector2(0.20, 0.47)]), 14, true)
		f.tour("planche", Vector3(x, 0.43, 0.82), PackedVector2Array([Vector2(0.20, 0.0), Vector2(0.21, 0.02), Vector2(0.19, 0.04), Vector2(0.0, 0.042)]), 14)
	# Les lampions de papier.
	for k in 5:
		var x := lerpf(-1.55, 1.55, k / 4.0)
		var y := 2.02 - 0.05 * (k % 2)
		f.moulure("laiton", PackedVector3Array([Vector3(x, 2.36, 0.62), Vector3(x, y + 0.16, 0.62)]), Fabrique.rond(0.005, 4), Vector3.BACK)
		var profil := PackedVector2Array([Vector2(0.05, -0.17)])
		for i in 9:
			var q := PI * (i + 0.5) / 9.0
			profil.append(Vector2(0.155 * pow(sin(q), 0.7) * (1.0 if i % 2 else 0.93), -cos(q) * 0.165))
		profil.append(Vector2(0.05, 0.17))
		f.tour("lampion_rouge" if k % 2 == 0 else "vitre_lampe", Vector3(x, y, 0.62), profil, 14)
		for c2: float in [-0.175, 0.175]:
			f.tour("laiton", Vector3(x, y + c2 - 0.012, 0.62), PackedVector2Array([Vector2(0.058, 0.0), Vector2(0.058, 0.024), Vector2(0.0, 0.026)]), 10)
		f.ampoule(Vector3(x, y, 0.62), 0.55, Color(1.0, 0.36, 0.14) * 0.36)
		f.lampe(Vector3(x, y - 0.12, 0.72), Color(1.0, 0.46, 0.22) * 4.6, 2.5)
	for x: float in [-0.9, 0.9]:
		f.lampe(Vector3(x, 1.95, -0.55), Color(1.0, 0.62, 0.36) * 5.5, 2.4)
	f.pose = Transform3D.IDENTITY


func _bol(p: Vector3, r: float, plein: bool) -> void:
	f.tour("faience", p, Peintre.lisse(PackedVector2Array([Vector2(0.38 * r, 0.0), Vector2(0.42 * r, 0.10 * r), Vector2(0.80 * r, 0.34 * r), Vector2(r, 0.78 * r), Vector2(0.94 * r, 0.80 * r), Vector2(0.74 * r, 0.44 * r)]), false, 2), 16, true)
	if plein:
		f.tour("bouillon", p, PackedVector2Array([Vector2(0.90 * r, 0.66 * r), Vector2(0.4 * r, 0.68 * r), Vector2(0.0, 0.69 * r)]), 14, true)


## Une image entière sur un rectangle, face à `n`. Dans le repère de `f.pose`.
func _affiche(m: String, c: Vector3, n: Vector3, haut: Vector3, l: float, h: float) -> void:
	var s := f.surface(m)
	var cote := haut.cross(n).normalized()
	var o := s.v.size()
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		f.sommet(s, c + cote * q.x * l * 0.5 + haut * q.y * h * 0.5, n, Vector2(q.x * 0.5 + 0.5, 0.5 - q.y * 0.5))
	f.carre(s, o, o + 1, o + 2, o + 3)


# --- La source, les deux arbres enlacés ---------------------------------------------------------------------------------------------------

func _source() -> void:
	var e := PlanPsykoria.ETANG
	for k in 26:
		var a := TAU * (k + alea.randf() * 0.5) / 26.0
		var d := Vector2(sin(a), cos(a))
		var r := 0.2
		while PlanPsykoria.etang(e + d * r) < 0.0:
			r += 0.05
		var p := e + d * (r + 0.10)
		var t := alea.randf_range(0.20, 0.34)
		rocher(f, "pierre_usee", Vector3(p.x, 0.03, p.y), Vector3(t * 1.25, t * 0.62, t), alea.randf() * TAU, alea.randf() * 60.0, 0.30, 14, 9, _bosses)
	# Le rocher d'où sort l'eau, couronné de cristaux.
	for q: Array in [[Vector3(0.0, 0.12, -10.42), Vector3(0.62, 0.52, 0.42)], [Vector3(-0.62, 0.06, -10.30), Vector3(0.46, 0.34, 0.36)], [Vector3(0.64, 0.08, -10.28), Vector3(0.44, 0.38, 0.36)], [Vector3(0.05, 0.42, -10.50), Vector3(0.34, 0.24, 0.26)]]:
		rocher(f, "pierre_usee", q[0], q[1], alea.randf(), alea.randf() * 60.0, 0.28, 18, 11, _bosses)
	cristaux(f, Vector3(-0.52, 0.34, -10.42), 0.42, alea)
	cristaux(f, Vector3(0.62, 0.38, -10.40), 0.52, alea)
	for q: Vector4 in [Vector4(-1.35, -8.75, 0.20, 1), Vector4(-1.0, -8.35, 0.17, 0), Vector4(-1.62, -8.95, 0.15, 0), Vector4(1.22, -9.12, 0.19, 1), Vector4(1.55, -8.72, 0.17, 0), Vector4(0.86, -8.42, 0.15, 0)]:
		f.pose = Transform3D(Basis.IDENTITY, Vector3(0, PlanPsykoria.EAU, 0))
		lac._nenuphar(q)
	f.pose = Transform3D.IDENTITY
	f.lampe(Vector3(e.x, 0.7, e.y), Color(0.30, 0.66, 1.0) * 4.0, 3.2)


## Deux troncs qui s'enroulent l'un autour de l'autre, puis s'ouvrent : l'un fleurit rose, l'autre turquoise.
func _arbres_enlaces() -> void:
	var o := PlanPsykoria.ARBRES_ENLACES
	var y := PlanPsykoria.terrain(o)
	var pied_ := Vector3(o.x, y, o.y)
	var grand := Transform3D(Basis.from_scale(Vector3.ONE * GRANDEUR), pied_ - pied_ * GRANDEUR)
	for k in 2:
		f.pose = grand
		var c2 := -1.0 if k == 0 else 1.0
		var pts: Array[Vector4] = []
		for i in 11:
			var t := i / 10.0
			var a := PI * k + PI * 0.5 + t * 4.4
			var r := lerpf(0.62, 0.30, smoothstep(0.0, 0.35, t)) + 0.55 * smoothstep(0.78, 1.0, t)
			pts.append(Vector4(o.x + sin(a) * r, y - 0.35 + 4.3 * t, o.y + cos(a) * r, lerpf(0.46, 0.25, t)))
		var bout: Vector4 = pts[10]
		pts.append(Vector4(o.x + c2 * 1.35, y + 4.75, o.y + 0.25, 0.20))
		var c := courbe(pts, 4)
		_tige(c[0], c[1], 22, 0.15, 0.45)
		# Les branches maîtresses : une vers l'avant porte la lanterne.
		var de := Vector4(o.x + c2 * 1.35, y + 4.75, o.y + 0.25, 0.20)
		for b: Array in [
				[Vector4(o.x + c2 * 1.25, y + 4.35, o.y + 0.75, 0.11), Vector4(o.x + c2 * 0.98, y + 3.86, o.y + 1.05, 0.06), Vector4(o.x + c2 * 0.80, y + 3.62, o.y + 1.12, 0.025)],
				[Vector4(o.x + c2 * 2.3, y + 5.25, o.y + 0.7, 0.14), Vector4(o.x + c2 * 3.3, y + 5.45, o.y + 1.2, 0.08), Vector4(o.x + c2 * 4.1, y + 5.25, o.y + 1.6, 0.02)],
				[Vector4(o.x + c2 * 1.9, y + 5.8, o.y - 0.5, 0.14), Vector4(o.x + c2 * 2.5, y + 6.7, o.y - 1.0, 0.08), Vector4(o.x + c2 * 2.8, y + 7.3, o.y - 1.2, 0.02)],
				[Vector4(o.x + c2 * 0.8, y + 5.7, o.y + 0.5, 0.12), Vector4(o.x + c2 * 0.4, y + 6.6, o.y + 0.9, 0.07), Vector4(o.x + c2 * 0.5, y + 7.3, o.y + 1.0, 0.02)]]:
			var l: Array[Vector4] = [Vector4(bout.x, bout.y, bout.z, 0.20) if b[0].y < de.y else de]
			l.append_array(b)
			var g := courbe(l, 5)
			_tige(g[0], g[1], 10, 0.12)
		# Son feuillage : des nuages de fleurs, et des grappes qui pendent.
		var teinte := ROSE if k == 0 else BLEU
		for q: Array in [[Vector3(c2 * 2.0, 5.7, 0.6), 1.15, 34], [Vector3(c2 * 3.4, 5.6, 1.2), 0.95, 26], [Vector3(c2 * 2.5, 6.9, -0.8), 1.10, 28], [Vector3(c2 * 0.75, 7.0, 0.8), 1.10, 30], [Vector3(c2 * 1.4, 6.2, 0.0), 1.2, 22]]:
			var centre := Vector3(o.x, y, o.y) + (q[0] as Vector3)
			for i in int(q[2]):
				var d := _au_hasard(1.0)
				if d.length() > 1.0:
					d = d.normalized()
				var p := centre + d * Vector3(1.15, 0.72, 1.0) * float(q[1])
				var t := alea.randf_range(0.55, 0.95)
				if i % 3 == 0:
					_carte(p, t, t, d + Vector3(0, 0.6, 0), 3, alea.randf() * TAU, d + _au_hasard(0.4), 0.6, alea.randf_range(0.5, 0.95))
				else:
					ChantierLac.carte(f, "fleurs_roses" if k == 0 else "fleurs_bleues", p, t, t, d + Vector3(0, 0.6, 0), 2, alea.randf() * TAU, d + _au_hasard(0.4), 0.6, alea.randf_range(1.0, 1.9))
			for i in 5:
				var a := alea.randf() * TAU
				var p := centre + Vector3(sin(a) * float(q[1]) * 0.9, -0.35 * float(q[1]), cos(a) * float(q[1]) * 0.8)
				var t := alea.randf_range(0.6, 1.05)
				for j in 2:
					var d := Vector3(sin(a + j * 1.57), 0, cos(a + j * 1.57))
					ChantierLac.carte(f, "fleurs_roses" if k == 0 else "fleurs_bleues", p + Vector3(0, -t * 0.5, 0), t * 0.98, t, d + Vector3(0, 0.3, 0), 0, 0.0, d, 1.0, alea.randf_range(1.2, 1.9))
			for q2: Vector3 in [Vector3(0, -0.8, 0.9), Vector3(0, 0.5, 1.1)]:
				f.lampe(centre + q2, teinte.lerp(Color.WHITE, 0.25) * 7.0, 3.0)
		# Sa lanterne, qui ne s'éteint jamais.
		var accroche := grand * Vector3(o.x + c2 * 0.90, y + 3.76, o.y + 1.10)
		f.pose = Transform3D.IDENTITY
		lanterne(f, accroche, 0.72, accroche.y - 3.45, "vitre_rose" if k == 0 else "vitre_bleue", teinte * 0.9)
		f.lampe(Vector3(accroche.x, 2.2, accroche.z + 0.6), teinte.lerp(Color(1.0, 0.86, 0.80), 0.55) * 9.0, 3.6)
	f.pose = grand
	for a: float in [0.6, 1.5, 2.4, 3.5, 4.4, 5.6]:           # les racines
		var pts: Array[Vector4] = []
		for i in 5:
			var t := i / 4.0
			var q := o + Vector2(sin(a + 0.3 * sin(i * 2.0)), cos(a + 0.3 * sin(i * 2.0))) * lerpf(0.55, 1.75, t)
			pts.append(Vector4(q.x, _h(q) + lerpf(0.34, -0.06, pow(t, 0.6)), q.y, 0.22 * lerpf(1.0, 0.2, t)))
		var g := courbe(pts, 4)
		_tige(g[0], g[1], 10, 0.14)
	f.pose = Transform3D.IDENTITY
	# La pierre et sa plaque : « Ajju & Nia, les deux lumières de Psykoria ».
	var pied := Vector3(0.0, _h(Vector2(0.0, -13.15)), -13.15)
	rocher(f, "pierre_usee", pied + Vector3(0, 0.20, -0.02), Vector3(0.54, 0.42, 0.22), 0.0, 9.0, 0.10, 20, 12, _bosses)
	var incline := Basis(Vector3.RIGHT, -0.30)
	f.pose = Transform3D(incline, pied + Vector3(0, 0.50, 0.33))
	f.boite("planche", Vector3(0, 0, -0.02), Vector3(0.80, 0.55, 0.035), 0.3, true)
	_affiche("plaque_ajju_nia", Vector3(0, 0, 0.004), Vector3.BACK, Vector3.UP, 0.75, 0.50)
	f.pose = Transform3D.IDENTITY
	f.lampe(pied + Vector3(-0.3, 1.0, 0.9), Color(1.0, 0.76, 0.62) * 4.4, 1.9)
	f.lampe(pied + Vector3(0.3, 1.0, 0.9), Color(1.0, 0.76, 0.72) * 3.4, 1.9)


# --- Ce qui entoure le village ------------------------------------------------------------------------------------------------------------

func _geants() -> void:
	for g: Array in PlanPsykoria.GEANTS:
		var p := Vector2(g[0], g[1])
		var l: float = g[3]
		_geant(Vector3(p.x, _h(p) - 0.20, p.y), g[2], l, g[4] == 0)
		f.lampe(Vector3(p.x, _h(p) + float(g[2]) * 0.72, p.y), (BLEU if g[4] == 0 else ROSE) * 7.0, 3.4 + l * 0.85)
	for k in 90:                                         # les petits, partout
		var a := alea.randf() * TAU
		var p := Vector2(sin(a), cos(a)) * (5.6 + 14.0 * alea.randf())
		if not _libre(p, 0.45):
			continue
		var h := alea.randf_range(0.22, 0.62)
		var bleu := k % 2 == 0
		for i in (3 if k % 4 == 0 else 1):
			var q := p + Vector2(alea.randf_range(-0.35, 0.35), alea.randf_range(-0.35, 0.35)) * float(i)
			if _libre(q, 0.25):
				champignon(f, Vector3(q.x, _h(q), q.y), h * lerpf(1.0, 0.55, i / 3.0), h * 0.85 * lerpf(1.0, 0.55, i / 3.0), alea, LUNE if bleu else ROSE, "champi" if bleu else "rosee")
	for q: Vector3 in [Vector3(-5.6, -7.0, 0.55), Vector3(5.3, -8.0, 0.62), Vector3(-10.9, 1.4, 0.5), Vector3(6.6, 1.2, 0.42), Vector3(3.4, 8.6, 0.46), Vector3(-3.6, 9.4, 0.52)]:
		if _libre(Vector2(q.x, q.y), 0.2):
			cristaux(f, Vector3(q.x, _h(Vector2(q.x, q.y)) - 0.03, q.y), q.z, alea)


## Un champignon plus haut que les maisons : un pied courbe et sa collerette, un chapeau tacheté, des lames.
func _geant(p: Vector3, h: float, l: float, bleu: bool) -> void:
	var chair := "champi" if bleu else "rosee"
	var a := alea.randf() * TAU
	var penche := Vector3(sin(a), 0, cos(a)) * h * alea.randf_range(0.05, 0.13)
	var pied := PackedVector3Array()
	var gros := PackedFloat32Array()
	for i in 13:
		var t := i / 12.0
		pied.append(p + Vector3(0, (h - 0.12 * l) * t, 0) + penche * sin(t * 2.2) + penche.cross(Vector3.UP) * 0.5 * sin(t * PI))
		gros.append(l * lerpf(0.060, 0.050, t) + l * 0.075 * exp(-t * 7.0) + l * 0.045 * pow(t, 6.0))
	f.moulure(chair + "_pied", pied, Fabrique.rond(1.0, 14), Vector3.RIGHT, false, gros)
	var col := pied[9]
	f.tour(chair + "_lames", col, PackedVector2Array([Vector2(0.050 * l, 0.02 * l), Vector2(0.10 * l, 0.0), Vector2(0.155 * l, -0.045 * l), Vector2(0.17 * l, -0.095 * l)]), 26, true)
	var haut := pied[12]
	var r := l * 0.5
	var incline := Basis.from_euler(Vector3(penche.z, 0, -penche.x) / h * 1.3)
	var c := Peintre.lisse(PackedVector2Array([Vector2(0.93, -0.17), Vector2(1.01, -0.09), Vector2(1.0, 0.06), Vector2(0.88, 0.30), Vector2(0.66, 0.52), Vector2(0.38, 0.68), Vector2(0.14, 0.75), Vector2(0.0, 0.76)]), false, 4)
	var g := alea.randf() * 40.0
	f.nappe("geant_bleu" if bleu else "geant_rose", func(u: float, v: float) -> Vector3:
		var i := v * (c.size() - 1)
		var q := c[int(i)].lerp(c[mini(int(i) + 1, c.size() - 1)], i - int(i)) * r
		var x := u * TAU
		var bord := 1.0 + 0.035 * sin(x * 4.0 + g) + 0.025 * sin(x * 7.0 + g * 2.0)
		return haut + incline * Vector3(sin(x) * q.x * bord, q.y + 0.05 * r * sin(x * 3.0 + g) * q.x / r, cos(x) * q.x * bord), 44, 20, Vector2.ONE, Vector3.UP, true)
	f.nappe(chair + "_lames", func(u: float, v: float) -> Vector3:
		var x := u * TAU
		var bord := 1.0 + (0.035 * sin(x * 4.0 + g) + 0.025 * sin(x * 7.0 + g * 2.0)) * v
		var q := Vector2(lerpf(0.10, 0.94, v) * r, lerpf(0.10, -0.165, pow(v, 1.6)) * r)
		return haut + incline * Vector3(sin(x) * q.x * bord, q.y + 0.05 * r * sin(x * 3.0 + g) * v, cos(x) * q.x * bord), 44, 5, Vector2(3.4, 1.0), Vector3.DOWN, true)


## Rien n'y passe et rien n'y est construit.
func _libre(p: Vector2, marge: float) -> bool:
	if _sur_un_chemin(p, marge) or PlanPsykoria.etang(p) < marge + 0.2 or p.distance_to(PlanPsykoria.ARBRES_ENLACES) < 1.5 or p.distance_to(PlanPsykoria.CANTINE) < 2.6 + marge:
		return false
	return not PlanPsykoria.MAISONS.any(func(m: Dictionary) -> bool: return p.distance_to(m["ou"]) < PlanPsykoria.MUR_R * float(m["t"]) + 0.3 + marge)


func _banc_de_pierre(b: Vector4) -> void:
	var ou := Transform3D(Basis(Vector3.UP, deg_to_rad(b.z)), Vector3(b.x, b.w, b.y))
	_bloc(ou * Vector3(0, 0.40, -0.05), Vector3(1.75, 0.15, 0.50), ou.basis, 0.05)
	for c: float in [-0.62, 0.62]:
		_bloc(ou * Vector3(c, 0.16, -0.05), Vector3(0.26, 0.36, 0.42), ou.basis, 0.06)


func _lisiere() -> void:
	var pris: Array[Vector2] = []
	for k in 900:
		if pris.size() >= 52:
			break
		var a := alea.randf() * TAU
		var r := 15.0 + 23.0 * pow(alea.randf(), 0.9)
		var p := Vector2(sin(a), cos(a)) * r
		if not _libre(p, 1.2) or pris.any(func(q: Vector2) -> bool: return q.distance_to(p) < 2.6 + r * 0.03) or absf(p.angle_to(Vector2(PlanPsykoria.vers_lune().x, PlanPsykoria.vers_lune().z))) < 0.20 or p.distance_to(PlanPsykoria.ARBRES_ENLACES) < 7.0:
			continue
		if PlanPsykoria.GEANTS.any(func(g: Array) -> bool: return p.distance_to(Vector2(g[0], g[1])) < float(g[3]) * 0.45):
			continue
		pris.append(p)
		_fut(p, alea.randf_range(0.30, 0.60), alea.randf_range(-0.04, 0.04), 12 if r < 19.0 else 8, r < 19.0)
		for i in 15:                                     # son houppier, assez haut pour laisser voir le ciel
			var d := _au_hasard(1.0)
			var c := Vector3(p.x, _h(p) + 12.5, p.y) + d * Vector3(3.2, 3.4, 3.2)
			_carte(c, alea.randf_range(2.2, 3.6), alea.randf_range(2.2, 3.6), d + Vector3(0, 0.7, 0), 3 if i % 4 else 1, alea.randf() * TAU, d + Vector3(0, -0.7, 0), 0.6, alea.randf_range(0.5, 1.1))


func _verdure() -> void:
	for k in 380:                                        # des houppiers au loin ; le ciel reste ouvert au-dessus du village
		var a := alea.randf() * TAU
		var r := 19.0 + 22.0 * pow(alea.randf(), 0.8)
		var p := Vector2(sin(a), cos(a)) * r
		var t := alea.randf_range(2.4, 4.4)
		var q := Vector3(p.x, _h(p) + alea.randf_range(2.6, 6.0), p.y)
		var v := q - PlanPsykoria.VUE_DEPART
		if v.normalized().dot(PlanPsykoria.vers_lune()) > cos(0.13 + t * 0.5 / v.length()):
			continue
		_carte(q, t, t, Vector3(alea.randf_range(-0.6, 0.6), 0.7, alea.randf_range(-0.6, 0.6)), 3 if k % 4 else 1, alea.randf() * TAU, Vector3(-p.x, -2.0, -p.y).normalized() + _au_hasard(0.45), 0.6, alea.randf_range(0.45, 1.0))
	for k in 1500:
		var a := alea.randf() * TAU
		var p := Vector2(sin(a), cos(a)) * (4.6 + 25.0 * pow(alea.randf(), 0.8))
		if not _libre(p, 0.22):
			continue
		var r := p.length()
		var t := alea.randf_range(0.34, 0.72) * (1.0 + 0.045 * r) * (0.7 if _sur_un_chemin(p, 1.0) else 1.0)
		_touffe(Vector3(p.x, _h(p) - 0.04, p.y), t, [HERBES, 11, HERBES, 3, 11, HERBES][k % 6], alea.randf_range(0.6, 1.15))


func _fleurs_du_village() -> void:
	for k in 330:
		var b := bandes[alea.randi() % bandes.size()]
		if b["nom"] in ["cantine"]:
			continue
		var pts: PackedVector3Array = b["points"]
		var i := alea.randi() % maxi(pts.size() - 1, 1)
		var q := pts[i] if pts.size() == 1 else pts[i].lerp(pts[i + 1], alea.randf())
		var a := alea.randf() * TAU
		var p := Vector2(q.x, q.z) + Vector2(sin(a), cos(a)) * (float(b["demi"]) + alea.randf_range(0.30, 1.6))
		if not _libre(p, 0.24):
			continue
		var t := alea.randf_range(0.36, 0.66)
		if k % 3 == 0:                                   # les mêmes lys, en turquoise
			var tourne := alea.randf() * PI
			for j in 2:
				var d := Vector3(sin(tourne + PI * 0.5 * j), 0.12, cos(tourne + PI * 0.5 * j))
				ChantierLac.carte(f, "fleurs_bleues", Vector3(p.x, _h(p) + t * 0.44, p.y), t, t, d * 0.5 + Vector3(0, 0.8, 0), 2, 0.0, d, 1.0, alea.randf_range(0.8, 1.2))
		else:
			_touffe(Vector3(p.x, _h(p) - 0.03, p.y), t, 2, alea.randf_range(0.75, 1.2))
		if k % 6 == 1:
			_tige_de_lys(Vector3(p.x + alea.randf_range(-0.2, 0.2), _h(p) + t * alea.randf_range(0.6, 0.85), p.y + alea.randf_range(-0.2, 0.2)), alea.randf_range(0.07, 0.11), Vector3(alea.randf_range(-0.5, 0.5), 0.9, alea.randf_range(-0.2, 0.8)))
