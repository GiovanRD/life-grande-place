class_name AuCasino
extends Node
## Le joueur au Casino LIFE : lui propose la table ou la machine la plus proche, l'y installe, ouvre l'écran du jeu, fait
## parler le croupier et anime toutes les tables. Jeu le crée en entrant au casino et le retire en sortant.
##
## Les parties, elles, sont tenues par Croupier : quitter le casino ne les arrête pas pour les autres.

const PROCHE := 1.5                        # à quelle distance du bord d'une table on propose d'y jouer
const NOMS := {"blackjack": "au blackjack", "roulette": "à la roulette", "baccara": "au baccara", "des": "aux trois dés", "poker": "au poker", "roue": "à la roue de la fortune"}

var jeu: Jeu
var casino: Casino
var vivantes := {}                         # jeu -> TableVivante
var table := ""                            # où l'on joue, ou vers où l'on va
var machine := -1
var installe := false
var ecran: EcranJeu
var machines: MachinesASous

var _place := -1
var _choix := ""                           # ce que le bouton propose : un jeu, ou « machine 3 »
var _temps := 0.0
var _demande := 0.0                        # on a demandé une place : on attend la réponse
var _phase := -1


static func creer(j: Jeu) -> AuCasino:
	var a := AuCasino.new()
	a.jeu = j
	a.casino = j.lieu as Casino
	return a


func _ready() -> void:
	for t in PlanCasino.TABLES:
		var v := TableVivante.creer(t, casino, jeu.reseau.heure)
		v.joueur = jeu.joueur
		v.moi = jeu.reseau.moi
		v.croupier = jeu.foule.croupiers.get(t["jeu"])
		vivantes[t["jeu"]] = v
		casino.add_child(v)
		v.bruit.connect(_bruit)
		v.montrer(jeu.croupier.etats.get(t["jeu"], {}))
	machines = MachinesASous.new()
	machines.au = self
	add_child(machines)
	jeu.croupier.change.connect(_table_change)
	jeu.croupier.refus.connect(_refuse)
	jeu.croupier.compte.connect(_compte)


## On s'en va : on se lève, et les bruits s'arrêtent.
func partir() -> void:
	quitter()
	jeu.interface.proposer("")
	jeu.croupier.change.disconnect(_table_change)
	jeu.croupier.refus.disconnect(_refuse)
	jeu.croupier.compte.disconnect(_compte)


func occupe() -> bool:
	return table != "" or machine >= 0


func _bruit(nom: String, ou: Vector3) -> void:
	var d := ou.distance_to(jeu.joueur.position)
	if d < 9.0:
		jeu.ambiance.bruit(nom, -d * 2.4)


# --- Ce qu'on propose -------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	var j := jeu.joueur
	if occupe():
		if installe:
			if not j.a_table():                             # quelque chose l'a fait se lever
				quitter()
		elif j.a_table():
			_arriver()
		elif not j.en_route():
			table = ""
			machine = -1
		return
	_temps -= delta
	if _temps > 0.0:
		return
	_temps = 0.15
	_choix = _le_plus_proche() if j.libre and j.danse == null and not j.assis and jeu.accueil == null else ""
	var texte := ""
	if _choix.begins_with("machine"):
		texte = "Jouer à la machine à sous  (G)"
	elif _choix != "":
		texte = "Jouer %s  (G)" % NOMS[_choix]
	jeu.interface.proposer(texte)


## La table ou la machine près de laquelle on se trouve.
func _le_plus_proche() -> String:
	var p := Vector2(jeu.joueur.position.x, jeu.joueur.position.z)
	var mieux := PROCHE
	var r := ""
	for t in PlanCasino.TABLES:
		var q := (p - Vector2(t["x"], t["z"])).rotated(PlanCasino.lacet_table(t))
		var d := q.length() - PlanCasino.bord_table(t, atan2(q.x, q.y)).length() - (1.0 if t["jeu"] == "roue" else 0.0)
		if d < mieux:
			mieux = d
			r = t["jeu"]
	for i in PlanCasino.MACHINES.size():
		if machines.prise(i):
			continue
		var m := PlanCasino.MACHINES[i]
		var devant := Vector2(m.x, m.y) + Vector2(sin(deg_to_rad(m.z)), cos(deg_to_rad(m.z))) * 0.9
		var d := p.distance_to(devant)
		if d < minf(mieux, 1.1):
			mieux = d
			r = "machine %d" % i
	return r


# --- S'installer, se lever ---------------------------------------------------------------------------------------------------------------

