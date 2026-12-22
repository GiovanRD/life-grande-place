extends SceneTree
## Vérifie les jeux du casino par le calcul, sans écran ni réseau :
##   outils\tester.ps1 -Script res://outils/essai_jeux.gd
## Règles (cartes, gains, partage des pots), retour de chaque jeu, puis des milliers de manches jouées au hasard en
## comptant toutes les pièces : aucune ne doit apparaître ni disparaître.

var _bon := 0
var _rate := 0
var _t := 0.0                         # l'horloge des parties d'essai


func _initialize() -> void:
	_tout.call_deferred()


func _verifier(vrai: bool, quoi: String) -> void:
	if vrai:
		_bon += 1
	else:
		_rate += 1
		printerr("RATÉ : ", quoi)


func _tout() -> void:
	_cartes()
	_retours()
	_tirages()
	_blackjack()
	_poker()
	print("%d vérifications bonnes, %d ratées" % [_bon, _rate])
	quit(1 if _rate else 0)


## « Ac 10p » : as de cœur, dix de pique (p pique, c cœur, k carreau, t trèfle).
func _main(t: String) -> Array:
	var r := []
	for m in t.split(" ", false):
		r.append(Regles.RANGS.find(m.left(-1)) + 13 * "pckt".find(m.right(1)))
	return r


func _cartes() -> void:
	_verifier(Regles.points_21(_main("Ap Rc")) == Vector2i(21, 1), "as et roi font 21")
	_verifier(Regles.points_21(_main("Ap Ac 9k")).x == 21, "deux as et neuf font 21")
	_verifier(Regles.points_21(_main("Ap 9c 5k")).x == 15, "l'as redevient un")
	_verifier(Regles.rapport_21(_main("Ap Rc"), _main("10p 9c")) == 2.5, "le blackjack paie 3 pour 2")
	_verifier(Regles.rapport_21(_main("Ap Rc"), _main("Ak Dt")) == 1.0, "deux blackjacks : égalité")
	_verifier(Regles.rapport_21(_main("Ap Rc"), _main("10p 9c"), true) == 2.0, "main partagée : 21 simple")
	_verifier(Regles.rapport_21(_main("10p 5c 9k"), _main("10p 6c 9t")) == 0.0, "qui saute perd, même si le croupier saute")
	var mains := ["Rp Vc 9k 7t 4p 3c 2k", "Rp Rc 9k 7t 4p 3c 2k", "Rp Rc 9k 9t 4p 3c 2k", "Rp Rc Rk 7t 4p 3c 2k", "Ap 2c 3k 4t 5p Rc 9k", "9p 8c 7k 6t 5p Ac 2k", "Ap 9p 7p 4p 2p Rc Dk", "Rp Rc Rk 7t 7p 3c 2k", "7p 7c 7k 7t Ap 3c 2k", "9c 8c 7c 6c 5c Ap Ak", "Ac Rc Dc Vc 10c 2p 3k"]
	var noms := ["Carte haute", "Paire", "Deux paires", "Brelan", "Suite", "Suite", "Couleur", "Full", "Carré", "Quinte flush", "Quinte flush"]
	var avant := -1
	for i in mains.size():
		var f := Regles.force_poker(_main(mains[i]))
		_verifier(Regles.nom_poker(f) == noms[i], "%s : %s et non %s" % [mains[i], noms[i], Regles.nom_poker(f)])
		_verifier(f > avant, mains[i] + " bat la précédente")
		avant = f
	_verifier(Regles.force_poker(_main("Ap Ac 9k 7t 4p")) > Regles.force_poker(_main("Ak At 8k 7c 4c")), "l'accompagnement départage")
	_verifier(Regles.force_poker(_main("Ap Ac 9k 7t 4p 3c 2k")) == Regles.force_poker(_main("Ak At 9c 7c 4c 3t 2p")), "mains égales")
	_verifier(Regles.partager([100, 100, 50], [5, 3, 9]) == ([100, 0, 150] as Array[int]), "pot à part : " + str(Regles.partager([100, 100, 50], [5, 3, 9])))
	_verifier(Regles.partager([100, 40, 100], [5, -1, 5]) == ([120, 0, 120] as Array[int]), "partage égal avec un joueur couché")
	_verifier(Regles.partager([30, 200], [9, 1]) == ([60, 170] as Array[int]), "la mise en trop est rendue")


