class_name Reseau
extends Node
## Le jeu à plusieurs : un joueur ouvre un salon, les autres le rejoignent avec un code (par Internet, grâce au relais
## LIFE) ou avec son adresse (même Wi-Fi). Huit joueurs au plus.
##
## L'hôte fait foi : les invités lui demandent (ACTIONS), il vérifie, puis il annonce à tout le monde (NOUVELLES). Rien de
## ce qui arrive n'est cru sur parole : types, nombres, noms et cadence sont contrôlés des deux côtés.
##
## Une danse à deux ne s'envoie pas image par image : l'hôte donne le lieu, le numéro de la danse et l'heure du premier
## temps ; chaque jeu calcule alors la même valse au même moment.

signal change                              # connexion ou liste des joueurs
signal rompu(pourquoi: String)
signal arrive(id: int)
signal parti(id: int, pseudo: String)
signal presente(id: int)                   # il a changé de lieu ou de personnage
signal parole(id: int, texte: String)
signal geste(id: int, nom: String, duree: float)
signal etat(id: int, v: PackedFloat32Array)
signal invitation(de: int)
signal invitation_retiree(de: int)
signal reponse(de: int, oui: bool)
signal danse_ouverte(d: Dictionary)
signal danse_fermee(numero: int, quand: float)
signal demande(de: int, jeu: String, quoi: String, valeurs: Array)     # hôte : quelqu'un joue (à l'arcade, au théâtre, au chaudron, au lac)
signal table(e: Dictionary)                # où en est un jeu, ou le concert (voir SalleDeJeux, Concert)
signal volee(de: int, v: PackedFloat32Array)      # le palet du hockey et les maillets (voir SalleDeJeux)
signal non(pourquoi: String, montant: int)

const JEU := "LIFE Grande Place"
const VERSION := 7                         # à augmenter quand les messages changent
const RELAIS := "34.58.36.40"              # le relais LIFE, le même que pour le premier jeu
const PORT_RELAIS := 7778
const PORT := 7787                         # même Wi-Fi
const PLACES := 8
const CADENCE := 1.0 / 15.0
const PATIENCE := 11.0                     # secondes pour se connecter
const PATIENCE_INVITATION := 25.0
const LIEUX: Array[String] = ["place", "lac", "arcade", "theatre", "chateau", "viperia", "psykoria"]
const LONGUEUR_NOM := 16
const LONGUEUR_TEXTE := 120

## Ce qu'un invité peut demander à l'hôte, et ce que l'hôte peut annoncer : le nom, et le type de chaque valeur.
const ACTIONS := {"bonjour": [TYPE_STRING, TYPE_INT, TYPE_DICTIONARY], "fiche": [TYPE_DICTIONARY], "dire": [TYPE_STRING], "geste": [TYPE_STRING, TYPE_FLOAT],
	"inviter": [TYPE_INT], "retirer": [], "repondre": [TYPE_INT, TYPE_BOOL, TYPE_DICTIONARY], "habitant": [TYPE_INT, TYPE_DICTIONARY], "arreter": [],
	"jouer": [TYPE_STRING, TYPE_STRING, TYPE_ARRAY]}
const NOUVELLES := {"bienvenue": [TYPE_DICTIONARY, TYPE_ARRAY], "refus": [TYPE_STRING], "arrivee": [TYPE_INT, TYPE_DICTIONARY], "depart": [TYPE_INT], "fiche": [TYPE_INT, TYPE_DICTIONARY],
	"parole": [TYPE_INT, TYPE_STRING], "geste": [TYPE_INT, TYPE_STRING, TYPE_FLOAT], "invite": [TYPE_INT], "retire": [TYPE_INT], "reponse": [TYPE_INT, TYPE_BOOL],
	"danse": [TYPE_DICTIONARY], "fin": [TYPE_INT, TYPE_FLOAT],
	"table": [TYPE_DICTIONARY], "non": [TYPE_STRING, TYPE_INT]}

