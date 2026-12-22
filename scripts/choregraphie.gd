class_name Choregraphie
extends RefCounted
## La valse à deux. Une danse est une suite de figures tirées au sort à partir d'une graine : deux ordinateurs qui
## partent de la même graine dansent exactement la même chose, sans rien s'envoyer d'autre.
##
## Une figure dure deux mesures à trois temps. À chaque temps, un pied de chacun se pose (gauche du meneur avec droit de
## la partenaire, puis l'inverse). Tout le reste en découle : le bassin passe d'un pied à l'autre, le corps descend sur
## le premier temps et s'élève sur les deux suivants, le buste s'incline, les mains restent en contact.
##
## Repère de la danse : x à gauche du meneur au départ, z devant lui. Mètres, degrés dans les figures.

const PREPARATION := 3                    # un temps par pas d'approche avant la première figure
const DEMI_PIED := 0.092
const VOL := 0.62                         # part d'un temps pendant laquelle le pied est en l'air
const RETARD := 0.42                      # le corps arrive sur le pied un peu après lui
const PORTE_MAIN := 0.075                 # du poignet au creux de la main

## Prises : [mains tenues (gauche du meneur, droite de la partenaire), bras levés en arche, main dans le dos,
## main sur l'épaule, les deux autres mains tenues]
const PRISES := {"fermee": [1.0, 0.0, 1.0, 1.0, 0.0], "arche": [1.0, 1.0, 0.0, 0.0, 0.0], "ouverte": [1.0, 0.0, 0.0, 0.0, 0.0],
	"deux": [1.0, 0.0, 0.0, 0.0, 1.0], "cote": [1.0, 0.0, 1.0, 0.0, 0.0]}

