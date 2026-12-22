class_name ChantierCasino
extends ChantierLac
## Construit le Casino LIFE d'après PlanCasino : la salle ovale et sa coupole étoilée, l'arche et les portes d'or, le
## couloir, le salon de poker, le lustre, le bar, les tables et leurs fauteuils, les machines à sous, la roue de la
## fortune, la cascade et les plantes. Il se sert des outils du chantier du lac (volumes arrondis, lanternes, glycines).
##
## Images de textures/feuillage_casino.png : 0 grande feuille, 1 palme, 2 fleurs roses, 3 lierre.

const CHAUD := Color(1.0, 0.56, 0.22)
const MAUVE := Color(0.52, 0.24, 1.0)
const COIN := 2.515                   # angle (ovale) où le mur du fond coupe la salle

var _mur: PackedVector2Array          # tracé du mur de la salle, de l'arche à l'arche en passant par l'arrivée


func batir(atelier: Fabrique) -> void:
	f = atelier
	alea.seed = 777
	f.soleil_ = Color(0, 0, 0)
	f.ciel_haut = Color(0.30, 0.18, 0.36)
	f.ciel_bas = Color(0.44, 0.24, 0.17)
	var ombrantes: Array[String] = ["cuivre", "velours", "noir", "cuir", "velours_rouge", "comptoir"]
	f.ombrantes = ombrantes
	var feuilles: Array[String] = ["exotique", "fleurs", "feuillage_lac"]
	f.feuilles = feuilles
	_mur = _regulier(func(u: float) -> Vector2: return PlanCasino.ovale(lerpf(-COIN, COIN, u), PlanCasino.SALLE_A, PlanCasino.SALLE_B), 96)
	f.section = "salle"
	_murs()
	_plafond()
	_tapis()
	f.section = "colonnes"
	for c in PlanCasino.COLONNES:
		_colonne(Vector3(c.x, 0, c.y))
	f.section = "fond"
	_fond()
	f.section = "couloir"
	_couloir()
	f.section = "salon"
	_salon_poker()
	f.section = "lustres"
	_lustre(PlanCasino.LUSTRE, 1.0, true)
	_lustre(Vector3(0, 3.45, -10.3), 0.42, false)
	_lustre(Vector3(0, 2.75, -14.6), 0.30, false)
	_lustre(Vector3(PlanCasino.SALON.x, 2.95, PlanCasino.SALON.y), 0.45, false)
	f.section = "enseignes"
	_enseigne()
	_enseigne_bar()
	_banniere()
	_neons()
	f.section = "bar"
	_bar()
	for t in PlanCasino.TABLES:
		f.section = "table_" + str(t["jeu"])
		if t["jeu"] == "roue":
			_roue(t)
		else:
			_table(t)
	f.section = "machines"
	for m in PlanCasino.MACHINES:
		_machine(m)
	f.section = "salons"
	_canape_rouge()
	f.section = "verdure"
	_verdure()
	f.section = "devant"
	_premier_plan_casino()
	f.section = "arrivee"
	_arrivee()


# --- Outils ------------------------------------------------------------------------------------------------------------------

## Des points à égale distance le long d'une courbe du plan.
func _regulier(courbe: Callable, n: int) -> PackedVector2Array:
	var brut := PackedVector3Array()
	for i in 601:
		var q: Vector2 = courbe.call(i / 600.0)
		brut.append(Vector3(q.x, 0, q.y))
	var l := Fabrique.longueurs(brut)
	var r := PackedVector2Array()
	for i in n:
		var p := Fabrique.le_long(brut, l, l[600] * i / (n - 1.0))
		r.append(Vector2(p.x, p.z))
	return r


static func _hausser(t: PackedVector2Array, y: float) -> PackedVector3Array:
	var r := PackedVector3Array()
	for p in t:
		r.append(Vector3(p.x, y, p.y))
	return r


## Décale un tracé de `d` mètres du côté de `centre` (négatif : à l'opposé).
static func _vers_centre(t: PackedVector2Array, centre: Vector2, d: float) -> PackedVector2Array:
	var r := PackedVector2Array()
	for i in t.size():
		var tang := (t[mini(i + 1, t.size() - 1)] - t[maxi(i - 1, 0)]).normalized()
		var n := tang.orthogonal()
		if n.dot(centre - t[i]) < 0.0:
			n = -n
		r.append(t[i] + n * d)
	return r


## Bande debout le long d'un tracé ; sa face visible regarde vers `centre` (ou à l'opposé). UV en mètres, ou l'image
## entière si `entiere` ; UV2.x va de 0 en bas à 1 en haut si `degrade`.
func _bande(m: String, t: PackedVector2Array, y0: float, y1: float, nv: int, centre: Vector2, dehors := false, degrade := false, entiere := false) -> void:
	var s := f.surface(m)
	var debut := s.v.size()
	var long := 0.0
	for i in t.size():
		var tang := (t[mini(i + 1, t.size() - 1)] - t[maxi(i - 1, 0)]).normalized()
		var n := tang.orthogonal()
		if (n.dot(centre - t[i]) < 0.0) != dehors:
			n = -n
		if i > 0:
			long += t[i].distance_to(t[i - 1])
		for j in nv + 1:
			var v := float(j) / nv
			var y := lerpf(y0, y1, v)
			f.sommet(s, Vector3(t[i].x, y, t[i].y), Vector3(n.x, 0, n.y), Vector2(i / (t.size() - 1.0), 1.0 - v) if entiere else Vector2(long, -y))
			if degrade:
				s.uv2[s.uv2.size() - 1] = Vector2(v, 0)
	for i in t.size() - 1:
		for j in nv:
			var k := debut + i * (nv + 1) + j
			f.carre(s, k, k + 1, k + nv + 2, k + nv + 1)


## Surface à plat entre deux tracés de même taille, à la hauteur y.
func _entre(m: String, a: PackedVector2Array, b: PackedVector2Array, y: float, vers: Vector3, nv := 2) -> void:
	var s := f.surface(m)
	var debut := s.v.size()
	for i in a.size():
		for j in nv + 1:
			var p := a[i].lerp(b[i], float(j) / nv)
			f.sommet(s, Vector3(p.x, y, p.y), vers, p)
	for i in a.size() - 1:
		for j in nv:
			var k := debut + i * (nv + 1) + j
			f.carre(s, k, k + 1, k + nv + 2, k + nv + 1)


## Image entière sur un rectangle vertical : `p` son milieu, `b` son repère (z : la face).
func _panneau(m: String, p: Vector3, b: Basis, l: float, h: float, u0 := 0.0, u1 := 1.0, v0 := 0.0, v1 := 1.0, force := 1.0) -> void:
	var s := f.surface(m)
	var o := s.v.size()
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		f.sommet(s, p + b * Vector3(q.x * l * 0.5, q.y * h * 0.5, 0), b.z, Vector2(lerpf(u0, u1, q.x * 0.5 + 0.5), lerpf(v1, v0, q.y * 0.5 + 0.5)))
		s.uv2[s.uv2.size() - 1] = Vector2(force, 0)
	f.carre(s, o, o + 1, o + 2, o + 3)


func _cadre_or(p: Vector3, b: Basis, l: float, h: float, e := 0.035, m := "or") -> void:
	var c := PackedVector3Array()
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		c.append(p + b * Vector3(q.x * l * 0.5, q.y * h * 0.5, 0))
	for i in 4:
		f.moulure(m, PackedVector3Array([c[i], c[(i + 1) % 4]]), Fabrique.rect(e, e), b.z)


## Feuille plantée par le pied en `p`, penchée de `tourne`, face à `d`.
func _feuille_plantee(image: int, p: Vector3, l: float, h: float, tourne: float, d: Vector3, clarte := 1.0) -> void:
	var haut := Basis(d.normalized(), tourne) * Vector3.UP
	carte(f, "exotique", p + haut * h * 0.5, l, h, d * 0.6 + Vector3(0, 0.7, 0), image, tourne, d, 0.0, clarte)


func _pot(p: Vector3, r: float, h: float) -> void:
	f.tour("laiton", p, PackedVector2Array([Vector2(r * 0.70, 0), Vector2(r * 0.78, h * 0.08), Vector2(r * 0.72, h * 0.14), Vector2(r * 0.98, h * 0.82), Vector2(r * 1.08, h * 0.90), Vector2(r * 1.06, h), Vector2(r * 0.90, h * 0.96)]), 16, true)


## Plante en pot : `genre` 0 bananier, 1 palmier, 2 fleurs.
func _plante(p: Vector3, haut: float, genre: int, pot := 0.36, clarte := 1.0) -> void:
	var y := 0.0
	if pot > 0.0:
		y = pot * 1.3
		_pot(p, pot, y)
	var pied := p + Vector3(0, y * 0.9, 0)
	var h := haut - y
	if genre == 2:                    # un bouquet : feuillage tout autour, fleurs par-dessus
		var large := minf(h, 0.95)
		for k in 9:
			var a := TAU * k / 9.0 + alea.randf()
			var d := Vector3(sin(a), 0.1, cos(a))
			var t := large * alea.randf_range(0.75, 1.0)
			_feuille_plantee(k % 2, pied + Vector3(0, (h - large) * alea.randf(), 0), t * 0.5, t, alea.randf_range(-0.9, 0.9), d, clarte * alea.randf_range(0.7, 1.1))
		for k in 10:
			var a := TAU * k / 10.0 + alea.randf()
			var d := Vector3(sin(a), 0, cos(a))
			var t := large * alea.randf_range(0.42, 0.62)
			carte(f, "fleurs" if k % 3 else "exotique", pied + d * large * 0.26 + Vector3(0, h * alea.randf_range(0.30, 0.92), 0), t, t, d + Vector3(0, 0.7, 0), 2 if k % 3 else 3, alea.randf_range(-0.6, 0.6), d + Vector3(0, 0.25, 0), 0.3, clarte * alea.randf_range(0.8, 1.15))
		return
	if genre == 1 and h > 1.2:        # un palmier : un tronc, les palmes retombent
		var tete := pied + Vector3(0.05, h * 0.52, 0)
		f.tour("tronc", pied, PackedVector2Array([Vector2(0.075, 0), Vector2(0.05, h * 0.2), Vector2(0.055, h * 0.4), Vector2(0.07, h * 0.53)]), 8)
		for k in 17:
			var a := TAU * k / 17.0 * 3.0 + alea.randf() * 0.5
			var d := Vector3(sin(a), alea.randf_range(0.0, 0.5), cos(a))
			var t := h * alea.randf_range(0.46, 0.60)
			_feuille_plantee(1, tete, t * 0.62, t, (1.0 if k % 2 else -1.0) * alea.randf_range(0.1, 1.55), d, clarte * alea.randf_range(0.7, 1.15))
		return
	for k in 11:
		var a := alea.randf() * TAU
		var d := Vector3(sin(a), alea.randf_range(-0.05, 0.25), cos(a))
		var t := h * alea.randf_range(0.55, 1.0)
		_feuille_plantee(genre, pied + Vector3(0, h * 0.12 * (k % 3), 0), t * (0.50 if genre == 0 else 0.8), t * 0.86, alea.randf_range(-0.62, 0.62), d, clarte * alea.randf_range(0.65, 1.15))


func _lierre(p: Vector3, t: float, n: Vector3, clarte := 1.0, vent := 0.35) -> void:
	carte(f, "exotique", p, t, t, n + Vector3(0, 0.25, 0), 3, alea.randf_range(-0.35, 0.35), n + _au_hasard(0.35), vent, clarte)


