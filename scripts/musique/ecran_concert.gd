class_name EcranConcert
extends EcranDuJoueur
## L'écran du musicien. En improvisation : huit notes et quatre accords qui vont toujours ensemble, et la liste des
## morceaux. Pendant un morceau : quatre couloirs où descendent les notes à jouer.

const COULEURS: Array[Color] = [Color("e86cb4"), Color("f2b04a"), Color("4fc9b8"), Color("9a7bf0")]
const TOUCHES_NOTES: Array[Key] = [KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_H, KEY_J, KEY_K]
const TOUCHES_ACCORDS: Array[Key] = [KEY_Q, KEY_W, KEY_E, KEY_R]
const TOUCHES_COULOIRS: Array[Key] = [KEY_D, KEY_F, KEY_J, KEY_K]
const VOIR := 1.9                          # secondes pendant lesquelles une note descend
const HAUT_PISTE := 96.0
const LIGNE := 424.0
const COULOIR := Vector2(40.0, 137.0)      # bord gauche du premier, largeur
const REGLES := "Improviser : les huit notes et les quatre accords vont toujours ensemble, vous ne pouvez pas vous tromper. L'accord qui s'éclaire est celui que joue l'orchestre. Glissez le doigt pour enchaîner.\n\nUn morceau : quand une note touche la ligne d'or, appuyez dans son couloir. Plus c'est juste, plus vous marquez de points ; dix notes de suite, et chacune compte davantage. Les notes en plus se jouent toutes seules.\n\nEnsemble : vos amis du salon peuvent prendre chacun un instrument. Tous jouent le même morceau, et l'orchestre s'occupe du reste. À la fin, le public paie en pièces d'or : plus on est nombreux, mieux c'est."

static var virtuose := false

var au: AuTheatre

var _concert: Concert
var _orchestre: Orchestre
var _titre: Label
var _statut: Label
var _corps: Control
var _clavier: ClavierEcran
var _situation := ""
var _gens: Control
var _resultat: Cadre
var _compte_rendu := {}                    # ce qu'on montrera à la fin du morceau
var _mot_juste := ""
var _mot_force := 0.0
var _eclats: Array[Array] = []             # [couloir, âge, couleur]
var _prochain_bilan := 0.0
var _manquees := 0                         # de suite : au bout de huit, on ne fait plus entendre sa partie aux amis


static func creer(a: AuTheatre) -> EcranConcert:
	var e := EcranConcert.new()
	e.au = a
	e.chef = a.jeu
	e._concert = a.jeu.concert
	e._orchestre = a.orchestre
	return e


func _ready() -> void:
	_preparer()
	var gauche := _coin(Vector2.ZERO)
	var plaque := Cadre.creer(Rect2(24, 18, 372, 84), 26.0)
	gauche.add_child(plaque)
	_titre = _mot(plaque, Rect2(22, 8, 330, 38), Instruments.TOUS[au.instrument]["nom"], 26, Cadre.DORE)
	_statut = _mot(plaque, Rect2(22, 44, 330, 30), "", 18)
	_gros(gauche, Rect2(24, 112, 218, 46), "Poser l'instrument", func() -> void: au.quitter(), 18)
	_gros(gauche, Rect2(252, 112, 112, 46), "Règles", _montrer_aide, 18)
	var v := ClavierEcran.nom_de(KEY_V)
	_gros(gauche, Rect2(24, 168, 218, 46), "Vue du public" + ("  (%s)" % v if v != "" else ""), au.changer_de_vue, 18)
	var bas := _coin(Vector2(0, 1))
	_gens = Control.new()
	_gens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gens.draw.connect(_dessiner_gens)
	bas.add_child(_gens)
	_ouvrir_panneau()
	_concert.change.connect(_regarder)
	_regarder()


func _exit_tree() -> void:
	_concert.change.disconnect(_regarder)


func _montrer_aide() -> void:
	_montrer_regles("Jouer ensemble", REGLES)


## Espace : referme ce qui est ouvert.
func action_principale() -> void:
	if is_instance_valid(_aide):
		_montrer_aide()
	elif is_instance_valid(_resultat):
		_fermer_resultat()


