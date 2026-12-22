class_name ChantierTheatre
extends ChantierLac
## Construit le Théâtre des Ailes d'après PlanTheatre : gradins et leurs rubans de lumière, scène et ses ailes de vitrail,
## rideaux, colonnes, bassins et rochers, jardin, voiles, bannières, grands arbres.
## Images de textures/feuillage_theatre.png : 0 épis violets, 1 pivoines, 2 fleurs violettes, 3 fougères.

const RUBAN := Color(1.0, 0.60, 0.26)
const VIOLET := Color(0.62, 0.22, 1.0)


func batir(atelier: Fabrique) -> void:
	f = atelier
	alea.seed = 2212
	nature.f = f
	nature.alea.seed = 41
	f.vers_soleil = Vector3(-0.35, 0.22, -0.90)
	f.soleil_ = Color(1.0, 0.56, 0.28)
	f.ciel_haut = Color(0.42, 0.40, 0.385)
	f.ciel_bas = Color(0.46, 0.33, 0.25)
	f.ombrantes = ["gradin", "scene", "estrade", "pierre_doree", "rideau_prune", "sombre", "galet", "opus", "herbe", "or", "instrument"]
	f.feuilles = ["flore", "verdure", "feuillage_lac", "prune", "voile"]
	f.section = "sol"
	_sols()
	f.section = "gradins"
	_gradins()
	f.section = "scene"
	_scene()
	f.section = "bassins"
	_bassins()
	f.section = "jardin"
	_jardin()
	f.section = "voiles"
	_voiles()
	f.section = "arbres"
	for a in PlanTheatre.ARBRES:
		_grand_arbre(a)
	f.section = "foret"
	_foret()
	f.section = "devant"
	_devant()
	f.section = "arrivee"
	arche(f, Vector3(PlanTheatre.PORTAIL.x, 0, PlanTheatre.PORTAIL.y), PI - 0.1, alea, "feuillage_lac")


# --- Outils -----------------------------------------------------------------------------------------------------------------------------

## Une touffe plantée au point `pied` : une carte dressée de `l` sur `h` mètres, qui regarde vers `d`.
func _touffe(image: int, pied: Vector3, l: float, h: float, d: Vector3, penche := 0.0, clarte := 1.0, vent := 1.0) -> void:
	var s := f.surface("flore")
	d = Vector3(d.x, 0, d.z).normalized()
	var cote := Vector3.UP.cross(d) * l * 0.5
	var haut := (Vector3.UP + d * penche).normalized() * h
	var coin := Vector2(image % 2, image / 2) * 0.5
	var debut := s.v.size()
	var n := (Vector3.UP * 0.9 + d * 0.5).normalized()
	for q: Vector2 in [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]:
		f.sommet(s, pied + cote * (q.x * 2 - 1) + haut * (1 - q.y), n, coin + Vector2(0.006, 0.006) + q * 0.488)
		s.uv2[s.uv2.size() - 1] = Vector2(vent * (1.0 - q.y), fposmod(pied.x * 0.37 + pied.z * 0.73, 1.0))
		s.clarte[s.clarte.size() - 1] = clarte * (1.0 - 0.45 * q.y)
	s.idx.append_array([debut, debut + 1, debut + 2, debut, debut + 2, debut + 3])


## Du lierre ou un rameau posé n'importe comment.
func _feuille(p: Vector3, t: float, n: Vector3, image := 3, clarte := 1.0) -> void:
	carte(f, "verdure", p, t, t, n, image, alea.randf() * TAU, n + _au_hasard(0.6), 0.6, clarte)


func _ancre(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)


func _sur_terre(p: Vector2, plus := 0.0) -> Vector3:
	return Vector3(p.x, PlanTheatre.terrain(p) + plus, p.y)


## Bouche le bout d'une moulure : le profil dessiné à plat au point `p`.
func _tranche(m: String, profil: PackedVector2Array, p: Vector3, cote: Vector3, n: Vector3) -> void:
	var s := f.surface(m)
	var o := s.v.size()
	for q in profil:
		f.sommet(s, p + cote * q.x + Vector3.UP * q.y, n, q)
	var t := Geometry2D.triangulate_polygon(profil)
	for i in range(0, t.size(), 3):
		var a := o + t[i]
		var b := o + t[i + 1]
		var c := o + t[i + 2]
		if (s.v[b] - s.v[a]).cross(s.v[c] - s.v[a]).dot(s.n[a]) > 0.0:
			s.idx.append_array([a, c, b])
		else:
			s.idx.append_array([a, b, c])


func _panneau(m: String, p: Vector3, b: Basis, l: float, h: float, force := 1.0) -> void:
	var s := f.surface(m)
	var o := s.v.size()
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		f.sommet(s, p + b * Vector3(q.x * l * 0.5, q.y * h * 0.5, 0), b.z, Vector2(q.x * 0.5 + 0.5, 0.5 - q.y * 0.5))
		s.uv2[s.uv2.size() - 1] = Vector2(force, 0)
	f.carre(s, o, o + 1, o + 2, o + 3)


## Ruban de lumière le long d'un chemin, et les lampes qu'il compte dans l'éclairage.
func _ruban(c: PackedVector3Array, force := 1.0, dehors := Vector3.ZERO, pas := 0.95, portee := 1.7) -> void:
	f.moulure("ruban", c, Fabrique.rect(0.022, 0.026), Vector3.UP)
	var l := Fabrique.longueurs(c)
	var total := l[l.size() - 1]
	var n := maxi(roundi(total / pas), 1)
	for i in n:
		var p := Fabrique.le_long(c, l, total * (i + 0.5) / n)
		var d := dehors if dehors != Vector3.ZERO else Vector3(-p.x, 0, -p.z).normalized() * 0.26
		f.lampe(p + d + Vector3(0, -0.05, 0), RUBAN * 1.0 * force, portee)


## Grande lanterne mauresque à six pans ; `t` : hauteur.
func _mauresque(p: Vector3, t: float) -> void:
	var avant := f.pose
	f.pose = Transform3D(Basis(Vector3.UP, 0.42), p)
	var r := 0.20 * t
	f.tour("fer", Vector3.ZERO, PackedVector2Array([Vector2(0.235, 0.0) * t, Vector2(0.235, 0.035) * t, Vector2(0.21, 0.05) * t, Vector2(0.21, 0.075) * t, Vector2(0.0, 0.075) * t]), 6)
	for k in 6:
		var b := Basis(Vector3.UP, TAU * (k + 0.5) / 6.0)
		var plat := r * cos(PI / 6.0)
		_vitre("moucharabieh", b * Vector3(-r * 0.5, 0.075 * t, plat), b * Vector3(r * 0.5, 0.075 * t, plat), b * Vector3(r * 0.5, 0.56 * t, plat), b * Vector3(-r * 0.5, 0.56 * t, plat), b * Vector3.BACK)
		var coin := Vector3(sin(TAU * k / 6.0), 0, cos(TAU * k / 6.0)) * r
		f.moulure("fer", PackedVector3Array([coin + Vector3(0, 0.06 * t, 0), coin + Vector3(0, 0.58 * t, 0)]), Fabrique.rond(0.014 * t, 4), Vector3(coin.z, 0, -coin.x).normalized())
	f.tour("fer", Vector3.ZERO, PackedVector2Array([Vector2(0.19, 0.555) * t, Vector2(0.235, 0.565) * t, Vector2(0.235, 0.59) * t, Vector2(0.20, 0.615) * t, Vector2(0.115, 0.715) * t, Vector2(0.09, 0.73) * t]), 6)
	f.tour("vitre_lampe", Vector3.ZERO, PackedVector2Array([Vector2(0.085, 0.725) * t, Vector2(0.085, 0.77) * t]), 6)
	f.tour("fer", Vector3.ZERO, PackedVector2Array([Vector2(0.10, 0.765) * t, Vector2(0.115, 0.79) * t, Vector2(0.10, 0.84) * t, Vector2(0.05, 0.885) * t, Vector2(0.022, 0.90) * t, Vector2(0.034, 0.93) * t, Vector2(0.012, 0.96) * t, Vector2(0.0, 1.0) * t]), 8, true)
	f.ampoule(Vector3(0, 0.26, 0) * t, 0.62 * t, Color(1.0, 0.52, 0.16) * 0.22)
	f.lampe(Vector3(0, 0.34, 0) * t, LUEUR * (1.8 + 2.6 * t), 1.5 + 2.3 * t)
	f.pose = avant


# --- Sols ----------------------------------------------------------------------------------------------------------------------------------

func _sols() -> void:
	var terre := func(u: float, v: float) -> Vector3:
		var r := 34.0 * pow(v / 0.75, 1.15) if v < 0.75 else lerpf(34.0, 110.0, (v - 0.75) / 0.25)
		var p := Vector2(sin(u * TAU), cos(u * TAU)) * maxf(r, 0.05)
		return _sur_terre(p)
	f.nappe("herbe", terre, 150, 56, Vector2(110, 44), Vector3.UP, true)
	# L'allée, puis le rond devant la scène.
	var axe := PackedVector3Array()
	var large := PackedFloat32Array()
	for i in PlanTheatre.ALLEE.size() - 1:
		var a := PlanTheatre.ALLEE[i]
		var b := PlanTheatre.ALLEE[i + 1]
		var av := PlanTheatre.ALLEE[maxi(i - 1, 0)]
		var ap := PlanTheatre.ALLEE[mini(i + 2, PlanTheatre.ALLEE.size() - 1)]
		for k in 8:
			var q := a.cubic_interpolate(b, av, ap, k / 8.0)
			axe.append(Vector3(q.x, 0.0, q.y))
			large.append(q.z)
	var nb := axe.size()
	var dalles := func(u: float, v: float) -> Vector3:
		var x := u * (nb - 1)
		var i := mini(int(x), nb - 2)
		var p := axe[i].lerp(axe[i + 1], x - i)
		var t := (axe[mini(i + 2, nb - 1)] - axe[maxi(i - 1, 0)]).normalized()
		var bord := 0.10 * sin(x * 2.3 + v * 9.0) + 0.07 * sin(x * 5.1)
		return p + Vector3(-t.z, 0, t.x) * (v * 2.0 - 1.0) * (lerpf(large[i], large[i + 1], x - i) + bord)
	_dallage(dalles, 78, 10, 0.0)
	var rond_ := func(u: float, v: float) -> Vector3:
		var a := u * 360.0 - 180.0
		return _ancre(PlanTheatre.polaire(a, PlanTheatre.rond(a) * maxf(v, 0.001)), 0.004)
	_dallage(rond_, 90, 14, 0.004)
	var bord_gauche := func(u: float, v: float) -> Vector3:          # entre l'allée et le bout des rangs
		var r := lerpf(5.6, 13.0, v)
		return _ancre(PlanTheatre.polaire(lerpf(6.0, -7.0 - 1.45 * (r - 6.0), u), r), -0.006)
	_dallage(bord_gauche, 12, 18, 0.0)