# --- La salle -----------------------------------------------------------------------------------------------------------------

func _murs() -> void:
	var c := PlanCasino.SALLE
	_bande("noir", _mur, 0.0, 1.15, 1, c)
	_bande("noir", _mur, 1.15, PlanCasino.SOFFITE, 4, c)
	var devant := _vers_centre(_mur, c, 0.05)
	f.moulure("or", _hausser(devant, 1.15), Fabrique.rect(0.10, 0.08), Vector3.UP)
	f.moulure("or", _hausser(devant, 0.10), Fabrique.rect(0.06, 0.20), Vector3.UP)
	f.moulure("or", _hausser(devant, PlanCasino.SOFFITE - 0.12), Fabrique.rect(0.14, 0.12), Vector3.UP)
	f.moulure("lumiere", _hausser(_vers_centre(_mur, c, 0.09), 1.08), Fabrique.rect(0.02, 0.03), Vector3.UP)
	for i in range(3, _mur.size(), 6):         # une lumière chaude au pied du mur, tous les trois mètres
		var p := _vers_centre(_mur, c, 0.7)[i]
		f.lampe(Vector3(p.x, 1.1, p.y), CHAUD * 2.6, 4.2)
		f.lampe(Vector3(p.x, 4.6, p.y), CHAUD * 2.4, 4.6)


func _plafond() -> void:
	var bord := func(u: float, plus: float) -> Vector2: return PlanCasino.ovale((u - 0.5) * TAU, PlanCasino.COUPOLE_A + plus, PlanCasino.COUPOLE_B + plus)
	var y := PlanCasino.SOFFITE
	var c := PlanCasino.SALLE
	f.nappe("platre", func(u: float, v: float) -> Vector3:
		var dehors := PlanCasino.ovale((u - 0.5) * TAU, PlanCasino.SALLE_A + 0.05, PlanCasino.SALLE_B + 0.05)
		dehors.y = maxf(dehors.y, PlanCasino.MUR_FOND - 0.1)
		var p := dehors.lerp(bord.call(u, 0.0), v)
		return Vector3(p.x, y, p.y), 110, 3, Vector2(50, 3), Vector3.DOWN)
	var levre := _regulier(func(u: float) -> Vector2: return bord.call(u, 0.0), 110)
	_bande("platre", levre, y, y + 0.46, 2, c)
	for q: Array in [[y + 0.02, 0.10], [y + 0.46, 0.13]]:
		f.moulure("or", _hausser(levre, q[0]), Fabrique.rect(q[1], q[1] * 0.8), Vector3.UP)
	f.moulure("lumiere", _hausser(_vers_centre(levre, c, 0.055), y + 0.10), Fabrique.rect(0.03, 0.035), Vector3.UP)
	f.moulure("lumiere", _hausser(_vers_centre(levre, c, -0.10), y + 0.56), Fabrique.rect(0.05, 0.06), Vector3.UP)
	for i in range(0, levre.size(), 5):
		var p := _vers_centre(levre, c, 0.35)[i]
		f.lampe(Vector3(p.x, y + 0.2, p.y), CHAUD * 2.2, 3.4)
	var s := f.surface("voute")
	var debut := s.v.size()
	f.nappe("voute", func(u: float, v: float) -> Vector3:
		var p := PlanCasino.ovale((u - 0.5) * TAU, (PlanCasino.COUPOLE_A + 0.25) * v, (PlanCasino.COUPOLE_B + 0.25) * v)
		return Vector3(p.x, lerpf(y + 0.5, PlanCasino.COUPOLE_H, sqrt(maxf(1.0 - v * v, 0.0))), p.y), 64, 14, Vector2.ONE, Vector3.DOWN)
	for i in range(debut, s.v.size()):
		var a := s.uv[i].x * TAU
		var r := s.uv[i].y
		s.uv[i] = Vector2(0.5, 0.5) + Vector2(sin(a), cos(a)) * r * 0.5
		s.uv2[i] = Vector2(r, 0)
	# Petites lumières rondes dans le plafond.
	var milieu := _regulier(func(u: float) -> Vector2: return PlanCasino.ovale(lerpf(-COIN, COIN, u), PlanCasino.SALLE_A - 1.25, PlanCasino.SALLE_B - 2.0), 34)
	for p in milieu:
		f.tour("or", Vector3(p.x, y - 0.03, p.y), PackedVector2Array([Vector2(0.10, 0.0), Vector2(0.14, 0.03)]), 10)
		f.ampoule(Vector3(p.x, y - 0.05, p.y), 0.24)
	f.lampe(Vector3(0.1, 6.2, 0.0), CHAUD * 34.0, 15.0)
	f.lampe(Vector3(0.0, 6.6, 9.0), Color(0.62, 0.36, 0.80) * 16.0, 13.0)


func _tapis() -> void:
	_bande_tapis(PlanCasino.COULOIR_Z - 0.8, PlanCasino.TAPIS_BOUT)


## Le tapis : UV en mètres, UV2.x : distance au bout le plus proche.
func _bande_tapis(z0: float, z1: float) -> void:
	var s := f.surface("tapis")
	var debut := s.v.size()
	var d := PlanCasino.TAPIS_DEMI
	f.pan("tapis", Vector3(-d, 0.014, z0), Vector3(d, 0.014, z0), Vector3(d, 0.014, z1), Vector3(-d, 0.014, z1), Vector3.UP, 0.7)
	for i in range(debut, s.v.size()):
		s.uv[i] = Vector2(s.v[i].x, s.v[i].z)
		s.uv2[i] = Vector2(minf(s.v[i].z - z0, z1 - s.v[i].z), 0)


## Colonne claire : socle de marbre noir, bandeaux de lumière dans le fût, chapiteau d'or évasé.
func _colonne(p: Vector3) -> void:
	f.pose = Transform3D(Basis.IDENTITY.scaled(Vector3(1, PlanCasino.SOFFITE / 6.12, 1)), p)
	f.boite("noir", Vector3(0, 0.42, 0), Vector3(1.08, 0.84, 1.08), 0.6)
	f.boite("or", Vector3(0, 0.87, 0), Vector3(1.14, 0.06, 1.14), 1.0)
	f.tour("or", Vector3.ZERO, PackedVector2Array([Vector2(0.50, 0.90), Vector2(0.50, 0.98), Vector2(0.43, 1.05)]), 20)
	f.tour("platre", Vector3.ZERO, PackedVector2Array([Vector2(0.40, 1.0), Vector2(0.40, 2.4), Vector2(0.40, 3.8), Vector2(0.40, 5.12)]), 20)
	for k in 10:
		var a := TAU * k / 10.0
		var d := Vector3(sin(a), 0, cos(a))
		f.moulure("lumiere", PackedVector3Array([d * 0.408 + Vector3(0, 1.08, 0), d * 0.408 + Vector3(0, 5.08, 0)]), Fabrique.rect(0.045, 0.025), d)
	f.tour("or", Vector3.ZERO, PackedVector2Array([Vector2(0.42, 5.08), Vector2(0.50, 5.14), Vector2(0.44, 5.22), Vector2(0.46, 5.40), Vector2(0.58, 5.66), Vector2(0.66, 5.78), Vector2(0.66, 5.88)]), 22, true)
	f.boite("or", Vector3(0, 5.94, 0), Vector3(1.30, 0.14, 1.30), 1.0, true)
	f.boite("platre", Vector3(0, 6.07, 0), Vector3(1.16, 0.12, 1.16), 1.0, true)
	for a: float in [0.6, 2.7, 4.8]:
		f.lampe(Vector3(sin(a) * 0.95, 1.6, cos(a) * 0.95), CHAUD * 2.6, 3.4)
		f.lampe(Vector3(sin(a) * 0.95, 4.6, cos(a) * 0.95), CHAUD * 2.6, 3.4)
	f.pose = Transform3D.IDENTITY


# --- L'arche, les portes, le couloir --------------------------------------------------------------------------------------------

func _fond() -> void:
	var z := PlanCasino.MUR_FOND
	var r := PlanCasino.ARCHE_R
	f.pose = Transform3D(Basis.IDENTITY, Vector3(0, 0, z))
	var o := Fabrique.ouverture(0.0, r, 0.0, 0.85, 4.30)
	f.mur("noir", -6.75, 6.75, 0.0, func(_x: float) -> float: return PlanCasino.SOFFITE, [o], 0.0, 0.5, 0.8)
	f.moulure("laque", Fabrique.contour(o, 0.18, 0.12), Fabrique.rect(0.60, 0.34), Vector3.BACK)
	for m: Array in [[-0.13, 0.31], [0.18, 0.30], [0.49, 0.31]]:
		f.moulure("or", Fabrique.contour(o, m[0], m[1]), Fabrique.rect(0.05, 0.05), Vector3.BACK)
	for x: float in [-1.0, 1.0]:
		f.boite("noir", Vector3(x * (r + 0.12), 0.32, 0.12), Vector3(0.62, 0.64, 0.46), 0.8)
	f.pose = Transform3D.IDENTITY
	# Le vestibule : marbre noir, plafond bas, mur des portes.
	var h := 5.5
	for x: float in [-1.0, 1.0]:
		var cote := PackedVector2Array([Vector2(5.3 * x, z - 0.4), Vector2(5.3 * x, z - 0.9), Vector2(4.0 * x, z - 2.0), Vector2(2.7 * x, PlanCasino.PORTE_Z)])
		_bande("noir", cote, 0.0, h, 3, Vector2(0, z))
		var a := cote[1]
		var b := cote[3]
		var d := (b - a).normalized()
		var lacet := atan2(-d.y * x, d.x * x)
		var base := Basis(Vector3.UP, lacet)
		if base.z.dot(Vector3(-a.x, 0, 0)) < 0.0:
			base = Basis(Vector3.UP, lacet + PI)
		for k in 2:
			var q := a.lerp(b, 0.28 + 0.46 * k)
			_cadre_or(Vector3(q.x, 1.95, q.y) + base.z * 0.02, base, 1.35, 3.1)
			_cadre_or(Vector3(q.x, 1.95, q.y) + base.z * 0.02, base, 1.15, 2.9, 0.018)
		f.moulure("or", _hausser(_vers_centre(cote, Vector2(0, z), 0.03), 3.85), Fabrique.rect(0.08, 0.10), Vector3.UP)
		_pilastre(Vector3(3.45 * x, 0, z - 0.75))
		f.lampe(Vector3(3.0 * x, 2.4, z - 1.7), CHAUD * 5.0, 5.0)
	_entre("noir", PackedVector2Array([Vector2(-5.4, z - 0.3), Vector2(5.4, z - 0.3)]), PackedVector2Array([Vector2(-5.4, PlanCasino.PORTE_Z), Vector2(5.4, PlanCasino.PORTE_Z)]), h, Vector3.DOWN)
	var rond := PackedVector3Array()
	for i in 48:
		var a := TAU * i / 48.0
		rond.append(Vector3(sin(a) * 1.35, 4.95, -10.35 + cos(a) * 0.95))
	f.moulure("platre", rond, Fabrique.rect(0.5, 0.14), Vector3.UP, true)
	f.moulure("lumiere", rond, Fabrique.rect(0.16, 0.05, 0, -0.09), Vector3.UP, true)
	f.moulure("or", rond, Fabrique.rect(0.58, 0.05, 0, 0.08), Vector3.UP, true)
	f.lampe(Vector3(0, 3.2, -10.4), CHAUD * 15.0, 7.0)
	f.pose = Transform3D(Basis.IDENTITY, Vector3(0, 0, PlanCasino.PORTE_Z))
	var p := Fabrique.ouverture(0.0, PlanCasino.PORTE_DEMI, 0.0, PlanCasino.PORTE_H - 0.08, 0.08)
	f.mur("noir", -2.9, 2.9, 0.0, func(_x: float) -> float: return h, [p], 0.0, 0.35, 1.0)
	f.moulure("or", Fabrique.contour(p, 0.08, 0.06), Fabrique.rect(0.18, 0.16), Vector3.BACK)
	f.moulure("lumiere", Fabrique.contour(p, 0.22, 0.05), Fabrique.rect(0.03, 0.04), Vector3.BACK)
	f.moulure("or", Fabrique.contour(p, 0.30, 0.03), Fabrique.rect(0.05, 0.06), Vector3.BACK)
	for x: float in [-1.0, 1.0]:
		_porte(x)
	f.pose = Transform3D.IDENTITY


