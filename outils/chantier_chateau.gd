class_name ChantierChateau
extends ChantierMobilier
## Construit les sept pièces du Château LIFE : grand hall, salle du trône, banquet, bibliothèque, chambre royale, trésor et
## jardin d'hiver. Mesures dans scripts/plan_chateau.gd, meubles dans chantier_mobilier.gd.
##
## Chaque section commence par le nom de sa pièce (« trone_murs ») : le jeu ne montre que les pièces en vue.

const TEMPERE := Color(1.0, 0.72, 0.48)

var _theatre := ChantierTheatre.new()        # ses ailes de vitrail ornent le trône ; son rideau, les fenêtres et le lit


func batir(atelier: Fabrique) -> void:
	f = atelier
	_theatre.f = f
	alea.seed = 1912
	f.vers_soleil = Vector3(-0.55, 0.50, -0.67)
	f.soleil_ = Color(1.25, 0.74, 0.50)
	f.ciel_haut = Color(0.30, 0.20, 0.42)
	f.ciel_bas = Color(0.48, 0.26, 0.24)
	var ombrantes: Array[String] = ["marbre", "marbre_lisse", "marbre_prune", "semis", "soierie", "soierie_rose", "bois_sculpte", "velours_prune", "noir", "livres", "nappe"]
	f.ombrantes = ombrantes
	var feuilles: Array[String] = ["exotique", "fleurs", "feuillage_lac"]
	f.feuilles = feuilles
	_salle_du_trone()
	_grand_hall()
	_banquet()
	_bibliotheque()
	_chambre()
	_tresor()
	_jardin()
	_ambiance("trone", Color(1.0, 0.74, 0.60) * 1.7, 3.4)
	_ambiance("hall", Color(1.0, 0.76, 0.60) * 2.4, 3.2)
	_ambiance("banquet", Color(1.0, 0.72, 0.52) * 3.0)
	_ambiance("biblio", Color(1.0, 0.74, 0.54) * 4.6, 3.6)
	_ambiance("chambre", Color(1.0, 0.74, 0.62) * 3.4)
	_ambiance("tresor", Color(1.0, 0.74, 0.50) * 2.8)
	f.pose = Transform3D.IDENTITY


# --- Outils ------------------------------------------------------------------------------------------------------------------------------

## L'abscisse, le long de ce mur, du point (x, z) du château.
static func _au_mur(piece: String, cote: String, x: float, z: float) -> float:
	return (mur_de(piece, cote).affine_inverse() * Vector3(x, 0, z)).x


func _colonne_royale(p: Vector3, h: float, r: float) -> void:
	f.boite("marbre_prune", p + Vector3(0, 0.15, 0), Vector3(r * 2.9, 0.30, r * 2.9), 0.5)
	f.tour("or", p, PackedVector2Array([Vector2(r * 1.30, 0.30), Vector2(r * 1.40, 0.37), Vector2(r * 1.28, 0.45), Vector2(r * 1.10, 0.49)]), 20)
	var fut := PackedVector2Array([Vector2(r * 1.10, 0.49), Vector2(r, 0.60)])
	for i in range(1, 6):
		fut.append(Vector2(r * (1.0 - 0.10 * i / 5.0), lerpf(0.60, h - 0.74, i / 5.0)))
	f.tour("marbre_lisse", p, fut, 20, true)
	f.tour("or", p, PackedVector2Array([Vector2(r * 0.98, h * 0.34), Vector2(r * 1.10, h * 0.34 + 0.05), Vector2(r * 0.98, h * 0.34 + 0.10)]), 20)
	f.tour("or", p, PackedVector2Array([Vector2(r * 0.90, h - 0.76), Vector2(r * 1.06, h - 0.71), Vector2(r * 0.94, h - 0.65), Vector2(r * 1.00, h - 0.45), Vector2(r * 1.30, h - 0.20), Vector2(r * 1.42, h - 0.14)]), 20)
	for k in 8:                                              # les feuilles du chapiteau
		var a := TAU * k / 8.0
		var d := Vector3(sin(a), 0, cos(a))
		_galbe("or", p + d * r * 1.14 + Vector3(0, h - 0.40, 0), Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.42), Vector3(r * 0.30, 0.21, 0.035), 1.0, 7, 5)
		_galbe("or", p + d * r * 1.46 + Vector3(0, h - 0.21, 0), Basis.IDENTITY, Vector3.ONE * 0.055, 1.0, 6, 4)
	f.boite("marbre_lisse", p + Vector3(0, h - 0.07, 0), Vector3(r * 3.0, 0.14, r * 3.0), 0.6, true)


## Voûte d'arêtes sur toute une pièce : quatre voûtains peints, des nervures d'or sur les arêtes.
func _croisee(piece: String, bas: float, haut: float, tuile := 2.6) -> void:
	var r: Rect2 = PlanChateau.PIECES[piece]
	var c := r.get_center()
	var demi := r.size * 0.5
	f.pose = Transform3D(Basis.IDENTITY, Vector3(c.x, 0, c.y))
	for axe in 2:
		var a := demi.x if axe == 0 else demi.y
		var b := demi.y if axe == 0 else demi.x
		for s: float in [-1.0, 1.0]:
			var forme := func(u: float, v: float) -> Vector3:
				var t := (u * 2.0 - 1.0) * v
				var y := bas + (haut - bas) * sqrt(maxf(1.0 - t * t, 0.0))
				return Vector3(a * t, y, b * s * v) if axe == 0 else Vector3(b * s * v, y, a * t)
			var surf := f.surface("semis")
			var debut := surf.v.size()
			f.nappe("semis", forme, 24, 10, Vector2.ONE, Vector3.DOWN)
			for i in range(debut, surf.v.size()):
				var uv := surf.uv[i]
				var t := (uv.x * 2.0 - 1.0) * uv.y
				surf.uv[i] = Vector2(asin(clampf(t, -1.0, 1.0)) * (a + haut - bas) * 0.5, b * uv.y * s) / tuile
	for sx: float in [-1.0, 1.0]:
		var arete := PackedVector3Array()
		for i in 29:
			var t := lerpf(-1.0, 1.0, i / 28.0)
			arete.append(Vector3(demi.x * t, bas + (haut - bas) * sqrt(maxf(1.0 - t * t, 0.0)) - 0.03, demi.y * t * sx))
		f.moulure("marbre_lisse", arete, Fabrique.rect(0.30, 0.16), Vector3(sx * demi.y, 0, -demi.x).normalized().cross(Vector3.UP).cross(Vector3.UP))
		var fil := PackedVector3Array()
		for q in arete:
			fil.append(q + Vector3(0, -0.10, 0))
		f.moulure("or", fil, Fabrique.rond(0.055, 6), Vector3(demi.y, 0, -demi.x * sx).normalized())
	f.tour("or", Vector3(0, haut - 0.42, 0), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.10, 0.05), Vector2(0.20, 0.16), Vector2(0.46, 0.24), Vector2(0.50, 0.36)]), 20)
	f.pose = Transform3D.IDENTITY


## La hauteur d'un mur sous une voûte d'arêtes.
static func _lunette(demi: float, bas: float, haut: float) -> Callable:
	return func(x: float) -> float: return bas + (haut - bas) * sqrt(maxf(1.0 - pow(maxf(absf(x) - 0.35, 0.0) / demi, 2.0), 0.0)) + 0.06


func _arc_de_mur(demi: float, bas: float, haut: float) -> void:
	var arc := PackedVector3Array()
	for i in 25:
		var t := -cos(PI * i / 24.0)
		arc.append(Vector3(demi * t, bas + (haut - bas) * sqrt(maxf(1.0 - t * t, 0.0)) - 0.10, 0.10))
	f.moulure("marbre_lisse", arc, Fabrique.rect(0.24, 0.24), Vector3.BACK)
	var fil := PackedVector3Array()
	for q in arc:
		fil.append(q + Vector3(0, -0.13, 0.06))
	f.moulure("or", fil, Fabrique.rond(0.035, 5), Vector3.BACK)


## Un tapis à plat : l'image entière, subdivisée pour prendre la lumière.
func _tapis_etendu(p: Vector3, lacet: float, l: float, h: float) -> void:
	var avant := f.pose
	f.pose = Transform3D(Basis(Vector3.UP, lacet), p)
	f.nappe("tapis_persan", func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * l, 0.014, (v - 0.5) * h), maxi(int(l * 1.4), 3), maxi(int(h * 1.4), 3), Vector2.ONE, Vector3.UP)
	f.pose = avant


## Une bande du tapis d'honneur le long d'un profil (hauteur y, position z) ; UV en mètres.
func _chemin_d_honneur(profil: PackedVector2Array, demi: float) -> void:
	var s := f.surface("tapis")
	var total := 0.0
	for i in profil.size() - 1:
		total += profil[i].distance_to(profil[i + 1])
	var fait := 0.0
	for i in profil.size() - 1:
		var a := profil[i]
		var b := profil[i + 1]
		var d := (b - a).normalized()
		var n := Vector3(0, -d.y, d.x) if absf(d.y) > 0.5 else Vector3(0, 0, 1)
		var longueur := a.distance_to(b)
		var nb := maxi(ceili(longueur / 0.7), 1)
		var debut := s.v.size()
		for j in nb + 1:
			var q := a.lerp(b, float(j) / nb)
			for k in 5:
				var x := lerpf(-demi, demi, k / 4.0)
				f.sommet(s, Vector3(x, q.x, q.y), n, Vector2(x, fait + longueur * j / nb))
				var l := fait + longueur * j / nb
				s.uv2[s.uv2.size() - 1] = Vector2(minf(l, total - l), 0)
		for j in nb:
			for k in 4:
				var o := debut + j * 5 + k
				f.carre(s, o, o + 1, o + 6, o + 5)
		fait += longueur


## Des livres : une rangée fait 40 cm de haut. Dans le repère d'un mur.
func _rayonnage(x0: float, x1: float, y0: float, rangs: int, p := PlanChateau.RAYON_P) -> void:
	var h := rangs * 0.40
	var s := f.surface("livres")
	var debut := s.v.size()
	f.pan("livres", Vector3(x0, y0, p - 0.09), Vector3(x1, y0, p - 0.09), Vector3(x1, y0 + h, p - 0.09), Vector3(x0, y0 + h, p - 0.09), Vector3.BACK, 0.8)
	var decale := alea.randi() % 3
	for i in range(debut, s.v.size()):
		var q := f.pose.affine_inverse() * s.v[i]
		s.uv[i] = Vector2(q.x / 1.6 + 0.37 * decale, -(q.y - y0) / 1.2 + decale / 3.0)
	for r in rangs + 1:
		f.boite("bois_sculpte", Vector3((x0 + x1) * 0.5, y0 + r * 0.40, p * 0.5 + 0.02), Vector3(x1 - x0, 0.035, p), 0.9, true)
	var n := maxi(roundi((x1 - x0) / 1.6), 1)
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / n)
		f.boite("bois_sculpte", Vector3(x, y0 + h * 0.5, p * 0.5 + 0.03), Vector3(0.09, h, p + 0.06), 0.8)
		f.boite("or", Vector3(x, y0 + h * 0.5, p + 0.065), Vector3(0.022, h - 0.2, 0.012), 0.8)
	f.boite("bois_sculpte", Vector3((x0 + x1) * 0.5, y0 * 0.5, p * 0.5 + 0.04), Vector3(x1 - x0 + 0.1, y0, p + 0.10), 0.9) if y0 < 0.5 else null
	f.moulure("bois_sculpte", ligne(Vector3(x0 - 0.05, y0 + h + 0.09, p * 0.5 + 0.05), Vector3(x1 + 0.05, y0 + h + 0.09, p * 0.5 + 0.05)), Fabrique.rect(p + 0.18, 0.16), Vector3.UP)
	f.moulure("or", ligne(Vector3(x0 - 0.05, y0 + h + 0.18, p * 0.5 + 0.05), Vector3(x1 + 0.05, y0 + h + 0.18, p * 0.5 + 0.05)), Fabrique.rect(p + 0.22, 0.03), Vector3.UP)


# --- La salle du trône -----------------------------------------------------------------------------------------------------------------------

