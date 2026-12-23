extends RefCounted
## Les plans du film d'ouverture. Voir scenario.gd pour leur ordre et leur durée.

const Scene := preload("res://outils/film/scene.gd")
const O := preload("res://outils/film/objets.gd")
const Acteurs := preload("res://outils/film/acteurs.gd")

const PRUNE := Color("4a1f63")
const TENUE := Vector3(0.0, 0.0, -41.7)
const TABLE := Transform3D(Basis(Vector3(0.9553365, 0, -0.2955202), Vector3.UP, Vector3(0.2955202, 0, 0.9553365)), Vector3(1.05, 0, -40.5))


static func creer(nom: String) -> Scene:
	match nom:
		"eveil": return Eveil.new()
		"pont": return Pont.new()
		"nef": return Nef.new()
		"descente": return Descente.new()
		"visage": return Visage.new()
		"chemin": return Chemin.new()
		"adieu": return Adieu.new()
		"serre": return Serre.new()
		"tenue": return LaTenue.new()
		"cadeaux": return Cadeaux.new()
	return LaLettre.new()


# --- 1. On ouvre les yeux sur la Grande Place. Un papillon d'or est posé sur notre doigt ; il s'envole vers le palais. -------------

class Eveil extends Scene:
	var bras: Skeleton3D
	var ami: Papillon
	var _pose_sur := Transform3D.IDENTITY

	func _init() -> void:
		ou = "place"
		prises = 24

	func installer() -> void:
		var foule: Node3D = (load("res://scripts/foule.gd") as GDScript).new()
		foule.set("lieu", lieu)
		add_child(foule)
		bras = Acteurs.bras()
		add_child(bras)
		ami = papillon(0.105, 420, 0.10)
		poussiere(AABB(Vector3(-7, 0.3, 12), Vector3(7, 3.5, 9)), 260, 0.8)

	func jouer(t: float, dt: float) -> void:
		var oeil: Vector3 = cle(t, [[4.6, Vector3(-3.8, 1.60, 21.7)], [9.0, Vector3(-3.35, 1.64, 17.6)], [10.0, Vector3(-3.2, 1.64, 16.4)]])
		var cible: Vector3 = cle(t, [[0.0, Vector3(-3.86, 1.49, 21.0)], [2.6, Vector3(-3.92, 1.50, 21.0)], [4.4, Vector3(-4.15, 1.72, 18.7)], [6.4, Vector3(-3.3, 1.95, 15.6)], [9.0, Vector3(-2.1, 1.90, 11.0)]])
		cible = oeil + (cible - Vector3(-3.8, 1.60, 21.7)).normalized() if t < 4.6 else oeil + (cible - oeil).normalized()
		regarder(t, oeil, cible, smoothstep(4.8, 5.8, t))
		objectif.champ = cle(t, [[0.0, 46.0], [3.0, 46.0], [5.6, 50.0]])
		objectif.nette = cle(t, [[0.0, 0.62], [1.2, 0.46], [3.5, 0.50], [4.3, 2.2], [5.2, 9.0], [6.5, 14.0]])
		objectif.ouverture = cle(t, [[0.0, 0.0085], [1.5, 0.0042], [3.6, 0.0042], [5.4, 0.010]])
		# La main, dans le coin du regard ; elle se baisse une fois le papillon parti.
		var c := objectif.place
		var baisse := smoothstep(3.7, 5.3, t)
		var leve := 0.012 * sin(t * 1.3) + 0.018 * smoothstep(2.4, 3.3, t)
		var doigts := Vector3(-0.42, 0.20 - 0.6 * baisse, -0.90)
		Acteurs.serrer(bras, 0.22 + 0.25 * baisse, Vector3(0, 0, -0.16 + 0.06 * sin(t * 0.9)))
		var b := c.basis * Acteurs.sens_du_bras(doigts, Vector3(-0.25, -1.0, -0.05))
		var i := bras.get_bone_global_pose(6).origin
		bras.global_transform = Transform3D(b, c * Vector3(0.015 + 0.10 * baisse, -0.085 + leve - 0.42 * baisse, -0.47) - b * i)
		# Le papillon : posé, il ouvre et ferme ses ailes ; puis il s'élance.
		var os := bras.get_bone_global_pose(6)
		var sur := bras.global_transform * (os * Vector3(-0.012, 0.0125, 0.0))
		var depart := 3.35
		if t < depart:
			ami.voler(sur, b * Vector3(-0.55, 0.10, 0.85), b * Vector3(-0.25, 1.0, -0.15))
			var ouvre := 0.62 + 0.50 * sin(t * 2.1 - 0.6) + 0.5 * smoothstep(2.6, 2.75, t) * sin((t - 2.6) * 30.0) * smoothstep(3.36, 3.1, t)
			ami.battre(clampf(ouvre, -0.1, 1.35))
			_pose_sur = ami.global_transform
			ami.semer(dt, 5.0, c.origin, 0.03)
			return
		var u := t - depart
		var p0 := _pose_sur.origin
		var chemin := [[0.0, p0], [0.45, p0 + Vector3(-0.10, 0.10, -0.12)], [1.0, p0 + Vector3(-0.42, 0.12, -0.75)], [1.7, p0 + Vector3(0.10, 0.42, -2.2)],
			[2.6, p0 + Vector3(0.75, 0.75, -4.6)], [3.6, p0 + Vector3(0.55, 1.45, -8.0)], [4.8, p0 + Vector3(2.6, 2.5, -13.5)], [6.5, p0 + Vector3(6.0, 3.2, -26.0)]]
		var ou_est := func(k: float) -> Vector3:
			return (cle(k, chemin) as Vector3) + Vector3(sin(k * 7.0), 1.3 * sin(k * 9.3 + 0.6), cos(k * 6.1)) * 0.035 * smoothstep(0.1, 0.8, k)
		var p: Vector3 = ou_est.call(u)
		var cap: Vector3 = (ou_est.call(u + 0.04) as Vector3) - p
		var f := smoothstep(0.0, 0.35, u)
		var dos := (_pose_sur.basis.z.lerp(Vector3.UP, f)).normalized()
		ami.voler(p, _pose_sur.basis.y.lerp(cap.normalized() + Vector3.UP * 0.35, f), dos)
		ami.battre(0.45 + 0.85 * sin(u * 21.0 + 0.8))
		ami.scale = Vector3.ONE * (1.0 + 0.10 * maxf(p.distance_to(c.origin) - 1.5, 0.0))        # au loin, il reste une étincelle
		ami.semer(dt, 170.0, c.origin, 0.02 * ami.scale.x)