## Pilastre clair éclairé, avec son applique.
func _pilastre(p: Vector3) -> void:
	f.pose = Transform3D(Basis.IDENTITY, p)
	f.boite("noir", Vector3(0, 0.45, 0), Vector3(1.02, 0.90, 0.62), 0.6)
	f.boite("or", Vector3(0, 0.93, 0), Vector3(1.06, 0.06, 0.66), 1.0)
	f.boite("platre", Vector3(0, 2.72, 0), Vector3(0.84, 3.52, 0.46), 0.5)
	f.boite("or", Vector3(0, 4.52, 0), Vector3(0.98, 0.12, 0.60), 1.0, true)
	for x: float in [-0.46, 0.46]:
		f.boite("lumiere", Vector3(x, 2.72, 0.14), Vector3(0.03, 3.4, 0.03), 4.0)
	_applique(Vector3(0, 2.15, 0.26))
	f.pose = Transform3D.IDENTITY


func _applique(p: Vector3) -> void:
	f.tour("or", p + Vector3(0, -0.18, 0.08), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.06), Vector2(0.03, 0.12), Vector2(0.11, 0.18)]), 10)
	f.tour("vitre_lampe", p + Vector3(0, 0.0, 0.08), PackedVector2Array([Vector2(0.09, 0.0), Vector2(0.13, 0.30), Vector2(0.12, 0.46)]), 8)
	f.tour("or", p + Vector3(0, 0.46, 0.08), PackedVector2Array([Vector2(0.14, 0.0), Vector2(0.10, 0.06), Vector2(0.03, 0.12), Vector2(0.0, 0.22)]), 8)
	f.ampoule(p + Vector3(0, 0.22, 0.14), 0.62)
	f.lampe(p + Vector3(0, 0.2, 0.45), CHAUD * 3.4, 3.2)


## Battant doré ouvert vers le couloir ; `cote` -1 à gauche, 1 à droite.
func _porte(cote: float) -> void:
	var avant := f.pose
	f.pose = avant * Transform3D(Basis(Vector3.UP, cote * 1.36), Vector3(cote * (PlanCasino.PORTE_DEMI - 0.05), 0, -0.1))
	var l := PlanCasino.PORTE_DEMI - 0.1
	var x := -cote * l * 0.5
	_cadre_or(Vector3(x, 1.65, 0), Basis.IDENTITY, l - 0.05, 3.2, 0.09)
	for y: float in [0.95, 2.35]:
		f.moulure("or", PackedVector3Array([Vector3(x - l * 0.46, y, 0), Vector3(x + l * 0.46, y, 0)]), Fabrique.rect(0.05, 0.05), Vector3.UP)
	f.moulure("or", PackedVector3Array([Vector3(x, 0.1, 0), Vector3(x, 3.2, 0)]), Fabrique.rect(0.035, 0.035), Vector3.BACK)
	for z: float in [-0.10, 0.10]:
		f.moulure("lumiere", PackedVector3Array([Vector3(x - cote * l * 0.38, 1.05, z), Vector3(x - cote * l * 0.38, 2.0, z)]), Fabrique.rond(0.028, 6), Vector3.BACK)
	f.pose = avant


func _couloir() -> void:
	var z0 := PlanCasino.PORTE_Z - 0.3
	var z1 := PlanCasino.COULOIR_Z
	var d := PlanCasino.COULOIR_DEMI
	for x: float in [-1.0, 1.0]:
		var t := PackedVector2Array([Vector2(d * x, z0), Vector2(d * x, (z0 + z1) * 0.5), Vector2(d * x, z1)])
		_bande("noir", t, 0.0, 3.9, 3, Vector2(0, z0))
		for y: float in [0.9, 3.5]:
			f.moulure("or", _hausser(_vers_centre(t, Vector2(0, z0), 0.03), y), Fabrique.rect(0.06, 0.07), Vector3.UP)
		for k in 2:
			var p := Vector3((d - 0.02) * x, 1.95, lerpf(z0, z1, 0.28 + 0.46 * k))
			f.pose = Transform3D(Basis(Vector3.UP, -x * PI * 0.5), p)
			_applique(Vector3.ZERO)
			f.pose = Transform3D.IDENTITY
		f.moulure("lumiere", _hausser(_vers_centre(t, Vector2(0, z0), 0.25), 3.82), Fabrique.rect(0.05, 0.05), Vector3.UP)
	_entre("platre", PackedVector2Array([Vector2(-d, z0), Vector2(d, z0)]), PackedVector2Array([Vector2(-d, z1), Vector2(d, z1)]), 3.9, Vector3.DOWN, 5)
	f.lampe(Vector3(0, 3.0, -14.6), CHAUD * 9.0, 6.0)


## Le salon rond du fond : baies sur la nuit étoilée, banquette de velours, coussins d'or.
func _salon_poker() -> void:
	var c := PlanCasino.SALON
	var r := PlanCasino.SALON_R
	var h := PlanCasino.SALON_H
	var a0 := asin(PlanCasino.COULOIR_DEMI / r)
	var tour_ := func(ray: float, de: float, a: float, n: int) -> PackedVector2Array:
		var t := PackedVector2Array()
		for i in n + 1:
			var g := lerpf(de, a, float(i) / n)
			t.append(c + Vector2(sin(g), cos(g)) * ray)
		return t
	var plein: PackedVector2Array = tour_.call(r, a0, TAU - a0, 48)
	_bande("noir", plein, 0.0, 0.95, 1, c)
	_bande("platre", plein, 3.55, h, 2, c)
	for y: float in [0.95, 3.55, h - 0.1]:
		f.moulure("or", _hausser(_vers_centre(plein, c, 0.04), y), Fabrique.rect(0.09, 0.09), Vector3.UP)
	f.moulure("lumiere", _hausser(_vers_centre(plein, c, 0.12), 3.68), Fabrique.rect(0.05, 0.05), Vector3.UP)
	var n := 14
	for k in n:
		var g0 := lerpf(a0, TAU - a0, float(k) / n)
		var g1 := lerpf(a0, TAU - a0, float(k + 1) / n)
		var baie: PackedVector2Array = tour_.call(r, g0, g1, 3)
		if k in [0, 1, n - 2, n - 1]:
			_bande("noir", baie, 0.95, 3.55, 2, c)
		else:
			_bande("nuit", baie, 0.95, 3.55, 2, c, false, false, true)
		var m := c + Vector2(sin(g0), cos(g0)) * (r - 0.04)
		f.boite("or", Vector3(m.x, 2.25, m.y), Vector3(0.09, 2.6, 0.09), 1.3)
	var bord: PackedVector2Array = tour_.call(r, 0.0, TAU, 48)
	var centre := PackedVector2Array()
	for i in bord.size():
		centre.append(c)
	_entre("platre", bord, centre, h, Vector3.DOWN, 5)
	var couronne: PackedVector2Array = tour_.call(2.6, 0.0, TAU - TAU / 40.0, 39)
	f.moulure("or", _hausser(couronne, h - 0.06), Fabrique.rect(0.16, 0.12), Vector3.UP, true)
	f.moulure("lumiere", _hausser(couronne, h - 0.14), Fabrique.rect(0.06, 0.04), Vector3.UP, true)
	f.lampe(Vector3(c.x, 3.4, c.y), CHAUD * 20.0, 8.0)
	for k in 6:
		var g := lerpf(1.2, TAU - 1.2, k / 5.0)
		f.lampe(Vector3(c.x + sin(g) * 4.6, 1.2, c.y + cos(g) * 4.6), CHAUD * 3.2, 3.4)
	# Banquette en arc, sous les baies.
	var nb := 13
	for i in nb:
		var g := lerpf(deg_to_rad(72.0), deg_to_rad(288.0), (i + 0.5) / nb)
		var b := Basis(Vector3.UP, g + PI)
		var p := Vector3(c.x + sin(g) * (r - 0.62), 0, c.y + cos(g) * (r - 0.62))
		var large := deg_to_rad(216.0) * (r - 0.62) / nb * 0.5
		_galbe("velours_rouge", p + Vector3(0, 0.38, 0), b, Vector3(large * 1.04, 0.12, 0.40), 0.38, 10, 6)
		_galbe("velours_rouge", p + b * Vector3(0, 0.70, -0.36), b * Basis(Vector3.RIGHT, -0.14), Vector3(large * 1.06, 0.28, 0.10), 0.42, 10, 6)
		f.pose = Transform3D(b, p)
		f.boite("noir", Vector3(0, 0.14, 0), Vector3(large * 2.0, 0.26, 0.70), 0.9)
		f.boite("or", Vector3(0, 0.05, 0.36), Vector3(large * 2.0, 0.05, 0.02), 1.0)
		f.pose = Transform3D.IDENTITY
		if i % 2 == 0:
			_coussin("etoffe_or", p + b * Vector3(0, 0.68, -0.20), b * Basis(Vector3.RIGHT, -0.3), 0.42)
	for g: float in [60.0, -60.0]:
		var q := c + Vector2(sin(deg_to_rad(g)), cos(deg_to_rad(g))) * (r - 0.7)
		_plante(Vector3(q.x, 0, q.y), 2.5, 1, 0.34)


# --- Lustre, enseignes, néons ------------------------------------------------------------------------------------------------------

