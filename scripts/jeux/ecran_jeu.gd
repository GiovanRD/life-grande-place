class_name EcranJeu
extends Control
## L'écran d'une table de jeu : à gauche, où en est la partie et qui joue ; à droite, le panneau où l'on mise, où l'on lit
## ses cartes et où l'on décide. Il montre l'état donné par Croupier et transmet les choix du joueur ; il ne calcule
## aucun gain. Les positions sont celles du visuel (1536 x 768), accrochées aux bords de l'écran comme Interface.

const NOMS := {"blackjack": "Blackjack", "roulette": "Roulette", "baccara": "Baccara", "des": "Les trois dés", "poker": "Poker Texas", "roue": "Roue de la fortune", "machine": "Machine à sous"}
const PANNEAU := Rect2(884, 96, 628, 584)
const REGLES := {
	"blackjack": "Approchez-vous de 21 sans dépasser, et faites mieux que la banque.\n\nLes figures valent 10, l'as vaut 1 ou 11. Tirez une carte, restez, doublez votre mise pour une seule carte de plus, ou partagez deux cartes de même valeur.\n\nLa banque tire jusqu'à 17. Un gain paie une fois la mise, un blackjack (as et dix servis d'entrée) une fois et demie. À égalité, vous reprenez votre mise.",
	"roulette": "Posez vos jetons sur les numéros ou autour, puis lancez : la bille choisit un numéro de 0 à 36.\n\nUn numéro rend 36 fois la mise. Une douzaine ou une colonne, 3 fois. Rouge, noir, pair, impair, 1 à 18 et 19 à 36, 2 fois.\n\nQuand le 0 sort, seul le 0 gagne.",
	"baccara": "Deux mains s'affrontent : le Joueur et la Banque. Misez sur celle qui sera la plus proche de 9.\n\nLes dix et les figures valent 0, l'as vaut 1, et seul compte le chiffre des unités : 7 et 8 font 5. Une troisième carte se tire toute seule, selon la règle.\n\nLe Joueur rend 2 fois la mise, la Banque un peu moins, l'Égalité 9 fois, une paire 12 fois.",
	"des": "Trois dés roulent. Misez sur leur total, sur une face, sur petit (4 à 10) ou grand (11 à 17), sur pair ou impair.\n\nLe gain de chaque total est écrit sur le tapis. Une face rend 2, 3 ou 4 fois la mise selon le nombre de dés qui la montrent.\n\nTrois dés identiques : le triple rend 31 fois la mise, mais petit, grand, pair et impair perdent.",
	"poker": "Vous recevez deux cartes, et cinq autres se découvrent pour tous. La meilleure main de cinq cartes emporte le pot.\n\nÀ votre tour : suivez la mise, relancez, ou couchez-vous. Du plus faible au plus fort : paire, deux paires, brelan, suite, couleur, full, carré, quinte flush.\n\nVous jouez avec votre cave : le reste de vos pièces ne risque rien. Des habitants complètent la table.",
	"roue": "Choisissez un ou plusieurs symboles, puis lancez la roue : elle s'arrête sur l'un de ses vingt-quatre secteurs.\n\nPlus un symbole est rare, plus il rapporte : de 2 fois la mise pour la rose à 24 fois pour le papillon.",
	"machine": "Choisissez votre mise et lancez les trois rouleaux. Seule la ligne du milieu compte.\n\nTrois symboles identiques paient ce qu'indique le tableau. Le papillon remplace n'importe quel symbole ; deux papillons paient 12 fois la mise, et un papillon seul la rend.",
}

var au: AuCasino
var jeu := ""
var etat := {}

var _gauche: Control
var _milieu: Control
var _cadre: Cadre                          # le panneau de droite
var _corps: Control                        # ce qu'il contient, refait quand la situation change
var _barre: Control                        # le temps qui reste
var _gens: Control                         # qui est à la table
var _situation := ""
var _statut: Label
var _titre: Label
var _tapis: TapisEcran
var _cartes: Control
var _jetons: Control
var _bouton := {}                          # nom -> Button
var _curseur: HSlider
var _valeur := 50                          # le jeton choisi
var _dernieres := {}                       # les mises du tour d'avant, pour « Refaire »
var _a_moi := {}
var _aide: Cadre
var _manche := -1
var _debut := 0.0
var _resultat := ""                        # machine à sous : dernier lancer
var _symboles: Array = []
var _attend := 0.0                         # un choix est parti : on évite de cliquer deux fois


static func creer(a: AuCasino, quel: String) -> EcranJeu:
	var e := EcranJeu.new()
	e.au = a
	e.jeu = quel
	return e


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_gauche = _coin(Vector2.ZERO)
	var plaque := Cadre.creer(Rect2(24, 18, 372, 98), 26.0)
	_gauche.add_child(plaque)
	_titre = _mot(plaque, Rect2(22, 8, 330, 38), NOMS[jeu], 26, Cadre.DORE)
	_statut = _mot(plaque, Rect2(22, 44, 330, 30), "", 18)
	_barre = Control.new()
	_barre.position = Vector2(22, 80)
	_barre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barre.draw.connect(_dessiner_barre.bind(_barre))
	plaque.add_child(_barre)
	_gros(_gauche, Rect2(24, 126, 218, 46), "Quitter la table" if jeu != "machine" else "Quitter la machine", func() -> void: au.quitter(), 18)
	_gros(_gauche, Rect2(252, 126, 112, 46), "Règles", _montrer_aide, 18)
	_milieu = _coin(Vector2(0.5, 0))
	_milieu.draw.connect(_dessiner_passe)
	var bas := _coin(Vector2(0, 1))
	_gens = Control.new()
	_gens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gens.draw.connect(_dessiner_joueurs.bind(_gens))
	bas.add_child(_gens)
	var droite := _coin(Vector2(1, 0.5))
	_cadre = Cadre.creer(PANNEAU, 26.0)
	_cadre.mouse_filter = Control.MOUSE_FILTER_STOP
	_cadre.teinter(Color(0.22, 0.09, 0.26, 0.93), Color(0.09, 0.035, 0.13, 0.96))
	droite.add_child(_cadre)
	_cadre.modulate.a = 0.0
	_cadre.create_tween().tween_property(_cadre, "modulate:a", 1.0, 0.35)
	if jeu == "machine":
		au.machines.fini.connect(_machine_finie)
	montrer(au.jeu.croupier.etats.get(jeu, {}))