## Dallage posé à plat : l'image suit les mètres du monde.
func _dallage(forme: Callable, nu: int, nv: int, _y: float) -> void:
	var s := f.surface("opus")
	var debut := s.v.size()
	f.nappe("opus", forme, nu, nv, Vector2.ONE, Vector3.UP, true)
	for i in range(debut, s.v.size()):
		s.uv[i] = Vector2(s.v[i].x, s.v[i].z)
		s.n[i] = Vector3.UP


# --- Gradins --------------------------------------------------------------------------------------------------------------------------------

func _gradins() -> void:
	var assise := PackedVector2Array([Vector2(-0.05, -0.35), Vector2(-0.05, 0.10), Vector2(-0.05, 0.22), Vector2(-0.05, 0.335), Vector2(0.0, 0.345), Vector2(0.0, 0.41), Vector2(-0.02, 0.43), Vector2(-0.45, 0.43), Vector2(-0.45, -0.35)])
	var s0 := -PlanTheatre.SIEGE
	var s1 := s0 - PlanTheatre.DOSSIER
	var h := PlanTheatre.DOSSIER_H
	var dos := PackedVector2Array([Vector2(s0 - 0.05, -0.35), Vector2(s0 - 0.05, 0.44), Vector2(s0 - 0.05, 0.55), Vector2(s0 - 0.05, h - 0.095), Vector2(s0, h - 0.085), Vector2(s0, h - 0.02), Vector2(s0 - 0.02, h), Vector2(s1 + 0.02, h), Vector2(s1, h - 0.02), Vector2(s1, h - 0.085), Vector2(s1 + 0.04, h - 0.095), Vector2(s1 + 0.04, 0.40), Vector2(s1 + 0.04, 0.15), Vector2(s1 + 0.04, -0.35)])
	for k in PlanTheatre.RANGS:
		var r := PlanTheatre.rang_r(k)
		var marge := rad_to_deg(PlanTheatre.ESCALIER_DEMI / r)
		for moitie in 2:
			var a0 := PlanTheatre.RANG_DEBUT[k] - rad_to_deg(0.92 / r) if moitie == 0 else PlanTheatre.ESCALIER - marge
			var a1 := PlanTheatre.ESCALIER + marge if moitie == 0 else PlanTheatre.RANG_FIN
			var n := maxi(ceili(deg_to_rad(a0 - a1) * r / 0.42), 4)
			var chemin := PackedVector3Array()
			var sous_siege := PackedVector3Array()
			var sous_dos := PackedVector3Array()
			for i in n + 1:
				var a := lerpf(a0, a1, float(i) / n)
				var y := PlanTheatre.gradin(a, r - 0.2)
				chemin.append(_ancre(PlanTheatre.polaire(a, r), y))
				sous_siege.append(_ancre(PlanTheatre.polaire(a, r + 0.035), y + 0.325))
				sous_dos.append(_ancre(PlanTheatre.polaire(a, r - s0 + 0.035), y + h - 0.11))
			f.moulure("gradin", chemin, assise, Vector3.UP)
			f.moulure("gradin", chemin, dos, Vector3.UP)
			for bout: int in ([n] if moitie == 0 else [0, n]):
				var voisin := chemin[1] if bout == 0 else chemin[n - 1]
				var dehors := (chemin[bout] - voisin)
				dehors = Vector3(dehors.x, 0, dehors.z).normalized()
				var cote := Vector3(-chemin[bout].x, 0, -chemin[bout].z).normalized()
				_tranche("gradin", assise, chemin[bout], cote, dehors)
				_tranche("gradin", dos, chemin[bout], cote, dehors)
				var milieu := chemin[bout] + cote * (s0 + s1) * 0.5 + Vector3(0, 0.42, 0) + dehors * 0.012
				_panneau("gravure", milieu, Basis.looking_at(-dehors, Vector3.UP), 0.36, 0.36, 1.15)
				f.lampe(milieu + dehors * 0.35, RUBAN * 0.6, 1.1)
			_ruban(sous_siege, 1.0)
			_ruban(sous_dos, 0.62, Vector3.ZERO, 1.5, 1.5)
			if moitie == 0:
				_bout_de_rang(k, PlanTheatre.RANG_DEBUT[k])
			_coussins(k, a0, a1)
			# Le sol du rang, entre ce siège et le dossier d'en bas.
			if k > 0:
				var bas := func(u: float, v: float) -> Vector3:
					var a := lerpf(a0, a1, u)
					return _ancre(PlanTheatre.polaire(a, r - 0.40 + 0.38 * v), PlanTheatre.gradin(a, r - 0.2))
				f.nappe("gradin", bas, n, 2, Vector2(deg_to_rad(a0 - a1) * r, 0.38), Vector3.UP, true)
	# Les marches des deux passages.
	for degres: float in [PlanTheatre.ESCALIER, PlanTheatre.RANG_FIN - 4.5]:
		for j in PlanTheatre.RANGS * 2 + 1:
			var r := PlanTheatre.RANG_R - 0.36 + 0.6 * j
			var y := PlanTheatre.gradin(degres, r + 0.30)
			var de := 0.7
			var b := Basis(Vector3.UP, deg_to_rad(degres))
			var p := b * Vector3(0, 0, r)
			f.pose = Transform3D(b, p)
			f.boite("gradin", Vector3(0, y * 0.5 - 0.15, 0.32), Vector3(de * 2.0, y + 0.3, 0.68), 0.6)
			f.moulure("ruban", PackedVector3Array([Vector3(-de * 0.9, y - 0.045, -0.024), Vector3(de * 0.9, y - 0.045, -0.024)]), Fabrique.rect(0.02, 0.018), Vector3.UP)
			f.lampe(Vector3(0, y + 0.10, -0.25), RUBAN * 0.8, 1.5)
			f.pose = Transform3D.IDENTITY
	var haut := func(u: float, v: float) -> Vector3:
		var a := lerpf(PlanTheatre.ESCALIER + 3.5, PlanTheatre.RANG_FIN - 7.0, u)
		return _ancre(PlanTheatre.polaire(a, lerpf(12.75, 14.5, v)), PlanTheatre.gradin(a, 13.75))
	_dallage(haut, 34, 4, 0.0)


## Le bout d'un rang côté allée, comme sur le visuel : le muret finit par un pilier gravé d'un papillon et tourné vers
## l'arrivant ; le banc, plus profond, le dépasse, avec deux coussins et parfois une petite marche.
func _bout_de_rang(k: int, a0: float) -> void:
	var r := PlanTheatre.rang_r(k)
	var y := PlanTheatre.gradin(a0, r - 0.2)
	var o := _ancre(PlanTheatre.polaire(a0, r), y)
	f.pose = Transform3D(Basis(Vector3.UP, deg_to_rad(a0)), o)      # x : vers l'allée ; z : vers le dehors ; 0 : le bord du siège
	var h := PlanTheatre.DOSSIER_H + 0.05
	var z0 := PlanTheatre.SIEGE - 0.03
	var z1 := PlanTheatre.SIEGE + PlanTheatre.DOSSIER + 0.05
	var pied := PackedVector2Array([Vector2(-0.98, z1), Vector2(-0.90, z1 + 0.05), Vector2(-0.36, z1 - 0.30), Vector2(-0.40, z0), Vector2(-0.98, z0)])
	var tour_ := PackedVector3Array()
	for q in pied:
		tour_.append(Vector3(q.x, h - 0.05, q.y))
	for i in pied.size():
		var a := pied[i]
		var b := pied[(i + 1) % pied.size()]
		var n := Vector3(-(b - a).y, 0, (b - a).x).normalized()
		if n.dot(Vector3((a.x + b.x) * 0.5 + 0.66, 0, (a.y + b.y) * 0.5 - 0.62)) < 0.0:
			n = -n
		f.pan("gradin", Vector3(a.x, -0.3, a.y), Vector3(b.x, -0.3, b.y), Vector3(b.x, h - 0.02, b.y), Vector3(a.x, h - 0.02, a.y), n, 0.25)
	f.moulure("gradin", tour_, Fabrique.rect(0.09, 0.085), Vector3.UP, true)
	var s := f.surface("gradin")
	var d := s.v.size()
	for q in pied:
		f.sommet(s, Vector3(q.x, h - 0.007, q.y), Vector3.UP, q)
	for t in range(1, pied.size() - 1):
		var pts := [d, d + t, d + t + 1]
		if (s.v[pts[1]] - s.v[pts[0]]).cross(s.v[pts[2]] - s.v[pts[0]]).dot(s.n[d]) > 0.0:
			pts = [d, d + t + 1, d + t]
		s.idx.append_array(pts)
	var u := pied[1].lerp(pied[2], 0.5)
	var nf := Vector3(0.35, 0, 0.54).normalized()
	var milieu := Vector3(u.x, 0.40, u.y) + nf * 0.012
	_panneau("gravure", milieu, Basis.looking_at(-nf, Vector3.UP), 0.44, 0.44, 1.0)
	f.lampe(milieu + nf * 0.4, RUBAN * 0.7, 1.2)
	# Le banc profond.
	var x0 := -1.0
	var x1 := 0.36
	var b0 := -0.36 if k > 0 else 0.0
	var b1 := PlanTheatre.SIEGE + 0.36
	f.boite("gradin", Vector3((x0 + x1) * 0.5, 0.02, (b0 + b1) * 0.5), Vector3(x1 - x0 - 0.08, 0.66, b1 - b0 - 0.08), 0.35)
	f.boite("gradin", Vector3((x0 + x1) * 0.5, 0.39, (b0 + b1) * 0.5), Vector3(x1 - x0, 0.10, b1 - b0), 0.35)
	var l := 0.325
	f.moulure("ruban", PackedVector3Array([Vector3(-0.34, l, b1 - 0.02), Vector3(x1 - 0.02, l, b1 - 0.02), Vector3(x1 - 0.02, l, b0 + 0.02)]), Fabrique.rect(0.022, 0.026), Vector3.UP)
	f.lampe(Vector3(0.05, l - 0.08, b1 + 0.24), RUBAN * 1.1, 1.5)
	f.lampe(Vector3(x1 + 0.25, l - 0.08, 0.25), RUBAN * 1.1, 1.5)
	for i in 2:
		var t := 0.46 - 0.03 * i
		_coussin("etoffe_prune" if i == 0 else "etoffe_brodee", Vector3(-0.20 + 0.34 * i, PlanTheatre.SIEGE_H + 0.01 + t * 0.47, 0.34 + 0.08 * i), Basis(Vector3.UP, 0.35 - 0.2 * i) * Basis(Vector3.RIGHT, -0.22), t)
	if k in [0, 2, 4]:
		f.boite("gradin", Vector3(x1 + 0.17, -0.03, 0.20), Vector3(0.36, 0.44, 0.62), 0.35)
		f.moulure("ruban", PackedVector3Array([Vector3(x1 + 0.345, 0.15, -0.10), Vector3(x1 + 0.345, 0.15, 0.50)]), Fabrique.rect(0.018, 0.02), Vector3.UP)
	f.pose = Transform3D.IDENTITY