## Lustre de cristal à étages ; `p` est sa pointe du bas, `t` sa taille (1 : 3,9 m de large).
func _lustre(p: Vector3, t: float, grand: bool) -> void:
	var etages: Array = [[0.46, 0.00, 0.26], [0.88, 0.20, 0.30], [1.28, 0.44, 0.36], [1.65, 0.74, 0.42], [1.98, 1.08, 0.50]]
	for i in etages.size():
		var e: Array = etages[i]
		var r := float(e[0]) * t
		var y := float(e[1]) * t
		var h := float(e[2]) * t
		var cotes := 14 + 8 * i if grand else 12
		f.tour("cristal", p, PackedVector2Array([Vector2(r * 0.80, y), Vector2(r * 0.95, y + h * 0.5), Vector2(r, y + h)]), cotes)
		f.tour("or", p, PackedVector2Array([Vector2(r * 1.00, y + h), Vector2(r * 1.05, y + h * 1.02), Vector2(r * 1.05, y + h * 1.12), Vector2(r * 0.98, y + h * 1.14)]), cotes)
		f.tour("or", p, PackedVector2Array([Vector2(r * 0.79, y - 0.01 * t), Vector2(r * 0.84, y), Vector2(r * 0.84, y + 0.03 * t)]), cotes)
		if grand:
			var n := 8 + 7 * i
			for k in n:
				var a := TAU * (k + 0.5 * (i % 2)) / n
				var q := p + Vector3(sin(a) * r * 1.07, y + h * 1.20, cos(a) * r * 1.07)
				f.ampoule(q, 0.22)
				f.moulure("or", PackedVector3Array([q + Vector3(0, -0.09, 0), q]), Fabrique.rond(0.012, 4), Vector3(cos(a), 0, -sin(a)))
	f.tour("cristal", p, PackedVector2Array([Vector2(0.30, 3.0) * t, Vector2(0.62, 2.55) * t, Vector2(1.10, 2.12) * t, Vector2(1.72, 1.94) * t]), 30 if grand else 12)
	f.tour("or", p, PackedVector2Array([Vector2(0.0, -0.22) * t, Vector2(0.09, -0.12) * t, Vector2(0.05, 0.0) * t, Vector2(0.16, 0.06) * t]), 10)
	f.tour("or", p, PackedVector2Array([Vector2(0.10, 2.9) * t, Vector2(0.34, 3.02) * t, Vector2(0.10, 3.2) * t]), 14)
	f.ampoule(p + Vector3(0, -0.10 * t, 0), 0.5 * t + 0.1)
	f.ampoule(p + Vector3(0, 1.0 * t, 0), 3.4 * t, Color(1.0, 0.50, 0.16) * 0.42)
	var fil := (PlanCasino.COUPOLE_H - p.y - 0.4 if grand else 1.2)
	f.moulure("or", PackedVector3Array([p + Vector3(0, 3.1 * t, 0), p + Vector3(0, maxf(fil, 3.3 * t), 0)]), Fabrique.rond(0.03, 6), Vector3.RIGHT)


func _enseigne() -> void:
	_enseigne_en(Transform3D(Basis.IDENTITY, PlanCasino.ENSEIGNE), 1.0)


## L'enseigne posée en `ou` ; `taille` : l'échelle déjà comprise dans `ou`, pour les ampoules et la lumière.
func _enseigne_en(ou: Transform3D, taille: float) -> void:
	var t := PlanCasino.ENSEIGNE_TAILLE
	var brut := PlanCasino.enseigne()
	var bord := PackedVector3Array()
	f.pose = ou
	var s := f.surface("enseigne_casino")
	var debut := s.v.size()
	for q in brut:
		f.sommet(s, Vector3(q.x * t.x, q.y * t.y, 0.06), Vector3.BACK, Vector2(q.x + 0.5, 0.5 - q.y))
		bord.append(Vector3(q.x * t.x, q.y * t.y, 0.05))
	f.sommet(s, Vector3(0, 0, 0.06), Vector3.BACK, Vector2(0.5, 0.5))
	for i in brut.size():
		f.carre(s, debut + i, debut + (i + 1) % brut.size(), debut + brut.size(), debut + brut.size())
	f.moulure("or", bord, Fabrique.rect(0.20, 0.30), Vector3.BACK, true)
	var gonfle := PackedVector3Array()
	for q in bord:
		gonfle.append(q + Vector3(0, 0, 0.18))
	gonfle.append(gonfle[0])
	f.guirlande(gonfle, 0.245 if taille > 0.8 else 0.36, 0.17 * sqrt(taille), 1.3 * taille)
	var rentre := PackedVector3Array()
	for q in bord:
		rentre.append(Vector3(q.x * 0.955, q.y * 0.90, 0.09))
	f.moulure("lumiere", rentre, Fabrique.rect(0.022, 0.02), Vector3.BACK, true)
	# Dos, couronne et câbles.
	var dos := f.surface("noir")
	var d2 := dos.v.size()
	for q in bord:
		f.sommet(dos, q + Vector3(0, 0, -0.18), Vector3.FORWARD, Vector2(q.x, q.y))
	f.sommet(dos, Vector3(0, 0, -0.13), Vector3.FORWARD, Vector2.ZERO)
	for i in bord.size():
		f.carre(dos, d2 + i, d2 + (i + 1) % bord.size(), d2 + bord.size(), d2 + bord.size())
	for x: float in [-1.0, 0.0, 1.0]:
		var y := t.y * 0.46 + (0.34 if x == 0.0 else 0.20)
		f.moulure("or", PackedVector3Array([Vector3(x * 0.34, t.y * 0.42, 0.06), Vector3(x * 0.42, y, 0.06), Vector3(x * 0.42 + 0.02, t.y * 0.42, 0.06)]), Fabrique.rond(0.035, 6), Vector3.BACK)
		f.ampoule(Vector3(x * 0.42, y + 0.05, 0.10), 0.30 * taille)
	f.ampoule(Vector3(0, -t.y * 0.43, 0.22), 0.5 * taille)
	for x: float in [-2.2, 2.2]:
		f.moulure("or", PackedVector3Array([Vector3(x, t.y * 0.36, 0), Vector3(x, 1.6, 0)]), Fabrique.rond(0.025, 5), Vector3.BACK)
	f.lampe(Vector3(0, 0, 1.2), CHAUD * 9.0 * taille, 6.0 * taille)
	f.lampe(Vector3(0, -1.6, 0.4), CHAUD * 6.0 * taille, 5.0 * taille)
	f.pose = Transform3D.IDENTITY


func _enseigne_bar() -> void:
	var c := Vector2(7.6, 6.0)
	var p := _vers_centre(PlanCasino.courbe(PlanCasino.COMPTOIR, 60), c, 0.30).slice(8, 52)
	# L'image, large de 3,7 m, se lit depuis l'arrivée ; le reste du bandeau garde son noir.
	var s := f.surface("enseigne_bar")
	var debut := s.v.size()
	_bande("enseigne_bar", p, 2.95, 3.84, 1, c, true)
	var milieu := 0.0
	var long := 0.0
	var proche := INF
	for i in p.size():
		long += p[i].distance_to(p[i - 1]) if i > 0 else 0.0
		if p[i].distance_to(Vector2(3.95, 6.7)) < proche:
			proche = p[i].distance_to(Vector2(3.95, 6.7))
			milieu = long
	for i in range(debut, s.v.size()):
		s.uv[i] = Vector2(clampf((s.uv[i].x - milieu) / 3.7 + 0.45, 0.004, 0.996), 0.02 if s.v[i].y > 3.4 else 0.97)
	_bande("noir", _vers_centre(p, c, 0.10), 2.95, 3.84, 1, c)
	var dehors := _vers_centre(p, c, -0.03)
	for y: float in [2.93, 3.86]:
		f.moulure("or", _hausser(p, y), Fabrique.rect(0.16, 0.05), Vector3.UP)
		f.moulure("lumiere", _hausser(dehors, y), Fabrique.rect(0.07, 0.045), Vector3.UP)
	_entre("noir", p, _vers_centre(p, c, 0.9), 3.86, Vector3.DOWN)
	for i in range(3, p.size(), 9):
		var q := p[i]
		f.moulure("or", PackedVector3Array([Vector3(q.x, 3.88, q.y), Vector3(q.x, PlanCasino.SOFFITE, q.y)]), Fabrique.rond(0.02, 5), Vector3.RIGHT)
	for i in range(2, p.size(), 8):               # globes suspendus
		var q := _vers_centre(p, c, 0.05)[i]
		var o := Vector3(q.x, 2.36, q.y)
		f.moulure("or", PackedVector3Array([o + Vector3(0, 0.15, 0), Vector3(q.x, 2.95, q.y)]), Fabrique.rond(0.010, 4), Vector3.RIGHT)
		f.tour("vitre_lampe", o, PackedVector2Array([Vector2(0.02, -0.11), Vector2(0.08, -0.08), Vector2(0.105, 0.0), Vector2(0.08, 0.08), Vector2(0.04, 0.13)]), 10, true)
		for k in 5:
			var a := TAU * k / 5.0
			var g := PackedVector3Array()
			for j in 7:
				var e := lerpf(-1.4, 1.4, j / 6.0)
				g.append(o + Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e)) * 0.135)
			f.moulure("or", g, Fabrique.rond(0.007, 3), Vector3(cos(a), 0, -sin(a)))
		f.ampoule(o, 0.42)
		f.lampe(o + Vector3(0, -0.15, 0), CHAUD * 4.2, 3.6)


func _banniere() -> void:
	for b: Array in [[Vector3(-5.80, 4.32, 5.0), 12.0], [Vector3(6.6, 5.3, 12.4), -30.0]]:
		f.pose = Transform3D(Basis(Vector3.UP, deg_to_rad(b[1])), b[0])
		f.moulure("or", PackedVector3Array([Vector3(-0.62, 0.04, 0), Vector3(0.62, 0.04, 0)]), Fabrique.rond(0.035, 6), Vector3.UP)
		for x: float in [-0.64, 0.64]:
			f.tour("or", Vector3(x, 0, 0), PackedVector2Array([Vector2(0, -0.04), Vector2(0.06, 0.04), Vector2(0, 0.12)]), 8)
		f.moulure("or", PackedVector3Array([Vector3(0, 0.05, 0), Vector3(0, 1.3, 0)]), Fabrique.rond(0.02, 5), Vector3.BACK)
		f.etoffe(Vector3(-0.46, 0, 0.02), Vector3(0.46, 0, 0.02), 2.35, Vector3.BACK)
		f.lampe(Vector3(0, -1.2, 1.2), CHAUD * 4.0, 3.6)
		f.pose = Transform3D.IDENTITY


func _neons() -> void:
	for n in PlanCasino.NEONS:
		var b := Basis.from_euler(Vector3(deg_to_rad(n[3]), deg_to_rad(n[2]), 0.10))
		_panneau("neon", n[0], b, n[1], n[1], 0, 1, 0, 1, 1.15)
		f.lampe((n[0] as Vector3) + b.z * 0.5, CHAUD * 2.8 * float(n[1]), 2.6)


# --- Le bar -------------------------------------------------------------------------------------------------------------------------

func _bar() -> void:
	var c := Vector2(7.6, 6.0)
	var p := PlanCasino.courbe(PlanCasino.COMPTOIR, 64)
	var h := PlanCasino.COMPTOIR_H
	_bande("noir", p, 0.0, 0.11, 1, c, true)
	_bande("onyx", _vers_centre(p, c, 0.05), 0.11, h - 0.08, 6, c, true, true)
	f.moulure("lumiere", _hausser(_vers_centre(p, c, -0.005), 0.125), Fabrique.rect(0.05, 0.03), Vector3.UP)
	f.moulure("or", _hausser(p, 0.095), Fabrique.rect(0.06, 0.03), Vector3.UP)
	f.moulure("lumiere", _hausser(_vers_centre(p, c, 0.0), h - 0.105), Fabrique.rect(0.05, 0.035), Vector3.UP)
	var bord := _vers_centre(p, c, -0.20)
	var fond := _vers_centre(p, c, PlanCasino.COMPTOIR_FOND)
	_entre("comptoir", bord, fond, h, Vector3.UP, 3)
	_bande("comptoir", bord, h - 0.075, h, 1, c, true)
	_entre("comptoir", bord, _vers_centre(p, c, 0.06), h - 0.075, Vector3.DOWN, 1)
	f.moulure("or", _hausser(bord, h - 0.078), Fabrique.rect(0.03, 0.02), Vector3.UP)
	_bande("noir", fond, 0.0, h, 1, c)
	for i in range(2, p.size(), 5):
		var q := _vers_centre(p, c, -0.45)[i]
		f.lampe(Vector3(q.x, 0.35, q.y), CHAUD * 3.6, 2.8)
		f.lampe(Vector3(q.x, 1.9, q.y), CHAUD * 1.8, 2.8)
	for t in PlanCasino.TABOURETS:
		var mieux := p[0]
		for q in p:
			if q.distance_to(t) < mieux.distance_to(t):
				mieux = q
		var d := mieux - t
		_siege(Vector3(t.x, 0, t.y), atan2(d.x, d.y), 0.80, true)
	for i in 9:                          # verres et cocktails
		var q := _vers_centre(p, c, 0.12 + 0.10 * (i % 2))[8 + i * 5]
		_cocktail(Vector3(q.x, h, q.y), i)
	_etageres()
	for q: Vector2 in [Vector2(5.0, 3.42), Vector2(5.7, 9.05)]:      # bouquets sur le comptoir
		f.tour("cristal", Vector3(q.x, h, q.y), PackedVector2Array([Vector2(0.07, 0), Vector2(0.09, 0.22)]), 8)
		_plante(Vector3(q.x, h + 0.16, q.y), 0.62, 2, 0.0)


