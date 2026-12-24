class_name Carte
extends Control
## La carte du lieu où l'on est, dessinée d'après son plan. Toucher un endroit y envoie le joueur à pied.

signal destination(p: Vector3)

const ZONES := {"place": Rect2(-27.0, -34.0, 54.0, 68.0), "lac": Rect2(-50.0, -48.0, 100.0, 102.0), "arcade": Rect2(-11.6, -15.4, 23.2, 36.7), "theatre": Rect2(-20.0, -14.5, 34.0, 43.0),
	"chateau": Rect2(-27.5, -48.0, 53.0, 69.0), "viperia": Rect2(-20.0, -17.0, 36.0, 35.0), "psykoria": Rect2(-16.5, -18.5, 33.0, 38.0)}       # mètres montrés (x, z)

var lieu: Lieu
var joueur: Joueur
var foule: Foule
var envol: Envol
var autres := {}                       # les autres joueurs du salon : numéro -> JoueurDistant


## La même carte, pour l'afficher dans un panneau.
func copie() -> Carte:
	var c := Carte.new()
	c.lieu = lieu
	c.joueur = joueur
	c.foule = foule
	c.envol = envol
	c.autres = autres
	return c


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


func _process(_d: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _echelle() -> float:
	var z: Rect2 = ZONES[lieu.id]
	return minf(size.x / z.size.x, size.y / z.size.y)


func _vers(p: Vector2) -> Vector2:
	return size * 0.5 + (p - (ZONES[lieu.id] as Rect2).get_center()) * _echelle()


func _gui_input(e: InputEvent) -> void:
	var m := e as InputEventMouseButton
	if m and m.pressed and m.button_index == MOUSE_BUTTON_LEFT:
		var p := (m.position - size * 0.5) / _echelle() + (ZONES[lieu.id] as Rect2).get_center()
		if lieu.id in ["lac", "viperia", "psykoria"] and not lieu.atteignable(p):       # les chemins sont étroits : on accepte un doigt un peu à côté
			var q := lieu.borner(p)
			if q.distance_to(p) < 3.5:
				p = q
		if lieu.atteignable(p):
			accept_event()
			destination.emit(Vector3(p.x, lieu.sol(p), p.y))


func _draw() -> void:
	if not is_instance_valid(lieu):
		return
	match lieu.id:
		"lac": _dessiner_lac()
		"arcade": _dessiner_arcade()
		"theatre": _dessiner_theatre()
		"chateau": _dessiner_chateau()
		"viperia": _dessiner_viperia()
		"psykoria": _dessiner_psykoria()
		_: _dessiner_place()
	_dessiner_passages()
	_dessiner_gens()


# --- La Grande Place -----------------------------------------------------------------------------------------------------------------

func _dessiner_place() -> void:
	var e := _echelle()
	draw_rect(Rect2(Vector2.ZERO, size), Color("3a2a63"))
	# Canal, puis place.
	draw_colored_polygon(_contour(3.4), Color("5b62b8"))
	draw_colored_polygon(_contour(0.0), Color("8d7391"))
	draw_polyline(_ferme(_contour(0.0)), Color("ecc48e"), 3.0, true)
	for v: Array[Vector2] in [Plan.VIADUC_GAUCHE, Plan.VIADUC_DROIT]:
		var p := PackedVector2Array()
		for i in 21:
			p.append(_vers(Plan.viaduc(v, i / 20.0)[0]))
		draw_polyline(p, Color("e9d3cf"), 3.6 * e, true)
		draw_polyline(p, Color("c99c86"), 0.4 * e, true)
	# Palais : terrasse, toit et ses deux ailes.
	var c := Vector2(Plan.AXE_PALAIS, Plan.Z_FACADE - 2.5)
	for s: float in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([_vers(c + Vector2(2.0 * s, 0.5)), _vers(c + Vector2(15.0 * s, -3.5)), _vers(c + Vector2(19.0 * s, 0.5)), _vers(c + Vector2(9.0 * s, 3.0))]), Color("e2772e"))
		draw_polyline(PackedVector2Array([_vers(c + Vector2(2.0 * s, 0.5)), _vers(c + Vector2(15.0 * s, -3.5)), _vers(c + Vector2(19.0 * s, 0.5))]), Color("fff0e4"), 3.0, true)
	_rond(c, 3.6, Color("f4e4e6"))
	_rond(c, 1.5, Color("f7a63a"))
	# Fontaine et filets d'or.
	for r: float in [14.9, 12.7, 8.75]:
		draw_arc(_vers(Vector2.ZERO), r * e, 0, TAU, 72, Color("e9b868", 0.7), 1.5, true)
	_rond(Vector2.ZERO, Plan.FONTAINE_MARCHE, Color("f0dccb"))
	_rond(Vector2.ZERO, Plan.FONTAINE_BASSIN - 0.5, Color("9f9cf0"))
	_rond(Vector2.ZERO, 2.4, Color("8a5a48"))
	for m: Array in Plan.MASSIFS:
		var a := deg_to_rad(m[4])
		var d: Vector2 = Vector2(cos(a), -sin(a)) * float(m[2])
		draw_line(_vers(Vector2(m[0], m[1]) - d), _vers(Vector2(m[0], m[1]) + d), Color("b04fd0"), m[3] * 2.0 * e, true)
	for b in Plan.BANCS:
		var d := Vector2(cos(deg_to_rad(b.z)), -sin(deg_to_rad(b.z)))
		draw_line(_vers(Vector2(b.x, b.y) - d), _vers(Vector2(b.x, b.y) + d), Color("7a4526"), 0.6 * e, true)
	for a in Plan.ARBRES:
		_rond(Vector2(a.x, a.y), 2.3 * a.z, Color("d68be8", 0.92))
	for l in Plan.LAMPES:
		_rond(Vector2(l.x, l.y), 0.45, Color("ffd98a"))