func _unhandled_key_input(e: InputEvent) -> void:
	var t := e as InputEventKey
	if t and t.pressed and not t.echo and t.physical_keycode == KEY_V:
		au.changer_de_vue()
		get_viewport().set_input_as_handled()


# --- Où l'on en est --------------------------------------------------------------------------------------------------------------------------

func _regarder() -> void:
	var e := _concert.etat
	var morceau: bool = e["mode"] == Concert.MORCEAU
	var p := _orchestre.partition
	if p and (not morceau or absf(p.depart - float(e["depart"])) > 0.01):
		_finir(p)
		p = null
		_orchestre.partition = null
	if morceau and p == null and _concert.mon_instrument() == au.instrument:
		p = JeuDeNotes.creer(e["morceau"], Instruments.TOUS[au.instrument]["id"], virtuose, e["depart"])
		p.sauter(_orchestre.heure())
		_orchestre.partition = p
		_compte_rendu = {}
		_manquees = 0
		_eclats.clear()
		_fermer_resultat()
	var s := "%s %s %s" % [e["mode"], e["morceau"], e["accomp"]]
	if s != _situation:
		_situation = s
		_refaire()


func _refaire() -> void:
	if is_instance_valid(_corps):
		_corps.queue_free()
	_corps = Control.new()
	_corps.size = PANNEAU.size
	_corps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cadre.add_child(_corps)
	_cadre.move_child(_corps, 0)
	var dessin := Control.new()
	dessin.size = PANNEAU.size
	dessin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corps.add_child(dessin)
	_clavier = ClavierEcran.new()
	_clavier.name = "Clavier"
	_corps.add_child(_clavier)
	if _concert.etat["mode"] == Concert.MORCEAU:
		dessin.clip_contents = true
		dessin.draw.connect(_dessiner_piste.bind(dessin))
		_faire_piste()
	else:
		dessin.draw.connect(_dessiner_mesure.bind(dessin))
		_faire_improvisation()


func _faire_improvisation() -> void:
	var f := Instruments.TOUS[au.instrument]
	_mot(_corps, Rect2(30, 12, 380, 38), "Improviser", 26, Cadre.DORE)
	_clavier.position = Vector2(0, 56)
	_clavier.size = Vector2(PANNEAU.size.x, 232)
	for k in 4:
		var nom: String = Instruments.NOMS_DES_ACCORDS[k] if f["id"] != "batterie" else ["Départ", "Éclat", "Contretemps", "Relance"][k]
		_clavier.ajouter(Rect2(30 + k * 143.0, 4, 137, 74), TOUCHES_ACCORDS[k], nom, COULEURS[k])
	var notes: Array = f["notes"]
	for k in 8:
		var nom: String = Instruments.nom_de_note(notes[k]) if f["id"] != "batterie" else Instruments.PIECES[k]
		_clavier.ajouter(Rect2(30 + k * 71.5, 96, 67, 128), TOUCHES_NOTES[k], nom, Color("c9874a").lerp(Color("d58be0"), k / 7.0))
	_clavier.appuyee.connect(_jouer_touche)
	_clavier.relachee.connect(_lacher_touche)
	_mot(_corps, Rect2(30, 296, 568, 30), "Jouer un morceau, tous ensemble", 20, Cadre.DORE)
	for m in Morceaux.LISTE.size():
		var d := Morceaux.LISTE[m]
		var b := _gros(_corps, Rect2(30 + (m % 2) * 287.0, 330 + (m / 2) * 60.0, 281, 54), "", func() -> void: _concert.demander("lancer", [m]))
		b.name = "Morceau%d" % m
		_mot(b, Rect2(14, 3, 253, 28), d["nom"], 18)
		_mot(b, Rect2(14, 28, 190, 22), d["auteur"], 14, Color("d9b9d6"))
		_mot(b, Rect2(204, 28, 66, 22), "★".repeat(d["niveau"]), 15, Cadre.DORE).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_gros(_corps, Rect2(30, 518, 281, 48), "Accompagnement : " + ("oui" if _concert.etat["accomp"] else "non"), func() -> void: _concert.demander("accomp", [0 if _concert.etat["accomp"] else 1]), 18)
	var jeu := _gros(_corps, Rect2(317, 518, 281, 48), "", Callable(self, "_changer_de_jeu"), 18)
	jeu.name = "Jeu"
	_nommer_jeu(jeu)


