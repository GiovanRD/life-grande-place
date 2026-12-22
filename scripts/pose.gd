class_name Pose
extends RefCounted
## Une attitude du corps, indépendante du squelette : où est le bassin, comment sont tournés le buste et la tête, où se
## posent les pieds, où vont les mains. Ossature la traduit pour un squelette précis.
##
## Repère : le sol est à y = 0, le personnage regarde vers +Z, sa gauche est vers +X. Mètres et radians.
## Les tableaux à deux cases vont de gauche (0) à droite (1). Les directions des bras sont données dans le repère du
## buste et comme pour le bras gauche : le droit est leur miroir.

const GAUCHE := 0
const DROITE := 1

var bassin := Vector3.ZERO                    # x, z : place ; y : écart à la hauteur debout
var b_bassin := Basis.IDENTITY
var b_buste := Basis.IDENTITY
var b_tete := Basis.IDENTITY
var pied: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]          # point du sol sous la cheville, pied à plat
var pied_lacet: Array[float] = [0.0, 0.0]
var pied_leve: Array[float] = [0.0, 0.0]                          # talon décollé (+) ou pointe relevée (-)
var genou: Array[float] = [0.12, 0.12]                            # genoux ouverts vers l'extérieur
var haut: Array[Vector3] = [Vector3.DOWN, Vector3.DOWN]           # du bras vers le coude
var avant: Array[Vector3] = [Vector3.DOWN, Vector3.DOWN]          # du coude vers la main
var main: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]           # but du poignet, dans le repère de la pose…
var main_force: Array[float] = [0.0, 0.0]                         # … et combien il l'emporte sur les directions
var coude: Array[Vector3] = [Vector3.DOWN, Vector3.DOWN]          # de quel côté pointe le coude, quand la main a un but
var paume: Array[Vector3] = [Vector3.DOWN, Vector3.DOWN]          # vers où regarde la paume…
var doigts: Array[Vector3] = [Vector3.BACK, Vector3.BACK]         # … et vers où vont les doigts
var paume_force: Array[float] = [0.0, 0.0]
var pli: Array[float] = [-1.0, -1.0]                              # doigts pliés, de 0 à 1 (négatif : comme dans l'animation)


## Debout, détendu : le point de départ de toutes les attitudes.
func debout(ecart := 0.10) -> Pose:
	bassin = Vector3(0, -0.012, 0)
	b_bassin = Basis.IDENTITY
	b_buste = Basis.IDENTITY
	b_tete = Basis.IDENTITY
	for c in 2:
		var s := 1.0 if c == 0 else -1.0
		pied[c] = Vector3(ecart * s, 0, 0)
		pied_lacet[c] = 0.14 * s
		pied_leve[c] = 0.0
		genou[c] = 0.12
		haut[c] = Vector3(0.20, -1.0, -0.06)
		avant[c] = Vector3(0.05, -1.0, 0.26)
		main[c] = Vector3.ZERO
		main_force[c] = 0.0
		coude[c] = Vector3(0.6 * s, -0.8, -0.4)
		paume_force[c] = 0.0
		pli[c] = -1.0
	return self


func copier(p: Pose) -> Pose:
	bassin = p.bassin
	b_bassin = p.b_bassin
	b_buste = p.b_buste
	b_tete = p.b_tete
	for c in 2:
		pied[c] = p.pied[c]
		pied_lacet[c] = p.pied_lacet[c]
		pied_leve[c] = p.pied_leve[c]
		genou[c] = p.genou[c]
		haut[c] = p.haut[c]
		avant[c] = p.avant[c]
		main[c] = p.main[c]
		main_force[c] = p.main_force[c]
		coude[c] = p.coude[c]
		paume[c] = p.paume[c]
		doigts[c] = p.doigts[c]
		paume_force[c] = p.paume_force[c]
		pli[c] = p.pli[c]
	return self


## Va vers l'attitude `q`. Les pieds font un petit pas au lieu de glisser : l'un, puis l'autre.
func melanger(q: Pose, f: float, pas := true) -> Pose:
	var d := smoothstep(0.0, 1.0, f)
	bassin = bassin.lerp(q.bassin, d)
	b_bassin = b_bassin.slerp(q.b_bassin, d)
	b_buste = b_buste.slerp(q.b_buste, d)
	b_tete = b_tete.slerp(q.b_tete, d)
	for c in 2:
		var p := d
		if pas:
			var u := clampf(f * 1.8 - 0.8 * c, 0.0, 1.0)
			p = smoothstep(0.0, 1.0, u)
			var loin := clampf((pied[c] - q.pied[c]).length() * 6.0, 0.0, 1.0)
			pied[c] = pied[c].lerp(q.pied[c], p) + Vector3(0, 0.055 * sin(PI * u) * loin, 0)
			pied_leve[c] = lerpf(pied_leve[c], q.pied_leve[c], p) + 0.35 * sin(PI * u) * loin * (1.0 - u)
		else:
			pied[c] = pied[c].lerp(q.pied[c], p)
			pied_leve[c] = lerpf(pied_leve[c], q.pied_leve[c], p)
		pied_lacet[c] = lerp_angle(pied_lacet[c], q.pied_lacet[c], p)
		genou[c] = lerpf(genou[c], q.genou[c], d)
		haut[c] = _vers(haut[c], q.haut[c], d)
		avant[c] = _vers(avant[c], q.avant[c], d)
		if main_force[c] < 0.001:
			main[c] = q.main[c]
			coude[c] = q.coude[c]
		elif q.main_force[c] > 0.001:
			main[c] = main[c].lerp(q.main[c], d)
			coude[c] = coude[c].lerp(q.coude[c], d)
		if paume_force[c] < 0.001:
			paume[c] = q.paume[c]
			doigts[c] = q.doigts[c]
		elif q.paume_force[c] > 0.001:
			paume[c] = _vers(paume[c], q.paume[c], d)
			doigts[c] = _vers(doigts[c], q.doigts[c], d)
		main_force[c] = lerpf(main_force[c], q.main_force[c], d)
		paume_force[c] = lerpf(paume_force[c], q.paume_force[c], d)
		pli[c] = q.pli[c] if pli[c] < 0.0 or q.pli[c] < 0.0 else lerpf(pli[c], q.pli[c], d)
	return self


static func _vers(a: Vector3, b: Vector3, f: float) -> Vector3:
	var m := a.normalized().lerp(b.normalized(), f)
	return m if m.length_squared() > 0.0001 else b


## La même attitude, vue depuis un autre repère (posé au sol et tourné autour de la verticale).
func deplacer(t: Transform3D) -> Pose:
	var tour := atan2(t.basis.z.x, t.basis.z.z)
	var y := bassin.y
	bassin = t * Vector3(bassin.x, 0, bassin.z)
	bassin.y += y
	b_bassin = t.basis * b_bassin
	b_buste = t.basis * b_buste
	b_tete = t.basis * b_tete
	for c in 2:
		pied[c] = t * pied[c]
		pied_lacet[c] += tour
		main[c] = t * main[c]
		coude[c] = t.basis * coude[c]
		paume[c] = t.basis * paume[c]
		doigts[c] = t.basis * doigts[c]
	return self


## Angles en radians : lacet (vers sa gauche), penché en avant, penché vers sa gauche.
static func tourne(lacet: float, avant_ := 0.0, cote := 0.0) -> Basis:
	return Basis(Vector3.UP, lacet) * Basis(Vector3.RIGHT, avant_) * Basis(Vector3.BACK, -cote)