func _contour(plus: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 72:
		var a := TAU * i / 72.0
		var rz := Plan.BORD_Z_PALAIS if sin(a) < 0.0 else Plan.BORD_Z_JARDIN
		p.append(_vers(Vector2(cos(a) * (Plan.BORD_X + plus), sin(a) * (rz + plus))))
	return p


# --- Le Lac au papillon ---------------------------------------------------------------------------------------------------------------

func _dessiner_lac() -> void:
	var e := _echelle()
	draw_rect(Rect2(Vector2.ZERO, size), Color("45602f"))
	draw_colored_polygon(_rive(1.0), Color("6d8a45"))
	draw_colored_polygon(_rive(0.0), Color("5a55ad"))
	draw_polyline(_ferme(_rive(PlanLac.ALLEE_RECUL)), Color("e9cfae"), PlanLac.ALLEE_DEMI * 2.0 * e, true)
	draw_polyline(PackedVector2Array([_vers(PlanLac.PORTAIL), _vers(PlanLac.sur_la_rive(deg_to_rad(-11.0), PlanLac.ALLEE_RECUL))]), Color("e9cfae"), 2.0 * e, true)
	# Pont, digue, ponton.
	draw_line(_vers(PlanLac.PONT_B + Vector2(2.6, 0)), _vers(PlanLac.PONT_A), Color("f3e2d2"), 2.4 * e, true)
	draw_line(_vers(PlanLac.PONT_A), _vers(Vector2(5.8, -3.9)), Color("cbb8a8"), 1.9 * e, true)
	var p := PackedVector2Array()
	for q in PlanLac.PONTON:
		p.append(_vers(q))
	draw_polyline(p, Color("a8744c"), 1.9 * e, true)
	# L'île et son papillon.
	_rond(Vector2.ZERO, PlanLac.ILE, Color("7c9150"))
	draw_arc(_vers(Vector2.ZERO), PlanLac.ILE_ALLEE * e, 0, TAU, 48, Color("e9cfae"), 1.6 * e, true)
	for s: float in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([_vers(Vector2(0, 0.3)), _vers(Vector2(5.4 * s, -3.2)), _vers(Vector2(6.0 * s, -0.6)), _vers(Vector2(3.4 * s, 0.6)), _vers(Vector2(3.6 * s, 3.4)), _vers(Vector2(1.2 * s, 2.4))]), Color("ff9d3c"))
	_rond(PlanLac.PISTE, PlanLac.PISTE_R, Color("f4e0dc"))
	draw_arc(_vers(PlanLac.PISTE), PlanLac.PISTE_R * 0.8 * e, 0, TAU, 40, Color("e2a94e"), 1.5, true)
	for v in PlanLac.PAVILLONS:
		_rond(Vector2(v.x, v.y), v.z, Color("f4e4d4"))
		_rond(Vector2(v.x, v.y), v.z * 0.72, Color("a05bd0"))
	for b in PlanLac.BARQUES:
		var d := Vector2(sin(deg_to_rad(b.z)), cos(deg_to_rad(b.z))) * 1.8
		draw_line(_vers(Vector2(b.x, b.y) - d), _vers(Vector2(b.x, b.y) + d), Color("e0a040"), 1.5 * e, true)
	for a in PlanLac.ARBRES:
		_rond(Vector2(a.x, a.y), 2.6 * a.z, Color("d68be8", 0.92) if a.w > 0.5 else Color("35502a", 0.92))
	for l in PlanLac.LOTUS:
		if l.w > 0.5:
			_rond(Vector2(l.x, l.y), 0.7, Color("ff9ccc"))
	for i in PlanLac.PECHE.size():                            # les pontons de pêche, et leur poisson
		var repere := PlanLac.peche(i)
		var bout := repere * Vector3(PlanLac.PECHE[i].y * 0.5, 0, PlanLac.PECHE_AVANCE)
		var pied := repere * Vector3(PlanLac.PECHE[i].y * 0.5, 0, -PlanLac.PECHE_ARRIERE)
		draw_line(_vers(Vector2(pied.x, pied.z)), _vers(Vector2(bout.x, bout.z)), Color("a8744c"), (PlanLac.PECHE_DEMI * 2.0 + PlanLac.PECHE[i].y) * e, true)
		var large := repere * Vector3(PlanLac.PECHE[i].y * 0.5, 0, PlanLac.PECHE_AVANCE + 3.0)
		DessinsPeche.tracer_poisson(self, _vers(Vector2(large.x, large.z)), 0.105 * e, Color("ffd36a"))


