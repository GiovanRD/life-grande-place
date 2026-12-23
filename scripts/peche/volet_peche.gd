class_name VoletPeche
extends Control
## Un volet de l'écran de pêche, à droite : les cannes, les appâts, le comptoir de Barnabé (vendre), le carnet des prises et le
## concours, ou les règles. `refaire` le redessine après chaque achat.

const ONGLETS := {"cannes": "Cannes", "appats": "Appâts", "comptoir": "Vendre", "carnet": "Mes prises", "concours": "Concours"}
const TITRES := {"cannes": "Le comptoir de Barnabé", "appats": "Le comptoir de Barnabé", "comptoir": "Le comptoir de Barnabé", "carnet": "Le carnet de pêche", "concours": "Le carnet de pêche", "regles": "Pêcher au lac"}

var nom := ""
var ecran: EcranPeche

var _cadre: Cadre
var _choisi := 0                           # le poisson regardé dans le carnet
var _defile := 0                           # où l'on en est de la liste des cannes


static func creer(e: EcranPeche, nom_: String) -> VoletPeche:
	var v := VoletPeche.new()
	v.ecran = e
	v.nom = nom_
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


func _ready() -> void:
	refaire()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.18)


func refaire() -> void:
	if is_instance_valid(_cadre):
		var l := _cadre.find_child("Liste", true, false) as ScrollContainer
		if l:
			_defile = l.scroll_vertical
		_cadre.queue_free()
	_cadre = Cadre.creer(EcranDuJoueur.PANNEAU, 26.0)
	_cadre.mouse_filter = Control.MOUSE_FILTER_STOP
	_cadre.teinter(Color(0.23, 0.09, 0.28, 0.97), Color(0.09, 0.035, 0.13, 0.98))
	add_child(_cadre)
	ecran._mot(_cadre, Rect2(30, 12, 500, 42), TITRES[nom], 26, Cadre.DORE)
	var x := ecran._gros(_cadre, Rect2(566, 12, 46, 44), "×", ecran.fermer_volet, 28)
	x.name = "Fermer"
	var famille := ["cannes", "appats", "comptoir"] if nom in ["cannes", "appats", "comptoir"] else (["carnet", "concours"] if nom != "regles" else [])
	for i in famille.size():
		var b := ecran._gros(_cadre, Rect2(24 + 150 * i, 62, 142, 42), ONGLETS[famille[i]], _aller.bind(famille[i]), 18)
		b.name = "Onglet_" + famille[i]
		if famille[i] == nom:
			ecran._dorer(b)
	match nom:
		"cannes": _cannes()
		"appats": _appats()
		"comptoir": _vendre()
		"carnet": _prises()
		"concours": _concours()
		"regles": _regles()


func _aller(ou: String) -> void:
	nom = ou
	refaire()


func _fond(y: float, haut: float, parent: Control = null, large := 588.0) -> void:
	var f := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(1, 0.85, 0.95, 0.06)
	s.set_corner_radius_all(12)
	f.add_theme_stylebox_override("panel", s)
	f.position = Vector2(20 if parent == null else 0, y)
	f.size = Vector2(large, haut)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(parent if parent else _cadre).add_child(f)


# --- Le comptoir --------------------------------------------------------------------------------------------------------------------------

