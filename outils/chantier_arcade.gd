class_name ChantierArcade
extends ChantierLac
## Construit l'Arcade LIFE d'après PlanArcade : la salle, sa voûte étoilée et ses arches de néon, la moquette fluo, le mur des records, le
## comptoir des lots, les bornes et les stands de jeu avec leur panneau de scores. Il se sert des outils du chantier du lac (volumes
## arrondis, lanternes, glycines).
##
## Images de textures/feuillage_exotique.png : 0 grande feuille, 1 palme, 2 fleurs roses, 3 lierre.

const CHAUD := Color(1.0, 0.56, 0.22)
const MAUVE := Color(0.52, 0.24, 1.0)
const ROSE_NEON := Color(1.0, 0.30, 0.62)
const BLEU_NEON := Color(0.32, 0.58, 1.0)


func batir(atelier: Fabrique) -> void:
	f = atelier
	alea.seed = 777
	f.soleil_ = Color(0, 0, 0)
	f.ciel_haut = Color(0.27, 0.17, 0.42)
	f.ciel_bas = Color(0.36, 0.20, 0.30)
	var ombrantes: Array[String] = ["noir", "mur_violet", "velours_rouge", "comptoir", "coque", "coque_noire"]
	f.ombrantes = ombrantes
	var feuilles: Array[String] = ["exotique", "fleurs", "feuillage_lac"]
	f.feuilles = feuilles
	f.section = "salle"
	_murs()
	_cloison()
	_plafond()
	_rubans()
	for i in PlanArcade.PILIERS.size():
		_pilier(Vector3(PlanArcade.PILIERS[i].x, 0, PlanArcade.PILIERS[i].y), i)
	_enseigne()
	_enseigne_lots()
	_mur_des_records()
	_neons()
	_affiches()
	_boule_a_facettes(Vector3(0, 5.95, -9.0), 0.34)
	f.section = "sol"
	_moquette()
	f.section = "lots"
	_comptoir_des_lots()
	_jeux()
	f.section = "arrivee"
	_canape_rouge()
	_verdure()
	_arrivee()


# --- Outils ------------------------------------------------------------------------------------------------------------------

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

## Des points réguliers d'un coin à l'autre.
static func _droite(a: Vector2, b: Vector2, pas := 0.9) -> PackedVector2Array:
	var n := maxi(ceili(a.distance_to(b) / pas), 1)
	var t := PackedVector2Array()
	for i in n + 1:
		t.append(a.lerp(b, float(i) / n))
	return t


func _murs() -> void:
	var c := Vector2(0, 3)
	var coins := PlanArcade.contour()
	var h := PlanArcade.PLAFOND
	for i in 8:
		var t := _droite(coins[i], coins[(i + 1) % 8])
		_bande("noir", t, 0.0, 0.95, 1, c)
		_bande("mur_violet", t, 0.95, h, 4, c)
		var devant := _vers_centre(t, c, 0.04)
		f.moulure("or", _hausser(devant, 0.10), Fabrique.rect(0.05, 0.20), Vector3.UP)
		f.moulure("or", _hausser(devant, 0.97), Fabrique.rect(0.08, 0.07), Vector3.UP)
		f.moulure("or", _hausser(devant, h - 0.08), Fabrique.rect(0.12, 0.14), Vector3.UP)
		f.moulure("tube_rose" if coins[i].x + coins[(i + 1) % 8].x < 0.0 else "tube_bleu", _hausser(_vers_centre(t, c, 0.05), 0.90), Fabrique.rect(0.035, 0.035), Vector3.UP)
		f.moulure("lumiere_violette", _hausser(_vers_centre(t, c, 0.10), h - 0.19), Fabrique.rect(0.05, 0.04), Vector3.UP)
		for j in range(2, t.size() - 1, 4):                    # la lumière du mur : une fois rose, une fois bleue, une fois dorée
			var p := _vers_centre(t, c, 0.75)[j]
			f.lampe(Vector3(p.x, 1.2, p.y), [ROSE_NEON, BLEU_NEON, CHAUD][(i + j / 4) % 3] * 2.4, 4.0)
			f.lampe(Vector3(p.x, 3.7, p.y), [MAUVE, ROSE_NEON][(j / 4) % 2] * 2.6, 4.2)
	# Les deux pignons de la nef.
	for z: float in [PlanArcade.FOND, PlanArcade.ENTREE]:
		var vers := Vector3(0, 0, 1.0 if z < 0.0 else -1.0)
		f.nappe("mur_violet", func(u: float, v: float) -> Vector3:
			var x := lerpf(-1.0, 1.0, u) * PlanArcade.NEF * 0.999
			return Vector3(x, lerpf(h - 0.02, PlanArcade.plafond(Vector2(x, 0)), v), z), 24, 3, Vector2(PlanArcade.NEF * 2.0, 2.0), vers)


## La cloison derrière les quilles : le bowling a son coin à lui.
func _cloison() -> void:
	var w := PlanArcade.CLOISON
	var l := w.z - w.y
	var h := PlanArcade.CLOISON_H
	var m := Vector3((w.y + w.z) * 0.5, h * 0.5, w.x)
	f.boite("mur_violet", m, Vector3(l, h, 0.24), 0.8)
	f.boite("or", Vector3(w.z, h * 0.5, w.x), Vector3(0.06, h, 0.30), 0.8)
	for cote: float in [-1.0, 1.0]:
		var z := w.x + 0.13 * cote
		f.boite("or", Vector3(m.x, 0.97, z), Vector3(l, 0.07, 0.05), 1.0)
		f.boite("tube_bleu" if cote > 0.0 else "lumiere_violette", Vector3(m.x, h - 0.24, z), Vector3(l - 0.2, 0.04, 0.03), 1.0)
		f.boite("tube_rose", Vector3(w.z + 0.035, h * 0.5, w.x + 0.10 * cote), Vector3(0.02, h - 0.3, 0.02), 1.5)
	f.lampe(Vector3(m.x, 3.6, w.x + 1.0), BLEU_NEON * 4.0, 4.0)
	f.lampe(Vector3(m.x, 3.4, w.x - 1.0), MAUVE * 4.0, 4.0)


func _plafond() -> void:
	var h := PlanArcade.PLAFOND
	var g := PlanArcade.NEF
	var z0 := PlanArcade.FOND
	var z1 := PlanArcade.ENTREE
	var tons: Array[String] = ["tube_rose", "lumiere", "tube_bleu"]
	for x: float in [-1.0, 1.0]:
		f.pan("plafond", Vector3(x * g, h, z0), Vector3(x * PlanArcade.DEMI, h, z0), Vector3(x * PlanArcade.DEMI, h, z1), Vector3(x * g, h, z1), Vector3.DOWN, 1.1)
		# Deux éclairs de néon qui courent sous le plafond, d'un bout à l'autre.
		for k in 2:
			var zig := PackedVector3Array()
			for i in 13:
				zig.append(Vector3(x * (5.1 + 1.55 * k + (1.15 if (i + k) % 2 else 0.0)), h - 0.06, lerpf(z1 - 1.0, z0 + 1.0, i / 12.0)))
			f.moulure(["tube_rose", "tube_bleu"][k] if x < 0.0 else ["tube_bleu", "tube_rose"][k], zig, Fabrique.rect(0.055, 0.05), Vector3.DOWN)
			for i in 12:
				var m := zig[i].lerp(zig[i + 1], 0.5)
				f.lampe(m + Vector3(0, -0.5, 0), (ROSE_NEON if (k == 0) == (x < 0.0) else BLEU_NEON) * 2.6, 3.6)
		# Le bord de la nef.
		var bord := _droite(Vector2(x * g, z0), Vector2(x * g, z1), 1.1)
		var c := Vector2(0, 3)
		_bande("mur_violet", bord, h, PlanArcade.NEF_H, 1, c)
		f.moulure("or", _hausser(bord, h + 0.02), Fabrique.rect(0.12, 0.12), Vector3.UP)
		f.moulure("or", _hausser(bord, PlanArcade.NEF_H), Fabrique.rect(0.14, 0.09), Vector3.UP)
		f.moulure("tube_rose" if x < 0.0 else "tube_bleu", _hausser(_vers_centre(bord, c, 0.07), h + 0.14), Fabrique.rect(0.04, 0.05), Vector3.UP)
		var ampoules := _hausser(_vers_centre(bord, c, 0.05), h + 0.42)
		f.guirlande(ampoules, 0.55, 0.13, 0.35)
	# La voûte étoilée.
	var s := f.surface("ciel_nef")
	var debut := s.v.size()
	var n := 12
	for j in 2:
		for i in n + 1:
			var a := PI * i / n
			var p := Vector3(-cos(a) * g, PlanArcade.NEF_H + sin(a) * (PlanArcade.VOUTE_H - PlanArcade.NEF_H), [z0, z1][j])
			f.sommet(s, p, Vector3(cos(a), -sin(a), 0).normalized(), Vector2(p.x, p.z))
			s.uv2[s.uv2.size() - 1] = Vector2(sin(a), 0)
	for i in n:
		f.carre(s, debut + i, debut + i + 1, debut + n + 2 + i, debut + n + 1 + i)
	# Les arches de néon : une nervure d'or, trois tubes, une couleur qui change d'arche en arche.
	for k in PlanArcade.ARCHES.size():
		var z := PlanArcade.ARCHES[k]
		var arc := PackedVector3Array([Vector3(-g + 0.07, h + 0.10, z)])
		for i in 25:
			var a := PI * i / 24.0
			arc.append(Vector3(-cos(a) * (g - 0.07), PlanArcade.NEF_H + sin(a) * (PlanArcade.VOUTE_H - PlanArcade.NEF_H - 0.08), z))
		arc.append(Vector3(g - 0.07, h + 0.10, z))
		f.moulure("or", arc, Fabrique.rect(0.10, 0.34), Vector3.BACK)
		var dedans := PackedVector3Array()
		for q in arc:
			dedans.append(Vector3(q.x * 0.975, q.y - 0.075, q.z))
		f.moulure(tons[k % 3], dedans, Fabrique.rect(0.05, 0.12), Vector3.BACK)
		for d: float in [-0.13, 0.13]:
			var cote := PackedVector3Array()
			for q in dedans:
				cote.append(q + Vector3(0, 0.02, d))
			f.moulure(tons[(k + 1) % 3], cote, Fabrique.rect(0.03, 0.03), Vector3.BACK)
		var ton: Color = [ROSE_NEON, CHAUD, BLEU_NEON][k % 3]
		f.lampe(Vector3(0, 5.6, z), ton * 9.0, 5.6)
		for x: float in [-3.0, 3.0]:
			f.lampe(Vector3(x, 4.7, z), ton * 5.0, 4.4)


## La moquette fluo des deux côtés, et les rubans de lumière qui bordent l'allée de marbre.
func _moquette() -> void:
	var a := PlanArcade.ALLEE
	var z0 := PlanArcade.FOND
	var z1 := PlanArcade.SEUIL
	for x: float in [-1.0, 1.0]:
		f.pan("moquette", Vector3(x * a, 0.006, z0), Vector3(x * PlanArcade.DEMI, 0.006, z0), Vector3(x * PlanArcade.DEMI, 0.006, z1), Vector3(x * a, 0.006, z1), Vector3.UP, 0.62)