func _coussins(k: int, a0: float, a1: float) -> void:
	var r := PlanTheatre.rang_r(k)
	var a := a0 - rad_to_deg(0.42 / r)
	var premier := true
	while a > a1 + rad_to_deg(0.6 / r):
		var nb := 2 if premier else alea.randi_range(1, 4)
		for i in nb:
			var t := alea.randf_range(0.38, 0.45)
			var p := _ancre(PlanTheatre.polaire(a, r + 0.27), PlanTheatre.gradin(a, r - 0.2) + PlanTheatre.SIEGE_H + t * 0.47)
			var b := Basis(Vector3.UP, deg_to_rad(a) + PI + alea.randf_range(-0.25, 0.25)) * Basis(Vector3.RIGHT, -0.34) * Basis(Vector3.BACK, alea.randf_range(-0.16, 0.16))
			_coussin("etoffe_prune" if (i + k) % 3 else "etoffe_brodee", p, b, t)
			a -= rad_to_deg((t + 0.02) / r)
		a -= rad_to_deg(alea.randf_range(0.7, 2.6) / r) * (1.0 + 0.3 * k)
		premier = false


# --- Scène ------------------------------------------------------------------------------------------------------------------------------------

func _scene() -> void:
	f.pose = PlanTheatre.pose_scene()
	var h := PlanTheatre.SCENE_H
	var demi := PlanTheatre.SCENE_DEMI
	var fond := PlanTheatre.SCENE_ARRIERE
	f.nappe("estrade", func(u: float, v: float) -> Vector3:
		var x := (u * 2.0 - 1.0) * demi
		return Vector3(x, h, lerpf(fond, PlanTheatre.bord_avant(x), v)), 34, 20, Vector2(14.0, 7.6), Vector3.UP, true)
	var bord := PackedVector3Array()
	for i in 45:
		var x := (i / 44.0 * 2.0 - 1.0) * demi
		bord.append(Vector3(x, 0, PlanTheatre.bord_avant(x)))
	f.nappe("scene", func(u: float, v: float) -> Vector3:
		var x := (u * 2.0 - 1.0) * demi
		return Vector3(x, lerpf(-0.4, h, v), PlanTheatre.bord_avant(x)), 44, 5, Vector2(15.0, 1.3), Vector3.BACK)
	for c: float in [-1.0, 1.0]:
		f.pan("scene", Vector3(c * demi, -0.4, fond), Vector3(c * demi, -0.4, PlanTheatre.bord_avant(demi)), Vector3(c * demi, h, PlanTheatre.bord_avant(demi)), Vector3(c * demi, h, fond), Vector3(c, 0, 0), 0.8)
	var nez := PackedVector3Array()
	var led := PackedVector3Array()
	for p in bord:
		nez.append(p + Vector3(0, h - 0.04, 0.0))
		led.append(p + Vector3(0, h - 0.115, 0.035))
	f.moulure("scene", nez, Fabrique.rect(0.12, 0.085), Vector3.UP)
	_ruban(led, 1.1, Vector3(0, 0, 0.30), 0.8, 1.8)
	_marches(h)
	# L'avant-scène ronde et son anneau.
	var c := Vector3(PlanTheatre.AVANT.x, 0, PlanTheatre.AVANT.y)
	var ra := PlanTheatre.AVANT_R
	_disque("estrade", c + Vector3(0, PlanTheatre.AVANT_H, 0), ra, 9, 60)
	f.tour("scene", c, PackedVector2Array([Vector2(ra + 0.34, -0.2), Vector2(ra + 0.34, 0.085), Vector2(ra + 0.32, 0.10), Vector2(ra - 0.05, 0.10)]), 72)
	f.tour("scene", c, PackedVector2Array([Vector2(ra - 0.04, 0.10), Vector2(ra - 0.04, 0.15), Vector2(ra + 0.02, 0.155), Vector2(ra + 0.02, 0.19), Vector2(ra, PlanTheatre.AVANT_H + 0.001), Vector2(ra - 0.2, PlanTheatre.AVANT_H + 0.001)]), 72)
	f.tour("ruban", c, PackedVector2Array([Vector2(ra + 0.005, 0.128), Vector2(ra + 0.005, 0.150)]), 72)
	for d: float in [0.9, 1.0, 2.35, 2.45]:
		f.tour("or", c + Vector3(0, PlanTheatre.AVANT_H, 0), PackedVector2Array([Vector2(d + 0.02, 0.003), Vector2(d - 0.02, 0.005)]), 48)
	for k in 22:
		var a := TAU * k / 22.0
		f.lampe(c + Vector3(sin(a), 0, cos(a)) * (ra + 0.35) + Vector3(0, 0.22, 0), RUBAN * 0.8, 1.5)
	_cadre_de_scene()
	_fond_de_scene()
	_materiel()
	_glycines_de_scene()
	# La lumière sur les planches.
	for x: float in [-3.4, 0.0, 3.4]:
		f.lampe(Vector3(x, 3.6, 0.3), Color(1.0, 0.56, 0.26) * 5.0, 6.0)
		f.lampe(Vector3(x, 2.4, 2.6), Color(1.0, 0.58, 0.28) * 2.6, 4.6)
	f.lampe(c + Vector3(0, 2.6, 0.4), Color(1.0, 0.58, 0.28) * 2.6, 5.0)
	f.pose = Transform3D.IDENTITY


func _marches(h: float) -> void:
	var n := PlanTheatre.MARCHES
	var pas := (PlanTheatre.MARCHES_FIN - PlanTheatre.SCENE_AVANT) / (n - 1)
	var contre := (h - PlanTheatre.AVANT_H) / n
	for i in n - 1:
		var y := h - contre * (i + 1)
		var z := PlanTheatre.SCENE_AVANT + pas * (i + 1)
		var l := PlanTheatre.MARCHES_DEMI + 0.09 * i
		f.boite("scene", Vector3(0, y * 0.5, (z + 2.4) * 0.5), Vector3(l * 2.0, y, z - 2.4), 0.45)
		_ruban(PackedVector3Array([Vector3(-l + 0.03, y - 0.05, z + 0.012), Vector3(l - 0.03, y - 0.05, z + 0.012)]), 1.0, Vector3(0, 0, 0.22), 0.8, 1.3)
	_ruban(PackedVector3Array([Vector3(-PlanTheatre.MARCHES_DEMI, h - 0.115, PlanTheatre.SCENE_AVANT + 0.05), Vector3(PlanTheatre.MARCHES_DEMI, h - 0.115, PlanTheatre.SCENE_AVANT + 0.05)]), 1.0, Vector3(0, 0, 0.22), 0.8, 1.3)


## Colonne de pierre dorée : socle, fût à huit pans, chapiteau éclairé du dedans.
func _colonne_theatre(p: Vector3, h: float, e := 1.0) -> void:
	f.boite("pierre_doree", p + Vector3(0, 0.24, 0) * e, Vector3(1.32, 0.48, 1.32) * e, 0.5)
	f.boite("pierre_doree", p + Vector3(0, 0.52, 0) * e, Vector3(1.18, 0.08, 1.18) * e, 0.5)
	f.tour("pierre_doree", p, PackedVector2Array([Vector2(0.60, 0.56) * e, Vector2(0.60, 0.64) * e, Vector2(0.50, 0.74) * e, Vector2(0.485, 1.4) * e, Vector2(0.475 * e, h * 0.30), Vector2(0.465 * e, h * 0.45), Vector2(0.455 * e, h * 0.60), Vector2(0.45 * e, h - 1.25 * e)]), 8, false, PI / 8, TAU + PI / 8)
	f.tour("or", p, PackedVector2Array([Vector2(0.45 * e, h - 1.27 * e), Vector2(0.54 * e, h - 1.22 * e), Vector2(0.47 * e, h - 1.16 * e)]), 8, false, PI / 8, TAU + PI / 8)
	f.tour("lueur_ambre", p, PackedVector2Array([Vector2(0.43 * e, h - 1.16 * e), Vector2(0.45 * e, h - 0.62 * e)]), 8, false, PI / 8, TAU + PI / 8)
	for k in 8:             # petites arcades d'or devant la lumière
		var b := Basis(Vector3.UP, TAU * k / 8.0)
		var arc := PackedVector3Array()
		for i in 9:
			var a := PI * i / 8.0
			arc.append(p + b * Vector3(-cos(a) * 0.15 * e, h - 0.92 * e + sin(a) * 0.24 * e, 0.45 * e))
		arc.insert(0, p + b * Vector3(-0.15 * e, h - 1.16 * e, 0.45 * e))
		arc.append(p + b * Vector3(0.15 * e, h - 1.16 * e, 0.45 * e))
		f.moulure("or", arc, Fabrique.rond(0.024 * e, 4), b * Vector3.BACK)
	f.tour("pierre_doree", p, PackedVector2Array([Vector2(0.47 * e, h - 0.64 * e), Vector2(0.62 * e, h - 0.52 * e), Vector2(0.64 * e, h - 0.40 * e), Vector2(0.72 * e, h - 0.34 * e), Vector2(0.72 * e, h - 0.20 * e), Vector2(0.62 * e, h - 0.17 * e), Vector2(0.58 * e, h - 0.02 * e), Vector2(0.0, h)]), 8, false, PI / 8, TAU + PI / 8)
	f.tour("or", p, PackedVector2Array([Vector2(0.30 * e, h - 0.02 * e), Vector2(0.24 * e, h + 0.10 * e), Vector2(0.10 * e, h + 0.18 * e), Vector2(0.14 * e, h + 0.28 * e), Vector2(0.05 * e, h + 0.40 * e), Vector2(0.0, h + 0.62 * e)]), 8, true)
	for a: float in [0.35, 2.4, 4.5]:       # projecteurs au pied
		var d := Vector3(sin(a), 0, cos(a))
		f.ampoule(p + d * 0.72 * e + Vector3(0, 0.62 * e, 0), 0.34, Color(1.0, 0.70, 0.36))
		f.lampe(p + d * 1.05 * e + Vector3(0, 0.85 * e, 0), Color(1.0, 0.58, 0.26) * 3.0, 2.7)
		f.lampe(p + d * 1.0 * e + Vector3(0, h - 1.5 * e, 0), Color(1.0, 0.56, 0.26) * 2.2, 2.4)