func _coin(ancre: Vector2) -> Control:
	var c := Control.new()
	c.anchor_left = ancre.x
	c.anchor_right = ancre.x
	c.anchor_top = ancre.y
	c.anchor_bottom = ancre.y
	c.offset_left = -Interface.LARGE * ancre.x
	c.offset_right = c.offset_left
	c.offset_top = -Interface.HAUT * ancre.y
	c.offset_bottom = c.offset_top
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


func _mot(parent: Control, r: Rect2, t: String, taille: int, couleur := Cadre.CREME, centre := false) -> Label:
	var l := Cadre.texte(t, taille, couleur, centre)
	l.position = r.position
	l.size = r.size
	l.clip_text = true
	parent.add_child(l)
	return l


func _gros(parent: Control, r: Rect2, t: String, action: Callable, taille := 20) -> Button:
	var b := au.jeu.interface.bouton(parent, r, t, action, taille)
	(b.get_theme_stylebox("normal") as StyleBoxFlat).bg_color = Color(0.24, 0.10, 0.28, 0.92)
	(b.get_theme_stylebox("hover") as StyleBoxFlat).bg_color = Color(0.40, 0.18, 0.42, 0.95)
	b.add_theme_color_override("font_disabled_color", Color(1, 0.94, 0.87, 0.35))
	var eteint := (b.get_theme_stylebox("normal") as StyleBoxFlat).duplicate() as StyleBoxFlat
	eteint.bg_color.a = 0.45
	eteint.border_color.a = 0.2
	b.add_theme_stylebox_override("disabled", eteint)
	return b


## Le bouton le plus important du moment, tout en or.
func _dorer(b: Button) -> void:
	(b.get_theme_stylebox("normal") as StyleBoxFlat).bg_color = Color("a8601c")
	(b.get_theme_stylebox("hover") as StyleBoxFlat).bg_color = Color("c87a26")
	(b.get_theme_stylebox("pressed") as StyleBoxFlat).bg_color = Color("8a4c14")


# --- Où en est la partie --------------------------------------------------------------------------------------------------------------

func _moi() -> int:
	return au.jeu.reseau.moi()


func _heure() -> float:
	return au.jeu.reseau.heure()


func _ma_place() -> Dictionary:
	var i := au.jeu.croupier.ma_place(jeu)
	return etat["places"][i] if i >= 0 else {}


func montrer(e: Dictionary) -> void:
	etat = e
	_attend = 0.0
	if not e.is_empty() and int(e["manche"]) != _manche:
		_debut = _heure() if _manche >= 0 else -99.0
		_manche = e["manche"]
	var p := _ma_place()
	if not p.is_empty() and jeu != "poker":                 # ce qu'on a misé, pour pouvoir le refaire
		if e["phase"] == Partie.MISES:
			_a_moi = (p["mises"] as Dictionary).duplicate()
		elif not _a_moi.is_empty():
			_dernieres = _a_moi
	var s := _quelle_situation(p)
	if s != _situation:
		_situation = s
		_refaire()
	_rafraichir()


## Ce que le panneau doit proposer : il n'est refait que si cela change.
func _quelle_situation(p: Dictionary) -> String:
	match jeu:
		"machine": return "machine"
		"poker": return "cave" if p.is_empty() else "poker"
		"blackjack": return "miser" if etat.is_empty() or etat["phase"] == Partie.MISES or p.is_empty() or (p["mains"] as Array).is_empty() else "cartes"
	return "tapis"


func _refaire() -> void:
	if is_instance_valid(_corps):
		_corps.queue_free()
	_corps = Control.new()
	_corps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cadre.add_child(_corps)
	_bouton.clear()
	_tapis = null
	_cartes = null
	_jetons = null
	_curseur = null
	match _situation:
		"tapis": _faire_tapis()
		"miser", "cartes": _faire_blackjack()
		"cave": _faire_cave()
		"poker": _faire_poker()
		"machine": _faire_machine()


func _toile(dessin: Callable) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(dessin.bind(c))
	_corps.add_child(c)
	return c


func _rafraichir() -> void:
	_statut.text = _dire_statut()
	var p := _ma_place()
	var mises: bool = not etat.is_empty() and etat["phase"] == Partie.MISES and not p.is_empty()
	var total := 0
	if not p.is_empty():
		for m: int in (p["mises"] as Dictionary).values():
			total += m
	if _tapis:
		_tapis.moi = _moi()
		_tapis.ouvert = mises
		_tapis.montrer(etat)
	if _bouton.has("lancer") and jeu != "machine":
		var b: Button = _bouton["lancer"]
		b.disabled = not mises or total == 0 or p["pret"]
		b.text = "Prêt, on attend…" if mises and p["pret"] else {"blackjack": "Distribuer", "roulette": "Lancer la bille", "baccara": "Distribuer", "des": "Lancer les dés", "roue": "Lancer la roue"}[jeu]
		(_bouton["effacer"] as Button).disabled = not mises or total == 0
		(_bouton["refaire"] as Button).disabled = not mises or total > 0 or _dernieres.is_empty()
	if _situation == "cartes":
		_regler_decisions(p)
	elif _situation == "poker":
		_regler_paroles(p)
	elif _situation == "cave":
		for c in PartiePoker.CAVES:
			(_bouton["cave%d" % c] as Button).disabled = au.jeu.disponible() < c
	for c: Control in [_cartes, _jetons, _milieu, _gens]:
		if c:
			c.queue_redraw()


