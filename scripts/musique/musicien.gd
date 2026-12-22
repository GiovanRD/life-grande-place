class_name Musicien
extends RefCounted
## Fait jouer quelqu'un (joueur, ami ou habitant) d'un des huit instruments : à partir des notes, il calcule où vont ses
## mains, comment son corps accompagne la musique, et où est ce qu'il tient (violon, archet, baguettes…).
##
## Quand la musique est écrite d'avance, on lui annonce les notes un peu avant (prevoir) : la main se prépare et tombe
## juste. Quand le joueur appuie, la main frappe aussitôt. Tout est dans le repère du musicien (voir Instruments).

const G := 0
const D := 1
const PREPARE := 0.55                      # secondes pour aller d'une note à la suivante, au plus

var numero := 0
var id := ""
var coups: Array[Array] = [[], []]         # par main : [heure, où, force, durée]
var objets := {}                           # ce qu'il tient : nom -> Transform3D, donné à InstrumentVivant

var _pose := Pose.new()
var _lisse: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _neuf := true
var _pied := [0.0, 0.0]                    # heures des coups de pied (grosse caisse, charley)
var _main := G                             # la dernière main qui a joué
var _archet := 0.25                        # où en est l'archet, de la hausse vers la pointe
var _archet_sens := 1.0
var _elan := 0.0                           # le corps marque les notes fortes
var _regard := Vector2.ZERO
var _derniere := -99.0                     # heure de sa dernière note


static func creer(i: int) -> Musicien:
	var m := Musicien.new()
	m.numero = i
	m.id = Instruments.TOUS[i]["id"]
	return m


## Oublie ce qui était prévu (le morceau s'arrête).
func oublier() -> void:
	coups = [[], []]


# --- Les notes ----------------------------------------------------------------------------------------------------------------------------

## Une note (ou un accord) à jouer à l'heure `t`, pendant `d` secondes.
func prevoir(t: float, notes: Array, force: float, d: float) -> void:
	_derniere = maxf(_derniere, t)
	match numero:
		Instruments.BATTERIE:
			for n: int in notes:
				if n == 0:
					_pied[0] = t
				else:
					if n == 2:
						_pied[1] = t
					var c := D if n in [2, 5, 6] else G if n in [1, 3] else 1 - _main if n != 7 else G
					if not coups[c].is_empty() and absf(coups[c][-1][0] - t) < 0.05:
						c = 1 - c
					_coup(c, t, Instruments.FRAPPES[n], force, d)
		Instruments.PIANO, Instruments.HARPE:
			var partage := 57 if numero == Instruments.PIANO else 56
			for c in 2:
				var siennes := notes.filter(func(n: int) -> bool: return (n < partage) == (c == G))
				if siennes.is_empty():
					continue
				var ou := Vector3.ZERO
				for n: int in siennes:
					ou += (Instruments.touche(n) if numero == Instruments.PIANO else _corde(n, c)) / siennes.size()
				_coup(c, t, ou, force, d)
		Instruments.MARIMBA:
			for k in notes.size():
				var c := D if k == notes.size() - 1 else G
				if notes.size() == 1:                          # la mélodie monte : main droite ; elle descend : main gauche
					var x := Instruments.lame(notes[0]).x
					var avant: Vector3 = coups[_main][-1][1] if not coups[_main].is_empty() else Vector3.ZERO
					c = 1 - _main if absf(x - avant.x) < 0.02 else (D if x < avant.x else G)
				_coup(c, t, Instruments.lame(notes[k]), force, d)
		Instruments.VIOLON:
			_coup(G, t, Vector3(0, clampf(lerpf(0.300, 0.185, (posmod(int(notes[0]) - 55, 7) + maxf(notes[0] - 76, 0) * 0.35) / 11.0), 0.15, 0.31), 0), force, d)
			_coup(D, t, Vector3(0, 0, _corde_de_violon(notes[0])), force, d)
		Instruments.CONTREBASSE:
			_coup(G, t, Vector3(0, lerpf(1.56, 1.20, clampf((int(notes[0]) - 28) / 24.0, 0.0, 1.0)), 0), force, d)
			_coup(D, t, Vector3(0, 0, 0), force, d)
		Instruments.GUITARE:
			_coup(G, t, Vector3(0, lerpf(0.425, 0.255, posmod(int(notes[0]) * 5, 12) / 11.0), 0), force, d)
			_coup(D, t, Vector3(0, notes.size(), 0), force, d)
		_:
			_coup(G, t, Vector3(0, notes[0], 0), force, d)


