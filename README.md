# LIFE — Grande Place

Le deuxième jeu de LIFE : la Grande Place au coucher du soleil et le Lac au papillon, d'après `reference/visuel.webp` et
`reference/lac.webp`. Il est séparé de `life-jeu` : seuls les modèles 3D des membres en viennent.

![En haut le visuel, en bas le jeu](reference/comparaison.jpg)
![Le lac : en haut le visuel, en bas le jeu](reference/comparaison_lac.jpg)

## Jouer

**Testeurs :** page *Releases*, « Dernière version à tester », télécharger `LIFE_Grande_Place_Windows.zip`
(pas « Source code »), tout dézipper, puis lancer `LIFE_Grande_Place.exe`.

**Depuis le projet :** double-cliquer sur `Lancer LIFE Grande Place.bat` (il faut Godot 4.7.2 sur le PC, et Git LFS
pour récupérer les images et les modèles).

| Action | Clavier et souris | Écran tactile |
|---|---|---|
| Marcher | ZQSD ou flèches | manche en bas à gauche |
| Courir | Maj | manche poussé à fond |
| Sauter | Espace | |
| Regarder | glisser avec la souris | glisser avec un doigt |
| Inviter à danser | F | Interactions |
| Répondre à une invitation | O ou N | boutons à l'écran |
| Arrêter la danse | bouger ou Échap | bouton à l'écran |
| Jouer ensemble | J | bouton aux deux silhouettes |
| Aller au lac | passer sous l'arche fleurie | Promenades |

Le personnage se choisit à l'entrée, et se change dans le menu en haut à droite. La voix n'existe pas encore.

## Jouer ensemble

Un joueur ouvre un salon et donne son code de cinq caractères (par Internet, grâce au relais LIFE, le même que celui de
`life-jeu`), ou son adresse sur le même Wi-Fi. Huit joueurs au plus. L'hôte vérifie tout ce que demandent les invités.

La danse à deux n'est pas envoyée image par image : chaque jeu reçoit un numéro et une heure de départ, et calcule la
même valse au même moment (`scripts/choregraphie.gd`, `scripts/duo.gd`).

## Modifier

- `scripts/plan.gd`, `scripts/plan_lac.gd` : où se trouve chaque chose, sur la place et au lac.
- `scripts/lieu.gd` : ce que les deux lieux ont en commun ; `place.gd` et `lac.gd` : le reste.
- `outils/` : l'atelier. Il peint les images (`textures.gd`) et construit le décor avec sa lumière (`batir.gd`).
  Après un changement dans le plan ou un chantier : `outils\tester.ps1 -Script res://outils/batir.gd` (`-Suite "lac"` pour le lac).
- `outils/cycle.ps1` : refait ce qu'on demande, photographie, et compare au visuel (`-Lac` pour le lac).
- `outils/essai.gd` : essaie le jeu par parties (`ecrans`, `place`, `lac`, `danse`, `salon`, `amis`, `relais`) et compte les défauts.
- `outils/studio.gd` : photographie un personnage ou un couple seul ; `outils/mains.gd` : mesure la danse (mains, pieds).
- `outils/publier.ps1` : envoie les changements sur GitHub, qui fabrique la version des testeurs.

Un seul Godot à la fois sur ce PC : `tester.ps1` attend son tour.

Ne pas baisser la résolution 3D (`scaling_3d_scale`) pour gagner en fluidité : sur un petit PC, cela double le temps de
calcul. Le réglage « Image » du menu retire des détails à la place (`Lieu.allege`).

## Personnages

Les visages des membres de LIFE ne sont ajoutés qu'avec leur accord explicite.
Les habitants viennent de la Microsoft Rocketbox Avatar Library (licence MIT, voir `habitants/LICENCE.md`), avec d'autres tenues.
Le décor, les images, les sons et les icônes sont fabriqués par le projet.