func _rive(plus: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 96:
		p.append(_vers(PlanLac.sur_la_rive(TAU * i / 96.0, plus)))
	return p


# --- L'Arcade LIFE -----------------------------------------------------------------------------------------------------------------------

func _dessiner_arcade() -> void:
	var e := _echelle()
	draw_rect(Rect2(Vector2.ZERO, size), Color("1c1230"))
	var salle := PackedVector2Array()
	for q in PlanArcade.contour():
		salle.append(_vers(q))
	draw_colored_polygon(salle, Color("3b2a5c"))
	# Le marbre de l'allée et de l'entrée, bordé de ses rubans de lumière.
	var allee := Rect2(_vers(Vector2(-PlanArcade.ALLEE, PlanArcade.FOND)), Vector2(PlanArcade.ALLEE * 2.0, PlanArcade.SEUIL - PlanArcade.FOND) * e)
	draw_rect(allee, Color("171022"))
	var entree := PackedVector2Array()
	for q: Vector2 in [Vector2(-PlanArcade.DEMI, PlanArcade.SEUIL), Vector2(PlanArcade.DEMI, PlanArcade.SEUIL)] + Array(PlanArcade.contour().slice(3, 7)):
		entree.append(_vers(q))
	draw_colored_polygon(entree, Color("171022"))
	for x: float in [-1.0, 1.0]:
		draw_polyline(PackedVector2Array([_vers(Vector2(x * PlanArcade.ALLEE, PlanArcade.FOND)), _vers(Vector2(x * PlanArcade.ALLEE, PlanArcade.SEUIL)), _vers(Vector2(x * PlanArcade.DEMI, PlanArcade.SEUIL))]), Color("ff6ab4") if x < 0.0 else Color("6ac8ff"), 2.0, true)
	draw_polyline(_ferme(salle.duplicate()), Color("e0a24e"), 2.5, true)
	draw_line(_vers(Vector2(PlanArcade.CLOISON.y, PlanArcade.CLOISON.x)), _vers(Vector2(PlanArcade.CLOISON.z, PlanArcade.CLOISON.x)), Color("e0a24e"), 2.5, true)
	draw_line(_vers(Vector2(-PlanArcade.RECORDS_PAS * 1.5, PlanArcade.FOND + 0.25)), _vers(Vector2(PlanArcade.RECORDS_PAS * 1.5, PlanArcade.FOND + 0.25)), Color("ffcf6a"), 0.4 * e)
	var comptoir := PackedVector2Array()
	for q in PlanArcade.courbe(PlanArcade.COMPTOIR, 24):
		comptoir.append(_vers(q))
	draw_polyline(comptoir, Color("ff9a3c"), 0.8 * e, true)
	for c in PlanArcade.PILIERS:
		_rond(c, 0.28, Color("e8cfae"))
	for i in PlanArcade.BORNES.size():
		var b := PlanArcade.BORNES[i]
		var c: Vector3 = JeuxArcade.fiche(b[0])["corps"]
		var t := PlanArcade.borne(i)
		var p := PackedVector2Array()
		for q: Vector2 in [Vector2(-c.x, c.y), Vector2(c.x, c.y), Vector2(c.x, c.z), Vector2(-c.x, c.z)]:
			var m := t * Vector3(q.x, 0, q.y)
			p.append(_vers(Vector2(m.x, m.z)))
		draw_colored_polygon(p, {JeuxArcade.Genre.ECRAN: Color("c070ff"), JeuxArcade.Genre.PINCE: Color("ff7ab8"), JeuxArcade.Genre.HOCKEY: Color("8fd4ff")}.get(JeuxArcade.genre(b[0]), Color("ffb84e")))
		draw_polyline(_ferme(p), Color("fff0d0"), 1.4, true)
	for l: Array in [[Vector2(-4.3, 12.2), "Pinces"], [Vector2(5.9, -0.9), "Flippers"], [Vector2(-5.9, 2.5), "Bornes"], [Vector2(6.4, -4.7), "Basket"], [Vector2(6.3, -8.7), "Rampe"], [Vector2(-8.3, 9.6), "Bowling"], [Vector2(-6.6, -2.9), "Fléchettes"], [Vector2(0.0, -11.1), "Danse"], [Vector2(0.0, -7.9), "Hockey"], [Vector2(6.9, 6.2), "Lots"]]:
		_ecrire(_vers(l[0]), l[1])


# --- Le Théâtre des Ailes -----------------------------------------------------------------------------------------------------------------

func _dessiner_theatre() -> void:
	var e := _echelle()
	draw_rect(Rect2(Vector2.ZERO, size), Color("2e3a26"))
	_rond(Vector2(-2.0, 1.5), 15.6, Color("52652f"))
	for b in PlanTheatre.BASSINS:
		var p := PackedVector2Array()
		for i in 36:
			p.append(_vers(Vector2(b.x + cos(TAU * i / 36.0) * b.z, b.y + sin(TAU * i / 36.0) * b.w)))
		draw_colored_polygon(p, Color("5a55ad"))
	var allee := PackedVector2Array()
	for a in PlanTheatre.ALLEE:
		allee.append(_vers(Vector2(a.x, a.y)))
	draw_polyline(allee, Color("d9b48e"), 2.9 * e, true)
	_rond(Vector2.ZERO, PlanTheatre.ROND, Color("d9b48e"))
	# Les gradins : un arc par rang, coupé par l'escalier.
	for k in PlanTheatre.RANGS:
		var r := PlanTheatre.rang_r(k) + 0.2
		for m in 2:
			var de: float = PlanTheatre.RANG_DEBUT[k] if m == 0 else PlanTheatre.ESCALIER - 4.0
			var a: float = PlanTheatre.ESCALIER + 4.0 if m == 0 else PlanTheatre.RANG_FIN
			var p := PackedVector2Array()
			for i in 25:
				p.append(_vers(PlanTheatre.polaire(lerpf(de, a, i / 24.0), r)))
			draw_polyline(p, Color("a56a8e"), 0.72 * e, true)
			draw_polyline(p, Color("ffc27a"), 1.2, true)
	# L'avant-scène, la scène, son rideau et ses ailes.
	var sur := func(x: float, z: float) -> Vector2:
		var q := PlanTheatre.en_scene(Vector3(x, 0, z))
		return _vers(Vector2(q.x, q.z))
	draw_circle(sur.call(PlanTheatre.AVANT.x, PlanTheatre.AVANT.y), PlanTheatre.AVANT_R * e, Color("efd3b4"), true, -1.0, true)
	draw_arc(sur.call(PlanTheatre.AVANT.x, PlanTheatre.AVANT.y), PlanTheatre.AVANT_R * 0.8 * e, 0, TAU, 40, Color("e2a94e"), 1.5, true)
	var plancher := PackedVector2Array([sur.call(-6.3, -3.4), sur.call(6.3, -3.4)])
	for i in 17:
		var x := lerpf(6.3, -6.3, i / 16.0)
		plancher.append(sur.call(x, PlanTheatre.bord_avant(x)))
	draw_colored_polygon(plancher, Color("c98f63"))
	draw_polyline(_ferme(plancher), Color("ffd58c"), 2.0, true)
	draw_line(sur.call(-5.1, -3.4), sur.call(5.1, -3.4), Color("8a2a78"), 0.6 * e, true)
	for c: float in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([sur.call(0.0, -3.6), sur.call(c * 5.6, -5.6), sur.call(c * 5.0, -4.2), sur.call(c * 2.4, -3.7)]), Color("ff9d3c"))
	for a in PlanTheatre.ARBRES:
		_rond(Vector2(a.x, a.y), 1.5 * a.z, Color("27391f", 0.94))
	for l in PlanTheatre.LANTERNES:
		_rond(Vector2(l.x, l.y), 0.32, Color("ffd98a"))
	for i in Instruments.TOUS.size():
		var q := Instruments.pose(i).origin
		_rond(Vector2(q.x, q.z), 0.42, Color("ffe9b0"))
	_ecrire(sur.call(0.0, 1.9), "La scène")
	_ecrire(_vers(PlanTheatre.polaire(-52.0, 9.4)), "Les gradins")