func _rubans() -> void:
	var a := PlanArcade.ALLEE
	for x: float in [-1.0, 1.0]:
		var tube := "tube_rose" if x < 0.0 else "tube_bleu"
		var trace := PackedVector3Array([Vector3(x * a, 0.008, PlanArcade.FOND), Vector3(x * a, 0.008, PlanArcade.SEUIL), Vector3(x * PlanArcade.DEMI, 0.008, PlanArcade.SEUIL)])
		f.moulure("or", trace, Fabrique.rect(0.13, 0.014), Vector3.UP)
		f.moulure(tube, trace, Fabrique.rect(0.05, 0.022), Vector3.UP)
		for i in 9:
			f.lampe(Vector3(x * a, 0.35, lerpf(PlanArcade.SEUIL, PlanArcade.FOND + 1.0, i / 8.0)), (ROSE_NEON if x < 0.0 else BLEU_NEON) * 1.5, 2.4)


## Un pilier sombre aux arêtes de lumière.
func _pilier(p: Vector3, k: int) -> void:
	var h := PlanArcade.PLAFOND
	var tube: String = ["tube_rose", "tube_bleu", "lumiere"][k % 3]
	f.boite("noir", p + Vector3(0, 0.20, 0), Vector3(0.50, 0.40, 0.50), 0.5)
	f.boite("or", p + Vector3(0, 0.42, 0), Vector3(0.54, 0.05, 0.54), 0.6)
	f.boite("mur_violet", p + Vector3(0, h * 0.5 + 0.2, 0), Vector3(0.36, h - 0.4, 0.36), 0.7)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			f.boite("or", p + Vector3(x * 0.18, h * 0.5 + 0.2, z * 0.18), Vector3(0.045, h - 0.45, 0.045), 1.2)
	for q: Vector2 in [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)]:
		f.boite(tube, p + Vector3(q.x * 0.186, h * 0.5 + 0.1, q.y * 0.186), Vector3(0.05 if q.x == 0.0 else 0.012, h - 1.0, 0.05 if q.y == 0.0 else 0.012), 1.5)
	for y: float in [h - 0.30, h - 0.06]:
		f.boite("or", p + Vector3(0, y, 0), Vector3(0.50 + (y - h + 0.3) * 0.5, 0.08, 0.50 + (y - h + 0.3) * 0.5), 0.6, true)
	var ton: Color = [ROSE_NEON, BLEU_NEON, CHAUD][k % 3]
	for q: Vector2 in [Vector2(0.6, 0.6), Vector2(-0.6, -0.6)]:
		f.lampe(p + Vector3(q.x, 1.7, q.y), ton * 2.4, 2.8)


# --- Enseignes, mur des records, néons ------------------------------------------------------------------------------------------------

## Trois grands écrans dans un cadre d'ampoules : les records de chaque jeu y défilent (voir Palmares).
func _mur_des_records() -> void:
	var p := PlanArcade.RECORDS
	var l := PlanArcade.RECORDS_PAS * 3.0
	var h := PlanArcade.RECORDS_LARGE * 0.8
	f.boite("coque_noire", p + Vector3(0, 0, -0.07), Vector3(l + 0.16, h + 0.30, 0.10), 0.7)
	_cadre_or(p + Vector3(0, 0, 0.0), Basis.IDENTITY, l + 0.16, h + 0.30, 0.09)
	_cadre_or(p + Vector3(0, 0, 0.03), Basis.IDENTITY, l + 0.02, h + 0.16, 0.03, "tube_rose")
	for k in 3:
		_cadre_or(p + Vector3((k - 1) * PlanArcade.RECORDS_PAS, 0, 0.0), Basis.IDENTITY, PlanArcade.RECORDS_LARGE + 0.04, h + 0.04, 0.035)
	for y: float in [-1.0, 1.0]:
		f.guirlande(PackedVector3Array([p + Vector3(-l * 0.5 - 0.06, y * (h * 0.5 + 0.15), 0.08), p + Vector3(l * 0.5 + 0.06, y * (h * 0.5 + 0.15), 0.08)]), 0.24, 0.15, 0.8)
	for x: float in [-2.4, 0.0, 2.4]:
		f.lampe(p + Vector3(x, -0.3, 1.2), Color(0.80, 0.42, 1.0) * 3.4, 4.6)


## Le cadre du panneau de scores d'une borne ; l'image elle-même est posée par Palmares, dans le jeu.
func _cadre_des_scores(i: int) -> void:
	var jeu: String = PlanArcade.BORNES[i][0]
	var tube: String = TUBE_DE[jeu]
	var l := JeuxArcade.large_panneau(i)
	var h := l * 0.8
	f.pose = JeuxArcade.panneau(i)
	var deux := jeu == "hockey"
	for cote in (2 if deux else 1):
		f.pose = JeuxArcade.panneau(i, cote)
		f.boite("coque_noire", Vector3(0, 0, -0.045), Vector3(l + 0.09, h + 0.09, 0.07), 0.6)
		_cadre_or(Vector3(0, 0, -0.004), Basis.IDENTITY, l + 0.035, h + 0.035, 0.032)
		_cadre_or(Vector3(0, 0, -0.012), Basis.IDENTITY, l + 0.095, h + 0.095, 0.022, tube)
		f.lampe(Vector3(0, -0.1, 0.55), {"tube_rose": ROSE_NEON, "tube_bleu": BLEU_NEON, "tube_vert": Color(0.40, 1.0, 0.60), "lumiere": CHAUD}.get(tube, MAUVE) * 2.2, 2.4)
	f.pose = JeuxArcade.panneau(i)
	for x: float in [-0.30, 0.30]:
		f.boite("or", Vector3(x * l, -h * 0.5 - 0.09, -0.05), Vector3(0.035, 0.18, 0.035), 1.0)
	if not deux and _dos_visible(i):
		_dos(i, l, h, tube)
	f.pose = Transform3D.IDENTITY


## Passe-t-on derrière cette borne ? (Ni mur, ni autre borne dos à dos.)
func _dos_visible(i: int) -> bool:
	var t := PlanArcade.borne(i)
	var c: Vector3 = JeuxArcade.fiche(PlanArcade.BORNES[i][0])["corps"]
	var q := t * Vector3(0, 0, c.y - 0.55)
	if PlanArcade.au_mur(Vector2(q.x, q.z)) < 0.3:
		return false
	for k in PlanArcade.BORNES.size():
		if k != i and Vector2(PlanArcade.BORNES[k][1], PlanArcade.BORNES[k][2]).distance_to(Vector2(q.x, q.z)) < 0.55:
			return false
	return true


## Le dos d'une borne au milieu de la salle : le papillon de la maison, sur le panneau et sur le meuble.
func _dos(i: int, l: float, h: float, tube: String) -> void:
	var b := Basis(Vector3.UP, PI)
	_image("decor_jeux", Rect2(1025, 562, 510, 408), Vector3(0, 0, -0.082), b, l, h)
	_cadre_or(Vector3(0, 0, -0.084), b, l + 0.035, h + 0.035, 0.032)
	f.pose = PlanArcade.borne(i)
	var jeu: String = PlanArcade.BORNES[i][0]
	match jeu:
		"flipper":
			_motif(5, Vector3(0, 1.57, -0.712), b, 0.74, 0.80)
			_cadre_or(Vector3(0, 1.57, -0.714), b, 0.76, 0.82, 0.025)
		"pince":
			_motif(3, Vector3(0, 1.36, -0.510), b, 0.90, 0.94)
			_cadre_or(Vector3(0, 1.36, -0.512), b, 0.92, 0.96, 0.03)
			_motif(5, Vector3(0, 0.46, -0.486), b, 0.74, 0.74)
		_:
			if JeuxArcade.genre(jeu) == JeuxArcade.Genre.ECRAN and jeu != "danse":
				_motif(5, Vector3(0, 1.30, -0.393), b, 0.64, 0.64)
				_cadre_or(Vector3(0, 1.30, -0.395), b, 0.66, 0.66, 0.025)
				_cadre_or(Vector3(0, 0.46, -0.395), b, 0.60, 0.62, 0.015, tube)
	f.lampe(Vector3(0, 1.3, -0.95), Color(0.80, 0.42, 1.0) * 2.6, 2.4)


## Les mots et les dessins de néon de la salle, et les papillons.
func _neons() -> void:
	for n in PlanArcade.NEONS:
		var quoi: String = n[0]
		var b := Basis(Vector3.UP, deg_to_rad(n[2]))
		var l: float = n[3]
		var mot := -1
		for i in PeintreArcade.MOTS_NEON.size():
			if PeintreArcade.MOTS_NEON[i][0] == quoi:
				mot = i
		var h := l
		if quoi == "papillon":
			_panneau("neon", n[1], b, l, l, 0, 1, 0, 1, 1.1)
		elif mot >= 0:
			h = l * 0.42                                     # le mot n'occupe que le milieu de sa case
			_panneau("neons_salle", n[1], b, l, h, (mot % 2 + 0.202) * 0.5, (mot % 2 + 0.798) * 0.5, (mot / 2) * 0.125, (mot / 2 + 1) * 0.125, 1.25)
		else:
			var k := PeintreArcade.DESSINS_NEON.find(quoi)
			_panneau("neons_salle", n[1], b, l, l, (k % 4) * 0.25, (k % 4 + 1) * 0.25, 0.5 + (k / 4) * 0.25, 0.75 + (k / 4) * 0.25, 1.2)
		if quoi == "papillon":
			if absf((n[1] as Vector3).x) < 5.0:                # au-dessus de la glace : on le voit des deux côtés
				_panneau("neon", (n[1] as Vector3) - b.z * 0.01, b * Basis(Vector3.UP, PI), l, l, 0, 1, 0, 1, 1.1)
		else:                                                # sur une plaque sombre, au mur ou pendue au plafond
			f.pose = Transform3D(b, n[1])
			f.boite("coque_noire", Vector3(0, 0, -0.03), Vector3(l + 0.12, h + 0.10, 0.04), 0.6, true)
			_cadre_or(Vector3(0, 0, -0.02), Basis.IDENTITY, l + 0.12, h + 0.10, 0.035)
			if n.size() > 5 and mot >= 0:                       # pendue, on la lit aussi de dos
				f.pose = Transform3D.IDENTITY
				_panneau("neons_salle", (n[1] as Vector3) - b.z * 0.06, b * Basis(Vector3.UP, PI), l, h, (mot % 2 + 0.202) * 0.5, (mot % 2 + 0.798) * 0.5, (mot / 2) * 0.125, (mot / 2 + 1) * 0.125, 1.25)
				f.pose = Transform3D(b, n[1])
			for x: float in ([-0.4, 0.4] if n.size() > 5 else []):
				f.boite("or", Vector3(x * l, (h * 0.5 + PlanArcade.PLAFOND - (n[1] as Vector3).y) * 0.5, -0.03), Vector3(0.016, PlanArcade.PLAFOND - (n[1] as Vector3).y - h * 0.5, 0.016), 2.0)
			f.pose = Transform3D.IDENTITY
		f.lampe((n[1] as Vector3) + b.z * 0.5, (n[-1] if n[-1] is Color else CHAUD) * (0.9 if quoi == "Records" else 2.4) * minf(l, 1.6), 3.0)