func _process(_delta: float) -> void:
	if etat.is_empty():
		return
	_barre.queue_redraw()
	if _attend > 0.0 and _heure() > _attend:                 # l'hôte n'a pas répondu : on laisse réessayer
		_attend = 0.0
		_rafraichir()
	if _cartes and _heure() - _debut < 8.0:
		_cartes.queue_redraw()


func _dire_statut() -> String:
	if jeu == "machine":
		return "Bonne chance !"
	if etat.is_empty():
		return "Choisissez votre cave" if jeu == "poker" else "Installation…"
	var phase: int = etat["phase"]
	var p := _ma_place()
	if jeu == "poker":
		match phase:
			PartiePoker.ATTENTE: return "La main va commencer"
			PartiePoker.ABATTAGE: return AuCasino._vainqueur(etat)
		return _dire_tour("À vous de parler !", "%s réfléchit…", ["", "Avant le flop", "Le flop", "Le tournant", "La rivière", ""][phase])
	if phase == Partie.MISES:
		if not p.is_empty() and p["pret"]:
			return "On attend les autres joueurs…"
		return "Faites vos jeux" if float(etat["fin"]) <= 0.0 else "Faites vos jeux, dernières mises…"
	if jeu == "blackjack":
		match phase:
			PartieBlackjack.TOURS: return _dire_tour("À vous de jouer !", "%s joue…", "Les cartes sont servies")
			PartieBlackjack.CROUPIER: return "La banque joue…"
		return AuCasino._points_du_croupier(etat)
	if phase == PartieTirage.TIRAGE:
		return "Rien ne va plus…"
	return resultat(jeu, etat["tirage"])


func _dire_tour(moi_: String, autre: String, sinon: String) -> String:
	var t: int = etat["tour"]
	if t < 0 or (etat["places"][t] as Dictionary).is_empty():
		return sinon
	return moi_ if etat["places"][t]["id"] == _moi() else autre % etat["places"][t]["nom"]


## Un tirage en toutes lettres.
static func resultat(quel: String, t: Array) -> String:
	if t.is_empty():
		return ""
	match quel:
		"roulette":
			return "Zéro" if t[0] == 0 else "Le %d, %s" % [t[0], "rouge" if t[0] in Regles.ROUGES else "noir"]
		"des":
			return ("Triple %d" % t[0]) if t[0] == t[1] and t[1] == t[2] else "%d, %d et %d : total %d" % [t[0], t[1], t[2], t[0] + t[1] + t[2]]
		"roue":
			var s: int = Regles.SECTEURS[t[0]]
			return "%s, x %d" % [Regles.NOMS_ROUE[s], Regles.GAINS_ROUE[s]]
	var j := Regles.points_baccara(t.slice(1, 1 + t[0]))
	var b := Regles.points_baccara(t.slice(1 + t[0]))
	return "Égalité à %d" % j if j == b else ("Le Joueur gagne, %d à %d" % [j, b] if j > b else "La Banque gagne, %d à %d" % [b, j])


# --- Miser ------------------------------------------------------------------------------------------------------------------------------

func _miser(case_: int) -> void:
	if au.jeu.disponible() < _valeur:
		au.jeu.interface.annoncer("Il ne vous reste que %s pièces : prenez un plus petit jeton." % DessinsJeu.somme(au.jeu.disponible()))
		return
	au.jeu.croupier.demander(jeu, "miser", [case_, _valeur])


func _refaire_mises() -> void:
	var t := 0
	for m: int in _dernieres.values():
		t += m
	if au.jeu.disponible() < t:
		au.jeu.interface.annoncer("Il vous manque des pièces pour refaire ces mises.")
		return
	for c: int in _dernieres.duplicate():
		au.jeu.croupier.demander(jeu, "miser", [c, _dernieres[c]])


## Les cinq jetons, et les boutons Effacer, Refaire, Lancer.
func _faire_mises(y: float, choisir_et_miser := false) -> void:
	_jetons = Control.new()
	_jetons.position = Vector2(20, y)
	_jetons.size = Vector2(588, 84)
	_jetons.draw.connect(func() -> void:
		for i in DessinsJeu.JETONS.size():
			var v := DessinsJeu.JETONS[i]
			var o := Vector2(62 + i * 116, 42)
			if v == _valeur and not choisir_et_miser:
				_jetons.draw_circle(o, 41, Color(1.0, 0.82, 0.40, 0.55), true, -1.0, true)
			DessinsJeu.jeton(_jetons, o, 34 if v == _valeur else 31, v, str(v), 1.0 if au.jeu.disponible() >= v else 0.35))
	_jetons.gui_input.connect(func(e: InputEvent) -> void:
		var b := e as InputEventMouseButton
		if b and b.pressed and b.button_index == MOUSE_BUTTON_LEFT:
			_valeur = DessinsJeu.JETONS[clampi(int((b.position.x - 4) / 116.0), 0, 4)]
			_jetons.queue_redraw()
			if choisir_et_miser:
				_miser(0))
	_corps.add_child(_jetons)
	_bouton["effacer"] = _gros(_corps, Rect2(20, y + 92, 140, 54), "Effacer", func() -> void: au.jeu.croupier.demander(jeu, "effacer"), 19)
	_bouton["refaire"] = _gros(_corps, Rect2(170, y + 92, 140, 54), "Refaire", _refaire_mises, 19)
	_bouton["lancer"] = _gros(_corps, Rect2(320, y + 92, 288, 54), "Lancer", func() -> void: au.jeu.croupier.demander(jeu, "pret"), 22)
	_dorer(_bouton["lancer"])