## Le joueur accepte ce qu'on lui propose.
func jouer() -> void:
	if occupe() or _choix == "" or not jeu.joueur.libre or jeu.joueur.danse:
		return
	jeu.interface.proposer("")
	if _choix.begins_with("machine"):
		aller_a_la_machine(int(_choix.get_slice(" ", 1)))
	else:
		aller_a(_choix)


## Va s'installer à cette table, à la place libre la plus proche. Faux si elle est complète.
func aller_a(quel: String, voulue := -1) -> bool:
	quitter()
	var t := PlanCasino.table(quel)
	var libre := voulue
	var mieux := INF
	if libre < 0:
		for i in (t["places"] as Array).size():
			var q := PlanCasino.autour(t, float(t["places"][i]))
			var p := Vector3(q.x, 0, q.y)
			var d := p.distance_to(jeu.joueur.position)
			if d < mieux and not _prise(quel, i, p):
				mieux = d
				libre = i
	if libre < 0:
		jeu.interface.annoncer("Cette table est complète pour l'instant.")
		return false
	jeu.interface.proposer("")
	table = quel
	_place = libre
	var q := PlanCasino.autour(t, float(t["places"][libre]))
	jeu.joueur.s_installer(Vector3(q.x, 0, q.y), deg_to_rad(q.z), t.get("debout", false), vue_de(t, libre))
	return true


func _prise(quel: String, i: int, p: Vector3) -> bool:
	var e: Dictionary = jeu.croupier.etats.get(quel, {})
	if not e.is_empty() and not (e["places"][i] as Dictionary).is_empty():       # un ami, ou un habitant au poker
		return true
	return jeu.amis.values().any(func(a: JoueurDistant) -> bool: return a.visible and a.position.distance_to(p) < 0.5) or jeu.foule.proche(p, 0.5) != null


func aller_a_la_machine(i: int) -> void:
	quitter()
	jeu.interface.proposer("")
	machine = i
	var m := PlanCasino.MACHINES[i]
	var a := deg_to_rad(m.z)
	var b := Basis(Vector3.UP, a)
	var o := Vector3(m.x, 0, m.y)
	jeu.joueur.s_installer(o + b * Vector3(-0.30, 0, 0.92), a + PI, true, {"oeil": o + b * Vector3(0.62, 1.72, 1.72), "cible": o + b * Vector3(0.52, 1.34, 0.0)})


## La caméra d'une place : derrière le joueur et au-dessus, la table à gauche de l'écran, le panneau de jeu à droite.
static func vue_de(t: Dictionary, i: int) -> Dictionary:
	var q := PlanCasino.autour(t, float(t["places"][i]))
	var a := deg_to_rad(q.z)
	var devant := Vector3(sin(a), 0, cos(a))
	var droite := Vector3(-devant.z, 0, devant.x)
	var p := Vector3(q.x, 0, q.y)
	var c := Vector3(t["x"], PlanCasino.TABLE_H, t["z"])
	if t["jeu"] == "roue":
		var oeil := p - devant * 1.25 + droite * 0.55 + Vector3(0, 1.90, 0)
		return {"oeil": oeil, "cible": _a_gauche(oeil, Vector3(c.x, 1.50, c.z), 15.0)}
	var debout: bool = t.get("debout", false)
	var oeil := p - devant * (0.34 if debout else 0.44) + Vector3(0, 3.0 if debout else 2.52, 0)
	return {"oeil": oeil, "cible": _a_gauche(oeil, c + (p - c) * Vector3(0.10, 0, 0.10), 14.0)}


## Où regarder pour que `but` se trouve `degres` à gauche du milieu de l'image.
static func _a_gauche(oeil: Vector3, but: Vector3, degres: float) -> Vector3:
	return oeil + (but - oeil).rotated(Vector3.UP, -deg_to_rad(degres))


## Il vient de prendre place.
func _arriver() -> void:
	installe = true
	_demande = 0.0
	_phase = -1
	jeu.interface.a_table(true)
	if machine >= 0:
		ecran = machines.ouvrir(machine)
	else:
		ecran = EcranJeu.creer(self, table)
	jeu.interface.accueillir(ecran)
	if table != "" and table != "poker":
		demander_place()
	elif table == "poker":
		ecran.montrer(jeu.croupier.etats.get("poker", {}))


## Demande à l'hôte de nous compter parmi les joueurs ; `cave` : ce qu'on apporte au poker.
func demander_place(cave := 0) -> void:
	_demande = jeu.reseau.heure()
	jeu.croupier.demander(table, "asseoir", [_place, cave])