## Des affiches des jeux, dans des cadres d'or.
func _affiches() -> void:
	for a in PlanArcade.AFFICHES:
		f.pose = Transform3D(Basis(Vector3.UP, deg_to_rad(a[2])), a[1])
		var l: float = a[3]
		var h := l
		match a[0]:
			"flipper":
				h = l * 416.0 / 444.0
				_image("flippers", Rect2(578, 2, 444, 416), Vector3(0, 0, 0.02), Basis.IDENTITY, l, h)
			"pince", "papillon", "rampe", "cible":
				_motif({"pince": 3, "papillon": 5, "rampe": 1, "cible": 0}[a[0]], Vector3(0, 0, 0.02), Basis.IDENTITY, l, l)
			_:
				_image("bornes", Rect2(PeintreArcade.BORNES.find(a[0]) * 320 + 6, 6, 308, 308), Vector3(0, 0, 0.02), Basis.IDENTITY, l, l)
		f.boite("coque_noire", Vector3(0, 0, -0.01), Vector3(l + 0.10, h + 0.10, 0.03), 1.0)
		_cadre_or(Vector3(0, 0, 0.022), Basis.IDENTITY, l + 0.05, h + 0.05, 0.05)
		f.lampe(Vector3(0, h * 0.5 + 0.2, 0.6), CHAUD * 2.6, 2.4)
		f.pose = Transform3D.IDENTITY


func _enseigne() -> void:
	_enseigne_en(Transform3D(Basis.IDENTITY, PlanArcade.ENSEIGNE), 1.0)


## L'enseigne posée en `ou` ; `taille` : l'échelle déjà comprise dans `ou`, pour les ampoules et la lumière.
func _enseigne_en(ou: Transform3D, taille: float) -> void:
	var t := PlanArcade.ENSEIGNE_TAILLE
	var brut := PlanArcade.enseigne()
	var bord := PackedVector3Array()
	f.pose = ou
	var s := f.surface("enseigne_arcade")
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


func _enseigne_lots() -> void:
	var c := Vector2(7.6, 6.0)
	var p := _vers_centre(PlanArcade.courbe(PlanArcade.COMPTOIR, 60), c, 0.30).slice(8, 52)
	# L'image, large de 3,7 m, deux fois : l'une se lit depuis l'arrivée, l'autre depuis l'allée. Le reste du bandeau garde son noir.
	var s := f.surface("enseigne_lots")
	var coupe := 0
	for i in p.size():
		if p[i].distance_to(Vector2(3.68, 6.1)) < p[coupe].distance_to(Vector2(3.68, 6.1)):
			coupe = i
	for t: PackedVector2Array in [p.slice(0, coupe + 1), p.slice(coupe)]:
		var debut := s.v.size()
		_bande("enseigne_lots", t, 2.95, 3.84, 1, c, true)
		var milieu := 0.0
		for i in range(1, t.size()):
			milieu += t[i].distance_to(t[i - 1]) * 0.5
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
		f.moulure("or", PackedVector3Array([Vector3(q.x, 3.88, q.y), Vector3(q.x, PlanArcade.PLAFOND, q.y)]), Fabrique.rond(0.02, 5), Vector3.RIGHT)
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


## Une boule à facettes, pendue au-dessus des pistes de danse.
func _boule_a_facettes(p: Vector3, r: float) -> void:
	var profil := PackedVector2Array()
	for i in 13:
		profil.append(Vector2(sin(PI * i / 12.0), -cos(PI * i / 12.0)) * r)
	f.tour("cristal", p, profil, 22)
	f.tour("or", p + Vector3(0, r, 0), PackedVector2Array([Vector2(0.10, -0.03), Vector2(0.07, 0.05), Vector2(0.015, 0.08), Vector2(0.015, PlanArcade.VOUTE_H - p.y - r)]), 10)
	f.ampoule(p + Vector3(0, 0, r), 0.5, Color(1.0, 0.85, 1.0))
	f.lampe(p + Vector3(0, -1.0, 0), Color(0.95, 0.60, 1.0) * 10.0, 5.0)


# --- Le comptoir des lots -------------------------------------------------------------------------------------------------------------------------

func _comptoir_des_lots() -> void:
	var c := Vector2(7.6, 6.0)
	var p := PlanArcade.courbe(PlanArcade.COMPTOIR, 64)
	var h := PlanArcade.COMPTOIR_H
	_bande("noir", p, 0.0, 0.11, 1, c, true)
	var dedans := _vers_centre(p, c, 0.40)                 # la vitrine : un fond qui luit, une étagère, des peluches et une glace
	_bande("lueur_violette", dedans, 0.11, h - 0.08, 1, c, true, false, true)
	_entre("velours_rouge", _vers_centre(p, c, 0.04), dedans, 0.115, Vector3.UP, 1)
	_entre("or", _vers_centre(p, c, 0.10), dedans, 0.60, Vector3.UP, 1)
	f.moulure("tube_rose", _hausser(_vers_centre(p, c, 0.10), 0.60), Fabrique.rect(0.02, 0.02), Vector3.UP)
	var rayon := _vers_centre(p, c, 0.24)
	for i in range(2, p.size() - 1, 3):
		var n := (rayon[i] - c).normalized()
		for e in 2:
			var lot: int = (i * 5 + e * 7) % 14
			_peluche_plate(lot, Vector3(rayon[i].x, [0.33, 0.80][e], rayon[i].y), Basis(Vector3.UP, atan2(n.x, n.y)), 0.40)
	_bande("vitre", _vers_centre(p, c, 0.03), 0.14, h - 0.11, 1, c, true)
	for i in range(0, p.size(), 9):
		f.boite("or", Vector3(p[i].x, h * 0.5, p[i].y), Vector3(0.05, h - 0.14, 0.05), 0.6)
	f.moulure("lumiere", _hausser(_vers_centre(p, c, -0.005), 0.125), Fabrique.rect(0.05, 0.03), Vector3.UP)
	f.moulure("or", _hausser(p, 0.095), Fabrique.rect(0.06, 0.03), Vector3.UP)
	f.moulure("lumiere", _hausser(_vers_centre(p, c, 0.0), h - 0.105), Fabrique.rect(0.05, 0.035), Vector3.UP)
	var bord := _vers_centre(p, c, -0.20)
	var fond := _vers_centre(p, c, PlanArcade.COMPTOIR_FOND)
	_entre("comptoir", bord, fond, h, Vector3.UP, 3)
	_bande("comptoir", bord, h - 0.075, h, 1, c, true)
	_entre("comptoir", bord, _vers_centre(p, c, 0.06), h - 0.075, Vector3.DOWN, 1)
	f.moulure("or", _hausser(bord, h - 0.078), Fabrique.rect(0.03, 0.02), Vector3.UP)
	_bande("noir", fond, 0.0, h, 1, c)
	for i in range(2, p.size(), 5):
		var q := _vers_centre(p, c, -0.45)[i]
		f.lampe(Vector3(q.x, 0.35, q.y), Color(0.85, 0.45, 1.0) * 3.0, 2.8)
		f.lampe(Vector3(q.x, 1.9, q.y), CHAUD * 1.8, 2.8)
	for i in 7:                          # des bocaux de billes de verre, et quelques peluches qui attendent leur ami
		var q := _vers_centre(p, c, 0.16 + 0.10 * (i % 2))[10 + i * 6]
		if i % 3 == 1:
			_bocal(Vector3(q.x, h, q.y), i)
		else:
			var n := q - c
			_peluche_plate([14, 0, 12, 11, 0, 13, 9][i], Vector3(q.x, h + 0.165, q.y), Basis(Vector3.UP, atan2(n.x, n.y)), 0.34)
	_etageres()
	for q: Vector2 in [Vector2(5.0, 3.42), Vector2(5.7, 9.05)]:      # bouquets sur le comptoir
		f.tour("cristal", Vector3(q.x, h, q.y), PackedVector2Array([Vector2(0.07, 0), Vector2(0.09, 0.22)]), 8)
		_plante(Vector3(q.x, h + 0.16, q.y), 0.62, 2, 0.0)


func _bocal(p: Vector3, k: int) -> void:
	f.tour("cristal", p, PackedVector2Array([Vector2(0.07, 0.0), Vector2(0.10, 0.05), Vector2(0.10, 0.17), Vector2(0.075, 0.215)]), 14, true)
	f.tour("or", p, PackedVector2Array([Vector2(0.082, 0.205), Vector2(0.082, 0.235), Vector2(0.05, 0.25), Vector2(0.015, 0.265), Vector2(0.02, 0.29), Vector2(0.0, 0.30)]), 14)
	f.ampoule(p + Vector3(0, 0.11, 0), 0.22, [Color(1.0, 0.45, 0.70), Color(0.55, 0.65, 1.0), Color(1.0, 0.72, 0.32)][k % 3])


## Le mur des peluches : quatre arches rétroéclairées, une violette, les autres ambrées.
func _etageres() -> void:
	var c := Vector2(5.4, 5.2)
	var t := PlanArcade.courbe(PlanArcade.ETAGERES, 5)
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
			var nb := int(large * 2.0 / 0.33)
			for i in nb:                                  # les plus rares en haut
				var lot: int = (k * 5 + i * 3 + e * 2) % 8 if e == 0 else ((k + i + e) % 6 + 8 if e == 1 else [14, 15, 12, 13, 11][(k + i) % 5])
				_peluche_plate(lot, Vector3(lerpf(-large, large, (i + 0.5) / nb), y + 0.185, -0.15 + 0.04 * (i % 2)), Basis.IDENTITY, 0.37)
		var teinte := MAUVE * 3.0 if k == 0 else CHAUD * 4.4
		f.lampe(Vector3(0, 1.9, 0.5), teinte, 3.6)
		f.pose = Transform3D.IDENTITY


# --- Les bornes et les stands -----------------------------------------------------------------------------------------------------------

const DEMI_BORNE := 0.385
## Le profil d'une borne debout, de l'arrière-bas à l'avant puis au sommet : z, y.
const PROFIL: Array[Vector2] = [Vector2(-0.39, 0.0), Vector2(0.27, 0.0), Vector2(0.31, 0.09), Vector2(0.25, 0.74), Vector2(0.335, 0.86), Vector2(0.335, 0.955), Vector2(0.12, 1.02),
	Vector2(0.0, 1.60), Vector2(0.15, 1.71), Vector2(0.17, 1.95), Vector2(0.10, 2.02), Vector2(-0.34, 2.02), Vector2(-0.39, 1.84)]
const TUBE_DE := {"glouton": "tube_rose", "meteores": "tube_bleu", "cristaux": "lumiere_violette", "chenille": "tube_vert", "memoire": "lumiere", "danse": "tube_rose", "flipper": "lumiere", "panier": "lumiere",
	"rampe": "tube_bleu", "boites": "tube_rose", "flechettes": "lumiere_violette", "quilles": "tube_bleu", "taupes": "tube_vert", "pince": "tube_rose", "hockey": "tube_bleu"}
const ATLAS := {"bornes": Vector2(1920, 1024), "flippers": Vector2(1024, 1024), "enseignes_jeux": Vector2(1024, 768), "decor_jeux": Vector2(1536, 1024), "peluches": Vector2(768, 768)}