func _salle_du_trone() -> void:
	f.section = "trone_murs"
	var haute := func(x: float) -> float: return PlanChateau.voute(maxf(absf(x) - 0.6, 0.0)) + 0.05
	var long := long_du_mur("trone", "n")
	var h := PlanChateau.VOUTE_H
	# Le fond : la grande verrière, et les deux portes du jardin.
	var verriere := Fabrique.ouverture(0.0, 3.4, 3.2, 7.2, 3.4)
	var portes := _paroi("trone", "n", "marbre", [verriere], haute, 0.6)
	f.section = "trone_verriere"
	f.vitrail("verriere", verriere, -0.40, 1.0)
	for m: Array in [["marbre_lisse", 0.20, 0.40, 0.24, 0.05], ["or", 0.0, 0.08, 0.16, 0.05], ["or", 0.43, 0.08, 0.14, 0.09]]:
		f.moulure(m[0], Fabrique.contour(verriere, m[1], m[4], 0.8), Fabrique.rect(m[2], m[3]), Vector3.BACK)
	f.guirlande(Fabrique.contour(verriere, 0.44, 0.20, 0.8), 0.34, 0.11, 1.0)
	f.boite("marbre_lisse", Vector3(0, 3.05, 0.14), Vector3(7.8, 0.26, 0.46), 0.8, true)
	f.boite("or", Vector3(0, 2.90, 0.08), Vector3(7.5, 0.06, 0.34), 0.8, true)
	for x: float in [-1.13, 1.13]:                       # les meneaux
		f.boite("marbre_lisse", Vector3(x, 5.2 + 1.55, -0.30), Vector3(0.13, 7.05, 0.20), 0.9)
	f.boite("or", Vector3(0, 6.05, -0.29), Vector3(6.8, 0.07, 0.10), 0.8, true)
	f.lampe(Vector3(0, 6.6, 1.4), Color(1.0, 0.62, 0.42) * 15.0, 9.0)
	f.lampe(Vector3(0, 3.0, 3.4), Color(1.0, 0.62, 0.48) * 4.0, 7.0)
	f.lampe(Vector3(0, 10.0, 2.0), Color(0.80, 0.44, 1.0) * 14.0, 7.0)
	f.section = "trone_murs"
	for o: Dictionary in portes:
		if o["b"] < 1.0:
			_huisserie(o)
	_soierie(-3.0, 3.0, 0.95, 2.75)
	# Le mur de l'entrée : la porte du hall sous le blason.
	var entrees := _paroi("trone", "s", "marbre", [], haute, 0.6)
	_huisserie(entrees[0])
	_panneau("blason", Vector3(0, 7.55, 0.12), Basis.IDENTITY, 2.5, 3.1)
	f.lampe(Vector3(0, 7.4, 1.6), TEMPERE * 9.0, 5.0)
	for x: float in [-3.3, 3.3]:
		f.etoffe(Vector3(x - 0.62, 7.6, 0.12), Vector3(x + 0.62, 7.6, 0.12), 3.7, Vector3.BACK)
		f.moulure("or", PackedVector3Array([Vector3(x - 0.74, 7.62, 0.14), Vector3(x + 0.74, 7.62, 0.14)]), Fabrique.rond(0.035, 6), Vector3.UP)
	# Les bas-côtés : quatre hautes fenêtres de chaque côté.
	for cote: String in ["e", "o"]:
		f.section = "trone_murs"
		var fenetres := []
		for z in PlanChateau.TRAVEES_Z:
			fenetres.append(Fabrique.ouverture(_au_mur("trone", cote, 0, z), 1.10, 1.6, 5.5, 1.15))
		var tous := _paroi("trone", cote, "marbre", fenetres, PlanChateau.BAS_COTE_H, 0.8)
		var l := long_du_mur("trone", cote)
		_bandeau("marbre_lisse", 7.02, Fabrique.rect(0.34, 0.30, 0.15), tous, l)
		_bandeau("or", 6.84, Fabrique.rect(0.24, 0.05, 0.12), tous, l)
		for o: Dictionary in tous:
			if o["b"] < 1.0:
				_huisserie(o)
		f.section = "trone_vitraux"
		for i in fenetres.size():
			_fenetre(fenetres[i], 1.0, [AMBRE, ROSE, AMBRE, VIOLET.lerp(AMBRE, 0.35)][i])
		f.section = "trone_murs"
		for z: float in [0.5, -4.5, -9.5, -14.5]:
			var x := _au_mur("trone", cote, 0, z)
			_soierie(x - 0.88, x + 0.88, 0.95, 5.6)
			_bras_de_lumiere(Vector3(x, 2.55, 0.07))
		_soierie(_au_mur("trone", cote, 0, 2.5) - 0.85, _au_mur("trone", cote, 0, 2.5) + 0.85, 0.95, 5.6)
	f.pose = Transform3D.IDENTITY
	_nef()
	_voute_du_trone()
	f.section = "trone_estrade"
	_estrade()
	f.section = "trone_siege"
	_trone()
	f.section = "trone_lustres"
	for l in PlanChateau.LUSTRES:
		_lustre_royal(Vector3(l.x, l.y, l.z), l.w, PlanChateau.voute(0.0))
	f.section = "trone_tapis"
	var marches := PackedVector2Array([Vector2(0.016, 17.1), Vector2(0.016, PlanChateau.MARCHES_Z + 0.012)])
	for i in PlanChateau.MARCHES:
		var y := PlanChateau.ESTRADE_H * (i + 1) / PlanChateau.MARCHES + 0.016
		var pas := (PlanChateau.MARCHES_Z - PlanChateau.ESTRADE_Z) / PlanChateau.MARCHES
		marches.append(Vector2(y, PlanChateau.MARCHES_Z - pas * i + 0.012))
		if i < PlanChateau.MARCHES - 1:
			marches.append(Vector2(y, PlanChateau.MARCHES_Z - pas * (i + 1) + 0.012))
	marches.append(Vector2(PlanChateau.ESTRADE_H + 0.016, -22.7))
	_chemin_d_honneur(marches, PlanChateau.TAPIS_DEMI)


## Les colonnes, les arcades et leurs bannières.
func _nef() -> void:
	f.section = "trone_arcades"
	var zc := -11.0
	for c: float in [-1.0, 1.0]:
		var x := c * PlanChateau.COLONNE_X
		var places: Array[Vector3] = [Vector3(2.45, 1.45, 1.5), Vector3(-22.7, 2.55, 1.9)]
		for z in PlanChateau.TRAVEES_Z:
			places.append(Vector3(z, 2.12, 1.9))
		for face: float in [1.0, -1.0]:                   # vers la nef, puis vers le bas-côté
			var trous := []
			for q in places:
				trous.append(Fabrique.ouverture((q.x - zc) * c * face, q.y, PlanChateau.ARCADE_H, PlanChateau.ARCADE_H + 0.05, q.z))
			f.pose = Transform3D(Basis(Vector3.UP, -c * face * PI * 0.5), Vector3(x - c * face * 0.35, 0, zc))
			var h := PlanChateau.VOUTE_H + 0.1 if face > 0.0 else PlanChateau.BAS_COTE_H + 0.1
			f.mur("marbre", -15.0, 15.0, PlanChateau.ARCADE_H, func(_x: float) -> float: return h, trous, 0.0, 0.70 if face > 0.0 else 0.004, 0.75)
			for o: Dictionary in trous:
				f.moulure("or", Fabrique.contour(o, 0.05, 0.03), Fabrique.rect(0.07, 0.10), Vector3.BACK)
				if face > 0.0:
					f.moulure("marbre_lisse", Fabrique.contour(o, 0.22, 0.03), Fabrique.rect(0.20, 0.12), Vector3.BACK)
					f.moulure("or", Fabrique.contour(o, 0.34, 0.04), Fabrique.rect(0.045, 0.10), Vector3.BACK)
					f.boite("or", Vector3(o["x"], o["n"] + o["t"] + 0.14, 0.10), Vector3(0.24, 0.44, 0.16), 0.6, true)
			if face > 0.0:
				f.moulure("marbre_lisse", ligne(Vector3(-15, PlanChateau.VOUTE_H - 0.06, 0.12), Vector3(15, PlanChateau.VOUTE_H - 0.06, 0.12)), Fabrique.rect(0.42, 0.30), Vector3.UP)
				f.moulure("or", ligne(Vector3(-15, PlanChateau.VOUTE_H - 0.24, 0.10), Vector3(15, PlanChateau.VOUTE_H - 0.24, 0.10)), Fabrique.rect(0.30, 0.06), Vector3.UP)
				f.moulure("or", ligne(Vector3(-15, PlanChateau.VOUTE_H + 0.10, 0.18), Vector3(15, PlanChateau.VOUTE_H + 0.10, 0.18)), Fabrique.rect(0.34, 0.04), Vector3.UP)
				f.guirlande(ligne(Vector3(-15, PlanChateau.VOUTE_H + 0.18, 0.26), Vector3(15, PlanChateau.VOUTE_H + 0.18, 0.26)), 0.42, 0.12, 1.4)
				for k in 8:
					f.lampe(Vector3(lerpf(-13.5, 13.5, k / 7.0), PlanChateau.VOUTE_H + 0.7, 0.8), Color(1.0, 0.62, 0.38) * 5.0, 4.8)
				for z in PlanChateau.COLONNES_Z:
					var u := (z - zc) * c
					f.etoffe(Vector3(u - 0.46, 7.75, 0.16), Vector3(u + 0.46, 7.75, 0.16), 2.45, Vector3.BACK)
					f.moulure("or", PackedVector3Array([Vector3(u - 0.55, 7.77, 0.18), Vector3(u + 0.55, 7.77, 0.18)]), Fabrique.rond(0.03, 6), Vector3.UP)
		f.pose = Transform3D.IDENTITY
		f.section = "trone_colonnes"
		for z in PlanChateau.COLONNES_Z:
			_colonne_royale(Vector3(x, 0, z), PlanChateau.ARCADE_H, 0.33)
		f.boite("marbre_lisse", Vector3(x, 2.5, -25.62), Vector3(0.70, 5.0, 0.76), 0.8)
		f.boite("marbre_lisse", Vector3(x, 2.5, 3.96), Vector3(0.70, 5.0, 0.10), 0.8)
		f.section = "trone_arcades"
		# Le plafond du bas-côté : des caissons.
		var x0 := c * 5.65
		var x1 := c * 8.0
		f.pan("semis_bas", Vector3(x0, 7.2, 4), Vector3(x0, 7.2, -26), Vector3(x1, 7.2, -26), Vector3(x1, 7.2, 4), Vector3.DOWN, 0.9)
		for k in 13:
			var z := 4.0 - 2.5 * k
			f.boite("marbre_lisse", Vector3((x0 + x1) * 0.5, 7.10, z), Vector3(2.4, 0.26, 0.34), 0.8, true)
			f.boite("or", Vector3((x0 + x1) * 0.5, 6.96, z), Vector3(2.4, 0.04, 0.22), 0.8, true)


func _voute_du_trone() -> void:
	f.section = "trone_voute"
	var r := PlanChateau.VOUTE_R
	var b := PlanChateau.VOUTE_H
	var fleche: float = PlanChateau.HAUTEURS["trone"] - b
	f.nappe("semis", func(u: float, v: float) -> Vector3:
		var a := lerpf(0.01, PI - 0.01, u)
		return Vector3(-cos(a) * r, b + sin(a) * fleche, lerpf(4.0, -26.0, v)), 24, 30, Vector2(13.7, 30.0) / 2.6, Vector3.DOWN)
	var arcs: Array[float] = [3.85, -25.85]
	arcs.append_array(PlanChateau.COLONNES_Z)
	for z in arcs:
		var chemin := PackedVector3Array()
		var filets: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
		for i in 25:
			var a := PI * i / 24.0
			chemin.append(Vector3(-cos(a) * (r - 0.08), b + sin(a) * (fleche - 0.08), z))
			for k in 3:
				filets[k].append(Vector3(-cos(a) * (r - 0.21), b + sin(a) * (fleche - 0.21), z + [-0.27, 0.0, 0.27][k]))
		f.moulure("marbre_lisse", chemin, Fabrique.rect(0.26, 0.66), Vector3.BACK)
		for k in 3:
			f.moulure("or", filets[k], Fabrique.rond([0.035, 0.055, 0.035][k], 5), Vector3.BACK)
		f.tour("or", Vector3(0, b + fleche - 0.52, z), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.09, 0.05), Vector2(0.17, 0.15), Vector2(0.33, 0.22), Vector2(0.36, 0.32)]), 16)
	f.moulure("or", ligne(Vector3(0, b + fleche - 0.04, 4), Vector3(0, b + fleche - 0.04, -26)), Fabrique.rect(0.22, 0.12), Vector3.UP)
	for z in PlanChateau.TRAVEES_Z:
		f.lampe(Vector3(0, 9.6, z), Color(1.0, 0.66, 0.50) * 6.0, 4.5)


func _estrade() -> void:
	var h := PlanChateau.ESTRADE_H
	var n := PlanChateau.MARCHES
	var pas := (PlanChateau.MARCHES_Z - PlanChateau.ESTRADE_Z) / n
	for i in n:
		var y := h * (i + 1) / n
		var z := PlanChateau.MARCHES_Z - pas * (i + 0.5)
		f.boite("marbre_lisse", Vector3(0, y * 0.5, z), Vector3(PlanChateau.MARCHES_X * 2.0, y, pas), 0.6)
		f.boite("or", Vector3(0, y - 0.03, z + pas * 0.5 + 0.006), Vector3(PlanChateau.MARCHES_X * 2.0, 0.03, 0.016), 0.8)
	f.boite("marbre_lisse", Vector3(0, h * 0.5, (PlanChateau.ESTRADE_Z - 26.0) * 0.5), Vector3(PlanChateau.ESTRADE_X * 2.0, h, -26.0 * -1.0 + PlanChateau.ESTRADE_Z), 0.7)
	var bord := PackedVector3Array()
	for q: Vector2 in [Vector2(-PlanChateau.ESTRADE_X, -26.0), Vector2(-PlanChateau.ESTRADE_X, PlanChateau.ESTRADE_Z), Vector2(-PlanChateau.MARCHES_X, PlanChateau.ESTRADE_Z)]:
		bord.append(Vector3(q.x, h - 0.06, q.y))
	for c: float in [1.0, -1.0]:
		for i in 2:
			var a := bord[i] * Vector3(c, 1, 1)
			var b := bord[i + 1] * Vector3(c, 1, 1)
			f.moulure("marbre_prune", ligne(a, b), Fabrique.rect(0.16, 0.13), Vector3.UP)
			f.moulure("or", ligne(a + Vector3(0, -0.10, 0), b + Vector3(0, -0.10, 0)), Fabrique.rect(0.11, 0.035), Vector3.UP)
		# Un dé de marbre et son candélabre de chaque côté des marches.
		var p := Vector3(c * 3.80, 0, -20.05)
		f.boite("marbre_lisse", p + Vector3(0, 0.50, 0), Vector3(0.74, 1.0, 0.74), 0.5)
		f.boite("marbre_prune", p + Vector3(0, 1.04, 0), Vector3(0.86, 0.09, 0.86), 0.6, true)
		f.boite("or", p + Vector3(0, 0.96, 0), Vector3(0.80, 0.04, 0.80), 0.6, true)
		_panneau("gravure", p + Vector3(0, 0.52, 0.378), Basis.IDENTITY, 0.52, 0.52)
		_candelabre(p + Vector3(0, 1.08, 0), 1.75, 1.3)
		_candelabre(Vector3(c * 3.55, h, -25.2), 2.15, 1.2)
		_plante(Vector3(c * 2.75, h, -25.35), 1.5, 2, 0.24, 1.0)


