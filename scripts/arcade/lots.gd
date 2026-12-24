class_name Lots
## Les lots de l'arcade : peluches et petits trésors, faits de boules et d'ovales cousus ensemble (rien ne vient d'ailleurs). Ils
## attendent dans les pinces, sur les étagères du comptoir, et se portent sur le dos. Chacun tient dans une boule de 12 cm de rayon,
## posé à y = 0, le visage vers +Z.

enum Rang { COMMUN, RARE, LEGENDAIRE }

const NOMS_RANGS: Array[String] = ["Commun", "Rare", "Légendaire"]
const TONS_RANGS: Array[Color] = [Color("d9c3e8"), Color("7fc4ff"), Color("ffcf6a")]
const PRIX: Array[int] = [60, 160, 450]        # en tickets, au comptoir
const NOIR := Color("1a1220")

const TOUS: Array[Dictionary] = [
	{"id": "ourson", "nom": "Ourson caramel", "rang": 0},
	{"id": "lapin", "nom": "Lapin lilas", "rang": 0},
	{"id": "chat", "nom": "Chat de minuit", "rang": 0},
	{"id": "grenouille", "nom": "Grenouille du lac", "rang": 0},
	{"id": "canard", "nom": "Canard d'or", "rang": 0},
	{"id": "pingouin", "nom": "Pingouin poli", "rang": 0},
	{"id": "pieuvre", "nom": "Pieuvre câline", "rang": 0},
	{"id": "champignon", "nom": "Champignon rieur", "rang": 0},
	{"id": "renard", "nom": "Renard du couchant", "rang": 1},
	{"id": "panda", "nom": "Panda rêveur", "rang": 1},
	{"id": "hibou", "nom": "Hibou savant", "rang": 1},
	{"id": "licorne", "nom": "Licorne des nuages", "rang": 1},
	{"id": "dragonnet", "nom": "Dragonnet d'émeraude", "rang": 1},
	{"id": "etoile", "nom": "Étoile filante", "rang": 1},
	{"id": "papillon", "nom": "Papillon de cristal", "rang": 2},
	{"id": "couronne", "nom": "Couronne de poche", "rang": 2},
]

static var _mailles := {}
static var _peluche: ShaderMaterial


static func numero(id: String) -> int:
	for i in TOUS.size():
		if TOUS[i]["id"] == id:
			return i
	return -1


## Un lot au hasard : les rares le sont vraiment.
static func au_hasard(alea: RandomNumberGenerator) -> int:
	var t := alea.randf()
	var rang := 0 if t < 0.70 else (1 if t < 0.95 else 2)
	var bons: Array[int] = []
	for i in TOUS.size():
		if TOUS[i]["rang"] == rang:
			bons.append(i)
	return bons[alea.randi() % bons.size()]


static func matiere() -> ShaderMaterial:
	if _peluche == null:
		_peluche = ShaderMaterial.new()
		_peluche.shader = load("res://shaders/jouet.gdshader")
	return _peluche


## `fin` : pour le voir de près ; sinon, plus léger.
static func maille(lot: int, fin := false) -> ArrayMesh:
	var cle := lot * 2 + (1 if fin else 0)
	if not _mailles.has(cle):
		var c := Couture.new(16 if fin else 9)
		_coudre(TOUS[lot]["id"], c)
		_mailles[cle] = c.finir()
	return _mailles[cle]


