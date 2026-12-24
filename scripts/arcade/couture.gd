class_name Couture
extends RefCounted
## Assemble de petits objets en une seule maille : boules, cônes, boîtes et cylindres, la couleur dans les sommets (UV2.x : lueur
## propre). Sert aux lots de l'arcade, aux ballons, aux quilles, aux boîtes, au maillet et à la pince.

var cotes := 12
var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var l := PackedVector2Array()
var t := PackedInt32Array()


func _init(cotes_ := 12) -> void:
	cotes = cotes_


func _sommet(p: Vector3, normale: Vector3, ton: Color, lueur: float) -> int:
	v.append(p)
	n.append(normale.normalized())
	c.append(ton)
	l.append(Vector2(lueur, 0))
	return v.size() - 1


## Une grille de (nu + 1) × (nv + 1) sommets.
func _tisser(debut: int, nu: int, nv: int) -> void:
	for j in nv:
		for i in nu:
			var a := debut + j * (nu + 1) + i
			t.append_array([a, a + nu + 1, a + 1, a + 1, a + nu + 1, a + nu + 2])


func boule(centre: Vector3, rayons: Vector3, ton: Color, tourne := Vector3.ZERO, lueur := 0.0) -> void:
	var b := Basis.from_euler(tourne)
	var nu := cotes
	var nv := maxi(cotes / 2, 4)
	var debut := v.size()
	for j in nv + 1:
		var h := PI * j / nv
		for i in nu + 1:
			var a := TAU * i / nu
			var d := Vector3(sin(h) * sin(a), cos(h), sin(h) * cos(a))
			_sommet(centre + b * (d * rayons), b * (d / rayons), ton, lueur)
	_tisser(debut, nu, nv)


## Un cône à bout rond, debout sur `pied` ; `plat` l'aplatit d'avant en arrière.
func cone(pied: Vector3, r: float, haut: float, ton: Color, tourne := Vector3.ZERO, lueur := 0.0, plat := 1.0) -> void:
	revolution(pied, PackedVector2Array([Vector2(r, 0), Vector2(r * 0.82, haut * 0.30), Vector2(r * 0.46, haut * 0.70), Vector2(r * 0.20, haut * 0.93), Vector2(0.0, haut)]), ton, tourne, lueur, plat)


## Tourne un profil (rayon, hauteur) autour d'un axe debout sur `pied`.
func revolution(pied: Vector3, profil: PackedVector2Array, ton: Color, tourne := Vector3.ZERO, lueur := 0.0, plat := 1.0, bandes: Array[Color] = []) -> void:
	var b := Basis.from_euler(tourne)
	var debut := v.size()
	for j in profil.size():
		var avant := profil[maxi(j - 1, 0)]
		var apres := profil[mini(j + 1, profil.size() - 1)]
		var d := apres - avant
		var couleur := bandes[j] if bandes.size() == profil.size() else ton
		for i in cotes + 1:
			var a := TAU * i / cotes
			var rond := Vector3(sin(a), 0, cos(a) * plat)
			_sommet(pied + b * (rond * profil[j].x + Vector3(0, profil[j].y, 0)), b * (Vector3(sin(a) * plat, 0, cos(a)).normalized() * d.y - Vector3(0, d.x, 0)), couleur, lueur)
	for j in profil.size() - 1:
		for i in cotes:
			var a := debut + j * (cotes + 1) + i
			t.append_array([a, a + 1, a + cotes + 1, a + 1, a + cotes + 2, a + cotes + 1])


## Une boîte aux arêtes vives.
func boite(centre: Vector3, taille: Vector3, ton: Color, tourne := Vector3.ZERO, lueur := 0.0) -> void:
	var b := Basis.from_euler(tourne)
	for axe in 3:
		for s: float in [-1.0, 1.0]:
			var d := Vector3.ZERO
			d[axe] = s
			var u := Vector3.ZERO
			u[(axe + 1) % 3] = 1.0
			var w := d.cross(u)
			var debut := v.size()
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				_sommet(centre + b * ((d + u * q.x + w * q.y) * taille * 0.5), b * d, ton, lueur)
			t.append_array([debut, debut + 2, debut + 1, debut, debut + 3, debut + 2])


func finir() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV2] = l
	a[Mesh.ARRAY_INDEX] = t
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