## Le trône : velours prune, or, et les ailes de vitrail du papillon déployées derrière lui.
func _trone() -> void:
	var chez := Transform3D(Basis.IDENTITY, Vector3(PlanChateau.TRONE.x, PlanChateau.ESTRADE_H, PlanChateau.TRONE.y))
	f.pose = chez
	f.boite("marbre_prune", Vector3(0, 0.08, 0.05), Vector3(2.1, 0.16, 1.75), 0.5)
	f.boite("or", Vector3(0, 0.105, 0.05), Vector3(2.14, 0.035, 1.79), 0.5, true)
	var b := 0.16
	f.boite("or", Vector3(0, b + 0.33, 0.02), Vector3(1.02, 0.16, 0.86), 0.5, true)
	_galbe("velours_prune", Vector3(0, b + 0.44, 0.05), Basis.IDENTITY, Vector3(0.44, 0.085, 0.42), 0.34, 16, 8)
	_panneau("gravure", Vector3(0, b + 0.33, 0.456), Basis.IDENTITY, 0.30, 0.15, 0, 1, 0.25, 0.75)
	for x: float in [-1.0, 1.0]:
		for z: float in [0.38, -0.36]:                   # pieds en boule et griffe
			f.tour("or", Vector3(x * 0.44, b, z), PackedVector2Array([Vector2(0.085, 0.0), Vector2(0.095, 0.06), Vector2(0.045, 0.13), Vector2(0.075, 0.22), Vector2(0.060, 0.28)]), 10, true)
		# L'accoudoir : une volute d'or qui finit en boule, un coussinet dessus.
		var bras := PackedVector3Array()
		for i in 15:
			var t := i / 14.0
			bras.append(Vector3(x * (0.50 + 0.05 * sin(t * PI)), b + 0.72 + 0.10 * sin(t * PI * 1.6) - 0.05 * t, -0.34 + 0.80 * t))
		f.moulure("or", bras, Fabrique.rect(0.11, 0.085), Vector3.UP)
		_galbe("velours_prune", Vector3(x * 0.53, b + 0.84, 0.02), Basis(Vector3.RIGHT, 0.05), Vector3(0.060, 0.040, 0.25), 0.5, 10, 6)
		_galbe("or", bras[14] + Vector3(0, -0.01, 0.03), Basis.IDENTITY, Vector3(0.080, 0.080, 0.080), 1.0, 12, 8)
		f.ampoule(bras[14] + Vector3(0, 0.02, 0.10), 0.10)
		f.moulure("or", PackedVector3Array([Vector3(x * 0.50, b + 0.38, 0.40), Vector3(x * 0.56, b + 0.52, 0.42), Vector3(x * 0.52, b + 0.70, 0.43)]), Fabrique.rect(0.08, 0.07), Vector3.RIGHT)
		_galbe("or", Vector3(x * 0.50, b + 0.56, 0.05), Basis.IDENTITY, Vector3(0.022, 0.10, 0.26), 0.7, 10, 6)
	# Le dossier : une section à part, pour l'effacer quand la caméra passe derrière.
	f.section = "trone_dossier"
	var dossier := PackedVector3Array()
	for i in 7:
		dossier.append(Vector3(-0.50, b + lerpf(0.36, 2.02, i / 6.0), -0.40 - 0.10 * i / 6.0))
	for i in range(1, 16):
		var a := PI * i / 16.0
		dossier.append(Vector3(-cos(a) * 0.50, b + 2.02 + 0.52 * pow(sin(a), 0.8), -0.50 - 0.035 * sin(a)))
	for i in 7:
		dossier.append(Vector3(0.50, b + lerpf(2.02, 0.36, i / 6.0), -0.50 + 0.10 * i / 6.0))
	f.moulure("or", dossier, Fabrique.rect(0.13, 0.13), Vector3.BACK)
	var dedans := PackedVector3Array()
	for q in dossier:
		dedans.append(Vector3(q.x * 0.84, lerpf(b + 1.42, q.y, 0.93), q.z + 0.07))
	f.moulure("or", dedans, Fabrique.rond(0.022, 6), Vector3.BACK)
	_galbe("velours_prune", Vector3(0, b + 1.42, -0.44), Basis(Vector3.RIGHT, -0.06), Vector3(0.445, 0.98, 0.075), 0.42, 18, 14)
	f.boite("or", Vector3(0, b + 1.25, -0.54), Vector3(0.92, 1.8, 0.05), 0.5)
	for k in 9:                                              # le capiton
		var q := Vector2([-0.22, 0.0, 0.22][k % 3], 0.92 + 0.34 * (k / 3) + (0.15 if k % 3 == 1 else 0.0))
		_galbe("or", Vector3(q.x, b + q.y, -0.368 - 0.06 * (q.y - 1.42)), Basis.IDENTITY, Vector3.ONE * 0.017, 1.0, 6, 4)
	_panneau("blason", Vector3(0, b + 2.10, -0.36), Basis.IDENTITY, 0.40, 0.50)
	_galbe("or", Vector3(0, b + 2.63, -0.52), Basis.IDENTITY, Vector3(0.16, 0.05, 0.06), 1.0, 12, 6)
	for x: float in [-1.0, 1.0]:
		f.tour("or", Vector3(x * 0.50, b + 2.04, -0.50), PackedVector2Array([Vector2(0.05, 0), Vector2(0.08, 0.06), Vector2(0.03, 0.12), Vector2(0.07, 0.20), Vector2(0.0, 0.32)]), 10, true)
	f.section = "trone_siege"
	# Les ailes : celles de la scène du théâtre, réduites.
	var cadre := PlanTheatre.cadre_aile()
	var e := 3.1 / cadre.size.y
	f.pose = chez * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * e), Vector3(0, 0.55 - cadre.position.y * e, -0.80))
	var avant := f.lampes.size()
	_theatre._ailes(1.0)
	f.lampes.resize(avant)                                # leurs lampes sont réglées pour la scène
	f.pose = chez
	f.lampe(Vector3(0, 2.3, 1.8), Color(1.0, 0.72, 0.48) * 3.0, 4.0)
	for x: float in [-1.7, 1.7]:
		f.lampe(Vector3(x, 1.9, 0.3), Color(1.0, 0.56, 0.36) * 2.6, 3.0)
	# Le cristal d'ambre suspendu au-dessus du trône.
	var c := Vector3(0, 8.95, 0.9)
	f.tour("cristal_ambre", c, PackedVector2Array([Vector2(0.0, -0.95), Vector2(0.30, -0.30), Vector2(0.44, 0.16), Vector2(0.26, 0.62), Vector2(0.0, 0.92)]), 8)
	for k in 8:
		var a := TAU * k / 8.0
		var d := Vector3(sin(a), 0, cos(a))
		f.moulure("or", PackedVector3Array([c + Vector3(0, -0.97, 0), c + d * 0.31 + Vector3(0, -0.30, 0), c + d * 0.455 + Vector3(0, 0.16, 0), c + d * 0.27 + Vector3(0, 0.62, 0), c + Vector3(0, 0.94, 0)]), Fabrique.rond(0.020, 5), Vector3(d.z, 0, -d.x))
	f.moulure("or", _cercle(c + Vector3(0, 0.16, 0), 0.47, 24), Fabrique.rect(0.05, 0.07), Vector3.UP, true)
	f.moulure("or", PackedVector3Array([c + Vector3(0, 0.9, 0), Vector3(0, 11.0, 0.9)]), Fabrique.rond(0.028, 5), Vector3.RIGHT)
	f.ampoule(c, 2.6, Color(1.0, 0.48, 0.16) * 0.5)
	f.lampe(c, Color(1.0, 0.56, 0.26) * 14.0, 7.0)
	f.pose = Transform3D.IDENTITY


# --- Le grand hall ------------------------------------------------------------------------------------------------------------------------------

func _grand_hall() -> void:
	var bas := 5.4
	var haut: float = PlanChateau.HAUTEURS["hall"]
	f.section = "hall_murs"
	for cote: String in ["n", "s", "e", "o"]:
		var l := long_du_mur("hall", cote)
		var trous := []
		var portail := Fabrique.ouverture(0.0, 1.75, 0.0, 3.3, 1.9)
		if cote == "s":
			trous = [portail, Fabrique.ouverture(-4.6, 0.82, 1.5, 3.7, 0.9), Fabrique.ouverture(4.6, 0.82, 1.5, 3.7, 0.9)]
		f.section = "hall_murs"
		var tous := _paroi("hall", cote, "marbre", trous, _lunette(l * 0.5, bas, haut), 0.7)
		_arc_de_mur(l * 0.5, bas, haut)
		_bandeau("marbre_lisse", bas - 0.12, Fabrique.rect(0.28, 0.24, 0.12), tous, l, 0.55)
		_bandeau("or", bas - 0.26, Fabrique.rect(0.20, 0.05, 0.10), tous, l, 0.55)
		match cote:
			"n":
				_huisserie(tous[0], true)
				for x: float in [-3.1, 3.1]:               # une niche de soie derrière chaque armure
					_soierie(x - 0.85, x + 0.85, 0.60, 4.6)
				for x: float in [-5.4, 5.4]:
					_bras_de_lumiere(Vector3(x, 2.6, 0.02), 1.2)
			"s":
				_huisserie(portail, true)
				for i in [1, 2]:
					_fenetre(trous[i], 1.0, AMBRE)
				f.section = "hall_porte"
				_grande_porte(portail)
			_:
				_huisserie(tous[0], true)
				var s := 1.0 if cote == "e" else -1.0
				for k in 2:
					var x: float = [-3.75, 3.75][k]
					_soierie(x - 1.72, x + 1.72, 0.75, 4.7)
					_tableau([[0, 1], [2, 3]][0 if s > 0.0 else 1][k], Vector3(x, 2.70, 0.03), 2.55)
	f.section = "hall_voute"
	_croisee("hall", bas, haut)
	f.section = "hall_decor"
	for sx: float in [-1.0, 1.0]:                         # un pilier d'angle sous chaque retombée de voûte
		for sz: float in [6.0, 18.0]:
			_colonne_royale(Vector3(sx * 6.72, 0, sz + (0.28 if sz < 10.0 else -0.28)), bas - 0.02, 0.21)
	for i in 2:
		_armure(Vector3(PlanChateau.ARMURES[i].x, 0, PlanChateau.ARMURES[i].y), 0.0)
	f.pose = Transform3D.IDENTITY
	for v in PlanChateau.VASES:
		_vase(Vector3(v.x * 0.94, 0, v.y + (0.25 if v.y < 10.0 else -0.25)), 1.0)
	f.section = "hall_lustre"
	_lustre_royal(Vector3(0, 4.55, 12.0), 1.35, haut, 1.1)
	for q: Vector2 in [Vector2(-4.6, 8.4), Vector2(4.6, 8.4), Vector2(-4.6, 15.6), Vector2(4.6, 15.6)]:
		f.lampe(Vector3(q.x, 6.0, q.y), TEMPERE * 5.0, 4.5)


## Deux battants d'or à panneaux de vitrail, un soleil de verre au-dessus.
func _grande_porte(o: Dictionary) -> void:
	var l: float = o["l"]
	var n: float = o["n"]
	var z := -0.34
	for c: float in [-1.0, 1.0]:
		var x := c * l * 0.5
		f.boite("or_vieux", Vector3(x, n * 0.5, z - 0.05), Vector3(l - 0.03, n, 0.10), 0.7)
		for q: Array in [[0.52, 0.72], [1.62, 1.16], [2.78, 0.82]]:
			_panneau("lueur_ambre" if q[0] > 1.0 else "or", Vector3(x, q[0], z + 0.012), Basis.IDENTITY, l - 0.55, float(q[1]) - 0.16)
			_cadre_long(Vector3(x, q[0], z + 0.03), l - 0.42, float(q[1]) - 0.04, 0.07)
		_panneau("gravure", Vector3(x, 0.52, z + 0.03), Basis.IDENTITY, 0.52, 0.52)
		_panneau("papillon_or", Vector3(x, 1.62, z + 0.035), Basis.IDENTITY, 1.0, 0.86)
		_galbe("or", Vector3(c * 0.13, 1.18, z + 0.08), Basis.IDENTITY, Vector3(0.045, 0.045, 0.045), 1.0, 9, 6)
		f.moulure("or", PackedVector3Array([Vector3(c * 0.13, 1.02, z + 0.07), Vector3(c * 0.13, 1.40, z + 0.07)]), Fabrique.rond(0.02, 6), Vector3.RIGHT)
	f.boite("or", Vector3(0, n * 0.5, z + 0.02), Vector3(0.06, n, 0.05), 0.8)
	f.boite("or", Vector3(0, n + 0.03, z + 0.02), Vector3(l * 2.0, 0.12, 0.12), 0.8, true)
	var tympan := Fabrique.ouverture(0.0, l, n + 0.08, n + 0.09, float(o["t"]) - 0.09)
	f.vitrail("vitrail", tympan, z, 1.0)
	f.lampe(Vector3(0, 2.0, 1.2), AMBRE * 9.0, 5.0)


## Un vase de marbre prune et d'or, débordant de fleurs.
func _vase(p: Vector3, t: float) -> void:
	f.boite("marbre_lisse", p + Vector3(0, 0.30, 0) * t, Vector3(0.50, 0.60, 0.50) * t, 0.5)
	f.boite("or", p + Vector3(0, 0.60, 0) * t, Vector3(0.56, 0.04, 0.56) * t, 0.6, true)
	var profil := PackedVector2Array()
	for q: Vector2 in [Vector2(0.12, 0.62), Vector2(0.09, 0.68), Vector2(0.17, 0.80), Vector2(0.25, 0.98), Vector2(0.24, 1.12), Vector2(0.15, 1.24), Vector2(0.17, 1.32)]:
		profil.append(q * t)
	f.tour("marbre_prune", p, profil, 18, true)
	for y: float in [0.665, 1.30]:
		f.moulure("or", _cercle(p + Vector3(0, y * t, 0), (0.11 if y < 1.0 else 0.175) * t, 18), Fabrique.rond(0.022 * t, 6), Vector3.UP, true)
	_plante(p + Vector3(0, 1.22 * t, 0), 1.0 * t, 2, 0.0, 1.1)


# --- La salle de banquet ------------------------------------------------------------------------------------------------------------------------------