## Quitte la table ou la machine.
func quitter() -> void:
	if not occupe():
		return
	if table != "" and (_demande > 0.0 or jeu.croupier.ma_place(table) >= 0):      # même si l'hôte n'a pas encore répondu
		jeu.croupier.demander(table, "lever")
	_demande = 0.0
	machines.fermer()
	table = ""
	machine = -1
	_place = -1
	if installe:
		installe = false
		jeu.interface.a_table(false)
		if is_instance_valid(ecran):
			ecran.queue_free()
		ecran = null
	jeu.joueur.arreter_promenade()
	jeu.joueur.se_lever()


# --- Pendant la partie ----------------------------------------------------------------------------------------------------------------------

func _table_change(quel: String) -> void:
	if not vivantes.has(quel):
		return
	var e: Dictionary = jeu.croupier.etats.get(quel, {})
	(vivantes[quel] as TableVivante).montrer(e)
	if quel != table or not installe:
		return
	var i := jeu.croupier.ma_place(quel)
	if i >= 0:
		_demande = 0.0
		if i != _place:                                     # quelqu'un s'est assis juste avant nous : on a eu la chaise d'à côté
			_place = i
			var t := PlanCasino.table(quel)
			var q := PlanCasino.autour(t, float(t["places"][i]))
			jeu.joueur.changer_de_place(Vector3(q.x, 0, q.y), deg_to_rad(q.z), vue_de(t, i))
	elif _demande == 0.0 and quel != "poker":              # la partie a changé de mains (salon ouvert ou fermé) : on se rassoit
		demander_place()
	if is_instance_valid(ecran):
		ecran.montrer(e)
	_faire_parler(e)


func _refuse(pourquoi: String) -> void:
	jeu.interface.annoncer(pourquoi)
	if installe and table != "" and _demande > 0.0:
		_demande = 0.0
		if table != "poker" or pourquoi.contains("complète"):
			quitter()


func _compte(pieces: int, motif: String, quel: String) -> void:
	if motif == "gain" and pieces > 0 and quel == table:
		jeu.ambiance.bruit("gain")


## Le croupier accompagne la partie de la voix et du geste.
func _faire_parler(e: Dictionary) -> void:
	if e.is_empty() or e["phase"] == _phase:
		return
	var avant := _phase
	_phase = e["phase"]
	var c: Habitant = jeu.foule.croupiers.get(table)
	if c == null or avant < 0:
		return
	var texte := ""
	match table:
		"poker":
			texte = {PartiePoker.PREFLOP: "Les cartes sont servies.", PartiePoker.FLOP: "Le flop.", PartiePoker.TOURNANT: "Le tournant.", PartiePoker.RIVIERE: "La rivière.", PartiePoker.ABATTAGE: _vainqueur(e)}.get(_phase, "")
		"blackjack":
			texte = {PartieBlackjack.TOURS: "Les jeux sont faits.", PartieBlackjack.RESULTAT: _points_du_croupier(e)}.get(_phase, "")
		_:
			if _phase == PartieTirage.TIRAGE:
				texte = {"roulette": "Rien ne va plus !", "baccara": "Les cartes, s'il vous plaît.", "des": "Les dés roulent !", "roue": "Et la roue tourne !"}[table]
				if table == "roulette":
					jeu.ambiance.bruit("bille")
			elif _phase == PartieTirage.RESULTAT:
				texte = EcranJeu.resultat(table, e["tirage"]) + " !"
			else:
				texte = "Faites vos jeux !"
	if texte != "":
		jeu.interface.bulle(c, texte, 1.95, 3.2)
		c.repondre(jeu.joueur.position, "parler", 1.8)


static func _points_du_croupier(e: Dictionary) -> String:
	var n := Regles.points_21(e["croupier"]).x
	return "%d : la banque saute !" % n if n > 21 else ("Blackjack pour la banque." if Regles.est_blackjack(e["croupier"]) else "%d pour la banque." % n)


static func _vainqueur(e: Dictionary) -> String:
	var noms: Array[String] = []
	var main := ""
	for p: Dictionary in e["places"]:
		if not p.is_empty() and int(p["gain"]) > 0 and int(p["gain"]) >= int(p["total"]):
			noms.append(p["nom"])
			main = p["main"]
	if noms.is_empty():
		return "Le pot est partagé."
	return " et ".join(noms) + (" remportent" if noms.size() > 1 else " remporte") + " le pot" + (" : " + main.to_lower() if main != "" else "") + "."