func _faire_tapis() -> void:
	_cartes = _toile(_dessiner_bandeau)
	_tapis = TapisEcran.creer(jeu, Rect2(20, 62, 588, 354) if jeu != "baccara" else Rect2(20, 206, 588, 212))
	_tapis.mise.connect(_miser)
	_corps.add_child(_tapis)
	_faire_mises(426)


## En haut du panneau : ce qu'on a misé, puis ce qu'on a gagné.
func _dessiner_bandeau(c: Control) -> void:
	if jeu == "baccara":
		_dessiner_baccara(c)
	var p := _ma_place()
	if p.is_empty():
		return
	var total := 0
	for m: int in (p["mises"] as Dictionary).values():
		total += m
	var r := Rect2(20, 12, 588, 42)
	if etat["phase"] == PartieTirage.RESULTAT and total > 0:
		_dessiner_gain(c, r, int(p["gain"]), total)
	elif total > 0:
		DessinsJeu.ecrire(c, r, "Vos mises : %s pièces" % DessinsJeu.somme(total), 22, Cadre.DORE)
	else:
		DessinsJeu.ecrire(c, r, "Choisissez un jeton, puis touchez une case" if etat["phase"] == Partie.MISES else "Vous jouerez au prochain tour", 20)


## Les deux mains du baccara, dévoilées en même temps que sur la table.
func _dessiner_baccara(c: Control) -> void:
	var t: Array = etat.get("tirage", [])
	var depuis := _heure() - _debut - TableVivante.GLISSE - 0.2 if not t.is_empty() and etat["phase"] == PartieTirage.TIRAGE else 99.0
	for m in 2:
		var x := 20.0 + m * 300.0
		var cartes: Array = [] if t.is_empty() else (t.slice(1, 1 + t[0]) if m == 0 else t.slice(1 + t[0]))
		var vues := []
		for j in cartes.size():
			if depuis > TableVivante.quand_baccara(m, j):
				vues.append(cartes[j])
		c.draw_rect(Rect2(x, 60, 288, 136), Color(0.20, 0.32, 0.70, 0.22) if m == 0 else Color(0.72, 0.14, 0.20, 0.22), true)
		DessinsJeu.ecrire(c, Rect2(x + 6, 62, 74, 26), "Joueur" if m == 0 else "Banque", 17, Cadre.DORE)
		if not vues.is_empty():
			DessinsJeu.ecrire(c, Rect2(x + 6, 100, 74, 60), str(Regles.points_baccara(vues)), 46)
		for j in vues.size():
			DessinsJeu.carte(c, Rect2(x + 82 + j * 62, 72, 80, 112), vues[j])


func _dessiner_gain(c: Control, r: Rect2, gain: int, mise_: int) -> void:
	if gain > mise_:
		c.draw_rect(r, Color(0.85, 0.52, 0.10, 0.35), true)
		DessinsJeu.ecrire(c, r, "Vous gagnez %s pièces !" % DessinsJeu.somme(gain - mise_), 26, Color("ffe08a"))
	elif gain == mise_:
		DessinsJeu.ecrire(c, r, "Vous reprenez votre mise.", 22)
	elif gain > 0:
		DessinsJeu.ecrire(c, r, "Vous récupérez %s pièces sur %s." % [DessinsJeu.somme(gain), DessinsJeu.somme(mise_)], 21)
	else:
		DessinsJeu.ecrire(c, r, "Perdu, cette fois.", 22, Color("e8c8d8"))


# --- Blackjack ------------------------------------------------------------------------------------------------------------------------------

func _faire_blackjack() -> void:
	_cartes = _toile(_dessiner_blackjack)
	if _situation == "miser":
		_faire_mises(426, true)
		return
	_bouton["tirer"] = _gros(_corps, Rect2(20, 452, 186, 56), "Tirer", _decider.bind("tirer"), 22)
	_bouton["rester"] = _gros(_corps, Rect2(216, 452, 186, 56), "Rester", _decider.bind("rester"), 22)
	_bouton["doubler"] = _gros(_corps, Rect2(412, 452, 196, 56), "Doubler", _decider.bind("doubler"), 20)
	_bouton["partager"] = _gros(_corps, Rect2(20, 516, 588, 50), "Partager", _decider.bind("partager"), 20)
	_dorer(_bouton["tirer"])


func _decider(quoi: String, v: Array = []) -> void:
	if _attend > 0.0:
		return
	_attend = _heure() + 1.5
	au.jeu.croupier.demander(jeu, quoi, v)


func _regler_decisions(p: Dictionary) -> void:
	var a_moi: bool = etat["phase"] == PartieBlackjack.TOURS and int(etat["tour"]) == au.jeu.croupier.ma_place(jeu)
	var m: Dictionary = p["mains"][mini(etat["main"], (p["mains"] as Array).size() - 1)] if a_moi else {}
	var riche: bool = a_moi and au.jeu.disponible() >= int(m["m"])
	(_bouton["tirer"] as Button).disabled = not a_moi
	(_bouton["rester"] as Button).disabled = not a_moi
	(_bouton["doubler"] as Button).disabled = not riche or (m["c"] as Array).size() != 2
	var b: Button = _bouton["partager"]
	b.disabled = not riche or not PartieBlackjack.peut_partager(m["c"], (p["mains"] as Array).size())
	b.visible = not b.disabled


func _dire_points(c: Array) -> String:
	var v := Regles.points_21(c)
	if Regles.est_blackjack(c):
		return "Blackjack !"
	return "%d ou %d" % [v.x - 10, v.x] if v.y == 1 and v.x < 21 else str(v.x)