func _banquet() -> void:
	var h: float = PlanChateau.HAUTEURS["banquet"]
	for cote: String in ["n", "s", "e", "o"]:
		f.section = "banquet_murs"
		var l := long_du_mur("banquet", cote)
		var trous := []
		if cote == "n":
			for x: float in [-21.6, -17.0, -12.4]:
				trous.append(Fabrique.ouverture(_au_mur("banquet", cote, x, 5), 1.05, 1.75, 4.3, 1.1))
		var tous := _paroi("banquet", cote, "soierie", trous, h, 0.9)
		var gardes := tous.duplicate()
		if cote == "o":
			gardes.append(Fabrique.ouverture(0.0, 1.95, 0.0, 6.0, 0.4))
		_lambris(gardes, l, 1.55)
		_bandeau("bois_sculpte", h - 0.16, Fabrique.rect(0.34, 0.32, 0.14), tous, l)
		_bandeau("or", h - 0.34, Fabrique.rect(0.22, 0.05, 0.10), tous, l)
		match cote:
			"n":
				for o: Dictionary in trous:
					_fenetre(o, 1.0, AMBRE)
				for x: float in [-2.3, 2.3]:
					_bras_de_lumiere(Vector3(x, 2.7, 0.04))
			"s":
				_tapisserie(Vector3(0, 3.75, 0.05), 3.3, 4.4)
				for x: float in [-4.9, 4.9]:
					_tableau(0 if x < 0.0 else 3, Vector3(x, 3.35, 0.03), 2.4)
			"e":
				_huisserie(tous[0])
				_portiere(tous[0])
				for x: float in [-4.0, 4.0]:
					_trophee(Vector3(x, 3.4, 0.05), 1.25)
			"o":
				_cheminee(0.0, 1.9, 1.55, h)
				_panneau("blason", Vector3(0, 3.55, 0.52), Basis.IDENTITY, 1.75, 2.2)
				f.lampe(Vector3(0, 3.6, 1.7), TEMPERE * 2.0, 4.0)
				for c: float in [-1.0, 1.0]:
					_candelabre(Vector3(c * 1.02, 1.91, 0.46), 0.75, 0.16)
					_trophee(Vector3(c * 4.3, 3.5, 0.05), 1.3)
					_bras_de_lumiere(Vector3(c * 2.6, 2.7, 0.04))
	f.pose = Transform3D.IDENTITY
	f.section = "banquet_plafond"
	f.pan("bois_sculpte", Vector3(-25, h, 5), Vector3(-9, h, 5), Vector3(-9, h, 19), Vector3(-25, h, 19), Vector3.DOWN, 1.0)
	for k in 6:
		var x := -25.0 + 16.0 * (k + 0.5) / 6.0
		f.boite("bois_sculpte", Vector3(x, h - 0.20, 12), Vector3(0.34, 0.40, 14), 1.0, true)
		f.boite("or", Vector3(x, h - 0.405, 12), Vector3(0.10, 0.02, 14), 1.0, true)
	for z: float in [8.5, 12.0, 15.5]:
		f.boite("bois_sculpte", Vector3(-17, h - 0.12, z), Vector3(16, 0.24, 0.24), 1.0, true)
	f.section = "banquet_lustres"
	for x: float in [-20.0, -14.0]:
		_lustre_royal(Vector3(x, 3.55, 12.0), 0.95, h, 1.2)
	f.section = "banquet_table"
	_grande_table()
	f.section = "banquet_chaises"
	for x in PlanChateau.CHAISES_X:
		for c: float in [-1.0, 1.0]:
			_chaise(Vector3(PlanChateau.TABLE.x + x, 0, PlanChateau.TABLE.y + c * (PlanChateau.TABLE.w + 0.30)), PI if c > 0.0 else 0.0)
	_bergere(Vector3(PlanChateau.TABLE.x - PlanChateau.TABLE.z - 0.45, 0, PlanChateau.TABLE.y), PI * 0.5)
	_bergere(Vector3(PlanChateau.TABLE.x + PlanChateau.TABLE.z + 0.45, 0, PlanChateau.TABLE.y), -PI * 0.5)
	f.section = "banquet_buffet"
	_buffet()
	_tapis_etendu(Vector3(-17, 0, 12), PI * 0.5, 4.4, 12.4)
	for q: Vector2 in [Vector2(-24.3, 5.7), Vector2(-9.7, 5.7), Vector2(-24.3, 18.3), Vector2(-9.7, 18.3)]:
		_vase(Vector3(q.x, 0, q.y), 0.95)


func _tapisserie(p: Vector3, l: float, h: float) -> void:
	f.nappe("tapisserie", func(u: float, v: float) -> Vector3: return p + Vector3((u - 0.5) * l, (0.5 - v) * h, 0.03 + 0.03 * sin(u * 19.0) * v), 14, 10, Vector2.ONE, Vector3.BACK)
	f.moulure("or", PackedVector3Array([p + Vector3(-l * 0.54, h * 0.5 + 0.02, 0.04), p + Vector3(l * 0.54, h * 0.5 + 0.02, 0.04)]), Fabrique.rond(0.04, 7), Vector3.UP)
	for c: float in [-1.0, 1.0]:
		_galbe("or", p + Vector3(c * l * 0.55, h * 0.5 + 0.02, 0.04), Basis.IDENTITY, Vector3.ONE * 0.075, 1.0, 8, 6)
	for k in int(l / 0.12):                               # la frange
		f.boite("or", p + Vector3(-l * 0.5 + 0.06 + k * 0.12, -h * 0.5 - 0.06, 0.04), Vector3(0.03, 0.13, 0.02), 1.0)
	f.lampe(p + Vector3(0, h * 0.2, 1.4), TEMPERE * 5.0, 4.0)


func _grande_table() -> void:
	var t := PlanChateau.TABLE
	var h := PlanChateau.TABLE_H
	f.pose = Transform3D(Basis.IDENTITY, Vector3(t.x, 0, t.y))
	# La nappe : un plateau, et des plis qui tombent tout autour.
	f.pan("nappe", Vector3(-t.z, h, -t.w), Vector3(t.z, h, -t.w), Vector3(t.z, h, t.w), Vector3(-t.z, h, t.w), Vector3.UP, 0.5)
	for c: float in [-1.0, 1.0]:
		f.nappe("nappe", func(u: float, v: float) -> Vector3: return Vector3(lerpf(-t.z, t.z, u), h - 0.42 * v, c * (t.w + 0.004 + v * (0.030 + 0.026 * sin(u * TAU * 23.0)))), 110, 3, Vector2.ONE, Vector3(0, 0, c))
		f.nappe("nappe", func(u: float, v: float) -> Vector3: return Vector3(c * (t.z + 0.004 + v * (0.030 + 0.026 * sin(u * TAU * 4.0))), h - 0.42 * v, lerpf(-t.w, t.w, u)), 24, 3, Vector2.ONE, Vector3(c, 0, 0))
		f.pan("velours_prune", Vector3(c * 0.0 - t.z * float(c < 0.0), h + 0.004, -0.26), Vector3(t.z * float(c > 0.0), h + 0.004, -0.26), Vector3(t.z * float(c > 0.0), h + 0.004, 0.26), Vector3(-t.z * float(c < 0.0), h + 0.004, 0.26), Vector3.UP, 0.5)
		f.moulure("or", ligne(Vector3(-t.z, h + 0.006, c * 0.26), Vector3(t.z, h + 0.006, c * 0.26), 0.8), Fabrique.rect(0.022, 0.010), Vector3.UP)
		for x: float in [-t.z + 0.5, -1.4, 1.4, t.z - 0.5]:
			f.tour("bois_sculpte", Vector3(x, 0, c * (t.w - 0.24)), PackedVector2Array([Vector2(0.09, 0), Vector2(0.05, 0.06), Vector2(0.09, 0.24), Vector2(0.05, 0.42), Vector2(0.06, h - 0.02)]), 9, true)
	for x: float in [-2.9, 0.0, 2.9]:
		_candelabre(Vector3(x, h + 0.01, 0), 0.62, 0.22)
	for x in PlanChateau.CHAISES_X:
		for c: float in [-1.0, 1.0]:
			_couvert(Vector3(x, h + 0.004, c * (t.w - 0.24)), 0.0 if c > 0.0 else PI)
	for c: float in [-1.0, 1.0]:
		_couvert(Vector3(c * (t.z - 0.26), h + 0.004, 0), c * PI * 0.5)
	# Le festin.
	_rot(Vector3(-1.45, h + 0.01, 0))
	_gateau(Vector3(1.45, h + 0.01, 0))
	_fruits(Vector3(-3.85, h + 0.01, 0.0), 0.8)
	_fruits(Vector3(3.80, h + 0.01, 0.0), 0.8)
	for x: float in [-2.25, -0.68, 0.68, 2.25]:
		_pains(Vector3(x, h + 0.01, 0.0))
	f.pose = Transform3D.IDENTITY


func _couvert(p: Vector3, lacet: float) -> void:
	var avant := f.pose
	f.pose = avant * Transform3D(Basis(Vector3.UP, lacet), p)
	f.tour("or", Vector3.ZERO, PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.115, 0.008), Vector2(0.142, 0.018), Vector2(0.136, 0.020), Vector2(0.09, 0.010), Vector2(0.0, 0.009)]), 18)
	_peint(0, func() -> void: f.tour("palette", Vector3.ZERO, PackedVector2Array([Vector2(0.105, 0.019), Vector2(0.085, 0.014), Vector2(0.0, 0.013)]), 16))
	f.tour("or", Vector3(0.17, 0, -0.16), PackedVector2Array([Vector2(0.034, 0), Vector2(0.008, 0.012), Vector2(0.008, 0.07), Vector2(0.034, 0.10), Vector2(0.040, 0.15), Vector2(0.036, 0.155)]), 10)
	_peint(16, func() -> void: _disque("palette", Vector3(0.17, 0.140, -0.16), 0.036, 1, 10))
	f.boite("or", Vector3(-0.18, 0.004, 0), Vector3(0.014, 0.006, 0.19), 1.0)
	f.boite("or", Vector3(0.18, 0.004, 0.02), Vector3(0.016, 0.006, 0.20), 1.0)
	f.pose = avant


func _plat(p: Vector3, l: float, r: float) -> void:
	f.nappe("or", func(u: float, v: float) -> Vector3: return p + Vector3(sin(u * TAU) * l * v, 0.012 + 0.030 * v * v, cos(u * TAU) * r * v), 22, 3, Vector2.ONE, Vector3.UP)


## Une volaille dorée sur son lit de verdure et de fruits.
func _rot(p: Vector3) -> void:
	_plat(p, 0.42, 0.24)
	_boule(5, p + Vector3(0, 0.15, 0), Vector3(0.20, 0.125, 0.145), Basis.IDENTITY, 14, 9)
	for c: float in [-1.0, 1.0]:
		_boule(6, p + Vector3(0.10, 0.14, c * 0.12), Vector3(0.125, 0.062, 0.058), Basis(Vector3.UP, c * 0.5) * Basis(Vector3.BACK, 0.35), 10, 7)
		_boule(0, p + Vector3(0.235, 0.205, c * 0.17), Vector3(0.026, 0.020, 0.020), Basis.IDENTITY, 6, 4)
		_boule(6, p + Vector3(-0.08, 0.17, c * 0.13), Vector3(0.085, 0.030, 0.040), Basis(Vector3.UP, -c * 0.4), 8, 5)
	for k in 18:
		var a := TAU * k / 18.0
		_boule([2, 8, 1, 3][k % 4], p + Vector3(sin(a) * 0.33, 0.055, cos(a) * 0.185), Vector3.ONE * (0.034 if k % 4 > 1 else 0.042), Basis.IDENTITY, 7, 5)


## Une pièce montée de trois étages, un papillon d'or au sommet.
func _gateau(p: Vector3) -> void:
	_plat(p, 0.30, 0.30)
	for k in 3:
		var r: float = [0.24, 0.17, 0.10][k]
		var y: float = [0.02, 0.17, 0.30][k]
		_peint(22, func() -> void: f.tour("palette", p + Vector3(0, y, 0), PackedVector2Array([Vector2(r, 0), Vector2(r * 1.01, 0.12), Vector2(r * 0.95, 0.145), Vector2(0.0, 0.147)]), 22))
		for i in 12 - 3 * k:
			var a := TAU * i / (12 - 3 * k)
			_boule([14, 20][i % 2], p + Vector3(sin(a) * r * 0.86, y + 0.158, cos(a) * r * 0.86), Vector3.ONE * 0.022, Basis.IDENTITY, 6, 4)
		_peint(7, func() -> void: f.tour("palette", p + Vector3(0, y, 0), PackedVector2Array([Vector2(r * 1.03, 0.0), Vector2(r * 1.07, 0.018), Vector2(r * 1.02, 0.036)]), 22))
	for x: float in [-1.0, 1.0]:
		_galbe("or", p + Vector3(x * 0.045, 0.53, 0), Basis(Vector3.BACK, x * 0.7), Vector3(0.052, 0.034, 0.006), 1.0, 8, 5)


func _fruits(p: Vector3, t: float) -> void:
	f.tour("or", p, PackedVector2Array([Vector2(0.11 * t, 0), Vector2(0.03 * t, 0.03 * t), Vector2(0.03 * t, 0.11 * t), Vector2(0.24 * t, 0.17 * t), Vector2(0.27 * t, 0.21 * t), Vector2(0.0, 0.18 * t)]), 18)
	for k in 26:
		var e: int = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 3, 0, 1, 2, 3][k]
		var a := k * 2.4
		var r: float = [0.18, 0.12, 0.065, 0.0][e] * t
		_boule([1, 3, 2, 9, 15, 7][k % 6], p + Vector3(sin(a) * r, (0.22 + 0.075 * e) * t, cos(a) * r), Vector3.ONE * alea.randf_range(0.042, 0.054) * t, Basis.IDENTITY, 8, 6)


func _pains(p: Vector3) -> void:
	_plat(p, 0.19, 0.14)
	for k in 5:
		var a := TAU * k / 5.0
		_boule([5, 23, 5, 6, 5][k], p + Vector3(sin(a) * 0.085, 0.055 + 0.045 * float(k == 4), cos(a) * 0.055), Vector3(0.062, 0.038, 0.042), Basis(Vector3.UP, a), 9, 6)