func _cocktail(p: Vector3, k: int) -> void:
	var ton: String = ["boisson_or", "boisson_rose", "boisson_or", "boisson_verte"][k % 4]
	if k % 3 == 0:
		f.tour(ton, p, PackedVector2Array([Vector2(0.035, 0.01), Vector2(0.042, 0.17)]), 8)
		f.moulure("or", PackedVector3Array([p + Vector3(0.01, 0.02, 0), p + Vector3(0.05, 0.25, 0.01)]), Fabrique.rond(0.004, 3), Vector3.BACK)
	else:
		f.tour("or", p, PackedVector2Array([Vector2(0.040, 0.0), Vector2(0.008, 0.012), Vector2(0.006, 0.10)]), 8)
		f.tour(ton, p, PackedVector2Array([Vector2(0.006, 0.10), Vector2(0.050, 0.15), Vector2(0.058, 0.20)]), 10, true)
	f.ampoule(p + Vector3(0, 0.13, 0), 0.10, Color(1.0, 0.6, 0.3) * 0.6)


## Le mur des bouteilles : quatre arches rétroéclairées, une violette, les autres ambrées.
func _etageres() -> void:
	var c := Vector2(5.4, 5.2)
	var t := PlanCasino.courbe(PlanCasino.ETAGERES, 5)
	for k in 4:
		var a := t[k]
		var b := t[k + 1]
		var l := a.distance_to(b)
		var m := (a + b) * 0.5
		var n := (b - a).normalized().orthogonal()
		if n.dot(c - m) < 0.0:
			n = -n
		f.pose = Transform3D(Basis(Vector3.UP, atan2(n.x, n.y)), Vector3(m.x, 0, m.y))
		var o := Fabrique.ouverture(0.0, l * 0.42, 1.0, 2.35, 0.62)
		f.mur("noir", -l * 0.52, l * 0.52, 0.0, func(_x: float) -> float: return 3.6, [o], 0.0, 0.36, 1.2)
		f.moulure("or", Fabrique.contour(o, 0.04, 0.03), Fabrique.rect(0.07, 0.07), Vector3.BACK)
		f.moulure("lumiere", Fabrique.contour(o, 0.11, 0.02), Fabrique.rect(0.02, 0.03), Vector3.BACK)
		var fond: String = "lueur_violette" if k == 0 else "lueur_ambre"
		f.vitrail(fond, o, -0.33)
		f.boite("comptoir", Vector3(0, 0.97, 0.12), Vector3(l * 1.02, 0.06, 0.42), 1.0)
		for e in 3:
			var y := 1.02 + 0.56 * e
			var large := l * 0.40 if e < 2 else l * 0.34
			if e > 0:
				f.boite("or", Vector3(0, y - 0.02, -0.17), Vector3(large * 2.05, 0.025, 0.30), 1.0, true)
				f.boite("lumiere", Vector3(0, y - 0.035, -0.02), Vector3(large * 2.0, 0.012, 0.015), 4.0, true)
			var nb := int(large * 2.0 / 0.135)
			for i in nb:
				if alea.randf() < 0.08:
					continue
				var q := alea.randi() % 8
				var ht := alea.randf_range(0.36, 0.46)
				_panneau("bouteilles", Vector3(lerpf(-large, large, (i + 0.5) / nb), y + ht * 0.5, -0.17 + 0.05 * (i % 2)), Basis.IDENTITY, ht * 0.5, ht, q / 8.0, (q + 1) / 8.0, 0.0, 1.0)
		var teinte := MAUVE * 3.0 if k == 0 else CHAUD * 4.4
		f.lampe(Vector3(0, 1.9, 0.5), teinte, 3.6)
		f.pose = Transform3D.IDENTITY


# --- Sièges -----------------------------------------------------------------------------------------------------------------------

## Fauteuil en coquille ou tabouret de bar en velours orange, papillon brodé dans le dos. Il regarde vers +Z.
func _siege(p: Vector3, lacet: float, assise: float, haut: bool) -> void:
	var avant := f.pose
	f.pose = avant * Transform3D(Basis(Vector3.UP, lacet), p)
	var r := 0.215 if haut else 0.27
	var h := 0.31 if haut else 0.55
	var ouvre := deg_to_rad(80.0 if haut else 112.0)
	_galbe("velours", Vector3(0, assise - 0.055, 0.015), Basis.IDENTITY, Vector3(r + 0.015, 0.07, r + 0.015), 0.62, 16, 6)
	var forme := func(u: float, v: float) -> Vector3:
		var a := lerpf(-ouvre, ouvre, u)
		var bout := absf(u * 2.0 - 1.0)
		var ht := assise + lerpf(h, h * (0.35 if not haut else 0.55), smoothstep(0.25, 1.0, bout))
		var profil: Array[Vector2] = [Vector2(0.0, assise - 0.05), Vector2(0.012, lerpf(assise, ht, 0.5)), Vector2(0.03, ht - 0.025), Vector2(0.055, ht), Vector2(0.085, ht - 0.03), Vector2(0.072, lerpf(assise, ht, 0.45)), Vector2(0.045, assise - 0.09)]
		var x := v * 6.0
		var i := mini(int(x), 5)
		var q := profil[i].lerp(profil[i + 1], x - i)
		var ray := r + 0.01 + q.x + 0.05 * (q.y - assise)
		return Vector3(sin(a) * ray, q.y, -cos(a) * ray)
	_coque_lisse("velours", forme, 14, 6)
	# Broderie au dos.
	var s := f.surface("neon")
	var debut := s.v.size()
	var demi := deg_to_rad(38.0 if haut else 36.0)
	for i in 7:
		for j in 2:
			var a := lerpf(-demi, demi, i / 6.0)
			var y := assise + h * (0.10 if j == 0 else 0.92)
			var ray := r + 0.088 + 0.05 * (y - assise)
			f.sommet(s, Vector3(sin(a) * ray, y, -cos(a) * ray), Vector3(sin(a), 0, -cos(a)), Vector2(1.0 - i / 6.0, 1.0 - j))
			s.uv2[s.uv2.size() - 1] = Vector2(0.62, 0)
	for i in 6:
		var k := debut + i * 2
		f.carre(s, k, k + 2, k + 3, k + 1)
	for k in 4:
		var a := PI * 0.25 + PI * 0.5 * k
		var d := Vector3(sin(a), 0, cos(a))
		var ec := r * (0.72 if haut else 0.80)
		f.moulure("cuir", PackedVector3Array([d * ec + Vector3(0, assise - 0.09, 0), d * (ec + (0.10 if haut else 0.03))]), Fabrique.rect(0.032, 0.032), Vector3(cos(a), 0, -sin(a)))
		f.moulure("or", PackedVector3Array([d * (ec + (0.09 if haut else 0.028)) + Vector3(0, 0.07, 0), d * (ec + (0.10 if haut else 0.03))]), Fabrique.rect(0.036, 0.036), Vector3(cos(a), 0, -sin(a)))
	if haut:
		var anneau := PackedVector3Array()
		for k in 4:
			var a := PI * 0.25 + PI * 0.5 * k
			anneau.append(Vector3(sin(a), 0, cos(a)) * (r * 0.72 + 0.068) + Vector3(0, 0.26, 0))
		f.moulure("or", anneau, Fabrique.rect(0.022, 0.022), Vector3.UP, true)
	f.pose = avant


## Grille dont toutes les faces regardent du côté extérieur de sa propre courbure (coquilles, dossiers).
func _coque_lisse(m: String, forme: Callable, nu: int, nv: int) -> void:
	var s := f.surface(m)
	var debut := s.v.size()
	for j in nv + 1:
		for i in nu + 1:
			var u := float(i) / nu
			var v := float(j) / nv
			var du: Vector3 = forme.call(minf(u + 0.01, 1.0), v) - forme.call(maxf(u - 0.01, 0.0), v)
			var dv: Vector3 = forme.call(u, minf(v + 0.02, 1.0)) - forme.call(u, maxf(v - 0.02, 0.0))
			f.sommet(s, forme.call(u, v), dv.cross(du).normalized(), Vector2(u, 0.5))
	var milieu := debut + nu / 2                       # la face du dedans, au milieu, regarde vers l'avant
	var avant := (f.pose.basis * Vector3.BACK).normalized()
	if s.n[milieu].dot(avant) < 0.0:
		for i in range(debut, s.n.size()):
			s.n[i] = -s.n[i]
	for j in nv:
		for i in nu:
			var k := debut + j * (nu + 1) + i
			f.carre(s, k, k + 1, k + nu + 2, k + nu + 1)


# --- Tables --------------------------------------------------------------------------------------------------------------------------

func _tour_table(t: Dictionary, y: float, retrait: float, n := 64) -> PackedVector3Array:
	var r := PackedVector3Array()
	for i in n:
		var p := PlanCasino.bord_table(t, TAU * i / n)
		var l := maxf(p.length(), 0.001)
		p *= (l - retrait) / l
		r.append(Vector3(p.x, y, p.y))
	return r


