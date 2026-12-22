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
	if ($Script -ne "") { $arguments += " --script $Script" }
	if ($Suite -ne "") { $arguments += " -- $Suite" }
}

$temp = Join-Path $env:TEMP ("lgp_" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force $temp | Out-Null
$verrou = New-Object System.Threading.Mutex($false, "Global\LIFE_godot_test")
[void]$verrou.WaitOne()
try {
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
	$verrou.ReleaseMutex()
	Remove-Item -Recurse -Force $temp -ErrorAction SilentlyContinue
}