# --- Le Château LIFE ------------------------------------------------------------------------------------------------------------------------

func _dessiner_chateau() -> void:
	var e := _echelle()
	draw_rect(Rect2(Vector2.ZERO, size), Color("2c1b46"))
	var sols := {"hall": Color("a98aa0"), "trone": Color("b594a8"), "banquet": Color("8a4a34"), "biblio": Color("7c4232"), "chambre": Color("8a4a56"), "tresor": Color("93705a"), "jardin": Color("b98a72")}
	for nom: String in PlanChateau.PIECES:                 # les murs d'abord, puis les sols, puis les portes par-dessus
		draw_rect(_rectangle((PlanChateau.PIECES[nom] as Rect2).grow(1.0)), Color("ecdcd6") if nom != "jardin" else Color("4d6b50"))
	for nom: String in PlanChateau.PIECES:
		var r := _rectangle(PlanChateau.PIECES[nom])
		draw_rect(r, sols[nom])
		draw_rect(r, Color("e0a24e"), false, 2.0)
	for d in PlanChateau.PORTES:
		draw_rect(_rectangle(PlanChateau.passage(d, 0.12)), Color("c9a08e"))
	draw_rect(_rectangle(Rect2(-1.4, 17.8, 2.8, 1.4)), Color("c9a08e"))
	# L'estrade, le tapis rouge, les colonnes et le trône entre ses ailes.
	draw_rect(_rectangle(Rect2(-PlanChateau.ESTRADE_X, -26.0, PlanChateau.ESTRADE_X * 2.0, 26.0 + PlanChateau.MARCHES_Z)), Color("d9bfc4"))
	draw_rect(_rectangle(Rect2(-1.6, -23.0, 3.2, 41.6)), Color("e0a24e"))
	draw_rect(_rectangle(Rect2(-1.4, -22.9, 2.8, 41.5)), Color("a32330"))
	for z in PlanChateau.COLONNES_Z:
		for c: float in [-1.0, 1.0]:
			_rond(Vector2(c * PlanChateau.COLONNE_X, z), 0.55, Color("fff0e4"))
	var t := PlanChateau.TRONE
	for c: float in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([_vers(t + Vector2(0, 0.3)), _vers(t + Vector2(3.0 * c, -1.6)), _vers(t + Vector2(3.2 * c, -0.2)), _vers(t + Vector2(1.9 * c, 1.0))]), Color("a04fd8"))
	_rond(t, 0.8, Color("ffc24e"))
	# Le banquet, la bibliothèque, la chambre, le trésor.
	var b := PlanChateau.TABLE
	draw_rect(_rectangle(Rect2(b.x - b.z, b.y - b.w, b.z * 2.0, b.w * 2.0)), Color("f6e8dc"))
	for x in PlanChateau.CHAISES_X:
		for c: float in [-1.0, 1.0]:
			_rond(Vector2(b.x + x, b.y + c * 1.25), 0.3, Color("c22a5a"))
	for z: float in [5.35, 18.65]:
		draw_rect(_rectangle(Rect2(9.2, z - 0.25, 13.6, 0.5)), Color("e2a95e"))
	_rond(PlanChateau.GLOBE, 0.75, Color("5f8fc8"))
	b = PlanChateau.PUPITRE
	draw_rect(_rectangle(Rect2(b.x - b.z, b.y - b.w, b.z * 2.0, b.w * 2.0)), Color("d08a50"))
	b = PlanChateau.LIT
	draw_rect(_rectangle(Rect2(b.x - b.z, b.y - b.w, b.z * 2.0, b.w * 2.0)), Color("7a2a8e"))
	for q in PlanChateau.TAS:
		_rond(Vector2(q.x, q.y), q.z, Color("f2b93c"))
	_rond(PlanChateau.COURONNE, 0.8, Color("ffe08a"))
	# Le jardin d'hiver.
	for m in PlanChateau.MASSIFS:
		draw_rect(_rectangle(Rect2(m.x - m.z, m.y - m.w, m.z * 2.0, m.w * 2.0)), Color("58863f"))
	_rond(PlanChateau.FONTAINE, PlanChateau.FONTAINE_R, Color("9f9cf0"))
	for s in PlanChateau.BANCS_JARDIN:
		_rond(Vector2(s.x, s.y), 0.45, Color("f0dccb"))
	for nom: String in {"hall": 0, "banquet": 0, "biblio": 0, "chambre": 0, "tresor": 0, "jardin": 0}:
		_ecrire(_vers((PlanChateau.PIECES[nom] as Rect2).get_center() + Vector2(0, 4.6 if nom in ["banquet", "biblio", "chambre", "tresor"] else (3.6 if nom == "hall" else 6.4))), {"hall": "Grand hall", "banquet": "Banquet", "biblio": "Bibliothèque", "chambre": "Chambre royale", "tresor": "Trésor", "jardin": "Jardin d'hiver"}[nom])
	_ecrire(_vers(Vector2(0, -9.0)), "Salle du trône")