func _cadre_de_scene() -> void:
	var x := PlanTheatre.COLONNES_X - 0.15
	for c: float in [-1.0, 1.0]:
		_colonne_theatre(Vector3(c * x, PlanTheatre.SCENE_H - 0.02, 0.0), 6.22 - PlanTheatre.SCENE_H)
	# Les deux arches d'or, d'un pied à l'autre.
	var brut := PlanTheatre.arche()
	var chaine := PackedVector2Array()
	for i in range(brut.size() - 1, 0, -1):
		chaine.append(Vector2(-brut[i].x, brut[i].y))
	for i in range(1, brut.size()):
		chaine.append(brut[i])
	chaine = Peintre.lisse(chaine, false, 5)
	for passe in 3:
		var c := PackedVector3Array()
		for q in chaine:
			var centre := Vector2(0, 2.6)
			c.append(Vector3(0, 0, [0.12, 0.30, -0.10][passe]) + Vector3(q.x, q.y, 0) + Vector3((centre - q).normalized().x, (centre - q).normalized().y, 0) * [0.0, -0.02, 0.36][passe])
		f.moulure("or_vieux" if passe == 0 else "or", c, [Fabrique.rect(0.30, 0.34), Fabrique.rond(0.045, 6), Fabrique.rond(0.05, 6)][passe], Vector3.BACK)
		if passe == 2:
			for i in range(3, c.size() - 3, 3):          # la dentelle entre les deux cintres
				var a := c[i]
				var b := Vector3(chaine[mini(i + 3, chaine.size() - 1)].x, chaine[mini(i + 3, chaine.size() - 1)].y, 0.0)
				f.moulure("or", PackedVector3Array([a, a.lerp(b, 0.5) + Vector3(0, 0.05, 0), b]), Fabrique.rond(0.018, 4), Vector3.BACK)
	_ailes()
	f.tour("or", Vector3(0, 5.5, 0.2), PackedVector2Array([Vector2(0.0, 0), Vector2(0.14, 0.12), Vector2(0.10, 0.4), Vector2(0.0, 0.55)]), 8, true)
	f.lampe(Vector3(0, 6.4, 1.2), Color(1.0, 0.66, 0.30) * 8.0, 3.6)


## Les ailes de vitrail : l'image, son cadre, et la charpente derrière. `e` : l'échelle déjà comprise dans f.pose, pour la
## lumière.
func _ailes(e := 1.0) -> void:
	var cadre := PlanTheatre.cadre_aile()
	for cote: float in [-1.0, 1.0]:
		var en3d := func(p: Vector2, dz: float) -> Vector3: return Vector3(p.x * cote, p.y, 0.16 + 0.05 * maxf(p.x - 1.0, 0.0) + dz)
		var contour := Peintre.lisse(PlanTheatre.aile(), true, 6)
		var s := f.surface("aile_scene")
		var o := s.v.size()
		for p in contour:
			f.sommet(s, en3d.call(p, 0.0), Vector3.BACK, Vector2((p.x - cadre.position.x) / cadre.size.x, (cadre.end.y - p.y) / cadre.size.y))
		for i in Geometry2D.triangulate_polygon(contour):
			s.idx.append(o + i)
		var bord := PackedVector3Array()
		var filet := PackedVector3Array()
		for p in contour:
			bord.append(en3d.call(p, 0.0))
			filet.append(en3d.call(p, 0.13))
		f.moulure("or_vieux", bord, Fabrique.rect(0.17, 0.22), Vector3.BACK, true)
		f.moulure("or", filet, Fabrique.rond(0.035, 5), Vector3.BACK, true)
		var racine := Vector2(0.85, 5.95)
		for k in 5:
			var bout := contour[int(contour.size() * [0.02, 0.12, 0.84, 0.90, 0.74][k])]
			var m := racine.lerp(bout, 0.5) + (bout - racine).orthogonal() * 0.07
			var c := PackedVector3Array()
			for i in 10:
				var u := i / 9.0
				c.append(en3d.call(racine.lerp(m, u).lerp(m.lerp(bout, u), u), -0.12))
			f.moulure("fer", c, Fabrique.rond(0.05, 5), Vector3.BACK)
		for i in range(0, contour.size(), 9):
			f.ampoule(bord[i] + Vector3(0, 0, 0.16), 0.13 * sqrt(e), Color(1.0, 0.72, 0.36) * 0.8)
		f.lampe(Vector3(3.6 * cote, 6.6, 1.6), Color(1.0, 0.5, 0.42) * 5.0 * e, 4.2 * e)


func _fond_de_scene() -> void:
	var y0 := PlanTheatre.SCENE_H
	var haut := 5.35
	var z := PlanTheatre.RIDEAU_Z
	# Le grand rideau du fond, puis les deux pans relevés.
	_pan_de_rideau(func(u: float, v: float) -> Vector3: return Vector3(lerpf(-4.95, 4.95, u), lerpf(haut, y0 + 0.02, v), z), 84, 9, 20.0, 0.03, 0.30)
	for c: float in [-1.0, 1.0]:
		var forme := func(u: float, v: float) -> Vector3:
			var xh := lerpf(5.05, 2.75, u)
			var xm := lerpf(5.0, 4.45, u)
			var xb := lerpf(5.05, 3.75, u)
			var x := lerpf(xh, xm, pow(v / 0.62, 1.7)) if v < 0.62 else lerpf(xm, xb, sqrt((v - 0.62) / 0.38))
			var y := lerpf(haut, 2.35, v / 0.62) - 0.22 * u * sin(PI * v / 0.62) if v < 0.62 else lerpf(2.35, y0 + 0.02, (v - 0.62) / 0.38)
			return Vector3(c * x, y, -2.35)
		_pan_de_rideau(forme, 40, 14, 8.0, 0.075)
		# L'embrasse : un cordon qui ceint le pan et file jusqu'à son crochet, au mur.
		var ceint := PackedVector3Array()
		for i in 13:
			var u := i / 12.0
			ceint.append(Vector3(c * lerpf(4.38, 5.08, u), 2.34 + 0.20 * u * u - 0.05 * sin(PI * u), -2.35 + 0.17 * sin(PI * minf(u * 1.35, 1.0))))
		f.moulure("or_vieux", ceint, Fabrique.rond(0.026, 6), Vector3.UP)
		f.tour("or_vieux", Vector3(c * 5.10, 2.50, -2.35), PackedVector2Array([Vector2(0.0, 0), Vector2(0.05, 0.03), Vector2(0.0, 0.10)]), 8, true)
		# Côtés : pierre, treillis d'or et lierre.
		f.pan("pierre_doree", Vector3(c * 5.15, y0, 0.0), Vector3(c * 5.15, y0, z), Vector3(c * 5.15, 5.5, z), Vector3(c * 5.15, 5.5, 0.0), Vector3(-c, 0, 0), 0.8)
		f.pan("sombre", Vector3(c * 5.25, y0, 0.0), Vector3(c * 5.25, y0, z - 0.3), Vector3(c * 5.25, 5.5, z - 0.3), Vector3(c * 5.25, 5.5, 0.0), Vector3(c, 0, 0), 1.6)
		for k in 4:
			var zz := -0.4 - 0.8 * k
			var tige := PackedVector3Array()
			for i in 13:
				tige.append(Vector3(c * (5.08 - 0.02 * sin(i)), y0 + 4.4 * i / 12.0, zz + 0.22 * sin(i * 1.1 + k)))
			f.moulure("or", tige, Fabrique.rond(0.028, 5), Vector3(c, 0, 0))
		f.lampe(Vector3(c * 4.5, 1.5, -1.2), Color(1.0, 0.58, 0.28) * 4.0, 3.0)
	# Dos et toit de la cage de scène, poutre des projecteurs.
	f.pan("sombre", Vector3(-5.25, y0 - 1.0, z - 0.3), Vector3(5.25, y0 - 1.0, z - 0.3), Vector3(5.25, 5.55, z - 0.3), Vector3(-5.25, 5.55, z - 0.3), Vector3(0, 0, -1), 1.4)
	f.pan("sombre", Vector3(-5.25, 5.5, 0.0), Vector3(5.25, 5.5, 0.0), Vector3(5.25, 5.5, z - 0.3), Vector3(-5.25, 5.5, z - 0.3), Vector3.DOWN, 1.4)
	f.pan("sombre", Vector3(-5.25, 5.56, 0.0), Vector3(5.25, 5.56, 0.0), Vector3(5.25, 5.56, z - 0.3), Vector3(-5.25, 5.56, z - 0.3), Vector3.UP, 1.4)
	f.pan("sombre", Vector3(-4.9, 5.05, -0.55), Vector3(4.9, 5.05, -0.55), Vector3(4.9, 5.6, -0.55), Vector3(-4.9, 5.6, -0.55), Vector3.BACK, 1.0)
	for y: float in [5.02, 5.30]:
		f.moulure("fer", PackedVector3Array([Vector3(-5.0, y, -0.45), Vector3(5.0, y, -0.45)]), Fabrique.rond(0.035, 5), Vector3.UP)
	for i in 25:
		var x := lerpf(-4.8, 4.8, i / 24.0)
		f.moulure("fer", PackedVector3Array([Vector3(x, 5.02, -0.45), Vector3(x + 0.2 * (1 if i % 2 else -1), 5.30, -0.45)]), Fabrique.rond(0.018, 4), Vector3.BACK)
	# Le papillon projeté sur le rideau.
	_panneau("papillon_fond", Vector3(0.45, 3.55, z + 0.22), Basis.IDENTITY, 2.7, 2.7, 0.95)
	f.lampe(Vector3(0.45, 3.4, z + 1.3), Color(1.0, 0.55, 0.30) * 1.6, 2.8)
	for i in 8:
		var x := lerpf(-4.1, 4.1, i / 7.0)
		var ambre := i in [1, 4, 6]
		f.lampe(Vector3(x, y0 + 0.45, z + 0.55), (Color(1.0, 0.50, 0.30) if ambre else VIOLET) * (1.1 if ambre else 2.6), 2.1)
		f.lampe(Vector3(x, y0 + 1.7, z + 0.7), Color(0.62, 0.26, 0.72) * 1.0, 2.8)
	for c: float in [-1.0, 1.0]:
		f.lampe(Vector3(c * 4.4, y0 + 0.5, -1.8), Color(0.9, 0.24, 0.80) * 2.6, 2.4)
		f.lampe(Vector3(c * 4.0, 4.0, -1.6), Color(1.0, 0.42, 0.40) * 1.2, 3.0)