## c : milieu du couple et son orientation, à la fin de chaque temps ; m et s : place du meneur et de la partenaire
## autour de ce milieu (par défaut face à face) ; cote : inclinaison ; bas : descente ; cambre et penche : renversé ;
## regard : 0 se regardent, 1 au loin ; large : écart en plus pour le pied qui se pose.
const FIGURES := {
	"balance": {"c": [[0.27, 0, 5], [0.27, 0.02, 7], [0.27, 0, 5], [0.0, 0, -4], [0.0, 0.02, -6], [0, 0, 0]], "cote": [2, 9, 6, -2, -9, -3]},
	"carre": {"c": [[0, 0.34, 0], [-0.32, 0.35, -4], [-0.32, 0.34, 0], [-0.32, 0, 0], [0, -0.01, 4], [0, 0, 0]], "cote": [0, -7, -4, 0, 7, 3], "regard": [0.5, 0.7, 0.5, 0.2, 0, 0]},
	"tour_droite": {"c": [[0, 0.34, -40], [-0.16, 0.66, -130], [-0.16, 0.72, -180], [0, 1.05, -220], [0.12, 1.36, -310], [0.1, 1.42, -360]], "cote": [0, -7, -6, 0, 7, 5], "regard": [0.6, 0.8, 0.8, 0.6, 0.6, 0.3]},
	"tour_gauche": {"c": [[0, 0.34, 35], [0.14, 0.62, 110], [0.14, 0.66, 170], [0, 0.98, 215], [-0.1, 1.25, 300], [-0.08, 1.3, 360]], "cote": [0, 7, 6, 0, -7, -5], "regard": [0.6, 0.8, 0.8, 0.6, 0.6, 0.3]},
	"pivots": {"c": [[0, 0.24, -95], [0, 0.46, -210], [0, 0.66, -325], [0, 0.86, -445], [0, 1.02, -590], [0, 1.1, -720]], "cote": [-2, -4, -4, -4, -4, 0], "bas": [0.02, 0.03, 0.03, 0.03, 0.02, 0]},
	"promenade": {"c": [[0.3, 0.04, 0], [0.66, 0.06, 0], [1.0, 0.06, 0], [1.36, 0.06, 0], [1.68, 0.03, 0], [1.72, 0, 0]],
		"m": [[0, -0.24, 32], [0, -0.25, 58], [0, -0.25, 62], [0, -0.25, 56], [0, -0.24, 24], [0, -0.23, 0]], "s": [[0, 0.24, 148], [0, 0.25, 122], [0, 0.25, 118], [0, 0.25, 124], [0, 0.24, 158], [0, 0.23, 180]],
		"cote": [0, 5, 4, 0, -4, 0], "regard": [1, 1, 1, 0.7, 0.2, 0]},
	"sous_bras": {"c": [[0.14, 0, 0], [0.14, 0, 0], [0.12, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0]],
		"m": [[0, -0.27, 0], [0, -0.34, -4], [0, -0.38, -6], [0, -0.38, 0], [0, -0.33, 0], [0, -0.23, 0]], "s": [[0, 0.27, 180], [-0.04, 0.36, 165], [-0.10, 0.40, 70], [-0.04, 0.42, -45], [0.0, 0.35, -140], [0, 0.23, -180]],
		"prise": ["fermee", "arche", "arche", "arche", "arche", "fermee"], "cote": [0, 4, 2, 0, -3, 0]},
	"ouverture": {"c": [[0, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0]],
		"m": [[0, -0.32, 0], [0.02, -0.41, 14], [0.02, -0.43, 17], [0, -0.37, 6], [0, -0.32, 0], [0, -0.23, 0]], "s": [[0, 0.32, 180], [0.02, 0.41, 164], [0.02, 0.43, 160], [-0.06, 0.37, 55], [-0.02, 0.33, -85], [0, 0.23, -180]],
		"prise": ["deux", "ouverte", "ouverte", "arche", "arche", "fermee"], "cote": [0, 5, 7, 2, 0, 0], "regard": [0, 0, 0.2, 0, 0, 0]},
	"enroule": {"c": [[0, 0.06, 0], [0.02, 0.10, -8], [0.02, 0.14, -14], [0.02, 0.16, -10], [0, 0.08, 0], [0, 0, 0]],
		"m": [[0, -0.27, 0], [0.10, -0.16, 0], [0.17, -0.05, 0], [0.17, -0.05, 0], [0.08, -0.18, 0], [0, -0.23, 0]], "s": [[0, 0.27, 180], [-0.17, 0.20, 265], [-0.25, -0.02, 348], [-0.25, -0.02, 352], [-0.14, 0.20, 262], [0, 0.23, 180]],
		"prise": ["deux", "deux", "cote", "cote", "deux", "fermee"], "cote": [0, 3, 7, -6, 0, 0]},
	"renverse": {"c": [[0.12, 0, 8], [0.17, 0, 12], [0.17, 0, 12], [0.17, 0, 12], [0.06, 0, 5], [0, 0, 0]], "bas": [0.05, 0.13, 0.17, 0.16, 0.05, 0], "large": [0.20, 0.02, 0, 0, 0.02, 0],
		"cambre": [6, 44, 64, 60, 18, 0], "penche": [4, 17, 23, 21, 7, 0], "cote": [2, 5, 6, 6, 2, 0]},
}
const AU_HASARD: Array[String] = ["carre", "tour_droite", "tour_gauche", "pivots", "promenade", "sous_bras", "ouverture", "enroule", "balance"]
const PHRASE := 8                          # une phrase de huit figures se termine par un renversé
const MONTEE: Array[float] = [-0.052, -0.050, -0.014, 0.022, 0.036, 0.008]      # hauteur du corps à chaque demi-temps

var ecart := 0.46                          # entre les deux bassins, face à face
var rayon := 2.6                           # place disponible autour du point de départ
var noms: Array[String] = []

var _alea := RandomNumberGenerator.new()
var _m := PackedVector3Array()             # x, z, orientation (radians, continue) du meneur à chaque temps
var _s := PackedVector3Array()             # … de la partenaire
var _prise: Array[Array] = []
var _style: Array[PackedFloat32Array] = [] # cote, bas, cambre, penche, regard, large
var _ici := Vector3.ZERO                   # milieu du couple à la fin de la dernière figure


