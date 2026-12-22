class_name InstrumentVivant
extends Node3D
## Un instrument sur la scène : ses maillages (dossier instruments/, faits par outils/chantier_instruments.gd) et les
## objets que le musicien prend en main. Son repère est celui du musicien (voir Instruments).

const DOSSIER := "res://instruments/"
const PRISE := 0.45                        # secondes pour passer du support aux mains, et retour

var numero := 0
var objets := {}                           # nom -> MeshInstance3D

var _en_main := 0.0
var _mains := {}                           # nom -> Transform3D donné par le musicien
var _tenus := false


static func creer(i: int, matiere: Material, papillon: Material) -> InstrumentVivant:
	var v := InstrumentVivant.new()
	v.numero = i
	v.name = Instruments.TOUS[i]["id"].capitalize()
	v.transform = Instruments.pose(i)
	var fixe := "i_%s-" % Instruments.TOUS[i]["id"]
	for nom: String in ["instrument", "papillon_fond"]:
		if ResourceLoader.exists(DOSSIER + fixe + nom + ".res"):
			v.add_child(_maille(fixe + nom, matiere if nom == "instrument" else papillon))
	for o: String in Instruments.OBJETS:
		if Instruments.OBJETS[o] == i:
			var m := _maille("i_objet_%s-instrument" % o, matiere)
			m.transform = Instruments.repos(o)
			v.objets[o] = m
			v.add_child(m)
	return v


static func _maille(fichier: String, matiere: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = fichier.replace("-", "_")
	m.mesh = load(DOSSIER + fichier + ".res")
	m.material_override = matiere
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.layers = Lieu.COUCHE_SANS_REFLET
	return m


## Le musicien dit où sont ses objets (dans le repère de l'instrument) ; à redire à chaque image, sinon ils se reposent.
func tenir(ou: Dictionary) -> void:
	_mains = ou
	_tenus = true


func _process(delta: float) -> void:
	if not _tenus and _en_main <= 0.0:
		return
	_en_main = move_toward(_en_main, 1.0 if _tenus else 0.0, delta / PRISE)
	_tenus = false
	var f := smoothstep(0.0, 1.0, _en_main)
	for o: String in objets:
		if _mains.has(o):
			(objets[o] as Node3D).transform = Instruments.repos(o).interpolate_with(_mains[o], f)
