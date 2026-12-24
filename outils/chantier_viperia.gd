class_name ChantierViperia
extends RefCounted
## Construit la Forêt de Vipéria d'après PlanViperia : sol, pavé, chaudron, ruines, grand arbre, forêt, cascades, champignons
## de lune, cristaux, bougies, lys et glycines. Images : feuillage_viperia (0 glycine, 1 rameau, 2 lys, 3 buisson) et
## herbes_viperia (0 lierre, 1 fougère, 2 herbes, 3 un lys seul).

const FLAMME := Color(1.0, 0.66, 0.36)
const LUNE := Color(0.22, 0.95, 1.0)              # la lueur des champignons
const MAUVE := Color(0.72, 0.28, 1.0)             # celle du chaudron et des cristaux

const LAMPES := 0.26                               # force de toutes les lampes
const LIERRE := 10
const HERBES := 12
const BRIN := 13                                  # du lierre à grandes feuilles, pour ce qu'on voit de près

var f: Fabrique
var alea := RandomNumberGenerator.new()
var lac := ChantierLac.new()
var bandes: Array[Dictionary] = PlanViperia.bandes()

var _bosses := FastNoiseLite.new()


func batir(atelier: Fabrique) -> void:
	f = atelier
	alea.seed = 1313
	_bosses.seed = 5
	_bosses.frequency = 1.0
	_bosses.fractal_octaves = 4
	lac.f = f
	lac.alea.seed = 77
	nuit(f)
	f.vers_soleil = PlanViperia.vers_lune()
	f.section = "sol"
	_sol()
	f.section = "pave"
	_pave()
	f.section = "chaudron"
	_chaudron()
	f.section = "bougies"
	_bougies()
	f.section = "ruines"
	_ruines()
	f.section = "arbre"
	_grand_arbre()
	f.section = "rochers"
	_rochers()
	f.section = "cascades"
	_parois()
	f.section = "champignons"
	for c in PlanViperia.CHAMPIGNONS:
		_champignon(Vector3(c.x, _h(Vector2(c.x, c.y)), c.y), c.z, c.w)
	f.section = "cristaux"
	for c in PlanViperia.CRISTAUX:
		cristaux(f, Vector3(c.x, c.y, c.z), c.w, alea)
	f.section = "lanternes"
	for l: Array in PlanViperia.LANTERNES:
		lanterne(f, l[0], l[1], l[2])
	f.section = "portail"
	_mur_oublie()
	f.section = "porte"
	arche_de_lune(f, Transform3D(Basis(Vector3.UP, deg_to_rad(PlanViperia.PORTE_PLACE_LACET)), Vector3(PlanViperia.PORTE_PLACE.x, 0.10, PlanViperia.PORTE_PLACE.y)), alea)
	f.section = "curiosites"
	_pierre_runique()
	_grimoires()
	_bancs()
	f.section = "foret"
	_futs()
	f.section = "feuillage"
	_canopee()
	_sous_bois()
	f.section = "fleurs"
	_parterres()
	f.section = "devant"
	_premier_plan()
	f.section = "nenuphars"
	_nenuphars()
	for l in f.lampes:
		l["c"] = (l["c"] as Color) * LAMPES


## La lumière de nuit de Vipéria et de Psykoria : un ciel violet, la lune, des ombres bleutées.
static func nuit(f_: Fabrique) -> void:
	f_.soleil_ = Color(0.60, 0.56, 0.95)
	f_.ciel_haut = Color(0.23, 0.21, 0.38)
	f_.ciel_bas = Color(0.38, 0.31, 0.56)
	f_.rebond = Color(0.085, 0.070, 0.115)
	f_.penombre = Color(0.050, 0.042, 0.080)
	f_.ombrantes.append_array(["ecorce", "pierre_usee", "humus", "pave", "fonte", "enduit", "tuile"])
	f_.feuilles.append_array(["feuilles", "fleurs_nuit", "herbes", "lys", "nenuphar"])


# --- Outils --------------------------------------------------------------------------------------------------------------------

func _h(p: Vector2) -> float:
	return PlanViperia.sol(p, bandes)


## Distance au bord de l'eau ; négative dedans.
func _eau(p: Vector2) -> float:
	return PlanViperia.mare(p)


func _au_hasard(r: float) -> Vector3:
	return Vector3(alea.randf_range(-1, 1), alea.randf_range(-1, 1), alea.randf_range(-1, 1)) * r


## Une peau tendue sur des anneaux de points (fermés) ; les normales viennent des points eux-mêmes.
static func peau(f_: Fabrique, m: String, anneaux: Array[PackedVector3Array], centres: PackedVector3Array, uv: Vector2) -> void:
	var s := f_.surface(m)
	var debut := s.v.size()
	var n := anneaux[0].size()
	for j in anneaux.size():
		for i in n + 1:
			var k := i % n
			var du := anneaux[j][(k + 1) % n] - anneaux[j][(k - 1 + n) % n]
			var dv := anneaux[mini(j + 1, anneaux.size() - 1)][k] - anneaux[maxi(j - 1, 0)][k]
			var nor := du.cross(dv).normalized()
			var dehors := anneaux[j][k] - centres[j]
			if nor.length_squared() < 0.5:
				nor = dehors.normalized() if dehors.length_squared() > 0.000001 else Vector3.UP
			elif nor.dot(dehors) < 0.0:
				nor = -nor
			f_.sommet(s, anneaux[j][k], nor, Vector2(float(i) / n * uv.x, float(j) / (anneaux.size() - 1) * uv.y))
	for j in anneaux.size() - 1:
		for i in n:
			var o := debut + j * (n + 1) + i
			f_.carre(s, o, o + 1, o + n + 2, o + n + 1)


## Un tronc, une branche ou une racine : des anneaux noueux le long d'un chemin. `cotes_` : finesse ; `noueux` : profondeur des
## côtes de l'écorce ; `pied` : évasement au départ, en lobes de racines.
func _tige(chemin: PackedVector3Array, rayons: PackedFloat32Array, cotes_: int, noueux := 0.10, pied := 0.0, matiere := "ecorce") -> void:
	var anneaux: Array[PackedVector3Array] = []
	var graine := alea.randf() * 100.0
	var axe := (chemin[1] - chemin[0]).normalized()
	var cote := axe.cross(Vector3.RIGHT if absf(axe.x) < 0.8 else Vector3.BACK).normalized()
	var long := 0.0
	for j in chemin.size():
		var a := (chemin[mini(j + 1, chemin.size() - 1)] - chemin[maxi(j - 1, 0)]).normalized()
		cote = (cote - a * cote.dot(a)).normalized()
		var autre := a.cross(cote)
		if j > 0:
			long += chemin[j].distance_to(chemin[j - 1])
		var r := rayons[j]
		var evase := pied * exp(-long / maxf(rayons[0] * 0.75, 0.05))
		var pts := PackedVector3Array()
		for i in cotes_:
			var t := TAU * i / cotes_ + long * 0.10 / maxf(rayons[0], 0.05)
			var q := Vector3(cos(t) * 1.6, sin(t) * 1.6, long * 0.32 / maxf(rayons[0], 0.12) + graine)
			var cannele := absf(sin(t * 3.5 + graine + 2.4 * _bosses.get_noise_3d(q.x * 0.7, q.y * 0.7, q.z)))
			var e := 1.0 + noueux * (1.6 * _bosses.get_noise_3dv(q) + 0.9 * (cannele - 0.6))
			e += evase * (0.35 + 0.65 * pow(0.5 + 0.5 * cos(t * 5.0 + graine), 1.5))
			pts.append(chemin[j] + (cote * cos(t) + autre * sin(t)) * r * e)
		anneaux.append(pts)
	peau(f, matiere, anneaux, chemin, Vector2(maxf(roundf(TAU * rayons[0] * 0.8), 1.0), maxf(long, 0.2)))


## Un chemin lisse par ces points, avec le rayon rangé dans w.
static func courbe(points: Array[Vector4], pas := 5) -> Array:
	var c := PackedVector3Array()
	var r := PackedFloat32Array()
	var n := points.size()
	for k in n - 1:
		for i in (pas if k < n - 2 else pas + 1):
			var q := points[k].cubic_interpolate(points[k + 1], points[maxi(k - 1, 0)], points[mini(k + 2, n - 1)], float(i) / pas)
			c.append(Vector3(q.x, q.y, q.z))
			r.append(maxf(q.w, 0.004))
	return [c, r]


## Un rocher : une boule cabossée par du bruit, le dessous aplati. La mousse vient du shader (dessus des pierres).
static func rocher(f_: Fabrique, m: String, c: Vector3, r: Vector3, tourne: float, graine: float, bosse := 0.32, nu := 14, nv := 9, bruit: FastNoiseLite = null) -> void:
	var b := Basis(Vector3.UP, tourne)
	var anneaux: Array[PackedVector3Array] = []
	var centres := PackedVector3Array()
	for j in nv + 1:
		var v := lerpf(-PI * 0.5, PI * 0.5, float(j) / nv)
		var pts := PackedVector3Array()
		for i in nu:
			var u := TAU * i / nu
			var d := Vector3(cos(v) * cos(u), sin(v), cos(v) * sin(u))
			var e := 1.0 + bosse * (bruit.get_noise_3dv(d * 0.85 + Vector3.ONE * graine) + 0.45 * bruit.get_noise_3dv(d * 2.3 + Vector3.ONE * (graine + 9.0)))
			var q := Vector3(signf(d.x) * pow(absf(d.x), 0.82), signf(d.y) * pow(absf(d.y), 0.88), signf(d.z) * pow(absf(d.z), 0.82)) * e
			q.y = maxf(q.y, -0.55)
			pts.append(c + b * (q * r))
		anneaux.append(pts)
		centres.append(c)
	peau(f_, m, anneaux, centres, Vector2(roundf((r.x + r.z) * 2.6) + 1.0, r.y * 2.2 + 0.4))


## Un rocher posé sur le sol, avec un peu d'herbe et de fougère à son pied.
func _rocher(p: Vector2, r: Vector3, enfonce := 0.45, res := 14) -> void:
	for k in (5 if res > 13 else 2):
		var a := alea.randf() * TAU
		var q := p + Vector2(sin(a) * r.x, cos(a) * r.z) * alea.randf_range(0.85, 1.05)
		if _eau(q) > 0.05 and not _sur_un_chemin(q, 0.05):
			var t := alea.randf_range(0.20, 0.36)
			_carte(Vector3(q.x, _h(q) + t * 0.42, q.y), t, t, Vector3(sin(a), 0.8, cos(a)), [HERBES, 11, 3][k % 3], alea.randf_range(-0.3, 0.3), Vector3(sin(a), 0.2, cos(a)) + _au_hasard(0.3), 0.7, alea.randf_range(0.6, 1.1))
	rocher(f, "pierre_usee", Vector3(p.x, _h(p) + r.y * (0.55 - enfonce), p.y), r, alea.randf() * TAU, alea.randf() * 80.0, 0.34, res, int(res * 0.65), _bosses)