func _init(graine: int, place := 2.6, entre := 0.46) -> void:
	_alea.seed = graine
	rayon = place
	ecart = entre
	for k in PREPARATION:                   # elle s'approche en trois petits pas
		_m.append(Vector3(0, -ecart * 0.5, 0))
		_s.append(Vector3(0, ecart * 0.5 + [0.52, 0.24, 0.0][k], PI))
		_prise.append(PRISES["ouverte"] if k == 0 else (PRISES["deux"] if k == 1 else PRISES["fermee"]))
		_style.append(PackedFloat32Array([0, 0, 0, 0, 0, 0]))


# --- Écriture de la danse ----------------------------------------------------------------------------------------------------

func _assurer(n: int) -> void:
	while _m.size() <= n + 3:
		_ajouter(_choisir())


func _choisir() -> String:
	var k := noms.size() % PHRASE
	if k == 0:
		return "balance"
	if k == PHRASE - 1:
		return "renverse"
	# Au hasard, sans répéter la dernière, et sans sortir de la piste.
	var liste: Array[String] = AU_HASARD.duplicate()
	for i in range(liste.size() - 1, 0, -1):
		var j := _alea.randi() % (i + 1)
		var t := liste[i]
		liste[i] = liste[j]
		liste[j] = t
	var mieux := ""
	var moindre := INF
	for f: String in liste:
		if f == noms[noms.size() - 1]:
			continue
		var loin := 0.0
		for q: Array in FIGURES[f]["c"]:
			loin = maxf(loin, _depuis(_ici, q[0], q[1]).length())
		if loin < rayon - 0.75:
			return f
		if loin < moindre:
			moindre = loin
			mieux = f
	return mieux


static func _depuis(ici: Vector3, x: float, z: float) -> Vector2:
	return Vector2(ici.x + cos(ici.z) * x + sin(ici.z) * z, ici.y - sin(ici.z) * x + cos(ici.z) * z)


func _ajouter(nom: String) -> void:
	noms.append(nom)
	var f: Dictionary = FIGURES[nom]
	var tours: Array[float] = [0.0, 0.0]                                    # l'orientation reste continue d'une figure à l'autre
	for k in 6:
		var c: Array = f["c"][k]
		var p := _depuis(_ici, c[0], c[1])
		var milieu := Vector3(p.x, p.y, _ici.z + deg_to_rad(c[2]))
		for qui in 2:
			var defaut := [0.0, -0.23, 0.0] if qui == 0 else [0.0, 0.23, 180.0]
			var q: Array = f.get("m" if qui == 0 else "s", [])[k] if f.has("m" if qui == 0 else "s") else defaut
			var z: float = q[1] * ecart / 0.46
			var o := _depuis(milieu, q[0], z)
			var suite := _m if qui == 0 else _s
			var avant := suite[suite.size() - 1].z
			var lacet := milieu.z + deg_to_rad(q[2])
			if k == 0:
				tours[qui] = avant + wrapf(lacet - avant, -PI, PI) - lacet
			suite.append(Vector3(o.x, o.y, lacet + tours[qui]))
			if qui == 0:
				_m = suite
			else:
				_s = suite
		_prise.append(PRISES[f["prise"][k] if f.has("prise") else "fermee"])
		var st := PackedFloat32Array()
		for cle: String in ["cote", "bas", "cambre", "penche", "regard", "large"]:
			st.append(float(f[cle][k]) if f.has(cle) else 0.0)
		_style.append(st)
	var der: Array = f["c"][5]
	var fin := _depuis(_ici, der[0], der[1])
	_ici = Vector3(fin.x, fin.y, wrapf(_ici.z + deg_to_rad(der[2]), -PI, PI))


## La figure en cours au temps `b`.
func figure(b: float) -> String:
	var k := (floori(b) - PREPARATION) / 6
	return noms[k] if b >= PREPARATION and k < noms.size() else "entrée"