var fiche := {"pseudo": "", "perso": "yuston", "lieu": "place", "lot": ""}       # la nôtre
var joueurs := {}                          # numéro -> fiche (nous compris), quand on est dans un salon
var danses := {}                           # numéro -> description de la danse
var mon_etat := Callable()                 # donne notre état (PackedFloat32Array)
var ecoute := "*"                          # adresse où l'hôte écoute (les essais restent sur la machine)
var en_musique := false                    # on joue ensemble : l'horloge ne doit pas sauter

var _relais: PairRelais
var _depuis := -1.0                        # connexion en cours
var _attente := 0.0
var _numero := 0
var _nouveaux := {}                        # hôte : arrivés qui ne se sont pas encore présentés -> heure
var _invitations := {}                     # hôte : qui invite -> [qui est invité, heure]
var _debits := {}                          # hôte : numéro -> [messages restants, heure]
var _etats := {}                           # hôte : numéro -> dernier état
var _decalage := 0.0                       # de notre horloge à celle de l'hôte
var _mesures: Array[Vector2] = []          # (aller-retour, décalage)
var _ping := 0.0
var _notre_numero := 1                      # le nôtre dans le salon, tant qu'on y est connecté


func _ready() -> void:
	multiplayer.peer_connected.connect(_pair_arrive)
	multiplayer.peer_disconnected.connect(_pair_parti)
	multiplayer.connected_to_server.connect(func() -> void: _demander.rpc_id(1, "bonjour", [JEU, VERSION, fiche]))
	multiplayer.connection_failed.connect(func() -> void: _rompre(_raison("Personne ne répond à cette adresse.")))
	multiplayer.server_disconnected.connect(func() -> void: _rompre(_raison("L'hôte a fermé le salon.")))


func _raison(sinon: String) -> String:
	return _relais.souci if _relais and _relais.souci != "" else sinon


# --- Ouvrir, rejoindre, quitter ------------------------------------------------------------------------------------------------------

func en_salon() -> bool:
	return not joueurs.is_empty()


func en_connexion() -> bool:
	return _depuis >= 0.0


func est_hote() -> bool:
	return en_salon() and multiplayer.is_server()


func moi() -> int:
	if not en_salon():
		return 1
	if multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_notre_numero = multiplayer.get_unique_id()
	return _notre_numero                        # la connexion vient de tomber : le numéro qu'on avait


## Ce qu'il faut donner aux amis : le code, ou notre adresse sur le Wi-Fi.
func acces() -> String:
	if _relais:
		return _relais.code
	return " ou ".join(adresses()) if est_hote() else ""


static func adresses() -> PackedStringArray:
	var r := PackedStringArray()
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and int(a.get_slice(".", 1)) in range(16, 32)):
			r.append(a)
	return r.slice(0, 2)


func ouvrir(par_internet: bool) -> void:
	quitter()
	if par_internet:
		_relais = PairRelais.new()
		if _relais.heberger(_adresse_relais(), PORT_RELAIS) != OK:
			_rompre("Le serveur de LIFE est injoignable.")
			return
		_brancher(_relais)
		_depuis = 0.0
	else:
		var p := ENetMultiplayerPeer.new()
		p.set_bind_ip(ecoute)
		if p.create_server(PORT, PLACES - 1) != OK:
			_rompre("Impossible d'ouvrir le salon : un autre jeu l'occupe déjà sur ce PC.")
			return
		_brancher(p)
		_installer()
	change.emit()


## `ou` : un code de salon, ou une adresse (192.168.1.20).
func rejoindre(ou: String) -> void:
	quitter()
	ou = ou.strip_edges().replace(" ", "")
	if ou.is_valid_ip_address():
		var p := ENetMultiplayerPeer.new()
		if p.create_client(ou, PORT) != OK:
			_rompre("Cette adresse ne va pas.")
			return
		_brancher(p)
	elif RegEx.create_from_string("^[A-Za-z0-9]{4,8}$").search(ou):
		_relais = PairRelais.new()
		if _relais.rejoindre(_adresse_relais(), PORT_RELAIS, ou.to_upper()) != OK:
			_rompre("Le serveur de LIFE est injoignable.")
			return
		_brancher(_relais)
	else:
		_rompre("Entrez les 5 caractères du code, ou l'adresse de l'hôte.")
		return
	_depuis = 0.0
	change.emit()


