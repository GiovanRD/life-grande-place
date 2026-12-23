# Lance Godot sur le projet, un seul à la fois, et affiche ce qu'il a écrit.
#
#   outils\tester.ps1 -Import                                  # après l'ajout d'un script ou d'un modèle
#   outils\tester.ps1 -Script res://outils/x.gd [-Suite "a b"] # un script d'atelier, sans fenêtre
#   outils\tester.ps1 -Script res://outils/x.gd -Fenetre       # le même avec la carte graphique (images, textures)
#   outils\tester.ps1 -Jeu [-Images 600] [-Suite "--perso niham"]            # le jeu sans fenêtre
#   outils\tester.ps1 -Jeu -Fenetre -Suite "--capture C:/chemin/image.png"   # une image du jeu
param(
	[switch]$Import,
	[string]$Script = "",
	[switch]$Jeu,
	[switch]$Fenetre,
	[int]$Images = 0,
	[string]$Taille = "1536x768",
	[string]$Suite = "",
	[int]$Cadence = 0,          # images par seconde du temps simule (films) : 0, le temps reel
	[string]$Film = "",          # enregistre l image et le son dans ce fichier (.ogv, .avi)
	[string]$Qualite = "0.6",    # du film, de 0 a 1
	[int]$Limite = 120          # secondes : au-delà, le test est arrêté
)

$projet = Split-Path -Parent $PSScriptRoot
$godot = Join-Path $env:LOCALAPPDATA "Godot\4.7.2"
if (-not (Test-Path $godot)) { $godot = Join-Path (Split-Path -Parent $projet) "outils\godot" }
$exe = Join-Path $godot "Godot_v4.7.2-stable_win64_console.exe"
if (-not (Test-Path $exe)) { $exe = Join-Path $godot "Godot_v4.7.2-stable_win64.exe" }

$arguments = "--path `"$projet`""
if ($Import) { $arguments += " --headless --import" }
else {
	if ($Fenetre) { $arguments += " --resolution $Taille --disable-vsync" } else { $arguments += " --headless" }
	if ($Images -gt 0) { $arguments += " --quit-after $Images" }
	if ($Cadence -gt 0) { $arguments += " --fixed-fps $Cadence" }
	if ($Film -ne "") { $arguments += " --write-movie `"$Film`"" }
	if ($Script -ne "") { $arguments += " --script $Script" }
	if ($Suite -ne "") { $arguments += " -- $Suite" }
}

$temp = Join-Path $env:TEMP ("lgp_" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force $temp | Out-Null
$verrou = New-Object System.Threading.Mutex($false, "Global\LIFE_godot_test")
[void]$verrou.WaitOne()
$surcharge = Join-Path $projet "override.cfg"
try {
	if ($Film -ne "") {              # un film a la taille du projet, pas celle de la fenetre : reglages a part, le temps de l enregistrer
		$l, $h = $Taille.Split("x")
		[IO.File]::WriteAllText($surcharge, "[display]`n`nwindow/size/viewport_width=$l`nwindow/size/viewport_height=$h`nwindow/size/window_width_override=$l`nwindow/size/window_height_override=$h`n`n[editor]`n`nmovie_writer/video_quality=$Qualite`nmovie_writer/ogv/audio_quality=0.7`nmovie_writer/ogv/encoding_speed=1`nmovie_writer/ogv/keyframe_interval=240`n")
	}
	$p = Start-Process $exe -ArgumentList $arguments -RedirectStandardOutput "$temp\sortie.txt" -RedirectStandardError "$temp\erreurs.txt" -NoNewWindow -PassThru
	[void]$p.Handle
	$fin = (Get-Date).AddSeconds($Limite)
	$raison = "Trop long ($Limite s) : arrete."
	while (-not $p.WaitForExit(700) -and (Get-Date) -lt $fin) {       # une erreur de script bloque souvent la suite : inutile d attendre
		if (Select-String -Path "$temp\erreurs.txt" -Pattern "^SCRIPT ERROR" -Quiet) { $raison = "Erreur de script : arrete."; [void]$p.WaitForExit(2500); break }
	}
	if (-not $p.HasExited) {
		Write-Host $raison
		taskkill /PID $p.Id /T /F | Out-Null
		$p.WaitForExit()
	}
	Write-Host "---- code $($p.ExitCode)"
	Get-Content "$temp\sortie.txt" -Encoding UTF8 | Select-Object -Skip 2
	Get-Content "$temp\erreurs.txt" -Encoding UTF8 | Select-Object -First 60
} finally {
	if ($Film -ne "") { Remove-Item $surcharge -ErrorAction SilentlyContinue }
	$verrou.ReleaseMutex()
	Remove-Item -Recurse -Force $temp -ErrorAction SilentlyContinue
}