# --- 2. Le pont de marbre, le tapis rouge, les portes d'or. ------------------------------------------------------------------------

class Pont extends Scene:
	var ami: Papillon

	func _init() -> void:
		ou = "place"

	func installer() -> void:
		habitant(Vector3(1.05, 0, -15.9), false, 1, 0.45, Foule.LIVREE)
		habitant(Vector3(5.55, 0, -15.9), false, 3, -0.45, Foule.LIVREE)
		ami = papillon(0.17, 300, 0.22)
		poussiere(AABB(Vector3(0, 0.3, -24), Vector3(6.6, 3.5, 12)), 260, 0.8)

	func jouer(t: float, dt: float) -> void:
		var z: float = cle(t, [[0.0, -11.6], [6.0, -20.9]], true)
		var oeil := Vector3(Plan.AXE_PALAIS - 0.35 * smoothstep(-15.0, -11.0, z), 1.70, z)
		oeil.y += lieu.sol(Vector2(oeil.x, oeil.z))
		regarder(t, oeil, Vector3(Plan.AXE_PALAIS, cle(t, [[0.0, 3.4], [2.6, 2.7], [6.0, 2.05]]), -26.5), 1.0, 1.95)
		objectif.champ = cle(t, [[0.0, 52.0], [6.0, 46.0]])
		objectif.nette = 6.0
		objectif.ouverture = 0.010
		var u := func(k: float) -> Vector3:
			var devant: float = cle(k, [[0.0, -13.7], [6.0, -23.6]], true)              # deux mètres devant nous, sur fond de tapis rouge
			return Vector3(Plan.AXE_PALAIS + 0.40 * sin(k * 1.9), lieu.sol(Vector2(Plan.AXE_PALAIS, devant)) + 1.52 + 0.13 * sin(k * 2.7) + 0.06 * sin(k * 6.0), devant + 0.15 * sin(k * 1.3))
		var p: Vector3 = u.call(t)
		ami.voler(p, (u.call(t + 0.05) as Vector3) - p + Vector3.UP * 0.02, Vector3.UP)
		ami.battre(0.45 + 0.85 * sin(t * 20.0))
		ami.semer(dt, 130.0, oeil, 0.03)


# --- 3. La nef : la cour s'incline sur notre passage ; au bout, la reine se retourne. -----------------------------------------------