func _jeux() -> void:
	for i in PlanArcade.BORNES.size():
		var jeu: String = PlanArcade.BORNES[i][0]
		var p := PlanArcade.borne(i)
		f.section = "jeux_c" if p.origin.x > 1.0 else "jeux_a" if p.origin.z > -1.2 else "jeux_b"
		f.pose = p
		match jeu:
			"flipper": _borne_flipper()
			"danse": _borne_danse()
			"panier": _stand_panier()
			"rampe": _stand_rampe()
			"boites": _stand_boites()
			"flechettes": _stand_flechettes()
			"quilles": _stand_quilles()
			"taupes": _stand_taupes()
			"pince": _stand_pince()
			"hockey": _stand_hockey()
			_: _borne(jeu)
		_cadre_des_scores(i)


## Un morceau d'une grande image, en points, sur un rectangle debout.
func _image(m: String, r: Rect2, p: Vector3, b: Basis, l: float, h: float) -> void:
	var t: Vector2 = ATLAS[m]
	_panneau(m, p, b, l, h, r.position.x / t.x, r.end.x / t.x, r.position.y / t.y, r.end.y / t.y)


func _enseigne_de(k: int, p: Vector3, b: Basis, l: float) -> void:
	_image("enseignes_jeux", Rect2(k % 2 * 512 + 1, k / 2 * 128 + 1, 510, 126), p, b, l, l * 0.247)


func _motif(k: int, p: Vector3, b: Basis, l: float, h: float) -> void:
	_image("decor_jeux", Rect2(k % 3 * 512 + 1, k / 3 * 512 + 1, 510, 510), p, b, l, h)


## Une bande tendue en travers, d'un point du profil (z, y) au suivant ; elle regarde vers l'avant quand on monte.
func _pli(m: String, a: Vector2, b: Vector2, demi: float, x := 0.0, pas := 0.5) -> void:
	var d := (b - a).normalized()
	f.pan(m, Vector3(x - demi, a.y, a.x), Vector3(x + demi, a.y, a.x), Vector3(x + demi, b.y, b.x), Vector3(x - demi, b.y, b.x), Vector3(0, -d.x, d.y), pas)


## Un flanc découpé suivant le profil ; `r` : le morceau de l'image qui le couvre, ou rien.
func _flanc(m: String, profil: Array[Vector2], x: float, cote: float, r := Rect2()) -> void:
	var s := f.surface(m)
	var o := s.v.size()
	var plan := PackedVector2Array(profil)
	var boite_ := Rect2(plan[0], Vector2.ZERO)
	for q in plan:
		boite_ = boite_.expand(q)
	for q in plan:
		var uv := q
		if r.has_area():
			var k := (q - boite_.position) / boite_.size
			uv = (r.position + Vector2(k.x if cote < 0.0 else 1.0 - k.x, 1.0 - k.y) * r.size) / (ATLAS[m] as Vector2)
		f.sommet(s, Vector3(x, q.y, q.x), Vector3(cote, 0, 0), uv)
	var t := Geometry2D.triangulate_polygon(plan)
	for i in range(0, t.size(), 3):
		f.carre(s, o + t[i], o + t[i + 1], o + t[i + 2], o + t[i + 2])


## Le chant d'un flanc : un ruban de lumière qui suit le profil.
func _chant(m: String, profil: Array[Vector2], x: float, large := 0.05, de := 0) -> void:
	var c := PackedVector3Array()
	for i in range(de, profil.size()):
		c.append(Vector3(x, profil[i].y, profil[i].x))
	f.moulure(m, c, Fabrique.rect(0.016, large), Vector3.RIGHT)


## Une pièce ronde couchée : `axe` est la direction de sa hauteur.
func _rond_vers(m: String, p: Vector3, axe: Vector3, profil: PackedVector2Array, cotes := 14, lisse := false) -> void:
	var avant := f.pose
	f.pose = avant * Transform3D(Basis(Quaternion(Vector3.UP, axe.normalized())), p)
	f.tour(m, Vector3.ZERO, profil, cotes, lisse)
	f.pose = avant


func _bouton(p: Vector3, b: Basis, r: float, m: String) -> void:
	_rond_vers("or", p, b.z, PackedVector2Array([Vector2(r * 1.4, 0.0), Vector2(r * 1.4, 0.006), Vector2(r * 1.05, 0.010)]), 12)
	_rond_vers(m, p, b.z, PackedVector2Array([Vector2(r, 0.004), Vector2(r, 0.018), Vector2(r * 0.6, 0.024), Vector2(0.0, 0.025)]), 12, true)


func _manche_a_balai(p: Vector3, m: String, t := 1.0) -> void:
	f.tour("or", p, PackedVector2Array([Vector2(0.036 * t, 0), Vector2(0.030 * t, 0.012 * t), Vector2(0.009 * t, 0.018 * t), Vector2(0.008 * t, 0.085 * t)]), 12)
	_galbe(m, p + Vector3(0, 0.105 * t, 0), Basis.IDENTITY, Vector3.ONE * 0.026 * t, 1.0, 12, 8)


## Une borne debout : flancs peints, écran où tourne une vraie partie, manche, boutons, fronton allumé.
func _borne(jeu: String) -> void:
	var k := PeintreArcade.BORNES.find(jeu)
	var tube: String = TUBE_DE[jeu]
	var d := DEMI_BORNE
	for x: float in [-1.0, 1.0]:
		_flanc("bornes", PROFIL, x * (d + 0.024), x, Rect2(k * 320 + 1, 449, 318, 574))
		_flanc("coque_noire", PROFIL, x * (d - 0.022), -x)
		_chant(tube, PROFIL, x * d, 0.048, 1)
	var e := d - 0.02
	_pli("coque_noire", Vector2(0.28, 0.0), Vector2(0.28, 0.09), e)
	_pli("coque_noire", Vector2(0.27, 0.09), Vector2(0.215, 0.74), e)
	_pli("coque_noire", Vector2(0.215, 0.74), Vector2(0.30, 0.86), e)
	_pli("or", Vector2(0.305, 0.86), Vector2(0.305, 0.93), e)
	_pli("coque", Vector2(0.305, 0.93), Vector2(0.095, 0.995), e, 0.0, 0.2)
	_pli("coque_noire", Vector2(0.095, 0.995), Vector2(-0.025, 1.60), e)
	_pli("coque_noire", Vector2(-0.025, 1.60), Vector2(0.12, 1.70), e)
	_pli("coque_noire", Vector2(0.12, 1.70), Vector2(0.14, 1.95), e)
	_pli("coque_noire", Vector2(0.14, 1.95), Vector2(0.07, 2.0), e)
	_pli("coque_noire", Vector2(0.07, 2.0), Vector2(-0.34, 2.0), e)
	f.pan("coque_noire", Vector3(-e, 0, -0.385), Vector3(e, 0, -0.385), Vector3(e, 1.9, -0.385), Vector3(-e, 1.9, -0.385), Vector3.FORWARD, 0.6)
	# L'écran, un peu penché en arrière.
	var b := Basis(Vector3.RIGHT, -atan2(0.12, 0.605))
	_image("bornes", Rect2(k * 320 + 6, 6, 308, 308), Vector3(0, 1.30, 0.040), b, 0.56, 0.56)
	_cadre_or(Vector3(0, 1.30, 0.040), b, 0.585, 0.585, 0.022)
	_image("bornes", Rect2(k * 320 + 1, 321, 318, 126), Vector3(0, 1.825, 0.142), Basis(Vector3.RIGHT, -0.08), 0.68, 0.235)
	# La porte aux tickets, le papillon et une fente qui luit.
	_motif(5, Vector3(0, 0.47, 0.252), Basis(Vector3.RIGHT, -0.084), 0.36, 0.36)
	f.boite("or", Vector3(0, 0.215, 0.265), Vector3(0.16, 0.035, 0.012), 1.0)
	f.boite(tube, Vector3(0, 0.215, 0.273), Vector3(0.12, 0.010, 0.004), 1.0)
	f.boite(tube, Vector3(0, 0.055, 0.284), Vector3(0.62, 0.014, 0.008), 1.0)
	# Le pupitre.
	var pupitre := Basis(Vector3.RIGHT, -PI * 0.5 + 0.30)
	_manche_a_balai(Vector3(-0.19, 0.965, 0.20), "velours_rouge")
	for i in 3:
		_bouton(Vector3(0.05 + 0.095 * i, 0.968 - 0.012 * (i % 2), 0.20 - 0.028 * (i % 2)), pupitre, 0.021, ["tube_rose", "tube_bleu", "lumiere"][i])
	f.ampoule(Vector3(-0.36, 1.98, 0.10), 0.14)
	f.ampoule(Vector3(0.36, 1.98, 0.10), 0.14)
	f.lampe(Vector3(0, 1.35, 0.75), {"tube_rose": Color(1.0, 0.35, 0.65), "tube_bleu": Color(0.35, 0.65, 1.0), "tube_vert": Color(0.40, 1.0, 0.60), "lumiere": CHAUD}.get(tube, MAUVE) * 3.0, 2.4)
	f.lampe(Vector3(0, 0.25, 0.7), MAUVE * 1.6, 1.8)


