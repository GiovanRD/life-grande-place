class_name Geste
extends SkeletonModifier3D
## Émotions, danses et postures, calculées par-dessus l'animation : on donne la direction des bras et l'inclinaison du
## corps au fil du temps. Marche avec les deux familles de squelettes (membres de LIFE et habitants).
## Repère : celui du personnage, qui regarde vers +Z ; sa gauche est vers +X.

const OS_MEMBRE := {"bassin": "mixamorig_Hips", "dos": "mixamorig_Spine1", "tete": "mixamorig_Head",
	"bras_g": "mixamorig_LeftArm", "coude_g": "mixamorig_LeftForeArm", "main_g": "mixamorig_LeftHand",
	"bras_d": "mixamorig_RightArm", "coude_d": "mixamorig_RightForeArm", "main_d": "mixamorig_RightHand",
	"cuisse_g": "mixamorig_LeftUpLeg", "genou_g": "mixamorig_LeftLeg", "pied_g": "mixamorig_LeftFoot",
	"cuisse_d": "mixamorig_RightUpLeg", "genou_d": "mixamorig_RightLeg", "pied_d": "mixamorig_RightFoot"}
const OS_HABITANT := {"bassin": "Body", "dos": "Torso", "tete": "Head",
	"bras_g": "UpperArm.L", "coude_g": "LowerArm.L", "main_g": "Wrist.L", "bras_d": "UpperArm.R", "coude_d": "LowerArm.R", "main_d": "Wrist.R",
	"cuisse_g": "UpperLeg.L", "genou_g": "LowerLeg.L", "pied_g": "Foot.L", "cuisse_d": "UpperLeg.R", "genou_d": "LowerLeg.R", "pied_d": "Foot.R"}

## Émotions proposées au joueur : nom affiché, durée en secondes.
const EMOTIONS := {"saluer": ["Saluer", 3.0], "applaudir": ["Applaudir", 3.2], "hourra": ["Hourra", 3.0], "reverence": ["Révérence", 3.0], "coeur": ["Cœur", 3.2], "reflechir": ["Réfléchir", 4.0]}
## Danses : elles durent jusqu'au prochain pas.
const DANSES := {"valse": ["Valse", 0.0], "papillon": ["Papillon", 0.0], "balancier": ["Balancier", 0.0], "disco": ["Disco", 0.0], "toupie": ["Toupie", 0.0], "vague": ["Vague", 0.0]}

var geste := ""
var temps := 0.0
var _os := {}
var _force := 0.0
var _fin := 0.0
var _dernier := ""
var _repere := Basis.IDENTITY      # du personnage vers le squelette
var _unite := 1.0                  # un mètre, compté dans le squelette


static func installer(s: Skeleton3D) -> Geste:
	var g := Geste.new()
	g.name = "Geste"
	var noms: Dictionary = OS_MEMBRE if s.find_bone("mixamorig_Hips") >= 0 else OS_HABITANT
	for n: String in noms:
		g._os[n] = s.find_bone(noms[n])
	# Le squelette des habitants est couché et cent fois plus petit : on garde le passage d'un repère à l'autre.
	var t := s.transform
	var n := s.get_parent()
	while n is Node3D and not (n is Personnage or n is Habitant):
		t = (n as Node3D).transform * t
		n = n.get_parent()
	g._unite = 1.0 / t.basis.get_scale().x
	g._repere = t.basis.orthonormalized().inverse()
	g.active = false
	s.add_child(g)
	return g


## Commence un geste ; `duree` 0 : jusqu'à arreter().
func jouer(nom: String, duree := 0.0) -> void:
	active = true
	geste = nom
	_dernier = nom
	temps = 0.0
	_fin = duree


func arreter() -> void:
	geste = ""


func _process_modification_with_delta(delta: float) -> void:
	temps += delta
	if geste != "" and _fin > 0.0 and temps > _fin:
		geste = ""
	_force = move_toward(_force, 1.0 if geste != "" else 0.0, delta * 4.0)
	if _force <= 0.0 or _dernier == "":
		set_deferred("active", geste != "")
		return
	call("_" + _dernier, get_skeleton(), smoothstep(0.0, 1.0, _force), temps)


# --- Outils ---------------------------------------------------------------------------------------------------------

## Tourne un os autour d'un axe du personnage.
func _tourner(s: Skeleton3D, os: String, axe: Vector3, angle: float) -> void:
	var i: int = _os[os]
	var p := s.get_bone_global_pose(i)
	s.set_bone_global_pose(i, Transform3D(Basis(_repere * axe, angle) * p.basis, p.origin))