func _nommer_jeu(b: Button) -> void:
	b.text = "Difficulté : " + ("virtuose" if virtuose else "tranquille")


func _changer_de_jeu() -> void:
	virtuose = not virtuose
	_nommer_jeu(_corps.get_node("Jeu"))


func _faire_piste() -> void:
	var d := Morceaux.LISTE[_concert.etat["morceau"]]
	_mot(_corps, Rect2(30, 10, 390, 36), d["nom"], 24, Cadre.DORE)
	_clavier.glisse = false
	_clavier.position = Vector2(0, HAUT_PISTE)
	_clavier.size = Vector2(PANNEAU.size.x, 528.0 - HAUT_PISTE)
	for k in 4:
		var x := COULOIR.x + k * COULOIR.y
		_clavier.ajouter(Rect2(x, 0, COULOIR.y, 528.0 - HAUT_PISTE), TOUCHES_COULOIRS[k], "", COULEURS[k], Rect2(x + 5, LIGNE + 22 - HAUT_PISTE, COULOIR.y - 10, 62))
	_clavier.appuyee.connect(_jouer_couloir)
	_gros(_corps, Rect2(204, 530, 220, 44), "Arrêter le morceau", func() -> void: _concert.demander("arreter"), 18)


# --- Jouer ------------------------------------------------------------------------------------------------------------------------------------

func _notes_de(k: int) -> Array:
	var f := Instruments.TOUS[au.instrument]
	return f["accords"][k] if k < 4 else [f["notes"][k - 4]]


func _jouer_touche(k: int) -> void:
	var notes := _notes_de(k)
	var force := 0.66 if k < 4 else 0.80
	_orchestre.frapper(notes, force)
	for n: int in notes:
		_concert.envoyer_note(n, force)


func _lacher_touche(k: int) -> void:
	for n: int in _notes_de(k):
		_orchestre.lacher(n)
		if au.instrument != Instruments.BATTERIE and au.instrument != Instruments.MARIMBA:
			_concert.envoyer_note(n, 0.0)


func _jouer_couloir(c: int) -> void:
	var p := _orchestre.partition
	if p == null:
		return
	var k := p.appuyer(c, _orchestre.heure())
	if k < 0:
		return
	var e := p.partie[p.cibles[k]]
	_orchestre.frapper(e["n"], e["v"], float(e["d"]) * Ambiance.TEMPS)
	_mot_juste = "Parfait !" if p.etats[k] == JeuDeNotes.PARFAIT else ("Un peu tôt" if p.ecart < 0.0 else "Un peu tard")
	_mot_force = 1.0
	_eclats.append([c, 0.0, Color("ffe9b0") if p.etats[k] == JeuDeNotes.PARFAIT else COULEURS[c]])
	_manquees = 0


func _process(delta: float) -> void:
	var h := _orchestre.heure()
	var libre := not is_instance_valid(_aide) and not is_instance_valid(_resultat)
	if is_instance_valid(_clavier) and _clavier.actif != libre:
		_clavier.actif = libre
	var p := _orchestre.partition
	if p:
		var n := p.avancer(h)
		if n > 0:
			_manquees += n
			_mot_juste = "Manqué"
			_mot_force = 0.8
		if h > _prochain_bilan and h > p.depart:
			_prochain_bilan = h + 2.0
			_concert.envoyer_bilan(p.points, p.plus_longue, p.juste(), _manquees < 8)
		if p.finie() and h > p.depart + (Morceaux.longueur(p.morceau) + 1.0) * Ambiance.TEMPS:
			_finir(p)
	_mot_force = maxf(_mot_force - delta * 1.6, 0.0)
	for i in range(_eclats.size() - 1, -1, -1):
		_eclats[i][1] += delta
		if _eclats[i][1] > 0.4:
			_eclats.remove_at(i)
	var m := _concert.musiciens()
	var ensemble := "" if m < 2 else "  ·  %d musiciens" % m
	match int(_concert.etat["mode"]):
		Concert.MORCEAU: _statut.text = String(Morceaux.LISTE[_concert.etat["morceau"]]["nom"]) + ensemble
		Concert.IMPROVISATION: _statut.text = "Improvisation" + ensemble
		_: _statut.text = "On vous fait une place…"
	if is_instance_valid(_corps):
		(_corps.get_child(0) as Control).queue_redraw()
	_gens.queue_redraw()