## Une étoffe plissée ; l'ombre des plis est notée dans UV2.y (voir shaders/tissu.gdshader).
func _pan_de_rideau(forme: Callable, nu: int, nv: int, plis: float, amp: float, ombre := 1.0) -> void:
	var s := f.surface("rideau_prune")
	var debut := s.v.size()
	f.nappe("rideau_prune", func(u: float, v: float) -> Vector3: return (forme.call(u, v) as Vector3) + Vector3(0, 0, sin(u * TAU * plis + 0.8 * sin(v * 3.0)) * amp), nu, nv, Vector2.ONE, Vector3.BACK)
	for i in range(debut, s.v.size()):
		var u := s.uv[i].x
		s.uv2[i] = Vector2(1.0, clampf(0.46 - 0.55 * sin(u * TAU * plis + 0.8 * sin(s.uv[i].y * 3.0)), 0.0, 0.9) * ombre)


## Projecteurs, enceintes et retours.
func _materiel() -> void:
	for p in PlanTheatre.projecteurs_haut():
		f.boite("fer", p + Vector3(0, 0.08, -0.02), Vector3(0.17, 0.24, 0.20), 0.4, true)
		f.ampoule(p + Vector3(0, -0.06, 0.10), 0.36, Color(1.0, 0.78, 0.46))
	for i in 8:
		var p := PlanTheatre.projecteur_bas(i)
		f.boite("fer", p + Vector3(0, 0.07, 0), Vector3(0.20, 0.14, 0.18), 0.4)
		f.ampoule(p + Vector3(0, 0.17, 0.05), 0.30, Color(1.0, 0.70, 0.36) if i in [1, 4, 6] else Color(0.86, 0.50, 1.0))
	for c: float in [-1.0, 1.0]:
		for k in 5:            # enceintes suspendues, en grappe courbe
			var b := Basis(Vector3.RIGHT, 0.05 + 0.055 * k)
			var avant := f.pose
			f.pose = f.pose * Transform3D(b, Vector3(c * 5.02, 6.12 - 0.265 * k, 0.72 - 0.012 * k * k))
			f.boite("enceinte", Vector3.ZERO, Vector3(0.72, 0.245, 0.46), 0.5, true)
			f.boite("fer", Vector3(0, 0, 0.235), Vector3(0.66, 0.20, 0.01), 0.5)
			f.pose = avant
		f.moulure("fer", PackedVector3Array([Vector3(c * 5.02, 6.2, 0.7), Vector3(c * 5.02, 7.1, 0.5)]), Fabrique.rond(0.02, 4), Vector3.RIGHT)
		f.boite("enceinte", Vector3(c * 5.0, PlanTheatre.SCENE_H + 0.42, -0.75), Vector3(0.62, 0.84, 0.56), 0.5)
		f.boite("enceinte", Vector3(c * 5.02, PlanTheatre.SCENE_H + 1.06, -0.78), Vector3(0.44, 0.44, 0.42), 0.5)
		for y: float in [0.42, 1.06]:            # les haut-parleurs, vers le public
			var r := 0.21 if y < 1.0 else 0.13
			f.pose = PlanTheatre.pose_scene() * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(c * (5.0 if y < 1.0 else 5.02), PlanTheatre.SCENE_H + y, -0.75 + (0.285 if y < 1.0 else 0.185)))
			f.tour("fer", Vector3.ZERO, PackedVector2Array([Vector2(r + 0.02, 0.0), Vector2(r, 0.012), Vector2(r * 0.35, -0.035), Vector2(0.0, -0.02)]), 20)
		f.pose = PlanTheatre.pose_scene()
	for r in PlanTheatre.retours():
		f.pose = PlanTheatre.pose_scene() * Transform3D(Basis(Vector3.UP, atan2(-r.x, -r.z) * 0.6 + PI * (0.0 if r.z < 0.0 else 1.0)), r)
		var s := PackedVector2Array([Vector2(-0.16, 0.0), Vector2(0.19, 0.0), Vector2(0.19, 0.07), Vector2(-0.02, 0.29), Vector2(-0.16, 0.24)])
		var c := PackedVector3Array([Vector3(-0.26, 0, 0), Vector3(0.26, 0, 0)])
		f.moulure("enceinte", c, s, Vector3.UP)
		_tranche("enceinte", s, c[0], Vector3(0, 0, 1), Vector3.LEFT)
		_tranche("enceinte", s, c[1], Vector3(0, 0, 1), Vector3.RIGHT)
		f.pose = PlanTheatre.pose_scene()


func _glycines_de_scene() -> void:
	var arc := PlanTheatre.arche()
	var longs := PackedVector3Array()
	for q in Peintre.lisse(arc, false, 6):
		longs.append(Vector3(q.x, q.y, 0.0))
	var l := Fabrique.longueurs(longs)
	var total := l[l.size() - 1]
	for c: float in [-1.0, 1.0]:
		for k in 30:           # le feston de glycine pendu à l'arche
			var p := Fabrique.le_long(longs, l, total * lerpf(0.02, 0.42, (k + alea.randf()) / 30.0))
			var q := Vector3(p.x * c, p.y - 0.10, 0.34 + alea.randf_range(-0.12, 0.10))
			glycine(f, "feuillage_lac", q, alea.randf_range(0.35, 0.95), alea.randf() * PI, alea.randf_range(0.55, 0.95))
			_feuille(q + _au_hasard(0.12), alea.randf_range(0.26, 0.46), Vector3(0, 0.6, 0.8), 3, alea.randf_range(0.8, 1.3))
		for k in 44:           # le lierre qui descend le long de l'arche et de la colonne
			var p := Fabrique.le_long(longs, l, total * lerpf(0.40, 1.0, k / 44.0))
			_feuille(Vector3(p.x * c, p.y, 0.05) + _au_hasard(0.16), alea.randf_range(0.20, 0.36), Vector3(-c * 0.4, 0.4, 0.8), 1 if k % 4 == 0 else 3, alea.randf_range(0.8, 1.3))
		for k in 40:
			var x := (PlanTheatre.COLONNES_X + 0.35) * c
			var y := lerpf(1.2, 5.0, pow(alea.randf(), 1.3))
			_feuille(Vector3(x, y, 0.35) + _au_hasard(0.22), alea.randf_range(0.20, 0.38), Vector3(c * 0.5, 0.3, 0.8), 3, alea.randf_range(0.7, 1.2))
		for k in 7:
			glycine(f, "feuillage_lac", Vector3((PlanTheatre.COLONNES_X + 0.3) * c, 0, 0.3) + Vector3(alea.randf_range(-0.2, 0.3) * c, alea.randf_range(3.2, 4.9), alea.randf_range(0.0, 0.3)), alea.randf_range(0.6, 1.1), alea.randf() * PI, 1.2)


# --- Bassins et rochers -----------------------------------------------------------------------------------------------------------------------------

func _rocher(p: Vector3, t: float, plat := 0.85) -> void:
	_galbe("galet", p, Basis(Vector3.UP, alea.randf() * TAU) * Basis(Vector3.RIGHT, alea.randf_range(-0.2, 0.2)), Vector3(t * alea.randf_range(0.95, 1.3), t * plat, t), 0.85, 10, 7, 0.11)


func _bassins() -> void:
	for i in PlanTheatre.BASSINS.size():
		var b := PlanTheatre.BASSINS[i]
		for k in 44:
			var a := TAU * (k + alea.randf() * 0.6) / 44.0
			var p := Vector2(b.x + sin(a) * b.z * 1.03, b.y + cos(a) * b.w * 1.03)
			if PlanTheatre.vers_scene(p).y > PlanTheatre.SCENE_ARRIERE and PlanTheatre.vers_scene(p).y < PlanTheatre.bord_avant(PlanTheatre.vers_scene(p).x) and absf(PlanTheatre.vers_scene(p).x) < 7.0:
				continue
			_rocher(_ancre(p, 0.02), alea.randf_range(0.13, 0.30), 0.7)
			if k % 3 == 0:
				_touffe(3 if k % 2 else 2, _ancre(p + Vector2(sin(a), cos(a)) * 0.35, 0.0), 0.8, 0.5, Vector3(sin(a), 0, cos(a)), 0.1, 0.9)
		f.lampe(Vector3(b.x, 0.5, b.y), Color(0.9, 0.62, 0.70) * 3.0, 3.4)
	for j in PlanTheatre.JETS:
		f.lampe(Vector3(j.x, 0.35, j.y), Color(1.0, 0.70, 0.42) * 5.0 * j.w, 2.6)
		f.lampe(Vector3(j.x, 1.3, j.y), Color(1.0, 0.74, 0.60) * 2.4 * j.w, 2.8)
	for c: Array in PlanTheatre.CASCADES:
		_rochers_de_cascade(c)
	# Le talus de pierres entre les gradins et le bassin du fond.
	for k in 26:
		var a := lerpf(PlanTheatre.RANG_FIN - 7.5, -150.0, alea.randf())
		var r := alea.randf_range(13.9, 15.4)
		var p := PlanTheatre.polaire(a, r)
		if PlanTheatre.part_bassin(p) > 1.05 and _loin_des_cascades(p, 1.0):
			_rocher(_sur_terre(p, 0.05), alea.randf_range(0.35, 0.75))
	for k in 16:                # le mur de soutènement au bout de la terrasse
		var p := PlanTheatre.polaire(PlanTheatre.RANG_FIN - 8.0 + alea.randf_range(-0.6, 0.4), lerpf(7.0, 14.0, k / 15.0))
		_rocher(Vector3(p.x, PlanTheatre.gradin(-118.0, p.length()) * 0.45, p.y), 0.30 + 0.030 * k, 0.9)
	for k in 14:                # et ceux du bassin de droite, jusqu'à la colonne
		var p := Vector2(lerpf(8.2, 10.4, alea.randf()), lerpf(-1.6, 1.2, k / 13.0))
		if _loin_des_cascades(p, 0.9):
			_rocher(_ancre(p, alea.randf_range(0.1, 0.9)), alea.randf_range(0.4, 0.75))


func _loin_des_cascades(p: Vector2, marge: float) -> bool:
	for c: Array in PlanTheatre.CASCADES:
		var a := deg_to_rad(c[5])
		var o := Vector2(c[0], c[1])
		for d: float in [0.0, 0.8, 1.6]:
			if p.distance_to(o + Vector2(sin(a), cos(a)) * d) < marge:
				return false
	return true