func _brancher(p: MultiplayerPeer) -> void:
	(multiplayer as SceneMultiplayer).server_relay = false                # les invités ne se parlent que par l'hôte
	multiplayer.multiplayer_peer = p


static func _adresse_relais() -> String:
	var o := OS.get_cmdline_user_args()
	var i := o.find("--relais")
	return o[i + 1] if i >= 0 and i + 1 < o.size() else RELAIS


## L'hôte s'installe dans son propre salon.
func _installer() -> void:
	_depuis = -1.0
	joueurs = {1: fiche.duplicate()}
	_decalage = 0.0
	change.emit()


func quitter() -> void:
	var y_etait := en_salon() or en_connexion()
	var nous := moi()                           # avant de fermer : ensuite, on redevient le numéro 1
	_depuis = -1.0
	if multiplayer.multiplayer_peer and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_relais = null
	var autres := joueurs.duplicate()
	autres.erase(nous)
	joueurs.clear()
	danses.clear()
	for t: Dictionary in [_nouveaux, _invitations, _debits, _etats]:
		t.clear()
	_mesures.clear()
	for id: int in autres:
		parti.emit(id, autres[id]["pseudo"])
	if y_etait:
		change.emit()


func _rompre(pourquoi: String) -> void:
	quitter()
	rompu.emit(pourquoi)


func _process(delta: float) -> void:
	if _relais and _relais._get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		_rompre(_raison("La connexion est perdue."))
		return
	if _depuis >= 0.0:
		_depuis += delta
		if _relais and _relais._is_server() and _relais._get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			_installer()
		elif _depuis > PATIENCE:
			_rompre("Pas de réponse : le code est peut-être celui d'un autre jeu, ou l'hôte est parti.")
		return
	if not en_salon():
		return
	_attente -= delta
	if _attente <= 0.0:
		_attente = CADENCE
		_envoyer_etats()
	if est_hote():
		_surveiller()
	else:
		_ping -= delta
		if _ping <= 0.0:
			_ping = 0.2 if _mesures.size() < 14 else 2.0          # la réponse la plus rapide est la plus juste : il en faut beaucoup
			_quelle_heure.rpc_id(1, _ici())


# --- Horloge commune --------------------------------------------------------------------------------------------------------------------

static func _ici() -> float:
	return Time.get_ticks_usec() / 1000000.0


## L'heure de l'hôte, la même chez tous.
func heure() -> float:
	return _ici() + _decalage


@rpc("any_peer", "call_remote", "unreliable", 1)
func _quelle_heure(t: float) -> void:
	var de := multiplayer.get_remote_sender_id()
	if est_hote() and joueurs.has(de) and is_finite(t):
		_voici_l_heure.rpc_id(de, t, _ici())


@rpc("authority", "call_remote", "unreliable", 1)
func _voici_l_heure(t: float, la_bas: float) -> void:
	var trajet := _ici() - t
	if not is_finite(la_bas) or trajet < 0.0 or trajet > 3.0:
		return
	_mesures.append(Vector2(trajet, la_bas + trajet * 0.5 - _ici()))
	if _mesures.size() > 20:
		_mesures.pop_front()
	var mieux := _mesures[0]
	for m in _mesures:
		if m.x < mieux.x:
			mieux = m
	# Pendant une danse ou un concert, l'heure glisse au lieu de sauter.
	_decalage = mieux.y if (danses.is_empty() and not en_musique) or absf(mieux.y - _decalage) > 0.5 else lerpf(_decalage, mieux.y, 0.25)


# --- Où est chacun -----------------------------------------------------------------------------------------------------------------------

func _envoyer_etats() -> void:
	var v: PackedFloat32Array = mon_etat.call() if mon_etat.is_valid() else PackedFloat32Array()
	if v.size() != JoueurDistant.TAILLE_ETAT:
		return
	if not est_hote():
		_mon_etat.rpc_id(1, v)
		return
	_etats[1] = v
	if joueurs.size() < 2:
		return
	var qui := PackedInt32Array()
	var tout := PackedFloat32Array()
	for id: int in _etats:
		qui.append(id)
		tout.append_array(_etats[id])
	for id: int in joueurs:
		if id != 1:
			_les_etats.rpc_id(id, qui, tout)