func _borne_flipper() -> void:
	var d := 0.36
	var profil: Array[Vector2] = [Vector2(-0.70, 0.66), Vector2(0.66, 0.52), Vector2(0.69, 0.56), Vector2(0.69, 0.92), Vector2(0.66, 0.95), Vector2(-0.52, 1.12), Vector2(-0.70, 1.12)]
	for x: float in [-1.0, 1.0]:
		_flanc("flippers", profil, x * d, x, Rect2(577, 442, 446, 196))
		_flanc("coque_noire", profil, x * (d - 0.035), -x)
		f.moulure("or", PackedVector3Array([Vector3(x * (d - 0.017), 0.955, 0.67), Vector3(x * (d - 0.017), 1.125, -0.52)]), Fabrique.rect(0.044, 0.018), Vector3.UP)
		_bouton(Vector3(x * d, 0.84, 0.50), Basis(Vector3.UP, x * PI * 0.5), 0.017, "tube_rose")
		for z: float in [0.60, -0.62]:                              # les pieds
			f.moulure("or", PackedVector3Array([Vector3(x * (d - 0.02), 0.60, z), Vector3(x * (d + 0.012), 0.03, z + 0.035 * signf(z))]), Fabrique.rect(0.05, 0.045), Vector3.BACK)
			f.tour("or", Vector3(x * (d + 0.012), 0, z + 0.035 * signf(z)), PackedVector2Array([Vector2(0.036, 0.0), Vector2(0.036, 0.014), Vector2(0.012, 0.03)]), 10)
	f.pan("coque_noire", Vector3(-d, 0.52, 0.66), Vector3(d, 0.52, 0.66), Vector3(d, 0.66, -0.70), Vector3(-d, 0.66, -0.70), Vector3.DOWN, 0.5)
	_pli("coque", Vector2(0.69, 0.53), Vector2(0.69, 0.93), d - 0.01)
	_image("flippers", Rect2(578, 662, 444, 176), Vector3(0, 0.745, 0.697), Basis.IDENTITY, 0.62, 0.26)
	f.boite("or", Vector3(0, 0.945, 0.665), Vector3(d * 2.0, 0.030, 0.055), 1.0)
	# Le plateau, sa vitre, et trois fleurs en relief.
	var pente := atan2(0.155, 1.12)
	var b := Basis(Vector3.RIGHT, -PI * 0.5 + pente)
	var milieu := Vector3(0, 0.962, 0.07)
	_image("flippers", Rect2(2, 2, 556, 956), milieu, b, 0.65, 1.12)
	for q: Vector2 in [Vector2(132, 250), Vector2(254, 250), Vector2(193, 338)]:
		var p := milieu + b * Vector3((q.x / 420.0 - 0.5) * 0.65, (0.5 - q.y / 720.0) * 1.12, 0.0)
		_rond_vers("or", p, b.z, PackedVector2Array([Vector2(0.026, 0.0), Vector2(0.026, 0.018), Vector2(0.014, 0.020)]), 10)
		_rond_vers("lumiere", p, b.z, PackedVector2Array([Vector2(0.030, 0.018), Vector2(0.026, 0.028), Vector2(0.0, 0.032)]), 10, true)
		f.ampoule(p + Vector3(0, 0.03, 0), 0.10)
	_panneau("vitre", milieu + b.z * 0.052, b, 0.66, 1.13)
	_rond_vers("or", Vector3(0.27, 0.78, 0.69), Vector3.BACK, PackedVector2Array([Vector2(0.020, 0.0), Vector2(0.010, 0.01), Vector2(0.008, 0.06), Vector2(0.020, 0.07), Vector2(0.018, 0.085), Vector2(0.0, 0.09)]), 10)
	# Le fronton.
	f.boite("coque_noire", Vector3(0, 1.56, -0.62), Vector3(0.80, 0.90, 0.18), 0.6)
	_image("flippers", Rect2(578, 2, 444, 416), Vector3(0, 1.60, -0.524), Basis.IDENTITY, 0.74, 0.69)
	_cadre_or(Vector3(0, 1.60, -0.52), Basis.IDENTITY, 0.76, 0.71, 0.025)
	f.boite("coque", Vector3(0, 1.175, -0.53), Vector3(0.74, 0.10, 0.02), 1.0)
	f.boite("tube_rose", Vector3(0, 1.175, -0.518), Vector3(0.40, 0.022, 0.006), 1.0)
	for x: float in [-1.0, 1.0]:
		f.moulure("lumiere", PackedVector3Array([Vector3(x * 0.405, 1.12, -0.535), Vector3(x * 0.405, 2.02, -0.535)]), Fabrique.rect(0.014, 0.014), Vector3.BACK)
	f.moulure("or", PackedVector3Array([Vector3(-0.41, 2.02, -0.62), Vector3(0.41, 2.02, -0.62)]), Fabrique.rect(0.20, 0.03), Vector3.UP)
	f.guirlande(PackedVector3Array([Vector3(-0.36, 2.05, -0.55), Vector3(0.36, 2.05, -0.55)]), 0.12, 0.10, 0.5)
	f.lampe(Vector3(0, 1.45, 0.1), CHAUD * 3.4, 2.2)
	f.lampe(Vector3(0, 0.3, 0.2), MAUVE * 1.8, 1.8)


func _borne_danse() -> void:
	# Le tapis où l'on danse, au ras du sol.
	f.boite("coque_noire", Vector3(0, 0.006, 0.36), Vector3(1.08, 0.012, 1.08), 0.6)
	_motif(4, Vector3(0, 0.0135, 0.36), Basis(Vector3.RIGHT, -PI * 0.5), 1.0, 1.0)
	for x: float in [-1.0, 1.0]:
		f.boite("tube_rose", Vector3(x * 0.52, 0.008, 0.36), Vector3(0.018, 0.018, 1.06), 1.0)
		f.boite("tube_bleu", Vector3(0, 0.008, 0.36 + x * 0.52), Vector3(1.06, 0.018, 0.018), 1.0)
	# Le meuble : un socle, le grand écran, deux colonnes de haut-parleurs.
	f.boite("coque_noire", Vector3(0, 0.48, -0.72), Vector3(1.06, 0.96, 0.50), 0.6)
	_motif(5, Vector3(0, 0.47, -0.465), Basis.IDENTITY, 0.70, 0.70)
	f.boite("or", Vector3(0, 0.965, -0.71), Vector3(1.10, 0.03, 0.56), 1.0)
	f.boite("coque_noire", Vector3(0, 1.46, -0.76), Vector3(1.0, 0.96, 0.40), 0.6)
	_image("bornes", Rect2(1600 + 24, 6, 272, 308), Vector3(0, 1.46, -0.552), Basis.IDENTITY, 0.80, 0.86)
	_cadre_or(Vector3(0, 1.46, -0.55), Basis.IDENTITY, 0.83, 0.89, 0.028)
	for x: float in [-1.0, 1.0]:
		f.boite("coque", Vector3(x * 0.71, 0.98, -0.71), Vector3(0.36, 1.96, 0.46), 0.6)
		f.moulure("lumiere_violette", PackedVector3Array([Vector3(x * 0.885, 0.03, -0.478), Vector3(x * 0.885, 1.95, -0.478)]), Fabrique.rect(0.016, 0.016), Vector3.BACK)
		f.moulure("tube_rose", PackedVector3Array([Vector3(x * 0.535, 0.03, -0.478), Vector3(x * 0.535, 1.95, -0.478)]), Fabrique.rect(0.016, 0.016), Vector3.BACK)
		for y: float in [0.36, 0.80, 1.24, 1.66]:
			var r := 0.145 if y < 1.0 else 0.115
			var p := Vector3(x * 0.71, y, -0.482)
			_rond_vers("or", p, Vector3.BACK, PackedVector2Array([Vector2(r, 0.0), Vector2(r, 0.022), Vector2(r * 0.90, 0.026)]), 20)
			_rond_vers("cuir", p, Vector3.BACK, PackedVector2Array([Vector2(r * 0.90, 0.022), Vector2(r * 0.62, 0.006), Vector2(r * 0.36, 0.004)]), 20, true)
			_rond_vers("tube_bleu" if y < 1.0 else "tube_rose", p, Vector3.BACK, PackedVector2Array([Vector2(r * 0.36, 0.004), Vector2(r * 0.26, 0.020), Vector2(0.0, 0.026)]), 14, true)
	f.boite("coque_noire", Vector3(0, 2.13, -0.71), Vector3(1.82, 0.44, 0.40), 0.6, true)
	_enseigne_de(7, Vector3(0, 2.13, -0.505), Basis.IDENTITY, 1.66)
	f.guirlande(PackedVector3Array([Vector3(-0.88, 2.38, -0.52), Vector3(0.88, 2.38, -0.52)]), 0.16, 0.12, 0.8)
	f.lampe(Vector3(0, 1.5, 0.3), Color(1.0, 0.35, 0.65) * 5.0, 3.2)
	f.lampe(Vector3(0, 0.4, 0.5), Color(0.40, 0.60, 1.0) * 3.0, 2.2)


## Des fils d'or tendus en carreaux, d'un coin le long de `u` et de `v`.
func _grillage(a: Vector3, u: Vector3, v: Vector3, pas: float) -> void:
	var n := u.cross(v).normalized()
	for k: Array in [[u, v], [v, u]]:
		var nb := maxi(roundi((k[0] as Vector3).length() / pas), 1)
		for i in nb + 1:
			var p: Vector3 = a + (k[0] as Vector3) * float(i) / nb
			f.moulure("or", PackedVector3Array([p, p + (k[1] as Vector3)]), Fabrique.rond(0.0045, 3), n)


## Un rideau de velours qui ondule, de `a` à `b` (en bas), haut de `h`.
func _rideau(m: String, a: Vector3, b: Vector3, h: float, plis := 7.0) -> void:
	var l := b - a
	var n := l.normalized().cross(Vector3.UP)
	f.nappe(m, func(u: float, v: float) -> Vector3: return a + l * u + Vector3(0, h * v, 0) + n * 0.035 * sin(u * TAU * plis) * (1.0 - 0.3 * v), int(plis * 6.0), 3, Vector2(l.length(), h), n if n.dot(Vector3.BACK) > 0.0 else -n)


func _stand_panier() -> void:
	var d := 0.76
	# Le meuble, sa pente de velours, son bord rembourré.
	for x: float in [-1.0, 1.0]:
		var flanc: Array[Vector2] = [Vector2(-1.38, 0.0), Vector2(1.26, 0.0), Vector2(1.26, 0.98), Vector2(-1.38, 1.36)]
		_flanc("coque", flanc, x * (d + 0.02), x)
		_flanc("coque_noire", flanc, x * (d - 0.03), -x)
		_chant("lumiere", flanc, x * (d - 0.005), 0.05, 2)
		_chant("or", [Vector2(1.262, 0.0), Vector2(1.262, 0.98)] as Array[Vector2], x * (d - 0.005), 0.05)
		for k in 2:
			_motif(5, Vector3(x * (d + 0.024), 0.52, 0.55 - 1.15 * k), Basis(Vector3.UP, x * PI * 0.5), 0.80, 0.80)
		# Les montants et leurs filets.
		for z: float in [-1.32, 0.10]:
			f.moulure("or", PackedVector3Array([Vector3(x * d, 0.9, z), Vector3(x * d, 3.12, z)]), Fabrique.rond(0.026, 8), Vector3.BACK)
		f.moulure("or", PackedVector3Array([Vector3(x * d, 3.10, -1.32), Vector3(x * d, 3.10, 0.10)]), Fabrique.rond(0.026, 8), Vector3.UP)
		_grillage(Vector3(x * d, 1.32, -1.30), Vector3(0, 0, 1.38), Vector3(0, 1.76, 0), 0.155)
	_pli("velours_rouge", Vector2(1.15, 0.812), Vector2(-1.35, 1.18), d - 0.03, 0.0, 0.3)
	_pli("coque_noire", Vector2(1.26, 0.0), Vector2(1.26, 0.90), d - 0.02)
	_enseigne_de(0, Vector3(0, 0.55, 1.268), Basis.IDENTITY, 1.34)
	f.moulure("velours_rouge", PackedVector3Array([Vector3(-d + 0.02, 0.955, 1.235), Vector3(d - 0.02, 0.955, 1.235)]), Fabrique.rond(0.050, 10), Vector3.UP)
	f.boite("tube_rose", Vector3(0, 0.05, 1.272), Vector3(1.40, 0.018, 0.010), 1.0)
	# Le fond et l'enseigne.
	f.boite("coque_noire", Vector3(0, 2.15, -1.37), Vector3(d * 2.0, 1.95, 0.05), 0.5)
	for x: float in [-0.5, 0.5]:
		_motif(3, Vector3(x * d, 2.13, -1.338), Basis.IDENTITY, d - 0.03, 1.60)
	f.boite("coque_noire", Vector3(0, 3.28, -0.62), Vector3(1.72, 0.44, 0.12), 0.6, true)
	_enseigne_de(0, Vector3(0, 3.28, -0.554), Basis.IDENTITY, 1.66)
	for x: float in [-1.0, 1.0]:
		f.moulure("or", PackedVector3Array([Vector3(x * d, 3.10, -0.62), Vector3(x * d, 3.28, -0.62)]), Fabrique.rond(0.02, 6), Vector3.BACK)
	f.guirlande(PackedVector3Array([Vector3(-0.84, 3.52, -0.60), Vector3(0.84, 3.52, -0.60)]), 0.16, 0.13, 1.0)
	f.lampe(Vector3(0, 2.6, -0.2), CHAUD * 7.0, 3.6)
	f.lampe(Vector3(0, 1.5, 0.5), Color(1.0, 0.45, 0.60) * 3.0, 2.6)