func _table(t: Dictionary) -> void:
	var h := PlanCasino.TABLE_H
	var a: float = t["a"]
	var b: float = t["b"]
	f.pose = Transform3D(Basis(Vector3.UP, PlanCasino.lacet_table(t)), Vector3(t["x"], 0, t["z"]))
	# Le feutre : l'image couvre tout le rectangle de la table.
	var m: String = "feutre_" + str(t["jeu"])
	var s := f.surface(m)
	var debut := s.v.size()
	f.nappe(m, func(u: float, v: float) -> Vector3:
		var p := PlanCasino.bord_table(t, u * TAU, v * 0.965)
		return Vector3(p.x, h, p.y), 48, 6, Vector2.ONE, Vector3.UP)
	for i in range(debut, s.v.size()):
		var q := f.pose.affine_inverse() * s.v[i]
		s.uv[i] = Vector2(q.x / (2.0 * a) + 0.5, q.z / (2.0 * b) + 0.5)
	# Accoudoir de cuir, large bord de cuivre, filets d'or.
	f.moulure("cuir", _tour_table(t, h + 0.012, 0.055), PackedVector2Array([Vector2(-0.06, -0.03), Vector2(0.06, -0.03), Vector2(0.05, 0.022), Vector2(0.0, 0.036), Vector2(-0.05, 0.018)]), Vector3.UP, true)
	f.moulure("cuivre", _tour_table(t, h - 0.03, -0.035), PackedVector2Array([Vector2(-0.075, -0.075), Vector2(0.075, -0.075), Vector2(0.075, 0.055), Vector2(-0.055, 0.045), Vector2(-0.085, -0.01)]), Vector3.UP, true)
	f.moulure("or", _tour_table(t, h - 0.108, -0.06), Fabrique.rect(0.05, 0.02), Vector3.UP, true)
	# Jupe de laque noire à baguettes d'or.
	var jupe := PackedVector2Array()
	for q in _tour_table(t, 0.0, 0.30, 49):
		jupe.append(Vector2(q.x, q.z))
	jupe[48] = jupe[0]
	_bande("noir", jupe, 0.06, h - 0.09, 1, Vector2.ZERO, true)
	var tr := _tour_table(t, 0.0, 0.292, 40)
	for q in tr:
		f.moulure("or", PackedVector3Array([q + Vector3(0, 0.08, 0), q + Vector3(0, h - 0.10, 0)]), Fabrique.rect(0.014, 0.014), q.normalized())
	f.moulure("or", _tour_table(t, 0.05, 0.27), Fabrique.rect(0.06, 0.08), Vector3.UP, true)
	f.moulure("lumiere", _tour_table(t, h - 0.12, 0.26), Fabrique.rect(0.02, 0.02), Vector3.UP, true)
	f.lampe(Vector3(0, 1.75, 0), Color(1.0, 0.72, 0.46) * 7.0, 3.4)
	for k in 6:
		var q := _tour_table(t, 0.45, -0.25, 6)[k]
		f.lampe(q, CHAUD * 1.4, 1.8)
	if not t.get("debout", false):
		for d: float in t["places"]:
			var q := PlanCasino.autour(t, d)
			var avant := f.pose
			f.pose = Transform3D.IDENTITY
			_siege(Vector3(q.x, 0, q.y), deg_to_rad(q.z), 0.47, false)
			f.pose = avant
	_garnir(t)
	f.pose = Transform3D.IDENTITY


## Ce qui est posé sur la table : piles de jetons, lanternes, sabot, cylindre.
func _garnir(t: Dictionary) -> void:
	var h := PlanCasino.TABLE_H
	var croupier := deg_to_rad(t["croupier"])
	match t["jeu"]:
		"blackjack":
			for i in 7:                                # le râtelier du croupier, le long du bord du fond
				_pile(_vers(t, 198.0 + 5.6 * i, 0.86, h), [2, 2, 0, 1, 1, 3, 3][i], 9)
			for i in 4:
				_pile(_vers(t, 26.0 - 8.5 * i, 0.80, h), [0, 2, 1, 1][i], [10, 9, 8, 7][i])
			_pile(_vers(t, 330.0, 0.80, h), 0, 7)
			_pile(_vers(t, 131.0, 0.84, h), 5, 7)
			for d: float in [116.0, 196.0]:
				_petite_lanterne(_vers(t, d, 0.965, h + 0.02), 0.33)
			_sabot_cartes(_vers(t, 292.0, 0.72, h), croupier)
		"roulette":
			var c := Vector3(PlanCasino.CYLINDRE.x, h, PlanCasino.CYLINDRE.y)
			var r := PlanCasino.CYLINDRE_R
			f.tour("bois_verni", c, PackedVector2Array([Vector2(r + 0.10, 0.0), Vector2(r + 0.10, 0.09), Vector2(r + 0.06, 0.12), Vector2(r + 0.01, 0.11), Vector2(r - 0.02, 0.045)]), 40, true)
			f.tour("or", c, PackedVector2Array([Vector2(r + 0.108, 0.02), Vector2(r + 0.108, 0.04)]), 40)
			var avant := f.section
			f.section = "cylindre"
			_disque_image("cylindre", c + Vector3(0, 0.055, 0), Vector3.UP, r)
			f.tour("or", c + Vector3(0, 0.055, 0), PackedVector2Array([Vector2(0.075, 0), Vector2(0.05, 0.03), Vector2(0.018, 0.06), Vector2(0.026, 0.12), Vector2(0.012, 0.15), Vector2(0.02, 0.175), Vector2(0.0, 0.20)]), 12, true)
			for k in 4:
				var a := PI * 0.5 * k
				f.moulure("or", PackedVector3Array([c + Vector3(0, 0.145, 0), c + Vector3(sin(a) * 0.10, 0.15, cos(a) * 0.10)]), Fabrique.rond(0.008, 5), Vector3.UP)
			f.section = avant
			for i in 8:
				_pile(Vector3(-0.42 + 0.062 * (i % 4), h, -0.72 + 0.066 * (i / 4)), i % 6, 6 + i % 4)
			_petite_lanterne(Vector3(-1.32, h + 0.02, 0.62), 0.28)
		"baccara":
			for i in 8:
				_pile(Vector3(-0.27 + 0.076 * i, h, -0.77), i % 6, 9)
			_sabot_cartes(Vector3(-0.92, h, -0.42), 0.5)
			for x: float in [-1.12, 1.12]:
				_petite_lanterne(Vector3(x, h + 0.02, -0.50), 0.28)
		"des":
			f.moulure("cuivre", _tour_table(t, h + 0.08, 0.03), Fabrique.rect(0.05, 0.16), Vector3.UP, true)
			f.moulure("cuir", _tour_table(t, h + 0.175, 0.03), Fabrique.rect(0.11, 0.05), Vector3.UP, true)
			f.moulure("lumiere", _tour_table(t, h + 0.02, 0.065), Fabrique.rect(0.015, 0.02), Vector3.UP, true)
			for i in 6:
				_pile(Vector3(-0.20 + 0.078 * i, h, -0.62), i, 8)
		"poker":
			for i in 5:
				_pile(Vector3(-0.17 + 0.078 * i, h, -0.74), i, 9)
			_sabot_cartes(Vector3(0.42, h, -0.70), -0.4)


## Un point de la table, dans son repère : angle en degrés, part du rayon.
func _vers(t: Dictionary, degres: float, part: float, y: float) -> Vector3:
	var p := PlanCasino.bord_table(t, deg_to_rad(degres), part)
	return Vector3(p.x, y, p.y)


## Pile de `n` jetons ; `ton` : 0 rouge, 1 or, 2 noir, 3 vert, 4 violet, 5 rose.
func _pile(p: Vector3, ton: int, n: int) -> void:
	var s := f.surface("jeton")
	var r := 0.031
	var e := 0.0105
	for k in n:
		var o := p + Vector3(alea.randf_range(-0.0018, 0.0018), e * k, alea.randf_range(-0.0018, 0.0018))
		var tourne := alea.randf() * TAU
		var debut := s.v.size()
		for i in 13:
			var a := TAU * i / 12.0
			var d := Vector3(sin(a), 0, cos(a))
			for j in 2:
				f.sommet(s, o + d * r + Vector3(0, e * 0.96 * j, 0), d, Vector2(i / 12.0 + tourne, j))
				s.uv2[s.uv2.size() - 1] = Vector2(0, ton)
		for i in 12:
			f.carre(s, debut + i * 2, debut + i * 2 + 2, debut + i * 2 + 3, debut + i * 2 + 1)
	var haut := s.v.size()
	var c := p + Vector3(0, e * n, 0)
	f.sommet(s, c, Vector3.UP, Vector2.ZERO)
	s.uv2[haut] = Vector2(1, ton)
	for i in 13:
		var a := TAU * i / 12.0
		f.sommet(s, c + Vector3(sin(a), 0, cos(a)) * r, Vector3.UP, Vector2(sin(a), cos(a)))
		s.uv2[s.uv2.size() - 1] = Vector2(1, ton)
	for i in 12:
		f.carre(s, haut + 1 + i, haut + 2 + i, haut, haut)


func _petite_lanterne(p: Vector3, t: float) -> void:
	var avant := f.pose
	var q := avant * p
	_lanterne(q, t, 0.3)
	f.pose = avant


func _sabot_cartes(p: Vector3, lacet: float) -> void:
	var avant := f.pose
	f.pose = avant * Transform3D(Basis(Vector3.UP, lacet), p)
	f.boite("cuir", Vector3(0, 0.055, 0), Vector3(0.12, 0.11, 0.24), 1.0)
	f.boite("or", Vector3(0, 0.113, 0), Vector3(0.125, 0.008, 0.245), 1.0)
	f.boite("or", Vector3(0, 0.03, 0.123), Vector3(0.10, 0.05, 0.006), 1.0)
	f.pose = avant


## Disque portant une image ; il regarde vers `n` (haut ou devant).
func _disque_image(m: String, c: Vector3, n: Vector3, r: float, cotes := 48) -> void:
	var s := f.surface(m)
	var o := s.v.size()
	var bas := Vector3.BACK if n == Vector3.UP else Vector3.DOWN
	for k in 5:
		for i in cotes + 1:
			var a := TAU * i / cotes
			var q := Vector2(sin(a), cos(a)) * k / 4.0
			f.sommet(s, c + Vector3.RIGHT * q.x * r + bas * q.y * r, n, Vector2(0.5, 0.5) + q * 0.5)
	for k in 4:
		for i in cotes:
			var g := o + k * (cotes + 1) + i
			f.carre(s, g, g + 1, g + cotes + 2, g + cotes + 1)


# --- Roue de la fortune et machines ---------------------------------------------------------------------------------------------------

func _roue(t: Dictionary) -> void:
	f.pose = Transform3D(Basis(Vector3.UP, PlanCasino.lacet_table(t)), Vector3(t["x"], 0, t["z"]))
	var h := PlanCasino.ROUE_H
	var r := PlanCasino.ROUE_R
	f.boite("noir", Vector3(0, 0.26, 0), Vector3(1.75, 0.52, 0.66), 0.6)
	f.boite("or", Vector3(0, 0.54, 0), Vector3(1.82, 0.05, 0.72), 1.0)
	f.boite("or", Vector3(0, 0.03, 0), Vector3(1.82, 0.06, 0.72), 1.0)
	_cadre_or(Vector3(0, 0.27, 0.335), Basis.IDENTITY, 1.5, 0.34, 0.022)
	_panneau("neon", Vector3(0, 0.29, 0.342), Basis.IDENTITY, 0.44, 0.44, 0, 1, 0, 1, 0.9)
	for x: float in [-1.0, 1.0]:
		f.moulure("laque", PackedVector3Array([Vector3(x * 0.72, 0.55, -0.16), Vector3(x * 0.38, 1.1, -0.16), Vector3(x * 0.10, h, -0.16)]), Fabrique.rect(0.12, 0.10), Vector3.BACK)
	f.tour("or", Vector3(0, h - 0.1, -0.16), PackedVector2Array([Vector2(0.15, 0), Vector2(0.15, 0.2)]), 12)
	var bord := PackedVector3Array()
	var lampes := PackedVector3Array()
	for i in 49:
		var a := TAU * i / 48.0
		lampes.append(Vector3(sin(a) * (r + 0.10), h + cos(a) * (r + 0.10), 0.05))
		if i < 48:
			bord.append(Vector3(sin(a) * (r + 0.07), h + cos(a) * (r + 0.07), -0.01))
	f.moulure("or", bord, Fabrique.rect(0.12, 0.14), Vector3.BACK, true)
	f.guirlande(lampes, 0.27, 0.13, 0.7)
	f.moulure("or", PackedVector3Array([Vector3(0, h + r + 0.24, 0.10), Vector3(0, h + r - 0.10, 0.10)]), PackedVector2Array([Vector2(-0.07, -0.02), Vector2(0.07, -0.02), Vector2(0.0, 0.03)]), Vector3.BACK, false, PackedFloat32Array([1.0, 0.15]))
	f.ampoule(Vector3(0, h + r + 0.24, 0.12), 0.35)
	for x: float in [-1.0, 1.0]:
		f.moulure("or", PackedVector3Array([Vector3(0, h + r + 0.20, 0.04), Vector3(x * 0.16, h + r + 0.36, 0.04), Vector3(x * 0.20, h + r + 0.18, 0.04)]), Fabrique.rond(0.025, 5), Vector3.BACK)
	f.lampe(Vector3(0, h, 1.0), Color(1.0, 0.60, 0.40) * 5.0, 3.0)
	f.section = "disque"
	_disque_image("roue_fortune", Vector3(0, h, 0.05), Vector3.BACK, r)
	f.tour("or", Vector3(0, h, 0.05), PackedVector2Array([Vector2(0.02, 0.0), Vector2(0.02, 0.01)]), 6)
	f.pose = Transform3D.IDENTITY