func _retours() -> void:
	var somme := 0.0
	var pire := 1.0
	for c in Regles.CASES_ROULETTE:
		somme = 0.0
		for n in 37:
			somme += Regles.rapport_roulette(c, n) / 37.0
		_verifier(absf(somme - 36.0 / 37.0) < 0.0001, "roulette, %s : %.4f" % [Regles.nom_case_roulette(c), somme])
	for c in Regles.CASES_DES:
		somme = 0.0
		for i in 216:
			somme += Regles.rapport_des(c, [i % 6 + 1, i / 6 % 6 + 1, i / 36 + 1]) / 216.0
		pire = minf(pire, somme)
		_verifier(somme > 0.80 and somme < 1.0, "dés, %s : %.4f" % [Regles.nom_case_des(c), somme])
	print("trois dés : au pire %.3f" % pire)
	for c in Regles.GAINS_ROUE.size():
		somme = 0.0
		for i in Regles.SECTEURS.size():
			somme += Regles.rapport_roue(c, i) / Regles.SECTEURS.size()
		_verifier(absf(somme - 1.0) < 0.0001, "roue, %s : %.4f" % [Regles.NOMS_ROUE[c], somme])
	var m := Regles.retour_machine()
	print("machine à sous : %.4f" % m)
	_verifier(m > 0.92 and m < 0.98, "la machine rend %.4f" % m)
	var alea := RandomNumberGenerator.new()
	alea.seed = 5
	var g := [0.0, 0.0, 0.0, 0.0, 0.0]
	var n := 12000
	for i in n:
		var t := Regles.manche_baccara(alea)
		for c in 5:
			g[c] += Regles.rapport_baccara(c, t[0], t[1]) / n
	print("baccara : ", g.map(func(x: float) -> float: return snappedf(x, 0.001)))
	_verifier(absf(g[0] - 0.988) < 0.03 and absf(g[1] - 0.989) < 0.03, "baccara proche de la théorie")


func _partie(p: Partie, jeu: String, places: int) -> Partie:
	p.preparer(jeu, places, func() -> float: return _t)
	p.alea.seed = 42
	return p


## Cinq manches de chaque jeu à tirage, à deux joueurs, avec un départ en plein tirage.
func _tirages() -> void:
	for jeu: String in ["roulette", "baccara", "des", "roue"]:
		var p := _partie(PartieTirage.new(), jeu, (PlanCasino.table(jeu)["places"] as Array).size()) as PartieTirage
		var bourse := {1: 100000, 2: 100000}
		p.compte.connect(func(id: int, n: int, _m: String) -> void: bourse[id] += n)
		_verifier(p.asseoir(1, "A", "yuston", 0, 0) == "" and p.asseoir(2, "B", "niham", 0, 0) == "" and p.place_de(2) == 1, jeu + " : la place prise en donne une autre")
		_verifier(p.agir(1, "miser", [999, 50]) != "" and p.agir(1, "miser", [0, 5]) != "" and p.agir(1, "miser", [0, 6000]) != "" and p.agir(9, "miser", [0, 50]) != "", jeu + " : mises refusées")
		var attendu := {1: 100000, 2: 100000}
		for k in 40:
			for id: int in [1, 2]:
				for x in 4:
					var m := p.alea.randi_range(1, 20) * 10
					if p.agir(id, "miser", [p.alea.randi_range(0, Regles.cases(jeu) - 1), m]) == "":
						attendu[id] -= m
				p.agir(id, "pret", [])
			_verifier(p.phase == PartieTirage.TIRAGE, jeu + " : tous prêts, on lance")
			_verifier(p.agir(1, "miser", [0, 50]) != "", jeu + " : les jeux sont faits")
			var t := p.tirage.duplicate()
			for id: int in [1, 2]:
				for c: int in p.places[p.place_de(id)]["mises"]:
					attendu[id] += int(float(p.places[p.place_de(id)]["mises"][c]) * Regles.rapport(jeu, c, t) + 0.001)
			_verifier(Croupier.verifier(p.etat(1)), jeu + " : l'état est conforme")
			while p.phase != Partie.MISES:
				_t += 0.5
				p.avancer()
		_verifier(bourse == attendu, "%s : %s au lieu de %s" % [jeu, bourse, attendu])
		p.agir(1, "miser", [0, 100])
		p.lever(1)
		_verifier(bourse[1] == attendu[1] and p.place_de(1) < 0, jeu + " : en partant, la mise est rendue")
		_verifier(p.fin == 0.0, jeu + " : plus de mise, plus de compte à rebours")