func _buffet() -> void:
	var b := PlanChateau.BUFFET
	f.pose = Transform3D(Basis(Vector3.UP, PI), Vector3(b.x, 0, b.y))
	f.boite("bois_sculpte", Vector3(0, 0.50, 0), Vector3(b.z * 2.0, 0.86, b.w * 2.0), 0.5)
	f.boite("marbre_prune", Vector3(0, 0.97, 0.01), Vector3(b.z * 2.0 + 0.10, 0.07, b.w * 2.0 + 0.08), 0.5, true)
	f.boite("or", Vector3(0, 0.915, 0.01), Vector3(b.z * 2.0 + 0.06, 0.03, b.w * 2.0 + 0.05), 0.5, true)
	for k in 4:
		var x := (k - 1.5) * b.z * 0.5
		_cadre_long(Vector3(x, 0.50, b.w + 0.012), b.z * 0.5 - 0.10, 0.66, 0.045)
		_panneau("gravure", Vector3(x, 0.50, b.w + 0.012), Basis.IDENTITY, 0.44, 0.44)
	var y := 1.005
	for x: float in [-1.55, 1.55]:
		_candelabre(Vector3(x, y, 0), 0.72, 0.8)
	_fruits(Vector3(0, y, 0), 1.15)
	for k in 6:
		var x := [-1.15, -0.95, -0.72, 0.72, 0.95, 1.15][k] as float
		_peint([16, 14, 9, 13, 16, 9][k], func() -> void: f.tour("palette", Vector3(x, y, 0.10 * (k % 2)), PackedVector2Array([Vector2(0.055, 0), Vector2(0.062, 0.16), Vector2(0.022, 0.23), Vector2(0.020, 0.31), Vector2(0.0, 0.31)]), 10, true))
		_galbe("or", Vector3(x, y + 0.325, 0.10 * (k % 2)), Basis.IDENTITY, Vector3.ONE * 0.026, 1.0, 6, 5)
	f.pose = Transform3D.IDENTITY


# --- La bibliothèque ------------------------------------------------------------------------------------------------------------------------------------

func _bibliotheque() -> void:
	var h: float = PlanChateau.HAUTEURS["biblio"]
	for cote: String in ["n", "s", "e", "o"]:
		f.section = "biblio_murs"
		var l := long_du_mur("biblio", cote)
		var trous := []
		if cote == "e":
			for z: float in [8.6, 12.0, 15.4]:
				trous.append(Fabrique.ouverture(_au_mur("biblio", cote, 0, z), 1.0, 1.3, 5.0, 1.1))
		var tous := _paroi("biblio", cote, "soierie", trous, h, 0.9)
		_bandeau("bois_sculpte", h - 0.16, Fabrique.rect(0.34, 0.32, 0.14), tous, l)
		_bandeau("or", h - 0.34, Fabrique.rect(0.22, 0.05, 0.10), tous, l)
		f.section = "biblio_livres"
		match cote:
			"n", "s":
				_rayonnage(-6.9, 6.9, 0.18, 7)
				_rayonnage(-6.9, 6.9, 3.52, 7)
				_galerie(l)
			"e":
				f.section = "biblio_vitraux"
				for i in 3:
					_fenetre(trous[i], 1.0, [ROSE, AMBRE, AMBRE][i])
				f.section = "biblio_livres"
				_lambris(tous, l, 1.05)
			"o":
				_huisserie(tous[0])
				_portiere(tous[0])
				for x: float in [-1.0, 1.0]:
					_rayonnage(x * 3.45 - 1.6, x * 3.45 + 1.6, 0.18, 7)
					_tableau(1 if x < 0.0 else 2, Vector3(x * 3.45, 4.75, 0.03), 2.3)
				_panneau("blason", Vector3(0, 5.3, 0.10), Basis.IDENTITY, 1.1, 1.38)
	f.pose = Transform3D.IDENTITY
	f.section = "biblio_plafond"
	f.pan("semis", Vector3(9, h, 5), Vector3(23, h, 5), Vector3(23, h, 19), Vector3(9, h, 19), Vector3.DOWN, 1.0)
	var s := f.surface("semis")
	for i in s.uv.size():
		s.uv[i] /= 2.3333
	for k in 7:
		var t := 14.0 * k / 6.0
		f.boite("bois_sculpte", Vector3(9 + t, h - 0.13, 12), Vector3(0.26, 0.26, 14), 1.0, true)
		f.boite("bois_sculpte", Vector3(16, h - 0.13, 5 + t), Vector3(14, 0.26, 0.26), 1.0, true)
		f.boite("or", Vector3(9 + t, h - 0.268, 12), Vector3(0.07, 0.02, 14), 1.0, true)
		f.boite("or", Vector3(16, h - 0.268, 5 + t), Vector3(14, 0.02, 0.07), 1.0, true)
	f.section = "biblio_lustre"
	_lustre_royal(Vector3(16, 3.9, 12), 1.15, h, 1.25)
	f.section = "biblio_meubles"
	_tapis_etendu(Vector3(16, 0, 12), 0.0, 6.2, 8.2)
	_globe(Vector3(PlanChateau.GLOBE.x, 0, PlanChateau.GLOBE.y))
	_table_de_lecture()
	for q in PlanChateau.FAUTEUILS:
		_bergere(Vector3(q.x, 0, q.y), deg_to_rad(q.z))
	_gueridon(Vector3(21.2, 0, 12.0), 0.34, 0.62)
	_lampe_de_table(Vector3(21.2, 0.62, 12.0))
	_livre_pose(Vector3(21.0, 0.62, 12.15), 0.4, 16)
	_gueridon(Vector3(13.4, 0, 17.0), 0.32, 0.60)
	_candelabre(Vector3(13.4, 0.60, 17.0), 0.55, 0.9)
	_echelle()


func _galerie(l: float) -> void:
	var y := 3.42
	var p := 1.15
	f.boite("bois_sculpte", Vector3(0, y - 0.07, p * 0.5), Vector3(l, 0.14, p), 0.9, true)
	f.boite("or", Vector3(0, y - 0.07, p + 0.012), Vector3(l, 0.05, 0.02), 0.9, true)
	for k in 8:
		var x := lerpf(-l * 0.5 + 0.1, l * 0.5 - 0.1, k / 7.0)
		var console := PackedVector3Array()
		for i in 8:
			var a := PI * 0.5 * i / 7.0
			console.append(Vector3(x, y - 0.14 - 0.55 * (1.0 - sin(a)), PlanChateau.RAYON_P + 0.08 + (p - PlanChateau.RAYON_P - 0.18) * (1.0 - cos(a))))
		f.moulure("or", console, Fabrique.rect(0.07, 0.06), Vector3.RIGHT)
		f.tour("or", Vector3(x, y, p - 0.07), PackedVector2Array([Vector2(0.04, 0), Vector2(0.025, 0.1), Vector2(0.035, 0.5), Vector2(0.025, 0.9), Vector2(0.05, 0.98), Vector2(0.0, 1.06)]), 8, true)
	for dy: float in [0.12, 0.92]:
		f.moulure("or", ligne(Vector3(-l * 0.5, y + dy, p - 0.07), Vector3(l * 0.5, y + dy, p - 0.07)), Fabrique.rect(0.05, 0.05), Vector3.UP)
	for k in int(l / 0.22):
		var x := -l * 0.5 + 0.11 + k * 0.22
		f.moulure("or", PackedVector3Array([Vector3(x, y + 0.12, p - 0.07), Vector3(x + 0.05, y + 0.38, p - 0.07), Vector3(x - 0.05, y + 0.66, p - 0.07), Vector3(x, y + 0.92, p - 0.07)]), Fabrique.rond(0.011, 4), Vector3.BACK)
	for x: float in [-4.6, 0.0, 4.6]:
		f.ampoule(Vector3(x, y - 0.30, p - 0.12), 0.34)
		f.lampe(Vector3(x, y - 0.45, p + 0.15), CHAUD * 4.0, 3.4)
		f.lampe(Vector3(x, y + 1.9, p + 0.15), CHAUD * 4.5, 3.6)


func _globe(p: Vector3) -> void:
	var r := 0.58
	var c := p + Vector3(0, 1.12, 0)
	var axe := Basis(Vector3.BACK, 0.41)
	f.nappe("globe", func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var b := (v - 0.5) * PI
		return c + axe * Vector3(sin(a) * cos(b), -sin(b), cos(a) * cos(b)) * r, 30, 16, Vector2.ONE, Vector3.UP)
	var s := f.surface("globe")
	for i in s.n.size():
		s.n[i] = (s.v[i] - c).normalized()
	s.idx.clear()
	for j in 16:
		for i in 30:
			var k := j * 31 + i
			f.carre(s, k, k + 1, k + 32, k + 31)
	var meridien := PackedVector3Array()
	for i in 40:
		var a := TAU * i / 40.0
		meridien.append(c + axe * Vector3(sin(a), cos(a), 0) * (r + 0.05))
	f.moulure("or", meridien, Fabrique.rect(0.03, 0.05), Vector3.BACK, true)
	f.moulure("or", _cercle(c, r + 0.13, 40), Fabrique.rect(0.12, 0.04), Vector3.UP, true)
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		var d := Vector3(sin(a), 0, cos(a))
		f.moulure("bois_sculpte", PackedVector3Array([c + d * (r + 0.13), p + d * 0.60 + Vector3(0, 0.72, 0), p + d * 0.30 + Vector3(0, 0.34, 0), p + d * 0.48 + Vector3(0, 0.03, 0)]), Fabrique.rond(0.040, 7), Vector3(d.z, 0, -d.x))
		_galbe("or", p + d * 0.49 + Vector3(0, 0.05, 0), Basis.IDENTITY, Vector3.ONE * 0.055, 1.0, 8, 5)
	f.tour("or", p, PackedVector2Array([Vector2(0.30, 0.31), Vector2(0.33, 0.34), Vector2(0.30, 0.37), Vector2(0.0, 0.37)]), 20)
	f.lampe(c + Vector3(0.3, 1.3, 0.9), CHAUD * 1.5, 3.0)


func _livre_pose(p: Vector3, lacet: float, couleur: int, ouvert := false) -> void:
	var avant := f.pose
	f.pose = avant * Transform3D(Basis(Vector3.UP, lacet), p)
	if ouvert:
		_peint(couleur, func() -> void: f.boite("palette", Vector3(0, 0.006, 0), Vector3(0.42, 0.012, 0.29), 0.5))
		_peint(0, func() -> void: f.nappe("palette", func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.40, 0.014 + 0.030 * absf(sin(u * TAU)) * (1.0 - absf(u - 0.5)), (v - 0.5) * 0.27), 16, 2, Vector2.ONE, Vector3.UP))
	else:
		_peint(couleur, func() -> void: f.boite("palette", Vector3(0, 0.024, 0), Vector3(0.21, 0.048, 0.28), 0.5))
		_peint(0, func() -> void: f.boite("palette", Vector3(0.006, 0.024, 0), Vector3(0.206, 0.034, 0.284), 0.5))
		f.boite("or", Vector3(0, 0.049, 0), Vector3(0.10, 0.003, 0.14), 1.0)
	f.pose = avant


func _lampe_de_table(p: Vector3) -> void:
	f.tour("or", p, PackedVector2Array([Vector2(0.09, 0), Vector2(0.08, 0.02), Vector2(0.02, 0.05), Vector2(0.03, 0.12), Vector2(0.015, 0.20), Vector2(0.012, 0.34)]), 10, true)
	f.tour("lueur_ambre", p, PackedVector2Array([Vector2(0.17, 0.27), Vector2(0.13, 0.37), Vector2(0.05, 0.44)]), 14)
	f.moulure("or", _cercle(p + Vector3(0, 0.27, 0), 0.17, 16), Fabrique.rond(0.010, 5), Vector3.UP, true)
	f.ampoule(p + Vector3(0, 0.33, 0), 0.7, Color(1.0, 0.52, 0.18) * 0.6)
	f.lampe(p + Vector3(0, 0.30, 0), CHAUD * 4.0, 2.8)


func _table_de_lecture() -> void:
	var t := PlanChateau.PUPITRE
	f.pose = Transform3D(Basis.IDENTITY, Vector3(t.x, 0, t.y))
	f.boite("bois_sculpte", Vector3(0, 0.74, 0), Vector3(t.z * 2.0, 0.07, t.w * 2.0), 0.5, true)
	f.boite("or", Vector3(0, 0.695, 0), Vector3(t.z * 2.0 - 0.06, 0.02, t.w * 2.0 - 0.06), 0.5, true)
	f.boite("velours_prune", Vector3(0, 0.777, 0), Vector3(t.z * 2.0 - 0.24, 0.006, t.w * 2.0 - 0.24), 0.5)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			f.tour("bois_sculpte", Vector3(x * (t.z - 0.14), 0, z * (t.w - 0.14)), PackedVector2Array([Vector2(0.05, 0), Vector2(0.075, 0.08), Vector2(0.04, 0.20), Vector2(0.07, 0.44), Vector2(0.045, 0.60), Vector2(0.07, 0.70)]), 9, true)
		_lampe_de_table(Vector3(x * 1.02, 0.78, -0.24))
		_chaise(Vector3(x * 0.62, 0, 0.98), PI)
	_livre_pose(Vector3(-0.62, 0.78, 0.18), 0.08, 16, true)
	_livre_pose(Vector3(0.60, 0.78, 0.20), -0.12, 17, true)
	for k in 5:
		_livre_pose(Vector3(0.05 + 0.02 * (k % 2), 0.78 + 0.05 * k, -0.20), 0.3 * sin(k * 2.1), [17, 16, 8, 6, 4][k])
	_livre_pose(Vector3(-0.32, 0.78, -0.26), 1.2, 12)
	f.pose = Transform3D.IDENTITY