func _machine(m: Vector3) -> void:
	f.pose = Transform3D(Basis(Vector3.UP, deg_to_rad(m.z)), Vector3(m.x, 0, m.y))
	var l := 0.86
	f.boite("noir", Vector3(0, 0.50, -0.05), Vector3(l, 1.0, 0.66), 0.7)
	f.boite("noir", Vector3(0, 1.62, -0.12), Vector3(l, 1.34, 0.50), 0.7)
	f.boite("or", Vector3(0, 0.03, -0.05), Vector3(l + 0.05, 0.06, 0.72), 1.0)
	f.boite("or", Vector3(0, 2.305, -0.12), Vector3(l + 0.05, 0.04, 0.55), 1.0)
	_panneau("machine", Vector3(0, 0.42, 0.283), Basis.IDENTITY, l - 0.06, 0.62, 0.06, 0.94, 0.685, 0.965)
	var pupitre := Basis(Vector3.RIGHT, -0.95)
	_panneau("machine", Vector3(0, 0.945, 0.20), pupitre, l - 0.04, 0.32, 0.03, 0.97, 0.600, 0.690)
	f.boite("noir", Vector3(0, 0.80, 0.27), Vector3(l, 0.14, 0.10), 1.0)
	f.moulure("lumiere", PackedVector3Array([Vector3(-l * 0.5, 0.875, 0.325), Vector3(l * 0.5, 0.875, 0.325)]), Fabrique.rect(0.02, 0.02), Vector3.UP)
	_panneau("machine", Vector3(0, 1.41, 0.135), Basis.IDENTITY, l - 0.06, 0.70, 0.04, 0.96, 0.235, 0.605)
	_panneau("machine", Vector3(0, 2.02, 0.135), Basis.IDENTITY, l - 0.06, 0.46, 0.04, 0.96, 0.015, 0.220)
	_cadre_or(Vector3(0, 1.41, 0.14), Basis.IDENTITY, l - 0.03, 0.74, 0.03)
	_cadre_or(Vector3(0, 2.02, 0.14), Basis.IDENTITY, l - 0.03, 0.50, 0.03)
	for x: float in [-1.0, 1.0]:
		f.moulure("lumiere_violette", PackedVector3Array([Vector3(x * (l * 0.5 + 0.004), 1.0, 0.12), Vector3(x * (l * 0.5 + 0.004), 2.28, 0.12)]), Fabrique.rect(0.02, 0.02), Vector3.BACK)
		f.moulure("lumiere_violette", PackedVector3Array([Vector3(x * (l * 0.5 + 0.004), 0.08, 0.275), Vector3(x * (l * 0.5 + 0.004), 0.74, 0.275)]), Fabrique.rect(0.02, 0.02), Vector3.BACK)
	f.moulure("or", PackedVector3Array([Vector3(l * 0.5 + 0.02, 1.0, 0.0), Vector3(l * 0.5 + 0.09, 1.02, 0.02), Vector3(l * 0.5 + 0.10, 1.42, 0.06)]), Fabrique.rond(0.016, 6), Vector3.BACK)
	_galbe("velours_rouge", Vector3(l * 0.5 + 0.10, 1.46, 0.06), Basis.IDENTITY, Vector3.ONE * 0.045, 1.0, 10, 6)
	f.ampoule(Vector3(0, 2.36, 0.10), 0.35)
	for x: float in [-0.3, 0.3]:
		f.ampoule(Vector3(x, 2.31, 0.14), 0.16)
	f.lampe(Vector3(0, 1.5, 0.9), MAUVE * 3.4, 2.8)
	f.lampe(Vector3(0, 2.2, 0.7), CHAUD * 2.6, 2.4)
	f.pose = Transform3D.IDENTITY


# --- Coin de la cascade ----------------------------------------------------------------------------------------------------------------

func _canape_rouge() -> void:
	var p := PlanCasino.CANAPE
	f.pose = Transform3D(Basis(Vector3.UP, deg_to_rad(p.z)), Vector3(p.x, 0, p.y))
	f.boite("noir", Vector3(0, 0.10, 0), Vector3(3.2, 0.14, 0.86), 0.7)
	f.pose = Transform3D.IDENTITY
	var b := Basis(Vector3.UP, deg_to_rad(p.z))
	var o := Vector3(p.x, 0, p.y)
	for i in 4:
		var x := (i - 1.5) * 0.76
		_galbe("velours_rouge", o + b * Vector3(x, 0.36, 0.06), b, Vector3(0.39, 0.13, 0.46), 0.34, 12, 8)
		_galbe("velours_rouge", o + b * Vector3(x, 0.74, -0.34), b * Basis(Vector3.RIGHT, -0.16), Vector3(0.39, 0.30, 0.15), 0.42, 12, 8)
	for x: float in [-1.66, 1.66]:
		_galbe("velours_rouge", o + b * Vector3(x, 0.42, 0.0), b, Vector3(0.17, 0.36, 0.50), 0.36, 12, 8)
	for q: Array in [[-1.25, 0.12], [0.55, -0.1], [1.05, 0.2], [1.36, -0.16]]:
		_coussin("etoffe_or", o + b * Vector3(q[0], 0.70, -0.08), b * Basis(Vector3.RIGHT, -0.35) * Basis(Vector3.BACK, q[1]), 0.46)
	# Table basse de marbre, bougies.
	var t := o + b * Vector3(0.1, 0, 1.25)
	f.tour("or", t, PackedVector2Array([Vector2(0.34, 0), Vector2(0.28, 0.04), Vector2(0.06, 0.10), Vector2(0.06, 0.34), Vector2(0.30, 0.40)]), 14)
	f.tour("noir", t, PackedVector2Array([Vector2(0.56, 0.40), Vector2(0.58, 0.43), Vector2(0.56, 0.46), Vector2(0.0, 0.46)]), 28)
	_lanterne(t + Vector3(0, 0.46, 0), 0.36, 0.4)
	f.lampe(o + b * Vector3(0, 1.6, 1.4), CHAUD * 6.0, 4.0)
	# Rochers de la cascade.
	var c := PlanCasino.CASCADE
	for k in 64:
		var u := alea.randf_range(-1.0, 1.0)
		var y := alea.randf_range(0.0, 3.5)
		var bord := absf(u) > 0.42
		var q := Vector2(c.x - 0.55, c.y - 0.35) + Vector2(0.62, -0.78) * u * 2.1 + Vector2(0.78, 0.62) * (0.55 - y * 0.16 + (0.25 if bord else -0.15))
		var r := alea.randf_range(0.26, 0.58)
		_galbe("roche", Vector3(q.x, y, q.y), Basis(Vector3.UP, alea.randf() * TAU), Vector3(r * 1.2, r * 0.8, r), 0.85, 8, 6, 0.14)
	for k in 12:                          # la margelle du petit bassin
		var a := lerpf(-1.9, 1.7, k / 11.0) + 0.9
		_galbe("roche", Vector3(c.x + 0.45 + sin(a) * 1.35, 0.10, c.y + 0.35 + cos(a) * 1.35), Basis(Vector3.UP, a), Vector3(0.30, 0.17, 0.20), 0.8, 8, 5, 0.12)
	f.lampe(Vector3(c.x + 1.2, 1.0, c.y + 0.9), MAUVE * 9.0, 5.0)
	f.lampe(Vector3(c.x + 0.9, 3.0, c.y + 0.7), MAUVE * 7.0, 4.0)
	f.lampe(Vector3(c.x + 0.6, 3.9, c.y + 0.5), CHAUD * 4.0, 3.0)


# --- Plantes ---------------------------------------------------------------------------------------------------------------------------------