func _blackjack() -> void:
	var p := _partie(PartieBlackjack.new(), "blackjack", 5) as PartieBlackjack
	var bourse := {1: 0, 2: 0, 3: 0}
	var verse := [0]
	p.compte.connect(func(id: int, n: int, m: String) -> void:
		bourse[id] += n
		verse[0] += -n if m == "mise" else 0)
	for id in 3:
		p.asseoir(id + 1, "J%d" % id, "yuston", id, 0)
	var alea := RandomNumberGenerator.new()
	alea.seed = 7
	var bloque := 0
	var gagne := 0
	for k in 1500:
		for id in 3:
			p.agir(id + 1, "miser", [0, 100])
			p.agir(id + 1, "pret", [])
		var garde := 0
		while p.phase != PartieBlackjack.RESULTAT and garde < 400:
			garde += 1
			if p.phase == PartieBlackjack.TOURS:
				var i := p.tour
				var m: Dictionary = p.places[i]["mains"][p.main_]
				var pts := Regles.points_21(m["c"]).x
				var quoi := "rester" if pts >= 17 or (pts >= 13 and Regles.points_21([p.croupier[0]]).x <= 6) else "tirer"
				if PartieBlackjack.peut_partager(m["c"], (p.places[i]["mains"] as Array).size()) and alea.randf() < 0.5:
					quoi = "partager"
				elif (m["c"] as Array).size() == 2 and pts in [10, 11]:
					quoi = "doubler"
				if k % 50 == 0:
					_verifier(p.etat(1)["croupier"][1] == Regles.CACHEE, "la carte du croupier reste cachée")
				if p.agir(p.places[i]["id"], quoi, []) != "":
					bloque += 1
					break
			else:
				_t += 0.3
				p.avancer()
		if garde >= 400:
			bloque += 1
		if k % 50 == 0:
			_verifier(Croupier.verifier(p.etat(2)), "blackjack : l'état est conforme")
		for id in 3:
			gagne += int(p.places[id]["gain"])
		_t += 10.0
		p.avancer()
	_verifier(bloque == 0, "blackjack : %d manches bloquées" % bloque)
	_verifier(bourse[1] + bourse[2] + bourse[3] == gagne - verse[0], "blackjack : les pièces tombent juste")
	var r: float = float(gagne) / float(verse[0])
	print("blackjack : le joueur récupère %.3f" % r)
	_verifier(r > 0.93 and r < 1.03, "blackjack : retour plausible (%.3f)" % r)
	# Un joueur s'en va pendant son tour : la partie continue.
	for id in 2:
		p.agir(id + 1, "miser", [0, 100])
		p.agir(id + 1, "pret", [])
	p.lever(3)
	for k in 2000:
		if p.phase == PartieBlackjack.TOURS:
			p.lever(p.places[p.tour]["id"])
		_t += 0.3
		p.avancer()
		if p.phase == Partie.MISES:
			break
	_verifier(p.phase == Partie.MISES and p.vide(), "blackjack : tout le monde est parti, la table est libre")