func _coup(c: int, t: float, ou: Vector3, force: float, d: float) -> void:
	coups[c].append([t, ou, force, d])
	_main = c


## Où en est la main `c` à l'heure `h` : [où, hauteur au-dessus (0 : elle touche), temps depuis le dernier coup, avancement].
func _suivre(c: int, h: float, repos: Vector3, leve: float) -> Array:
	var l := coups[c]
	while l.size() > 1 and l[1][0] <= h:
		l.pop_front()
	if l.is_empty() or (l[0][0] <= h and l.size() == 1 and h - l[0][0] > 1.6):      # plus rien à jouer : la main se pose
		var depuis := 9.0 if l.is_empty() else h - float(l[0][0])
		var de: Vector3 = repos if l.is_empty() else l[0][1]
		return [de.lerp(repos, smoothstep(1.6, 2.4, depuis)), leve * 0.35, depuis, 0.0]
	var a: Array = l[0]
	if a[0] > h:                                              # sa première note arrive
		var u := clampf(1.0 - (a[0] - h) / PREPARE, 0.0, 1.0)
		return [repos.lerp(a[1], smoothstep(0.0, 0.8, u)), leve * (0.35 * (1.0 - u) + sin(PI * pow(u, 0.8))), 9.0, u]
	var depuis := h - float(a[0])
	var vole := leve * 0.35 * smoothstep(0.02, 0.16, depuis)
	if l.size() < 2:
		return [a[1], vole, depuis, 0.0]
	var b: Array = l[1]
	var temps := minf(b[0] - a[0], PREPARE)
	var u := clampf(1.0 - (b[0] - h) / maxf(temps, 0.05), 0.0, 1.0)
	var haut := leve * clampf(temps / 0.30, 0.35, 1.0)
	return [(a[1] as Vector3).lerp(b[1], smoothstep(0.0, 0.82, u)), vole * (1.0 - u) + haut * sin(PI * pow(u, 0.8)), depuis, u]


# --- Le corps -------------------------------------------------------------------------------------------------------------------------------

## Donne à `geste` l'attitude du moment. `h` : l'heure commune.
func jouer(h: float, delta: float, geste: Geste) -> void:
	var os := geste.os
	var p := _pose.debout()
	var b := h / Ambiance.TEMPS
	var fort := 0.0
	for c in 2:
		if not coups[c].is_empty() and coups[c][0][0] <= h:
			fort = maxf(fort, float(coups[c][0][2]) * exp(-(h - float(coups[c][0][0])) * 5.0))
	_elan = lerpf(_elan, fort, 1.0 - exp(-delta * 12.0))
	var actif := 1.0 - smoothstep(1.5, 4.0, h - _derniere)
	objets.clear()
	match numero:
		Instruments.PIANO: _piano(p, os, h, delta, b, actif)
		Instruments.BATTERIE: _batterie(p, os, h, delta, b, actif)
		Instruments.CONTREBASSE: _contrebasse(p, os, h, delta, b, actif)
		Instruments.HARPE: _harpe(p, os, h, delta, b, actif)
		Instruments.GUITARE: _guitare(p, os, h, delta, b, actif)
		Instruments.VIOLON: _violon(p, os, h, delta, b, actif)
		Instruments.FLUTE: _flute(p, os, h, delta, b, actif)
		Instruments.MARIMBA: _marimba(p, os, h, delta, b, actif)
	_neuf = false
	geste.mener(p)