func _stand_rampe() -> void:
	var g := -0.49                              # le bord gauche, où attendent les boules
	var profil: Array[Vector2] = [Vector2(-1.60, 0.0), Vector2(1.43, 0.0), Vector2(1.43, 0.72), Vector2(-0.36, 0.86), Vector2(-0.52, 1.10), Vector2(-1.36, 1.92), Vector2(-1.60, 1.92)]
	for x: float in [-1.0, 1.0]:
		_flanc("coque", profil, x * 0.525, x)
		_flanc("coque_noire", profil, x * 0.487, -x)
		_chant("tube_bleu", profil, x * 0.506, 0.044, 2)
		for k in 2:
			_motif(5, Vector3(x * 0.530, 0.36, 0.85 - 1.0 * k), Basis(Vector3.UP, x * PI * 0.5), 0.60, 0.60)
	_pli("coque_noire", Vector2(1.43, 0.0), Vector2(1.43, 0.70), 0.50)
	_enseigne_de(1, Vector3(0, 0.36, 1.436), Basis.IDENTITY, 0.94)
	f.boite("or", Vector3(0, 0.695, 1.42), Vector3(1.04, 0.035, 0.05), 1.0)
	# La gouttière, la piste, et son tremplin.
	f.pan("cuir", Vector3(g, 0.648, 1.40), Vector3(-0.355, 0.648, 1.40), Vector3(-0.355, 0.648, 0.30), Vector3(g, 0.648, 0.30), Vector3.UP, 0.5)
	f.boite("or", Vector3(-0.350, 0.665, 0.50), Vector3(0.014, 0.05, 1.84), 0.6)
	var a := Rampe.DEPART
	var s := Rampe.SAUT
	f.pan("piste", Vector3(-0.343, a.y, 1.40), Vector3(0.485, a.y, 1.40), Vector3(0.485, s.y, s.z + 0.12), Vector3(-0.343, s.y, s.z + 0.12), Vector3(0, 1, 0.04).normalized(), 0.4)
	var bosse := PackedVector2Array([Vector2(s.z + 0.12, s.y), Vector2(s.z + 0.05, s.y + 0.012), Vector2(s.z, s.y + 0.045), Vector2(s.z - 0.03, s.y + 0.05)])
	for i in 3:
		_pli("piste", bosse[i], bosse[i + 1], 0.485, 0.0, 0.5)
	f.boite("lumiere", Vector3(0, s.y + 0.046, s.z - 0.034), Vector3(0.96, 0.012, 0.012), 1.0)
	_pli("coque_noire", Vector2(s.z - 0.04, 0.50), Vector2(s.z - 0.04, s.y + 0.045), 0.485)
	f.pan("coque_noire", Vector3(-0.485, 0.78, -0.44), Vector3(0.485, 0.78, -0.44), Vector3(0.485, 0.78, -0.68), Vector3(-0.485, 0.78, -0.68), Vector3.UP, 0.5)
	# La cible aux lunes, cerclée d'or.
	var bas := Rampe.BAS
	var haut := Rampe.HAUT
	var pente := atan2(haut.y - bas.y, bas.z - haut.z)
	var b := Basis(Vector3.RIGHT, -(PI * 0.5 - pente))
	_motif(1, (bas + haut) * 0.5, b, 0.97, bas.distance_to(haut))
	for l in Rampe.LUNES:
		var c := bas.lerp(haut, l.y) + Vector3(l.x, 0, 0) + b.z * 0.006
		var tour_ := PackedVector3Array()
		var n := 20 if l.z < 0.2 else 30
		for i in n:
			tour_.append(c + b * Vector3(sin(TAU * i / n), cos(TAU * i / n), 0) * l.z)
		f.moulure("lumiere" if l.w >= 50.0 else ("tube_vert" if l.w <= 20.0 else "tube_bleu"), tour_, Fabrique.rond(0.008, 5), b.z, true)
	# Le fronton.
	f.boite("coque_noire", Vector3(0, 2.02, -1.54), Vector3(1.06, 0.34, 0.12), 0.6, true)
	_enseigne_de(1, Vector3(0, 2.02, -1.474), Basis.IDENTITY, 1.02)
	_pli("coque_noire", Vector2(-1.51, 1.60), Vector2(-1.51, 1.86), 0.49)
	f.guirlande(PackedVector3Array([Vector3(-0.50, 2.22, -1.50), Vector3(0.50, 2.22, -1.50)]), 0.14, 0.12, 0.8)
	f.lampe(Vector3(0, 1.8, -0.5), Color(0.45, 0.65, 1.0) * 4.0, 2.6)
	f.lampe(Vector3(0, 1.3, 0.8), CHAUD * 3.0, 2.4)


func _stand_boites() -> void:
	var d := 1.16
	# Le comptoir où attendent les balles.
	f.boite("coque", Vector3(0, 0.45, 1.0), Vector3(d * 2.0, 0.90, 0.22), 0.5)
	f.boite("comptoir", Vector3(0, 0.913, 1.0), Vector3(d * 2.0 + 0.06, 0.03, 0.30), 0.5, true)
	_enseigne_de(2, Vector3(0, 0.47, 1.114), Basis.IDENTITY, 1.50)
	for x: float in [-1.0, 1.0]:
		_motif(5, Vector3(x * 0.95, 0.47, 1.113), Basis.IDENTITY, 0.36, 0.36)
	f.boite("tube_rose", Vector3(0, 0.045, 1.116), Vector3(d * 1.96, 0.018, 0.010), 1.0)
	# La tablette des pyramides.
	var t := Boites.TABLETTE
	var q := Boites.TABLETTE_DEMI
	f.boite("coque_noire", Vector3(t.x, t.y * 0.5 - 0.02, t.z), Vector3(q.x * 2.0 - 0.06, t.y - 0.04, q.y * 2.0 - 0.04), 0.5)
	f.boite("comptoir", Vector3(t.x, t.y - 0.018, t.z), Vector3(q.x * 2.0, 0.036, q.y * 2.0), 0.4, true)
	f.boite("lumiere", Vector3(t.x, t.y - 0.018, t.z + q.y + 0.004), Vector3(q.x * 2.0, 0.012, 0.008), 1.0)
	_motif(5, Vector3(t.x, 0.48, t.z + q.y - 0.015), Basis.IDENTITY, 0.80, 0.80)
	# Les rideaux, les montants et l'auvent rayé.
	_rideau("velours_rouge", Vector3(-d, 0, -1.10), Vector3(d, 0, -1.10), 2.45, 11.0)
	for x: float in [-1.0, 1.0]:
		_rideau("velours_rouge", Vector3(x * d, 0, -1.08), Vector3(x * d, 0, 0.10), 2.45, 5.0)
		for z: float in [-1.10, 1.05]:
			f.moulure("or", PackedVector3Array([Vector3(x * d, 0.0, z), Vector3(x * d, 2.52, z)]), Fabrique.rond(0.030, 8), Vector3.BACK)
			f.tour("or", Vector3(x * d, 2.52, z), PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.06, 0.03), Vector2(0.05, 0.08), Vector2(0.0, 0.11)]), 10, true)
	var n := 12
	for i in n:
		var x0 := lerpf(-d - 0.06, d + 0.06, float(i) / n)
		var x1 := lerpf(-d - 0.06, d + 0.06, float(i + 1) / n)
		var m := "velours_rouge" if i % 2 == 0 else "etoffe_or"
		f.pan(m, Vector3(x0, 2.44, 1.16), Vector3(x1, 2.44, 1.16), Vector3(x1, 2.72, 0.05), Vector3(x0, 2.72, 0.05), Vector3(0, 0.97, 0.24), 0.6)
		f.pan(m, Vector3(x0, 2.44, -1.16), Vector3(x1, 2.44, -1.16), Vector3(x1, 2.72, 0.05), Vector3(x0, 2.72, 0.05), Vector3(0, 0.97, -0.24), 0.6)
		var s := f.surface(m)                                      # les festons
		for z: float in [1.0, -1.0]:
			var o := s.v.size()
			for k in 7:
				var a := PI * k / 6.0
				f.sommet(s, Vector3(lerpf(x0, x1, 0.5 - 0.5 * cos(a)), 2.44 - 0.03 - 0.13 * sin(a), 1.162 * z), Vector3(0, 0, z), Vector2(k / 6.0, 0))
			f.sommet(s, Vector3(x0, 2.445, 1.162 * z), Vector3(0, 0, z), Vector2(0, 1))
			f.sommet(s, Vector3(x1, 2.445, 1.162 * z), Vector3(0, 0, z), Vector2(1, 1))
			for k in 6:
				f.carre(s, o + 7 if k < 3 else o + 8, o + k, o + k + 1, o + k + 1)
			f.carre(s, o + 7, o + 3, o + 8, o + 8)
	f.guirlande(PackedVector3Array([Vector3(-d, 2.50, 1.20), Vector3(d, 2.50, 1.20)]), 0.2, 0.14, 1.0)
	f.boite("coque_noire", Vector3(0, 2.90, 0.10), Vector3(1.66, 0.42, 0.08), 0.6, true)
	_enseigne_de(2, Vector3(0, 2.90, 0.145), Basis.IDENTITY, 1.60)
	_enseigne_de(2, Vector3(0, 2.90, 0.055), Basis(Vector3.UP, PI), 1.60)
	for i in 6:                                                  # des peluches à gagner, pendues sous l'auvent
		var x := lerpf(-0.94, 0.94, i / 5.0)
		if absf(x) > 0.5:
			_peluche_plate([1, 8, 9, 3, 4, 6][i], Vector3(x, 1.98, -0.98), Basis.IDENTITY, 0.34)
			_peluche_plate([5, 0, 2, 12, 7, 10][i], Vector3(x, 1.55, -0.98), Basis.IDENTITY, 0.34)
	f.lampe(Vector3(0, 2.2, 0.0), CHAUD * 9.0, 3.4)
	f.lampe(Vector3(0, 1.2, 0.4), CHAUD * 3.0, 2.4)


func _peluche_plate(lot: int, p: Vector3, b: Basis, t: float) -> void:
	_image("peluches", Rect2(lot % 4 * 192 + 1, lot / 4 * 192 + 1, 190, 190), p, b, t, t)