func _cannes() -> void:
	var q := CarnetDePeche.qualites()
	ecran._mot(_cadre, Rect2(30, 110, 570, 28), "Vous : puissance %d  ·  adresse %d  ·  maîtrise %d" % [q[0], q[1], q[2]], 18)
	var d := ScrollContainer.new()
	d.name = "Liste"
	d.position = Vector2(20, 142)
	d.size = Vector2(592, 396)
	d.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_cadre.add_child(d)
	var tout := Control.new()
	tout.mouse_filter = Control.MOUSE_FILTER_PASS
	tout.custom_minimum_size = Vector2(576, Cannes.CANNES.size() * 74)
	d.add_child(tout)
	for i in Cannes.CANNES.size():
		var c := Cannes.CANNES[i]
		var y := 74.0 * i
		_fond(y, 68, tout, 576.0)
		tout.add_child(DessinsPeche.creer("canne", i, Vector2(34, y + 34), 1.0))
		ecran._mot(tout, Rect2(66, y + 4, 300, 32), c["nom"], 19, Cadre.DORE if i == CarnetDePeche.canne else Cadre.CREME)
		var dit: String = "+%d puissance  +%d adresse  +%d maîtrise" % c["qualites"] if i > 0 else "celle de Barnabé"
		ecran._mot(tout, Rect2(66, y + 34, 310, 28), dit, 15, Color("d9b8a0"))
		var manque := CarnetDePeche.manque_pour(i, ecran.chef.pieces)
		var b: Button
		if i == CarnetDePeche.canne:
			b = ecran._gros(tout, Rect2(384, y + 10, 184, 48), "En main", func() -> void: pass, 18)
			b.disabled = true
		elif CarnetDePeche.a_la_canne(i):
			b = ecran._gros(tout, Rect2(384, y + 10, 184, 48), "Prendre en main", ecran.au.changer_canne.bind(i), 18)
		elif manque.begins_with("Niveau"):
			b = ecran._gros(tout, Rect2(384, y + 10, 184, 48), manque, func() -> void: pass, 18)
			b.disabled = true
		else:
			b = ecran._gros(tout, Rect2(384, y + 6, 184, 56), "", ecran.au.prendre_canne.bind(i), 17)
			b.disabled = manque != ""
			var ton := Cadre.CREME if manque == "" else Color(1, 0.94, 0.87, 0.5)
			var p: Array = c["poissons"]
			var prix: int = c["pieces"]
			@warning_ignore("integer_division")
			ecran._mot(b, Rect2(0, 2 if p != [0, 0, 0] else 13, 184, 28), ("%d %03d pièces" % [prix / 1000, prix % 1000]) if prix >= 1000 else "%d pièces" % prix, 17, ton, true)
			if p != [0, 0, 0]:
				ecran._mot(b, Rect2(0, 27, 184, 24), _en_poissons(p), 14, ton, true)
			if manque == "":
				ecran._dorer(b)
		b.name = "Canne_%d" % i
		b.mouse_filter = Control.MOUSE_FILTER_PASS
	d.set_deferred("scroll_vertical", _defile)
	ecran._mot(_cadre, Rect2(20, 544, 588, 28), _panier(), 16, Color("d9b8a0"), true)


static func _en_poissons(p: Array) -> String:
	var l: Array[String] = []
	for r in 3:
		if int(p[r]) > 0:
			l.append("%d %s%s" % [p[r], Poissons.RANGS[r], "s" if int(p[r]) > 1 else ""])
	return ", ".join(l)


static func _panier() -> String:
	var p := CarnetDePeche.panier
	return "Votre panier : %s" % (_en_poissons(p) if p != [0, 0, 0] else "vide pour l'instant")