class Cour extends Scene:
	## Ce qui est commun aux plans de la salle du trône : la cour, les LIFE sur l'estrade, la lumière de la grande verrière.
	const ESTRADE := 0.90

	func _init() -> void:
		ou = "chateau"

	func lumiere() -> void:
		eclairer(Color(0.94, 0.70, 0.68), 0.50, [
			[Vector3(0.55, 1.35, -1.0), Color(1.0, 0.62, 0.36), 0.62, true, 3.0],          # la verrière, dans le dos
			[Vector3(-1.15, 1.05, 1.5), Color(1.0, 0.80, 0.66), 0.30, true, 8.0],            # les lustres
			[Vector3(1.6, 0.7, 0.9), Color(0.86, 0.52, 0.92), 0.10, false, 0.0]], 16.0)

	func les_life() -> void:
		membre("yuston", Vector3(-2.35, ESTRADE, -21.7), 0.12)
		membre("seigneur", Vector3(2.15, ESTRADE, -21.7), -0.12)
		membre("miss_tea", Vector3(3.15, ESTRADE, -21.9), -0.18)
		habitant(Vector3(-4.75, 0, -17.2), false, 3, 0.0, Foule.LIVREE)
		habitant(Vector3(4.75, 0, -17.2), false, 1, 0.0, Foule.LIVREE)


class Nef extends Cour:
	var cour: Array[Habitant] = []
	var _salue: Array[bool] = []
	var ami: Papillon

	func installer() -> void:
		lumiere()
		les_life()
		for k in 9:
			for c: float in [-1.0, 1.0]:
				var h := habitant(Vector3(c * (2.12 + 0.10 * sin(k * 2.7 + c)), 0, -0.4 - 1.62 * k - 0.18 * c), (k + int(c > 0.0)) % 2 == 0, 3 + k * 5 + int(c * 7.0), c * (-PI * 0.5 + 0.42))
				cour.append(h)
				_salue.append(false)
		faire_venir_niham(Vector3(0, ESTRADE, -21.05), PI)
		ami = papillon(0.20, 300, 0.25)
		poussiere(AABB(Vector3(-4, 0.4, -20), Vector3(8, 4.0, 24)), 520, 0.9)

	func jouer(t: float, dt: float) -> void:
		var z: float = cle(t, [[0.0, 4.9], [2.0, 2.9], [12.0, -10.4], [15.0, -12.9]], true)
		var oeil := Vector3(0.10 * sin(t * 0.5), 1.70, z)
		var cible: Vector3 = cle(t, [[0.0, Vector3(0, 6.2, -20)], [1.6, Vector3(0, 5.2, -20)], [4.4, Vector3(0.4, 2.7, -20)], [6.4, Vector3(-1.2, 1.9, -14)], [8.6, Vector3(0.9, 1.9, -16)], [10.6, Vector3(0, 2.35, -21)], [15.0, Vector3(0, 2.30, -21)]])
		regarder(t, oeil, cible, smoothstep(15.4, 13.6, t), 1.75)
		objectif.champ = cle(t, [[0.0, 56.0], [5.0, 50.0], [15.0, 30.0]])
		objectif.nette = cle(t, [[0.0, 12.0], [5.0, 6.0], [9.0, 7.0], [11.0, 11.0], [15.0, 8.3]])
		objectif.ouverture = 0.012
		for i in cour.size():                                  # la vague : chacun s'incline un peu avant qu'on arrive
			if not _salue[i] and cour[i].position.z > z - 4.2 - 0.25 * (i % 3):
				_salue[i] = true
				cour[i].geste.jouer("reverence", 3.4)
		niham.rotation.y = PI * (1.0 - smoothstep(10.2, 12.5, t))
		_pose.debout()
		_mains_jointes(t, smoothstep(10.0, 12.5, t))
		niham.geste.mener(_pose)
		animer_visage(t, 0.35, [12.7])
		var u := func(k: float) -> Vector3:
			var haut: float = cle(k, [[0.0, 1.75], [6.5, 1.55], [8.5, 1.75], [10.8, 2.7], [12.0, 2.95], [15.0, 2.85]])
			var devant: float = cle(k, [[0.0, 2.0], [2.0, 0.2], [7.6, -7.6], [10.6, -19.0], [12.0, -20.3], [15.0, -21.2]], true)
			return Vector3(0.48 * sin(k * 1.4), haut + 0.13 * sin(k * 2.2) + 0.06 * sin(k * 6.1), devant)
		var p: Vector3 = u.call(t)
		ami.voler(p, (u.call(t + 0.05) as Vector3) - p + Vector3.UP * 0.02, Vector3.UP)
		ami.battre(0.45 + 0.85 * sin(t * 20.0))
		ami.semer(dt, 120.0, oeil, 0.03)

	## Les mains l'une sur l'autre, devant la taille.
	func _mains_jointes(t: float, regard := 1.0) -> void:
		joindre(t)
		var v := vers_moi() * regard
		_pose.b_tete = Pose.tourne(clampf(v.x, -0.5, 0.5), clampf(v.y * 0.7, -0.3, 0.3))

	func joindre(t: float, force := 1.0) -> void:
		var s := sin(t * 1.5) * 0.006
		_pose.b_buste = Pose.tourne(0.0, -0.02 + s)
		var k := niham.geste.os.epaules / 1.40
		for c in 2:
			var x := 1.0 if c == 0 else -1.0
			_pose.main[c] = Vector3(0.070 * x, (1.085 - 0.020 * c + s) * k, 0.205 + 0.026 * c)
			_pose.main_force[c] = force
			_pose.coude[c] = Vector3(0.85 * x, -0.75, -0.25)
			_pose.doigts[c] = Vector3(-0.92 * x, -0.16, 0.26)
			_pose.paume[c] = Vector3(-0.15 * x, -0.45, -0.85)
			_pose.paume_force[c] = force
			_pose.pli[c] = 0.18