## Une cascade sort d'un éboulis : rochers derrière et de chaque côté, pierre plate au sommet, lumière violette au pied.
func _rochers_de_cascade(c: Array) -> void:
	var a := deg_to_rad(c[5])
	var b := Basis(Vector3.UP, a)
	var o := Vector3(c[0], 0, c[1])
	var haut: float = c[2]
	var bas: float = c[3]
	var l: float = c[4]
	var h := haut - bas
	if h > 0.9:
		for k in 5:
			var y := lerpf(bas - 0.1, haut - 0.30, k / 4.0)
			_rocher(o + b * Vector3(alea.randf_range(-0.2, 0.2) * l, y, -0.35 - 0.05 * k), 0.36 + 0.30 * l * 0.6, 0.62)
			for s: float in [-1.0, 1.0]:
				_rocher(o + b * Vector3(s * (l * 0.5 + 0.34 + alea.randf_range(0.0, 0.16)), y + alea.randf_range(-0.1, 0.1), 0.12 + 0.12 * (4 - k)), alea.randf_range(0.34, 0.52), 0.78)
	_galbe("galet", o + b * Vector3(0, haut - 0.06, -0.12), b, Vector3(l * 0.56, 0.10, 0.42), 0.5, 12, 6, 0.05)
	for s: float in [-1.0, 1.0]:
		for k in 5:
			var p := o + b * Vector3(s * (l * 0.5 + 0.35 + 0.22 * k), haut - 0.12 * k, -0.15)
			_touffe([1, 2, 3, 2, 3][k], p, alea.randf_range(0.6, 0.95), alea.randf_range(0.45, 0.7), b * Vector3(s * 0.3, 0, 1), 0.2, 1.1)
			_feuille(p + b * Vector3(0, -0.35, 0.35), 0.5, b * Vector3(s * 0.3, 0.3, 1), 3, 1.1)
	f.lampe(o + b * Vector3(0, bas + 0.35, 1.15), Color(0.66, 0.36, 1.0) * 2.6, 2.4)
	f.lampe(o + b * Vector3(0, haut - 0.3, 0.9), Color(0.70, 0.46, 1.0) * 1.0, 2.0)
	f.ampoule(o + b * Vector3(0, bas + 0.05, 1.0), 0.9 * l, Color(0.72, 0.40, 1.0) * 0.6)


# --- Jardin --------------------------------------------------------------------------------------------------------------------------------------------

## Sème des touffes dans un nuage de points ; `genres` : images possibles, `t` : tailles.
func _semer(points: Array[Vector2], genres: Array[int], t: Vector2, vers: Vector3, clarte := Vector2(0.6, 1.1)) -> void:
	for p in points:
		var h := alea.randf_range(t.x, t.y)
		var d := vers if vers != Vector3.ZERO else Vector3(-p.x, 0, -p.y + 4.0).normalized()
		_touffe(genres[alea.randi() % genres.size()], _sur_terre(p, -0.05), h * 1.2, h, d + _au_hasard(0.8), alea.randf_range(-0.05, 0.25), alea.randf_range(clarte.x, clarte.y))


func _libre(p: Vector2) -> bool:
	var d := rad_to_deg(atan2(p.x, p.y))
	var r := p.length()
	if PlanTheatre.hors_allee(p) < 0.12 or r < PlanTheatre.rond(d) + 0.05 or PlanTheatre.part_bassin(p) < 1.08:
		return false
	if d < 0.0 and d > PlanTheatre.RANG_FIN - 8.0 and r < (14.6 if d < PlanTheatre.ESCALIER + 5.0 else 12.95) and (r > 5.8 or d < -10.0):
		return false
	var s := PlanTheatre.vers_scene(p)
	if absf(s.x) < 7.1 and s.y > PlanTheatre.SCENE_ARRIERE - 0.1 and s.y < PlanTheatre.bord_avant(s.x) + 0.05:
		return false
	return not (absf(s.x) < 2.0 and s.y < 4.5 and s.y > 2.0) and Vector2(s.x, s.y - 5.0).length() > PlanTheatre.AVANT_R + 0.36


func _jardin() -> void:
	# Au pied de la scène et de part et d'autre des marches.
	for k in 150:
		var x := alea.randf_range(2.15, 6.6) * (1.0 if k % 2 else -1.0)
		var z := PlanTheatre.bord_avant(x) + alea.randf_range(0.12, 0.62)
		var p := PlanTheatre.en_scene(Vector3(x, 0, z))
		if PlanTheatre.part_bassin(Vector2(p.x, p.z)) < 0.96:
			p.y = 0.0
		var t := alea.randf_range(0.40, 0.70)
		var face := PlanTheatre.pose_scene().basis * Vector3(0, 0, 1)
		_touffe([2, 2, 3, 1, 0][alea.randi() % 5], p + Vector3(0, -0.03, 0), t * 1.25, t, face + _au_hasard(0.6), 0.15, alea.randf_range(0.8, 1.3))
	for s: float in [-1.0, 1.0]:              # les hortensias pâles près des marches
		for k in 7:
			var p := PlanTheatre.en_scene(Vector3(s * alea.randf_range(2.1, 3.1), 0.05, PlanTheatre.bord_avant(2.6) + alea.randf_range(0.2, 0.8)))
			_touffe(1, p, 0.85, 0.72, PlanTheatre.pose_scene().basis * Vector3(0, 0, 1) + _au_hasard(0.4), 0.1, 1.3)
	# Le croissant fleuri à gauche du rond, et le massif à droite.
	for k in 90:
		var a := alea.randf_range(-84.0, -20.0)
		var p := PlanTheatre.polaire(a, PlanTheatre.AVANT_R + alea.randf_range(0.42, 0.95))
		var t := alea.randf_range(0.26, 0.46)
		_touffe([2, 3, 3, 2, 0][alea.randi() % 5], _ancre(p, -0.02), t * 1.3, t, Vector3(p.x, 0, p.y) + _au_hasard(1.0), 0.2, alea.randf_range(0.8, 1.2))
	for a: float in [-76.0, -58.0, -40.0, -26.0]:
		var p := PlanTheatre.polaire(a, PlanTheatre.AVANT_R + 0.68)
		f.tour("vitre_lampe", _ancre(p), PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.08, 0.22)]), 6)
		f.ampoule(_ancre(p, 0.16), 0.55)
		f.lampe(_ancre(p, 0.40), LUEUR * 1.8, 1.8)
	var droite: Array[Vector2] = []
	for k in 520:
		var p := Vector2(alea.randf_range(1.7, 6.4), alea.randf_range(-0.6, 8.6))
		if _libre(p) and p.x < 4.9 + maxf(p.y - 4.6, 0.0):
			droite.append(p)
	_semer(droite, [3, 3, 2, 2, 0, 1], Vector2(0.26, 0.50), Vector3(-0.6, 0, 0.8), Vector2(0.7, 1.2))
	# Les massifs du haut, derrière le dernier rang, et tout autour.
	var haut: Array[Vector2] = []
	for k in 900:
		var p := PlanTheatre.polaire(alea.randf_range(-152.0, -14.0), alea.randf_range(13.0, 17.5))
		if _libre(p) and _loin_des_cascades(p, 0.8):
			haut.append(p)
	_semer(haut, [2, 0, 3, 2, 1, 3], Vector2(0.45, 0.85), Vector3.ZERO, Vector2(0.6, 1.1))
	var partout: Array[Vector2] = []
	for k in 900:
		var p := Vector2(alea.randf_range(-13.0, 9.0), alea.randf_range(8.0, 27.0))
		if _libre(p) and PlanTheatre.hors_allee(p) < 4.5 and (p.y > 17.2 or PlanTheatre.hors_allee(p) > 1.8):
			partout.append(p)
	_semer(partout, [3, 2, 0, 3, 2, 1], Vector2(0.5, 0.95), Vector3.ZERO, Vector2(0.6, 1.05))
	var bois: Array[Vector2] = []
	for k in 700:
		var a := alea.randf() * 360.0
		var p := PlanTheatre.polaire(a, alea.randf_range(15.0, 30.0))
		if _libre(p):
			bois.append(p)
	_semer(bois, [3, 3, 3, 2], Vector2(0.8, 1.5), Vector3.ZERO, Vector2(0.45, 0.85))
	for l in PlanTheatre.LANTERNES:
		_mauresque(_sur_terre(Vector2(l.x, l.y), 0.02) if l.z < 1.3 else Vector3(l.x, 0.0, l.y), l.z)
	for c in PlanTheatre.COLONNES:
		_colonne_theatre(Vector3(c.x, c.z - 0.15, c.y), c.w, 1.08 if c.x < 0.0 else 0.8)
		for k in 34:
			var a := alea.randf() * TAU
			_feuille(Vector3(c.x + sin(a) * 0.55, c.z + c.w * lerpf(0.02, 0.42, pow(alea.randf(), 1.6)), c.y + cos(a) * 0.55), alea.randf_range(0.28, 0.5), Vector3(sin(a), 0.3, cos(a)), 3, alea.randf_range(0.7, 1.2))
	var d := PlanTheatre.COLONNES[1]        # la vasque fleurie de la colonne de droite
	for k in 14:
		var a := TAU * k / 14.0
		glycine(f, "feuillage_lac", Vector3(d.x + sin(a) * 0.65, d.z + d.w * 0.52, d.y + cos(a) * 0.65), alea.randf_range(0.7, 1.4), a, 1.2)
		_feuille(Vector3(d.x + sin(a) * 0.6, d.z + d.w * 0.54, d.y + cos(a) * 0.6), 0.6, Vector3(sin(a), 0.6, cos(a)), 3, 1.1)
	for b: Array in PlanTheatre.BANNIERES:
		_banniere(b)
	# Petits lampions posés sur les murets.
	for q: Vector2 in [PlanTheatre.polaire(-96.0, 12.72), PlanTheatre.polaire(-88.0, 12.72), PlanTheatre.polaire(-108.0, 12.72), PlanTheatre.polaire(-60.0, 12.72), PlanTheatre.polaire(-46.0, 12.72)]:
		_mauresque(_ancre(q, PlanTheatre.gradin(rad_to_deg(atan2(q.x, q.y)), PlanTheatre.rang_r(5) - 0.2) + PlanTheatre.DOSSIER_H), 0.36)


## Deux mâts, une traverse, et l'étoffe prune au papillon.
func _banniere(b: Array) -> void:
	f.pose = Transform3D(Basis(Vector3.UP, deg_to_rad(b[6])), Vector3(b[0], 0, b[1]))
	var l: float = b[4]
	var haut: float = b[3]
	for c: float in [-1.0, 1.0]:
		var x := c * (l * 0.5 + 0.10)
		f.moulure("bois_sombre", PackedVector3Array([Vector3(x, float(b[2]) - 0.4, 0), Vector3(x, haut + 0.25, 0)]), Fabrique.rond(0.040, 6), Vector3.RIGHT)
		for k in 9:
			f.ampoule(Vector3(x, haut - 0.1 - 0.52 * k, 0.05), 0.10)
	f.moulure("bois_sombre", PackedVector3Array([Vector3(-l * 0.5 - 0.35, haut + 0.05, 0.02), Vector3(l * 0.5 + 0.35, haut + 0.05, 0.02)]), Fabrique.rond(0.035, 6), Vector3.UP)
	f.moulure("fer", PackedVector3Array([Vector3(0, haut, 0), Vector3(0, haut + 0.75, 0)]), Fabrique.rond(0.02, 5), Vector3.RIGHT)
	var s := f.surface("banniere")
	var o := s.v.size()
	for j in 9:
		for i in 3:
			f.sommet(s, Vector3((i / 2.0 - 0.5) * l, haut - float(b[5]) * j / 8.0, 0.04), Vector3.BACK, Vector2(i / 2.0, j / 8.0))
	for j in 8:
		for i in 2:
			var k := o + j * 3 + i
			f.carre(s, k, k + 1, k + 4, k + 3)
	f.lampe(Vector3(0, haut - float(b[5]) * 0.45, 1.3), Color(1.0, 0.62, 0.36) * 4.4, 3.6)
	f.pose = Transform3D.IDENTITY