## Un bloc taillé, aux arêtes usées. `b` : son orientation.
static func bloc(f_: Fabrique, m: String, c: Vector3, t: Vector3, b := Basis.IDENTITY, usure := 0.05, graine := 0.0, bruit: FastNoiseLite = null) -> void:
	var s := f_.surface(m)
	var h := t * 0.5
	var arete := minf(minf(t.x, t.y), t.z) * 0.16
	for axe in 3:
		for cote: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axe] = cote
			var u := Vector3.ZERO
			u[(axe + 1) % 3] = 1.0
			var w := n.cross(u)
			var debut := s.v.size()
			for j in 4:
				for i in 4:
					var x: float = [-1.0, -0.90, 0.90, 1.0][i]
					var y: float = [-1.0, -0.90, 0.90, 1.0][j]
					var p := (n + u * x + w * y) * h
					var bords := int(i in [0, 3]) + int(j in [0, 3])
					p -= n * arete * 0.5 * bords
					var pousse := Vector3.ZERO
					if bruit:
						var q := p * 1.7 + Vector3.ONE * graine
						pousse = Vector3(bruit.get_noise_3dv(q), bruit.get_noise_3dv(q + Vector3(31, 0, 0)), bruit.get_noise_3dv(q + Vector3(0, 57, 0))) * usure
					var nor := (n + (u * signf(x) if i in [0, 3] else Vector3.ZERO) * 0.8 + (w * signf(y) if j in [0, 3] else Vector3.ZERO) * 0.8).normalized()
					f_.sommet(s, c + b * (p + pousse), b * nor, Vector2(p.dot(u), p.dot(w)) + Vector2(graine, graine * 0.7))
			for j in 3:
				for i in 3:
					var k := debut + j * 4 + i
					f_.carre(s, k, k + 1, k + 5, k + 4)


func _bloc(c: Vector3, t: Vector3, b := Basis.IDENTITY, usure := 0.06, m := "pierre_usee") -> void:
	var tremble := Basis.from_euler(_au_hasard(0.022))
	bloc(f, m, c + _au_hasard(0.012), t * alea.randf_range(0.985, 1.01), b * tremble, usure, alea.randf() * 40.0, _bosses)


## Une carte de feuilles ou de fleurs ; `planche` : feuillage (0 glycine, 1 rameau, 2 lys, 3 buisson) ou herbes (10 lierre, 11 fougère, 12 herbes, 13 un lys).
func _carte(p: Vector3, l: float, h: float, n: Vector3, image: int, tourne := 0.0, face := Vector3.ZERO, vent := 1.0, clarte := 1.0) -> void:
	carte(f, p, l, h, n, image, tourne, face, vent, clarte)


static func carte(f_: Fabrique, p: Vector3, l: float, h: float, n: Vector3, image: int, tourne := 0.0, face := Vector3.ZERO, vent := 1.0, clarte := 1.0) -> void:
	ChantierLac.carte(f_, "herbes" if image >= 10 else ("fleurs_nuit" if image in [0, 2] else "feuilles"), p, l, h, n, image % 10, tourne, face, vent, clarte)


static func glycine(f_: Fabrique, p: Vector3, t: float, angle: float, clarte := 1.0) -> void:
	for k in 2:
		var d := Vector3(sin(angle + k * 1.57), 0, cos(angle + k * 1.57))
		carte(f_, p + Vector3(0, -t * 0.5, 0), t * 0.98, t, d + Vector3(0, 0.3, 0), 0, 0.0, d, 1.0, clarte)


## Une touffe plantée en `p` : deux ou trois cartes croisées.
func _touffe(p: Vector3, t: float, image: int, clarte := 1.0, cartes := 2) -> void:
	var a := alea.randf() * PI
	for k in cartes:
		var d := Vector3(sin(a + PI * k / cartes), 0.12, cos(a + PI * k / cartes))
		var l := t * alea.randf_range(0.9, 1.15)
		_carte(p + Vector3(0, l * 0.46, 0), l, l, d * 0.5 + Vector3(0, 0.8, 0), image, alea.randf_range(-0.08, 0.08), d, 1.0, clarte * alea.randf_range(0.8, 1.15))


# --- Sol, pavé -----------------------------------------------------------------------------------------------------------------------

func _sol() -> void:
	var bosse := FastNoiseLite.new()
	bosse.seed = 12
	bosse.frequency = 0.22
	var centre := Vector2(-2.0, -2.0)
	var au := func(u: float, v: float) -> Vector3:
		var r := 0.3 + 20.0 * v + 42.0 * pow(v, 5.0)
		var p := centre + Vector2(sin(u * TAU), cos(u * TAU)) * r
		var chemin := INF
		for b in bandes:
			var q := LieuEnBandes._sur(b, p)
			chemin = minf(chemin, Vector2(q.x, q.z).distance_to(p) - float(b["demi"]))
		var libre := smoothstep(0.2, 1.8, chemin)
		return Vector3(p.x, PlanViperia.sol(p, bandes) + (bosse.get_noise_2d(p.x, p.y) * 0.45 + 1.8 * bosse.get_noise_2d(p.x * 0.3, p.y * 0.3) * smoothstep(12.0, 26.0, r)) * libre - 0.02, p.y)
	f.nappe("humus", au, 168, 84, Vector2(130, 40), Vector3.UP, true)
	var s := f.surface("humus")
	for i in s.v.size():
		s.uv[i] = Vector2(s.v[i].x + s.v[i].y * 0.7, s.v[i].z - s.v[i].y * 0.7)


func _pave() -> void:
	var s := f.surface("pave")
	var debut := s.v.size()
	f.nappe("pave", func(u: float, v: float) -> Vector3:
		var a := u * TAU
		return Vector3(sin(a), 0, cos(a)) * PlanViperia.pave(a) * v + Vector3(0, 0.004 - 0.05 * smoothstep(0.93, 1.0, v), 0), 72, 20, Vector2.ONE, Vector3.UP, true)
	for i in range(debut, s.v.size()):
		s.uv[i] = Vector2(s.v[i].x, s.v[i].z)
	# Le bord : de grosses dalles irrégulières, comme rongées par l'eau.
	var n := 44
	for k in n:
		var a := TAU * (k + 0.3 * sin(k * 2.7)) / n
		var r := PlanViperia.pave(a)
		var d := Vector3(sin(a), 0, cos(a))
		var l := TAU * r / n * alea.randf_range(0.92, 1.06)
		if Vector2(d.x, d.z).dot(PlanViperia.ARCHE.normalized()) > 0.97:
			continue
		_bloc(d * (r - alea.randf_range(0.02, 0.14)) + Vector3(0, -0.10, 0), Vector3(l, 0.22 + alea.randf_range(-0.01, 0.015), alea.randf_range(0.34, 0.52)), Basis(Vector3.UP, a), 0.10)
	# L'estrade : deux tours de pierres et un dallage.
	for rang in 2:
		var r: float = [PlanViperia.ESTRADE_R, PlanViperia.ESTRADE_R - 0.13][rang]
		var haut: float = [0.15, PlanViperia.ESTRADE_H][rang]
		var nb: int = [19, 17][rang]
		for k in nb:
			var a := TAU * (k + 0.12 * sin(k * 3.1 + rang) + 0.5 * rang) / nb
			_bloc(Vector3(sin(a), 0, cos(a)) * (r - 0.19) + Vector3(0, haut * 0.5 - 0.02, 0), Vector3(TAU * r / nb * alea.randf_range(0.96, 1.04), haut + 0.04 + alea.randf_range(-0.025, 0.012), 0.42), Basis(Vector3.UP, a + alea.randf_range(-0.05, 0.05)), 0.11)
	debut = s.v.size()
	f.nappe("pave", func(u: float, v: float) -> Vector3: return Vector3(sin(u * TAU), 0, cos(u * TAU)) * 1.05 * v + Vector3(0, PlanViperia.ESTRADE_H - 0.004, 0), 36, 8, Vector2.ONE, Vector3.UP, true)
	for i in range(debut, s.v.size()):
		s.uv[i] = Vector2(s.v[i].x + 1.3, s.v[i].z + 0.4)
	# Le gué : de grandes pierres plates dans l'eau (visuel : 690,645 ; 790,695 ; 550,690).
	for g: Vector4 in [Vector4(-0.36, 2.28, 0.60, 0.42), Vector4(0.16, 3.05, 0.52, 0.40), Vector4(-0.92, 3.02, 0.40, 0.32), Vector4(-0.42, 3.72, 0.52, 0.40), Vector4(-0.55, 4.55, 0.60, 0.44), Vector4(0.45, 4.15, 0.36, 0.28), Vector4(-1.45, 3.75, 0.34, 0.26)]:
		rocher(f, "pierre_usee", Vector3(g.x, -0.125, g.y), Vector3(g.z, 0.135, g.w), alea.randf_range(-0.3, 0.3), alea.randf() * 60.0, 0.22, 20, 8, _bosses)


# --- Chaudron ----------------------------------------------------------------------------------------------------------------------------

const PANSE: Array[Vector2] = [Vector2(0.0, 0.33), Vector2(0.20, 0.335), Vector2(0.37, 0.375), Vector2(0.52, 0.47), Vector2(0.62, 0.59), Vector2(0.66, 0.72), Vector2(0.645, 0.84), Vector2(0.60, 0.94), Vector2(0.568, 1.01), Vector2(0.572, 1.045), Vector2(0.625, 1.065), Vector2(0.648, 1.095), Vector2(0.632, 1.125), Vector2(0.575, 1.13), Vector2(0.535, 1.10), Vector2(0.52, 1.00)]