# --- 4. Niham descend, nous accueille, et montre le chemin. -----------------------------------------------------------------------------

class Descente extends Nef:
	func _init() -> void:
		super()
		prises = 24

	func installer() -> void:
		lumiere()
		les_life()
		faire_venir_niham(Vector3(0, ESTRADE, -20.7), 0.0)
		poussiere(AABB(Vector3(-3, 0.4, -20), Vector3(6, 3.4, 6.5)), 260, 0.7)

	func jouer(t: float, _dt: float) -> void:
		var z: float = cle(t, [[0.0, -20.7], [0.6, -20.55], [4.9, -16.35], [5.8, -16.05]])
		var y := ESTRADE * smoothstep(-18.45, -20.35, z)
		y = lerpf(ESTRADE * clampf((-18.6 - z) / 1.8, 0.0, 1.0), y, 0.35)
		niham.position = Vector3(0.06 * sin(z * 2.0), y, z)
		# Elle marche d'un bout à l'autre du plan : elle part et s'arrête pendant que nos paupières battent.
		niham.geste.arreter()
		if niham.anime.current_animation != Personnage.MARCHE:
			niham.anime.play(Personnage.MARCHE)
		niham.anime.speed_scale = 0.62 * lerpf(0.4, 1.0, smoothstep(0.0, 0.9, t) * smoothstep(6.1, 4.8, t))
		var oeil: Vector3 = cle(t, [[0.0, Vector3(0.22, 1.66, -13.4)], [6.0, Vector3(0.30, 1.66, -14.15)]])
		var tete := son_visage()
		var cible: Vector3 = tete + Vector3(0.0, cle(t, [[0.0, -0.34], [6.0, -0.14]]), 0)
		regarder(t, oeil, cible, 0.15 * smoothstep(1.5, 0.0, t))
		objectif.champ = cle(t, [[0.0, 30.0], [6.0, 33.0]])
		objectif.nette = oeil.distance_to(tete)
		objectif.ouverture = 0.020
		animer_visage(t, cle(t, [[1.5, 0.25], [5.0, 0.65]]), [1.4, 3.7, 5.2])


## Niham immobile, face à nous : la base des plans rapprochés.
class Face extends Nef:
	const ICI := Vector3(0, 0, -16.05)
	var _avant := Vector2.ZERO

	func installer() -> void:
		lumiere()
		les_life()
		faire_venir_niham(ICI, 0.0)
		poussiere(AABB(Vector3(-2, 0.7, -19), Vector3(4, 2.0, 5)), 240, 0.55)

	func jouer(t: float, dt: float) -> void:
		_pose.debout()
		tenir(t)
		# Son regard nous suit, sans raideur.
		var v := vers_moi()
		_avant = _avant.lerp(v, 1.0 - exp(-dt * 6.0)) if t > -1.0 else v
		var l := tourner_la_tete(t)
		_pose.b_tete = Pose.tourne(clampf(_avant.x, -0.6, 0.6) + l.x + hasard(t * 0.8, 20.0) * 0.05, clampf(_avant.y * 0.75, -0.3, 0.3) + l.y + hasard(t * 0.8, 21.0) * 0.04, l.z + hasard(t * 0.6, 22.0) * 0.05)
		niham.geste.mener(_pose)
		cadrer(t)

	func tenir(t: float) -> void:
		joindre(t)

	func tourner_la_tete(_t: float) -> Vector3:
		return Vector3.ZERO

	func cadrer(_t: float) -> void:
		pass