# --- La fin d'un morceau ------------------------------------------------------------------------------------------------------------------------

func _finir(p: JeuDeNotes) -> void:
	if not _compte_rendu.is_empty() or not p.finie():
		return
	var gain := p.recompense(_concert.musiciens() - 1)
	_compte_rendu = {"morceau": p.morceau}
	_concert.envoyer_bilan(p.points, p.plus_longue, p.juste(), true)
	chef.gagner(gain)
	_resultat = Cadre.creer(Rect2(Vector2.ZERO, PANNEAU.size), 26.0)
	_resultat.mouse_filter = Control.MOUSE_FILTER_STOP
	_resultat.teinter(Color(0.24, 0.10, 0.30, 1.0), Color(0.10, 0.04, 0.15, 1.0))
	_cadre.add_child(_resultat)
	var j := p.juste()
	_mot(_resultat, Rect2(30, 22, 568, 44), "Magnifique !" if j >= 90 else ("Bravo !" if j >= 65 else ("Joli moment !" if j >= 35 else "On recommence ?")), 32, Cadre.DORE, true)
	_mot(_resultat, Rect2(30, 68, 568, 30), Morceaux.LISTE[p.morceau]["nom"], 20, Cadre.CREME, true)
	var l := [["Justesse", "%d %%" % j], ["Notes parfaites", "%d sur %d" % [p.parfaits, p.total]], ["Plus longue série", str(p.plus_longue)], ["Points", DessinsJeu.somme(p.points)], ["Pièces d'or", "+ " + DessinsJeu.somme(gain)]]
	for i in l.size():
		_mot(_resultat, Rect2(90, 116 + i * 40, 260, 36), l[i][0], 21)
		_mot(_resultat, Rect2(350, 116 + i * 40, 190, 36), l[i][1], 23, Cadre.DORE).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var amis := Control.new()
	amis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	amis.position = Vector2(90, 330)
	amis.draw.connect(_dessiner_classement.bind(amis))
	_resultat.add_child(amis)
	_dorer(_gros(_resultat, Rect2(194, 512, 240, 52), "Continuer", _fermer_resultat, 21))


func _fermer_resultat() -> void:
	if is_instance_valid(_resultat):
		_resultat.queue_free()
	_resultat = null


func _nom_de(id: int) -> String:
	return chef.pseudo if id == chef.reseau.moi() else String(chef.reseau.joueurs.get(id, {}).get("pseudo", "Un ami"))


## Quand on a joué à plusieurs : les points de chacun.
func _dessiner_classement(c: Control) -> void:
	var l: Array = (_concert.etat["places"] as Array).filter(func(id: int) -> bool: return id != 0 and _concert.bilans.has(id))
	if l.size() < 2:
		return
	l.sort_custom(func(a: int, b: int) -> bool: return _concert.bilans[a]["points"] > _concert.bilans[b]["points"])
	for i in mini(l.size(), 5):
		var b: Dictionary = _concert.bilans[l[i]]
		var ton := Cadre.DORE if l[i] == chef.reseau.moi() else Color("9fe8d0")
		DessinsJeu.ecrire(c, Rect2(0, i * 32, 260, 30), "%d.  %s" % [i + 1, _nom_de(l[i])], 19, ton, false)
		DessinsJeu.ecrire(c, Rect2(260, i * 32, 190, 30), "%s   %d %%" % [DessinsJeu.somme(b["points"]), b["juste"]], 19, ton)