## Fait pointer un os (vers l'articulation suivante) dans une direction.
func _viser(s: Skeleton3D, os: String, suivant: String, direction: Vector3, f: float) -> void:
	var i: int = _os[os]
	var p := s.get_bone_global_pose(i)
	# Les pieds des habitants ne suivent pas leurs jambes : on se fie à l'axe de l'os.
	var d := p.basis.y if _unite > 2.0 else s.get_bone_global_pose(_os[suivant]).origin - p.origin
	if d.length_squared() < 0.0000000001:
		return
	var q := Quaternion.IDENTITY.slerp(Quaternion(d.normalized(), (_repere * direction).normalized()), f)
	s.set_bone_global_pose(i, Transform3D(Basis(q) * p.basis, p.origin))


## Bras complet, donné pour la gauche (+X) ; `cote` -1 le recopie à droite.
func _bras(s: Skeleton3D, cote: float, haut: Vector3, avant: Vector3, f: float) -> void:
	var c := "_g" if cote > 0.0 else "_d"
	_viser(s, "bras" + c, "coude" + c, Vector3(haut.x * cote, haut.y, haut.z), f)
	_viser(s, "coude" + c, "main" + c, Vector3(avant.x * cote, avant.y, avant.z), f)


func _deplacer(s: Skeleton3D, d: Vector3) -> void:
	var i: int = _os["bassin"]
	var p := s.get_bone_global_pose(i)
	s.set_bone_global_pose(i, Transform3D(p.basis, p.origin + _repere * d * _unite))


# --- Émotions ---------------------------------------------------------------------------------------------------------

func _saluer(s: Skeleton3D, f: float, t: float) -> void:
	_bras(s, -1.0, Vector3(0.75, 0.45, 0.25), Vector3(0.1 + 0.42 * sin(t * 9.0), 1.0, 0.15), f)
	_tourner(s, "tete", Vector3.BACK, 0.10 * f)


func _applaudir(s: Skeleton3D, f: float, t: float) -> void:
	var o := 0.16 + 0.26 * absf(sin(t * 8.0))
	for c: float in [-1.0, 1.0]:
		_bras(s, c, Vector3(0.28, -0.75, 0.55), Vector3(-0.42 + o, 0.42, 0.85), f)


func _hourra(s: Skeleton3D, f: float, t: float) -> void:
	_deplacer(s, Vector3(0, 0.12 * absf(sin(t * 6.0)) * f, 0))
	for c: float in [-1.0, 1.0]:
		_bras(s, c, Vector3(0.55, 0.85, 0.1), Vector3(0.25 + 0.2 * sin(t * 12.0), 1.0, 0.0), f)
	_tourner(s, "tete", Vector3.RIGHT, -0.18 * f)


func _reverence(s: Skeleton3D, f: float, t: float) -> void:
	var b := sin(clampf(t / 2.8, 0.0, 1.0) * PI) * f
	_tourner(s, "dos", Vector3.RIGHT, 0.75 * b)
	_tourner(s, "tete", Vector3.RIGHT, 0.25 * b)
	_bras(s, -1.0, Vector3(0.15, -0.7, 0.6), Vector3(-0.85, 0.1, 0.45), f)
	_bras(s, 1.0, Vector3(0.7, -0.6, -0.4), Vector3(0.8, -0.3, -0.5), f)


func _coeur(s: Skeleton3D, f: float, t: float) -> void:
	for c: float in [-1.0, 1.0]:
		_bras(s, c, Vector3(0.75, 0.62, 0.18), Vector3(-0.82, 0.62, 0.05), f)
	_tourner(s, "dos", Vector3.BACK, 0.10 * sin(t * 3.0) * f)


func _reflechir(s: Skeleton3D, f: float, t: float) -> void:
	_bras(s, -1.0, Vector3(0.12, -0.8, 0.55), Vector3(-0.35, 0.85, 0.4), f)
	_bras(s, 1.0, Vector3(0.15, -0.9, 0.4), Vector3(-0.95, 0.05, 0.4), f)
	_tourner(s, "tete", Vector3.BACK, 0.14 * sin(t * 1.2) * f)


# --- Danses -------------------------------------------------------------------------------------------------------------

func _valse(s: Skeleton3D, f: float, t: float) -> void:
	_deplacer(s, Vector3(0, 0.025 * sin(t * 4.2) * f, 0))
	_bras(s, 1.0, Vector3(0.95, 0.12, 0.35), Vector3(0.75, 0.45, 0.45), f)
	_bras(s, -1.0, Vector3(0.5, -0.35, 0.75), Vector3(-0.55, 0.15, 0.85), f)
	_tourner(s, "dos", Vector3.BACK, 0.10 * sin(t * 2.1) * f)
	_tourner(s, "tete", Vector3.BACK, -0.10 * sin(t * 2.1) * f)