class Visage extends Face:
	func _init() -> void:
		super()
		prises = 24

	func tourner_la_tete(t: float) -> Vector3:
		var salut := smoothstep(4.3, 4.9, t) - smoothstep(5.0, 5.9, t)       # « Bienvenue » : elle incline la tête
		return Vector3(0.0, 0.16 * salut, cle(t, [[0.4, 0.0], [1.6, 0.08], [3.4, 0.02], [6.0, -0.06], [9.0, 0.03]]))

	func cadrer(t: float) -> void:
		var tete := son_visage()
		var oeil: Vector3 = cle(t, [[0.0, Vector3(0.36, 1.68, -14.66)], [9.0, Vector3(0.20, 1.67, -14.90)]])
		var cible := Vector3(cle(t, [[0.0, 0.10], [9.0, -0.06]]), tete.y + 0.005, ICI.z)
		regarder(t, oeil, cible, 0.0, 1.0, 0.55)
		objectif.champ = 21.0
		objectif.nette = oeil.distance_to(tete)
		objectif.ouverture = 0.0105
		animer_visage(t, cle(t, [[0.0, 0.45], [1.0, 0.35], [2.6, 0.75], [4.2, 0.55], [7.6, 0.70], [8.6, 1.0]]), [0.35, 3.1, 5.15, 8.1])


class Chemin extends Face:
	const PORTE := Vector3(6.6, 1.75, -26.8)
	var _main_ouverte := Vector3.ZERO

	func _init() -> void:
		super()
		prises = 24

	func installer() -> void:
		super()
		ami = papillon(0.17, 420, 0.22)
		clarte(Vector3(6.35, 1.7, -25.7), 5.2, 0.85)
		clarte(Vector3(6.5, 1.6, -26.6), 2.3, 1.0, Color(1.0, 0.80, 0.55))

	## Le papillon attend sur l'estrade, se pose sur sa main tendue, puis file vers la porte.
	func jouer(t: float, dt: float) -> void:
		super(t, dt)
		var paume := niham.global_transform * (_pose.main[0] + _pose.doigts[0] * 0.09) + Vector3(0, 0.05, 0)
		if t < 7.1:
			_main_ouverte = paume
		var u := func(k: float) -> Vector3:
			var p: Vector3 = cle(k, [[3.6, Vector3(-1.6, 2.6, -18.6)], [5.0, Vector3(0.5, 2.15, -16.9)], [6.2, _main_ouverte + Vector3(0, 0.10, 0)], [7.0, _main_ouverte + Vector3(0.10, 0.14, -0.10)], [8.0, _main_ouverte + Vector3(1.5, 0.35, -2.4)], [9.3, Vector3(4.6, 2.05, -23.0)], [10.8, PORTE + Vector3(0, 0.2, -0.8)]], false)
			return p + Vector3(sin(k * 6.3), sin(k * 8.7 + 0.6), cos(k * 5.1)) * 0.045
		var p: Vector3 = u.call(t)
		ami.voler(p, (u.call(t + 0.05) as Vector3) - p + Vector3.UP * 0.03, Vector3.UP)
		ami.battre(0.45 + 0.85 * sin(t * 20.0))
		ami.semer(dt, 150.0, objectif.place.origin, 0.03)

	func tenir(t: float) -> void:
		joindre(t)
		var k := niham.geste.os.epaules / 1.40
		# « Ici, personne ne marche seul » : ses bras s'ouvrent. Puis le gauche montre la porte du jardin.
		var a := smoothstep(0.5, 1.5, t) * smoothstep(4.3, 3.3, t)
		var b := smoothstep(4.6, 6.0, t)
		for c in 2:
			var x := 1.0 if c == 0 else -1.0
			var ouvert := Vector3(0.43 * x, 1.09 * k, 0.33)
			_pose.main[c] = _pose.main[c].lerp(ouvert, a) + Vector3(0.05 * x, 0.03, 0.03) * sin(PI * a)
			_pose.doigts[c] = _pose.doigts[c].lerp(Vector3(0.62 * x, 0.05, 0.75), a).normalized()
			_pose.paume[c] = _pose.paume[c].lerp(Vector3(-0.15 * x, 0.92, 0.35), a).normalized()
			_pose.coude[c] = _pose.coude[c].lerp(Vector3(0.75 * x, -0.9, -0.3), a)
			_pose.pli[c] = lerpf(0.18, 0.10, a)
		var porte := (niham.global_basis.inverse() * (Vector3(6.6, 1.5, -27.0) - niham.position)).normalized()
		var bras := Vector3(0.17, 1.36 * k, 0.0) + Vector3(porte.x, 0.02, maxf(porte.z, 0.15)).normalized() * 0.50
		_pose.main[0] = _pose.main[0].lerp(bras, b) + Vector3(0.05, 0.05, 0.10) * sin(PI * b)
		_pose.doigts[0] = _pose.doigts[0].lerp(Vector3(porte.x, 0.12, maxf(porte.z, 0.05)), b).normalized()
		_pose.paume[0] = _pose.paume[0].lerp(Vector3(0.1, 0.80, 0.60), b).normalized()
		_pose.coude[0] = _pose.coude[0].lerp(Vector3(0.45, -1.0, -0.2), b)
		_pose.pli[0] = lerpf(_pose.pli[0], 0.08, b)
		niham.rotation.y = 0.62 * smoothstep(4.4, 6.2, t)
		_pose.b_buste = Pose.tourne(0.12 * b, -0.02)

	func tourner_la_tete(t: float) -> Vector3:
		var montre := smoothstep(5.4, 6.4, t)
		return Vector3(0.75 * montre, 0.0, 0.06 * smoothstep(0.6, 2.0, t) * (1.0 - montre))

	func cadrer(t: float) -> void:
		var tete := son_visage()
		var oeil: Vector3 = cle(t, [[0.0, Vector3(0.12, 1.66, -13.95)], [5.6, Vector3(0.0, 1.66, -14.1)], [10.5, Vector3(0.62, 1.68, -15.15)]])
		var face := Vector3(0.0, tete.y - 0.28, ICI.z)
		var f := smoothstep(6.7, 9.0, t)
		var d := (face - oeil).normalized().slerp((PORTE - oeil).normalized(), f)
		regarder(t, oeil, oeil + d, 0.0, 1.0, 0.8)
		objectif.champ = lerpf(37.0, 20.0, smoothstep(6.8, 10.4, t))
		objectif.nette = lerpf(oeil.distance_to(tete), 12.5, smoothstep(6.8, 8.2, t))
		objectif.ouverture = 0.016
		animer_visage(t, cle(t, [[0.0, 0.7], [1.0, 0.5], [3.6, 0.8], [5.0, 0.5]]), [0.2, 2.6, 4.2, 6.1])