## Lisse le trajet d'une main, sans la mettre en retard.
func _adoucir(c: int, ou: Vector3, delta: float, vite := 26.0) -> Vector3:
	_lisse[c] = ou if _neuf else _lisse[c].lerp(ou, 1.0 - exp(-delta * vite))
	return _lisse[c]


static func _poser(p: Pose, c: int, poignet: Vector3, doigts: Vector3, paume: Vector3, coude: Vector3, pli := 0.35) -> void:
	p.main[c] = poignet
	p.main_force[c] = 1.0
	p.doigts[c] = doigts
	p.paume[c] = paume
	p.paume_force[c] = 1.0
	p.coude[c] = coude
	p.pli[c] = pli


static func _assis(p: Pose, os: Ossature, recul := -0.03) -> void:
	p.bassin = Vector3(0, 0.075 + Instruments.SIEGE - os.hauteur, recul)
	for c in 2:
		var s := 1.0 - 2.0 * c
		p.pied[c] = Vector3(0.15 * s, 0, 0.40)
		p.pied_lacet[c] = 0.16 * s
		p.genou[c] = 0.30


## La tête : `lacet` vers sa gauche, `avant` vers le bas, en plus du buste.
static func _tete(p: Pose, lacet: float, avant: float, cote := 0.0) -> void:
	p.b_tete = p.b_buste * Pose.tourne(lacet, avant, cote)


func _regarder(lacet: float, avant: float, delta: float) -> Vector2:
	_regard = _regard.lerp(Vector2(lacet, avant), 1.0 - exp(-delta * 3.0))
	return _regard


func _piano(p: Pose, os: Ossature, h: float, delta: float, b: float, actif: float) -> void:
	_assis(p, os)
	var mains: Array[Vector3] = []
	for c in 2:
		var s := 1.0 - 2.0 * c
		var r := _suivre(c, h, Vector3(0.17 * s, 0.735, 0.41), 0.045)
		mains.append(_adoucir(c, (r[0] as Vector3) + Vector3(0, r[1], 0), delta))
	var milieu := (mains[0].x + mains[1].x) * 0.5
	var berce := sin(b * PI * 0.25) * 0.035 * actif
	p.b_bassin = Pose.tourne(0.0, 0.05)
	p.b_buste = Pose.tourne(milieu * 0.5, 0.12 + 0.035 * _elan + 0.02 * sin(b * PI * 0.5) * actif, milieu * 0.25 + berce)
	p.pied[D] = Vector3(-0.07, 0.015, 0.47)
	p.pied_leve[D] = -0.10 - 0.10 * smoothstep(0.0, 0.3, fposmod(b, 4.0)) * actif       # la pédale
	for c in 2:
		var s := 1.0 - 2.0 * c
		_poser(p, c, mains[c] + Vector3(-0.012 * s, 0.062, -0.150), Vector3(-0.10 * s, -0.34, 1.0), Vector3(0, -1, -0.34), Vector3(0.75 * s, -0.55, -0.35), 0.42)
	var v := _regarder(milieu * 0.8, 0.26 + 0.06 * sin(b * PI * 0.5) * actif, delta)
	_tete(p, v.x, v.y, berce)


func _corde(n: int, c: int) -> Vector3:
	var u := lerpf(0.52, 0.96, clampf((n - 45) / 32.0, 0.0, 1.0))
	var l := Instruments.corde_de_harpe(u)
	return Vector3(Instruments.HARPE_X + (0.030 if c == G else -0.030), lerpf(l[0].y, l[1].y, 0.56), l[0].x)