# --- Lecture : où sont les corps au temps b ----------------------------------------------------------------------------------------

func _cle(suite: PackedVector3Array, n: int) -> Vector3:
	return suite[clampi(n, 0, suite.size() - 1)]


## Le pied qui se pose au temps n : gauche (0) pour le meneur aux temps impairs, droit pour sa partenaire.
static func _pied_de(qui: int, n: int) -> int:
	return (n + 1 + qui) & 1


func _empreinte(qui: int, n: int, c: int) -> Vector3:
	var q := _cle(_m if qui == 0 else _s, n)
	var large: float = _style[clampi(n, 0, _style.size() - 1)][5] if qui == 0 else 0.0
	var x := (DEMI_PIED + large) * (1.0 if c == 0 else -1.0)
	return Vector3(q.x + cos(q.z) * x, 0, q.y - sin(q.z) * x)


## Place (x, z) et orientation du corps, sans à-coup.
func _corps(suite: PackedVector3Array, qui: int, b: float) -> Vector3:
	var t := b - RETARD
	var i := floori(t)
	var u := t - i
	var p: Array[Vector3] = []
	for k in range(i - 1, i + 3):
		var q := _cle(suite, k)
		var e := _empreinte(qui, k, _pied_de(qui, k))
		p.append(Vector3(lerpf(q.x, e.x, 0.42), lerpf(q.y, e.z, 0.42), q.z))
	return p[1].cubic_interpolate(p[2], p[0], p[3], u)


func _melange_prise(b: float) -> PackedFloat32Array:
	var i := floori(b)
	var u := smoothstep(0.05, 0.95, b - i)
	var a: Array = _prise[clampi(i, 0, _prise.size() - 1)]
	var z: Array = _prise[clampi(i + 1, 0, _prise.size() - 1)]
	var r := PackedFloat32Array()
	for k in 5:
		r.append(lerpf(a[k], z[k], u))
	return r


func _melange_style(b: float) -> PackedFloat32Array:
	var i := floori(b)
	var u := smoothstep(0.0, 1.0, b - i)
	var a := _style[clampi(i, 0, _style.size() - 1)]
	var z := _style[clampi(i + 1, 0, _style.size() - 1)]
	var r := PackedFloat32Array()
	for k in 6:
		r.append(lerpf(a[k], z[k], u))
	return r


static func _hauteur(b: float) -> float:
	var t := fposmod(b, 3.0) * 2.0
	var i := int(t)
	return cubic_interpolate(MONTEE[i], MONTEE[(i + 1) % 6], MONTEE[(i + 5) % 6], MONTEE[(i + 2) % 6], t - i)


## Remplit les attitudes du meneur et de sa partenaire, dans le repère de la danse.
func attitudes(b: float, om: Ossature, os: Ossature, pm: Pose, ps: Pose) -> void:
	b = maxf(b, 0.0)
	_assurer(floori(b) + 2)
	var prise := _melange_prise(b)
	var style := _melange_style(b)
	var calme := smoothstep(0.0, float(PREPARATION), b)                      # l'élan vient avec la première figure
	var h := lerpf(-0.02, _hauteur(b), calme)
	_jambes(pm, _m, 0, b, h - style[1], calme)
	_jambes(ps, _s, 1, b, h - style[1] * 0.62, calme)
	# --- Bustes et têtes
	for qui in 2:
		var p := pm if qui == 0 else ps
		var suite := _m if qui == 0 else _s
		var c := _corps(suite, qui, b)
		var vite := (_corps(suite, qui, b + 0.12).z - _corps(suite, qui, b - 0.12).z) / 0.24        # radians par temps
		var cote := deg_to_rad(style[0]) * (1.0 if qui == 0 else -1.0)                              # vus de face, ils penchent ensemble
		var pli := deg_to_rad(style[3]) if qui == 0 else -deg_to_rad(style[2])
		p.b_bassin = Pose.tourne(c.z, pli * (0.40 if qui == 0 else 0.62) + 0.02, cote * 0.35 + vite * 0.012)
		p.b_buste = Pose.tourne(c.z + clampf(vite * 0.085, -0.16, 0.16), pli - (0.015 if qui == 0 else 0.055), cote + clampf(vite * 0.03, -0.07, 0.07))
	var tete_m := om.epaule_estimee(pm, 0).lerp(om.epaule_estimee(pm, 1), 0.5) + pm.b_buste * Vector3(0, 0.22, 0.02)
	var tete_s := os.epaule_estimee(ps, 0).lerp(os.epaule_estimee(ps, 1), 0.5) + ps.b_buste * Vector3(0, 0.22, 0.02)
	pm.b_tete = _regard(pm, tete_m, tete_s, style[4], 0.52, 0.0)
	ps.b_tete = _regard(ps, tete_s, tete_m, style[4], 0.62, -0.10)
	_bras(b, prise, om, os, pm, ps)