class Adieu extends Face:
	func _init() -> void:
		super()
		prises = 24

	func tenir(t: float) -> void:
		joindre(t)
		var k := niham.geste.os.epaules / 1.40
		var a := smoothstep(0.2, 1.3, t)                        # la main sur le cœur
		_pose.main[1] = _pose.main[1].lerp(Vector3(-0.015, 1.265 * k, 0.165), a)
		_pose.doigts[1] = _pose.doigts[1].lerp(Vector3(0.88, 0.40, 0.12), a).normalized()
		_pose.paume[1] = _pose.paume[1].lerp(Vector3(0.05, -0.10, -1.0), a).normalized()
		_pose.coude[1] = _pose.coude[1].lerp(Vector3(-0.9, -0.7, 0.0), a)
		_pose.pli[1] = 0.12

	func tourner_la_tete(t: float) -> Vector3:
		return Vector3(0.0, 0.10 * (smoothstep(0.8, 1.4, t) - smoothstep(1.7, 2.6, t)), 0.07)

	func cadrer(t: float) -> void:
		var tete := son_visage()
		var oeil: Vector3 = cle(t, [[0.0, Vector3(-0.30, 1.66, -14.55)], [4.0, Vector3(-0.36, 1.66, -14.45)]])
		regarder(t, oeil, Vector3(0.03, tete.y - 0.09, ICI.z), 0.0, 1.0, 0.55)
		objectif.champ = 27.0
		objectif.nette = oeil.distance_to(tete)
		objectif.ouverture = 0.0105
		animer_visage(t, cle(t, [[0.0, 0.5], [2.4, 0.7], [3.4, 1.0]]), [0.25, 3.3])


# --- 5. Le jardin d'hiver : la tenue, les pièces, la lettre. -------------------------------------------------------------------------------