func _stand_flechettes() -> void:
	var c := Flechettes.CENTRE
	f.boite("coque_noire", Vector3(0, 1.30, -1.31), Vector3(1.24, 2.60, 0.18), 0.4)
	for x: float in [-1.0, 1.0]:
		f.moulure("lumiere_violette", PackedVector3Array([Vector3(x * 0.60, 0.06, -1.212), Vector3(x * 0.60, 2.55, -1.212)]), Fabrique.rect(0.016, 0.016), Vector3.BACK)
		f.moulure("or", PackedVector3Array([Vector3(x * 0.625, 0.0, -1.215), Vector3(x * 0.625, 2.62, -1.215)]), Fabrique.rect(0.035, 0.035), Vector3.BACK)
	_rond_vers("cuir", Vector3(c.x, c.y, -1.218), Vector3.BACK, PackedVector2Array([Vector2(0.46, 0.0), Vector2(0.46, 0.012), Vector2(0.44, 0.020), Vector2(0.0, 0.020)]), 36)
	_rond_vers("or", Vector3(c.x, c.y, -1.218), Vector3.BACK, PackedVector2Array([Vector2(0.47, 0.0), Vector2(0.47, 0.022), Vector2(0.455, 0.022)]), 36)
	var s := f.surface("decor_jeux")                         # la cible, découpée en rond
	var o := s.v.size()
	f.sommet(s, Vector3(c.x, c.y, c.z), Vector3.BACK, Vector2(256, 256) / (ATLAS["decor_jeux"] as Vector2))
	for i in 49:
		var a := TAU * i / 48.0
		var q := Vector2(sin(a), cos(a)) * 0.352
		f.sommet(s, Vector3(c.x + q.x, c.y + q.y, c.z), Vector3.BACK, (Vector2(256, 256) + Vector2(q.x, -q.y) / 0.72 * 512.0) / (ATLAS["decor_jeux"] as Vector2))
	for i in 48:
		f.carre(s, o, o + 1 + i, o + 2 + i, o + 2 + i)
	_rond_vers("lumiere", Vector3(c.x, c.y, c.z - 0.012), Vector3.BACK, PackedVector2Array([Vector2(0.372, 0.0), Vector2(0.372, 0.014), Vector2(0.354, 0.014)]), 36)
	_enseigne_de(3, Vector3(0, 2.40, -1.212), Basis.IDENTITY, 1.10)
	_motif(5, Vector3(0, 0.72, -1.214), Basis.IDENTITY, 0.72, 0.72)
	f.boite("comptoir", Vector3(0, 1.14, -1.14), Vector3(0.90, 0.03, 0.16), 0.5, true)
	f.guirlande(PackedVector3Array([Vector3(-0.56, 2.66, -1.24), Vector3(0.56, 2.66, -1.24)]), 0.14, 0.12, 0.8)
	f.boite("or", Vector3(0, 0.004, 0.74), Vector3(1.10, 0.008, 0.045), 1.0)          # la ligne à ne pas dépasser
	f.lampe(Vector3(0, 2.1, -0.6), CHAUD * 5.0, 2.4)


func _stand_quilles() -> void:
	var sol := Quilles.SOL
	var z0 := 4.35
	var z1 := -4.60
	# La piste : l'image tout entière, du lancer (en bas) aux quilles.
	var s := f.surface("piste")
	var o := s.v.size()
	for j in 19:
		for i in 3:
			f.sommet(s, Vector3((i - 1) * Quilles.DEMI, sol, lerpf(z0, z1, j / 18.0)), Vector3.UP, Vector2(i * 0.5, 1.0 - j / 18.0))
	for j in 18:
		for i in 2:
			f.carre(s, o + j * 3 + i, o + j * 3 + i + 1, o + j * 3 + i + 4, o + j * 3 + i + 3)
	_pli("or", Vector2(z0, 0.0), Vector2(z0, sol + 0.004), 0.74)
	for x: float in [-1.0, 1.0]:
		# Les rigoles, et la bordure où court un ruban de lumière.
		for q: Array in [[Quilles.DEMI, sol, 0.565, 0.028], [0.565, 0.028, 0.655, 0.028], [0.655, 0.028, 0.690, 0.12]]:
			var n := Vector3(-(float(q[3]) - float(q[1])) * x, absf(float(q[2]) - float(q[0])), 0).normalized()
			f.pan("cuir", Vector3(x * float(q[0]), q[1], z0), Vector3(x * float(q[2]), q[3], z0), Vector3(x * float(q[2]), q[3], z1), Vector3(x * float(q[0]), q[1], z1), n if n.y > 0.0 else -n, 0.8)
		f.boite("coque", Vector3(x * 0.715, 0.065, (z0 + z1) * 0.5), Vector3(0.05, 0.13, z0 - z1), 0.8)
		f.boite("tube_bleu", Vector3(x * 0.715, 0.135, (z0 + z1) * 0.5), Vector3(0.022, 0.012, z0 - z1), 1.5)
		f.boite("coque_noire", Vector3(x * 0.70, 0.75, -3.78), Vector3(0.09, 1.50, 1.92), 0.6)
		f.moulure("lumiere_violette", PackedVector3Array([Vector3(x * 0.70, 0.12, -2.815), Vector3(x * 0.70, 1.50, -2.815)]), Fabrique.rect(0.03, 0.012), Vector3.BACK)
	# L'abri des quilles : fond étoilé, bandeau et enseigne.
	_motif(3, Vector3(0, 0.72, -4.66), Basis.IDENTITY, 1.36, 1.30)
	f.boite("coque_noire", Vector3(0, 0.75, -4.70), Vector3(1.48, 1.50, 0.06), 0.6)
	f.boite("coque_noire", Vector3(0, 1.53, -3.78), Vector3(1.50, 0.07, 1.94), 0.6, true)
	f.boite("coque_noire", Vector3(0, 1.22, -2.86), Vector3(1.40, 0.56, 0.07), 0.6, true)
	_enseigne_de(4, Vector3(0, 1.22, -2.822), Basis.IDENTITY, 1.38)
	f.boite("tube_bleu", Vector3(0, 0.945, -2.83), Vector3(1.32, 0.014, 0.014), 1.0)
	f.guirlande(PackedVector3Array([Vector3(-0.68, 1.60, -2.84), Vector3(0.68, 1.60, -2.84)]), 0.17, 0.13, 0.8)
	f.lampe(Vector3(0, 1.2, -3.5), Color(0.55, 0.75, 1.0) * 7.0, 2.4)
	f.lampe(Vector3(0, 1.4, -1.6), Color(0.45, 0.65, 1.0) * 4.0, 3.0)
	f.lampe(Vector3(0, 1.6, 1.5), CHAUD * 3.0, 3.4)
	# Le petit pied où revient la boule.
	f.tour("or", Vector3(0.52, 0, 4.78), PackedVector2Array([Vector2(0.15, 0.0), Vector2(0.15, 0.02), Vector2(0.05, 0.05), Vector2(0.035, 0.10), Vector2(0.035, 0.44), Vector2(0.09, 0.50), Vector2(0.095, 0.545), Vector2(0.075, 0.53)]), 16, true)


func _stand_taupes() -> void:
	var flanc: Array[Vector2] = [Vector2(-0.60, 0.0), Vector2(0.50, 0.0), Vector2(0.50, 0.72), Vector2(-0.52, 0.985), Vector2(-0.60, 0.985)]
	for x: float in [-1.0, 1.0]:
		_flanc("coque", flanc, x * 0.625, x)
		_chant("tube_rose", flanc, x * 0.608, 0.036, 2)
		_motif(5, Vector3(x * 0.630, 0.42, -0.05), Basis(Vector3.UP, x * PI * 0.5), 0.70, 0.70)
	_pli("coque_noire", Vector2(0.50, 0.0), Vector2(0.50, 0.69), 0.60)
	_enseigne_de(5, Vector3(0, 0.38, 0.506), Basis.IDENTITY, 1.14)
	f.boite("or", Vector3(0, 0.695, 0.48), Vector3(1.24, 0.03, 0.05), 1.0)
	# Le pré : son dessus passe exactement par les trous.
	var a := 0.800 + 0.50 * 0.26
	var b := 0.800 - 0.46 * 0.26
	var pente := atan2(0.26, 1.0)
	_motif(2, Vector3(0, (a + b) * 0.5, -0.02), Basis(Vector3.RIGHT, -PI * 0.5 + pente), 1.20, 0.96 / cos(pente))
	for k in 9:
		var c := Champignons.trou(k) + Vector3(0, 0.006, 0)
		var bord := PackedVector3Array()
		for i in 22:
			var g := TAU * i / 22.0
			bord.append(c + Vector3(sin(g) * 0.128, -cos(g) * 0.128 * 0.26, cos(g) * 0.128))
		f.moulure("bois_verni", bord, Fabrique.rond(0.013, 6), Vector3.UP, true)
	# Le dossier.
	f.boite("coque_noire", Vector3(0, 1.30, -0.57), Vector3(1.24, 0.66, 0.08), 0.5)
	for x: float in [-0.5, 0.5]:
		_motif(3, Vector3(x * 0.58, 1.26, -0.525), Basis.IDENTITY, 0.57, 0.50)
	f.boite("coque_noire", Vector3(0, 1.80, -0.57), Vector3(1.30, 0.36, 0.10), 0.5, true)
	_enseigne_de(5, Vector3(0, 1.80, -0.515), Basis.IDENTITY, 1.24)
	f.guirlande(PackedVector3Array([Vector3(-0.58, 2.02, -0.54), Vector3(0.58, 2.02, -0.54)]), 0.145, 0.12, 0.8)
	f.lampe(Vector3(0, 1.6, 0.1), CHAUD * 4.0, 2.2)