# --- La Forêt de Vipéria et Psykoria ------------------------------------------------------------------------------------------------------

## Les chemins d'un lieu fait de bandes : le bord, puis le sol.
func _dessiner_bandes(bandes: Array[Dictionary], bord: Color, terre: Color) -> void:
	for passe in 2:
		for b in bandes:
			var p := PackedVector2Array()
			for q: Vector3 in b["points"]:
				p.append(_vers(Vector2(q.x, q.z)))
			var l := (float(b["demi"]) * 2.0 + (0.35 if passe == 0 else 0.0)) * _echelle()
			var c := bord if passe == 0 else terre
			if p.size() > 1:
				draw_polyline(p, c, l, true)
			for q in p:
				draw_circle(q, l * 0.5, c, true, -1.0, true)


## Les bords d'une pièce d'eau, cherchés depuis son milieu ; `distance` : négative dans l'eau.
func _nappe_d_eau(centre: Vector2, distance: Callable, couleur: Color) -> void:
	var p := PackedVector2Array()
	for i in 48:
		var d := Vector2(sin(TAU * i / 48.0), cos(TAU * i / 48.0))
		var r := 0.0
		while r < 14.0 and float(distance.call(centre + d * (r + 0.4))) < 0.0:
			r += 0.4
		p.append(_vers(centre + d * r))
	draw_colored_polygon(p, couleur)