## Hôte : où se tient ce joueur ; à l'infini si l'on n'en sait rien.
func place_de(id: int) -> Vector3:
	var v: PackedFloat32Array = _etats.get(id, PackedFloat32Array())
	return Vector3(v[0], v[1], v[2]) if v.size() >= 3 else Vector3.INF


static func _bon_etat(v: PackedFloat32Array) -> bool:
	if v.size() != JoueurDistant.TAILLE_ETAT:
		return false
	for x in v:
		if not is_finite(x) or absf(x) > 400.0:
			return false
	return true


@rpc("any_peer", "call_remote", "unreliable_ordered", 2)
func _mon_etat(v: PackedFloat32Array) -> void:
	var de := multiplayer.get_remote_sender_id()
	if est_hote() and joueurs.has(de) and _bon_etat(v):
		_etats[de] = v
		etat.emit(de, v)


@rpc("authority", "call_remote", "unreliable_ordered", 2)
func _les_etats(qui: PackedInt32Array, tout: PackedFloat32Array) -> void:
	var n := JoueurDistant.TAILLE_ETAT
	if tout.size() != qui.size() * n or qui.size() > PLACES:
		return
	for i in qui.size():
		var v := tout.slice(i * n, (i + 1) * n)
		if qui[i] != moi() and joueurs.has(qui[i]) and _bon_etat(v):
			etat.emit(qui[i], v)


## Ce qui va très vite et peut se perdre : le palet du hockey. (Son nom la met au bout de la liste : les autres messages gardent leur numéro.)
@rpc("any_peer", "call_remote", "unreliable_ordered", 2)
func _volee(v: PackedFloat32Array) -> void:
	var de := multiplayer.get_remote_sender_id()
	if v.size() <= 16 and (de == 1 or (est_hote() and joueurs.has(de))):
		volee.emit(de, v)


func envoyer_volee(a: int, v: PackedFloat32Array) -> void:
	if en_salon() and joueurs.has(a):
		_volee.rpc_id(a, v)


# --- Demandes et nouvelles -----------------------------------------------------------------------------------------------------------------

## Demande quelque chose à l'hôte (directement si c'est nous).
func _prier(quoi: String, valeurs: Array) -> void:
	if est_hote():
		callv("_hote_" + quoi, [1] + valeurs)
	elif en_salon():
		_demander.rpc_id(1, quoi, valeurs)


@rpc("any_peer", "call_remote", "reliable")
func _demander(quoi: String, valeurs: Array) -> void:
	var de := multiplayer.get_remote_sender_id()
	if not est_hote() or not _conforme(ACTIONS, quoi, valeurs) or not _permis(de, quoi == "jouer"):
		return
	if joueurs.has(de) != (quoi == "bonjour"):
		callv("_hote_" + quoi, [de] + valeurs)


## L'hôte annonce à un joueur, ou à tous (0).
func _annoncer(a: int, quoi: String, valeurs: Array) -> void:
	var la := multiplayer.get_peers()
	for id: int in (joueurs.keys() if a == 0 else [a]):
		if id in la:
			_apprendre.rpc_id(id, quoi, valeurs)
	if a == 0 or a == 1:
		callv("_sur_" + quoi, valeurs)


@rpc("authority", "call_remote", "reliable")
func _apprendre(quoi: String, valeurs: Array) -> void:
	if _conforme(NOUVELLES, quoi, valeurs) and (en_salon() or quoi in ["bienvenue", "refus"]):
		callv("_sur_" + quoi, valeurs)


static func _conforme(modele: Dictionary, quoi: String, valeurs: Array) -> bool:
	if not modele.has(quoi):
		return false
	var types: Array = modele[quoi]
	if types.size() != valeurs.size():
		return false
	for i in types.size():
		if typeof(valeurs[i]) != types[i] or (types[i] == TYPE_FLOAT and not is_finite(valeurs[i])):
			return false
	return true


