extends SceneTree
## Atelier : « écoute » les sons de sons/ par la mesure : justesse (centièmes de demi-ton), force, crête, clarté, durée,
## et raccord de la boucle des notes tenues.
##   outils\tester.ps1 -Script res://outils/ecouter.gd [-Suite "piano violon …"]

func _initialize() -> void:
	var choix := Array(OS.get_cmdline_user_args())
	print("%-16s %8s %7s %7s %8s %7s %8s" % ["son", "justesse", "force", "crete", "clarte", "duree", "raccord"])
	for quoi: String in Sonorites.BASES:
		if not choix.is_empty() and quoi not in choix:
			continue
		for b: int in Sonorites.BASES[quoi]:
			var s: AudioStreamWAV = Sonorites.note(quoi, b)[0]
			var c := s.mix_rate
			var avance := int(Sonorites.AVANCE * c)
			var n := s.data.size() / 2 - avance
			var v := PackedFloat32Array()
			v.resize(n)
			var crete := 0.0
			for i in n:
				v[i] = s.data.decode_s16((i + avance) * 2) / 32768.0
				crete = maxf(crete, absf(v[i]))
			var m := mini(n, int(0.4 * c))
			var somme := 0.0
			var pente := 0.0
			for i in range(1, m):
				somme += v[i] * v[i]
				pente += (v[i] - v[i - 1]) * (v[i] - v[i - 1])
			var clarte := sqrt(pente / somme) * c / TAU             # fréquence moyenne, en Hz
			var juste := 0.0
			if quoi not in ["batterie", "divers"]:
				juste = _justesse(v, c, 440.0 * pow(2.0, (b - 69) / 12.0), int(0.12 * c), mini(int(0.50 * c), n - int(0.12 * c)))
			var raccord := ""
			if s.loop_mode != AudioStreamWAV.LOOP_DISABLED and s.loop_begin > avance:
				raccord = "%.4f" % absf(v[s.loop_end - avance - 1] - v[s.loop_begin - avance - 1])
			print("%-16s %8.1f %7.3f %7.2f %8.0f %7.2f %8s" % ["%s %d" % [quoi, b], juste, sqrt(somme / m), crete, clarte, float(n) / c, raccord])
	quit(0)


## Écart entre la note entendue (ses deux premiers harmoniques) et la note voulue.
func _justesse(v: PackedFloat32Array, c: int, f0: float, de: int, n: int) -> float:
	var mieux := -1.0
	var r := 0.0
	for k in range(-20, 21):
		var f := f0 * pow(2.0, k * 2.5 / 1200.0)
		var force := 0.0
		for h: int in [1, 2]:
			var w := TAU * f * h / c
			var a := 0.0
			var b := 0.0
			for i in range(0, n, 2):
				var x := v[de + i] * (0.5 - 0.5 * cos(TAU * i / n))
				var y := x + 2.0 * cos(2.0 * w) * a - b
				b = a
				a = y
			force += a * a + b * b - 2.0 * cos(2.0 * w) * a * b
		if force > mieux:
			mieux = force
			r = k * 2.5
	return r