func _harpe(p: Pose, os: Ossature, h: float, delta: float, b: float, actif: float) -> void:
	_assis(p, os, 0.0)
	var berce := sin(b * PI * 0.25) * actif
	p.b_buste = Pose.tourne(0.03 * berce, 0.10 + 0.03 * _elan, 0.035 * berce + 0.03)
	for c in 2:
		var s := 1.0 - 2.0 * c
		var r := _suivre(c, h, _corde(50 if c == G else 66, c), 0.030)
		var tire := 0.060 * exp(-float(r[2]) * 7.0)                # la main s'ouvre après avoir pincé
		var o := _adoucir(c, (r[0] as Vector3) + Vector3(s * (float(r[1]) + tire), tire * 0.4, -tire * 0.9), delta)
		_poser(p, c, o + Vector3(0.045 * s, -0.015, -0.135), Vector3(-0.22 * s, 0.16, 1.0), Vector3(-1.0 * s, -0.12, -0.20), Vector3(0.9 * s, -0.55, -0.1), 0.40 + 0.25 * minf(tire * 16.0, 1.0))
	p.pied[G] = Vector3(0.20, 0, 0.42)
	p.pied[D] = Vector3(-0.30, 0, 0.44)
	var v := _regarder(-0.16 + 0.04 * berce, 0.12, delta)
	_tete(p, v.x, v.y, 0.05 * berce)


## Une baguette (ou une mailloche) : la main la tient en arrière, le bout tombe sur `ou`.
func _tenir(p: Pose, c: int, r: Array, nom: String, chez: Vector3, long: float, delta: float, haut_main: float) -> void:
	var s := 1.0 - 2.0 * c
	var vise: Vector3 = r[0]
	var bout := _adoucir(c, vise + Vector3(0, r[1], 0), delta, 34.0)
	var d := Vector3(vise.x - chez.x, 0, vise.z - chez.z)
	d = d.normalized() if d.length() > 0.05 else Vector3.BACK
	d = (d + Vector3(-0.12 * s, 0, 0.35)).normalized()
	var main := Vector3(bout.x, vise.y, bout.z) - d * long * 0.95 + Vector3(0, haut_main + float(r[1]) * 0.34, 0)
	var axe := (bout - main).normalized()
	objets[nom] = Instruments.dresser(bout - axe * long, axe, Vector3.UP)
	var paume := Vector3(-0.45 * s, -1.0, 0.0)
	_poser(p, c, main - axe * 0.045 + Vector3(0.012 * s, 0.026, -0.030), (axe + Vector3(-0.35 * s, -0.10, 0)).normalized(), paume, Vector3(0.8 * s, -0.7, -0.35), 0.88)


func _batterie(p: Pose, os: Ossature, h: float, delta: float, b: float, actif: float) -> void:
	_assis(p, os)
	var rebond := absf(sin(b * PI * 0.5)) * actif
	p.b_buste = Pose.tourne(0.05 * sin(b * PI * 0.5) * actif, 0.10 + 0.05 * _elan, 0.025 * sin(b * PI * 0.5) * actif)
	var gauche := _suivre(G, h, Instruments.FRAPPES[1] + Vector3(0.04, 0.02, 0), 0.16)
	var droite := _suivre(D, h, Instruments.FRAPPES[1] + Vector3(-0.08, 0.02, 0), 0.15)
	_tenir(p, G, gauche, "baguette_g", Vector3(0.27, 0, 0.12), 0.332, delta, 0.060)
	_tenir(p, D, droite, "baguette_d", Vector3(-0.27, 0, 0.12), 0.332, delta, 0.060)
	# Les pieds : grosse caisse à droite, charley à gauche.
	for k in 2:
		var c := D if k == 0 else G
		var depuis: float = h - float(_pied[k])
		var leve := 0.0
		if depuis < 0.0:
			leve = smoothstep(-0.26, -0.10, depuis) * (1.0 - smoothstep(-0.06, 0.0, depuis))
		p.pied[c] = Vector3(-0.11, 0.02, 0.40) if c == D else Vector3(0.40, 0.02, 0.36)
		p.pied_lacet[c] = 0.05 if c == D else 0.30
		p.pied_leve[c] = 0.04 + 0.32 * leve
		p.genou[c] = 0.25
	var v := _regarder(clampf(((gauche[0] as Vector3).x + (droite[0] as Vector3).x) * 0.7, -0.5, 0.5), 0.14 + 0.10 * rebond, delta)
	_tete(p, v.x, v.y)