## Voiles d'ombrage : un triangle d'étoffe dont les bords se creusent, une guirlande le long du bord haut.
func _voiles() -> void:
	for t: Array in PlanTheatre.VOILES:
		var a: Vector3 = t[0]
		var b: Vector3 = t[1]
		var c: Vector3 = t[2]
		var creux: float = t[3]
		var centre := (a + b + c) / 3.0
		f.nappe("voile", func(u: float, v: float) -> Vector3:
			var p := a.lerp(b.lerp(c, u), v)
			var bord := 4.0 * u * (1.0 - u) * v                  # le bord opposé à `a` se creuse, les deux autres aussi
			var cotes := 4.0 * v * (1.0 - v) * absf(u * 2.0 - 1.0)
			return p.lerp(centre, 0.16 * bord + 0.10 * cotes) + Vector3(0, -0.55 * v * (1.0 - v) * 2.0 - creux * bord, 0), 14, 14, Vector2(1, 1), Vector3.DOWN)
		for coin: Vector3 in [b, c]:
			f.moulure("fer", PackedVector3Array([coin, coin + (coin - centre).normalized() * 2.6 + Vector3(0, 0.5, 0)]), Fabrique.rond(0.018, 4), Vector3.UP)
		var corde := PackedVector3Array()
		for i in 17:
			corde.append(a.lerp(c, i / 16.0) + Vector3(0, 0.25 - 0.5 * sin(PI * i / 16.0), 0))
		f.guirlande(corde, 0.42, 0.13, 0.7)
		f.lampe(centre + Vector3(0, -1.4, 0), Color(1.0, 0.66, 0.42) * 7.0, 5.5)


# --- Arbres ---------------------------------------------------------------------------------------------------------------------------------------------------

func _grand_arbre(a: Vector4) -> void:
	var p := _sur_terre(Vector2(a.x, a.y), -0.25)
	var t := a.z
	var rond_ := a.w > 0.5
	var bouts: Array[Vector3] = []
	var h := (3.6 if rond_ else 5.6) * t
	var penche := _au_hasard(0.35) * Vector3(1, 0, 1) * t + Vector3(a.w * 5.0 if not rond_ else 0.0, 0, 0)
	# Le tronc s'évase au pied.
	var c := PackedVector3Array()
	var e := PackedFloat32Array()
	for i in 9:
		var u := i / 8.0
		c.append(p + Vector3(0, h * u, 0) + penche * u * u)
		e.append(t * (0.21 - 0.08 * u + 0.17 * pow(1.0 - u, 9.0)))
	f.moulure("ecorce", c, Fabrique.rond(1.0, 10), Vector3.RIGHT, false, e)
	var tete := c[8]
	for k in 4:
		var ang := TAU * (k + alea.randf() * 0.5) / 4.0
		var dir := Vector3(sin(ang) * 0.75, 0.85, cos(ang) * 0.75).normalized()
		nature._branche(tete - Vector3(0, 0.25 * k * t, 0), tete + dir * 1.9 * t, 0.12 * t, 0.06 * t, 2, t * 1.25, bouts)
	var centre := tete + Vector3(0, 1.9 * t, 0)
	for b in bouts:
		for k in 8:
			var q := b + _au_hasard(1.25 * t)
			var n := (q - centre).normalized() + Vector3(0, 0.2, 0)
			var clair := lerpf(0.45, 1.25, smoothstep(0.2, 1.0, q.distance_to(centre) / (3.4 * t))) * alea.randf_range(0.7, 1.15)
			carte(f, "verdure", q, alea.randf_range(1.0, 1.7) * t, alea.randf_range(1.0, 1.7) * t, n, 3, alea.randf_range(-0.6, 0.6), n * Vector3(1, 0.4, 1) + _au_hasard(0.7), 0.8, clair)
	if not rond_:              # quelques branches basses et du lierre au pied
		for k in 10:
			var u := alea.randf_range(0.62, 0.95)
			var q := p + Vector3(0, h * u, 0) + _au_hasard(1.5 * t) * Vector3(1, 0.25, 1)
			carte(f, "verdure", q, 1.2 * t, 1.2 * t, Vector3(0, 0.6, 0.5), 3, alea.randf_range(-0.6, 0.6), _au_hasard(1.0) + Vector3(0, 0, 0.4), 0.9, alea.randf_range(0.6, 1.1))


## Vers où l'on voit le ciel entre les arbres, sur le visuel.
func _trouee(p: Vector2) -> float:
	var o := Vector2(PlanTheatre.CAMERA_DEPART.x, PlanTheatre.CAMERA_DEPART.z)
	var pente := (p.x - o.x) / maxf(o.y - p.y, 0.1)
	if p.y > o.y - 4.0:
		return 0.0
	return maxf(exp(-pow((pente + 0.09) / 0.10, 2.0)), 0.55 * smoothstep(-0.85, -0.6, pente) * smoothstep(-0.12, -0.25, pente))


func _foret() -> void:
	for k in 230:
		var a := alea.randf() * TAU
		var r := 17.5 + 24.0 * pow(alea.randf(), 0.9)
		var p := Vector2(sin(a), cos(a)) * r
		if PlanTheatre.hors_allee(p) < 3.0:
			continue
		var vide := _trouee(p)
		var t := alea.randf_range(2.6, 4.2) * (1.0 - 0.45 * vide)
		var h := alea.randf_range(6.5, 11.0) * (1.0 - 0.72 * vide)
		var pied := _sur_terre(p, -0.2)
		var vers := Vector3(-p.x, 0, -p.y).normalized()
		f.moulure("ecorce", PackedVector3Array([pied, pied + Vector3(alea.randf_range(-0.4, 0.4), h * 0.5, 0), pied + Vector3(0, h, 0)]), Fabrique.rond(alea.randf_range(0.13, 0.26), 5), Vector3.RIGHT)
		for i in 11:
			var d := _au_hasard(1.0)
			var q := pied + Vector3(d.x * t * 0.75, h * 0.92 + d.y * t * 0.75, d.z * t * 0.75)
			carte(f, "verdure", q, t * alea.randf_range(0.8, 1.2), t * alea.randf_range(0.8, 1.2), Vector3(d.x, 0.5 + d.y, d.z) + vers * 0.3, 3, alea.randf_range(-0.6, 0.6), vers + _au_hasard(0.5) * Vector3(1, 0.3, 1), 0.5, lerpf(0.5, 1.1, smoothstep(-0.7, 0.8, d.y)))
	for k in 520:               # au loin, une seule masse sombre
		var a := alea.randf() * TAU
		var p := Vector2(sin(a), cos(a)) * alea.randf_range(34.0, 80.0)
		var vide := _trouee(p)
		var t := alea.randf_range(5.0, 9.0) * (1.0 - 0.35 * vide)
		var vers := Vector3(-p.x, 0, -p.y).normalized()
		carte(f, "verdure", _sur_terre(p, t * (0.35 + 0.5 * alea.randf() * (1.0 - vide))), t, t, vers * 0.6 + Vector3(0, 0.6, 0), 3, alea.randf_range(-0.5, 0.5), vers + _au_hasard(0.3) * Vector3(1, 0.3, 1), 0.2, alea.randf_range(0.55, 0.9))


# --- Premier plan --------------------------------------------------------------------------------------------------------------------------------------------------

## La hauteur que les fleurs ne dépassent pas, vue de la caméra : (pixel x, pixel y) relevés sur le visuel.
const CIME_GAUCHE: Array[Vector2] = [Vector2(-200, 440), Vector2(-20, 446), Vector2(12, 480), Vector2(20, 660), Vector2(212, 660), Vector2(222, 480), Vector2(290, 522), Vector2(325, 552), Vector2(425, 556), Vector2(470, 592), Vector2(540, 640), Vector2(650, 730)]
const CIME_DROITE: Array[Vector2] = [Vector2(860, 590), Vector2(900, 540), Vector2(960, 505), Vector2(1020, 478), Vector2(1070, 446), Vector2(1200, 436), Vector2(1330, 440)]


func _cime(liste: Array[Vector2], px: float) -> float:
	for i in liste.size() - 1:
		if px <= liste[i + 1].x:
			return lerpf(liste[i].y, liste[i + 1].y, clampf((px - liste[i].x) / (liste[i + 1].x - liste[i].x), 0.0, 1.0))
	return liste[liste.size() - 1].y