func _dessiner_viperia() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("171029"))
	for i in 150:                                          # la forêt, en houppiers
		var a := i * 2.39996
		var q := Vector2(-2.0, 0.5) + Vector2(sin(a), cos(a)) * 1.72 * sqrt(i)
		_rond(q, 1.25, Color("241a3c") if i % 3 else Color("2c2046"))
	_nappe_d_eau(Vector2(5.4, -2.0), PlanViperia.mare, Color("4a3f96"))
	_nappe_d_eau(Vector2(5.4, -10.6), PlanViperia.bassin, Color("5a4fae"))
	_dessiner_bandes((lieu as LieuEnBandes)._bandes, Color("7a6590"), Color("4b3b5e"))
	for c: Array in PlanViperia.CASCADES:
		_rond(Vector2(c[0], c[1]), 0.5 * float(c[4]), Color("b9b4ff"))
	for q in PlanViperia.PILIERS:
		_rond(Vector2(q.x, q.y), 0.45, Color("cbb7a2"))
	_rond(PlanViperia.ARBRE, 1.1, Color("6a4c3a"))
	_rond(PlanViperia.ARBRE, 2.6, Color("8a50c4", 0.55))
	for c in PlanViperia.CHAMPIGNONS:
		if c.w > 0.25:
			_rond(Vector2(c.x, c.y), 0.32, Color("5fe4f0"))
	for l: Array in PlanViperia.LANTERNES:
		_rond(Vector2((l[0] as Vector3).x, (l[0] as Vector3).z), 0.26, Color("ffc46a"))
	for b in PlanViperia.BANCS:
		_rond(Vector2(b.x, b.y), 0.4, Color("d8c6b4"))
	_rond(Vector2.ZERO, PlanViperia.ESTRADE_R, Color("8c7a98"))
	_rond(Vector2.ZERO, 0.78, Color("1a1226"))
	_rond(Vector2.ZERO, 0.58, Color("d86bff"))
	_ecrire(_vers(Vector2(0, 1.7)) + Vector2(0, 12), "Le chaudron")
	_ecrire(_vers(Vector2(7.6, -13.6)), "Les cascades")