class Jardin extends Scene:
	var ailes: Array[Node3D] = []
	var table: Node3D
	var lettre: Node3D
	var volants: Array[Papillon] = []
	## La lettre, posée sur le coussin.
	var posee := TABLE * Transform3D(Basis(Vector3.RIGHT, -1.36) * Basis(Vector3.BACK, 0.10), Vector3(0.075, O.HAUT + 0.030, -0.018))

	func _init() -> void:
		ou = "chateau"

	func installer() -> void:
		eclairer(Color(0.78, 0.54, 0.70), 0.52, [
			[Vector3(-1.5, 1.35, -1.75), Color(1.0, 0.62, 0.36), 0.85, true, 2.2],         # le couchant, à travers la verrière
			[Vector3(1.4, 1.6, 2.4), Color(1.0, 0.74, 0.66), 0.42, true, 10.0]], 7.0)
		var tenue := O.tenue(ailes)
		tenue.position = TENUE
		add_child(tenue)
		table = O.gueridon()
		table.transform = TABLE
		add_child(table)
		for q: Array in [[Vector3(-0.125, O.HAUT + 0.0065, 0.060), Vector3(0.05, 0.42, 0.02)], [Vector3(-0.072, O.HAUT + 0.0060, 0.098), Vector3(0.03, -0.55, -0.03)], [Vector3(-0.102, O.HAUT + 0.0115, 0.076), Vector3(0.13, 0.10, 0.16)]]:
			var c := O.piece()
			c.position = q[0]
			c.rotation = q[1]
			table.add_child(c)
		lettre = O.lettre()
		lettre.transform = posee
		add_child(lettre)
		var rubans: Array[Array] = []                          # le couchant traverse la verrière
		for q: Array in [[Vector3(-3.6, 7.6, -45.4), Vector3(-0.6, 0.0, -40.2), 0.75, 0.9], [Vector3(-2.2, 8.2, -45.4), Vector3(0.7, 0.0, -39.8), 0.55, 1.0], [Vector3(-0.8, 8.4, -45.4), Vector3(1.9, 0.0, -39.2), 0.85, 0.7], [Vector3(-5.6, 6.8, -45.4), Vector3(-2.4, 0.0, -39.0), 0.95, 0.6], [Vector3(1.4, 8.2, -45.4), Vector3(4.0, 0.0, -38.6), 0.8, 0.55]]:
			var pts := PackedVector3Array()
			for i in 6:
				pts.append((q[0] as Vector3).lerp(q[1], i / 5.0))
			rubans.append([pts, q[2], q[3], Color(1.0, 0.60, 0.36)])
		lieu._faire_rubans(rubans, lieu._shader("faisceau", {"bruit": lieu._bruit, "force": 0.38}), AABB(Vector3(-12, 0, -47), Vector3(24, 10, 20)))
		for i in 7:
			volants.append(papillon(0.10 + 0.02 * (i % 3), 40))
		poussiere(AABB(Vector3(-5, 0.4, -44), Vector3(11, 3.6, 16)), 420, 0.75)

	func vivre(t: float, dt: float) -> void:
		var lieux := [Vector3(0.0, 2.6, -36.6), Vector3(-2.2, 1.9, -39.0), Vector3(2.3, 2.3, -41.9), Vector3(-1.5, 2.9, -41.8), Vector3(3.6, 1.7, -34.8), Vector3(1.7, 1.75, -42.4), Vector3(-0.6, 2.7, -42.3)]
		for i in volants.size():
			flaner(volants[i], t, lieux[i], Vector3(0.75, 0.32, 0.7) if i != 5 else Vector3(0.3, 0.2, 0.25), i * 2.1, 0.85)
			volants[i].semer(dt, 9.0, objectif.place.origin, 0.03)
		for a in ailes:                                       # les ailes de vitrail respirent
			var f := 0.30 + 0.13 * sin(t * 1.5 + (0.5 if a.get_meta("bas") else 0.0)) + 0.03 * sin(t * 4.1)
			a.rotation.y = float(a.get_meta("cote")) * f


class Serre extends Jardin:
	func jouer(t: float, dt: float) -> void:
		vivre(t, dt)
		var oeil: Vector3 = cle(t, [[0.0, Vector3(6.6, 1.70, -24.6)], [2.4, Vector3(6.5, 1.70, -28.0)], [8.0, Vector3(4.0, 1.70, -34.9)]], true)
		var cible: Vector3 = cle(t, [[0.0, Vector3(5.6, 1.9, -36)], [2.6, Vector3(1.0, 3.3, -39)], [5.0, Vector3(-0.2, 2.2, -39)], [8.0, Vector3(0.1, 1.7, -41.8)]])
		regarder(t, oeil, cible, 1.0, 1.8)
		objectif.champ = cle(t, [[0.0, 48.0], [4.0, 54.0], [8.0, 38.0]])
		objectif.nette = 7.0
		objectif.ouverture = 0.010


class LaTenue extends Jardin:
	func _init() -> void:
		super()
		prises = 24

	func jouer(t: float, dt: float) -> void:
		vivre(t, dt)
		var oeil: Vector3 = cle(t, [[0.0, Vector3(1.9, 1.62, -38.2)], [7.0, Vector3(0.75, 1.68, -38.9)]])
		var cible: Vector3 = cle(t, [[0.0, Vector3(0.15, 0.55, -41.6)], [1.0, Vector3(0.12, 0.70, -41.6)], [4.4, Vector3(0.05, 1.62, -41.6)], [7.0, Vector3(0.02, 1.62, -41.6)]])
		regarder(t, oeil, cible, 0.35 * smoothstep(5.5, 4.0, t), 1.4)
		objectif.champ = cle(t, [[0.0, 27.0], [4.4, 42.0], [7.0, 40.0]])
		objectif.nette = oeil.distance_to(TENUE + Vector3(0, 1.4, 0.15))
		objectif.ouverture = 0.016