func _dessiner_blackjack(c: Control) -> void:
	var p := _ma_place()
	if p.is_empty():
		DessinsJeu.ecrire(c, Rect2(20, 200, 588, 40), "Un instant, on vous fait une place…", 22)
		return
	if _situation == "miser":
		var total: int = (p["mises"] as Dictionary).get(0, 0)
		c.draw_arc(Vector2(314, 214), 96, 0, TAU, 64, Cadre.DORE, 3.0, true)
		if total > 0:
			DessinsJeu.jeton(c, Vector2(314, 214), 74, total, DessinsJeu.somme(total))
			DessinsJeu.ecrire(c, Rect2(20, 340, 588, 36), "Votre mise : %s pièces" % DessinsJeu.somme(total), 24, Cadre.DORE)
		else:
			DessinsJeu.ecrire(c, Rect2(224, 194, 180, 40), "Votre mise", 24, Color(Cadre.CREME, 0.7))
		DessinsJeu.ecrire(c, Rect2(20, 16, 588, 40), "Touchez les jetons pour miser" if etat["phase"] == Partie.MISES else "La partie est en cours : vous jouerez au prochain tour", 22)
		DessinsJeu.ecrire(c, Rect2(20, 386, 588, 30), "Le blackjack paie 3 pour 2, la banque reste à 17", 17, Color(Cadre.CREME, 0.75))
		return
	# Combien de cartes sont déjà arrivées sur la table : on ne les montre pas avant.
	var servis: Array[int] = []
	var l: Array = etat["places"]
	for i in l.size():
		if not (l[i] as Dictionary).is_empty() and not (l[i]["mains"] as Array).is_empty():
			servis.append(i)
	var n := servis.size() + 1
	var t := _heure() - _debut - TableVivante.GLISSE - 0.15
	var rang := servis.find(au.jeu.croupier.ma_place(jeu))
	var banque: Array = etat["croupier"]
	var vues := banque.filter(func(x: int) -> bool: return x != Regles.CACHEE)
	_main(c, Rect2(150, 14, 458, 152), banque, func(j: int) -> bool: return j > 1 or t > PartieBlackjack.DONNE * (n - 1 + j * n))
	DessinsJeu.ecrire(c, Rect2(24, 40, 120, 30), "La banque", 20, Cadre.DORE, false)
	if t > PartieBlackjack.DONNE * (n * 2):
		DessinsJeu.ecrire(c, Rect2(24, 74, 120, 44), _dire_points(vues), 30 if vues.size() > 1 else 26, Cadre.CREME, false)
	c.draw_line(Vector2(24, 180), Vector2(604, 180), Color(Cadre.DORE, 0.35), 1.5, true)
	var mains: Array = p["mains"]
	var h := 246.0 / mains.size()
	for k in mains.size():
		var m: Dictionary = mains[k]
		var y := 190.0 + k * h
		var active: bool = etat["phase"] == PartieBlackjack.TOURS and int(etat["tour"]) == au.jeu.croupier.ma_place(jeu) and int(etat["main"]) == k
		if active:
			c.draw_rect(Rect2(12, y, 604, h - 4), Color(1.0, 0.80, 0.40, 0.10), true)
		_main(c, Rect2(210, y + 6, 398, h - 14), m["c"], func(j: int) -> bool: return mains.size() > 1 or j > 1 or t > PartieBlackjack.DONNE * (rang + j * n))
		if t > PartieBlackjack.DONNE * (rang + n):
			DessinsJeu.ecrire(c, Rect2(24, y + 6, 180, minf(h * 0.4, 48)), _dire_points(m["c"]), 34 if mains.size() < 3 else 26, Cadre.DORE if active else Cadre.CREME, false)
		DessinsJeu.ecrire(c, Rect2(24, y + h * 0.42, 180, 26), "Mise : " + DessinsJeu.somme(m["m"]), 18, Cadre.CREME, false)
		var mot := ""
		if m.has("r") and etat["phase"] == PartieBlackjack.RESULTAT:
			var g := int(float(m["m"]) * float(m["r"]) + 0.001) - int(m["m"])
			mot = "+ %s !" % DessinsJeu.somme(g) if g > 0 else ("Égalité" if g == 0 else "Perdu")
		elif m["e"] == PartieBlackjack.SAUTE:
			mot = "Dépassé !"
		if mot != "":
			DessinsJeu.ecrire(c, Rect2(24, y + h * 0.42 + 28, 184, 32), mot, 26, Color("ffe08a") if mot.begins_with("+") else Color("e8c8d8"), false)


## Une main en éventail serré dans un rectangle ; `la(j)` : la carte j est-elle arrivée ?
func _main(c: Control, r: Rect2, cartes: Array, la: Callable) -> void:
	var h := minf(r.size.y, 176.0)
	var l := h * 0.715
	var pas := minf(l * 0.62 if cartes.size() > 2 else l + 8.0, (r.size.x - l) / maxf(cartes.size() - 1, 1))
	for j in cartes.size():
		if la.call(j):
			DessinsJeu.carte(c, Rect2(r.position.x + pas * j, r.position.y + (r.size.y - h) * 0.5, l, h), cartes[j])


# --- Poker ----------------------------------------------------------------------------------------------------------------------------------

func _faire_cave() -> void:
	_mot(_corps, Rect2(20, 26, 588, 40), "Avec combien vous asseyez-vous ?", 26, Cadre.DORE, true)
	_mot(_corps, Rect2(20, 66, 588, 26), "Vous ne pouvez perdre que votre cave :", 18, Cadre.CREME, true)
	_mot(_corps, Rect2(20, 92, 588, 26), "en partant, vous reprenez ce qu'il en reste.", 18, Cadre.CREME, true)
	for i in PartiePoker.CAVES.size():
		var v := PartiePoker.CAVES[i]
		_bouton["cave%d" % v] = _gros(_corps, Rect2(114, 136 + i * 84, 400, 68), "%s pièces" % DessinsJeu.somme(v), func() -> void:
			if _attend <= 0.0:
				_attend = _heure() + 1.5
				au.demander_place(v), 25)
	_dorer(_bouton["cave500"])
	_mot(_corps, Rect2(20, 410, 588, 30), "Petite mise 10, grosse mise 20.", 19, Cadre.CREME, true)
	_mot(_corps, Rect2(20, 444, 588, 30), "S'il manque du monde, des habitants viennent jouer avec vous.", 18, Cadre.CREME, true)


