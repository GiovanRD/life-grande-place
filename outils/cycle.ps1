# Refait ce qui est demandé, photographie, puis compare au visuel.
#   outils\cycle.ps1 -Dossier C:/images [-Lac|-Casino|-Theatre|-Chateau|-Viperia|-Psykoria] [-Textures "dalles"] [-Batir "tout" ou "palais fontaine"] [-Vues "x,y,z,cx,cy,cz"] [-Morceaux "x,y,l,h ..."]
param([string]$Dossier, [string]$Textures = "", [string]$Batir = "", [string]$Vues = "visuel", [string]$Morceaux = "", [switch]$Importer, [switch]$Lac, [switch]$Casino, [switch]$Theatre, [switch]$Chateau, [switch]$Viperia, [switch]$Psykoria, [switch]$Foule)
$t = Join-Path $PSScriptRoot "tester.ps1"
$montre = [Diagnostics.Stopwatch]::StartNew()
$lieu = if ($Lac) { "lac " } elseif ($Casino) { "casino " } elseif ($Theatre) { "theatre " } elseif ($Chateau) { "chateau " } elseif ($Viperia) { "viperia " } elseif ($Psykoria) { "psykoria " } else { "" }
$taille = if ($Lac -or $Casino -or $Theatre -or $Chateau -or $Viperia -or $Psykoria) { "1280x720" } else { "1536x768" }
$gens = if ($Foule) { "foule " } else { "" }
if ($Textures -ne "") { & $t -Script res://outils/textures.gd -Fenetre -Taille 320x180 -Suite $Textures -Limite 60 | Select-String "code|rror" }
if ($Textures -ne "" -or $Importer) { & $t -Import -Limite 120 | Select-String "SCRIPT|SHADER" }
if ($Batir -ne "") {
	$choix = if ($Batir -eq "tout") { "" } else { $Batir }
	& $t -Script res://outils/batir.gd -Suite "$lieu$choix" -Limite 90 | Select-String "code|rror|eclaire|at:"
}
& $t -Script res://outils/voir.gd -Fenetre -Taille $taille -Suite "$lieu$gens$Dossier/v $Vues" -Limite 70 | Select-String "code|rror|ms/image|res://"
if ($Morceaux -ne "") { & $t -Script res://outils/comparer.gd -Suite "$lieu$Dossier/v_0.jpg $Dossier/c.jpg $Morceaux" -Limite 40 | Select-String "visuel|photo|rror" }
"{0:n0} s" -f $montre.Elapsed.TotalSeconds