func _verdure() -> void:
	var c := PlanCasino.SALLE
	# Murs végétaux : le lierre couvre le haut des murs, plus dense près de la cascade et derrière les machines.
	var tr := _vers_centre(_mur, c, 0.12)
	var n := tr.size() - 1
	for k in 640:
		var u := alea.randf()
		var x := u * n
		var i := mini(int(x), n - 1)
		var q := tr[i].lerp(tr[i + 1], x - i)
		var dense := 1.0 if q.y < 2.0 else 0.45
		if alea.randf() > dense:
			continue
		var d := (c - q).normalized()
		var y := alea.randf_range(1.6, 5.9) if q.y < 2.0 else alea.randf_range(3.6, 5.9)
		_lierre(Vector3(q.x, y, q.y) + _au_hasard(0.08), alea.randf_range(0.9, 1.6), Vector3(d.x, 0, d.y), alea.randf_range(0.55, 1.15))
	# Autour de l'arche.
	var z := PlanCasino.MUR_FOND
	for k in 150:
		var cote := 1.0 if k % 2 else -1.0
		var x := cote * alea.randf_range(2.6, 6.5)
		var y := alea.randf_range(1.3, 6.0)
		if Vector2(x, maxf(y - 0.85, 0.0)).length() < PlanCasino.ARCHE_R + 0.25:
			continue
		_lierre(Vector3(x, y, z + 0.35 + alea.randf_range(0.0, 0.25)), alea.randf_range(0.6, 1.15), Vector3(0, 0, 1), alea.randf_range(0.6, 1.1))
	# Guirlandes de lierre et glycines sous la coupole.
	for k in 150:
		var a := alea.randf() * TAU
		var p := PlanCasino.ovale(a, PlanCasino.COUPOLE_A + 0.15, PlanCasino.COUPOLE_B + 0.15)
		if absf(p.x) < 4.2 and p.y < 0.0:                   # l'enseigne reste dégagée
			continue
		var d := (c - p).normalized()
		_lierre(Vector3(p.x, PlanCasino.SOFFITE + alea.randf_range(-0.35, 0.45), p.y), alea.randf_range(0.7, 1.35), Vector3(d.x, -0.2, d.y) * (1.0 if alea.randf() < 0.6 else -1.0), alea.randf_range(0.65, 1.15))
	var chutes: Array[Vector4] = [       # x, z, hauteur d'accroche, longueur
		Vector4(-4.05, 7.7, 5.0, 1.55), Vector4(-3.55, 7.2, 5.0, 1.35), Vector4(-4.75, 8.0, 5.0, 1.0), Vector4(-3.3, 6.6, 5.0, 0.9),
		Vector4(-5.5, -7.9, 5.9, 1.9), Vector4(-5.0, -7.8, 5.9, 1.5), Vector4(-6.0, -7.7, 5.7, 1.5), Vector4(5.5, -7.9, 5.9, 1.8), Vector4(5.05, -7.8, 5.9, 1.4), Vector4(6.0, -7.7, 5.7, 1.7),
		Vector4(4.35, 4.6, 5.2, 1.0), Vector4(4.10, 5.0, 5.2, 0.9), Vector4(3.75, 7.6, 4.9, 1.1), Vector4(3.95, 7.9, 4.9, 0.9), Vector4(4.7, 4.1, 5.0, 1.1),
	]
	for q in chutes:
		for i in 2:
			glycine(f, "feuillage_lac", Vector3(q.x, q.z, q.y) + _au_hasard(0.12), q.w * alea.randf_range(0.85, 1.05), alea.randf() * PI, 1.35)
		for i in 3:
			_lierre(Vector3(q.x, q.z + 0.12, q.y) + _au_hasard(0.35), alea.randf_range(0.6, 1.0), Vector3(alea.randf_range(-0.5, 0.5), 0, 1), alea.randf_range(0.8, 1.2))
	for k in 34:
		var a := alea.randf() * TAU
		var p := PlanCasino.ovale(a, PlanCasino.COUPOLE_A + 0.05, PlanCasino.COUPOLE_B + 0.05)
		if absf(p.x) > 4.0 or p.y > 2.0:
			glycine(f, "feuillage_lac", Vector3(p.x, PlanCasino.SOFFITE + 0.1, p.y), alea.randf_range(0.7, 1.7), alea.randf() * PI, 1.2)
	# Treille au-dessus du bar et sur le mur des bouteilles.
	var bar := PlanCasino.courbe(PlanCasino.ETAGERES, 40)
	for k in 95:
		var p := bar[alea.randi() % 40]
		_lierre(Vector3(p.x - 0.15, alea.randf_range(3.3, 5.0), p.y) + _au_hasard(0.15), alea.randf_range(0.7, 1.25), Vector3(-1, 0, 0.15), alea.randf_range(0.6, 1.1))
	var enseigne := _vers_centre(PlanCasino.courbe(PlanCasino.COMPTOIR, 40), Vector2(7.6, 6.0), 0.45)
	for k in 60:
		var p := enseigne[5 + alea.randi() % 30]
		_lierre(Vector3(p.x, alea.randf_range(3.95, 4.7), p.y) + _au_hasard(0.2), alea.randf_range(0.6, 1.1), Vector3(-0.8, 0, 0.6), alea.randf_range(0.7, 1.2))
	# Plantes en pot.
	for q in PlanCasino.PLANTES:
		_plante(Vector3(q[0], 0, q[1]), q[2], q[3], q[4], 1.05)
	for q: Vector3 in [Vector3(-8.9, 0.7, 0.9), Vector3(-5.0, 0.55, -2.9), Vector3(-8.5, 0.5, -1.4), Vector3(-7.4, 0.35, -2.4)]:
		_plante(q * Vector3(1, 0, 1), 1.1 + q.y, 2, 0.0, 1.1)
	for l in PlanCasino.LANTERNES:
		_lanterne(Vector3(l.x, 0, l.y), l.z, alea.randf())


## Le bord du visuel : grande lanterne et fleurs à droite, fleurs roses en bas à gauche.
func _premier_plan_casino() -> void:
	_lanterne(Vector3(2.62, 0, 10.1), 0.74, 0.25)
	_lanterne(Vector3(1.44, 0, 10.62), 0.27, 0.5)
	for q in PlanCasino.DEVANT:
		_plante(Vector3(q[0], 0, q[1]), q[2], q[3], q[4], 1.12)


## Derrière l'arrivée : l'arche fleurie qui ramène à la Grande Place, entre deux rideaux de velours.
func _arrivee() -> void:
	var p := PlanCasino.PORTAIL
	arche(f, Vector3(p.x, 0, p.y), PI, alea, "feuillage_lac")
	f.pose = Transform3D(Basis(Vector3.UP, PI), Vector3(p.x, 0, 19.75))
	f.boite("laque", Vector3(0, 1.75, -0.05), Vector3(3.2, 3.5, 0.12), 0.8)
	for x: float in [-0.75, 0.75]:
		_cadre_or(Vector3(x, 1.7, 0.03), Basis.IDENTITY, 1.36, 3.2, 0.06)
		_cadre_or(Vector3(x, 1.7, 0.03), Basis.IDENTITY, 1.10, 2.9, 0.025)
		_panneau("neon", Vector3(x, 2.0, 0.05), Basis.IDENTITY, 0.8, 0.8, 0, 1, 0, 1, 0.8)
	f.lampe(Vector3(0, 2.0, 1.2), CHAUD * 6.0, 5.0)
	f.pose = Transform3D.IDENTITY


# --- L'entrée, sur la Grande Place ----------------------------------------------------------------------------------------------

## La façade du casino au bord du jardin : deux colonnes noires, des portes d'or ouvertes sur la lumière, l'enseigne aux
## ampoules et un tapis rouge entre deux cordons. Construite avec les matières du casino, dans la lumière de la place.
func entree(atelier: Fabrique, p: Vector3) -> void:
	f = atelier
	alea.seed = 91
	var ici := Transform3D(Basis(Vector3.UP, deg_to_rad(p.z)), Vector3(p.x, 0, p.y))
	f.pose = ici
	var l := 1.02                                          # demi-largeur du passage
	# Le mur, son ouverture et ses filets d'or.
	var o := Fabrique.ouverture(0.0, l, 0.0, 2.55, 0.10)
	f.mur("noir", -2.05, 2.05, 0.0, func(_x: float) -> float: return 3.25, [o], 0.0, 0.42, 0.7)
	f.moulure("or", Fabrique.contour(o, 0.07, 0.06), Fabrique.rect(0.15, 0.14), Vector3.BACK)
	f.moulure("lumiere", Fabrique.contour(o, 0.18, 0.05), Fabrique.rect(0.03, 0.04), Vector3.BACK)
	f.moulure("or", Fabrique.contour(o, 0.25, 0.03), Fabrique.rect(0.045, 0.05), Vector3.BACK)
	# Derrière les portes : une niche de marbre noir baignée de lumière, et le papillon.
	f.boite("noir", Vector3(0, 1.5, -1.02), Vector3(2.9, 3.0, 0.10), 0.6)
	for x: float in [-1.0, 1.0]:
		f.boite("noir", Vector3(x * 1.42, 1.5, -0.70), Vector3(0.10, 3.0, 0.60), 0.6)
	f.boite("noir", Vector3(0, 3.02, -0.60), Vector3(2.9, 0.10, 0.90), 0.6, true)
	_panneau("lueur_ambre", Vector3(0, 1.32, -0.955), Basis.IDENTITY, 2.0, 2.5)
	_cadre_or(Vector3(0, 1.32, -0.94), Basis.IDENTITY, 2.0, 2.5, 0.06)
	_panneau("neon", Vector3(0, 1.62, -0.92), Basis.IDENTITY, 1.25, 1.25, 0, 1, 0, 1, 1.2)
	for x: float in [-1.0, 1.0]:                           # battants ouverts vers nous
		var avant := f.pose
		f.pose = avant * Transform3D(Basis(Vector3.UP, x * -1.12), Vector3(x * (l + 0.02), 0, 0.12))
		var q := -x * (l * 0.5 - 0.03)
		_cadre_or(Vector3(q, 1.26, 0), Basis.IDENTITY, l - 0.14, 2.36, 0.075)
		for y: float in [0.72, 1.80]:
			f.moulure("or", PackedVector3Array([Vector3(q - l * 0.40, y, 0), Vector3(q + l * 0.40, y, 0)]), Fabrique.rect(0.045, 0.045), Vector3.UP)
		for z: float in [-0.075, 0.075]:
			f.moulure("lumiere", PackedVector3Array([Vector3(q - x * l * 0.30, 0.95, z), Vector3(q - x * l * 0.30, 1.60, z)]), Fabrique.rond(0.022, 6), Vector3.BACK)
		f.pose = avant
	# Colonnes, corniche et toit.
	for x: float in [-1.0, 1.0]:
		var c := Vector3(x * 1.72, 0, 0.42)
		f.boite("noir", c + Vector3(0, 0.22, 0), Vector3(0.62, 0.44, 0.62), 0.6)
		f.boite("or", c + Vector3(0, 0.46, 0), Vector3(0.66, 0.05, 0.66), 1.0, true)
		f.tour("noir", c, PackedVector2Array([Vector2(0.20, 0.48), Vector2(0.185, 1.6), Vector2(0.17, 2.82)]), 16, true)
		for y: float in [0.52, 2.80]:
			f.tour("or", c, PackedVector2Array([Vector2(0.19, y - 0.04), Vector2(0.25, y), Vector2(0.19, y + 0.04)]), 16)
		f.tour("or", c, PackedVector2Array([Vector2(0.17, 2.84), Vector2(0.20, 2.92), Vector2(0.31, 3.04), Vector2(0.31, 3.08)]), 16)
		f.boite("lumiere", c + Vector3(0, 1.64, 0.20), Vector3(0.025, 1.7, 0.025), 3.0)
	f.boite("noir", Vector3(0, 3.22, 0.22), Vector3(4.35, 0.26, 1.10), 0.6, true)
	for y: float in [3.09, 3.36]:
		f.boite("or", Vector3(0, y, 0.22), Vector3(4.45, 0.06, 1.18), 1.0, true)
	var ampoules := PackedVector3Array([Vector3(-2.2, 3.22, 0.80), Vector3(2.2, 3.22, 0.80)])
	f.guirlande(ampoules, 0.22, 0.13, 1.0)
	# L'enseigne du casino, en plus petit.
	_enseigne_en(ici * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.44), Vector3(0, 3.98, 0.46)), 0.44)
	f.pose = ici
	# Tapis rouge, potelets et cordons.
	f.boite("velours_rouge", Vector3(0, 0.012, 1.45), Vector3(1.75, 0.024, 3.3), 0.4)
	for x: float in [-1.0, 1.0]:
		f.boite("or", Vector3(x * 0.90, 0.014, 1.45), Vector3(0.06, 0.028, 3.3), 0.6)
		var pieds: Array[Vector3] = [Vector3(x * 1.22, 0, 1.05), Vector3(x * 1.22, 0, 2.05), Vector3(x * 1.22, 0, 3.05)]
		for q in pieds:
			f.tour("or", q, PackedVector2Array([Vector2(0.15, 0.0), Vector2(0.15, 0.025), Vector2(0.04, 0.06), Vector2(0.022, 0.10), Vector2(0.022, 0.86), Vector2(0.05, 0.90), Vector2(0.055, 0.95), Vector2(0.0, 1.01)]), 12, true)
		for k in 2:
			var corde := PackedVector3Array()
			for i in 9:
				var t := i / 8.0
				corde.append(pieds[k].lerp(pieds[k + 1], t) + Vector3(0, 0.86 - 0.24 * sin(PI * t), 0))
			f.moulure("velours_rouge", corde, Fabrique.rond(0.028, 6), Vector3.RIGHT)
	f.pose = Transform3D.IDENTITY
	for x: float in [-1.0, 1.0]:
		_lanterne(ici * Vector3(x * 1.95, 0, 1.05), 0.62, deg_to_rad(p.z))
	f.lampe(ici * Vector3(0, 1.5, 0.9), CHAUD * 7.0, 5.0)
	f.lampe(ici * Vector3(0, 1.7, -0.5), CHAUD * 5.0, 3.0)
	f.lampe(ici * Vector3(0, 0.9, 2.6), CHAUD * 2.4, 3.6)