func _faire_poker() -> void:
	_cartes = _toile(_dessiner_poker)
	_curseur = HSlider.new()
	_curseur.position = Vector2(24, 404)
	_curseur.size = Vector2(390, 34)
	_curseur.step = 10
	_curseur.focus_mode = Control.FOCUS_NONE
	var piece := (load("res://textures/piece.png") as Texture2D).get_image()
	piece.decompress()
	piece.resize(38, 38, Image.INTERPOLATE_LANCZOS)
	for n: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		_curseur.add_theme_icon_override(n, ImageTexture.create_from_image(piece))
	for n: String in ["slider", "grabber_area", "grabber_area_highlight"]:
		var rail := StyleBoxFlat.new()
		rail.bg_color = Color(1, 1, 1, 0.16) if n == "slider" else Color("e0962e")
		rail.set_corner_radius_all(5)
		rail.content_margin_top = 5
		rail.content_margin_bottom = 5
		_curseur.add_theme_stylebox_override(n, rail)
	_curseur.value_changed.connect(func(_v: float) -> void: _ecrire_relance())
	_corps.add_child(_curseur)
	_bouton["pot"] = _gros(_corps, Rect2(424, 402, 88, 38), "½ pot", func() -> void: _viser_pot(0.5), 16)
	_bouton["pot1"] = _gros(_corps, Rect2(520, 402, 88, 38), "Pot", func() -> void: _viser_pot(1.0), 16)
	_bouton["coucher"] = _gros(_corps, Rect2(20, 450, 138, 56), "Se coucher", _decider.bind("coucher"), 18)
	_bouton["suivre"] = _gros(_corps, Rect2(166, 450, 154, 56), "Suivre", _decider.bind("suivre"), 18)
	_bouton["relancer"] = _gros(_corps, Rect2(328, 450, 172, 56), "Relancer", func() -> void: _decider("relancer", [int(_curseur.value)]), 18)
	_bouton["tapis"] = _gros(_corps, Rect2(508, 450, 100, 56), "Tapis", _decider.bind("tapis"), 18)
	_dorer(_bouton["suivre"])
	_bouton["recave"] = _gros(_corps, Rect2(20, 520, 288, 48), "Ajouter 500 pièces à ma cave", func() -> void: _decider("cave", [500]), 17)
	_bouton["robots"] = _gros(_corps, Rect2(320, 520, 288, 48), "", func() -> void: _decider("robots", [0 if etat["robots"] else 1]), 17)


func _viser_pot(part: float) -> void:
	_curseur.value = int((int(etat["suivre"]) + int(etat["pot"]) * part) / 10.0) * 10


func _ecrire_relance() -> void:
	var b: Button = _bouton["relancer"]
	b.text = ("Relancer à %s" if int(etat["suivre"]) > 0 else "Miser %s") % DessinsJeu.somme(int(_curseur.value))


func _regler_paroles(p: Dictionary) -> void:
	var a_moi: bool = int(etat["tour"]) == au.jeu.croupier.ma_place(jeu) and etat["phase"] not in [PartiePoker.ATTENTE, PartiePoker.ABATTAGE]
	var manque := mini(int(etat["suivre"]) - int(p["mise"]), int(p["pile"]))
	var plafond := int(p["pile"]) + int(p["mise"])
	var bas := int(etat["suivre"]) + int(etat["relance"])
	var peut := a_moi and plafond > bas
	_curseur.editable = peut
	_curseur.modulate.a = 1.0 if peut else 0.35
	if peut:
		_curseur.min_value = bas
		_curseur.max_value = plafond
		_curseur.value = clampf(_curseur.value, bas, plafond)
		_ecrire_relance()
	for n: String in ["pot", "pot1", "relancer"]:
		(_bouton[n] as Button).disabled = not peut
	(_bouton["coucher"] as Button).disabled = not a_moi
	(_bouton["suivre"] as Button).disabled = not a_moi
	(_bouton["suivre"] as Button).text = "Suivre  %s" % DessinsJeu.somme(manque) if manque > 0 else "Parole"
	(_bouton["tapis"] as Button).disabled = not a_moi
	var entre_deux: bool = etat["phase"] in [PartiePoker.ATTENTE, PartiePoker.ABATTAGE] or p["etat"] in [PartiePoker.ABSENT, PartiePoker.COUCHE]
	(_bouton["recave"] as Button).disabled = not entre_deux or au.jeu.disponible() < 500
	(_bouton["robots"] as Button).text = "Habitants à la table : " + ("oui" if etat["robots"] else "non")