func _chaudron() -> void:
	f.tour("fonte", Vector3.ZERO, Peintre.lisse(PackedVector2Array(PANSE), false, 3), 48, true)
	for k in 3:
		var a := TAU * (k + 0.5) / 3.0
		var d := Vector3(sin(a), 0, cos(a))
		f.moulure("fonte", PackedVector3Array([d * 0.40 + Vector3(0, 0.44, 0), d * 0.47 + Vector3(0, 0.34, 0), d * 0.45 + Vector3(0, 0.26, 0)]), Fabrique.rond(1.0, 7), d, false, PackedFloat32Array([0.10, 0.065, 0.085]))
	for c: float in [-1.0, 1.0]:                    # les deux anses
		var anse := PackedVector3Array()
		for i in 17:
			var a := lerpf(-0.75, PI + 0.75, i / 16.0)
			anse.append(Vector3(c * (0.655 + 0.105 * sin(a)), 0.90 + 0.125 * cos(a), 0))
		f.moulure("fonte", anse, Fabrique.rond(0.027, 7), Vector3.BACK)
		for y: float in [0.80, 1.00]:
			f.boite("fonte", Vector3(c * 0.62, y, 0), Vector3(0.07, 0.07, 0.10), 0.2, true)
	# Les trois lunes, devant et derrière, posées sur la panse.
	var profil := Curve.new()
	profil.min_value = 0.0
	profil.max_value = 1.0
	for angle: float in [-4.0, 176.0]:
		var pose_ := func(u: float, v: float) -> Vector3:
			var y := lerpf(0.925, 0.705, v)
			var r := _rayon_panse(y) + 0.006
			var a := deg_to_rad(angle) + (u - 0.5) * 0.66 / 0.66
			return Vector3(sin(a) * r, y, cos(a) * r)
		f.nappe("trois_lunes", pose_, 12, 5, Vector2.ONE, Vector3(sin(deg_to_rad(angle)), 0, cos(deg_to_rad(angle))))
	# Le lierre qui passe par-dessus le bord, à gauche ; quelques brins au pied.
	f.tour("fonte", Vector3.ZERO, PackedVector2Array([Vector2(0.50, 0.255), Vector2(0.49, 0.315), Vector2(0.40, 0.335), Vector2(0.30, 0.34)]), 32, true)
	for k in 30:
		var a := deg_to_rad(alea.randf_range(-128.0, -40.0))
		var y := alea.randf_range(0.48, 1.14)
		var r := _rayon_panse(y) + 0.035
		var d := Vector3(sin(a), 0, cos(a))
		_carte(d * r + Vector3(0, y - 0.06, 0), alea.randf_range(0.24, 0.36), alea.randf_range(0.28, 0.44), d + Vector3(0, 0.35, 0), BRIN, alea.randf_range(-0.7, 0.7), d + _au_hasard(0.35), 0.15, alea.randf_range(0.35, 0.75))
	for k in 26:
		var a := alea.randf() * TAU
		var d := Vector3(sin(a), 0, cos(a))
		_carte(d * alea.randf_range(0.50, 0.78) + Vector3(0, 0.30, 0), 0.30, 0.20, d + Vector3(0, 0.6, 0), 3, alea.randf() * TAU, d + Vector3(0, 0.8, 0), 0.2, alea.randf_range(0.3, 0.6))
	# Sa lumière : la potion au-dessus, la braise violette et rose dessous.
	f.lampe(Vector3(0, 1.55, 0), Color(0.80, 0.52, 0.95) * 6.0, 5.5)
	f.lampe(Vector3(0, 1.45, 0.35), Color(0.95, 0.60, 0.95) * 3.0, 3.0)
	for k in 6:
		var a := TAU * k / 6.0
		f.lampe(Vector3(sin(a) * 0.92, 0.36, cos(a) * 0.92), Color(1.0, 0.50, 0.40) * 3.6, 1.35)
		f.lampe(Vector3(sin(a) * 2.1, 0.45, cos(a) * 2.1), Color(1.0, 0.62, 0.62) * 1.7, 2.6)


static func _rayon_panse(y: float) -> float:
	for i in range(1, 12):
		if y <= PANSE[i].y:
			return lerpf(PANSE[i - 1].x, PANSE[i].x, (y - PANSE[i - 1].y) / maxf(PANSE[i].y - PANSE[i - 1].y, 0.001))
	return 0.63


# --- Bougies, lanternes, cristaux, champignons -------------------------------------------------------------------------------------------------

func _bougies() -> void:
	_bloc(Vector3(0.90, 0.33, 0.26), Vector3(0.34, 0.16, 0.26), Basis(Vector3.UP, 0.4))         # le petit bloc sous les deux grandes
	for b: Array in PlanViperia.BOUGIES:
		bougie(f, Vector3(b[0], b[1], b[2]), b[3], float(b[4]) * 1.15, alea)
	# Sur l'escalier, sous les arches et près du portail (la hauteur est celle du sol).
	for b in PlanViperia.autres_bougies():
		bougie(f, Vector3(b.x, b.y, b.z), b.w, 0.05, alea)


static func bougie(f_: Fabrique, p: Vector3, h: float, r: float, alea_: RandomNumberGenerator) -> void:
	var avant := f_.lueur_propre
	var s := f_.surface("cire")
	var debut := s.v.size()
	f_.tour("cire", p, PackedVector2Array([Vector2(r * 1.35, 0.0), Vector2(r * 1.12, 0.02), Vector2(r, 0.05), Vector2(r * 0.98, h * 0.7), Vector2(r * 1.04, h - 0.012), Vector2(r * 0.9, h), Vector2(r * 0.5, h - 0.015), Vector2(0.0, h - 0.02)]), 12)
	for k in 3:                     # coulures
		var a := alea_.randf() * TAU
		f_.moulure("cire", PackedVector3Array([p + Vector3(sin(a) * r, h - 0.01, cos(a) * r), p + Vector3(sin(a) * r * 1.02, h * alea_.randf_range(0.35, 0.75), cos(a) * r * 1.02)]), Fabrique.rond(1.0, 5), Vector3(cos(a), 0, -sin(a)), false, PackedFloat32Array([0.010, 0.016]))
	for i in range(debut, s.v.size()):              # la cire luit près de la flamme
		s.uv2[i] = Vector2(lerpf(0.34, 1.0, pow(clampf((s.v[i].y - p.y) / h, 0.0, 1.0), 1.6)), 0)
	f_.lueur_propre = avant
	f_.ampoule(p + Vector3(0, h + 0.05, 0), 0.34, Color(1.0, 0.52, 0.16) * 0.55)
	f_.lampe(p + Vector3(0, h + 0.10, 0), FLAMME * 1.35, 1.9)


## Une lanterne à six vitres, pendue à une chaîne ; `p` : le point d'accroche.
static func lanterne(f_: Fabrique, p: Vector3, t: float, fil: float, vitre := "vitre_lampe", feu := FLAMME) -> void:
	var maillons := maxi(int(fil / 0.055), 2)
	for k in maillons:
		var c := p + Vector3(0, -fil * (k + 0.5) / maillons, 0)
		var m := PackedVector3Array()
		for i in 8:
			var a := TAU * i / 8.0
			var d := Vector3(cos(a) * 0.014, sin(a) * fil / maillons * 0.62, 0)
			m.append(c + (d if k % 2 else Vector3(0, d.y, d.x)))
		f_.moulure("laiton", m, Fabrique.rond(0.005, 4), Vector3.BACK if k % 2 else Vector3.RIGHT, true)
	var q := p + Vector3(0, -fil - t, 0)
	f_.tour(vitre, q, PackedVector2Array([Vector2(0.155, 0.15) * t, Vector2(0.205, 0.62) * t]), 6)
	f_.tour("laiton", q, PackedVector2Array([Vector2(0.0, -0.03) * t, Vector2(0.03, 0.0) * t, Vector2(0.05, 0.03) * t, Vector2(0.12, 0.07) * t, Vector2(0.185, 0.10) * t, Vector2(0.19, 0.14) * t, Vector2(0.15, 0.155) * t]), 6)
	f_.tour("laiton", q, PackedVector2Array([Vector2(0.20, 0.61) * t, Vector2(0.262, 0.62) * t, Vector2(0.258, 0.66) * t, Vector2(0.17, 0.74) * t, Vector2(0.155, 0.80) * t, Vector2(0.10, 0.84) * t, Vector2(0.06, 0.90) * t, Vector2(0.035, 0.94) * t, Vector2(0.0, 1.0) * t]), 6)
	for k in 6:
		var d := Vector3(sin(TAU * k / 6.0), 0, cos(TAU * k / 6.0))
		f_.moulure("laiton", PackedVector3Array([q + d * 0.163 * t + Vector3(0, 0.14 * t, 0), q + d * 0.213 * t + Vector3(0, 0.63 * t, 0)]), Fabrique.rond(0.016 * t, 4), Vector3(d.z, 0, -d.x))
	f_.ampoule(q + Vector3(0, 0.36 * t, 0), 0.85 * t, (Color(1.0, 0.56, 0.24) if vitre == "vitre_lampe" else feu) * 0.42)
	f_.lampe(q + Vector3(0, 0.36 * t, 0), feu * (5.0 + 5.0 * t), 2.8 + 2.4 * t)


## Un bouquet de cristaux à six pans ; le plus grand au milieu.
static func cristaux(f_: Fabrique, p: Vector3, t: float, alea_: RandomNumberGenerator) -> void:
	var s := f_.surface("amethyste")
	for k in 7:
		var a := TAU * k / 6.0 + alea_.randf_range(-0.3, 0.3)
		var incline := 0.0 if k == 6 else alea_.randf_range(0.35, 0.72)
		var axe := Vector3(sin(a) * sin(incline), cos(incline), cos(a) * sin(incline))
		var h := t * (1.0 if k == 6 else alea_.randf_range(0.42, 0.72))
		var r := h * alea_.randf_range(0.13, 0.17)
		var cote := axe.cross(Vector3.RIGHT if absf(axe.x) < 0.8 else Vector3.BACK).normalized()
		var de := p + axe * (-0.05 * t) + Vector3(axe.x, 0, axe.z) * 0.12 * t
		for i in 6:
			var u := cote.rotated(axe, TAU * i / 6.0)
			var v := cote.rotated(axe, TAU * (i + 1) / 6.0)
			var n := (u + v).normalized()
			var haut := h * (0.70 + 0.05 * sin(i * 2.2 + k))
			var haut2 := h * (0.70 + 0.05 * sin(((i + 1) % 6) * 2.2 + k))
			var o := s.v.size()
			for q: Array in [[de + u * r * 0.86, 0.0], [de + v * r * 0.86, 0.0], [de + v * r + axe * haut2, 0.7], [de + u * r + axe * haut, 0.7]]:
				f_.sommet(s, q[0], n, Vector2(i / 6.0, q[1]))
			f_.carre(s, o, o + 1, o + 2, o + 3)
			o = s.v.size()
			f_.sommet(s, de + u * r + axe * haut, (n + axe * 0.6).normalized(), Vector2(i / 6.0, 0.7))
			f_.sommet(s, de + v * r + axe * haut2, (n + axe * 0.6).normalized(), Vector2(i / 6.0, 0.7))
			f_.sommet(s, de + axe * h, (n + axe * 0.6).normalized(), Vector2(i / 6.0, 1.0))
			s.idx.append_array([o, o + 2, o + 1] if (s.v[o + 1] - s.v[o]).cross(s.v[o + 2] - s.v[o]).dot(s.n[o]) > 0.0 else [o, o + 1, o + 2])
	f_.ampoule(p + Vector3(0, t * 0.45, 0), t * 1.35, Color(0.72, 0.30, 1.0) * 0.32)
	f_.lampe(p + Vector3(0, t * 0.8, 0), Color(0.74, 0.34, 1.0) * (2.0 + 2.2 * t), 1.4 + 1.8 * t)