func _stand_pince() -> void:
	var d := 0.48
	f.boite("coque", Vector3(0, 0.44, 0), Vector3(d * 2.0, 0.88, d * 2.0), 0.45)
	f.boite("or", Vector3(0, 0.02, 0), Vector3(d * 2.0 + 0.03, 0.04, d * 2.0 + 0.03), 1.0)
	for x: float in [-1.0, 1.0]:
		_motif(5, Vector3(x * (d + 0.004), 0.46, 0), Basis(Vector3.UP, x * PI * 0.5), 0.74, 0.74)
	# Le plancher des lots, percé de la trappe.
	var t := Pince.TRAPPE
	var y := Pince.FOND
	var h := 0.105
	f.boite("velours_rouge", Vector3((t.x + h + d) * 0.5, y - 0.015, 0), Vector3(d - t.x - h, 0.03, d * 2.0), 0.3)
	f.boite("velours_rouge", Vector3((-d + t.x + h) * 0.5, y - 0.015, (-d + t.z - h) * 0.5), Vector3(d + t.x + h, 0.03, t.z - h + d), 0.3)
	f.boite("coque_noire", Vector3((-d + t.x + h) * 0.5, y - 0.09, (d + t.z - h) * 0.5), Vector3(d + t.x + h, 0.02, d - t.z + h), 0.3)
	for q: Array in [[Vector3(t.x + h, y + 0.10, (d + t.z - h) * 0.5), Vector3(0.006, 0.20, d - t.z + h)], [Vector3((-d + t.x + h) * 0.5, y + 0.10, t.z - h), Vector3(d + t.x + h, 0.20, 0.006)]]:
		f.boite("vitre", q[0], q[1], 1.0)
		f.boite("tube_rose", (q[0] as Vector3) + Vector3(0, 0.103, 0), Vector3((q[1] as Vector3).x + 0.004, 0.008, (q[1] as Vector3).z + 0.004), 1.0)
	# La cage de verre.
	var haut := 1.86
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			f.boite("or", Vector3(x * (d - 0.012), (y + haut) * 0.5, z * (d - 0.012)), Vector3(0.028, haut - y, 0.028), 0.4)
			f.boite("tube_rose", Vector3(x * (d - 0.034), (y + haut) * 0.5, z * (d - 0.034)), Vector3(0.010, haut - y, 0.010), 0.6)
		_panneau("vitre", Vector3(x * d, (y + haut) * 0.5, 0), Basis(Vector3.UP, x * PI * 0.5), d * 2.0, haut - y)
	_panneau("vitre", Vector3(0, (y + haut) * 0.5, d), Basis.IDENTITY, d * 2.0, haut - y)
	_motif(3, Vector3(0, (y + haut) * 0.5, -d + 0.02), Basis.IDENTITY, d * 2.0 - 0.05, haut - y)
	f.boite("coque_noire", Vector3(0, (y + haut) * 0.5, -d - 0.01), Vector3(d * 2.0, haut - y, 0.03), 0.6)
	# Le toit et l'enseigne.
	f.boite("coque", Vector3(0, haut + 0.135, 0), Vector3(d * 2.0 + 0.04, 0.27, d * 2.0 + 0.04), 0.45, true)
	f.pan("coque_noire", Vector3(-d, haut - 0.002, -d), Vector3(d, haut - 0.002, -d), Vector3(d, haut - 0.002, d), Vector3(-d, haut - 0.002, d), Vector3.DOWN, 0.4)
	_enseigne_de(6, Vector3(0, haut + 0.135, d + 0.025), Basis.IDENTITY, 0.96)
	for x: float in [-1.0, 1.0]:
		_enseigne_de(6, Vector3(x * (d + 0.024), haut + 0.135, 0), Basis(Vector3.UP, x * PI * 0.5), 0.96)
	f.guirlande(PackedVector3Array([Vector3(-0.44, haut + 0.30, d - 0.02), Vector3(0.44, haut + 0.30, d - 0.02)]), 0.145, 0.12, 0.7)
	# Le pupitre et la porte des lots.
	f.boite("coque", Vector3(0.05, 0.84, d + 0.07), Vector3(0.66, 0.08, 0.16), 0.5, true)
	f.boite("or", Vector3(0.05, 0.875, d + 0.152), Vector3(0.68, 0.012, 0.012), 1.0)
	_manche_a_balai(Vector3(-0.08, 0.88, d + 0.08), "velours_rouge")
	_bouton(Vector3(0.18, 0.88, d + 0.08), Basis(Vector3.RIGHT, -PI * 0.5), 0.030, "tube_rose")
	f.boite("coque_noire", Vector3(t.x + 0.06, 0.36, d + 0.004), Vector3(0.30, 0.34, 0.012), 0.5)
	_cadre_or(Vector3(t.x + 0.06, 0.36, d + 0.012), Basis.IDENTITY, 0.32, 0.36, 0.022)
	f.boite("tube_rose", Vector3(t.x + 0.06, 0.47, d + 0.014), Vector3(0.24, 0.012, 0.006), 1.0)
	_motif(5, Vector3(0.19, 0.38, d + 0.005), Basis.IDENTITY, 0.46, 0.46)
	f.lampe(Vector3(0, 1.75, 0), Color(1.0, 0.75, 0.85) * 5.0, 1.8)
	f.lampe(Vector3(0, 1.4, 0.9), Color(1.0, 0.45, 0.70) * 2.4, 2.0)


func _stand_hockey() -> void:
	var y := TableDeHockey.GLACE
	var d := TableDeHockey.DEMI
	var cage := TableDeHockey.CAGE
	_panneau("glace", Vector3(0, y, 0), Basis(Vector3.RIGHT, -PI * 0.5), d.x * 2.0, d.y * 2.0)
	# Les bandes : un tour rembourré de blanc et d'or, ouvert devant les cages.
	for x: float in [-1.0, 1.0]:
		f.boite("coque", Vector3(x * (d.x + 0.055), y + 0.015, 0), Vector3(0.11, 0.09, d.y * 2.0 + 0.22), 0.4, true)
		f.boite("or", Vector3(x * (d.x + 0.055), y + 0.064, 0), Vector3(0.112, 0.010, d.y * 2.0 + 0.222), 0.6)
		f.boite("tube_bleu", Vector3(x * (d.x + 0.002), y + 0.045, 0), Vector3(0.008, 0.012, d.y * 2.0), 1.0)
	for z: float in [-1.0, 1.0]:
		var tube := "tube_rose" if z > 0.0 else "tube_bleu"
		var l := d.x - cage
		for x: float in [-1.0, 1.0]:
			f.boite("coque", Vector3(x * (cage + l * 0.5), y + 0.015, z * (d.y + 0.055)), Vector3(l, 0.09, 0.11), 0.4, true)
			f.boite("or", Vector3(x * (cage + l * 0.5), y + 0.064, z * (d.y + 0.055)), Vector3(l, 0.010, 0.112), 0.6)
			f.boite(tube, Vector3(x * cage, y + 0.020, z * (d.y + 0.055)), Vector3(0.012, 0.075, 0.11), 0.6)
		f.boite("coque", Vector3(0, y + 0.055, z * (d.y + 0.085)), Vector3(cage * 2.0, 0.026, 0.05), 0.4, true)
		f.boite(tube, Vector3(0, y + 0.071, z * (d.y + 0.085)), Vector3(cage * 2.0, 0.008, 0.03), 0.6)
		f.pan("coque_noire", Vector3(-cage, y - 0.03, z * d.y), Vector3(cage, y - 0.03, z * d.y), Vector3(cage, y - 0.03, z * (d.y + 0.11)), Vector3(-cage, y - 0.03, z * (d.y + 0.11)), Vector3.UP, 0.4)
		# Le bout de la table.
		f.boite("coque_noire", Vector3(0, 0.49, z * (d.y - 0.02)), Vector3(d.x * 2.0 + 0.10, 0.54, 0.14), 0.5)
		_enseigne_de(8, Vector3(0, 0.56, z * (d.y + 0.056)), Basis(Vector3.UP, 0.0 if z > 0.0 else PI), 1.08)
	for x: float in [-1.0, 1.0]:
		f.boite("coque_noire", Vector3(x * (d.x + 0.03), 0.52, 0), Vector3(0.06, 0.50, d.y * 2.0), 0.5)
		for k in 3:
			_motif(5, Vector3(x * (d.x + 0.065), 0.52, (k - 1) * 0.74), Basis(Vector3.UP, x * PI * 0.5), 0.46, 0.46)
		for z: float in [-0.98, 0.98]:
			f.boite("coque", Vector3(x * 0.46, 0.13, z), Vector3(0.20, 0.26, 0.30), 0.4)
			f.boite("or", Vector3(x * 0.46, 0.02, z), Vector3(0.23, 0.04, 0.33), 1.0)
		f.boite("tube_bleu", Vector3(x * (d.x + 0.064), 0.285, 0), Vector3(0.008, 0.012, d.y * 1.9), 1.5)
		# L'arche du score.
		f.moulure("or", PackedVector3Array([Vector3(x * (d.x + 0.14), 0.60, 0), Vector3(x * (d.x + 0.14), 1.72, 0), Vector3(x * (d.x + 0.02), 1.90, 0), Vector3(x * 0.30, 1.96, 0)]), Fabrique.rond(0.030, 8), Vector3.BACK)
		f.ampoule(Vector3(x * (d.x + 0.10), 1.80, 0.03), 0.20)
	f.boite("coque_noire", Vector3(0, 1.93, 0), Vector3(0.66, 0.30, 0.13), 0.4, true)
	for z: float in [-1.0, 1.0]:
		var b := Basis(Vector3.UP, 0.0 if z > 0.0 else PI)
		_cadre_or(Vector3(0, 1.93, z * 0.066), b, 0.64, 0.28, 0.02)
		_enseigne_de(8, Vector3(0, 2.24, z * 0.05), b, 1.10)
	f.boite("coque_noire", Vector3(0, 2.24, 0), Vector3(1.14, 0.29, 0.09), 0.4, true)
	f.guirlande(PackedVector3Array([Vector3(-0.54, 2.42, 0), Vector3(0.54, 2.42, 0)]), 0.135, 0.13, 0.8)
	f.lampe(Vector3(0, 1.7, 0.6), Color(0.70, 0.85, 1.0) * 5.0, 2.6)
	f.lampe(Vector3(0, 1.7, -0.6), Color(0.70, 0.85, 1.0) * 5.0, 2.6)


# --- Le coin du canapé ----------------------------------------------------------------------------------------------------------------

func _canape_rouge() -> void:
	var p := PlanArcade.CANAPE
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


# --- Plantes ---------------------------------------------------------------------------------------------------------------------------------

func _verdure() -> void:
	# Des glycines pendent au bord de la nef, surtout vers l'arrivée ; un peu de lierre les accroche.
	for x: float in [-1.0, 1.0]:
		for k in 15:
			var z := lerpf(19.0, 7.0, (k + alea.randf() * 0.6) / 15.0)
			var p := Vector3(x * (PlanArcade.NEF - 0.12), PlanArcade.PLAFOND + 0.10, z)
			glycine(f, "feuillage_lac", p, alea.randf_range(0.7, 1.45), alea.randf() * PI, 1.35)
			_lierre(p + Vector3(0, 0.12, 0) + _au_hasard(0.15), alea.randf_range(0.6, 1.0), Vector3(-x, -0.1, 0), alea.randf_range(0.9, 1.3))
		for k in 5:                                            # et de part et d'autre de l'enseigne
			var p := Vector3(x * alea.randf_range(3.3, 3.75), PlanArcade.PLAFOND + alea.randf_range(0.1, 0.5), PlanArcade.ENSEIGNE.z + alea.randf_range(-0.5, 0.6))
			glycine(f, "feuillage_lac", p, alea.randf_range(0.8, 1.4), alea.randf() * PI, 1.35)
			_lierre(p, alea.randf_range(0.6, 0.9), Vector3(-x, 0, 1), alea.randf_range(0.9, 1.3))
	# L'entrée, comme un jardin.
	for k in 90:
		var x := alea.randf_range(-7.8, 7.8)
		var y := alea.randf_range(1.4, 4.4)
		if absf(x) < 1.9 or (absf(absf(x) - 5.6) < 1.0 and y < 3.5):
			continue
		_lierre(Vector3(x, y, PlanArcade.ENTREE - 0.12), alea.randf_range(0.8, 1.4), Vector3(0, 0, -1), alea.randf_range(0.6, 1.15))
	# Plantes en pot.
	for q in PlanArcade.PLANTES:
		_plante(Vector3(q[0], 0, q[1]), q[2], q[3], q[4], 1.05)
	for l in PlanArcade.LANTERNES:
		_lanterne(Vector3(l.x, 0, l.y), l.z, alea.randf())


## Derrière l'arrivée : l'arche fleurie qui ramène à la Grande Place, entre deux rideaux de velours.
func _arrivee() -> void:
	var p := PlanArcade.PORTAIL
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

## La façade de l'arcade au bord du jardin : deux colonnes noires, des portes d'or ouvertes sur la lumière, l'enseigne aux
## ampoules et un tapis rouge entre deux cordons. Construite avec les matières de l'arcade, dans la lumière de la place.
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
	# L'enseigne de l'arcade, en plus petit.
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