func _jambes(p: Pose, suite: PackedVector3Array, qui: int, b: float, h: float, calme: float) -> void:
	p.debout()
	var c := _corps(suite, qui, b)
	p.bassin = Vector3(c.x, h, c.y)
	var talons := clampf((h + 0.004) / 0.04, 0.0, 1.0) * 0.46
	for pied in 2:
		var n := floori(b)
		if _pied_de(qui, n) != pied:
			n -= 1
		var a := _empreinte(qui, n, pied)
		var z := _empreinte(qui, n + 2, pied)
		var u := clampf((b - (n + 2 - VOL)) / VOL, 0.0, 1.0)
		var s := smoothstep(0.0, 1.0, u)
		var loin := a.distance_to(z)
		# Le pied frôle l'autre en passant.
		var appui := _empreinte(qui, n + 1, 1 - pied)
		var dehors := (z - appui)
		var mi := a.lerp(z, 0.5).lerp(appui + dehors.normalized() * DEMI_PIED * 1.7, 0.55 if loin > 0.12 else 0.0)
		p.pied[pied] = a.lerp(mi, s).lerp(mi.lerp(z, s), s) + Vector3(0, (0.022 + 0.05 * loin) * sin(PI * u) * clampf(loin * 9.0, 0.0, 1.0), 0)
		# En appui, il pivote sur la pointe avec le corps ; en l'air, il va vers sa nouvelle orientation.
		var pose_ := _cle(suite, n).z
		var part := _corps(suite, qui, minf(b, n + 2 - VOL)).z
		var tour := pose_ + clampf(part - pose_, -1.9, 1.9) * 0.88 * smoothstep(0.0, 0.5, b - n)
		p.pied_lacet[pied] = lerpf(tour, _cle(suite, n + 2).z, s) + (0.10 if pied == 0 else -0.10)
		# Talon ou pointe en premier, selon qu'on avance ou qu'on recule ; puis le talon se décolle pour repartir.
		var q := _cle(suite, n + 2).z
		var avance := (z - a).dot(Vector3(sin(q), 0, cos(q)))
		var attaque := clampf(-avance * 0.75, -0.24, 0.40)
		var depart := smoothstep(-0.34, 0.12, (b - (n + 2 - VOL)) / VOL) * (1.0 - smoothstep(0.35, 0.85, u)) * clampf(loin * 6.0, 0.0, 1.0)
		var arrivee := smoothstep(0.55, 1.0, u) * attaque
		var q0 := _cle(suite, n).z
		var venait := (a - _empreinte(qui, n - 2, pied)).dot(Vector3(sin(q0), 0, cos(q0)))
		arrivee += (1.0 - smoothstep(0.0, 0.26, b - n)) * clampf(-venait * 0.75, -0.24, 0.40) * (1.0 if u <= 0.0 else 0.0)
		p.pied_leve[pied] = maxf(talons * calme, 0.50 * depart) + arrivee
		p.genou[pied] = 0.10