func _champignon(p: Vector3, h: float, l: float) -> void:
	champignon(f, p, h, l, alea)


static func champignon(f_: Fabrique, p: Vector3, h: float, l: float, alea_: RandomNumberGenerator, lueur := LUNE, chair := "champi") -> void:
	var penche := Vector3(alea_.randf_range(-0.16, 0.16), 0, alea_.randf_range(-0.16, 0.16)) * h
	var pied := PackedVector3Array()
	for i in 7:
		var t := i / 6.0
		pied.append(p + Vector3(0, -0.04 + (h - 0.16 * l) * t, 0) + penche * t * t)
	f_.moulure(chair + "_pied", pied, Fabrique.rond(1.0, 9), Vector3.RIGHT, false, PackedFloat32Array([0.105 * l, 0.075 * l, 0.060 * l, 0.055 * l, 0.055 * l, 0.062 * l, 0.085 * l]))
	var c := pied[6]
	var r := l * 0.5
	var chapeau := Peintre.lisse(PackedVector2Array([Vector2(r * 0.98, -0.06 * l), Vector2(r * 1.02, 0.0), Vector2(r * 0.92, 0.16 * l), Vector2(r * 0.66, 0.30 * l), Vector2(r * 0.34, 0.385 * l), Vector2(0.0, 0.41 * l)]), false, 4)
	var base := f_.pose
	f_.pose = base * Transform3D(Basis.from_euler(Vector3(penche.z, 0, -penche.x) / h * 0.9), c)
	f_.tour(chair + "_chapeau", Vector3.ZERO, chapeau, 22, true)
	f_.tour(chair + "_lames", Vector3.ZERO, PackedVector2Array([Vector2(0.05 * l, 0.06 * l), Vector2(r * 0.55, 0.05 * l), Vector2(r * 0.98, -0.06 * l)]), 22, true)
	f_.pose = base
	f_.ampoule(c + Vector3(0, 0.05 * l, 0), l * 1.7, lueur * 0.30)
	f_.lampe(c + Vector3(0, -0.05 * l, 0), lueur * (1.5 + 4.2 * l), 1.0 + 2.6 * l)


# --- Ruines --------------------------------------------------------------------------------------------------------------------------------

func _ruines() -> void:
	var axe2 := PlanViperia.arcade_axe()
	var face2 := PlanViperia.arcade_face()
	var axe := Vector3(axe2.x, 0, axe2.y)
	var face := Vector3(face2.x, 0, face2.y)
	var b := Basis(axe, Vector3.UP, axe.cross(Vector3.UP).normalized() * -1.0)
	b = Basis(axe, Vector3.UP, face) if axe.cross(Vector3.UP).dot(face) > 0.0 else Basis(-axe, Vector3.UP, face)
	var arcs: Array[Array] = []                  # milieu, rayon, hauteur de naissance
	for i in 4:
		var q := PlanViperia.PILIERS[i]
		_pilier(Vector3(q.x, PlanViperia.TERRASSE_H, q.y), b, q.z)
		if i < 3:
			var z := PlanViperia.PILIERS[i + 1]
			arcs.append([Vector3((q.x + z.x) * 0.5, PlanViperia.TERRASSE_H + z.z + 0.21, (q.y + z.y) * 0.5), Vector2(q.x - z.x, q.y - z.y).length() * 0.5 - 0.27])
	for i in 3:
		_arc(arcs[i][0], b, arcs[i][1], 0.36, 0.50)
	# Ce qui reste du mur, au-dessus des piliers.
	for i in range(1, 3):
		var q := PlanViperia.PILIERS[i]
		for k in 3:
			_bloc(Vector3(q.x, PlanViperia.TERRASSE_H + q.z + 0.42 + 0.25 * k, q.y), Vector3(0.40 + 0.16 * k, 0.25, 0.46), b)
	# L'escalier : six marches de grosses pierres, deux par marche.
	var pied_ := PlanViperia.ARCHE + face2 * 2.05
	for k in 6:
		var y := PlanViperia.TERRASSE_H * (k + 1) / 6.0
		var c := pied_ - face2 * (0.30 * k + 0.06)
		for m in 3:
			var x := (m - 1) * 0.58 + 0.05 * sin(k * 2.0 + m)
			_bloc(Vector3(c.x, y - 0.13, c.y) + axe * x, Vector3(0.57, 0.27, 0.44), b, 0.07)
	for c: float in [-1.0, 1.0]:                # les murets qui bordent l'escalier
		for k in 5:
			var q := pied_ - face2 * (0.32 * k + 0.15) + axe2 * c * 1.05
			_bloc(Vector3(q.x, PlanViperia.TERRASSE_H * (k + 0.6) / 6.0 - 0.10, q.y), Vector3(0.36, 0.46, 0.40), b, 0.09)
	# Des pierres tombées, et un tambour de colonne.
	for q: Vector4 in [Vector4(-5.9, -0.95, 0.5, 0.9), Vector4(-0.75, -6.3, 0.42, 0.3), Vector4(-0.35, -7.0, 0.55, 1.4), Vector4(-6.6, -4.6, 0.5, 2.0), Vector4(-6.9, -10.2, 0.45, 0.5), Vector4(-1.9, -9.7, 0.5, 1.1)]:
		_bloc(Vector3(q.x, _h(Vector2(q.x, q.y)) + 0.10, q.y), Vector3(q.z * 1.2, q.z * 0.75, q.z * 0.8), Basis.from_euler(Vector3(0.2, q.w, 0.25)), 0.09)
	# Le lierre : épais sur le dessus, pendant devant les piliers.
	for i in 3:
		var c: Vector3 = arcs[i][0]
		for k in 105:
			var a := alea.randf_range(0.10, PI - 0.02) if i > 0 else alea.randf_range(0.0, PI * 0.42)
			var r := float(arcs[i][1]) + alea.randf_range(0.16, 0.62) + (0.22 if a < 0.9 or a > 2.3 else 0.0)
			var p := c + axe * cos(a) * r + Vector3(0, sin(a) * r, 0) + face * alea.randf_range(-0.30, 0.30)
			var n := axe * cos(a) + Vector3(0, sin(a), 0) + face * signf(alea.randf() - 0.35) * 0.8
			_carte(p, alea.randf_range(0.34, 0.62), alea.randf_range(0.34, 0.62), n, BRIN if k % 3 else 3, alea.randf() * TAU, n + _au_hasard(0.5), 0.35, alea.randf_range(0.7, 1.3))
	for i in 4:
		var q := PlanViperia.PILIERS[i]
		var c := Vector3(q.x, 0, q.y)
		for k in 20:
			var cote := face if k % 3 else axe * (1.0 if k % 2 else -1.0)
			var travers := axe if k % 3 else face
			var y := alea.randf_range(1.0, 3.5)
			if i == 0 or (y < 2.6 and k % 4 and i == 2):
				continue
			_carte(c + cote * 0.31 + travers * alea.randf_range(-0.28, 0.28) + Vector3(0, y, 0), alea.randf_range(0.42, 0.66), alea.randf_range(0.65, 1.10), cote + Vector3(0, 0.3, 0), BRIN if k % 2 else LIERRE, alea.randf_range(-0.2, 0.2), cote + _au_hasard(0.12), 0.25, alea.randf_range(0.75, 1.3))
	# Un peu de la lueur des lanternes sur la pierre, même là où elles ne pendent pas.
	for q in PlanViperia.PILIERS:
		f.lampe(Vector3(q.x, 2.4, q.y) + face * 1.1, Color(1.0, 0.78, 0.58) * 3.0, 3.2)
		f.lampe(Vector3(q.x, 3.9, q.y) + face * 1.3, Color(0.80, 0.70, 1.0) * 2.4, 3.0)


## Un pilier carré, assise par assise, avec son socle et sa tablette.
func _pilier(pied: Vector3, b: Basis, h: float) -> void:
	_bloc(pied + Vector3(0, 0.05, 0), Vector3(0.72, 0.34, 0.72), b)
	var y := 0.22
	var rang := 0
	while y < h - 0.05:
		var e: float = [0.31, 0.26, 0.34][rang % 3]
		e = minf(e, h - y)
		if rang % 2:
			_bloc(pied + Vector3(0, y + e * 0.5, 0), Vector3(0.55, e, 0.54), b, 0.05)
		else:
			for c: float in [-1.0, 1.0]:
				_bloc(pied + b * Vector3(c * 0.139, 0, 0) + Vector3(0, y + e * 0.5, 0), Vector3(0.275, e, 0.55), b, 0.05)
		y += e
		rang += 1
	_bloc(pied + Vector3(0, h + 0.06, 0), Vector3(0.76, 0.13, 0.76), b, 0.04)
	_bloc(pied + Vector3(0, h + 0.165, 0), Vector3(0.66, 0.10, 0.66), b, 0.04)


## Un arc en claveaux ; `manque` : part cassée à droite.
func _arc(c: Vector3, b: Basis, r: float, ep: float, prof: float, manque := 0.0) -> void:
	var n := 13
	for k in n:
		var a := PI * (k + 0.5) / n
		if a < PI * manque:
			continue
		var d := b * Vector3(cos(a), sin(a), 0)
		var t := b * Vector3(-sin(a), cos(a), 0)
		var e := ep * (1.0 + 0.10 * sin(k * 2.3))
		_bloc(c + d * (r + e * 0.5), Vector3(PI * (r + e * 0.5) / n * 1.03, e, prof), Basis(t, d, b.z) if t.cross(d).dot(b.z) > 0.0 else Basis(-t, d, b.z), 0.045)


