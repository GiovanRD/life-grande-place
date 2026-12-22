class_name Orchestre
extends Node
## Fait vivre la scène du Théâtre des Ailes : chaque instrument, tenu par un habitant, un ami ou le joueur, joue sa partie
## au bon moment (le son), son musicien fait les gestes, et les lumières suivent. AuTheatre le crée en arrivant.

const AVANT := 1.1                         # secondes de musique que les musiciens voient venir
const BOEUF_JOUE: Array[int] = [Instruments.PIANO, Instruments.BATTERIE, Instruments.CONTREBASSE, Instruments.GUITARE]     # l'accompagnement
const RETARD_LIBRE := 0.28                 # sans accompagnement, une note d'ami s'entend tant de secondes plus tard

signal temps_fort(temps: int)              # un temps de la musique vient de tomber

var jeu: Jeu
var theatre: Theatre
var concert: Concert
var voix: Array[Voix] = []
var musiciens: Array[Musicien] = []
var etincelles := Etincelles.new()
var partition: JeuDeNotes                  # la partie du joueur, pendant un morceau
var pret := false                          # le joueur est en place, l'instrument en main

var _qui: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
var _joue: Array[Node3D] = [null, null, null, null, null, null, null, null]     # qui fait les gestes en ce moment
var _cle := ""                             # le morceau en cours : quand il change, on repart de zéro
var _vus := PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0])
var _entendus := PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0])
var _recues: Array[Array] = []             # notes d'amis à venir : [heure, instrument, note, force]
var _battement := 0
var _applaudi := ""
var _clic: AudioStreamPlayer
var _public: AudioStreamPlayer


static func creer(j: Jeu) -> Orchestre:
	var o := Orchestre.new()
	o.jeu = j
	o.concert = j.concert
	o.theatre = j.lieu as Theatre
	return o


func _ready() -> void:
	add_child(etincelles)
	for i in Instruments.TOUS.size():
		var v := Voix.creer(i)
		voix.append(v)
		add_child(v)
		musiciens.append(Musicien.creer(i))
	_clic = AudioStreamPlayer.new()
	_clic.stream = Sonorites.note("divers", 0)[0]
	_clic.volume_db = -12.0
	add_child(_clic)
	_public = AudioStreamPlayer.new()
	_public.stream = Sonorites.note("divers", 1)[0]
	_public.volume_db = -60.0
	add_child(_public)
	concert.notes.connect(_recevoir)


func heure() -> float:
	return jeu.reseau.heure()


# --- Qui joue --------------------------------------------------------------------------------------------------------------------------------

## Celui qui tient l'instrument et qui est en place, ou null : [corps, geste].
func _interprete(i: int) -> Array:
	var id: int = concert.etat["places"][i]
	if id == 0:
		var h: Habitant = jeu.foule.musiciens.get(i)
		return [h, h.geste] if h and h.chez_lui() and h.occupe <= 0.0 else []
	if id == jeu.reseau.moi():
		return [jeu.joueur, jeu.joueur.perso.geste] if pret else []
	var a: JoueurDistant = jeu.amis.get(id)
	return [a, a.perso.geste] if a and a.visible and a.danse == null and a.position.distance_to(Instruments.pose(i).origin) < 0.45 else []


func _placer(delta: float) -> void:
	for i in _qui.size():
		var id: int = concert.etat["places"][i]
		if id != _qui[i]:
			_changer_de_mains(i, id)
		var q := _interprete(i)
		var corps: Node3D = q[0] if not q.is_empty() else null
		if corps != _joue[i]:
			_lacher(i)
			_joue[i] = corps
			_vus[i] = -1
			musiciens[i].oublier()
		if corps == null:
			continue
		var ou := Instruments.pose(i)
		if corps is Habitant:                                   # il finit de se placer exactement devant son instrument
			var f := 1.0 - exp(-delta * 4.0)
			corps.position = corps.position.lerp(ou.origin, f)
			corps.rotation.y = lerp_angle(corps.rotation.y, Instruments.lacet(ou), f)
		musiciens[i].jouer(heure(), delta, q[1])
		theatre.orchestre[i].tenir(musiciens[i].objets)


