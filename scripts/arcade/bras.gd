class_name Bras
extends Node
## Les gestes de qui joue à l'arcade : les mains sur les manettes, le bras qui s'arme et lance, qui fait rouler une boule, qui frappe au
## maillet. Sert au joueur, à ses amis et aux habitants. `qui` est le corps qui joue (il regarde vers +Z).

const G := Pose.GAUCHE
const D := Pose.DROITE
const JET := 0.42                          # secondes que dure un lancer

var qui: Node3D
var geste: Geste
var style := "manettes"                    # manettes, lancer, rouler, flechette, maillet, glace
var arme := 0.0                            # 0 à 1 : le bras recule
var cible := Vector3.INF                   # où aller frapper ou pousser (monde)

var _t := 0.0
var _jet := 9.0
var _coup := 9.0
var _pose := Pose.new()
var _main := Vector3(-0.12, 1.05, 0.34)
var _autre := Vector3(0.12, 1.05, 0.34)
var _buste := Vector2.ZERO
var _bas := 0.0
var _doigts := Vector3(0, 0.3, 0.95)


static func creer(corps: Node3D, sa_geste: Geste, comment: String) -> Bras:
	var b := Bras.new()
	b.qui = corps
	b.geste = sa_geste
	b.style = comment
	b._t = randf() * 9.0
	return b


static func style_de(jeu: String) -> String:
	match JeuxArcade.genre(jeu):
		JeuxArcade.Genre.LANCER:
			return {"rampe": "rouler", "quilles": "rouler", "flechettes": "flechette"}.get(jeu, "lancer")
		JeuxArcade.Genre.TAPER: return "maillet"
		JeuxArcade.Genre.HOCKEY: return "glace"
	return "danse" if jeu == "danse" else "manettes"


func jeter() -> void:
	_jet = 0.0
	arme = 0.0


func frapper(ou: Vector3) -> void:
	cible = ou
	_coup = 0.0


## La paume droite, dans le monde.
func main() -> Vector3:
	return qui.global_transform * (_main * geste.os.epaules / 1.40)


## Il a de nouveau quelque chose en main.
func recharge() -> bool:
	return _jet > JET


func ranger() -> void:
	if is_instance_valid(geste) and geste.mene():
		geste.arreter()
	queue_free()


