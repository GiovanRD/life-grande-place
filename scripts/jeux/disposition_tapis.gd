class_name DispositionTapis
## Où se trouve chaque case sur le tapis d'une table, en part de l'image du feutre (0 à 1). La même disposition sert à
## peindre le feutre, à poser les jetons en 3D et à dessiner l'écran où l'on mise.


static func de(jeu: String, case_: int) -> Rect2:
	match jeu:
		"roulette": return roulette(case_)
		"baccara": return baccara(case_)
		"des": return des(case_)
	return Rect2()


## Le cylindre est à gauche ; la grille à droite, trois rangées de douze numéros.
static func roulette(case_: int) -> Rect2:
	var x0 := 0.418
	var y0 := 0.225
	var l := 0.0395
	var h := 0.112
	if case_ == 0:
		return Rect2(x0 - 0.046, y0, 0.046, h * 3.0)
	if case_ <= 36:
		return Rect2(x0 + l * ((case_ - 1) / 3), y0 + h * (2 - (case_ - 1) % 3), l, h)
	if case_ >= Regles.COLONNE:
		return Rect2(x0 + l * 12.0, y0 + h * (2 - (case_ - Regles.COLONNE)), 0.044, h)
	if case_ >= Regles.DOUZAINE:
		return Rect2(x0 + l * 4.0 * (case_ - Regles.DOUZAINE), y0 + h * 3.0, l * 4.0, 0.098)
	var ordre: Array[int] = [Regles.MANQUE, Regles.PAIR, Regles.ROUGE, Regles.NOIR, Regles.IMPAIR, Regles.PASSE]
	return Rect2(x0 + l * 2.0 * ordre.find(case_), y0 + h * 3.0 + 0.098, l * 2.0, 0.098)


static func baccara(case_: int) -> Rect2:
	match case_:
		Regles.JOUEUR: return Rect2(0.14, 0.57, 0.34, 0.22)
		Regles.BANQUE: return Rect2(0.52, 0.57, 0.34, 0.22)
		Regles.EGALITE: return Rect2(0.36, 0.39, 0.28, 0.15)
		Regles.PAIRE_JOUEUR: return Rect2(0.14, 0.39, 0.19, 0.15)
	return Rect2(0.67, 0.39, 0.19, 0.15)


static func des(case_: int) -> Rect2:
	if case_ == Regles.TRIPLE:
		return Rect2(0.405, 0.16, 0.19, 0.17)
	if case_ >= Regles.TOTAL:
		return Rect2(0.115 + 0.055 * (case_ - Regles.TOTAL), 0.36, 0.055, 0.19)
	if case_ >= Regles.FACE:
		return Rect2(0.20 + 0.10 * (case_ - Regles.FACE), 0.58, 0.10, 0.19)
	match case_:
		Regles.PETIT: return Rect2(0.215, 0.16, 0.18, 0.17)
		Regles.GRAND: return Rect2(0.605, 0.16, 0.18, 0.17)
		Regles.DES_PAIR: return Rect2(0.33, 0.795, 0.165, 0.125)
	return Rect2(0.505, 0.795, 0.165, 0.125)