func _appats() -> void:
	for s in 3:
		var y := 114.0 + 142.0 * s
		var a := Cannes.APPATS[s]
		_fond(y, 134)
		_cadre.add_child(DessinsPeche.creer("appat", s, Vector2(54, y + 34), 1.1))
		ecran._mot(_cadre, Rect2(88, y + 6, 290, 30), a["nom"], 21, Cadre.DORE)
		ecran._mot(_cadre, Rect2(88, y + 34, 300, 26), a["dit"], 16, Color("d9b8a0"))
		for q in 3:
			var i := s + 3 * q
			var b := ecran._gros(_cadre, Rect2(30 + 116 * q, y + 72, 110, 50), "", ecran.au.choisir_appat.bind(i), 16)
			b.name = "Appat_%d" % i
			b.disabled = CarnetDePeche.appats[i] == 0
			ecran._mot(b, Rect2(0, 2, 110, 24), ["ordinaire", "de choix", "royal"][q], 15, Cadre.CREME if not b.disabled else Color(1, 0.94, 0.87, 0.4), true)
			ecran._mot(b, Rect2(0, 23, 110, 26), str(CarnetDePeche.appats[i]), 19, Cadre.DORE if not b.disabled else Color(1, 0.94, 0.87, 0.4), true)
			if i == CarnetDePeche.appat and not b.disabled:
				ecran._dorer(b)
		var prix := Cannes.PRIX_APPAT * Cannes.PAR
		var achat := ecran._gros(_cadre, Rect2(396, y + 12, 200, 50), "%d pour %d pièces" % [Cannes.PAR, prix], ecran.au.acheter_appats.bind(s), 17)
		achat.name = "Acheter_%d" % s
		achat.disabled = ecran.chef.pieces < prix
		var troc := ecran._gros(_cadre, Rect2(396, y + 72, 200, 50), "", ecran.au.troquer_appats.bind(s), 15)
		troc.name = "Troquer_%d" % s
		troc.disabled = range(3).any(func(r: int) -> bool: return CarnetDePeche.panier[r] < Cannes.TROC_APPAT[r])
		var ton := Cadre.CREME if not troc.disabled else Color(1, 0.94, 0.87, 0.4)
		ecran._mot(troc, Rect2(0, 2, 200, 24), "%d de choix contre" % Cannes.PAR_TROC, 15, ton, true)
		ecran._mot(troc, Rect2(0, 23, 200, 24), _en_poissons(Cannes.TROC_APPAT), 15, ton, true)
	ecran._mot(_cadre, Rect2(20, 544, 588, 28), _panier(), 16, Color("d9b8a0"), true)


func _vendre() -> void:
	for r in 3:
		var y := 120.0 + 104.0 * r
		var n := CarnetDePeche.panier[r]
		_fond(y, 94)
		_cadre.add_child(DessinsPeche.creer("poisson", 0, Vector2(70, y + 47), [0.9, 1.25, 1.65][r]))
		ecran._mot(_cadre, Rect2(130, y + 14, 220, 34), ["Petits poissons", "Poissons moyens", "Grands poissons"][r], 21, Cadre.DORE)
		ecran._mot(_cadre, Rect2(130, y + 48, 220, 30), "%d dans le panier" % n, 17)
		for k in 2:
			var combien: int = [1, n][k]
			var b := ecran._gros(_cadre, Rect2(352 + 128 * k, y + 20, 120, 54), "", ecran.au.vendre.bind(r, combien), 16)
			b.name = "Vendre_%d_%d" % [r, k]
			b.disabled = n == 0
			var ton := Cadre.CREME if n > 0 else Color(1, 0.94, 0.87, 0.4)
			ecran._mot(b, Rect2(0, 3, 120, 24), "Un seul" if k == 0 else "Tous", 16, ton, true)
			ecran._mot(b, Rect2(0, 26, 120, 24), "+ %d" % (Cannes.VENTE[r] * maxi(combien, 1)), 18, Color("ffe27a") if n > 0 else ton, true)
	var l := ecran._mot(_cadre, Rect2(34, 440, 560, 120), "Gardez-en quelques-uns : Barnabé échange aussi ses cannes et ses appâts de choix contre du poisson. Vos records et votre carnet, eux, restent toujours.", 18)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size = Vector2(560, 120)
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP


# --- Le carnet -----------------------------------------------------------------------------------------------------------------------------