## L'arche au croissant de la seconde image : deux piliers, un arc, un fronton où brille une lune. `f_.pose` n'est pas utilisée.
static func arche_de_lune(f_: Fabrique, ou: Transform3D, alea_: RandomNumberGenerator, large := 0.98) -> void:
	var moi := ChantierViperia.new()
	moi.f = f_
	moi.alea = alea_
	moi._bosses.seed = 5
	moi._bosses.frequency = 1.0
	moi._bosses.fractal_octaves = 4
	var b := ou.basis
	var haut := 1.95
	for c: float in [-1.0, 1.0]:
		moi._pilier(ou * Vector3(c * (large + 0.30), -0.06, 0), b, haut)
	moi._arc(ou * Vector3(0, haut + 0.16, 0), b, large, 0.40, 0.52)
	# Le fronton pointu et sa lune.
	for q: Array in [[0.0, 0.98, 0.98, 0.34], [0.0, 1.27, 0.72, 0.30], [0.0, 1.52, 0.42, 0.26]]:
		moi._bloc(ou * Vector3(q[0], haut + 0.16 + large * 0.42 + float(q[1]) - 0.02, 0), Vector3(q[2], q[3], 0.44), b)
	for face: float in [-1.0, 1.0]:
		var s := f_.surface("signe")
		var c := Vector3(0, haut + 0.16 + large * 0.42 + 1.18, face * 0.245)
		var o := s.v.size()
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			f_.sommet(s, ou * (c + Vector3(q.x * face, q.y, 0) * 0.20), b * Vector3(0, 0, face), Vector2(q.x * 0.5 + 0.5, 0.5 - q.y * 0.5))
		f_.carre(s, o, o + 1, o + 2, o + 3)
	var arc := PackedVector3Array()
	for k in 80:
		var a := alea_.randf_range(0.0, PI)
		var r := large + alea_.randf_range(0.10, 0.62)
		var p := Vector3(cos(a) * r, haut + 0.16 + sin(a) * r, alea_.randf_range(-0.30, 0.30))
		if absf(p.x) < 0.30 and p.y > haut + large + 0.35:
			continue
		var n := Vector3(cos(a), sin(a), signf(p.z) * 0.9)
		moi._carte(ou * p, alea_.randf_range(0.30, 0.55), alea_.randf_range(0.30, 0.55), b * n, 3 if k % 3 else 1, alea_.randf() * TAU, b * (n + moi._au_hasard(0.5)), 0.35, alea_.randf_range(0.7, 1.3))
	for k in 22:
		var c := 1.0 if k % 2 else -1.0
		var z := 0.31 if k % 3 else -0.31
		moi._carte(ou * Vector3(c * (large + 0.30) + alea_.randf_range(-0.28, 0.28), alea_.randf_range(0.7, 2.4), z), alea_.randf_range(0.30, 0.5), alea_.randf_range(0.55, 0.95), b * Vector3(0, 0.3, z), LIERRE, alea_.randf_range(-0.2, 0.2), b * Vector3(0, 0, z) + moi._au_hasard(0.08), 0.25, alea_.randf_range(0.75, 1.3))
	f_.lampe(ou * Vector3(0, haut + 1.75, 0.9), Color(0.75, 0.50, 1.0) * 2.4, 2.4)


## Le mur oublié, avec son arche : c'est là que s'ouvre le passage vers Psykoria.
func _mur_oublie() -> void:
	var ou := Transform3D(Basis(Vector3.UP, deg_to_rad(PlanViperia.PORTAIL_LACET)), Vector3(PlanViperia.PORTAIL.x, PlanViperia.PORTAIL_H, PlanViperia.PORTAIL.y))
	arche_de_lune(f, ou, alea)
	for c: float in [-1.0, 1.0]:
		for rang in 9:
			var y := 0.33 * rang - 0.25
			var bout := 4.6 - 0.40 * rang + 0.35 * sin(rang * 2.1 + c)       # le haut du mur est tombé
			var x := 1.62 + (0.24 if rang % 2 else 0.0)
			while x < bout:
				var l := alea.randf_range(0.42, 0.72)
				_bloc(ou * Vector3(c * (x + l * 0.5), y + 0.165, -0.05 + 0.02 * sin(x * 7.0)), Vector3(l * 0.985, 0.325, 0.46), ou.basis, 0.055)
				x += l
		for k in 5:
			var p := ou * Vector3(c * alea.randf_range(2.2, 5.0), 0, alea.randf_range(0.4, 1.3))
			_bloc(Vector3(p.x, _h(Vector2(p.x, p.z)) + 0.10, p.z), Vector3(0.5, 0.32, 0.38), Basis.from_euler(Vector3(0.2 * k, alea.randf() * 3.0, 0.15)), 0.08)
		for k in 26:
			var x := c * alea.randf_range(1.5, 4.4)
			var y := alea.randf_range(0.5, 3.0 - 0.45 * absf(x) * 0.5)
			_carte(ou * Vector3(x, y, 0.24), alea.randf_range(0.4, 0.62), alea.randf_range(0.6, 0.95), ou.basis * Vector3(0, 0.3, 1), [LIERRE, BRIN, LIERRE, 3][k % 4], alea.randf_range(-0.3, 0.3), ou.basis.z + _au_hasard(0.12), 0.25, alea.randf_range(0.6, 1.2))
	for y: float in [0.8, 1.9]:                     # la lueur du passage, sur le mur et le sol
		f.lampe(ou * Vector3(0, y, 0.95), Color(0.80, 0.26, 1.0) * 8.0, 5.0)
	f.lampe(ou * Vector3(0, 0.6, 2.2), Color(0.30, 0.80, 1.0) * 3.0, 3.4)


func _pierre_runique() -> void:
	var p := PlanViperia.PIERRE_RUNIQUE
	var ou := Transform3D(Basis(Vector3.UP, deg_to_rad(p.z)) * Basis(Vector3.RIGHT, -0.14), Vector3(p.x, _h(Vector2(p.x, p.y)), p.y))
	var anneaux: Array[PackedVector3Array] = []
	var centres := PackedVector3Array()
	for j in 10:
		var t := j / 9.0
		var l := 0.46 * sqrt(maxf(1.0 - pow(maxf(t - 0.45, 0.0) / 0.56, 2.2), 0.0)) * (1.0 - 0.10 * t)
		var pts := PackedVector3Array()
		for i in 20:
			var a := TAU * i / 20.0
			var e := 1.0 + 0.12 * _bosses.get_noise_3d(cos(a) * 2.0, sin(a) * 2.0, t * 3.0)
			pts.append(ou * Vector3(signf(cos(a)) * pow(absf(cos(a)), 0.5) * l * e, -0.15 + (p.w + 0.15) * t, signf(sin(a)) * pow(absf(sin(a)), 0.5) * 0.13 * e * (1.0 - 0.3 * t)))
		anneaux.append(pts)
		centres.append(ou * Vector3(0, -0.15 + (p.w + 0.15) * t, 0))
	peau(f, "pierre_usee", anneaux, centres, Vector2(2, 1))
	var s := f.surface("signe")
	var o := s.v.size()
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		f.sommet(s, ou * Vector3(q.x * 0.24, 0.74 + q.y * 0.24, 0.150), ou.basis.z, Vector2(q.x * 0.5 + 0.5, 0.5 - q.y * 0.5))
	f.carre(s, o, o + 1, o + 2, o + 3)
	f.lampe(ou * Vector3(0, 0.75, 0.5), Color(0.8, 0.45, 1.0) * 1.6, 1.6)


## Le rocher où l'on a laissé les livres de recettes, des fioles et deux bougies.
func _grimoires() -> void:
	var p := PlanViperia.GRIMOIRES
	rocher(f, "pierre_usee", p + Vector3(0, 0.20, 0), Vector3(0.62, 0.42, 0.46), 0.3, 12.0, 0.20, 18, 11, _bosses)
	var y := p.y + 0.60
	for k in 4:
		var l := 0.40 - 0.035 * k
		var e: float = [0.075, 0.06, 0.07, 0.05][k]
		var b := Basis(Vector3.UP, [0.25, 0.05, 0.42, -0.1][k])
		var c := p + Vector3(-0.10 + 0.02 * k, y - p.y + e * 0.5, 0.02)
		f.pose = Transform3D(b, c)
		f.boite("page", Vector3(0.008, 0, 0), Vector3(l * 0.96, e * 0.72, l * 0.70), 0.3, true)
		for s: float in [-1.0, 1.0]:
			f.boite(["cuir_prune", "cuir_brun", "cuir_prune", "cuir_brun"][k], Vector3(0, s * e * 0.43, 0), Vector3(l, e * 0.14, l * 0.75), 0.3, true)
		f.boite(["cuir_prune", "cuir_brun", "cuir_prune", "cuir_brun"][k], Vector3(-l * 0.5, 0, 0), Vector3(0.016, e, l * 0.75), 0.3, true)
		f.pose = Transform3D.IDENTITY
		y += e
	fiole(f, p + Vector3(-0.12, y - p.y, 0.02), 0.20, "fiole_violette")
	fiole(f, p + Vector3(0.27, 0.56, 0.12), 0.17, "fiole_verte")
	fiole(f, p + Vector3(0.34, 0.53, -0.08), 0.24, "fiole_bleue")
	bougie(f, p + Vector3(-0.42, 0.50, 0.12), 0.20, 0.04, alea)


static func fiole(f_: Fabrique, p: Vector3, h: float, m: String) -> void:
	var profil := PackedVector2Array()
	for q: Vector2 in [Vector2(0.0, 0.0), Vector2(0.26, 0.01), Vector2(0.33, 0.16), Vector2(0.30, 0.36), Vector2(0.14, 0.52), Vector2(0.10, 0.62), Vector2(0.10, 0.80), Vector2(0.15, 0.82)]:
		profil.append(q * h)
	f_.tour(m, p, Peintre.lisse(profil, false, 3), 14, true)
	f_.tour("bois", p, PackedVector2Array([Vector2(0.115, 0.80) * h, Vector2(0.125, 0.98) * h, Vector2(0.0, 1.0) * h]), 8)


func _bancs() -> void:
	for b in PlanViperia.BANCS:
		var ou := Transform3D(Basis(Vector3.UP, deg_to_rad(b.z)), Vector3(b.x, b.w, b.y))
		_bloc(ou * Vector3(0, 0.40, -0.05), Vector3(1.75, 0.15, 0.50), ou.basis, 0.05)
		for c: float in [-0.62, 0.62]:
			_bloc(ou * Vector3(c, 0.16, -0.05), Vector3(0.26, 0.36, 0.42), ou.basis, 0.06)


# --- Grand arbre ----------------------------------------------------------------------------------------------------------------------------

## Un point du visuel, avec le rayon de la branche.
func _px(x: float, y: float, d: float, r: float) -> Vector4:
	var p := PlanViperia.devant(x, y, d)
	return Vector4(p.x, p.y, p.z, r)