func _marimba(p: Pose, os: Ossature, h: float, delta: float, b: float, actif: float) -> void:
	var gauche := _suivre(G, h, Vector3(0.16, Instruments.MARIMBA_H, 0.46), 0.13)
	var droite := _suivre(D, h, Vector3(-0.16, Instruments.MARIMBA_H, 0.46), 0.13)
	_tenir(p, G, gauche, "mailloche_g", Vector3(0.25, 0, 0.0), 0.352, delta, 0.085)
	_tenir(p, D, droite, "mailloche_d", Vector3(-0.25, 0, 0.0), 0.352, delta, 0.085)
	var milieu := clampf(((gauche[0] as Vector3).x + (droite[0] as Vector3).x) * 0.5, -0.45, 0.45)
	_regarder(milieu, 0.34, delta)
	var x := _regard.x
	# Il se déplace d'un pied sur l'autre le long des lames.
	p.bassin = Vector3(x * 0.75, -0.035 - 0.015 * _elan, -0.02)
	for c in 2:
		var s := 1.0 - 2.0 * c
		p.pied[c] = Vector3(x * 0.72 + 0.15 * s, 0.03 * maxf(0.0, sin(b * PI * 0.5) * s) * minf(absf(milieu - x) * 6.0, 1.0), -0.02)
	p.b_bassin = Pose.tourne(0.0, 0.10, -0.03 * sin(b * PI * 0.5) * actif)
	p.b_buste = Pose.tourne((milieu - x) * 0.5, 0.20 + 0.04 * _elan, 0.03 * sin(b * PI * 0.5) * actif)
	_tete(p, (milieu - x) * 0.6, 0.30)


func _contrebasse(p: Pose, os: Ossature, h: float, delta: float, b: float, actif: float) -> void:
	var t := Instruments.dresser(Instruments.CONTREBASSE_BAS, Instruments.CONTREBASSE_HAUT - Instruments.CONTREBASSE_BAS, Instruments.CONTREBASSE_FACE)
	var berce := sin(b * PI * 0.5) * actif
	p.debout(0.13)
	p.bassin = Vector3(-0.06, -0.025 - 0.012 * _elan, -0.03)
	p.pied[G] = Vector3(0.13, 0, -0.06)
	p.pied[D] = Vector3(-0.20, 0, 0.12)
	p.b_bassin = Pose.tourne(0.10, 0.04)
	p.b_buste = Pose.tourne(0.16 + 0.03 * berce, 0.13 + 0.03 * _elan, 0.02 * berce)
	var g := _suivre(G, h, Vector3(0, 1.45, 0), 0.012)
	var manche := _adoucir(G, (g[0] as Vector3) + Vector3(0, 0, -float(g[1])), delta, 16.0)
	_poser(p, G, t * Vector3(0.095, manche.y - 0.02, 0.085 + manche.z), t.basis * Vector3(-0.62, 0.10, 0.62), t.basis * Vector3(-0.70, 0.0, -0.70), Vector3(1.0, -0.35, -0.3), 0.52)
	var r := _suivre(D, h, Vector3.ZERO, 1.0)
	var pince := exp(-float(r[2]) * 6.0)                       # les doigts tirent la corde vers la droite
	var approche := smoothstep(0.55, 1.0, float(r[3]))
	var tire := _adoucir(D, Vector3(-0.055 * pince + 0.028 * approche, 0.0, 0.030 * pince), delta)
	_poser(p, D, t * (Vector3(-0.105, 1.045, 0.245) + tire), t.basis * Vector3(0.80, -0.55, -0.10), t.basis * Vector3(-0.15, 0.0, -1.0), Vector3(-0.95, -0.10, -0.1), 0.34 + 0.25 * pince)
	var v := _regarder(-0.10 + 0.06 * berce, 0.12 + 0.05 * absf(berce), delta)
	_tete(p, v.x, v.y, 0.04 * berce)


