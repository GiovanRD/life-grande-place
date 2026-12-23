extends SceneTree
## Atelier du film : la tenue papillon, sur son mannequin. Du modèle du nouvel arrivant, on garde les vêtements (ni
## tête, ni mains) et l'on baisse les bras.   tester.ps1 -Script res://outils/film/tenue.gd   -> modeles/tenue.res

const D := "res://outils/film/modeles/"
const EPAULE := Vector3(0.185, 1.485, 0.0)
const BAISSE := 1.02                                          # radians


func _initialize() -> void:
	var a := (load(D + "heritier_leger.res") as ArrayMesh).surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var im := Image.load_from_file(D + "heritier.png")
	im.resize(1024, 1024, Image.INTERPOLATE_BILINEAR)
	var peau := PackedByteArray()
	peau.resize(v.size())
	for i in v.size():
		v[i].y += 0.95
		var p := v[i]
		var c := im.get_pixelv(Vector2i((uv[i] * 1024.0).clamp(Vector2.ZERO, Vector2.ONE * 1023.0)))
		var chair := c.r - c.b > 0.16 and c.r > 0.42 and c.r - c.g > 0.10
		var garde := 1
		if p.y > 1.665 or absf(p.x) > 0.752:
			garde = 0
		elif p.y > 1.38 and absf(p.x) < 0.085 and chair:
			garde = 0
		elif p.y > 1.60 and Vector2(p.x, p.z + 0.01).length() < 0.062:
			garde = 0
		elif absf(p.x) > 0.735 and chair:
			garde = 0
		peau[i] = garde
	for i in v.size():                                       # les bras tombent, l'épaule fait le pli
		var p := v[i]
		var s := signf(p.x)
		var x := absf(p.x)
		if p.y < 1.30 or x < 0.12:
			continue
		var bras := smoothstep(0.155, 0.255, x)
		if p.z < -0.075 and x < 0.42:                        # la cape reste pendue dans le dos
			bras *= smoothstep(-0.125, -0.075, p.z) if x < 0.30 else 1.0
		var pivot := Vector3(EPAULE.x * s, EPAULE.y, EPAULE.z)
		var b := Basis(Vector3.BACK, -s * BAISSE * bras) * Basis(Vector3.UP, -s * 0.22 * bras)
		v[i] = pivot + b * (p - pivot)
		n[i] = b * n[i]
	var i2 := PackedInt32Array()
	for k in range(0, idx.size(), 3):
		if peau[idx[k]] and peau[idx[k + 1]] and peau[idx[k + 2]]:
			i2.append_array([idx[k], idx[k + 1], idx[k + 2]])
	var s := []
	s.resize(Mesh.ARRAY_MAX)
	s[Mesh.ARRAY_VERTEX] = v
	s[Mesh.ARRAY_NORMAL] = n
	s[Mesh.ARRAY_TEX_UV] = uv
	s[Mesh.ARRAY_INDEX] = i2
	var st := SurfaceTool.new()
	st.create_from_arrays(s)
	st.generate_tangents()
	ResourceSaver.save(st.commit(), D + "tenue.res")
	var p := Vector3(-0.742, 1.4885, 0.012)                    # où finit la manche, une fois le bras baissé
	var piv := Vector3(-EPAULE.x, EPAULE.y, 0)
	print("tenue : ", i2.size() / 3, " triangles ; poignet droit en ", piv + Basis(Vector3.BACK, BAISSE) * Basis(Vector3.UP, 0.22) * (p - piv))
	quit(0)
