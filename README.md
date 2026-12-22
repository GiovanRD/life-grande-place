# LIFE — Grande Place

Le deuxième jeu de LIFE : la Grande Place au coucher du soleil, le Lac au papillon et le Casino LIFE, d'après
`reference/visuel.webp`, `reference/lac.webp` et `reference/casino.webp`. Il est séparé de `life-jeu` : seuls les
modèles 3D des membres en viennent.

![En haut le visuel, en bas le jeu](reference/comparaison.jpg)
![Le lac : en haut le visuel, en bas le jeu](reference/comparaison_lac.jpg)
![Le casino : en haut le visuel, en bas le jeu](reference/comparaison_casino.jpg)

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
| Aller au casino | passer les portes d'or, au fond du jardin de la place | Promenades |
| Jouer à une table ou à une machine | G quand on est tout près | bouton « Jouer… » |
| Lancer (bille, dés, roue, rouleaux) | Espace | bouton doré |
| Quitter la table | Échap | « Quitter la table » |

Le personnage se choisit à l'entrée, et se change dans le menu en haut à droite. La voix n'existe pas encore.

## Jouer ensemble

Un joueur ouvre un salon et donne son code de cinq caractères (par Internet, grâce au relais LIFE, le même que celui de
`life-jeu`), ou son adresse sur le même Wi-Fi. Huit joueurs au plus. L'hôte vérifie tout ce que demandent les invités.

La danse à deux n'est pas envoyée image par image : chaque jeu reçoit un numéro et une heure de départ, et calcule la
même valse au même moment (`scripts/choregraphie.gd`, `scripts/duo.gd`).

## Le Casino LIFE

Blackjack, roulette, baccara, trois dés, poker Texas, roue de la fortune, et des machines à sous. On n'y joue que les
pièces du jeu : elles ne s'achètent pas et ne valent rien ailleurs. On en gagne en attrapant les papillons d'or.

Plusieurs amis d'un même salon peuvent s'asseoir à la même table (cinq ou six places). Au poker, des habitants complètent
la table ; on peut les renvoyer. L'hôte tire et paie : les invités n'envoient que leurs choix, et personne ne reçoit les
cartes cachées des autres. Si le salon se ferme, chacun reprend ce qu'il avait sur la table.

- `scripts/jeux/regles.gd` : les règles et les gains, sans rien d'autre. `outils/essai_jeux.gd` les vérifie.
- `partie*.gd` : une table chez l'hôte. `croupier.gd` : le lien entre les tables, le réseau et le joueur.
- `table_vivante.gd` : cartes, jetons, bille et dés en 3D. `ecran_jeu.gd` : le panneau où l'on mise.

## Modifier

- `scripts/plan.gd`, `plan_lac.gd`, `plan_casino.gd` : où se trouve chaque chose, sur la place, au lac et au casino.
- `scripts/lieu.gd` : ce que les lieux ont en commun ; `place.gd`, `lac.gd` et `casino.gd` : le reste.
- `outils/` : l'atelier. Il peint les images (`textures.gd`) et construit le décor avec sa lumière (`batir.gd`).
  Après un changement dans le plan ou un chantier : `outils\tester.ps1 -Script res://outils/batir.gd` (`-Suite "lac"` ou `"casino"` pour les autres lieux).
- `outils/cycle.ps1` : refait ce qu'on demande, photographie, et compare au visuel (`-Lac`, `-Casino`).
- `outils/essai.gd` : essaie le jeu par parties (`ecrans`, `place`, `lac`, `danse`, `salon`, `amis`, `relais`, et celles du casino, listées en tête du fichier) et compte les défauts.
- `outils/studio.gd` : photographie un personnage ou un couple seul ; `outils/mains.gd` : mesure la danse (mains, pieds).
- `outils/publier.ps1` : envoie les changements sur GitHub, qui fabrique la version des testeurs.

Un seul Godot à la fois sur ce PC : `tester.ps1` attend son tour.

Ne pas baisser la résolution 3D (`scaling_3d_scale`) pour gagner en fluidité : sur un petit PC, cela double le temps de
calcul. Le réglage « Image » du menu retire des détails à la place (`Lieu.allege`).

## Personnages

Les visages des membres de LIFE ne sont ajoutés qu'avec leur accord explicite.
Les habitants viennent de la Microsoft Rocketbox Avatar Library (licence MIT, voir `habitants/LICENCE.md`), avec d'autres tenues.
Le décor, les images, les sons et les icônes sont fabriqués par le projet.