## Pas plus d'une dizaine de demandes d'affilée, puis quatre par seconde. À l'arcade, on joue bien plus vite :
## quarante d'affilée, puis douze par seconde.
func _permis(id: int, a_table := false) -> bool:
	var tous: Array = _debits.get(id, [[12.0, _ici()], [40.0, _ici()]])
	var j: Array = tous[1 if a_table else 0]
	j[0] = minf(j[0] + (_ici() - j[1]) * (12.0 if a_table else 4.0), 40.0 if a_table else 12.0)
	j[1] = _ici()
	_debits[id] = tous
	if j[0] < 1.0:
		return false
	j[0] -= 1.0
	return true


## Une fiche dont on est sûr, ou un dictionnaire vide.
static func verifier_fiche(f: Dictionary) -> Dictionary:
	var nom: Variant = f.get("pseudo")
	var perso: Variant = f.get("perso")
	var ou: Variant = f.get("lieu")
	if not (nom is String and perso is String and ou is String) or not Personnage.FICHES.has(perso) or ou not in LIEUX:
		return {}
	var lot: Variant = f.get("lot")                                        # la peluche sur son épaule
	return {"pseudo": propre(nom, LONGUEUR_NOM, "Invité"), "perso": perso, "lieu": ou, "lot": lot if lot is String and Lots.numero(lot) >= 0 else ""}


static func propre(t: String, longueur: int, sinon := "") -> String:
	var r := ""
	for c in t.left(longueur * 2):
		if c.unicode_at(0) >= 32 and c.unicode_at(0) != 127:
			r += c
	r = r.strip_edges().left(longueur)
	return r if r != "" else sinon


# --- L'hôte ------------------------------------------------------------------------------------------------------------------------------------

func _pair_arrive(id: int) -> void:
	if multiplayer.is_server():
		_nouveaux[id] = _ici()


func _pair_parti(id: int) -> void:
	if not est_hote():
		return
	for t: Dictionary in [_nouveaux, _debits, _etats, _invitations]:
		t.erase(id)
	if joueurs.has(id):
		_hote_arreter(id)
		_annoncer(0, "depart", [id])


func _surveiller() -> void:
	for id: int in _nouveaux.keys():
		if _ici() - _nouveaux[id] > 7.0:                     # il ne s'est pas présenté : ce n'est pas notre jeu
			_nouveaux.erase(id)
			multiplayer.multiplayer_peer.disconnect_peer(id)
	for de: int in _invitations.keys():
		if _ici() - _invitations[de][1] > PATIENCE_INVITATION:
			_hote_retirer(de)


func _hote_bonjour(de: int, jeu: String, version: int, f: Dictionary) -> void:
	var bonne := verifier_fiche(f)
	var non := ""
	if jeu != JEU or bonne.is_empty():
		non = "Ce salon est celui d'un autre jeu."
	elif version != VERSION:
		non = "Vous n'avez pas la même version du jeu que l'hôte : téléchargez la dernière."
	elif joueurs.size() >= PLACES:
		non = "Le salon est complet."
	_nouveaux.erase(de)
	if non != "":
		_apprendre.rpc_id(de, "refus", [non])
		await get_tree().create_timer(1.0).timeout
		if multiplayer.multiplayer_peer and de in multiplayer.get_peers():
			multiplayer.multiplayer_peer.disconnect_peer(de)
		return
	var liste := joueurs.duplicate()
	liste[de] = bonne
	_apprendre.rpc_id(de, "bienvenue", [liste, danses.values()])
	_annoncer(0, "arrivee", [de, bonne])


func _hote_fiche(de: int, f: Dictionary) -> void:
	var bonne := verifier_fiche(f)
	if not bonne.is_empty():
		if bonne["lieu"] != joueurs[de]["lieu"]:
			_hote_retirer(de)
			_hote_arreter(de)
		_annoncer(0, "fiche", [de, bonne])


func _hote_dire(de: int, texte: String) -> void:
	texte = propre(texte, LONGUEUR_TEXTE)
	if texte != "":
		_annoncer(0, "parole", [de, texte])