func _poker() -> void:
	var p := _partie(PartiePoker.new(), "poker", 6) as PartiePoker
	var bourse := {}
	p.compte.connect(func(id: int, n: int, _m: String) -> void: bourse[id] = int(bourse.get(id, 0)) + n)
	_verifier(p.asseoir(1, "A", "yuston", 0, 123) != "", "poker : cave inconnue refusée")
	p.asseoir(1, "A", "yuston", 0, 1000)
	var alea := RandomNumberGenerator.new()
	alea.seed = 3
	var debut := Time.get_ticks_usec()
	var mains := 0
	var secret := true
	var juste := true
	var tours := 0
	var noms := {}
	while mains < 160 and tours < 60000:
		tours += 1
		if mains == 40 and p.place_de(2) < 0:
			p.asseoir(2, "B", "niham", 3, 1000)
		if mains == 80 and p.place_de(3) < 0:
			p.agir(1, "robots", [0])
			p.asseoir(3, "C", "seigneur", -1, 500)
		var avant := p.manche
		if p.tour >= 0 and not p.places[p.tour]["robot"]:
			var q := p.places[p.tour]
			var x := alea.randf()
			if tours % 17 == 0:
				_verifier(Croupier.verifier(p.etat(1)), "poker : l'état est conforme")
			for autre in p.etat(1)["places"]:
				if not autre.is_empty() and autre["id"] != 1 and (autre["c"] as Array).any(func(c: int) -> bool: return c != Regles.CACHEE):
					secret = false
			var non := ""
			if x < 0.12:
				non = p.agir(q["id"], "coucher", [])
			elif x < 0.80:
				non = p.agir(q["id"], "suivre", [])
			elif x < 0.95:
				non = p.agir(q["id"], "relancer", [p.suivre + p.relance])
			else:
				non = p.agir(q["id"], "tapis", [])
			_verifier(non == "", "poker : " + non)
		else:
			_t += 0.4
			p.avancer()
		if p.phase == PartiePoker.ABATTAGE:
			var g := 0
			for q in p.places:
				g += int(q.get("gain", 0))
				if not q.is_empty() and q["main"] != "":
					noms[q["main"]] = int(noms.get(q["main"], 0)) + 1
			juste = juste and g == p.pot()
			for q in p.places:
				if not q.is_empty() and not q["robot"] and not q["part"] and int(q["pile"]) < 20:
					p.agir(q["id"], "cave", [500])
		if p.manche != avant:
			mains += 1
	_verifier(mains >= 160, "poker : %d mains jouées en %d pas" % [mains, tours])
	_verifier(secret, "poker : on ne voit jamais les cartes des autres avant l'abattage")
	_verifier(juste, "poker : le pot est entièrement rendu")
	print("poker : %d mains, %.1f ms par pas, %s" % [mains, (Time.get_ticks_usec() - debut) / 1000.0 / tours, noms])
	# À trois sans robots, tout ce que l'un perd, les autres l'ont : on se lève et on compte.
	var robots := 0
	for q in p.places:
		robots += 1 if q.get("robot", false) else 0
	_verifier(robots == 0, "poker : plus de robots quand on n'en veut plus")
	for id in [1, 2, 3]:
		p.lever(id)
	_verifier(p.vide() and p.phase == PartiePoker.ATTENTE, "poker : la table se vide")
	# Une partie à deux, tapis contre tapis, puis départ en pleine main : la somme reste la même.
	var q2 := _partie(PartiePoker.new(), "poker", 6) as PartiePoker
	q2.robots = false
	var b := {1: 5000, 2: 5000}
	q2.compte.connect(func(id: int, n: int, _m: String) -> void: b[id] += n)
	for k in 200:
		q2.asseoir(1, "A", "yuston", 0, 500)
		q2.asseoir(2, "B", "niham", 1, 1000)
		_t += 4.0
		q2.avancer()
		for x in alea.randi_range(0, 6):
			if q2.tour >= 0:
				q2.agir(q2.places[q2.tour]["id"], ["suivre", "tapis", "relancer"][alea.randi_range(0, 2)], [q2.suivre + q2.relance] if alea.randf() < 0.5 else [])
		var du := 0
		for i in q2.places.size():
			du += q2.du(i) if not q2.places[i].is_empty() else 0
		var ordre := [1, 2] if alea.randf() < 0.5 else [2, 1]
		q2.lever(ordre[0])
		for y in 40:
			_t += 1.0
			q2.avancer()
			if q2.phase in [PartiePoker.ATTENTE, PartiePoker.ABATTAGE]:
				break
		q2.lever(ordre[1])
		for y in 60:
			_t += 1.0
			q2.avancer()
	_verifier(b[1] + b[2] == 10000, "poker à deux : %d pièces au lieu de 10 000" % (b[1] + b[2]))