static func poser(lot: int, fin := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = maille(lot, fin)
	m.material_override = matiere()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


# --- Les patrons ----------------------------------------------------------------------------------------------------------------------------

## Le corps, la tête et les pattes de presque toutes les peluches ; renvoie le centre de la tête.
static func _peluche_assise(c: Couture, poil: Color, ventre: Color, museau: Color, tete := 0.062) -> Vector3:
	c.boule(Vector3(0, 0.070, 0), Vector3(0.058, 0.066, 0.052), poil)
	c.boule(Vector3(0, 0.066, 0.022), Vector3(0.040, 0.048, 0.034), ventre)
	for s: float in [-1.0, 1.0]:
		c.boule(Vector3(s * 0.050, 0.024, 0.040), Vector3(0.024, 0.022, 0.034), poil)
		c.boule(Vector3(s * 0.050, 0.024, 0.068), Vector3(0.016, 0.016, 0.008), ventre)
		c.boule(Vector3(s * 0.062, 0.088, 0.018), Vector3(0.018, 0.034, 0.018), poil, Vector3(-0.6, 0, s * 0.55))
	var t := Vector3(0, 0.168, 0.010)
	c.boule(t, Vector3(tete, tete * 0.92, tete * 0.90), poil)
	c.boule(t + Vector3(0, -0.018, tete * 0.70), Vector3(0.028, 0.021, 0.022), museau)
	return t


static func _yeux(c: Couture, t: Vector3, ecart := 0.026, haut := 0.010, avant := 0.050, r := 0.0085) -> void:
	for s: float in [-1.0, 1.0]:
		c.boule(t + Vector3(s * ecart, haut, avant), Vector3(r, r * 1.15, r * 0.7), NOIR)
		c.boule(t + Vector3(s * ecart + r * 0.3, haut + r * 0.4, avant + r * 0.55), Vector3.ONE * r * 0.32, Color.WHITE)


static func _coudre(id: String, c: Couture) -> void:
	match id:
		"ourson":
			var t := _peluche_assise(c, Color("c07a3a"), Color("f0cf9a"), Color("f0cf9a"))
			for s: float in [-1.0, 1.0]:
				c.boule(t + Vector3(s * 0.046, 0.046, 0), Vector3(0.022, 0.022, 0.012), Color("c07a3a"))
				c.boule(t + Vector3(s * 0.046, 0.046, 0.009), Vector3(0.013, 0.013, 0.006), Color("f0cf9a"))
			c.boule(t + Vector3(0, -0.008, 0.064), Vector3(0.010, 0.007, 0.006), NOIR)
			_yeux(c, t)
			_noeud(c, Vector3(0, 0.118, 0.046), Color("c0203a"))
		"lapin":
			var t := _peluche_assise(c, Color("c9a4ec"), Color("f8ecff"), Color("f8ecff"))
			for s: float in [-1.0, 1.0]:
				c.boule(t + Vector3(s * 0.028, 0.082, -0.006), Vector3(0.016, 0.050, 0.010), Color("c9a4ec"), Vector3(-0.1, 0, -s * 0.16))
				c.boule(t + Vector3(s * 0.028, 0.082, 0.003), Vector3(0.009, 0.038, 0.006), Color("ffb9d6"), Vector3(-0.1, 0, -s * 0.16))
			c.boule(t + Vector3(0, -0.008, 0.064), Vector3(0.008, 0.006, 0.005), Color("ff7aa8"))
			c.boule(Vector3(0, 0.050, -0.056), Vector3.ONE * 0.022, Color("f8ecff"))
			_yeux(c, t)
		"chat":
			var t := _peluche_assise(c, Color("3a2c58"), Color("6a55a0"), Color("6a55a0"))
			for s: float in [-1.0, 1.0]:
				c.cone(t + Vector3(s * 0.036, 0.040, 0), 0.022, 0.044, Color("3a2c58"), Vector3(0, 0, -s * 0.30))
				c.cone(t + Vector3(s * 0.036, 0.042, 0.009), 0.013, 0.030, Color("ff9ac0"), Vector3(0, 0, -s * 0.30))
				c.boule(t + Vector3(s * 0.026, 0.010, 0.050), Vector3(0.012, 0.012, 0.007), Color("ffd84a"))
				c.boule(t + Vector3(s * 0.026, 0.010, 0.056), Vector3(0.0035, 0.010, 0.004), NOIR)
			c.boule(t + Vector3(0, -0.010, 0.064), Vector3(0.007, 0.005, 0.005), Color("ff9ac0"))
			for i in 6:
				var a := i / 5.0
				c.boule(Vector3(0.052 + 0.030 * sin(a * 2.6), 0.024 + a * 0.085, -0.050), Vector3.ONE * 0.015, Color("3a2c58"))
		"grenouille":
			c.boule(Vector3(0, 0.062, 0), Vector3(0.076, 0.058, 0.066), Color("58b84a"))
			c.boule(Vector3(0, 0.050, 0.026), Vector3(0.056, 0.042, 0.046), Color("d8f0a8"))
			for s: float in [-1.0, 1.0]:
				c.boule(Vector3(s * 0.066, 0.026, 0.020), Vector3(0.030, 0.024, 0.044), Color("58b84a"))
				c.boule(Vector3(s * 0.066, 0.010, 0.058), Vector3(0.026, 0.009, 0.020), Color("3f9a3a"))
				c.boule(Vector3(s * 0.036, 0.122, 0.024), Vector3.ONE * 0.024, Color("58b84a"))
				c.boule(Vector3(s * 0.036, 0.126, 0.040), Vector3(0.015, 0.015, 0.010), Color.WHITE)
				c.boule(Vector3(s * 0.036, 0.126, 0.049), Vector3(0.008, 0.009, 0.004), NOIR)
				c.boule(Vector3(s * 0.050, 0.070, 0.050), Vector3(0.012, 0.008, 0.006), Color("ff9a9a"))
			c.boule(Vector3(0, 0.070, 0.062), Vector3(0.030, 0.0035, 0.006), Color("2d6a2c"))
		"canard":
			c.boule(Vector3(0, 0.060, -0.006), Vector3(0.066, 0.056, 0.078), Color("ffc83a"))
			c.boule(Vector3(0, 0.080, -0.080), Vector3(0.026, 0.020, 0.030), Color("ffc83a"), Vector3(0.7, 0, 0))
			c.boule(Vector3(0, 0.146, 0.026), Vector3(0.050, 0.048, 0.048), Color("ffd45a"))
			c.boule(Vector3(0, 0.136, 0.078), Vector3(0.026, 0.009, 0.022), Color("f0721e"))
			for s: float in [-1.0, 1.0]:
				c.boule(Vector3(s * 0.062, 0.066, -0.014), Vector3(0.014, 0.034, 0.046), Color("f0a824"), Vector3(0.25, 0, s * 0.25))
			_yeux(c, Vector3(0, 0.146, 0.026), 0.024, 0.012, 0.040, 0.008)
		"pingouin":
			c.boule(Vector3(0, 0.092, 0), Vector3(0.062, 0.088, 0.056), Color("2c3560"))
			c.boule(Vector3(0, 0.080, 0.020), Vector3(0.046, 0.068, 0.042), Color("f6f2ff"))
			c.boule(Vector3(0, 0.186, 0.004), Vector3(0.050, 0.046, 0.046), Color("2c3560"))
			for s: float in [-1.0, 1.0]:
				c.boule(Vector3(s * 0.018, 0.182, 0.030), Vector3(0.022, 0.026, 0.020), Color("f6f2ff"))
				c.boule(Vector3(s * 0.066, 0.094, 0.004), Vector3(0.012, 0.046, 0.022), Color("2c3560"), Vector3(0, 0, s * 0.35))
				c.boule(Vector3(s * 0.028, 0.010, 0.034), Vector3(0.024, 0.010, 0.030), Color("ffa030"))
			c.cone(Vector3(0, 0.176, 0.048), 0.011, 0.026, Color("ffa030"), Vector3(PI * 0.5, 0, 0))
			_yeux(c, Vector3(0, 0.186, 0.004), 0.018, 0.004, 0.046, 0.007)
			_noeud(c, Vector3(0, 0.140, 0.052), Color("c0203a"))
		"pieuvre":
			c.boule(Vector3(0, 0.128, 0), Vector3(0.070, 0.074, 0.066), Color("f07aa8"))
			for i in 8:
				var a := TAU * (i + 0.5) / 8.0
				var d := Vector3(sin(a), 0, cos(a))
				c.boule(d * 0.046 + Vector3(0, 0.050, 0), Vector3(0.017, 0.038, 0.017), Color("f07aa8"), Vector3(cos(a) * -0.5, 0, sin(a) * 0.5))
				c.boule(d * 0.074 + Vector3(0, 0.016, 0), Vector3(0.017, 0.015, 0.017), Color("ffb0cc"))
			_yeux(c, Vector3(0, 0.122, 0), 0.026, 0.004, 0.062, 0.010)
			for s: float in [-1.0, 1.0]:
				c.boule(Vector3(s * 0.042, 0.106, 0.052), Vector3(0.011, 0.007, 0.006), Color("ff4a80"))
		"champignon":
			c.boule(Vector3(0, 0.062, 0), Vector3(0.044, 0.064, 0.042), Color("f8e6cc"))
			c.boule(Vector3(0, 0.132, 0), Vector3(0.088, 0.058, 0.088), Color("a040d8"))
			c.boule(Vector3(0, 0.116, 0), Vector3(0.080, 0.022, 0.080), Color("f8d8ec"))
			for p: Vector3 in [Vector3(0.03, 0.180, 0.03), Vector3(-0.045, 0.166, 0.032), Vector3(0.0, 0.156, 0.075), Vector3(0.064, 0.152, -0.02), Vector3(-0.03, 0.178, -0.04), Vector3(0.056, 0.146, 0.05)]:
				c.boule(p, Vector3.ONE * 0.014, Color("ffe9a8"), Vector3.ZERO, 0.35)
			_yeux(c, Vector3(0, 0.062, 0), 0.016, 0.006, 0.040, 0.0085)
			c.boule(Vector3(0, 0.052, 0.042), Vector3(0.008, 0.005, 0.004), Color("d84a6a"))
		"renard":
			var t := _peluche_assise(c, Color("e8762a"), Color("fff2e0"), Color("fff2e0"))
			c.boule(t + Vector3(0, -0.018, 0.052), Vector3(0.018, 0.013, 0.030), Color("fff2e0"))
			c.boule(t + Vector3(0, -0.012, 0.082), Vector3(0.008, 0.007, 0.006), NOIR)
			for s: float in [-1.0, 1.0]:
				c.cone(t + Vector3(s * 0.038, 0.038, 0), 0.023, 0.054, Color("e8762a"), Vector3(0, 0, -s * 0.28))
				c.cone(t + Vector3(s * 0.038, 0.042, 0.009), 0.013, 0.034, Color("3a1a14"), Vector3(0, 0, -s * 0.28))
			for i in 5:
				var a := i / 4.0
				c.boule(Vector3(0.050 + 0.040 * a, 0.034 + 0.070 * a, -0.052), Vector3.ONE * lerpf(0.020, 0.030 - 0.012 * maxf(a - 0.6, 0.0), a), Color("e8762a") if i < 4 else Color("fff2e0"))
			_yeux(c, t)
		"panda":
			var t := _peluche_assise(c, Color("f8f4f0"), Color("f8f4f0"), Color("ffffff"))
			for s: float in [-1.0, 1.0]:
				c.boule(t + Vector3(s * 0.046, 0.048, -0.004), Vector3(0.021, 0.021, 0.013), Color("241c2c"))
				c.boule(t + Vector3(s * 0.027, 0.008, 0.044), Vector3(0.017, 0.020, 0.012), Color("241c2c"), Vector3(0, 0, -s * 0.5))
				c.boule(t + Vector3(s * 0.025, 0.010, 0.056), Vector3.ONE * 0.007, Color.WHITE)
				c.boule(t + Vector3(s * 0.024, 0.010, 0.061), Vector3.ONE * 0.0045, NOIR)
				c.boule(Vector3(s * 0.064, 0.088, 0.018), Vector3(0.021, 0.037, 0.021), Color("241c2c"), Vector3(-0.6, 0, s * 0.55))
				c.boule(Vector3(s * 0.050, 0.024, 0.042), Vector3(0.026, 0.024, 0.036), Color("241c2c"))
			c.boule(t + Vector3(0, -0.008, 0.066), Vector3(0.010, 0.007, 0.006), NOIR)
		"hibou":
			c.boule(Vector3(0, 0.092, 0), Vector3(0.068, 0.086, 0.060), Color("7a5236"))
			c.boule(Vector3(0, 0.070, 0.022), Vector3(0.048, 0.054, 0.044), Color("e8c890"))
			for s: float in [-1.0, 1.0]:
				c.boule(Vector3(s * 0.027, 0.136, 0.040), Vector3(0.028, 0.028, 0.016), Color("fff4dc"))
				c.boule(Vector3(s * 0.026, 0.136, 0.053), Vector3(0.015, 0.015, 0.007), Color("ffb42a"))
				c.boule(Vector3(s * 0.025, 0.136, 0.058), Vector3(0.008, 0.008, 0.005), NOIR)
				c.cone(Vector3(s * 0.044, 0.160, 0.010), 0.017, 0.040, Color("5a3a26"), Vector3(0, 0, -s * 0.45))
				c.boule(Vector3(s * 0.070, 0.080, -0.004), Vector3(0.016, 0.052, 0.034), Color("5a3a26"), Vector3(0.1, 0, s * 0.18))
				c.boule(Vector3(s * 0.024, 0.009, 0.036), Vector3(0.016, 0.009, 0.018), Color("ffa030"))
			c.cone(Vector3(0, 0.128, 0.052), 0.009, 0.022, Color("ffa030"), Vector3(PI * 0.72, 0, 0))
		"licorne":
			var t := _peluche_assise(c, Color("fdf4ff"), Color("ffffff"), Color("ffd6ea"))
			c.cone(t + Vector3(0, 0.052, 0.022), 0.012, 0.064, Color("ffcf5a"), Vector3(0.35, 0, 0), 0.5)
			for s: float in [-1.0, 1.0]:
				c.cone(t + Vector3(s * 0.040, 0.040, -0.004), 0.013, 0.032, Color("fdf4ff"), Vector3(0, 0, -s * 0.45))
			var tons: Array[Color] = [Color("ff8ac4"), Color("c08aff"), Color("8ac4ff"), Color("9af0d8")]
			for i in 7:
				var a := i / 6.0
				c.boule(t + Vector3(0.012 * sin(i * 2.0), 0.056 - 0.130 * a, -0.030 - 0.034 * sin(a * PI)), Vector3(0.021, 0.021, 0.018), tons[i % 4])
			_yeux(c, t)
		"dragonnet":
			var t := _peluche_assise(c, Color("2fae7c"), Color("ffe49a"), Color("4fd09a"))
			for s: float in [-1.0, 1.0]:
				c.cone(t + Vector3(s * 0.030, 0.046, -0.008), 0.010, 0.040, Color("ffcf5a"), Vector3(-0.35, 0, -s * 0.25))
				c.boule(Vector3(s * 0.082, 0.128, -0.040), Vector3(0.046, 0.032, 0.006), Color("7a4ad8"), Vector3(0.2, s * 0.5, s * 0.45))
				c.boule(t + Vector3(s * 0.010, -0.010, 0.066), Vector3.ONE * 0.0035, NOIR)
			for i in 5:
				c.cone(Vector3(0, 0.200 - i * 0.034, -0.040 - 0.012 * sin(i * 0.8)), 0.011, 0.024, Color("ffcf5a"), Vector3(-1.2 - i * 0.12, 0, 0))
			for i in 5:
				var a := i / 4.0
				c.boule(Vector3(0.028 + 0.058 * a, 0.022 + 0.020 * a * a, -0.048 - 0.018 * a), Vector3.ONE * lerpf(0.024, 0.010, a), Color("2fae7c"))
			_yeux(c, t)
		"etoile":
			for i in 5:
				var a := TAU * i / 5.0
				c.cone(Vector3(0, 0.112, 0) + Vector3(sin(a), cos(a), 0) * 0.030, 0.044, 0.078, Color("ffd24a"), Vector3(0, 0, -a), 0.30, 0.52)
			c.boule(Vector3(0, 0.112, 0), Vector3(0.056, 0.056, 0.032), Color("ffdc6a"), Vector3.ZERO, 0.25)
			_yeux(c, Vector3(0, 0.112, 0), 0.018, 0.006, 0.030, 0.008)
			for s: float in [-1.0, 1.0]:
				c.boule(Vector3(s * 0.032, 0.102, 0.028), Vector3(0.009, 0.006, 0.005), Color("ff8a5a"))
		"papillon":
			c.boule(Vector3(0, 0.106, 0), Vector3(0.010, 0.056, 0.010), Color("ffe2a0"), Vector3.ZERO, 0.6)
			for s: float in [-1.0, 1.0]:
				c.boule(Vector3(s * 0.056, 0.146, 0), Vector3(0.056, 0.040, 0.007), Color("8a6aff"), Vector3(0, s * 0.35, s * 0.55), 0.85)
				c.boule(Vector3(s * 0.060, 0.150, 0.005), Vector3(0.034, 0.022, 0.006), Color("bfeaff"), Vector3(0, s * 0.35, s * 0.55), 1.0)
				c.boule(Vector3(s * 0.042, 0.070, 0), Vector3(0.038, 0.030, 0.006), Color("ff7ad0"), Vector3(0, s * 0.35, -s * 0.55), 0.85)
				c.boule(Vector3(s * 0.044, 0.068, 0.005), Vector3(0.020, 0.015, 0.005), Color("ffe0f4"), Vector3(0, s * 0.35, -s * 0.55), 1.0)
				for i in 4:
					c.boule(Vector3(s * (0.004 + i * 0.007), 0.166 + i * 0.013, 0), Vector3.ONE * (0.003 + (0.003 if i == 3 else 0.0)), Color("ffe2a0"), Vector3.ZERO, 0.6)
		"couronne":
			for i in 20:
				var a := TAU * i / 20.0
				c.boule(Vector3(sin(a) * 0.080, 0.030, cos(a) * 0.080), Vector3(0.016, 0.018, 0.016), Color("ffbe3a"), Vector3.ZERO, 0.30)
				c.boule(Vector3(sin(a) * 0.080, 0.052, cos(a) * 0.080), Vector3(0.014, 0.012, 0.014), Color("c01a3c"))
			for i in 8:
				var a := TAU * i / 8.0
				var d := Vector3(sin(a), 0, cos(a)) * 0.082
				c.cone(d + Vector3(0, 0.050, 0), 0.017, 0.062, Color("ffc848"), Vector3(cos(a) * 0.18, 0, -sin(a) * 0.18), 0.30)
				c.boule(d * 1.10 + Vector3(0, 0.118, 0), Vector3.ONE * 0.012, [Color("9a5aff"), Color("ff5a8a")][i % 2], Vector3.ZERO, 0.7)
			c.boule(Vector3(0, 0.062, 0), Vector3(0.066, 0.040, 0.066), Color("7a1030"))


static func _noeud(c: Couture, p: Vector3, ton: Color) -> void:
	c.boule(p, Vector3(0.009, 0.009, 0.008), ton)
	for s: float in [-1.0, 1.0]:
		c.boule(p + Vector3(s * 0.020, 0.0, 0.0), Vector3(0.016, 0.012, 0.007), ton, Vector3(0, 0, s * 0.35))