func _hote_geste(de: int, nom: String, duree: float) -> void:
	if (nom == "" or Geste.existe(nom)) and _danse_de(de) == 0:
		_annoncer(0, "geste", [de, nom, clampf(duree, 0.0, 60.0)])


func _hote_inviter(de: int, qui: int) -> void:
	if qui == de or not joueurs.has(qui) or joueurs[qui]["lieu"] != joueurs[de]["lieu"] or _danse_de(de) != 0:
		return
	_hote_retirer(de)
	if _danse_de(qui) != 0 or _invitations.values().any(func(i: Array) -> bool: return i[0] == qui):
		_annoncer(de, "reponse", [qui, false])               # déjà pris
		return
	_invitations[de] = [qui, _ici()]
	_annoncer(qui, "invite", [de])


func _hote_retirer(de: int) -> void:
	if _invitations.has(de):
		var qui: int = _invitations[de][0]
		_invitations.erase(de)
		_annoncer(qui, "retire", [de])


func _hote_repondre(de: int, a: int, oui: bool, ou: Dictionary) -> void:
	if not _invitations.has(a) or _invitations[a][0] != de:
		return
	_invitations.erase(a)
	var bon: bool = oui and joueurs[a]["lieu"] == joueurs[de]["lieu"] and _danse_de(a) == 0 and _danse_de(de) == 0
	_annoncer(a, "reponse", [de, bon])
	if bon:
		_ouvrir_danse(a, de, ou)


## Danser avec un habitant (son numéro dans la foule, la même chez tous).
func _hote_habitant(de: int, lequel: int, ou: Dictionary) -> void:
	var s := -1 - clampi(lequel, 0, 200)
	if _danse_de(de) == 0 and not danses.values().any(func(d: Dictionary) -> bool: return d["s"] == s and d["lieu"] == joueurs[de]["lieu"]):
		_ouvrir_danse(de, s, ou)


func _ouvrir_danse(m: int, s: int, ou: Dictionary) -> void:
	_numero += 1
	var d := {"n": _numero, "m": m, "s": s, "lieu": joueurs[m]["lieu"], "graine": randi() % 1000000}
	for c: String in ["x", "y", "z", "lacet", "rayon", "approche"]:
		var v: Variant = ou.get(c)
		if not v is float:
			return
		d[c] = v
	d["approche"] = clampf(d["approche"], 1.7, 6.0)
	d["debut"] = heure() + 1.4 + float(d["approche"])        # le temps d'accepter, puis de se placer
	if d["lieu"] == "theatre":                               # on y danse sur la musique de l'orchestre
		d["debut"] = Concert.en_mesure(d["debut"])
	if _bonne_danse(d):
		_annoncer(0, "danse", [d])


func _hote_arreter(de: int) -> void:
	var n := _danse_de(de)
	if n != 0:
		_annoncer(0, "fin", [n, maxf(heure() - float(danses[n]["debut"]) + 0.12, -1.0)])


func _danse_de(id: int) -> int:
	for n: int in danses:
		if danses[n]["m"] == id or danses[n]["s"] == id:
			return n
	return 0


static func _bonne_danse(d: Dictionary) -> bool:
	for c: String in ["n", "m", "s", "graine"]:
		if not d.get(c) is int:
			return false
	for c: String in ["x", "y", "z", "lacet", "rayon", "approche", "debut"]:
		if not d.get(c) is float or not is_finite(d[c]):
			return false
	return d.get("lieu") is String and d["lieu"] in LIEUX and absf(d["x"]) < 100.0 and absf(d["y"]) < 20.0 and absf(d["z"]) < 100.0 and d["rayon"] >= 0.8 and d["rayon"] <= 4.0


# --- Chez chacun ----------------------------------------------------------------------------------------------------------------------------------

func _sur_bienvenue(liste: Dictionary, en_cours: Array) -> void:
	if en_salon():
		return
	var bons := {}
	for id: Variant in liste:
		if id is int and liste[id] is Dictionary and bons.size() < PLACES:
			var f := verifier_fiche(liste[id])
			if not f.is_empty():
				bons[id] = f
	if not bons.has(1) or not bons.has(multiplayer.get_unique_id()):
		return
	joueurs = bons
	_depuis = -1.0
	for id: int in joueurs:
		if id != moi():
			arrive.emit(id)
	for d: Variant in en_cours:
		if d is Dictionary and _bonne_danse(d):
			_sur_danse(d)
	change.emit()