func _lacher(i: int) -> void:
	var avant := _joue[i]
	if is_instance_valid(avant) and avant != jeu.joueur:
		var g: Geste = (avant as Habitant).geste if avant is Habitant else (avant as JoueurDistant).perso.geste
		if g.mene():
			g.arreter()
	_joue[i] = null


## L'instrument change de mains : l'habitant laisse sa place, ou la reprend.
func _changer_de_mains(i: int, id: int) -> void:
	_lacher(i)
	voix[i].se_taire()
	musiciens[i].oublier()
	var h: Habitant = jeu.foule.musiciens.get(i)
	if h and (id == 0) != (_qui[i] == 0):
		var t := Instruments.pose(i) if id == 0 else Instruments.sur_scene(Instruments.TOUS[i]["attend"])
		h.demenager(t.origin, Instruments.lacet(t))
	_qui[i] = id


# --- La musique --------------------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	var h := heure()
	var mode: int = concert.etat["mode"]
	var suite := concert.en_cours(h)
	var morceau: int = suite[0] if not suite.is_empty() else -1
	var depart: float = suite[1] if not suite.is_empty() else 0.0
	var cle := "%d %.2f" % [morceau, depart] if morceau >= 0 else ("boeuf" if mode == Concert.IMPROVISATION and concert.etat["accomp"] else "")
	if cle != _cle:
		_cle = cle
		_vus.fill(-1)
		_entendus.fill(-1)
		for i in voix.size():
			voix[i].se_taire()
			musiciens[i].oublier()
	if cle != "":
		for i in voix.size():
			_derouler(i, h, morceau, depart)
	_jouer_les_recues(h)
	_placer(delta)
	_battre(h, morceau, depart, cle)
	var fini := cle != "" and morceau >= 0 and h > depart + (Morceaux.longueur(morceau) + 0.5) * Ambiance.TEMPS
	if fini and _applaudi != cle:
		_applaudi = cle
		applaudir(6.5)
	if _public.playing:
		_public.volume_db = move_toward(_public.volume_db, -11.0 if _bravo > 0.0 else -60.0, delta * (60.0 if _bravo > 0.0 else 16.0))
		_bravo -= delta
		if _public.volume_db <= -59.0 and _bravo <= 0.0:
			_public.stop()


## Annonce à chacun ce qui vient, et lance les sons à l'heure.
func _derouler(i: int, h: float, morceau: int, depart: float) -> void:
	var libre: bool = concert.etat["places"][i] == 0
	var a_moi: bool = concert.etat["places"][i] == jeu.reseau.moi()
	if morceau < 0 and (not libre or i not in BOEUF_JOUE):      # en improvisation, chacun joue ce qu'il veut
		return
	var p := Morceaux.partie(morceau, Instruments.TOUS[i]["id"])
	if p.is_empty():
		return
	var tour := 0.0
	if morceau < 0:                                             # la grille tourne sur l'horloge commune
		var duree := Morceaux.GRILLE * Ambiance.TEMPS
		depart = floorf(h / duree) * duree
		tour = duree
	for quoi in 2:                                              # 0 : ce que voit le musicien ; 1 : ce qu'on entend
		var rangs := _vus if quoi == 0 else _entendus
		var avance := AVANT if quoi == 0 else Voix.PREAVIS
		var k := rangs[i]
		if k < 0:                                                  # on prend la musique en route
			k = 0
			while k < p.size() and depart + float(p[k]["t"]) * Ambiance.TEMPS < h - 0.02:
				k += 1
			if tour > 0.0:
				k += p.size() * int(floorf(h / tour))
		while true:
			var e: Dictionary
			var t: float
			if tour > 0.0:
				e = p[k % p.size()]
				t = (floorf(k / float(p.size())) * Morceaux.GRILLE + float(e["t"])) * Ambiance.TEMPS
			elif k < p.size():
				e = p[k]
				t = depart + float(e["t"]) * Ambiance.TEMPS
			else:
				break
			if t > h + avance:
				break
			if quoi == 0:
				musiciens[i].prevoir(t, e["n"], e["v"], float(e["d"]) * Ambiance.TEMPS)
			elif _s_entend(i, k, libre, a_moi):
				voix[i].niveau = 0.0 if a_moi else (-3.0 if pret else 0.0)
				voix[i].jouer(e["n"], float(e["v"]) * (0.8 if morceau < 0 else 1.0), t - h, float(e["d"]) * Ambiance.TEMPS)
				etincelles.lancer(i, e["n"][-1], not libre)
			k += 1
		rangs[i] = k
		if quoi == 0:
			_vus = rangs
		else:
			_entendus = rangs