func _papillon(s: Skeleton3D, f: float, t: float) -> void:
	var b := sin(t * 3.4)
	_deplacer(s, Vector3(0, 0.03 * b * f, 0))
	for c: float in [-1.0, 1.0]:
		_bras(s, c, Vector3(1.0, 0.35 + 0.65 * b, 0.0), Vector3(1.0, 0.25 + 0.9 * sin(t * 3.4 - 0.7), 0.1), f)
	_tourner(s, "dos", Vector3.RIGHT, 0.08 * b * f)


func _balancier(s: Skeleton3D, f: float, t: float) -> void:
	var b := sin(t * 4.4)
	_deplacer(s, Vector3(0.06 * b, 0.02 * cos(t * 8.8), 0) * f)
	_tourner(s, "dos", Vector3.BACK, 0.16 * b * f)
	_tourner(s, "dos", Vector3.UP, 0.20 * b * f)
	_bras(s, 1.0, Vector3(0.45, -0.7, 0.35 + 0.4 * b), Vector3(-0.15, 0.55, 0.8), f)
	_bras(s, -1.0, Vector3(0.45, -0.7, 0.35 - 0.4 * b), Vector3(-0.15, 0.55, 0.8), f)


func _disco(s: Skeleton3D, f: float, t: float) -> void:
	var b := 0.5 + 0.5 * sin(t * 5.2)
	_deplacer(s, Vector3(0.05 * sin(t * 5.2), 0, 0) * f)
	_tourner(s, "dos", Vector3.UP, (0.3 - 0.6 * b) * f)
	_bras(s, -1.0, Vector3(0.65, lerpf(-0.8, 0.9, b), 0.25), Vector3(0.7, lerpf(-0.7, 1.0, b), 0.2), f)
	_bras(s, 1.0, Vector3(0.75, -0.6, 0.0), Vector3(-0.75, -0.5, 0.35), f)
	_tourner(s, "tete", Vector3.UP, (-0.3 + 0.6 * b) * f)


func _toupie(s: Skeleton3D, f: float, t: float) -> void:
	for c: float in [-1.0, 1.0]:
		_bras(s, c, Vector3(0.65, 0.78, 0.15), Vector3(-0.35, 1.0, 0.1), f)
	_tourner(s, "dos", Vector3.BACK, 0.05 * sin(t * 6.0) * f)


func _vague(s: Skeleton3D, f: float, t: float) -> void:
	_tourner(s, "dos", Vector3.BACK, 0.12 * sin(t * 3.0) * f)
	_bras(s, 1.0, Vector3(1.0, 0.45 * sin(t * 3.0), 0.1), Vector3(1.0, 0.65 * sin(t * 3.0 - 0.8), 0.1), f)
	_bras(s, -1.0, Vector3(1.0, 0.45 * sin(t * 3.0 + PI), 0.1), Vector3(1.0, 0.65 * sin(t * 3.0 + PI + 0.8), 0.1), f)


# --- Postures --------------------------------------------------------------------------------------------------------------

## Assis sur un banc : le bassin descend, les cuisses à l'horizontale.
func _assis(s: Skeleton3D, f: float, t: float) -> void:
	_deplacer(s, Vector3(0, -0.40 * f, -0.02 * f))
	for c: float in [-1.0, 1.0]:
		var n := "_g" if c > 0.0 else "_d"
		_viser(s, "cuisse" + n, "genou" + n, Vector3(0.05 * c, -0.06, 1.0), f)
		var tibia := Vector3(0.02 * c, -1.0, 0.06).normalized()
		_viser(s, "genou" + n, "pied" + n, tibia, f)
		var pied: int = _os["pied" + n]
		var repos := s.get_bone_global_rest(pied)
		var cheville := s.get_bone_global_pose(_os["genou" + n]).origin + _repere * tibia * (s.get_bone_global_rest(_os["genou" + n]).origin.distance_to(repos.origin) * 0.97)
		s.set_bone_global_pose(pied, s.get_bone_global_pose(pied).interpolate_with(Transform3D(repos.basis, cheville), f))
		_bras(s, c, Vector3(0.22, -0.9, 0.3), Vector3(-0.25, -0.35, 0.9), f)
	_tourner(s, "tete", Vector3.UP, 0.35 * sin(t * 0.45 + hash(get_instance_id()) % 7) * f)


## Bras offerts pour danser à deux ou marcher bras dessus, bras dessous.
func _couple(s: Skeleton3D, f: float, _t: float) -> void:
	_bras(s, 1.0, Vector3(0.75, -0.25, 0.6), Vector3(0.35, 0.4, 0.8), f)
	_bras(s, -1.0, Vector3(0.6, -0.45, 0.65), Vector3(-0.3, 0.2, 0.9), f)