class Cadeaux extends Jardin:
	func _init() -> void:
		super()
		prises = 28

	func jouer(t: float, dt: float) -> void:
		vivre(t, dt)
		var oeil: Vector3 = TABLE * (cle(t, [[0.0, Vector3(-0.17, 1.24, 0.47)], [5.0, Vector3(-0.02, 1.30, 0.50)]]) as Vector3)
		var cible: Vector3 = TABLE * (cle(t, [[0.0, Vector3(-0.105, 0.965, 0.070)], [1.8, Vector3(-0.09, 0.965, 0.065)], [3.7, Vector3(0.055, 0.975, 0.0)], [5.0, Vector3(0.060, 0.978, -0.005)]]) as Vector3)
		regarder(t, oeil, cible, 0.0, 1.0, 0.35)
		objectif.champ = cle(t, [[0.0, 22.0], [1.8, 24.0], [4.0, 32.0]])
		var pieces := oeil.distance_to(TABLE * Vector3(-0.10, 0.965, 0.076))
		objectif.nette = lerpf(pieces, oeil.distance_to(posee.origin), smoothstep(2.0, 3.4, t))
		objectif.ouverture = 0.0075
		objectif.pres = 0.03


## La main entre dans le champ, prend la lettre et la porte devant nos yeux. La dernière image se fige.
class LaLettre extends Jardin:
	const PRISE := Vector3(0.060, -0.082, 0.0)                # là où elle pince, sur la feuille
	var bras: Skeleton3D

	func _init() -> void:
		super()
		prises = 24

	func installer() -> void:
		super()
		bras = Acteurs.bras()
		add_child(bras)

	func jouer(t: float, dt: float) -> void:
		vivre(t, dt)
		var oeil: Vector3 = TABLE * (cle(t, [[0.0, Vector3(0.00, 1.56, 0.62)], [2.6, Vector3(0.01, 1.57, 0.60)], [5.2, Vector3(-0.02, 1.63, 0.74)], [10.0, Vector3(-0.02, 1.64, 0.74)]]) as Vector3)
		var bas: Vector3 = TABLE * Vector3(0.05, 0.97, 0.03)
		var loin := Vector3(0.28, 1.50, -41.7)
		var f := smoothstep(2.9, 5.0, t)
		var d := (bas - oeil).normalized().slerp((loin - oeil).normalized(), f)
		regarder(t, oeil, oeil + d, 0.0, 1.0, 0.35)
		objectif.champ = lerpf(38.0, 42.0, f)
		objectif.pres = 0.05
		# La feuille : sur le coussin, puis devant nous.
		var c := objectif.place
		var lue := c * Transform3D(Basis.from_euler(Vector3(-0.10 + hasard(t, 30.0) * 0.03, 0.10 + hasard(t, 31.0) * 0.04, 0.045)), Vector3(0.0, 0.012 + 0.0025 * sin(t * 1.6), -0.40))
		var g := smoothstep(2.75, 4.9, t)
		var m := posee.interpolate_with(lue, g)
		m.origin += c.basis * Vector3(0.05, -0.05, 0.02) * sin(PI * g)
		if t >= 2.55:
			lettre.global_transform = m
		else:
			m = posee
		var papier: ShaderMaterial = (lettre.get_child(0) as MeshInstance3D).material_override
		papier.set_shader_parameter("teinte", Color(0.80, 0.78, 0.76).lerp(Color(1.12, 1.12, 1.14), g))
		papier.set_shader_parameter("lueur", 0.10 * g)
		# La main, dans le repère de la feuille : elle arrive ouverte par la droite, puis se referme.
		var vient: float = cle(t, [[0.35, 1.0], [2.1, 0.0]])
		var serre := smoothstep(1.85, 2.55, t)
		Acteurs.tenir(bras, serre)
		var sur_table := Basis(Vector3.BACK, -0.30 * (1.0 - g))
		var b := m.basis.orthonormalized() * sur_table * Acteurs.sens_du_bras(Vector3(-0.74, 0.67, 0.0), Vector3(0.0, 0.0, 1.0))
		var cote := m.basis.orthonormalized() * (Vector3(0.30, -0.24, 0.10) * vient + Vector3(0.012, -0.004, -0.004) * (1.0 - serre))
		bras.global_transform = Transform3D(b, m * PRISE + cote - b * Acteurs.FEUILLE)
		objectif.nette = lerpf(oeil.distance_to(posee.origin), 0.40, smoothstep(2.8, 4.4, t))
		objectif.ouverture = lerpf(0.010, 0.0065, f)