# --- Dessiner ----------------------------------------------------------------------------------------------------------------------------------------

## Improvisation : les quatre temps de la mesure et l'accord du moment.
func _dessiner_mesure(c: Control) -> void:
	var b := Ambiance.battement
	var temps := posmod(int(floorf(b)), 4)
	for k in 4:
		var fort := 1.0 - fposmod(b, 1.0) if k == temps else 0.0
		c.draw_circle(Vector2(486 + k * 30, 32), 8.0 + 3.0 * fort, Color("f3cf97", 0.28 + 0.72 * fort), true, -1.0, true)
	if _concert.etat["accomp"]:
		var k := posmod(int(floorf(b / 4.0)), 4)
		var part := fposmod(b / 4.0, 1.0)
		c.draw_rect(Rect2(36 + k * 143.0, 138, 125, 5), Color(1, 1, 1, 0.14))
		c.draw_rect(Rect2(36 + k * 143.0, 138, 125 * (1.0 - part), 5), Color("ffe2ac"))


func _dessiner_piste(c: Control) -> void:
	var p := _orchestre.partition
	if p == null:
		return
	var h := _orchestre.heure()
	var longue := Morceaux.longueur(p.morceau) * Ambiance.TEMPS
	DessinsJeu.ecrire(c, Rect2(420, 10, 178, 36), DessinsJeu.somme(p.points), 26)
	DessinsJeu.ecrire(c, Rect2(30, 48, 300, 28), "Justesse  %d %%" % p.juste(), 18, Color("d9b9d6"), false)
	DessinsJeu.ecrire(c, Rect2(420, 48, 178, 28), ("Série %d   x%s" % [p.serie, str(p.multiplicateur()).replace(".", ",")]) if p.serie > 1 else "", 18, Cadre.DORE)
	c.draw_rect(Rect2(30, 82, 568, 4), Color(1, 1, 1, 0.14))
	c.draw_rect(Rect2(30, 82, 568 * clampf((h - p.depart) / longue, 0.0, 1.0), 4), Color("f3cf97"))
	for k in 4:
		var x := COULOIR.x + k * COULOIR.y
		var tenu := _clavier.tenue(k)
		c.draw_rect(Rect2(x + 3, HAUT_PISTE, COULOIR.y - 6, LIGNE - HAUT_PISTE), Color(COULEURS[k], 0.20 if tenu else 0.08))
	# Les temps de la mesure.
	var mesure: int = Morceaux.LISTE[p.morceau]["mesure"]
	var t0 := ceili((h - p.depart) / Ambiance.TEMPS)
	for t in range(t0, t0 + 5):
		var y := _hauteur(p.depart + t * Ambiance.TEMPS - h)
		if y > HAUT_PISTE:
			c.draw_line(Vector2(COULOIR.x + 3, y), Vector2(COULOIR.x + 4 * COULOIR.y - 3, y), Color(1, 0.9, 0.8, 0.22 if posmod(t, mesure) == 0 else 0.08), 1.0)
	c.draw_line(Vector2(COULOIR.x, LIGNE), Vector2(COULOIR.x + 4 * COULOIR.y, LIGNE), Color("ffd58c"), 4.0, true)
	for k in range(p.cibles.size() - 1, -1, -1):
		var d := p.heure(k) - h
		if d > VOIR or d < -0.5 or p.etats[k] in [JeuDeNotes.PARFAIT, JeuDeNotes.BIEN]:
			continue
		var e := p.partie[p.cibles[k]]
		var y := _hauteur(d)
		var x := COULOIR.x + (float(e["l"]) + 0.5) * COULOIR.y
		var ton: Color = COULEURS[e["l"]] if p.etats[k] == JeuDeNotes.ATTEND else Color("6b5a70")
		var voile := smoothstep(VOIR, VOIR - 0.25, d) * smoothstep(-0.5, -0.15, d)
		if float(e["d"]) >= 1.5:                                    # une note longue laisse une traîne
			var haut := maxf(_hauteur(d + float(e["d"]) * Ambiance.TEMPS * 0.85), HAUT_PISTE)
			c.draw_rect(Rect2(x - 9, haut, 18, y - haut), Color(ton, 0.35 * voile))
		_dessiner_note(c, Vector2(x, y), ton, voile)
	for q in _eclats:
		var f: float = q[1] / 0.4
		var x := COULOIR.x + (float(q[0]) + 0.5) * COULOIR.y
		c.draw_arc(Vector2(x, LIGNE), 26.0 + 46.0 * f, 0, TAU, 40, Color(q[2], 1.0 - f), 5.0 * (1.0 - f) + 0.5, true)
		c.draw_circle(Vector2(x, LIGNE), 30.0 * (1.0 - f), Color(q[2], 0.5 * (1.0 - f)), true, -1.0, true)
	var suite := -1.0                                             # quand vient notre prochaine note
	for k in p.cibles.size():
		if p.etats[k] == JeuDeNotes.ATTEND:
			suite = p.heure(k) - h
			break
	if h > p.depart and suite > VOIR + 0.4:
		DessinsJeu.ecrire(c, Rect2(94, 200, 440, 40), "Écoutez l'orchestre…", 26, Color(Cadre.CREME, 0.9))
		DessinsJeu.ecrire(c, Rect2(94, 242, 440, 40), "À vous dans %d temps" % ceili(suite / Ambiance.TEMPS), 24, Cadre.DORE)
	elif h > p.depart and suite < 0.0 and p.finie():
		DessinsJeu.ecrire(c, Rect2(94, 210, 440, 40), "Le dernier accord résonne…", 26, Color(Cadre.CREME, 0.9))
	if _mot_force > 0.0:
		DessinsJeu.ecrire(c, Rect2(114, 330, 400, 44), _mot_juste, 28, Color(Cadre.DORE if _mot_juste == "Parfait !" else Cadre.CREME, minf(_mot_force * 1.5, 1.0)))
	if h < p.depart:
		var reste := ceili((p.depart - h) / Ambiance.TEMPS)
		DessinsJeu.ecrire(c, Rect2(114, 180, 400, 120), str(reste) if reste <= mesure else "Préparez-vous !", 92 if reste <= mesure else 34, Cadre.DORE)