func _guitare(p: Pose, os: Ossature, h: float, delta: float, b: float, actif: float) -> void:
	var k := os.epaules / 1.40
	var berce := sin(b * PI * 0.5) * actif
	p.bassin = Vector3(0.025 * berce, -0.02 - 0.010 * _elan, 0)
	p.pied[D].z = 0.07
	p.b_bassin = Pose.tourne(-0.06, 0.0, 0.03 * berce)
	p.b_buste = Pose.tourne(-0.08 + 0.02 * berce, 0.06, 0.02 * berce)
	var t := Instruments.dresser(Vector3(-0.02 + 0.02 * berce, 1.055 * k, 0.225), Vector3(0.93, 0.36, 0.02), Vector3(-0.10, 0.18, 1.0))
	objets["guitare"] = t
	var g := _suivre(G, h, Vector3(0, 0.38, 0), 0.010)
	var manche := _adoucir(G, g[0], delta, 14.0)
	_poser(p, G, t * Vector3(0.082, manche.y, -0.012 - float(g[1])), t.basis * Vector3(-0.72, 0.05, 0.69), t.basis * Vector3(-0.69, 0.0, -0.72), Vector3(0.75, -1.0, -0.15), 0.58)
	# La main droite balaie les cordes vers le bas, puis remonte.
	var r := _suivre(D, h, Vector3(0, 1, 0), 1.0)
	var large := 0.050 if (r[0] as Vector3).y > 1.5 else 0.024
	var passe := smoothstep(0.0, 0.10, float(r[2])) if float(r[2]) < 5.0 else 0.0
	var balaie := lerpf(-large, large, passe) if float(r[3]) < 0.35 else lerpf(large, -large, smoothstep(0.35, 0.95, float(r[3])))
	var o := _adoucir(D, Vector3(balaie, 0, 0), delta, 40.0)
	_poser(p, D, t * Vector3(-0.115 + o.x, -0.065, 0.062), t.basis * Vector3(0.95, 0.26, -0.14), t.basis * Vector3(-0.14, 0.0, -1.0), Vector3(-0.9, -0.30, 0.1), 0.40)
	var v := _regarder(0.24, 0.20, delta)
	_tete(p, v.x, v.y, 0.03 * berce)


static func _corde_de_violon(n: int) -> float:
	return clampf((n - 55) / 7.0, 0.0, 3.0) - 1.5                # 0 à 3, du sol grave au mi