## La tête cherche le visage de l'autre, sans dépasser ce qu'un cou permet, ou regarde au loin par-dessus son épaule.
func _regard(p: Pose, moi: Vector3, autre: Vector3, loin: float, ouvre: float, haut: float) -> Basis:
	var corps := atan2(p.b_buste.z.x, p.b_buste.z.z)
	var d := autre - moi
	var a := wrapf(atan2(d.x, d.z) - corps, -PI, PI)
	var lim := 1.15
	if absf(a) > lim:                                                     # derrière lui : la tête revient doucement devant
		a = signf(a) * lim * (PI - absf(a)) / (PI - lim)
	var pente := clampf(-atan2(d.y, maxf(Vector2(d.x, d.z).length(), 0.3)), -0.5, 0.5)
	var roule := asin(clampf(-p.b_buste.x.y, -0.9, 0.9)) * 0.4
	return Pose.tourne(corps + lerpf(a, ouvre, loin), lerpf(pente * 0.7, haut, loin), roule)


# --- Bras et mains ---------------------------------------------------------------------------------------------------------------------

func _bras(b: float, prise: PackedFloat32Array, om: Ossature, os: Ossature, pm: Pose, ps: Pose) -> void:
	var em := [om.epaule_estimee(pm, 0), om.epaule_estimee(pm, 1)]
	var es := [os.epaule_estimee(ps, 0), os.epaule_estimee(ps, 1)]
	var ferme := clampf(prise[2] * 0.6 + prise[3] * 0.4, 0.0, 1.0)
	var devant_m := _plat(pm.b_buste.z)
	var devant_s := _plat(ps.b_buste.z)
	var ensemble := (devant_m + devant_s) * 0.5                             # nul face à face, vers l'avant côte à côte
	# --- Bras libres : repliés pendant les tours, ouverts quand on s'éloigne.
	var etend := (1.0 - ferme) * (1.0 - prise[1])
	pm.haut[1] = Vector3(0.26, -0.93, -0.20).lerp(Vector3(0.95, -0.22, -0.12), etend)
	pm.avant[1] = Vector3(-0.62, -0.42, -0.52).lerp(Vector3(0.95, 0.10, 0.20), etend)
	ps.haut[0] = Vector3(0.62, -0.70, 0.30).lerp(Vector3(0.95, -0.18, -0.10), etend)
	ps.avant[0] = Vector3(-0.72, -0.10, 0.68).lerp(Vector3(0.95, 0.16, 0.18), etend)
	# --- Les mains tenues : gauche du meneur, droite de la partenaire.
	var milieu: Vector3 = (em[0] + es[1]) * 0.5
	var dehors := _plat(pm.b_buste.x - ps.b_buste.x)
	var cote: Vector3 = milieu + dehors * 0.37 + Vector3(0, 0.0 + 0.02 * sin(b * TAU / 3.0), 0)
	var bas: Vector3 = milieu + Vector3(0, -0.29, 0) + ensemble * 0.30 + dehors * 0.05
	var arche: Vector3 = (es[0] + es[1]) * 0.5 + Vector3(0, 0.47 * os.epaules / 1.40, 0)
	arche = arche.lerp(em[0] + Vector3(0, 0.45, 0), 0.38)
	var j := bas.lerp(cote, ferme).lerp(arche, prise[1])
	for tour in 3:                                                          # à portée des deux bras
		j = _a_portee(j, em[0], om.portee_bras() + PORTE_MAIN * 0.6)
		j = _a_portee(j, es[1], os.portee_bras() + PORTE_MAIN * 0.6)
	var vers := _plat(es[1] - em[0])
	var doigts_m := (vers * 0.45 + dehors * 0.75 + Vector3(0, 0.45, 0)).lerp(vers + Vector3(0, 0.1, 0), 1.0 - ferme).lerp(Vector3(0, 1.0, 0) + vers * 0.35, prise[1])
	var paume_m := (vers * 0.85 + Vector3(0, 0.25, 0) - dehors * 0.35).lerp(Vector3(0, 1.0, 0), 1.0 - ferme).lerp(vers + Vector3(0, 0.2, 0), prise[1])
	var doigts_s := (-vers * 0.30 + dehors * 0.60 + Vector3(0, 0.60, 0)).lerp(-vers + Vector3(0, 0.05, 0), 1.0 - ferme).lerp(Vector3(0, 1.0, 0) - vers * 0.30, prise[1])
	_tenir(pm, 0, j, doigts_m, paume_m, prise[0], Vector3(0.35, -1.0, -0.25), pm.b_buste)
	_tenir(ps, 1, j, doigts_s, -paume_m, prise[0], Vector3(-0.40, -1.0, -0.20), ps.b_buste)
	# --- La droite du meneur dans le dos de sa partenaire, sous l'omoplate.
	if prise[2] > 0.001:
		var dos: Vector3 = (es[0] + es[1]) * 0.5 + ps.b_buste * Vector3(0.115, -0.165, -0.105)
		pm.main[1] = dos
		pm.main_force[1] = prise[2]
		pm.coude[1] = pm.b_buste * Vector3(-1.0, -0.42, 0.0)
		pm.doigts[1] = ps.b_buste * Vector3(-0.92, 0.22, -0.30)
		pm.paume[1] = ps.b_buste * Vector3(-0.25, 0.0, 1.0)
		pm.paume_force[1] = prise[2]
	# --- Sa gauche posée en haut du bras du meneur.
	if prise[3] > 0.001:
		ps.main[0] = em[1] + pm.b_buste * Vector3(-0.035, 0.055, 0.095)
		ps.main_force[0] = prise[3]
		ps.coude[0] = ps.b_buste * Vector3(1.0, -0.55, -0.10)
		ps.doigts[0] = pm.b_buste * Vector3(-0.25, 0.10, -1.0)
		ps.paume[0] = pm.b_buste * Vector3(0.35, -1.0, -0.10)
		ps.paume_force[0] = prise[3]
	# --- Les deux autres mains, quand elles se tiennent aussi.
	if prise[4] > 0.001:
		var j2: Vector3 = (em[1] + es[0]) * 0.5 + Vector3(0, -0.29, 0) + ensemble * 0.25
		for tour in 2:
			j2 = _a_portee(j2, em[1], om.portee_bras() + PORTE_MAIN * 0.6)
			j2 = _a_portee(j2, es[0], os.portee_bras() + PORTE_MAIN * 0.6)
		var v2 := _plat(es[0] - em[1])
		_tenir(pm, 1, j2, v2 + Vector3(0, 0.1, 0), Vector3.UP, prise[4], Vector3(-0.35, -1.0, -0.25), pm.b_buste)
		_tenir(ps, 0, j2, -v2 + Vector3(0, 0.05, 0), Vector3.DOWN, prise[4], Vector3(0.40, -1.0, -0.20), ps.b_buste)