func _grand_arbre() -> void:
	var a := PlanViperia.ARBRE
	var y := _h(a)
	var fut := courbe([Vector4(a.x + 0.10, y - 0.45, a.y, 0.98), Vector4(a.x - 0.05, y + 0.55, a.y - 0.05, 0.86), Vector4(a.x - 0.10, y + 1.7, a.y - 0.05, 0.80), Vector4(a.x + 0.05, y + 2.7, a.y, 0.84), Vector4(a.x - 0.35, y + 4.0, a.y - 0.2, 0.74), Vector4(a.x - 1.1, y + 6.2, a.y - 0.6, 0.55), Vector4(a.x - 1.5, y + 9.0, a.y - 1.2, 0.34)] as Array[Vector4], 7)
	_tige(fut[0], fut[1], 44, 0.17, 0.55)
	# La grande branche qui traverse le haut de l'image, et ses rameaux.
	var maitresse: Array[Vector4] = [Vector4(a.x + 0.02, y + 2.35, a.y + 0.05, 0.50), _px(178, 116, 5.7, 0.36), _px(235, 70, 5.5, 0.26), _px(320, 46, 5.3, 0.20), _px(420, 28, 5.1, 0.15), _px(520, 18, 5.0, 0.11), _px(610, 42, 4.95, 0.06), _px(660, 40, 4.9, 0.025)]
	for g: Array in [[maitresse, 26, 0.16], [[_px(150, 120, 6.0, 0.30), _px(210, 20, 6.2, 0.22), _px(300, -60, 6.4, 0.14), _px(420, -110, 6.6, 0.06)] as Array[Vector4], 16, 0.14],
			[[_px(330, 46, 5.3, 0.13), _px(400, 70, 5.4, 0.075), _px(455, 62, 5.6, 0.045), _px(520, 78, 5.8, 0.015)] as Array[Vector4], 9, 0.12], [[_px(430, 28, 5.1, 0.09), _px(480, -20, 5.0, 0.06), _px(580, -50, 4.9, 0.02)] as Array[Vector4], 9, 0.12],
			[[_px(520, 18, 5.0, 0.07), _px(570, 50, 5.1, 0.04), _px(600, 62, 5.2, 0.012)] as Array[Vector4], 8, 0.1], [[_px(95, 90, 6.1, 0.42), _px(40, -40, 5.9, 0.34), _px(-60, -180, 5.6, 0.2)] as Array[Vector4], 18, 0.15],
			[[Vector4(a.x - 0.3, y + 3.4, a.y - 0.3, 0.42), Vector4(a.x - 1.4, y + 4.6, a.y - 1.7, 0.28), Vector4(a.x - 2.4, y + 5.6, a.y - 3.4, 0.16), Vector4(a.x - 2.8, y + 6.2, a.y - 5.2, 0.05)] as Array[Vector4], 14, 0.14]]:
		var c := courbe(g[0], 6)
		_tige(c[0], c[1], g[1], g[2])
	# Les racines, qui descendent la butte.
	for r: Array in [[62.0, 3.1, 0.34], [96.0, 2.7, 0.30], [22.0, 2.6, 0.28], [128.0, 2.2, 0.26], [-20.0, 2.0, 0.26], [170.0, 2.2, 0.24], [-70.0, 2.0, 0.28], [80.0, 1.7, 0.22], [40.0, 1.9, 0.20]]:
		var pts: Array[Vector4] = []
		var tord := alea.randf_range(-0.5, 0.5)
		for i in 6:
			var t := i / 5.0
			var ang := deg_to_rad(r[0]) + tord * t * t + 0.18 * sin(i * 2.1 + float(r[0]))
			var q := a + Vector2(sin(ang), cos(ang)) * lerpf(0.55, float(r[1]), t)
			pts.append(Vector4(q.x, _h(q) + lerpf(0.42, -0.04, pow(t, 0.55)) + 0.05 * sin(i * 1.9), q.y, float(r[2]) * lerpf(1.0, 0.18, t)))
		var c := courbe(pts, 5)
		_tige(c[0], c[1], 14, 0.16)
	# Son feuillage : des rameaux de nuit accrochés aux branches, et les glycines aux places du visuel.
	for q: Vector3 in [Vector3(20, 30, 5.2), Vector3(90, 10, 5.4), Vector3(150, 5, 5.6), Vector3(230, 25, 5.2), Vector3(290, 0, 5.4), Vector3(350, 12, 5.0), Vector3(400, 82, 5.2), Vector3(440, 95, 5.3), Vector3(455, 0, 5.0), Vector3(500, 70, 5.4), Vector3(560, -5, 5.0), Vector3(585, 78, 5.0), Vector3(620, 20, 4.9), Vector3(640, 66, 4.8), Vector3(700, 5, 4.9), Vector3(745, 26, 4.8), Vector3(790, 10, 4.9), Vector3(815, 40, 4.7), Vector3(395, 40, 5.0), Vector3(265, 60, 5.0)]:
		for k in 1:
			_carte(PlanViperia.devant(q.x + alea.randf_range(-26, 26), q.y + alea.randf_range(-22, 8), q.z + alea.randf_range(-0.25, 0.25)), alea.randf_range(0.42, 0.62), alea.randf_range(0.42, 0.62), Vector3(0, 0.6, 0.6), 1, alea.randf_range(-0.9, 1.6), Vector3(0, 0, 1) + _au_hasard(0.35), 0.9, alea.randf_range(0.6, 1.2))
	for q: Vector4 in [Vector4(32, -18, 5.0, 0.88), Vector4(12, -30, 4.8, 0.66), Vector4(116, -8, 5.0, 0.84), Vector4(181, -22, 5.1, 0.48), Vector4(306, -6, 5.0, 0.76), Vector4(300, 2, 5.4, 0.5), Vector4(536, 34, 5.0, 0.80), Vector4(612, 16, 5.0, 0.60), Vector4(664, 8, 4.9, 0.64), Vector4(694, -8, 4.9, 0.64), Vector4(560, 20, 5.6, 0.45), Vector4(72, -10, 5.6, 0.6)]:
		glycine(f, PlanViperia.devant(q.x, q.y, q.z), q.w, alea.randf() * 0.6, alea.randf_range(0.95, 1.25))
	for k in 150:                # la couronne, plus haut, presque noire
		var t := alea.randf()
		var d := _au_hasard(1.0)
		var c := Vector3(a.x - 0.8, y + 7.6, a.y - 1.0) + Vector3(d.x * 5.0, d.y * 2.0, d.z * 4.5)
		if c.y < 4.9 + 0.35 * maxf(c.x + 5.0, 0.0) or _au_cadre(c, 1.2):
			continue
		_carte(c, alea.randf_range(1.3, 2.3), alea.randf_range(1.3, 2.3), d + Vector3(0, 0.6, 0), 3 if t < 0.75 else 1, alea.randf() * TAU, d + Vector3(0, -0.6, 0), 0.6, alea.randf_range(0.35, 0.8))
	for k in 16:                 # des glycines tout autour du tronc, plus loin
		var ang := alea.randf() * TAU
		var q := Vector3(a.x - 1.0 + sin(ang) * alea.randf_range(1.6, 4.0), y + alea.randf_range(4.4, 5.6), a.y - 1.4 + cos(ang) * alea.randf_range(1.6, 3.6))
		if q.z < 1.0:
			glycine(f, q, alea.randf_range(0.8, 1.4), alea.randf() * PI, alea.randf_range(0.6, 1.0))


# --- Rochers, parois des cascades --------------------------------------------------------------------------------------------------------------

func _rochers() -> void:
	# Ceux du visuel : à gauche du gué, contre l'estrade à droite, le long de la mare.
	for r: Array in [[Vector2(-2.10, 1.95), Vector3(0.62, 0.34, 0.46), 20], [Vector2(-2.75, 2.75), Vector3(0.80, 0.42, 0.55), 20], [Vector2(-1.95, 3.35), Vector3(0.55, 0.30, 0.42), 16], [Vector2(-3.3, 0.75), Vector3(0.75, 0.40, 0.60), 18], [Vector2(-2.75, -0.35), Vector3(0.62, 0.36, 0.5), 16],
			[Vector2(1.98, 1.02), Vector3(0.50, 0.36, 0.40), 20], [Vector2(2.35, 0.55), Vector3(0.40, 0.28, 0.34), 16], [Vector2(2.6, 3.35), Vector3(0.8, 0.42, 0.55), 18], [Vector2(3.4, 3.9), Vector3(0.9, 0.5, 0.7), 16], [Vector2(1.9, 4.5), Vector3(0.6, 0.34, 0.5), 16]]:
		_rocher(r[0], r[1], 0.30, r[2])
	for k in 46:                 # tout autour de la mare
		var a := TAU * (k + alea.randf() * 0.7) / 46.0
		var p := Vector2(5.4, -2.0)
		var d := Vector2(sin(a), cos(a))
		for pas in 60:
			p += d * 0.16
			if PlanViperia.mare(p) > 0.05:
				break
		if _sur_un_chemin(p, 0.55) or p.length() < 2.9:
			continue
		var t := alea.randf_range(0.35, 0.85) * (1.35 if p.x > 6.0 else 1.0)
		_rocher(p + Vector2(alea.randf_range(-0.2, 0.3), alea.randf_range(-0.2, 0.2)), Vector3(t * 1.2, t * 0.72, t), 0.32, 13)
	for r: Array in [[Vector2(7.4, -4.6), Vector3(0.85, 0.42, 0.6)], [Vector2(3.0, -5.6), Vector3(0.9, 0.36, 0.6)], [Vector2(6.0, -6.3), Vector3(0.6, 0.30, 0.5)], [Vector2(8.6, -2.4), Vector3(0.9, 0.5, 0.7)]]:      # des îlots
		rocher(f, "pierre_usee", Vector3((r[0] as Vector2).x, -0.18, (r[0] as Vector2).y), r[1], alea.randf() * TAU, alea.randf() * 60.0, 0.32, 15, 10, _bosses)
	# Le ressaut entre les deux bassins.
	for k in 17:
		var x := lerpf(1.6, 9.4, k / 16.0)
		if absf(x - 5.3) < 0.95 or absf(x - 3.3) < 0.35:
			rocher(f, "pierre_usee", Vector3(x, 0.02, -8.35), Vector3(0.42, 0.24, 0.34), alea.randf(), alea.randf() * 60.0, 0.25, 12, 8, _bosses)
			continue
		var t := alea.randf_range(0.45, 0.75)
		rocher(f, "pierre_usee", Vector3(x, 0.10, -8.15 + alea.randf_range(-0.2, 0.15)), Vector3(t, t * 0.75, t * 0.8), alea.randf() * TAU, alea.randf() * 60.0, 0.34, 13, 9, _bosses)
	for k in 90:                 # semés dans la forêt
		var p := Vector2(alea.randf_range(-19, 14), alea.randf_range(-19, 17))
		if _sur_un_chemin(p, 0.9) or PlanViperia.mare(p) < 0.6 or PlanViperia.bassin(p) < 0.6 or p.distance_to(PlanViperia.ARBRE) < 1.8:
			continue
		var t := alea.randf_range(0.25, 0.85)
		_rocher(p, Vector3(t * 1.25, t * 0.75, t), 0.36, 11)


func _sur_un_chemin(p: Vector2, marge: float) -> bool:
	for b in bandes:
		var q := LieuEnBandes._sur(b, p)
		if Vector2(q.x, q.z).distance_to(p) < float(b["demi"]) + marge:
			return true
	return false


