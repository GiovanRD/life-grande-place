class_name Sonorites
## Les sons des instruments (dossier sons/, fabriqués par outils/luthier.gd) : quelques notes par instrument ; les autres
## se jouent en accélérant ou en ralentissant la plus proche, de quatre demi-tons au plus.
##
## Chaque son commence par AVANCE secondes de silence. En le lançant un peu avant son heure, au bon endroit de ce silence,
## on le fait tomber exactement en mesure, même si l'image arrive en retard.

const DOSSIER := "res://sons/"
const AVANCE := 0.12
const BASES := {
	"piano": [32, 40, 48, 56, 64, 72, 80, 88], "contrebasse": [29, 35, 41, 47, 53], "harpe": [41, 49, 57, 65, 73, 81], "guitare": [40, 47, 54, 61, 68, 75],
	"violon": [57, 63, 69, 75, 81, 87], "flute": [70, 76, 82, 88], "marimba": [45, 53, 61, 69, 77],
	"batterie": [0, 1, 2, 3, 4, 5, 6, 7], "divers": [0, 1],                      # divers : 0 deux baguettes l'une contre l'autre, 1 applaudissements
}
const TENUS: Array[String] = ["violon", "flute"]

static var _sons := {}


## Le son à jouer pour cette note, et sa vitesse : [AudioStreamWAV, vitesse].
static func note(instrument: String, midi: int) -> Array:
	var bases: Array = BASES[instrument]
	var b: int = bases[0]
	for x: int in bases:
		if absi(x - midi) < absi(b - midi):
			b = x
	var cle := "%s_%d" % [instrument, b]
	if not _sons.has(cle):
		_sons[cle] = load(DOSSIER + cle + ".res")
	return [_sons[cle], pow(2.0, (midi - b) / 12.0)]


## Charge tout d'avance, pour qu'aucune note ne fasse attendre l'image.
static func preparer(instrument: String) -> void:
	for b: int in BASES[instrument]:
		note(instrument, b)


static func oublier() -> void:
	_sons.clear()
