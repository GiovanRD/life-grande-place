class_name ChantierPsykoriaPlaces
## Deux ou trois endroits de Psykoria que le chantier et le jeu doivent placer pareil : les bougies et les cheminées.


## Les bougies du village : x, sol, z, hauteur.
static func bougies() -> Array[Vector4]:
	var r: Array[Vector4] = []
	for q: Array in [[-1.32, 0.05, -13.15, 0.26], [-1.52, 0.05, -13.02, 0.15], [1.34, 0.05, -13.12, 0.22], [1.15, 0.05, -13.0, 0.34], [-1.75, 0.09, 14.75, 0.30], [-1.62, 0.09, 14.50, 0.17], [1.78, 0.09, 14.72, 0.24]]:
		r.append(Vector4(q[0], q[1], q[2], q[3]))
	for m in PlanPsykoria.MAISONS:
		var a := PlanPsykoria.porte(m)
		var p := PlanPsykoria.seuil(m) + Vector2(cos(a), -sin(a)) * 0.78 - Vector2(sin(a), cos(a)) * 0.35
		r.append(Vector4(p.x, 0.06, p.y, 0.22))
	var c := PlanPsykoria._de_la_cantine(Vector2(1.18, 0.12))
	r.append(Vector4(c.x, 1.045, c.y, 0.16))
	return r


## Le haut de la cheminée d'une maison.
static func cheminee(m: Dictionary) -> Vector3:
	var t: float = m["t"]
	var a := PlanPsykoria.porte(m) + 2.3
	var p := (m["ou"] as Vector2) + Vector2(sin(a), cos(a)) * 0.85 * t
	return Vector3(p.x, PlanPsykoria.terrain(m["ou"]) + (float(m["murs"]) + 2.35) * t, p.y)