func _dessiner_poker(c: Control) -> void:
	var p := _ma_place()
	if p.is_empty():
		return
	var l: Array = etat["tableau"]
	for j in 5:
		var r := Rect2(38 + j * 113, 16, 100, 140)
		if j < l.size() and (j > 2 or _heure() - _debut > 0.0):
			DessinsJeu.carte(c, r, l[j])
		else:
			c.draw_rect(r, Color(Cadre.DORE, 0.30), false, 2.0)
	if int(etat["pot"]) > 0:
		DessinsJeu.jeton(c, Vector2(236, 184), 15, 500)
		DessinsJeu.ecrire(c, Rect2(258, 166, 300, 36), "Pot : " + DessinsJeu.somme(etat["pot"]), 23, Cadre.DORE, false)
	var moi_: Array = p["c"]
	for j in moi_.size():
		DessinsJeu.carte(c, Rect2(30 + j * 124, 212, 116, 162), moi_[j], 0.5 if p["etat"] == PartiePoker.COUCHE else 1.0)
	var x := 300.0
	var main := ""
	if moi_.size() == 2 and p["etat"] != PartiePoker.COUCHE:
		main = Regles.nom_poker(Regles.force_poker(moi_ + l)) if l.size() >= 3 else ("Paire" if Regles.rang(moi_[0]) == Regles.rang(moi_[1]) else "")
	if etat["phase"] == PartiePoker.ABATTAGE and int(p["total"]) > 0:
		_dessiner_gain(c, Rect2(x - 8, 214, 320, 44), int(p["gain"]), int(p["total"]))
	elif p["etat"] == PartiePoker.COUCHE:
		DessinsJeu.ecrire(c, Rect2(x, 214, 308, 44), "Vous êtes couché.", 22, Color(Cadre.CREME, 0.7), false)
	elif moi_.is_empty():
		DessinsJeu.ecrire(c, Rect2(x, 214, 308, 44), "Prochaine main dans un instant" if int(p["pile"]) > 0 else "Votre cave est vide.", 20, Cadre.CREME, false)
	else:
		DessinsJeu.ecrire(c, Rect2(x, 214, 308, 44), main, 28, Cadre.DORE, false)
	DessinsJeu.ecrire(c, Rect2(x, 270, 308, 32), "Votre cave : %s" % DessinsJeu.somme(p["pile"]), 22, Cadre.CREME, false)
	DessinsJeu.ecrire(c, Rect2(x, 306, 308, 30), "Misé dans ce tour : %s" % DessinsJeu.somme(p["mise"]), 18, Cadre.CREME, false)
	DessinsJeu.ecrire(c, Rect2(x, 338, 308, 30), "Relance minimum : %s" % DessinsJeu.somme(int(etat["suivre"]) + int(etat["relance"])), 18, Color(Cadre.CREME, 0.7), false)


# --- Machine à sous ----------------------------------------------------------------------------------------------------------------------------

func _faire_machine() -> void:
	_cartes = _toile(_dessiner_machine)
	var m := MachinesASous.MISES
	for i in m.size():
		_bouton["mise%d" % m[i]] = _gros(_corps, Rect2(20 + i * 99, 426, 93, 52), str(m[i]), func() -> void:
			_valeur = m[i]
			_marquer_mise(), 20)
	_bouton["lancer"] = _gros(_corps, Rect2(20, 492, 588, 72), "Lancer  (espace)", _lancer_machine, 28)
	_dorer(_bouton["lancer"])
	if _valeur == 50 or _valeur not in m:
		_valeur = 10
	_marquer_mise()


func _marquer_mise() -> void:
	for v in MachinesASous.MISES:
		var s := (_bouton["mise%d" % v] as Button).get_theme_stylebox("normal") as StyleBoxFlat
		s.bg_color = Color("8a4c14") if v == _valeur else Color(0.24, 0.10, 0.28, 0.92)
		s.set_border_width_all(3 if v == _valeur else 1)
	_cartes.queue_redraw()


func _lancer_machine() -> void:
	if au.machines.lancer(_valeur):
		_resultat = ""
		(_bouton["lancer"] as Button).disabled = true
		_cartes.queue_redraw()


func _machine_finie(gain: int, symboles: Array) -> void:
	_symboles = symboles
	_resultat = "+ %s pièces !" % DessinsJeu.somme(gain) if gain > _valeur else ("La mise est rendue." if gain > 0 else "Rien, cette fois.")
	(_bouton["lancer"] as Button).disabled = false
	_cartes.queue_redraw()


func _dessiner_machine(c: Control) -> void:
	DessinsJeu.ecrire(c, Rect2(20, 10, 588, 48), _resultat if _resultat != "" else ("Les rouleaux tournent…" if au.machines.tourne else "Trois symboles pareils, et c'est gagné"), 28 if _resultat != "" else 22, Color("ffe08a") if _resultat.begins_with("+") else Cadre.CREME)
	var image: Texture2D = load("res://textures/symboles.png")
	var t := image.get_size() / Vector2(8, 1)
	var ordre: Array[int] = [0, 1, 2, 3, 4, 7, 5, 6]
	for k in 8:
		var s := ordre[k]
		var o := Vector2(20 + (k % 2) * 298, 66 + (k / 2) * 66)
		var gagne: bool = _resultat.begins_with("+") and _symboles.count(s) + _symboles.count(0) >= 3 and _symboles.count(s) > 0
		c.draw_rect(Rect2(o, Vector2(290, 60)), Color(1.0, 0.80, 0.40, 0.30 if gagne else 0.07), true)
		for j in 3:
			c.draw_texture_rect_region(image, Rect2(o + Vector2(8 + j * 52, 5), Vector2(50, 50)), Rect2(Vector2(t.x * s, 0), t))
		DessinsJeu.ecrire(c, Rect2(o + Vector2(166, 0), Vector2(120, 60)), DessinsJeu.somme(Regles.GAINS_TROIS[s] * _valeur), 25, Cadre.DORE)
	for k in 2:
		var o := Vector2(20 + k * 298, 332)
		var s := 0 if k == 0 else 5
		c.draw_rect(Rect2(o, Vector2(290, 60)), Color(1.0, 0.80, 0.40, 0.07), true)
		for j in 2:
			c.draw_texture_rect_region(image, Rect2(o + Vector2(34 + j * 52, 5), Vector2(50, 50)), Rect2(Vector2(t.x * s, 0), t))
		DessinsJeu.ecrire(c, Rect2(o + Vector2(166, 0), Vector2(120, 60)), DessinsJeu.somme((12 if k == 0 else 2) * _valeur), 25, Cadre.DORE)
	DessinsJeu.ecrire(c, Rect2(20, 396, 588, 26), "Le papillon remplace tous les symboles. Votre mise :", 17, Color(Cadre.CREME, 0.8))