func _violon(p: Pose, os: Ossature, h: float, delta: float, b: float, actif: float) -> void:
	var berce := sin(b * PI * 0.25)
	p.bassin = Vector3(0.03 * berce, -0.015, 0)
	p.pied[G].z = 0.06
	p.b_bassin = Pose.tourne(0.05, 0.0, 0.03 * berce)
	p.b_buste = Pose.tourne(0.05 + 0.05 * berce, -0.02 + 0.03 * _elan, 0.025 * berce)
	var cou := (os.epaule_estimee(p, G) + os.epaule_estimee(p, D)) * 0.5
	var axe := (p.b_buste * Vector3(0.46, 0.10 + 0.03 * berce, 0.88)).normalized()
	var t := Instruments.dresser(cou + p.b_buste * Vector3(0.055, 0.050, 0.075) + axe * 0.150, axe, p.b_buste * Vector3(-0.42, 1.0, 0.05))
	objets["violon"] = t
	var g := _suivre(G, h, Vector3(0, 0.28, 0), 0.004)
	var manche := _adoucir(G, g[0], delta, 18.0)
	var vibre := 0.0025 * sin(h * 36.0) if float(g[2]) > 0.18 and float(g[2]) < 1.5 else 0.0
	_poser(p, G, t * Vector3(0.045, manche.y + 0.010 + vibre, -0.070), t.basis * Vector3(-0.40, 0.05, 0.90), t.basis * Vector3(-0.90, -0.05, -0.40), Vector3(0.35, -1.0, 0.25), 0.62)
	# L'archet va et vient : il parcourt d'autant plus de crin que la note est longue.
	var l := coups[D]
	var r := _suivre(D, h, Vector3.ZERO, 1.0)
	var corde: float = (r[0] as Vector3).z
	if not l.is_empty() and l[0][0] <= h and h - float(l[0][0]) < float(l[0][3]) + 0.05:
		if float(r[2]) < delta * 1.5:
			_archet_sens = 1.0 if _archet < 0.27 else -1.0
		_archet += _archet_sens * delta * clampf(0.30 / maxf(float(l[0][3]), 0.30), 0.14, 0.85)
		if _archet > 0.47 or _archet < 0.07:
			_archet_sens = signf(0.27 - _archet)
	var joue := 1.0 - smoothstep(0.6, 1.4, float(r[2]) - (float(l[0][3]) if not l.is_empty() else 0.0)) if float(r[3]) < 0.5 else 1.0
	_archet = clampf(_archet, 0.06, 0.48)
	var o := _adoucir(D, Vector3(_archet, corde * 0.16, 0.045 * (1.0 - joue)), delta, 22.0)
	var tire := (t.basis * Vector3(-1.0, 0.0, -0.10 + o.y)).normalized()          # vers la pointe : la gauche du musicien
	var dessus := -(t.basis.z - tire * t.basis.z.dot(tire)).normalized()
	var a := Instruments.dresser(t * Vector3(0.0, 0.030, 0.047 + o.z) - tire * o.x - dessus * 0.024, tire, dessus)
	objets["archet"] = a
	_poser(p, D, a * Vector3(0.0, -0.045, -0.062), a.basis * Vector3(0.10, 0.62, 0.78), a.basis * Vector3(0.0, -0.78, 0.62), Vector3(-0.85, -0.45, -0.1), 0.45)
	var v := _regarder(0.30, 0.14, delta)
	_tete(p, v.x, v.y, 0.12 + 0.02 * berce)


func _flute(p: Pose, os: Ossature, h: float, delta: float, b: float, actif: float) -> void:
	var berce := sin(b * PI * 0.25)
	p.bassin = Vector3(-0.03 * berce, -0.015, 0)
	p.pied[D].z = 0.06
	p.b_bassin = Pose.tourne(-0.04, 0.0, -0.03 * berce)
	p.b_buste = Pose.tourne(-0.06 - 0.05 * berce, 0.02 + 0.03 * _elan, -0.02 * berce)
	var v := _regarder(0.20, 0.05 + 0.03 * absf(berce), delta)
	_tete(p, v.x, v.y, -0.04)
	var levres := os.levres_estimees(p) + p.b_tete * Vector3(0, 0, 0.010)
	var axe := (p.b_tete * Vector3(-0.94, -0.17 + 0.02 * berce, 0.16)).normalized()
	var t := Instruments.dresser(levres, axe, Vector3(0.0, 0.8, 0.6))
	objets["flute"] = t
	var g := _suivre(G, h, Vector3(0, 78, 0), 0.0)
	var doigt := _adoucir(G, Vector3(posmod(int((g[0] as Vector3).y), 5) * 0.03, 0, 0), delta, 20.0).x
	# La main gauche passe derrière la flûte et la paume regarde le musicien ; la droite la tient par devant.
	_poser(p, G, t * Vector3(0.0, 0.215, 0.0) + Vector3(0.075, -0.055, 0.070), Vector3(-0.80, 0.42, -0.25), Vector3(-0.25, 0.10, -1.0), Vector3(0.75, -0.75, 0.15), 0.45 + doigt)
	_poser(p, D, t * Vector3(0.0, 0.415, 0.0) + Vector3(0.010, -0.085, -0.055), Vector3(0.12, 0.72, 0.62), Vector3(0.10, -0.62, 0.75), Vector3(-0.75, -0.80, -0.1), 0.50 - doigt)