func _hauteur(d: float) -> float:
	return LIGNE - d / VOIR * (LIGNE - HAUT_PISTE)


func _dessiner_note(c: Control, p: Vector2, ton: Color, voile: float) -> void:
	var r := Rect2(p.x - 50, p.y - 12, 100, 24)
	if _forme == null:
		_forme = StyleBoxFlat.new()
		_forme.set_corner_radius_all(12)
		_forme.set_border_width_all(2)
	_forme.bg_color = Color(ton, voile)
	_forme.border_color = Color(1.0, 0.95, 0.86, 0.9 * voile)
	c.draw_style_box(_forme, r)


var _forme: StyleBoxFlat


## En bas à gauche : qui joue de quoi.
func _dessiner_gens() -> void:
	var places: Array = _concert.etat["places"]
	var l := range(places.size()).filter(func(i: int) -> bool: return places[i] != 0)
	if l.size() < 2:
		return
	var y := 750.0 - l.size() * 32.0
	DessinsJeu.fond(_gens, Rect2(24, y - 8, 372, l.size() * 32 + 14))
	for i: int in l:
		var id: int = places[i]
		DessinsJeu.ecrire(_gens, Rect2(38, y, 150, 28), _nom_de(id), 18, Cadre.DORE if id == chef.reseau.moi() else Color("9fe8d0"), false)
		DessinsJeu.ecrire(_gens, Rect2(190, y, 110, 28), Instruments.TOUS[i]["nom"], 16, Cadre.CREME, false)
		if _concert.etat["mode"] == Concert.MORCEAU and _concert.bilans.has(id):
			DessinsJeu.ecrire(_gens, Rect2(300, y, 88, 28), DessinsJeu.somme(_concert.bilans[id]["points"]), 17)
		y += 32.0