func _process(delta: float) -> void:
	if not is_instance_valid(qui) or not is_instance_valid(geste):
		return
	_t += delta
	_jet += delta
	_coup += delta
	var souffle := sin(_t * 1.6)
	var main_ := Vector3(-0.15, 0.99, 0.40)
	var autre := Vector3(0.15, 0.99, 0.40)
	var buste := Vector2(0.0, 0.07 + 0.01 * souffle)
	var doigts := Vector3(0, -0.10, 0.99)
	var bas := 0.015
	var vite := 9.0
	match style:
		"manettes":                                                 # une main sur le manche, l'autre sur les boutons
			autre += Vector3(0.020 * sin(_t * 5.3), 0, 0.016 * sin(_t * 3.7))
			main_.y += 0.012 * maxf(sin(_t * 9.0), 0.0)
		"danse":
			var b := sin(_t * TAU / (DanseNeons.TEMPS * 2.0))
			main_ = Vector3(-0.30, 1.12 + 0.08 * b, 0.22)
			autre = Vector3(0.30, 1.12 - 0.08 * b, 0.22)
			buste = Vector2(0.16 * b, 0.03)
			doigts = Vector3(0, 0.7, 0.7)
			bas = 0.03 + 0.03 * absf(b)
			vite = 14.0
		"lancer":
			main_ = Vector3(-0.09, 1.16 + 0.006 * souffle, 0.33)
			autre = Vector3(0.05, 1.14, 0.33)
			doigts = Vector3(0, 0.75, 0.6)
			if _jet < JET:
				main_ = Vector3(-0.10, 1.62, 0.46)
				autre = Vector3(0.22, 1.10, 0.26)
				buste = Vector2(0.16, 0.16)
				vite = 26.0
			elif arme > 0.0:
				main_ = Vector3(-0.20, 1.30, 0.20).lerp(Vector3(-0.25, 1.56, 0.02), arme)
				autre = Vector3(0.16, 1.30, 0.34)
				buste = Vector2(-0.18 * arme, -0.10 * arme)
				bas = 0.02 + 0.05 * arme
		"flechette":
			main_ = Vector3(-0.15, 1.47 + 0.004 * souffle, 0.26)
			autre = Vector3(0.24, 0.92, 0.10)
			doigts = Vector3(0, 0.55, 0.8)
			buste = Vector2(-0.24, 0.04)
			if _jet < JET:
				main_ = Vector3(-0.11, 1.46, 0.56)
				vite = 28.0
			elif arme > 0.0:
				main_ = main_.lerp(Vector3(-0.17, 1.53, 0.09), arme)
		"rouler":
			main_ = Vector3(-0.17, 0.98, 0.30)
			autre = Vector3(0.02, 0.98, 0.33)
			doigts = Vector3(0, -0.2, 0.95)
			if _jet < JET:
				main_ = Vector3(-0.15, 0.62, 0.56)
				autre = Vector3(0.34, 0.86, -0.06)
				buste = Vector2(0.10, 0.55)
				bas = 0.16
				vite = 22.0
			elif arme > 0.0:
				main_ = Vector3(-0.24, 0.80, 0.10).lerp(Vector3(-0.30, 0.74, -0.42), arme)
				autre = Vector3(0.32, 0.92, 0.12)
				buste = Vector2(-0.12 * arme, 0.36 * arme)
				bas = 0.12 * arme
		"maillet":
			main_ = Vector3(-0.17, 1.24 + 0.006 * souffle, 0.36)
			autre = Vector3(0.24, 0.95, 0.30)
			doigts = Vector3(0.1, 0.55, 0.8)
			if _coup < 0.26 and cible != Vector3.INF:
				var p := qui.global_transform.affine_inverse() * cible
				main_ = Vector3(clampf(p.x - 0.06, -0.45, 0.35), 1.02, clampf(p.z - 0.30, 0.30, 0.62))
				doigts = Vector3(0, -0.25, 0.95)
				buste = Vector2(clampf(p.x, -0.3, 0.3), 0.26)
				vite = 32.0
		"glace":
			main_ = Vector3(-0.10, 0.93, 0.52)
			autre = Vector3(0.28, 0.92, 0.36)
			buste = Vector2(0.0, 0.24)
			bas = 0.05
			if cible != Vector3.INF:
				var p := qui.global_transform.affine_inverse() * cible
				main_ = Vector3(clampf(p.x, -0.62, 0.50), 0.93, clampf(p.z, 0.34, 0.80))
				buste = Vector2(clampf(p.x * 0.7, -0.4, 0.4), 0.16 + 0.30 * smoothstep(0.35, 0.95, p.z))
				vite = 30.0
	var f := 1.0 - exp(-delta * vite)
	_main = _main.lerp(main_, f)
	_autre = _autre.lerp(autre, f)
	_buste = _buste.lerp(buste, 1.0 - exp(-delta * minf(vite, 14.0)))
	_doigts = _doigts.lerp(doigts, f).normalized()
	_bas = lerpf(_bas, bas, 1.0 - exp(-delta * 8.0))
	var k := geste.os.epaules / 1.40
	var p := _pose.debout()
	p.bassin = Vector3(0.0, -0.012 - _bas * k, -_buste.y * 0.10)
	p.b_bassin = Pose.tourne(_buste.x * 0.35, _buste.y * 0.35)
	p.b_buste = Pose.tourne(_buste.x, _buste.y)
	p.b_tete = Pose.tourne(-_buste.x * 0.4, 0.10 - _buste.y * 0.5)
	p.pied[G] = Vector3(0.12, 0, 0.13 if style in ["lancer", "rouler", "flechette"] else 0.02) * k
	p.pied[D] = Vector3(-0.13, 0, -0.10 if style in ["lancer", "rouler", "flechette"] else 0.0) * k
	p.pied_lacet[D] = -0.30
	for c in 2:
		var s := 1.0 - 2.0 * c
		var ou := (_autre if c == G else _main) * k
		var n := Vector3(-s, -0.55, 0.1)
		if style in ["manettes", "glace"]:
			n = Vector3(0, -1, 0)
		n = (n - _doigts * n.dot(_doigts)).normalized()
		p.main[c] = ou - _doigts * 0.075 * k
		p.main_force[c] = 1.0
		p.doigts[c] = _doigts
		p.paume[c] = n
		p.paume_force[c] = 1.0
		p.coude[c] = Vector3(0.7 * s, -0.9, -0.35)
		p.pli[c] = 0.55 if style in ["manettes", "maillet", "glace"] else 0.30
	geste.mener(p)