func _sur_refus(pourquoi: String) -> void:
	_rompre(propre(pourquoi, 120, "Le salon a refusé la connexion."))


func _sur_arrivee(id: int, f: Dictionary) -> void:
	f = verifier_fiche(f)
	if id != moi() and not joueurs.has(id) and joueurs.size() < PLACES and not f.is_empty():
		joueurs[id] = f
		arrive.emit(id)
		change.emit()


func _sur_depart(id: int) -> void:
	if joueurs.has(id) and id != moi():
		var nom: String = joueurs[id]["pseudo"]
		joueurs.erase(id)
		parti.emit(id, nom)
		change.emit()


func _sur_fiche(id: int, f: Dictionary) -> void:
	f = verifier_fiche(f)
	if joueurs.has(id) and not f.is_empty():
		joueurs[id] = f
		presente.emit(id)
		change.emit()


func _sur_parole(id: int, texte: String) -> void:
	if joueurs.has(id) and id != moi():
		parole.emit(id, propre(texte, LONGUEUR_TEXTE, "…"))


func _sur_geste(id: int, nom: String, duree: float) -> void:
	if joueurs.has(id) and id != moi() and (nom == "" or Geste.existe(nom)):
		geste.emit(id, nom, clampf(duree, 0.0, 60.0))


func _sur_invite(de: int) -> void:
	if joueurs.has(de):
		invitation.emit(de)


func _sur_retire(de: int) -> void:
	invitation_retiree.emit(de)


func _sur_reponse(de: int, oui: bool) -> void:
	reponse.emit(de, oui)


func _sur_danse(d: Dictionary) -> void:
	if _bonne_danse(d) and joueurs.has(d["m"]) and (d["s"] < 0 or joueurs.has(d["s"])):
		danses[d["n"]] = d
		danse_ouverte.emit(d)


func _sur_fin(n: int, quand: float) -> void:
	if danses.erase(n):
		danse_fermee.emit(n, quand)


# --- Ce que Jeu demande ------------------------------------------------------------------------------------------------------------------------------

## Notre nom, notre personnage ou notre lieu a changé.
func se_presenter(f: Dictionary) -> void:
	fiche = verifier_fiche(f)
	if en_salon() and joueurs.get(moi()) != fiche:
		_prier("fiche", [fiche])


func dire(texte: String) -> void:
	_prier("dire", [texte])


func faire(nom: String, duree: float) -> void:
	_prier("geste", [nom, duree])


func inviter(qui: int) -> void:
	_prier("inviter", [qui])


func retirer_invitation() -> void:
	_prier("retirer", [])


## `ou` : x, y, z, lacet, rayon, approche.
func repondre(a: int, oui: bool, ou := {}) -> void:
	_prier("repondre", [a, oui, ou])


func danser_avec_habitant(lequel: int, ou: Dictionary) -> void:
	_prier("habitant", [lequel, ou])


func arreter_danse() -> void:
	_prier("arreter", [])


# --- Les jeux de l'arcade (voir SalleDeJeux), la scène du théâtre (voir Concert), le chaudron, la pêche ---------------------------------------------------------------------------------------------------------

func jouer(jeu: String, quoi: String, valeurs: Array) -> void:
	_prier("jouer", [jeu, quoi, valeurs])


func _hote_jouer(de: int, jeu: String, quoi: String, valeurs: Array) -> void:
	demande.emit(de, jeu, quoi, valeurs)


func montrer_table(a: int, e: Dictionary) -> void:
	_annoncer(a, "table", [e])


func dire_non(a: int, pourquoi: String, montant: int) -> void:
	_annoncer(a, "non", [pourquoi, montant])


func _sur_table(e: Dictionary) -> void:
	table.emit(e)


func _sur_non(pourquoi: String, montant: int) -> void:
	non.emit(propre(pourquoi, 120, "Ce n'est pas possible."), clampi(montant, 0, 1000000))