func _dessiner_psykoria() -> void:
	var e := _echelle()
	draw_rect(Rect2(Vector2.ZERO, size), Color("1a0f30"))
	for i in 130:
		var a := i * 2.39996
		_rond(Vector2(sin(a), cos(a)) * 1.75 * sqrt(i), 1.25, Color("261844") if i % 3 else Color("2e1c50"))
	_dessiner_bandes((lieu as LieuEnBandes)._bandes, Color("8a5fa8"), Color("4d3768"))
	_nappe_d_eau(PlanPsykoria.ETANG, PlanPsykoria.etang, Color("4f7ad8"))
	for g: Array in PlanPsykoria.GEANTS:
		_rond(Vector2(g[0], g[1]), float(g[3]) * 0.42, Color("35c9d8", 0.8) if g[4] == 0 else Color("e8569e", 0.8))
	# La spirale.
	_rond(Vector2.ZERO, PlanPsykoria.SPIRALE_R, Color("6d4a8c"))
	for k in 5:
		var p := PackedVector2Array()
		for i in 30:
			var r := lerpf(0.25, PlanPsykoria.SPIRALE_R * 0.9, i / 29.0)
			var a := TAU * k / 5.0 + 2.6 * i / 29.0
			p.append(_vers(Vector2(sin(a), cos(a)) * r))
		draw_polyline(p, Color.from_hsv(fmod(0.72 + 0.12 * k, 1.0), 0.55, 1.0), 0.28 * e, true)
	for m in PlanPsykoria.MAISONS:
		var t: float = m["t"]
		_rond(m["ou"], 2.35 * t, (m["lueur"] as Color).darkened(0.42))
		_rond(m["ou"], 1.5 * t, (m["lueur"] as Color).darkened(0.10))
		_rond(m["ou"], 0.5 * t, Color("fff0fa"))
	var comptoir := PackedVector2Array()
	for c: Vector2 in [Vector2(-1.6, -1.5), Vector2(1.6, -1.5), Vector2(1.6, 0.4), Vector2(-1.6, 0.4)]:
		comptoir.append(_vers(PlanPsykoria._de_la_cantine(c)))
	draw_colored_polygon(comptoir, Color("d8405a"))
	draw_polyline(_ferme(comptoir), Color("ffd9a8"), 2.0, true)
	_rond(PlanPsykoria.ARBRES_ENLACES + Vector2(-0.8, 0), 1.7, Color("f07ac8", 0.9))
	_rond(PlanPsykoria.ARBRES_ENLACES + Vector2(0.8, 0), 1.7, Color("5fdcf0", 0.9))
	for b in PlanPsykoria.BANCS:
		_rond(Vector2(b.x, b.y), 0.4, Color("d8c6b4"))
	_ecrire(_vers(PlanPsykoria.CANTINE) + Vector2(0, 24), "Chez Ajjumma")
	_ecrire(_vers(PlanPsykoria.ARBRES_ENLACES) + Vector2(0, -20), "Ajju & Nia")