func _devant() -> void:
	var oeil := PlanTheatre.CAMERA_DEPART
	var focale := 360.0 / tan(deg_to_rad(PlanTheatre.CAMERA_CHAMP * 0.5))
	for essai in 2400:
		var gauche := essai % 5 != 0
		var p := Vector2(alea.randf_range(-9.0, -2.6), alea.randf_range(10.6, 15.3)) if gauche else Vector2(alea.randf_range(-1.4, 5.2), alea.randf_range(7.4, 14.6))
		var d := oeil.z - p.y
		if not _libre(p) or d < 1.6 or p.distance_to(Vector2(-5.33, 12.75)) < 0.42 or p.distance_to(Vector2(0.42, 10.4)) < 0.34 or p.distance_to(Vector2(1.55, 11.75)) < 0.7:
			continue
		var px := 640.0 + (p.x - oeil.x) / d * focale
		if px < -260.0 or px > 1500.0:
			continue
		var cime := _cime(CIME_GAUCHE if gauche else CIME_DROITE, px)
		var y := oeil.y + (320.0 - cime) / focale * d - PlanTheatre.terrain(p)
		if y < 0.12:
			continue
		var h := minf(alea.randf_range(0.36, 0.72), y * alea.randf_range(0.82, 1.06))
		var genre: int = [0, 2, 2, 0, 2, 0, 2, 2][alea.randi() % 8] if gauche else [3, 0, 2, 3, 2, 3][alea.randi() % 6]
		_touffe(genre, _sur_terre(p, -0.04), h * alea.randf_range(1.05, 1.4), h, Vector3(0, 0, 1) + _au_hasard(0.7), alea.randf_range(-0.05, 0.2), alea.randf_range(0.45, 1.15) * (0.6 if genre == 3 else 1.0))
		if essai % 2 == 0:
			for i in 2:
				_feuille(_sur_terre(p, h * alea.randf_range(0.15, 0.75)) + _au_hasard(0.15), alea.randf_range(0.22, 0.40), Vector3(0, 0.7, 0.7), 3, alea.randf_range(0.5, 1.0))
	# Le buisson de pivoines blanches, à sa place exacte.
	for q: Vector4 in [Vector4(1108, 440, 26, 5.9), Vector4(1068, 466, 25, 5.8), Vector4(1150, 458, 24, 5.9), Vector4(1104, 478, 27, 5.6), Vector4(1168, 480, 22, 5.7), Vector4(1044, 456, 20, 6.2), Vector4(1200, 466, 20, 6.0)]:
		var p := PlanTheatre.devant(q.x, q.y, q.w)
		_pivoine(p, q.z / focale * q.w * 1.15, Vector3(alea.randf_range(-0.2, 0.2), 0.7, 0.8))
	for k in 40:
		var p := PlanTheatre.devant(alea.randf_range(1010, 1230), alea.randf_range(480, 600), alea.randf_range(5.2, 6.2))
		_feuille(p, alea.randf_range(0.26, 0.42), Vector3(0, 0.6, 0.8), 3, alea.randf_range(0.7, 1.2))
	for q: Vector3 in [Vector3(1155, 528, 4.6), Vector3(1220, 590, 3.4), Vector3(1262, 640, 2.9), Vector3(1230, 660, 3.0), Vector3(604, 662, 2.75), Vector3(662, 700, 2.7), Vector3(500, 690, 2.75), Vector3(75, 690, 2.5), Vector3(165, 690, 2.6), Vector3(262, 640, 2.9), Vector3(20, 640, 2.8)]:
		var p := PlanTheatre.devant(q.x, q.y, q.z)
		_simple(p, alea.randf_range(0.085, 0.125), Vector3(alea.randf_range(-0.4, 0.4), 0.55, 0.9))
		f.moulure("ecorce", PackedVector3Array([p, Vector3(p.x, 0.0, p.z - 0.05)]), Fabrique.rond(0.007, 4), Vector3.RIGHT)
	f.lampe(Vector3(0.35, 1.5, 13.4), Color(1.0, 0.78, 0.58) * 2.2, 3.6)
	f.lampe(Vector3(-4.2, 1.7, 14.6), Color(1.0, 0.80, 0.70) * 1.3, 4.0)
	f.lampe(Vector3(-2.3, 2.2, 13.0), Color(1.0, 0.78, 0.60) * 1.5, 4.6)
	# Les deux gros rochers de droite.
	_galbe("galet", Vector3(-0.48, 0.16, 12.95), Basis(Vector3.UP, 0.5), Vector3(0.34, 0.31, 0.30), 0.74, 26, 18, 0.10)
	_galbe("galet", Vector3(-0.22, 0.10, 13.95), Basis(Vector3.UP, -0.3), Vector3(0.58, 0.34, 0.40), 0.72, 26, 18, 0.10)
	_galbe("galet", Vector3(0.35, 0.18, 12.4), Basis(Vector3.UP, 1.2), Vector3(0.36, 0.28, 0.30), 0.76, 20, 14, 0.10)


## Pivoine en volume : des pétales larges serrés en boule.
func _pivoine(p: Vector3, r: float, axe: Vector3) -> void:
	axe = axe.normalized()
	var t := axe.cross(Vector3.RIGHT if absf(axe.x) < 0.8 else Vector3.BACK).normalized()
	for k in 5:
		var q := k / 4.0
		var nb: int = [5, 8, 10, 12, 12][k]
		for i in nb:
			var dir := t.rotated(axe, TAU * (i + 0.5 * (k % 2) + alea.randf_range(-0.15, 0.15)) / nb)
			var s := f.surface("pivoine")
			var debut := s.v.size()
			_petale("pivoine", p + axe * r * lerpf(0.35, -0.10, q) + dir * r * 0.10, dir, axe, r * lerpf(0.55, 0.98, q), r * lerpf(0.24, 0.36, q), lerpf(1.35, -0.10, q), lerpf(0.2, 0.7, q))
			for j in range(debut, s.v.size()):
				s.clarte[j] = alea.randf_range(0.82, 1.05) * lerpf(0.55, 1.0, s.uv[j].y) * lerpf(1.0, 0.75, q)
	for k in 5:
		_feuille(p - axe * r * 0.9 + _au_hasard(r * 0.7), r * 2.0, axe, 3, 0.8)


## Fleur simple violette à sept pétales.
func _simple(p: Vector3, r: float, axe: Vector3) -> void:
	axe = axe.normalized()
	var t := axe.cross(Vector3.RIGHT if absf(axe.x) < 0.8 else Vector3.BACK).normalized()
	for etage in 2:
		for i in 7:
			var dir := t.rotated(axe, TAU * (i + 0.5 * etage) / 7.0)
			_petale("petale_violet", p - axe * r * 0.08 * etage, dir, axe, r * (0.78 if etage == 0 else 1.0), r * 0.34, 0.34 - 0.2 * etage, -0.35)
	f.tour("etamine", p + axe * r * 0.04, PackedVector2Array([Vector2(r * 0.16, 0.0), Vector2(r * 0.12, r * 0.08), Vector2(0, r * 0.10)]), 7)


# --- L'entrée, sur la Grande Place ---------------------------------------------------------------------------------------------------------

## Un petit portique du théâtre au bord du jardin : deux colonnes de pierre dorée, les ailes de vitrail au-dessus, l'enseigne,
## et le rideau prune entrouvert sur le papillon de lumière. `p` : x, z, orientation.
func entree(atelier: Fabrique, p: Vector3) -> void:
	f = atelier
	alea.seed = 93
	var ici := Transform3D(Basis(Vector3.UP, deg_to_rad(p.z)), Vector3(p.x, 0, p.y))
	f.pose = ici
	for c: float in [-1.0, 1.0]:
		_colonne_theatre(Vector3(c * 1.62, 0, 0), 3.35, 0.56)
		f.pan("pierre_doree", Vector3(c * 1.42, 0, -0.1), Vector3(c * 1.42, 0, -1.15), Vector3(c * 1.42, 3.2, -1.15), Vector3(c * 1.42, 3.2, -0.1), Vector3(-c, 0, 0), 0.8)
		f.pan("pierre_doree", Vector3(c * 1.72, 0, -0.1), Vector3(c * 1.72, 0, -1.25), Vector3(c * 1.72, 3.2, -1.25), Vector3(c * 1.72, 3.2, -0.1), Vector3(c, 0, 0), 0.8)
	f.pan("pierre_doree", Vector3(-1.72, 0, -1.25), Vector3(1.72, 0, -1.25), Vector3(1.72, 3.2, -1.25), Vector3(-1.72, 3.2, -1.25), Vector3.FORWARD, 0.8)
	f.boite("pierre_doree", Vector3(0, 3.30, -0.48), Vector3(3.56, 0.20, 1.60), 0.6, true)
	f.boite("or", Vector3(0, 3.42, -0.48), Vector3(3.64, 0.05, 1.68), 1.0, true)
	# Le fond et les deux pans relevés, comme sur la scène.
	_pan_de_rideau(func(u: float, v: float) -> Vector3: return Vector3(lerpf(-1.40, 1.40, u), lerpf(3.18, 0.02, v), -1.05), 48, 8, 9.0, 0.02, 0.30)
	for c: float in [-1.0, 1.0]:
		_pan_de_rideau(func(u: float, v: float) -> Vector3:
			var x := lerpf(lerpf(1.40, 0.30, u), lerpf(1.38, 1.12, u), pow(v / 0.6, 1.6)) if v < 0.6 else lerpf(lerpf(1.38, 1.12, u), lerpf(1.40, 0.92, u), sqrt((v - 0.6) / 0.4))
			return Vector3(c * x, lerpf(3.18, 0.02, v) - 0.12 * u * sin(PI * v), -0.30), 26, 14, 4.0, 0.035)
		f.moulure("or_vieux", PackedVector3Array([Vector3(c * 1.08, 1.27, -0.22), Vector3(c * 1.24, 1.24, -0.20), Vector3(c * 1.40, 1.34, -0.30)]), Fabrique.rond(0.022, 6), Vector3.UP)
	_panneau("papillon_fond", Vector3(0, 1.72, -0.96), Basis.IDENTITY, 1.35, 1.35, 1.1)
	# Le linteau et son enseigne, puis les ailes.
	f.boite("or_vieux", Vector3(0, 2.92, 0.12), Vector3(2.62, 0.52, 0.10), 0.6, true)
	var s := f.surface("enseigne_theatre")
	var o := s.v.size()
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		f.sommet(s, Vector3(q.x * 1.26, 2.92 + q.y * 0.217, 0.18), Vector3.BACK, Vector2(q.x * 0.5 + 0.5, 0.5 - q.y * 0.5))
	f.carre(s, o, o + 1, o + 2, o + 3)
	var bas := INF
	for q in PlanTheatre.aile():
		bas = minf(bas, q.y)
	var t := 0.355
	f.pose = ici * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * t), Vector3(0, 3.36 - bas * t, 0.05))
	_ailes(t)
	f.pose = ici
	f.tour("or", Vector3(0, 3.44, 0.10), PackedVector2Array([Vector2(0.16, 0), Vector2(0.18, 0.06), Vector2(0.08, 0.16), Vector2(0.10, 0.5), Vector2(0.05, 0.9), Vector2(0.0, 1.15)]), 10, true)
	# Le seuil et ses deux filets de lumière.
	f.boite("pierre_doree", Vector3(0, 0.010, 0.85), Vector3(2.5, 0.020, 3.7), 0.5)
	for c: float in [-1.0, 1.0]:
		_ruban(PackedVector3Array([Vector3(c * 1.20, 0.022, -0.6), Vector3(c * 1.20, 0.022, 2.65)]), 1.0, Vector3(0, 0.35, 0), 0.8, 1.6)
	f.lampe(Vector3(0, 1.6, 0.8), Color(1.0, 0.52, 0.34) * 5.0, 4.6)
	f.lampe(Vector3(0, 1.7, -0.6), Color(1.0, 0.50, 0.42) * 3.5, 2.6)
	f.lampe(Vector3(0, 4.4, 1.0), Color(1.0, 0.50, 0.42) * 3.0, 4.0)
	f.pose = Transform3D.IDENTITY
	for c: float in [-1.0, 1.0]:
		_mauresque(ici * Vector3(c * 1.95, 0, 1.25), 0.85)