func _echelle() -> void:
	var e := PlanChateau.ECHELLE
	for x: float in [-0.24, 0.24]:
		f.moulure("bois_sculpte", ligne(Vector3(e.x + x, 0, e.y + 0.62), Vector3(e.x + x, 3.35, e.y + 0.02), 0.7), Fabrique.rect(0.05, 0.08), Vector3.RIGHT)
	for k in 9:
		var t := (k + 0.7) / 10.0
		f.moulure("or", PackedVector3Array([Vector3(e.x - 0.24, 3.35 * t, e.y + 0.62 - 0.60 * t), Vector3(e.x + 0.24, 3.35 * t, e.y + 0.62 - 0.60 * t)]), Fabrique.rond(0.018, 6), Vector3.UP)


# --- La chambre royale ------------------------------------------------------------------------------------------------------------------------------------

func _chambre() -> void:
	var h: float = PlanChateau.HAUTEURS["chambre"]
	for cote: String in ["n", "s", "e", "o"]:
		f.section = "chambre_murs"
		var l := long_du_mur("chambre", cote)
		var trous := []
		match cote:
			"o":
				for z: float in [-22.6, -14.4]:
					trous.append(Fabrique.ouverture(_au_mur("chambre", cote, 0, z), 0.92, 1.1, 3.6, 0.95))
			"n":
				trous.append(Fabrique.ouverture(_au_mur("chambre", cote, -18.2, 0), 1.0, 1.1, 3.6, 1.0))
		var tous := _paroi("chambre", cote, "soierie_rose", trous, h, 0.85)
		var gardes := tous.duplicate()
		if cote == "e":
			gardes.append(Fabrique.ouverture(_au_mur("chambre", cote, 0, -16.8), 1.45, 0.0, 5.6, 0.2))
		_bandeau("marbre_lisse", h - 0.18, Fabrique.rect(0.36, 0.36, 0.15), tous, l)
		_bandeau("or", h - 0.38, Fabrique.rect(0.24, 0.05, 0.11), tous, l)
		_bandeau("marbre_lisse", 0.92, Fabrique.rect(0.10, 0.10, 0.03), gardes, l, 0.36)
		_bandeau("or", 0.985, Fabrique.rect(0.08, 0.025, 0.03), gardes, l, 0.36)
		for o: Dictionary in tous:
			if o["b"] < 0.5:
				_huisserie(o)
				_portiere(o)
			else:
				_fenetre(o, 0.95, ROSE if cote == "o" else AMBRE)
				for c: float in [-1.0, 1.0]:                 # les rideaux
					_theatre._pan_de_rideau(func(u: float, v: float) -> Vector3: return Vector3(o["x"] + c * (1.55 - 0.62 * u * (0.62 + 0.38 * cos(v * PI * 0.9))), lerpf(4.95, 0.04, v), 0.22), 18, 8, 3.0, 0.055)
				f.moulure("or", PackedVector3Array([Vector3(o["x"] - 1.75, 4.98, 0.22), Vector3(o["x"] + 1.75, 4.98, 0.22)]), Fabrique.rond(0.04, 7), Vector3.UP)
				for c: float in [-1.0, 1.0]:
					_galbe("or", Vector3(o["x"] + c * 1.80, 4.98, 0.22), Basis.IDENTITY, Vector3.ONE * 0.08, 1.0, 8, 6)
		if cote == "e":
			f.section = "chambre_meubles"
			var x := _au_mur("chambre", cote, 0, -16.8)
			_cheminee(x, 1.30, 1.20, h)
			_tableau(1, Vector3(x, 3.05, 0.50), 1.65)
			for c: float in [-1.0, 1.0]:
				_candelabre(Vector3(x + c * 0.72, 1.56, 0.44), 0.50, 0.16)
				_bras_de_lumiere(Vector3(x + c * 1.75, 2.4, 0.03))
		elif cote == "s":
			_tableau(0, Vector3(_au_mur("chambre", cote, -13.75, 0), 3.0, 0.03), 2.3)
	f.pose = Transform3D.IDENTITY
	f.section = "chambre_plafond"
	f.pan("semis", Vector3(-23, h, -25), Vector3(-10, h, -25), Vector3(-10, h, -12), Vector3(-23, h, -12), Vector3.DOWN, 1.0)
	var s := f.surface("semis")
	for i in s.uv.size():
		s.uv[i] /= 2.6
	for r: float in [2.4, 4.6]:
		f.moulure("or", _cercle(Vector3(-16.5, h - 0.03, -18.5), r, 48), Fabrique.rect(0.14, 0.09), Vector3.UP, true)
	f.section = "chambre_lustre"
	_lustre_royal(Vector3(-16.0, 3.35, -18.5), 0.78, h, 1.3)
	f.section = "chambre_lit"
	_lit()
	f.section = "chambre_meubles"
	_tapis_etendu(Vector3(-16.2, 0, -18.4), 0.0, 4.4, 6.4)
	for q in PlanChateau.BERGERES:
		_bergere(Vector3(q.x, 0, q.y), deg_to_rad(q.z), "velours_prune")
	_gueridon(Vector3(-13.75, 0, -14.2), 0.30, 0.60)
	_lampe_de_table(Vector3(-13.75, 0.60, -14.2))
	_coiffeuse()
	_armoire()
	for z: float in [-20.35, -16.65]:
		_gueridon(Vector3(-22.4, 0, z), 0.30, 0.62)
		_lampe_de_table(Vector3(-22.4, 0.62, z))
	_vase(Vector3(-10.55, 0, -12.6), 0.9)
	_vase(Vector3(-22.4, 0, -12.6), 0.9)


## Le lit à baldaquin, la tête contre le mur ouest.
func _lit() -> void:
	var t := PlanChateau.LIT
	var l := t.w
	var p := t.z
	f.pose = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(t.x, 0, t.y))
	f.boite("bois_sculpte", Vector3(0, 0.24, 0), Vector3(l * 2.0, 0.28, p * 2.0), 0.5)
	f.boite("or", Vector3(0, 0.17, 0), Vector3(l * 2.0 + 0.04, 0.035, p * 2.0 + 0.04), 0.5, true)
	_galbe("nappe", Vector3(0, 0.50, 0), Basis.IDENTITY, Vector3(l * 0.97, 0.16, p * 0.97), 0.24, 24, 8)
	# La couverture de velours, gonflée, qui retombe sur les côtés.
	f.nappe("velours_prune", func(u: float, v: float) -> Vector3:
		var x := (u * 2.0 - 1.0) * 1.24
		var bord := smoothstep(0.86, 1.10, absf(x))
		var y := 0.695 - 0.40 * bord + 0.020 * sin(u * 23.0) * (1.0 - bord) * sin(v * 9.0)
		return Vector3(clampf(x, -1.04, 1.04) * l + signf(x) * 0.02 * sin(v * 30.0) * bord, y, lerpf(-p * 0.32, p * 1.01, v)), 30, 16, Vector2.ONE, Vector3(0, 1, 0.05))
	f.nappe("soie_or", func(u: float, v: float) -> Vector3: return Vector3((u * 2.0 - 1.0) * l * 0.99, 0.715, lerpf(-p * 0.46, -p * 0.24, v)), 12, 2, Vector2.ONE, Vector3.UP)
	f.nappe("velours_prune", func(u: float, v: float) -> Vector3: return Vector3((u * 2.0 - 1.0) * l * 1.03, 0.69 - 0.40 * v, p * 1.015 + 0.02 * sin(u * 40.0) * v), 24, 3, Vector2.ONE, Vector3.BACK)
	for c: float in [-1.0, 1.0]:
		_coussin("nappe", Vector3(c * 0.52, 0.86, -p + 0.40), Basis(Vector3.RIGHT, -0.95), 0.80)
		_coussin("soie_or", Vector3(c * 0.36, 0.92, -p + 0.60), Basis(Vector3.RIGHT, -0.75), 0.52)
	_coussin("velours_prune", Vector3(0, 0.93, -p + 0.76), Basis(Vector3.RIGHT, -0.65) * Basis(Vector3.BACK, PI * 0.25), 0.38)
	# La tête de lit.
	_galbe("velours_prune", Vector3(0, 1.15, -p + 0.02), Basis.IDENTITY, Vector3(l * 0.93, 0.62, 0.08), 0.36, 20, 10)
	var arc := PackedVector3Array()
	for i in 21:
		var a := PI * i / 20.0
		arc.append(Vector3(-cos(a) * l * 0.97, 1.35 + 0.62 * pow(sin(a), 0.7), -p + 0.02))
	f.moulure("or", arc, Fabrique.rect(0.10, 0.12), Vector3.BACK)
	_panneau("blason", Vector3(0, 1.62, -p + 0.13), Basis.IDENTITY, 0.62, 0.78)
	# Les colonnes, le ciel de lit et ses rideaux.
	var haut := 3.35
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var q := Vector3(x * (l + 0.02), 0, z * (p + 0.02))
			f.tour("or", q, PackedVector2Array([Vector2(0.075, 0), Vector2(0.085, 0.10), Vector2(0.050, 0.18), Vector2(0.065, 0.60), Vector2(0.085, 0.72), Vector2(0.045, 0.82), Vector2(0.040, 1.9), Vector2(0.060, 2.0), Vector2(0.038, 2.1), Vector2(0.038, haut)]), 12, true)
			f.tour("or", q + Vector3(0, haut + 0.30, 0), PackedVector2Array([Vector2(0.06, 0), Vector2(0.09, 0.08), Vector2(0.03, 0.16), Vector2(0.07, 0.25), Vector2(0.0, 0.40)]), 10, true)
			_theatre._pan_de_rideau(func(u: float, v: float) -> Vector3:
				var serre := lerpf(1.0, 0.42, smoothstep(0.0, 0.55, v)) if v < 0.55 else lerpf(0.42, 0.62, smoothstep(0.55, 1.0, v))
				return Vector3(q.x - x * 0.62 * u * serre, lerpf(haut, 0.06, v), q.z - z * 0.02), 16, 10, 3.5, 0.045)
			f.tour("or", Vector3(q.x - x * 0.15, 1.52, q.z), PackedVector2Array([Vector2(0.10, 0), Vector2(0.125, 0.03), Vector2(0.10, 0.06)]), 10)
	f.boite("velours_prune", Vector3(0, haut + 0.10, 0), Vector3(l * 2.0 + 0.16, 0.20, p * 2.0 + 0.16), 0.5, true)
	f.boite("or", Vector3(0, haut + 0.24, 0), Vector3(l * 2.0 + 0.26, 0.10, p * 2.0 + 0.26), 0.5, true)
	for z: float in [-1.0, 1.0]:                          # le lambrequin en festons
		f.nappe("velours_prune", func(u: float, v: float) -> Vector3: return Vector3((u * 2.0 - 1.0) * (l + 0.09), haut + 0.18 - v * (0.30 + 0.12 * absf(sin(u * PI * 5.0))), z * (p + 0.10)), 40, 2, Vector2.ONE, Vector3(0, 0, z))
		f.nappe("velours_prune", func(u: float, v: float) -> Vector3: return Vector3(z * (l + 0.10), haut + 0.18 - v * (0.30 + 0.12 * absf(sin(u * PI * 5.0))), (u * 2.0 - 1.0) * (p + 0.09)), 40, 2, Vector2.ONE, Vector3(z, 0, 0))
		var feston := PackedVector3Array()
		for i in 41:
			var u := i / 40.0
			feston.append(Vector3((u * 2.0 - 1.0) * (l + 0.09), haut - 0.12 - 0.12 * absf(sin(u * PI * 5.0)), z * (p + 0.11)))
		f.moulure("or", feston, Fabrique.rond(0.018, 5), Vector3.BACK)
	_couronne(Vector3(0, haut + 0.30, p + 0.02), 0.20)
	f.lampe(Vector3(0, 2.7, 0.2), Color(1.0, 0.64, 0.42) * 6.0, 3.2)
	f.pose = Transform3D.IDENTITY


func _coiffeuse() -> void:
	var c := PlanChateau.COIFFEUSE
	f.pose = Transform3D(Basis(Vector3.UP, deg_to_rad(c.z)), Vector3(c.x, 0, c.y))
	f.boite("bois_sculpte", Vector3(0, 0.66, 0), Vector3(1.40, 0.18, 0.52), 0.5, true)
	f.boite("marbre_prune", Vector3(0, 0.77, 0), Vector3(1.46, 0.045, 0.58), 0.5, true)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_pied_or(Vector3(x * 0.62, 0, z * 0.20), Vector3(x * 0.64, 0.57, z * 0.21), 0.028)
		_cadre_long(Vector3(x * 0.36, 0.66, 0.265), 0.60, 0.12, 0.016)
		_candelabre(Vector3(x * 0.60, 0.79, -0.06), 0.46, 0.6)
	_galbe("miroir", Vector3(0, 1.42, -0.16), Basis.IDENTITY, Vector3(0.36, 0.52, 0.012), 1.0, 28, 12)
	var ovale := PackedVector3Array()
	for i in 32:
		var a := TAU * i / 32.0
		ovale.append(Vector3(sin(a) * 0.37, 1.42 + cos(a) * 0.53, -0.15))
	f.moulure("or", ovale, Fabrique.rect(0.07, 0.07), Vector3.BACK, true)
	_couronne(Vector3(0, 1.97, -0.15), 0.09)
	for k in 5:
		_peint([14, 15, 9, 7, 20][k], func() -> void: f.tour("palette", Vector3(-0.30 + 0.15 * k, 0.793, 0.12 + 0.04 * (k % 2)), PackedVector2Array([Vector2(0.026, 0), Vector2(0.034, 0.03), Vector2(0.012, 0.065), Vector2(0.0, 0.07)]), 9, true))
		_galbe("or", Vector3(-0.30 + 0.15 * k, 0.875, 0.12 + 0.04 * (k % 2)), Basis.IDENTITY, Vector3.ONE * 0.014, 1.0, 6, 4)
	f.pose = Transform3D.IDENTITY
	var t := PlanChateau.TABOURET
	_galbe("velours_prune", Vector3(t.x, 0.43, t.y), Basis.IDENTITY, Vector3(0.28, 0.06, 0.22), 0.5, 14, 6)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_pied_or(Vector3(t.x + x * 0.23, 0, t.y + z * 0.17), Vector3(t.x + x * 0.20, 0.40, t.y + z * 0.14))