## Les notes que le joueur doit jouer lui-même ne sonnent que s'il les joue.
func _s_entend(i: int, k: int, libre: bool, a_moi: bool) -> bool:
	if libre:
		var m: Habitant = jeu.foule.musiciens.get(i)
		return m == null or _joue[i] == m
	if a_moi:
		return partition == null or partition.cibles.find(k) < 0
	return concert.bilans.get(concert.etat["places"][i], {}).get("tient", true)


## Le joueur joue ces notes, tout de suite. `duree` INF : jusqu'à ce qu'il lâche.
func frapper(notes: Array, force: float, duree := INF) -> void:
	var i := concert.mon_instrument()
	if i < 0:
		return
	voix[i].niveau = 1.5
	voix[i].jouer(notes, force, 0.0, duree)
	etincelles.lancer(i, notes[-1], true)
	if partition == null:
		musiciens[i].prevoir(heure(), notes, force, minf(duree, 1.2))
		theatre.battre(0.22 * force)


func lacher(note: int) -> void:
	var i := concert.mon_instrument()
	if i >= 0:
		voix[i].lacher(note)


# --- Les amis qui improvisent --------------------------------------------------------------------------------------------------------------------

func _recevoir(_de: int, i: int, liste: Array) -> void:
	var retard: float = Ambiance.TEMPS if concert.etat["accomp"] else RETARD_LIBRE
	var h := heure()
	for k in range(0, liste.size(), 3):
		var t: float = float(liste[k]) + retard
		if absf(t - h) < 3.0 and _recues.size() < 300:
			_recues.append([maxf(t, h), i, liste[k + 1], clampf(liste[k + 2], 0.0, 1.0), false])


func _jouer_les_recues(h: float) -> void:
	for k in range(_recues.size() - 1, -1, -1):
		var r := _recues[k]
		var i: int = r[1]
		if not r[4] and r[3] > 0.0:                                # le musicien se prépare
			r[4] = true
			musiciens[i].prevoir(r[0], [r[2]], r[3], 0.6)
		if r[0] <= h + Voix.PREAVIS:
			_recues.remove_at(k)
			if r[3] > 0.0:
				voix[i].niveau = -2.0
				voix[i].jouer([r[2]], r[3], r[0] - h, 6.0)
				etincelles.lancer(i, r[2], true)
			else:
				voix[i].lacher(r[2])


# --- La mesure, les lumières, le public --------------------------------------------------------------------------------------------------------------

func _battre(h: float, morceau: int, depart: float, cle: String) -> void:
	Ambiance.battement = (h - depart) / Ambiance.TEMPS if morceau >= 0 else h / Ambiance.TEMPS
	theatre.animer_scene(cle != "")
	var b := int(floorf(Ambiance.battement))
	if b == _battement:
		return
	_battement = b
	temps_fort.emit(b)
	if cle == "":
		return
	var mesure: int = Morceaux.LISTE[morceau]["mesure"] if morceau >= 0 else 4
	if b >= 0 and (morceau < 0 or b < Morceaux.longueur(morceau)):
		theatre.battre(0.55 if posmod(b, mesure) == 0 else 0.20)
	elif morceau >= 0 and b < 0 and b >= -mesure:               # deux baguettes donnent le départ
		_clic.play(Sonorites.AVANCE)


var _bravo := 0.0

## Le public applaudit.
func applaudir(duree: float) -> void:
	_bravo = duree
	if not _public.playing:
		_public.volume_db = -36.0
		_public.play()
	jeu.foule.applaudir(duree)


func partir() -> void:
	for i in _joue.size():
		_lacher(i)