## Les murs de roche derrière chaque chute : une peau cabossée, en surplombs.
func _parois() -> void:
	for m: Array in [[Vector2(9.1, -16.05), -14.0, 7.6, 1.9, 7.35, 3], [Vector2(6.75, -13.05), -10.0, 5.4, -0.3, 2.80, 4], [Vector2(9.5, -9.15), -40.0, 6.4, -0.6, 3.45, 5], [Vector2(12.4, -5.2), -70.0, 5.0, -0.6, 2.6, 6]]:
		var ou := Transform3D(Basis(Vector3.UP, deg_to_rad(m[1])), Vector3((m[0] as Vector2).x, 0, (m[0] as Vector2).y))
		var large: float = m[2]
		var graine := float(m[5]) * 13.0
		var forme := func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * large
			var y := lerpf(m[3], m[4], v) + 0.35 * _bosses.get_noise_2d(x * 0.5, graine)
			var gradin := 0.42 * (fposmod(y * 0.75 + 0.6 * _bosses.get_noise_2d(x * 0.35, graine + 7.0), 1.0) - 0.5)
			var z := 0.75 * _bosses.get_noise_3d(x * 0.42, y * 0.55, graine) + 0.28 * _bosses.get_noise_3d(x * 1.3, y * 1.3, graine) - gradin - 0.9 * smoothstep(0.90, 1.0, v) - 0.55 * pow(absf(x) / (large * 0.5), 3.0)
			return ou * Vector3(x, y, z - 0.10)
		f.nappe("pierre_usee", forme, int(large * 5.0), int((float(m[4]) - float(m[3])) * 5.0) + 3, Vector2(large, float(m[4]) - float(m[3])), ou.basis.z, true)
		for k in int(large * 5.0):       # rochers en haut et au pied
			var x := alea.randf_range(-0.5, 0.5) * large
			var t := alea.randf_range(0.28, 0.66)
			if absf(x) < 1.5 and k % 2 == 0:
				continue
			var y := float(m[4]) - 0.05 if k % 2 == 0 else maxf(float(m[3]), -0.3) + 0.25
			rocher(f, "pierre_usee", ou * Vector3(x, y, alea.randf_range(-0.3, 0.35) + (0.0 if k % 2 == 0 else 0.35)), Vector3(t * 1.2, t * 0.8, t), alea.randf() * TAU, alea.randf() * 60.0, 0.34, 11, 7, _bosses)
		for k in int(large * 11.0):      # fougères et lierre qui retombent
			var x := alea.randf_range(-0.5, 0.5) * large
			if absf(x) < float(m[2]) * 0.18:
				continue
			var y := lerpf(m[3], m[4], pow(alea.randf(), 0.6))
			var t := alea.randf_range(0.5, 1.15)
			_carte(ou * Vector3(x, y, 0.55 + alea.randf_range(-0.2, 0.2)), t, t, ou.basis.z + Vector3(0, 0.7, 0), [11, LIERRE, 3, LIERRE][k % 4], alea.randf_range(-0.4, 0.4), ou.basis.z + _au_hasard(0.5), 0.6, alea.randf_range(0.6, 1.15))
		f.lampe(ou * Vector3(0, float(m[3]) + 1.2, 1.4), Color(0.45, 0.50, 1.0) * 3.0, 4.0)


# --- Forêt ---------------------------------------------------------------------------------------------------------------------------------------

func _futs() -> void:
	# Les plus visibles, relevés sur le visuel : pixel du pied, distance, rayon, penchant.
	for t: Array in [[612, 14.5, 0.62, 0.02], [735, 21.5, 0.66, 0.14], [790, 24.0, 0.48, -0.05], [1122, 21.0, 0.80, 0.02], [1186, 23.0, 0.60, -0.03], [1004, 27.0, 0.42, 0.02], [470, 18.0, 0.42, -0.03], [690, 30.0, 0.55, 0.0], [540, 26.0, 0.5, 0.03], [420, 24.0, 0.45, 0.0], [350, 17.0, 0.40, 0.04], [295, 21.0, 0.5, -0.02], [1060, 32.0, 0.6, 0.0], [850, 33.0, 0.6, 0.02], [1240, 18.5, 0.55, 0.05]]:
		var p := PlanViperia.devant(t[0], 395, t[1])
		_fut(Vector2(p.x, p.z), t[2], t[3], 18 if float(t[1]) < 22.0 else 11, float(t[1]) < 19.0)
	var pris: Array[Vector2] = []
	for k in 1400:
		if pris.size() >= 135:
			break
		var a := alea.randf() * TAU
		var r := 9.0 + 34.0 * pow(alea.randf(), 0.85)
		var p := Vector2(-1.5, -1.5) + Vector2(sin(a), cos(a)) * r
		if _sur_un_chemin(p, 1.3) or PlanViperia.mare(p) < 1.4 or PlanViperia.bassin(p) < 1.6 or pris.any(func(q: Vector2) -> bool: return q.distance_to(p) < 2.3 + r * 0.03) or _devant_la_lune(p) or _dans_l_image(p, 13.0):
			continue
		if p.distance_to(Vector2(8.6, -13.5)) < 4.6 or p.distance_to(PlanViperia.PORTAIL) < 2.6:
			continue
		pris.append(p)
		_fut(p, alea.randf_range(0.26, 0.62) * (1.0 if r < 22.0 else 1.25), alea.randf_range(-0.07, 0.07), 14 if r < 17.0 else 8, r < 17.0)


## Rien entre la caméra du visuel et la lune, ni rien de trop près dans son champ.
func _devant_la_lune(p: Vector2) -> bool:
	var d := p - Vector2(PlanViperia.CAMERA_DEPART.x, PlanViperia.CAMERA_DEPART.z)
	return absf(d.angle_to(Vector2(PlanViperia.vers_lune().x, PlanViperia.vers_lune().z))) < 0.07


func _dans_l_image(p: Vector2, pres: float) -> bool:
	var d := p - Vector2(PlanViperia.CAMERA_DEPART.x, PlanViperia.CAMERA_DEPART.z)
	return d.length() < pres + 1.0 and absf(d.angle_to(Vector2(0, -1))) < 0.74


func _fut(p: Vector2, r: float, penche: float, cotes_: int, proche: bool) -> void:
	var y := _h(p) - 0.3
	var h := alea.randf_range(13.0, 18.0)
	var pts: Array[Vector4] = []
	var sens := alea.randf() * TAU
	var tord := alea.randf_range(0.10, 0.34)
	for i in 6:
		var t := i / 5.0
		var d := Vector2(sin(sens), cos(sens)) * tord * sin(t * 5.0) + Vector2(1, 0) * penche * h * t
		pts.append(Vector4(p.x + d.x, y + h * t, p.y + d.y, r * lerpf(1.0, 0.42, t)))
	var c := courbe(pts, 4 if proche else 2)
	_tige(c[0], c[1], cotes_, 0.15, 0.60)
	var chemin: PackedVector3Array = c[0]
	for k in (5 if proche else 3):        # branches tordues
		var i := int(chemin.size() * alea.randf_range(0.28, 0.85))
		var de := chemin[i]
		var a := alea.randf() * TAU
		var l := alea.randf_range(1.6, 4.2)
		var br: Array[Vector4] = []
		for j in 4:
			var t := j / 3.0
			var q := de + Vector3(sin(a + t * 0.5), 0, cos(a + t * 0.5)) * l * t + Vector3(0, l * 0.42 * t * t + 0.12 * sin(j * 2.0), 0)
			br.append(Vector4(q.x, q.y, q.z, r * 0.36 * lerpf(1.0, 0.12, t)))
		var cb := courbe(br, 3)
		_tige(cb[0], cb[1], 6, 0.10)


func _canopee() -> void:
	for k in 1250:
		var a := alea.randf() * TAU
		var r := 8.0 + 34.0 * pow(alea.randf(), 0.75)
		var p := Vector2(-1.5, -1.5) + Vector2(sin(a), cos(a)) * r
		var t := alea.randf_range(2.0, 4.2) * (0.8 + r * 0.016)
		var y := _h(p) + alea.randf_range(5.8, 13.5)
		var q := Vector3(p.x, y, p.y)
		if (_au_cadre(q, t * 0.5) and k % 3 and q.z > -20.0) or _pres_de_la_lune(q, t * 0.62) or (p.distance_to(Vector2(0, 2)) < 8.0 and y < 7.5):
			continue
		var vers := Vector3(-p.x, -2.0, -p.y).normalized()
		_carte(q, t, t, Vector3(alea.randf_range(-0.6, 0.6), 0.7, alea.randf_range(-0.6, 0.6)), 3 if k % 4 else 1, alea.randf() * TAU, vers + _au_hasard(0.45), 0.6, alea.randf_range(0.45, 1.05))


## Se voit-il sur le visuel ?
func _au_cadre(q: Vector3, rayon: float) -> bool:
	var v := Basis.from_euler(Vector3(deg_to_rad(PlanViperia.CAMERA_TANGAGE), 0, 0)).inverse() * (q - PlanViperia.CAMERA_DEPART)
	if v.z > -0.5:
		return false
	var k := 772.0 / -v.z
	return absf(v.x) * k < 640.0 + rayon * k and absf(v.y) * k < 360.0 + rayon * k


func _pres_de_la_lune(q: Vector3, rayon: float) -> bool:
	for de: Vector3 in [PlanViperia.CAMERA_DEPART, PlanViperia.JOUEUR_DEPART + Vector3(0.31, 1.7, 2.1), Vector3(0, 1.7, 3.6)]:
		var v := q - de
		var t := v.dot(PlanViperia.vers_lune())
		if t > 0.0 and (v - PlanViperia.vers_lune() * t).length() < rayon + t * 0.058:
			return true
	return false


func _sous_bois() -> void:
	for k in 1500:
		var a := alea.randf() * TAU
		var r := 3.2 + 27.0 * pow(alea.randf(), 0.75)
		var p := Vector2(-1.5, -1.5) + Vector2(sin(a), cos(a)) * r
		if _sur_un_chemin(p, 0.25) or PlanViperia.mare(p) < 0.15 or PlanViperia.bassin(p) < 0.2 or p.distance_to(PlanViperia.ARBRE) < 1.2:
			continue
		var pres := not _sur_un_chemin(p, 1.1)
		var t := alea.randf_range(0.42, 0.95) * (1.0 + 0.030 * r) * (1.0 if pres else 0.62)
		if _dans_l_image(p, 7.0):
			t *= 0.6
		var y := _h(p)
		_touffe(Vector3(p.x, y - 0.04, p.y), t, [HERBES, 11, HERBES, 3, 11, HERBES][k % 6], alea.randf_range(0.6, 1.1))


# --- Fleurs --------------------------------------------------------------------------------------------------------------------------------------------