func _armoire() -> void:
	var a := PlanChateau.ARMOIRE
	f.pose = Transform3D(Basis(Vector3.UP, deg_to_rad(a.z)), Vector3(a.x, 0, a.y))
	f.boite("bois_sculpte", Vector3(0, 1.32, 0), Vector3(1.90, 2.44, 0.66), 0.6)
	f.boite("bois_sculpte", Vector3(0, 2.62, 0.02), Vector3(2.10, 0.16, 0.78), 0.6, true)
	f.boite("or", Vector3(0, 2.52, 0.02), Vector3(2.02, 0.035, 0.73), 0.6, true)
	f.boite("bois_sculpte", Vector3(0, 0.09, 0.02), Vector3(2.02, 0.18, 0.74), 0.6)
	for x: float in [-1.0, 1.0]:
		for q: Array in [[0.72, 0.80], [1.78, 1.18]]:
			_cadre_long(Vector3(x * 0.47, q[0], 0.34), 0.76, q[1], 0.05)
		_panneau("papillon_or", Vector3(x * 0.47, 1.78, 0.345), Basis.IDENTITY, 0.56, 0.50)
		_galbe("or", Vector3(x * 0.055, 1.22, 0.36), Basis.IDENTITY, Vector3.ONE * 0.035, 1.0, 8, 5)
	f.pose = Transform3D.IDENTITY


# --- La salle du trésor -----------------------------------------------------------------------------------------------------------------------------------------

func _tresor() -> void:
	var bas := 3.2
	var haut: float = PlanChateau.HAUTEURS["tresor"]
	for cote: String in ["n", "s", "e", "o"]:
		f.section = "tresor_murs"
		var l := long_du_mur("tresor", cote)
		var tous := _paroi("tresor", cote, "marbre", [], _lunette(l * 0.5, bas, haut), 0.8)
		_arc_de_mur(l * 0.5, bas, haut)
		for o: Dictionary in tous:
			_huisserie(o)
		var x_libres: Array[float] = [-3.2, 0.0, 3.2]
		for x in x_libres:
			var occupe := tous.any(func(o: Dictionary) -> bool: return absf(float(o["x"]) - x) < 2.3)
			if occupe:
				continue
			_soierie(x - 1.15, x + 1.15, 0.75, 3.3)
			if cote != "e":
				_trophee(Vector3(x, 2.15, 0.08), 0.95)
		for x: float in [-4.9, 4.9]:
			if not tous.any(func(o: Dictionary) -> bool: return absf(float(o["x"]) - x) < 1.7):
				_bras_de_lumiere(Vector3(x, 2.2, 0.03), 1.1)
	f.section = "tresor_voute"
	_croisee("tresor", bas, haut, 2.2)
	f.section = "tresor_or"
	for i in PlanChateau.TAS.size():
		_tas(PlanChateau.TAS[i], i)
	for c in PlanChateau.COFFRES:
		_coffre(Vector3(c.x, 0, c.y), deg_to_rad(c.z))
	f.section = "tresor_armures"
	for i in range(2, PlanChateau.ARMURES.size()):
		_armure(Vector3(PlanChateau.ARMURES[i].x, 0, PlanChateau.ARMURES[i].y), deg_to_rad(PlanChateau.ARMURES[i].z))
	f.pose = Transform3D.IDENTITY
	# La couronne sur son socle, au milieu de la pièce.
	f.section = "tresor_socle"
	var p := Vector3(PlanChateau.COURONNE.x, 0, PlanChateau.COURONNE.y)
	f.tour("marbre_lisse", p, PackedVector2Array([Vector2(0.95, 0), Vector2(0.95, 0.15), Vector2(0.70, 0.15), Vector2(0.70, 0.30), Vector2(0.44, 0.30), Vector2(0.36, 0.42), Vector2(0.33, 0.70), Vector2(0.36, 0.98), Vector2(0.46, 1.06), Vector2(0.46, 1.12), Vector2(0.0, 1.12)]), 28)
	for q: Vector2 in [Vector2(0.95, 0.15), Vector2(0.70, 0.30), Vector2(0.46, 1.09)]:
		f.moulure("or", _cercle(p + Vector3(0, q.y, 0), q.x, 32), Fabrique.rond(0.025, 6), Vector3.UP, true)
	_coussin("velours_prune", p + Vector3(0, 1.19, 0), Basis(Vector3.RIGHT, -PI * 0.5), 0.62)
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		_galbe("or", p + Vector3(sin(a) * 0.40, 1.18, cos(a) * 0.40), Basis.IDENTITY, Vector3.ONE * 0.035, 1.0, 7, 5)
	f.lampe(p + Vector3(0, 2.6, 0.4), Color(1.0, 0.80, 0.54) * 2.4, 4.6)
	f.lampe(p + Vector3(0.9, 1.6, 0.9), Color(1.0, 0.76, 0.50) * 2.5, 3.0)
	f.section = "tresor_couronne"
	_couronne(p + Vector3(0, 1.265, 0), 0.155)
	f.section = "tresor_socle"
	_lustre_royal(p + Vector3(0, 3.35, 0), 0.62, haut, 1.0)
	_tapis_etendu(Vector3(16, 0, -19), 0.0, 4.0, 4.9)


## Un tas de pièces d'or, où luisent des pierres, une coupe et des couronnes.
func _tas(t: Vector4, n: int) -> void:
	var c := Vector3(t.x, 0, t.y)
	var s := f.surface("pieces_or")
	var forme := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := v * t.z * (1.0 + 0.13 * sin(a * 3.0 + n) + 0.07 * sin(a * 7.0 + n * 2.0))
		var y := t.w * pow(cos(minf(v, 1.0) * PI * 0.5), 1.35) * (1.0 + 0.10 * sin(a * 5.0 + v * 9.0 + n))
		return c + Vector3(sin(a) * r, y, cos(a) * r)
	var debut := s.v.size()
	f.nappe("pieces_or", forme, 34, 10, Vector2.ONE, Vector3.UP)
	for i in range(debut, s.v.size()):
		s.uv[i] = Vector2(s.v[i].x, s.v[i].z) / 0.95 + Vector2(0, s.v[i].y * 0.5)
	for k in 16:
		var u := alea.randf()
		var v := alea.randf_range(0.1, 0.8)
		var p: Vector3 = forme.call(u, v)
		if k < 9:
			var t2 := alea.randf_range(0.035, 0.065)
			_boule([14, 15, 13, 12][k % 4], p + Vector3(0, t2 * 0.4, 0), Vector3.ONE * t2, Basis(Vector3.RIGHT, alea.randf() * PI), 6, 4)
		elif k < 12:
			var b := Basis(Vector3(cos(k), 0, sin(k)), alea.randf_range(0.3, 0.9))
			var avant := f.pose
			f.pose = Transform3D(b, p)
			f.tour("or", Vector3.ZERO, PackedVector2Array([Vector2(0.07, 0), Vector2(0.015, 0.03), Vector2(0.015, 0.13), Vector2(0.075, 0.18), Vector2(0.085, 0.28), Vector2(0.075, 0.285)]), 12, true)
			f.pose = avant
		else:
			f.ampoule(p + Vector3(0, 0.03, 0), alea.randf_range(0.12, 0.26), Color(1.0, 0.82, 0.42))
	if t.w > 0.7:
		_couronne((forme.call(0.13, 0.42) as Vector3) + Vector3(0, -0.02, 0), 0.13)
	f.lampe(c + Vector3(0, t.w + 0.8, 0), Color(1.0, 0.74, 0.36) * 8.0, 3.4)


# --- Le jardin d'hiver -----------------------------------------------------------------------------------------------------------------------------------------------

## La serre : hauteur de la charpente de fer au-dessus de x.
static func _serre(x: float) -> float:
	return 4.6 + (PlanChateau.HAUTEURS["jardin"] - 4.6) * sqrt(maxf(1.0 - pow(x / 9.85, 2.0), 0.0))


func _jardin() -> void:
	f.section = "jardin_murs"
	var tous := _paroi("jardin", "s", "marbre", [], 13.0, 0.9)
	for o: Dictionary in tous:
		_huisserie(o)
	# Une fontaine murale de lierre et un grand papillon de vitrail entre les deux portes.
	_panneau("blason", Vector3(0, 4.3, 0.12), Basis.IDENTITY, 2.6, 3.25)
	f.lampe(Vector3(0, 4.4, 1.7), TEMPERE * 7.0, 4.5)
	for x: float in [-3.6, 3.6]:
		_bras_de_lumiere(Vector3(x, 2.6, 0.03), 1.2)
	for tige in 11:                                          # le lierre, qui grimpe par tiges
		var x := lerpf(-9.5, 9.5, tige / 10.0) + alea.randf_range(-0.4, 0.4)
		var y := 0.2
		var haut := alea.randf_range(4.2, 8.6) if absf(x) > 2.5 else 2.4
		while y < haut:
			var t := lerpf(0.95, 0.45, y / haut)
			x += alea.randf_range(-0.28, 0.28)
			y += t * 0.42
			if absf(absf(x) - 6.6) > 1.45 or y > 3.9:
				_lierre(Vector3(clampf(x, -9.7, 9.7), y, 0.10 + 0.06 * alea.randf()), t * alea.randf_range(0.9, 1.35), Vector3(alea.randf_range(-0.3, 0.3), 0.1, 1), alea.randf_range(0.8, 1.25))
	f.pose = Transform3D.IDENTITY
	# Le muret et la charpente de fer.
	f.section = "jardin_serre"
	var tour_ := PackedVector3Array()
	for a: Array in [[Vector3(-9.85, 0, -28), Vector3(-9.85, 0, -45.85)], [Vector3(-9.85, 0, -45.85), Vector3(9.85, 0, -45.85)], [Vector3(9.85, 0, -45.85), Vector3(9.85, 0, -28)]]:
		tour_.append_array(ligne(a[0], a[1], 1.2))
		var m := ligne(a[0], a[1])
		f.moulure("marbre_lisse", m, Fabrique.rect(0.30, 0.90, 0.0, 0.45), Vector3.UP)
		f.moulure("marbre_lisse", m, Fabrique.rect(0.44, 0.10, 0.0, 0.93), Vector3.UP)
		f.moulure("or", m, Fabrique.rect(0.36, 0.03, 0.0, 0.86), Vector3.UP)
	for k in 10:                                             # les arceaux
		var z := -28.0 - 17.85 * k / 9.0
		for c: float in [-1.0, 1.0]:
			f.moulure("fer", ligne(Vector3(c * 9.85, 0.95, z), Vector3(c * 9.85, 4.6, z)), Fabrique.rect(0.11, 0.11), Vector3.BACK)
			f.tour("or", Vector3(c * 9.85, 4.45, z), PackedVector2Array([Vector2(0.07, 0), Vector2(0.13, 0.08), Vector2(0.07, 0.18)]), 8)
		var arc := PackedVector3Array()
		for i in 27:
			var x := -cos(PI * i / 26.0) * 9.85
			arc.append(Vector3(x, _serre(x), z))
		f.moulure("fer", arc, Fabrique.rect(0.13, 0.10), Vector3.BACK)
		if k % 3 == 0:
			f.guirlande(arc, 0.62, 0.11, 0.8)
	for i in range(0, 27, 2):                              # les pannes
		var x := -cos(PI * i / 26.0) * 9.85
		f.moulure("fer", ligne(Vector3(x, _serre(x), -28), Vector3(x, _serre(x), -45.85), 2.0), Fabrique.rect(0.05, 0.05), Vector3.UP)
	for y: float in [2.3, 3.5]:
		f.moulure("fer", PackedVector3Array([Vector3(-9.85, y, -28), Vector3(-9.85, y, -45.85), Vector3(9.85, y, -45.85), Vector3(9.85, y, -28)]), Fabrique.rect(0.04, 0.05), Vector3.UP)
	for i in 11:                                             # le pignon du fond
		var x := lerpf(-9.85, 9.85, i / 10.0)
		f.moulure("fer", ligne(Vector3(x, 0.95, -45.85), Vector3(x, _serre(x), -45.85), 1.4), Fabrique.rect(0.07, 0.09), Vector3.BACK)
	f.moulure("or", ligne(Vector3(-9.85, 4.6, -45.80), Vector3(9.85, 4.6, -45.80)), Fabrique.rect(0.12, 0.10), Vector3.UP)
	var rayons := Vector3(0, 4.7, -45.80)
	for k in 9:
		var a := PI * (k + 0.5) / 9.0
		var bout := Vector3(-cos(a) * 9.6, 4.6 + sin(a) * 4.2, -45.80)
		f.moulure("or", ligne(rayons, bout, 1.4), Fabrique.rect(0.05, 0.05), Vector3.BACK)
	f.section = "jardin_fontaine"
	_fontaine()
	for b in PlanChateau.BANCS_JARDIN:
		_banc_de_marbre(Vector3(b.x, 0, b.y), deg_to_rad(b.z))
	f.section = "jardin_verdure"
	_plantations()