# --- À gauche et en haut ----------------------------------------------------------------------------------------------------------------------------

## Le temps qui reste pour miser ou pour jouer.
func _dessiner_barre(b: Control) -> void:
	var fin: float = etat.get("fin", 0.0)
	if fin <= 0.0 or jeu == "machine":
		return
	var phase: int = etat["phase"]
	var long := 0.0
	if jeu == "poker":
		long = PartiePoker.REFLEXION if int(etat["tour"]) >= 0 and not etat["places"][etat["tour"]].get("robot", false) else 0.0
	elif phase == Partie.MISES:
		long = Partie.DELAI
	elif jeu == "blackjack" and phase == PartieBlackjack.TOURS:
		long = PartieBlackjack.REFLEXION
	if long <= 0.0:
		return
	var k := clampf((fin - _heure()) / long, 0.0, 1.0)
	b.draw_rect(Rect2(0, 0, 328, 7), Color(1, 1, 1, 0.14), true)
	b.draw_rect(Rect2(0, 0, 328 * k, 7), Color("ffcf6a").lerp(Color("ff5a4a"), smoothstep(0.35, 0.1, k)), true)


## Les derniers résultats, en haut de l'écran, le plus récent à gauche.
func _dessiner_passe() -> void:
	var l: Array = etat.get("passe", [])
	if l.is_empty():
		return
	var n := mini(l.size(), 10)
	var pas := 42.0
	var x := 634.0 - n * pas * 0.5
	DessinsJeu.fond(_milieu, Rect2(x - 10, 20, n * pas + 18, 46))
	for i in n:
		var v: int = l[i]
		var o := Vector2(x + 20 + i * pas, 43)
		var ton := Color("3a2450")
		var mot := str(v)
		match jeu:
			"roulette": ton = Color("1f7a45") if v == 0 else (Color("b02530") if v in Regles.ROUGES else Color("17131c"))
			"roue":
				ton = TapisEcran.TEINTES_ROUE[v]
				mot = "x%d" % Regles.GAINS_ROUE[v]
			"baccara":
				ton = [Color("2c56a8"), Color("b02530"), Color("1f7a45")][v]
				mot = ["J", "B", "É"][v]
		_milieu.draw_circle(o, 18.0, ton, true, -1.0, true)
		_milieu.draw_arc(o, 18.0, 0, TAU, 32, Cadre.DORE if i == 0 else Color(Cadre.DORE, 0.4), 2.5 if i == 0 else 1.2, true)
		DessinsJeu.ecrire(_milieu, Rect2(o - Vector2(17, 15), Vector2(34, 30)), mot, 17)


## Qui est à la table, et avec quoi.
func _dessiner_joueurs(c: Control) -> void:
	if etat.is_empty() or jeu == "machine":
		return
	var l: Array = etat["places"].filter(func(p: Dictionary) -> bool: return not p.is_empty())
	var y := 676.0 - l.size() * 32.0
	if l.is_empty():
		return
	DessinsJeu.fond(c, Rect2(24, y - 8, 330, l.size() * 32 + 14))
	for p: Dictionary in l:
		var tour: bool = etat.has("tour") and int(etat["tour"]) >= 0 and etat["places"][etat["tour"]].get("id", 0) == p["id"]
		var a_moi: bool = p["id"] == _moi()
		if tour:
			c.draw_rect(Rect2(24, y - 1, 330, 30), Color(1.0, 0.76, 0.35, 0.22), true)
		DessinsJeu.ecrire(c, Rect2(36, y, 150, 28), p["nom"], 18, Cadre.DORE if a_moi else (Color("f0a8e6") if p.get("robot", false) else Color("9fe8d0")), false)
		var mot := ""
		if jeu == "poker":
			mot = "%s   %s" % [p["geste"] if p["geste"] != "" else "", DessinsJeu.somme(p["pile"])]
		else:
			var t := 0
			for m: int in (p["mises"] as Dictionary).values():
				t += m
			if jeu == "blackjack" and not (p["mains"] as Array).is_empty():
				t = 0
				for m: Dictionary in p["mains"]:
					t += int(m["m"])
			mot = "+ " + DessinsJeu.somme(p["gain"]) if int(p["gain"]) > 0 else (("mise " + DessinsJeu.somme(t) + ("  ✓" if p["pret"] and etat["phase"] == Partie.MISES else "")) if t > 0 else "…")
		DessinsJeu.ecrire(c, Rect2(186, y, 160, 28), mot, 17)
		y += 32.0


func _montrer_aide() -> void:
	if is_instance_valid(_aide):
		_aide.queue_free()
		_aide = null
		return
	_aide = Cadre.creer(Rect2(Vector2.ZERO, PANNEAU.size), 26.0)
	_aide.mouse_filter = Control.MOUSE_FILTER_STOP
	_aide.teinter(Color(0.24, 0.10, 0.30, 1.0), Color(0.10, 0.04, 0.15, 1.0))
	_cadre.add_child(_aide)
	_mot(_aide, Rect2(30, 18, 568, 42), NOMS[jeu], 28, Cadre.DORE)
	var t := Cadre.texte(REGLES[jeu], 20)
	t.name = "Regles"
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART             # avant la taille : sinon le texte garde sa largeur d'une seule ligne
	t.position = Vector2(30, 72)
	t.size = Vector2(568, 420)
	t.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_aide.add_child(t)
	_dorer(_gros(_aide, Rect2(194, 512, 240, 52), "J'ai compris", _montrer_aide, 21))


## La touche Espace : le bouton doré du moment.
func action_principale() -> void:
	if is_instance_valid(_aide):
		_montrer_aide()
		return
	var b: Button = _bouton.get("lancer")
	if b and not b.disabled:
		b.pressed.emit()