static func _plat(v: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if v.length_squared() > 0.0001 else Vector3.ZERO


static func _a_portee(j: Vector3, epaule: Vector3, l: float) -> Vector3:
	var d := j - epaule
	return epaule + d.normalized() * l if d.length() > l else j


## La main `c` tient le point `j` au creux de sa paume.
static func _tenir(p: Pose, c: int, j: Vector3, doigts: Vector3, paume: Vector3, f: float, coude: Vector3, buste: Basis) -> void:
	if f <= 0.001:
		return
	var d := doigts.normalized() if doigts.length_squared() > 0.0001 else Vector3.UP
	var n := paume - d * paume.dot(d)
	n = n.normalized() if n.length_squared() > 0.0001 else Vector3.DOWN
	var but := j - d * PORTE_MAIN - n * 0.018
	p.main[c] = p.main[c].lerp(but, f / maxf(f + p.main_force[c], 0.001)) if p.main_force[c] > 0.001 else but
	p.main_force[c] = clampf(p.main_force[c] + f, 0.0, 1.0)
	p.coude[c] = buste * coude
	p.doigts[c] = d
	p.paume[c] = n
	p.paume_force[c] = maxf(p.paume_force[c], f)


# --- Fin de la danse -----------------------------------------------------------------------------------------------------------------------

const FIN := 3.6                         # secondes

## La danse s'arrête au temps `b` ; `t` secondes plus tard, ils se sont écartés sans se lâcher la main, il s'incline et
## elle fait sa révérence, puis ils se redressent.
func attitudes_fin(b: float, t: float, om: Ossature, os: Ossature, pm: Pose, ps: Pose) -> void:
	var file := minf(t, 0.5) / Ambiance.TEMPS * (1.0 - minf(t, 0.5))         # le mouvement s'éteint au lieu de se figer
	attitudes(b + file, om, os, pm, ps)
	var f := fin(b)
	var a := smoothstep(1.05, 1.75, t) - smoothstep(2.65, 3.45, t)
	var tenue := smoothstep(0.1, 0.7, t) * (1.0 - smoothstep(1.35, 1.85, t))
	var qm := Pose.new().debout(om.ecart)
	var qs := Pose.new().debout(os.ecart)
	Attitudes.reverence(qm, a * 0.8, om.dame)
	Attitudes.reverence(qs, a * 0.9, os.dame)
	qm.deplacer(Transform3D(Basis(Vector3.UP, f[0].z), Vector3(f[0].x, 0, f[0].y)))
	qs.deplacer(Transform3D(Basis(Vector3.UP, f[1].z), Vector3(f[1].x, 0, f[1].y)))
	var j := (om.epaule_estimee(qm, 0) + os.epaule_estimee(qs, 1)) * 0.5 + Vector3(0, -0.30 - 0.05 * a, 0)
	var vers := _plat(os.epaule_estimee(qs, 1) - om.epaule_estimee(qm, 0))
	_tenir(qm, 0, j, vers + Vector3(0, 0.1, 0), Vector3.UP, tenue, Vector3(0.35, -1.0, -0.25), qm.b_buste)
	_tenir(qs, 1, j, -vers, Vector3.DOWN, tenue, Vector3(-0.4, -1.0, -0.2), qs.b_buste)
	pm.melanger(qm, t / 1.05)
	ps.melanger(qs, (t - 0.06) / 1.05)


## Où ils finissent : face à face, à un pas l'un de l'autre. Renvoie [meneur, partenaire] (x, z, orientation).
func fin(b: float) -> Array[Vector3]:
	_assurer(floori(b) + 2)
	var a := _corps(_m, 0, b)
	var z := _corps(_s, 1, b)
	var d := Vector2(z.x - a.x, z.y - a.y)
	d = d.normalized() if d.length() > 0.05 else Vector2(sin(a.z), cos(a.z))
	var mi := Vector2(a.x + z.x, a.y + z.y) * 0.5
	var r: Array[Vector3] = [Vector3(mi.x - d.x * 0.61, mi.y - d.y * 0.61, atan2(d.x, d.y)), Vector3(mi.x + d.x * 0.61, mi.y + d.y * 0.61, atan2(-d.x, -d.y))]
	r[0].z = a.z + wrapf(r[0].z - a.z, -PI, PI)
	r[1].z = z.z + wrapf(r[1].z - z.z, -PI, PI)
	return r


## Combien la figure en cours est basse (renversé) : la caméra s'en approche.
func intensite(b: float) -> float:
	_assurer(floori(b) + 2)
	return clampf(_melange_style(b)[2] / 50.0, 0.0, 1.0)


## Milieu du couple au temps `b`.
func milieu(b: float) -> Vector2:
	_assurer(floori(b) + 2)
	var a := _corps(_m, 0, b)
	var z := _corps(_s, 1, b)
	return Vector2(a.x + z.x, a.y + z.y) * 0.5