func _fontaine() -> void:
	var p := Vector3(PlanChateau.FONTAINE.x, 0, PlanChateau.FONTAINE.y)
	var r := PlanChateau.FONTAINE_R
	f.tour("marbre_lisse", p, PackedVector2Array([Vector2(r + 0.10, 0), Vector2(r + 0.06, 0.12), Vector2(r - 0.04, 0.20), Vector2(r - 0.02, 0.44), Vector2(r + 0.12, 0.50), Vector2(r + 0.12, 0.58), Vector2(r - 0.22, 0.58), Vector2(r - 0.24, 0.30)]), 40)
	f.moulure("or", _cercle(p + Vector3(0, 0.46, 0), r + 0.05, 44), Fabrique.rond(0.03, 6), Vector3.UP, true)
	f.tour("marbre_lisse", p, PackedVector2Array([Vector2(0.42, 0.1), Vector2(0.30, 0.52), Vector2(0.18, 0.72), Vector2(0.22, 1.05), Vector2(0.46, 1.18), Vector2(0.86, 1.34), Vector2(0.90, 1.42), Vector2(0.80, 1.42), Vector2(0.62, 1.30), Vector2(0.0, 1.28)]), 28, true)
	f.moulure("or", _cercle(p + Vector3(0, 1.40, 0), 0.90, 32), Fabrique.rond(0.026, 6), Vector3.UP, true)
	f.tour("or", p, PackedVector2Array([Vector2(0.20, 0.70), Vector2(0.26, 0.76), Vector2(0.20, 0.82)]), 20)
	f.tour("marbre_lisse", p, PackedVector2Array([Vector2(0.14, 1.28), Vector2(0.09, 1.50), Vector2(0.12, 1.72), Vector2(0.30, 1.82), Vector2(0.34, 1.88), Vector2(0.0, 1.86)]), 20, true)
	for x: float in [-1.0, 1.0]:                          # le papillon d'or au sommet
		for q: Array in [[0.30, 0.34, 0.34, 0.20, 0.55], [0.22, 0.06, 0.24, 0.15, -0.45]]:
			_galbe("or", p + Vector3(x * float(q[0]), 2.22 + float(q[1]), 0), Basis(Vector3.UP, x * 0.35) * Basis(Vector3.BACK, x * float(q[4])), Vector3(q[2], q[3], 0.022), 0.9, 14, 7)
	_galbe("or", p + Vector3(0, 2.26, 0), Basis.IDENTITY, Vector3(0.045, 0.32, 0.045), 1.0, 8, 8)
	for k in 8:
		var a := TAU * k / 8.0
		f.ampoule(p + Vector3(sin(a) * 1.7, 0.50, cos(a) * 1.7), 0.42, Color(0.92, 0.62, 1.0) * 0.6)
	f.lampe(p + Vector3(0, 0.8, 0), Color(1.0, 0.66, 0.56) * 9.0, 4.0)
	f.lampe(p + Vector3(0, 3.2, 1.0), Color(1.0, 0.68, 0.46) * 8.0, 5.0)


func _banc_de_marbre(p: Vector3, lacet: float) -> void:
	f.pose = Transform3D(Basis(Vector3.UP, lacet), p)
	f.boite("marbre_lisse", Vector3(0, 0.43, 0), Vector3(1.75, 0.09, 0.52), 0.5, true)
	f.boite("or", Vector3(0, 0.375, 0), Vector3(1.68, 0.02, 0.46), 0.5, true)
	for x: float in [-0.68, 0.68]:
		f.boite("marbre_lisse", Vector3(x, 0.19, 0), Vector3(0.16, 0.38, 0.42), 0.5)
	f.pose = Transform3D.IDENTITY


func _plantations() -> void:
	for m in PlanChateau.MASSIFS:
		var c := Vector3(m.x, 0, m.y)
		for q: Array in [[Vector3(0, 0, m.w), Vector3(m.z * 2.0, 0.34, 0.16)], [Vector3(0, 0, -m.w), Vector3(m.z * 2.0, 0.34, 0.16)], [Vector3(m.z, 0, 0), Vector3(0.16, 0.34, m.w * 2.0 + 0.16)], [Vector3(-m.z, 0, 0), Vector3(0.16, 0.34, m.w * 2.0 + 0.16)]]:
			f.boite("marbre_lisse", c + q[0] + Vector3(0, 0.17, 0), q[1], 0.7)
		f.pan("terre", c + Vector3(-m.z, 0.24, -m.w), c + Vector3(m.z, 0.24, -m.w), c + Vector3(m.z, 0.24, m.w), c + Vector3(-m.z, 0.24, m.w), Vector3.UP, 1.0)
		var long := maxf(m.z, m.w)
		var selon := Vector3(1, 0, 0) if m.z > m.w else Vector3(0, 0, 1)
		var large := minf(m.z, m.w)
		var bas := m.y > -31.0                             # le massif devant la porte reste bas, la fontaine se voit
		var n := int(long * 2.0 / 0.62)
		for k in n:
			var o := c + selon * lerpf(-long + 0.35, long - 0.35, (k + 0.5) / n) + Vector3(selon.z, 0, selon.x) * alea.randf_range(-large, large) * 0.45 + Vector3(0, 0.2, 0)
			_plante(o, alea.randf_range(0.7, 1.05), 2, 0.0, alea.randf_range(0.9, 1.2))
			if not bas and k % 3 == 1:
				_plante(o, alea.randf_range(2.2, 3.6), 1 if k % 2 else 0, 0.0, alea.randf_range(0.8, 1.05))
	# Dehors, contre la serre : une haie de feuillage qui cache l'horizon.
	for k in 120:
		var t := k / 120.0 * 55.6
		var p := Vector3(-11.0, 0, -28.0 - t) if t < 18.4 else (Vector3(-11.0 + (t - 18.4), 0, -47.0) if t < 38.0 else Vector3(11.0, 0, -47.0 + (t - 37.2)))
		var n := (Vector3(0, 0, -37) - p) * Vector3(1, 0, 1)
		var h := alea.randf_range(1.6, 2.9)
		carte(f, "feuillage_lac", p + Vector3(alea.randf_range(-0.5, 0.5), alea.randf_range(0.8, 2.6), alea.randf_range(-0.5, 0.5)), h, h, n.normalized(), 2 if k % 3 else 3, alea.randf() * TAU, Vector3(0, 0.6, 0) + n.normalized() * 0.4, 0.3, alea.randf_range(0.35, 0.75))
	# Les glycines sous les arceaux, et les lanternes.
	for k in 46:
		var x := alea.randf_range(-9.2, 9.2)
		if absf(x) < 3.0:
			continue
		var z := -28.0 - 17.85 * (alea.randi() % 10) / 9.0 + alea.randf_range(-0.1, 0.1)
		glycine(f, "feuillage_lac", Vector3(x, _serre(x) - 0.05, z), alea.randf_range(0.9, 1.7), alea.randf() * PI, 1.15)
		_au_plafond(Vector3(x, _serre(x) - 0.1, z))
	for q: Vector2 in [Vector2(-7.1, -30.2), Vector2(7.1, -30.2), Vector2(-7.1, -43.8), Vector2(7.1, -43.8)]:
		_lanterne(Vector3(q.x, 0, q.y), 0.95, 0.3)
	for q: Vector2 in [Vector2(-4.4, -33.0), Vector2(4.4, -33.0), Vector2(-4.4, -41.0), Vector2(4.4, -41.0)]:
		_suspendue(Vector3(q.x, _serre(q.x), q.y), 0.62, 3.2)
	arche(f, Vector3(0, 0, -41.9), 0.0, alea, "feuillage_lac")
	for z: float in [-32.0, -37.0, -42.0]:
		for x: float in [-5.5, 5.5]:
			f.lampe(Vector3(x, 3.4, z), Color(1.0, 0.62, 0.46) * 6.0, 5.0)


func _au_plafond(p: Vector3) -> void:
	for k in 3:
		var d := _au_hasard(0.35)
		carte(f, "feuillage_lac", p + d, alea.randf_range(0.5, 0.9), alea.randf_range(0.5, 0.9), Vector3(d.x, -1.0, d.z), 2, alea.randf() * TAU, Vector3(d.x, -0.5, d.z), 0.5, alea.randf_range(0.7, 1.1))


# --- L'entrée, sur la Grande Place -----------------------------------------------------------------------------------------------------------------------------------------------

## La porte du château, sous le grand arc du palais (`p` : le pied de l'arc), et le pont de marbre qui y mène.
func entree(atelier: Fabrique, p: Vector3) -> void:
	f = atelier
	alea.seed = 57
	f.pose = Transform3D(Basis.IDENTITY, p)
	var h := Plan.PONT_H
	# Le portail de marbre et son fronton.
	var o := Fabrique.ouverture(0.0, 1.42, h, 2.82, 1.22)
	f.mur("marbre_lisse", -3.12, 3.12, -0.5, func(_x: float) -> float: return 5.12, [o], -0.36, 0.62, 0.7)
	_huisserie_en(o, -0.36)
	for m: Array in [["marbre_lisse", 5.08, 0.46, 0.24, 0.20], ["or", 4.94, 0.34, 0.05, 0.16], ["or", 5.22, 0.52, 0.04, 0.22]]:
		f.moulure(m[0], ligne(Vector3(-3.1, m[1], -0.36), Vector3(3.1, m[1], -0.36), 0.7), Fabrique.rect(m[2], m[3], m[4]), Vector3.UP)
	f.guirlande(ligne(Vector3(-3.0, 5.28, 0.06), Vector3(3.0, 5.28, 0.06)), 0.30, 0.10, 0.8)
	_panneau("enseigne_chateau", Vector3(0, 4.67, -0.20), Basis.IDENTITY, 2.50, 0.43)
	_cadre_long(Vector3(0, 4.67, -0.21), 2.58, 0.50, 0.05)
	_panneau("blason", Vector3(0, 5.98, -0.02), Basis.IDENTITY, 1.12, 1.40)
	for c: float in [-1.0, 1.0]:
		_colonne_royale(Vector3(c * 2.28, h, 0.10), 4.0, 0.20)
		f.boite("marbre_lisse", Vector3(c * 2.28, 4.55, -0.02), Vector3(0.66, 0.76, 0.66), 0.5, true)
		f.lampe(Vector3(c * 2.3, 2.2, 1.2), CHAUD * 3.0, 3.6)
	# Le vestibule : trois mètres de marbre et de soie, puis la salle du trône au loin.
	var fond := -3.7
	f.nappe("semis", func(u: float, v: float) -> Vector3:
		var a := lerpf(0.02, PI - 0.02, u)
		return Vector3(-cos(a) * 1.60, 2.95 + sin(a) * 1.42, lerpf(-0.98, fond, v)), 14, 5, Vector2(1.9, 1.05), Vector3.DOWN)
	for c: float in [-1.0, 1.0]:
		f.pan("soierie", Vector3(c * 1.60, h, -0.98), Vector3(c * 1.60, h, fond), Vector3(c * 1.60, 2.95, fond), Vector3(c * 1.60, 2.95, -0.98), Vector3(-c, 0, 0), 0.6)
		f.moulure("marbre_prune", ligne(Vector3(c * 1.58, h + 0.14, -0.98), Vector3(c * 1.58, h + 0.14, fond), 0.6), Fabrique.rect(0.10, 0.28), Vector3.UP)
		f.moulure("or", ligne(Vector3(c * 1.58, 2.95, -0.98), Vector3(c * 1.58, 2.95, fond), 0.6), Fabrique.rect(0.12, 0.10), Vector3.UP)
		var avant := f.pose
		f.pose = avant * Transform3D(Basis(Vector3.UP, -c * PI * 0.5), Vector3(c * 1.60, 0, -2.9))
		_bras_de_lumiere(Vector3(0, 2.05, 0.02), 0.8)
		# Le battant ouvert, rabattu contre le mur.
		f.pose = avant * Transform3D(Basis(Vector3.UP, -c * (PI * 0.5 - 0.16)), Vector3(c * 1.45, h, -1.0))
		_battant(-c, 1.32, 2.72)
		f.pose = avant
	var b := Fabrique.ouverture(0.0, 1.60, h, 2.95, 1.42)
	f.vitrail("seuil", b, fond + 0.01, 1.0)
	f.pan("marbre_lisse", Vector3(-1.62, h, fond), Vector3(1.62, h, fond), Vector3(1.62, h, -0.3), Vector3(-1.62, h, -0.3), Vector3.UP, 0.6)
	f.lampe(Vector3(0, 2.6, -2.0), CHAUD * 8.0, 4.5)
	f.lampe(Vector3(0, 2.0, 0.9), Color(1.0, 0.62, 0.34) * 7.0, 5.0)
	# Le perron et le pont.
	var l := Plan.PONT_DEMI
	f.boite("marbre_lisse", Vector3(0, h * 0.5 - 0.4, 0.42), Vector3(6.4, h + 0.8, 1.56), 0.7)
	f.boite("marbre_lisse", Vector3(0, h * 0.5 - 0.15, 2.55), Vector3(l * 2.0 + 0.4, h + 0.3, 2.9), 0.7)
	f.boite("or", Vector3(0, h - 0.05, 4.008), Vector3(l * 2.0 + 0.4, 0.035, 0.016), 0.8)
	for c: float in [-1.0, 1.0]:
		f.balustrade(PackedVector3Array([Vector3(c * l, h, 3.62), Vector3(c * l, h, 2.4), Vector3(c * l, h, 1.20)]), 0.86, 1.25, false)
		f.balustrade(PackedVector3Array([Vector3(c * (l + 0.30), h, 1.08), Vector3(c * 3.05, h, 1.08)]), 0.86, 1.4, false)
		_vase(Vector3(c * 2.55, h, 0.62), 0.72)
		var q := p + Vector3(c * l, h + 0.94, 3.62)
		_lanterne(q, 0.62, 0.0)
		f.pose = Transform3D(Basis.IDENTITY, p)
	# Le tapis rouge, du bord de la place jusqu'au fond.
	_chemin_d_honneur(PackedVector2Array([Vector2(h + 0.014, 4.0), Vector2(h + 0.014, fond)]), 0.95)
	f.pose = Transform3D.IDENTITY


func _huisserie_en(o: Dictionary, z: float) -> void:
	var avant := f.pose
	f.pose = avant * Transform3D(Basis.IDENTITY, Vector3(0, 0, z))
	_huisserie(o)
	f.pose = avant


## Un battant de la porte d'or : ses gonds à l'origine, `c` : le côté où il s'étend.
func _battant(c: float, l: float, n: float) -> void:
	var x := c * l * 0.5
	f.boite("or_vieux", Vector3(x, n * 0.5, 0), Vector3(l, n, 0.09), 0.7, true)
	for q: Array in [[0.46, 0.62], [1.42, 1.06], [2.36, 0.62]]:
		_cadre_long(Vector3(x, q[0], 0.055), l - 0.26, float(q[1]), 0.06)
	_panneau("lueur_ambre", Vector3(x, 1.42, 0.052), Basis.IDENTITY, l - 0.38, 0.94)
	_panneau("papillon_or", Vector3(x, 1.42, 0.075), Basis.IDENTITY, 0.80, 0.70)
	_galbe("or", Vector3(c * (l - 0.10), 1.10, 0.09), Basis.IDENTITY, Vector3.ONE * 0.05, 1.0, 9, 6)