## Un rectangle du plan, sur la carte.
func _rectangle(r: Rect2) -> Rect2:
	return Rect2(_vers(r.position), r.size * _echelle())


func _ecrire(p: Vector2, texte: String, couleur := Color("ffe6bd")) -> void:
	var l := Cadre.police().get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	p.x = clampf(p.x - l * 0.5, 4.0, size.x - l - 4.0)
	draw_string_outline(Cadre.police(), p, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color("1a0c26", 0.9))
	draw_string(Cadre.police(), p, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, couleur)


# --- Ce qui bouge ------------------------------------------------------------------------------------------------------------------------

func _dessiner_passages() -> void:
	for ou: String in lieu.passages:
		var z: Vector4 = lieu.passages[ou]
		var q := _vers(Vector2(z.x, z.z))
		draw_circle(q, 11, Color("2a1236", 0.85), true, -1.0, true)
		for s: float in [-1.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([q, q + Vector2(6.5 * s, -6.5), q + Vector2(7.5 * s, 0), q + Vector2(4.5 * s, 5.5)]), Color("ffb0ee"))
		var nom: String = "?" if Lieu.LIEUX[ou].get("cache", "") == lieu.id else Lieu.LIEUX[ou]["nom"]      # un lieu caché ne dit pas son nom
		var en_bas := q.y >= size.y - 34.0
		var ecart := Vector2(0, -15 if en_bas else 25)
		if (lieu.id == "place" and ou in ["arcade", "viperia"]) or (lieu.id == "arcade" and en_bas):      # d'autres portes sont tout près : le nom se met à côté
			ecart = Vector2(16.0 + Cadre.police().get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x * 0.5, 5)
		_ecrire(q + ecart, nom, Color("ffd3f5"))


func _dessiner_gens() -> void:
	if is_instance_valid(envol):
		for p in envol.presents():
			var q := _vers(Vector2(p.x, p.z))
			for s: float in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([q, q + Vector2(6.0 * s, -6), q + Vector2(7.0 * s, 0), q + Vector2(4.0 * s, 5)]), Color("ffd24a"))
	if is_instance_valid(foule):
		for h in foule.habitants:
			var q := _vers(Vector2(h.position.x, h.position.z))
			draw_circle(q, 3.6, Color("2a1236"), true, -1.0, true)
			draw_circle(q, 2.5, Color("fbe7f6"), true, -1.0, true)
	for id: int in autres:
		var j: JoueurDistant = autres[id]
		if j.visible:
			var q := _vers(Vector2(j.position.x, j.position.z))
			draw_circle(q, 7.0, Color("2a1236"), true, -1.0, true)
			draw_circle(q, 5.2, Color("7fe0c0"), true, -1.0, true)
			draw_string(Cadre.police(), q + Vector2(9, 5), j.pseudo, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("d8fff0"))
	if joueur and joueur.perso:
		var q := _vers(Vector2(joueur.position.x, joueur.position.z))
		var d := Vector2(sin(joueur.perso.rotation.y), cos(joueur.perso.rotation.y))
		var o := d.orthogonal()
		draw_circle(q, 13, Color("2a1236", 0.8), true, -1.0, true)
		draw_colored_polygon(PackedVector2Array([q + d * 12, q - d * 7 + o * 8, q - d * 3, q - d * 7 - o * 8]), Color("ffb52e"))


func _rond(p: Vector2, r: float, couleur: Color) -> void:
	draw_circle(_vers(p), r * _echelle(), couleur, true, -1.0, true)


func _ferme(p: PackedVector2Array) -> PackedVector2Array:
	p.append(p[0])
	return p