## Un lys en volume : six pétales pointus et leurs étamines.
func _lys(p: Vector3, r: float, axe: Vector3) -> void:
	axe = axe.normalized()
	var t := axe.cross(Vector3.RIGHT if absf(axe.x) < 0.8 else Vector3.BACK).normalized()
	var tourne := alea.randf() * TAU
	for passe in 2:
		for k in 3:
			var dir := t.rotated(axe, tourne + TAU * (k + 0.5 * passe) / 3.0 + alea.randf_range(-0.07, 0.07))
			lac._petale("lys", p + axe * 0.02 * r * passe, dir, axe, r * alea.randf_range(0.94, 1.08), r * (0.33 if passe == 0 else 0.40), alea.randf_range(0.55, 0.75), alea.randf_range(-0.75, -0.50), true)
	for k in 5:
		var dir := t.rotated(axe, tourne + TAU * k / 5.0)
		f.moulure("etamine", PackedVector3Array([p, p + (axe * 0.9 + dir * 0.45).normalized() * r * 0.42]), Fabrique.rond(r * 0.018, 3), dir)


func _tige_de_lys(p: Vector3, r: float, axe: Vector3) -> void:
	_lys(p, r, axe)
	var sol_ := _h(Vector2(p.x, p.z)) if _eau(Vector2(p.x, p.z)) > 0.0 else PlanViperia.EAU
	if p.y - sol_ > 0.12:
		f.moulure("lierre_tige", PackedVector3Array([p, Vector3(p.x, sol_, p.z) + _au_hasard(0.05) * Vector3(1, 0, 1)]), Fabrique.rond(0.007, 4), Vector3.RIGHT)


func _parterres() -> void:
	# Autour du pavé, de l'arbre, des ruines et le long des chemins : des touffes de lys, et quelques vrais lys par-dessus.
	for k in 360:
		var b := bandes[alea.randi() % bandes.size()]
		if b["nom"] in ["estrade", "gue", "escalier", "portail"]:
			continue
		var pts: PackedVector3Array = b["points"]
		var q := pts[alea.randi() % pts.size()] if pts.size() == 1 else pts[alea.randi() % (pts.size() - 1)].lerp(pts[1 + alea.randi() % (pts.size() - 1)], alea.randf())
		var a := alea.randf() * TAU
		var p := Vector2(q.x, q.z) + Vector2(sin(a), cos(a)) * (float(b["demi"]) + alea.randf_range(0.35, 1.9))
		if _sur_un_chemin(p, 0.30) or PlanViperia.mare(p) < 0.10 or PlanViperia.bassin(p) < 0.1 or p.distance_to(PlanViperia.ARBRE) < 1.0:
			continue
		if PlanViperia.CHAMPIGNONS.slice(0, 11).any(func(c: Vector4) -> bool: return Vector2(c.x + 0.45, c.y + 0.45).distance_to(p) < 0.85):
			continue
		var t := alea.randf_range(0.42, 0.78)
		var y := _h(p)
		_touffe(Vector3(p.x, y - 0.03, p.y), t, 2, alea.randf_range(0.75, 1.2))
		if k % 3 == 0:
			_tige_de_lys(Vector3(p.x + alea.randf_range(-0.2, 0.2), y + t * alea.randf_range(0.6, 0.85), p.y + alea.randf_range(-0.2, 0.2)), alea.randf_range(0.07, 0.115), Vector3(alea.randf_range(-0.5, 0.5), 0.9, alea.randf_range(-0.2, 0.8)))
	# Les bouquets du visuel : à droite de l'escalier, au pied des arches, sur le talus et près des chutes.
	for g: Array in [[Vector3(565, 412, 9.4), 7, 0.55], [Vector3(462, 452, 8.6), 5, 0.45], [Vector3(192, 362, 7.0), 6, 0.50], [Vector3(160, 300, 8.0), 5, 0.6], [Vector3(1112, 288, 15.0), 12, 1.1], [Vector3(1090, 330, 14.0), 7, 0.9], [Vector3(1262, 175, 9.0), 6, 0.6], [Vector3(1210, 408, 10.5), 6, 0.7], [Vector3(345, 512, 5.6), 5, 0.34], [Vector3(705, 380, 11.0), 5, 0.6]]:
		for k in int(g[1]):
			var q: Vector3 = g[0]
			var t: float = g[2]
			_carte(PlanViperia.devant(q.x, q.y, q.z) + _au_hasard(t * 0.75), t * alea.randf_range(0.8, 1.2), t * alea.randf_range(0.8, 1.2), Vector3(0, 0.6, 0.7), 2, alea.randf_range(-0.4, 0.4), Vector3(0, 0.2, 1) + _au_hasard(0.5), 0.8, alea.randf_range(0.8, 1.3))


## Ce qui encadre l'image, en bas à gauche et à droite ; le milieu reste libre pour le gué.
func _premier_plan() -> void:
	for q: Vector4 in [Vector4(14, 262, 3.3, 27), Vector4(62, 280, 3.2, 28), Vector4(38, 304, 3.25, 26), Vector4(18, 330, 3.3, 24), Vector4(24, 532, 2.7, 38), Vector4(150, 612, 2.6, 46), Vector4(206, 634, 2.55, 48), Vector4(234, 506, 4.0, 25), Vector4(204, 528, 4.0, 22), Vector4(296, 546, 3.9, 21), Vector4(268, 550, 4.0, 20), Vector4(352, 510, 5.4, 26), Vector4(282, 612, 3.3, 17), Vector4(545, 646, 3.9, 30), Vector4(326, 494, 5.5, 20),
			Vector4(1258, 462, 3.2, 30), Vector4(1214, 512, 3.2, 27), Vector4(1080, 626, 2.8, 31), Vector4(1134, 632, 2.75, 30), Vector4(1172, 676, 2.6, 29), Vector4(1250, 688, 2.3, 56), Vector4(990, 660, 3.3, 20), Vector4(962, 598, 4.6, 17), Vector4(1030, 552, 5.6, 19), Vector4(1190, 560, 3.6, 22), Vector4(1290, 590, 2.6, 40)]:
		_tige_de_lys(PlanViperia.devant(q.x, q.y, q.z), q.w / 772.0 * q.z, Vector3(alea.randf_range(-0.35, 0.35), 0.55, 0.95))
		for k in 3:
			var p := PlanViperia.devant(q.x + alea.randf_range(-34, 34), q.y + alea.randf_range(12, 90) + 30.0 * k, q.z + 0.12)
			_carte(p, 0.34, 0.34, Vector3(0, 0.7, 0.6), 3 if k % 2 else 1, alea.randf() * TAU, Vector3(0, 0.1, 1) + _au_hasard(0.4), 0.8, alea.randf_range(0.5, 0.9))
	for k in 150:
		var gauche := k % 5 < 3
		var x := alea.randf_range(-260, 330) if gauche else alea.randf_range(985, 1500)
		var bord := lerpf(470.0, 690.0, smoothstep(-40.0, 340.0, x)) if gauche else lerpf(690.0, 420.0, smoothstep(985.0, 1300.0, x))
		var d := alea.randf_range(2.6, 4.2)
		var p := PlanViperia.devant(x, bord + alea.randf_range(20, 260), d)
		if absf(p.x + 0.4) < 1.15 and p.z > 1.4:
			continue
		var haut := p.y + 0.24               # la touffe descend jusqu'au sol : on la voit aussi de derrière
		var t := clampf(haut - (_h(Vector2(p.x, p.z)) - 0.06), 0.34, 1.0)
		p.y = haut - t * 0.5
		_carte(p, t, t, Vector3(0, 0.7, 0.6), [HERBES, 11, 3, 1, HERBES, 2][k % 6], alea.randf_range(-0.35, 0.35), Vector3(0, 0.15, 1) + _au_hasard(0.45), 0.9, alea.randf_range(0.45, 1.0))
	# Les feuilles sombres du haut, à droite, et les deux grappes au bord de l'image.
	for q: Vector3 in [Vector3(880, -4, 4.6), Vector3(930, 6, 4.7), Vector3(1030, 0, 4.6), Vector3(1060, 34, 4.7), Vector3(1100, 20, 4.5), Vector3(1140, 52, 4.6), Vector3(1190, 34, 4.4), Vector3(1230, 60, 4.5), Vector3(1262, 24, 4.4), Vector3(1282, 90, 4.4), Vector3(1170, 78, 4.8), Vector3(1010, -14, 4.6), Vector3(1220, 100, 4.7), Vector3(1090, -20, 4.4), Vector3(1290, 140, 4.6)]:
		for k in 2:
			_carte(PlanViperia.devant(q.x + alea.randf_range(-20, 20), q.y + alea.randf_range(-14, 14), q.z), alea.randf_range(0.46, 0.72), alea.randf_range(0.46, 0.72), Vector3(0, 0.6, 0.6), 1, alea.randf_range(-0.8, 1.8), Vector3(0, 0, 1) + _au_hasard(0.3), 0.9, alea.randf_range(0.5, 1.0))
	for q: Vector4 in [Vector4(1262, 118, 4.6, 0.52), Vector4(1206, 92, 4.8, 0.28), Vector4(1284, 80, 4.4, 0.7)]:
		glycine(f, PlanViperia.devant(q.x, q.y, q.z), q.w, alea.randf(), 1.0)
	_fut(Vector2(5.3, 5.2), 0.46, 0.0, 18, true)
	var c := courbe([Vector4(5.25, 4.4, 5.1, 0.30), Vector4(4.9, 4.75, 3.4, 0.22), _px(1500, -40, 4.6, 0.16), _px(1330, 10, 4.6, 0.10), _px(1190, 30, 4.6, 0.055), _px(1080, 14, 4.6, 0.03), _px(960, -6, 4.6, 0.012)] as Array[Vector4], 5)
	_tige(c[0], c[1], 9, 0.12)


func _nenuphars() -> void:
	for l: Vector4 in [Vector4(1.55, 2.02, 0.17, 1), Vector4(1.25, 1.98, 0.15, 0), Vector4(1.90, 2.15, 0.16, 0), Vector4(1.62, 2.38, 0.14, 0), Vector4(2.25, 1.95, 0.15, 0), Vector4(2.9, 1.9, 0.18, 1), Vector4(3.2, 2.2, 0.16, 0), Vector4(2.7, 2.4, 0.15, 0), Vector4(4.4, 0.3, 0.2, 1), Vector4(4.8, 0.0, 0.18, 0), Vector4(4.1, -0.1, 0.17, 0), Vector4(3.4, -3.4, 0.2, 1), Vector4(3.0, -3.1, 0.17, 0), Vector4(3.8, -3.0, 0.17, 0), Vector4(7.6, -0.6, 0.22, 1), Vector4(8.0, -0.2, 0.18, 0), Vector4(-1.6, 2.65, 0.13, 0), Vector4(5.9, 1.4, 0.18, 0)]:
		if PlanViperia.mare(Vector2(l.x, l.y)) < -0.05:
			f.pose = Transform3D(Basis.IDENTITY, Vector3(0, PlanViperia.EAU, 0))
			lac._nenuphar(l)
	f.pose = Transform3D.IDENTITY