## Une ligne par ponton, ses six poissons, et un trésor au bout.
func _prises() -> void:
	for i in Poissons.TOUS.size():
		@warning_ignore("integer_division")
		var ligne := i / 6 if i < Poissons.VRAIS else i - Poissons.VRAIS
		var colonne := i % 6 if i < Poissons.VRAIS else 6
		var connu := CarnetDePeche.prises.has(i)
		var b := ecran._gros(_cadre, Rect2(20 + 85 * colonne, 112 + 80 * ligne, 80, 74), "", _regarder.bind(i))
		b.name = "Prise_%d" % i
		if i == _choisi:
			ecran._dorer(b)
		var im := TextureRect.new()
		im.texture = ModelePoisson.portrait(i)
		im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		im.position = Vector2(4, 8)
		im.size = Vector2(72, 58)
		im.modulate = Color.WHITE if connu else Color(0.05, 0.02, 0.08, 0.75)
		im.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(im)
	var f := Poissons.TOUS[_choisi]
	var vu := CarnetDePeche.prises.has(_choisi)
	_fond(438, 128)
	var ou: String = Poissons.COINS[f["coin"]]["nom"] + " (niv. %d)" % Poissons.COINS[f["coin"]]["niveau"] if _choisi < Poissons.VRAIS else "Au fond de l'eau, un peu partout"
	ecran._mot(_cadre, Rect2(36, 444, 560, 36), f["nom"] if vu else "???", 23, Cadre.DORE)
	ecran._mot(_cadre, Rect2(36, 478, 560, 28), ou + "   ·   " + "!".repeat(Poissons.marques(_choisi)), 17, Color("d9b8a0"))
	var dit := "Pas encore pêché."
	if vu:
		var p: Array = CarnetDePeche.prises[_choisi]
		dit = "Pêché %d fois" % p[0]
		if _choisi < Poissons.VRAIS:
			dit += "   ·   record : %s   ·   score %d" % [Poissons.mesures(_choisi, p[1]), Poissons.score(_choisi, p[1])]
	ecran._mot(_cadre, Rect2(36, 506, 560, 28), dit, 17)
	ecran._mot(_cadre, Rect2(36, 534, 560, 26), "%d espèces sur %d   ·   meilleur score : %d" % [CarnetDePeche.especes_connues(), Poissons.VRAIS, CarnetDePeche.meilleur_score()], 16, EcranPeche.VERT_CLAIR)


func _regarder(i: int) -> void:
	_choisi = i
	refaire()


## La plus belle prise de chacun, dans le salon.
func _concours() -> void:
	var l := ecran.chef.rivage.concours
	if l.is_empty():
		var t := ecran._mot(_cadre, Rect2(40, 200, 548, 160), "Personne n'a encore pêché dans ce salon. Lancez votre ligne !" if ecran.chef.reseau.en_salon() else "Le concours se joue à plusieurs : ouvrez un salon avec le bouton aux deux silhouettes, et comparez vos plus belles prises.", 21, Cadre.CREME, true)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.size = Vector2(548, 160)
		return
	for i in l.size():
		var y := 114.0 + 56.0 * i
		_fond(y, 50)
		ecran._mot(_cadre, Rect2(32, y + 6, 40, 38), str(i + 1), 24, Color("ffe27a") if i == 0 else Cadre.CREME, true)
		var im := TextureRect.new()
		im.texture = ModelePoisson.portrait(l[i][1])
		im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		im.position = Vector2(78, y + 3)
		im.size = Vector2(70, 44)
		im.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cadre.add_child(im)
		ecran._mot(_cadre, Rect2(158, y + 1, 330, 28), l[i][0], 19, Cadre.DORE)
		ecran._mot(_cadre, Rect2(158, y + 24, 350, 24), "%s, %s" % [Poissons.TOUS[l[i][1]]["nom"], Poissons.mesures(l[i][1], l[i][2])], 15, Color("d9b8a0"))
		var s := ecran._mot(_cadre, Rect2(500, y + 6, 96, 38), str(Poissons.score(l[i][1], l[i][2])), 22)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _regles() -> void:
	var t := Cadre.texte(EcranPeche.REGLES, 18)
	t.name = "Regles"
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.position = Vector2(30, 62)
	t.size = Vector2(568, 440)
	t.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_cadre.add_child(t)
	ecran._dorer(ecran._gros(_cadre, Rect2(194, 520, 240, 50), "J'ai compris", ecran.fermer_volet, 20))
