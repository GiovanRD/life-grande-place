# LIFE — Grande Place

Le deuxième jeu de LIFE : la Grande Place au coucher du soleil, le Lac au papillon, l'Arcade LIFE et le
Théâtre des Ailes, d'après les visuels du dossier `reference/`, le Château LIFE, derrière le palais, la Forêt de Vipéria et,
bien caché, le village de Psykoria. Il est séparé de `life-jeu` : seuls les modèles 3D des membres en viennent.

![En haut le visuel, en bas le jeu](reference/comparaison.jpg)
![Le lac : en haut le visuel, en bas le jeu](reference/comparaison_lac.jpg)
![L'Arcade LIFE : l'allée, le hockey, le bowling, le basket, le flipper et leurs panneaux de scores](reference/arcade.jpg)
![Le théâtre : en haut le visuel, en bas le jeu](reference/comparaison_theatre.jpg)
![Le Château LIFE : l'entrée, la salle du trône, le banquet, la bibliothèque, le trésor et le jardin d'hiver](reference/chateau.jpg)
![La Forêt de Vipéria : en haut le visuel, en bas le jeu](reference/comparaison_viperia.jpg)
![Psykoria : l'arrivée, la cantine d'Ajjumma, les arbres enlacés et la place](reference/psykoria.jpg)

## Jouer

**Testeurs :** page *Releases*, « Dernière version à tester », télécharger `LIFE_Grande_Place_Windows.zip`
(pas « Source code »), tout dézipper, puis lancer `LIFE_Grande_Place.exe`.

**Sur iPhone :** la marche à suivre est dans [docs/IPHONE.md](docs/IPHONE.md).

**Depuis le projet :** double-cliquer sur `Lancer LIFE Grande Place.bat` (il faut Godot 4.7.2 sur le PC, et Git LFS
pour récupérer les images et les modèles).

| Action | Clavier et souris | Écran tactile |
|---|---|---|
| Passer l'introduction | une touche, puis encore une (ou Échap) | toucher l'écran, puis « Passer » |
| Marcher | ZQSD ou flèches | manche en bas à gauche |
| Courir | Maj | manche poussé à fond |
| Sauter | Espace | |
| Regarder | glisser avec la souris | glisser avec un doigt |
| Inviter à danser | F | Interactions |
| Répondre à une invitation | O ou N | boutons à l'écran |
| Arrêter la danse | bouger ou Échap | bouton à l'écran |
| Jouer ensemble | J | bouton aux deux silhouettes |
| Aller au lac | passer sous l'arche fleurie | Promenades |
| Pêcher | au lac, monter sur un ponton, puis G | Interactions, « Pêcher au bord du lac » |
| Lancer, ferrer, tirer | Espace | le gros bouton à l'hameçon |
| Ranger la canne | Échap | « Ranger la canne » |
| Aller à l'arcade | passer les portes d'or, au fond du jardin de la place | Promenades |
| Aller au théâtre | passer la porte aux ailes de vitrail, au fond du jardin de la place, en face de l'arcade | Promenades |
| Entrer au château | passer le pont de marbre, au pied du palais, puis les portes d'or | Promenades |
| Aller à la Forêt de Vipéria | passer sous l'arche à la lune, au fond du jardin de la Grande Place, entre l'arche fleurie et l'arcade | Promenades |
| Aller à Psykoria | trouver le portail caché dans la forêt, contre un vieux mur | |
| Rejoindre le chaudron | G quand on est tout près | Interactions, « Rejoindre le chaudron » |
| Jeter un ingrédient | cliquer dessus | toucher l'ingrédient |
| Prendre un bol chez Ajjumma | G devant le comptoir | Interactions |
| Monter sur le trône | G quand on est tout près | Interactions, « Monter sur le trône » |
| S'asseoir | C | Interactions, « S'asseoir » |
| Jouer à une borne ou à un stand | G quand on est tout près | bouton « Jouer » |
| Jeux d'écran | flèches ou ZQSD, et A | glisser sur l'écran, ou les boutons |
| Lancer une balle, une boule, une fléchette | maintenir A (ou Espace), relâcher dans le vert ; ou glisser avec la souris | glisser le doigt vers la cible, ou maintenir A |
| Flipper | flèches gauche et droite pour les battes, A pour le lanceur | toucher la gauche ou la droite de l'écran |
| Pince | flèches ou ZQSD, puis A | le manche, puis A |
| Quitter la borne | Échap | « Quitter » |
| Jouer d'un instrument | G quand on est tout près, sur la scène | Interactions, « Jouer d'un instrument… » |
| Improviser | Q S D F G H J K, accords A Z E R | toucher les notes |
| Jouer un morceau | D F J K | toucher les quatre couloirs |
| Voir la scène depuis le public | V | « Vue du public » |
| Poser l'instrument | Échap | « Poser l'instrument » |

Le personnage se choisit à l'entrée, et se change dans le menu en haut à droite. L'introduction se revoit dans ce même menu. La voix n'existe pas encore.

## Jouer ensemble

Un joueur ouvre un salon et donne son code de cinq caractères (par Internet, grâce au relais LIFE, le même que celui de
`life-jeu`), ou son adresse sur le même Wi-Fi. Huit joueurs au plus. L'hôte vérifie tout ce que demandent les invités.

La danse à deux n'est pas envoyée image par image : chaque jeu reçoit un numéro et une heure de départ, et calcule la
même valse au même moment (`scripts/choregraphie.gd`, `scripts/duo.gd`).

## L'introduction

La première fois qu'on lance le jeu, un film d'une minute et demie : on ouvre les yeux sur la Grande Place, un papillon
d'or nous mène au château, la reine Niham nous souhaite la bienvenue, et une tenue papillon, trois pièces et une lettre
nous attendent dans le jardin d'hiver. On prend la lettre, l'image s'arrête, le jeu commence.

`videos/ouverture.ogv` est joué par `scripts/ouverture.gd`. Tout le film est fabriqué dans le projet, par `outils/film/` :

- `scenario.gd` : les plans, leur durée, les paroles. `plans.gd` : la mise en scène ; `scene.gd` : ce qu'ils ont en commun.
- `objectif.gd` : l'objectif de cinéma. Chaque image est la moyenne de 16 à 28 prises (flou de mouvement, mise au point,
  ombres douces). `film.gd` calcule les images d'un plan.
- `partition.gd` : la musique, note à note, sur le thème de la boîte à musique du jeu. `luthier_film.gd` fabrique les
  cordes, le chœur, les cors et les bruits ; `bande.gd` les joue.
- `monter.gd` : fondus, paupières, couleurs, paroles, titre. Godot enregistre l'image et le son.

Les modèles très détaillés (`outils/film/modeles/`) ne servent qu'à fabriquer le film et ne sont pas dans le dépôt : ils
se refont avec `alleger.gd`, `greffer.gd`, `visage.gd`, `main.gd`, `tenue.gd` et `peindre.gd`, à partir des fichiers Meshy.

## La pêche au lac

Quatre pontons autour du lac, du niveau 1 au niveau 16, et Barnabé, qui prête la première canne. On lance, on attend le « ! »
(un, deux ou trois selon la taille), on ferre avant que la jauge se vide, puis c'est le combat : le poisson monte et descend, il
faut tirer quand il passe dans le vert, et mieux encore en plein milieu. Un coup réussi ne le décroche jamais et l'appât est gardé ; un coup
raté peut lui faire lâcher un hameçon, et au troisième il s'en va avec l'appât.

Vingt-quatre poissons et trois trésors, un carnet avec les records, quatorze cannes et trois appâts à acheter ou à échanger contre
des poissons. À plusieurs, on voit la ligne et les prises des autres, et le salon tient un concours.

- `scripts/peche/poissons.gd` : les poissons, les pontons et les trésors ; `cannes.gd` : les cannes et les appâts. **Pour en ajouter, c'est ici.**
- `lutte.gd` : les règles du combat, sans image. `carnet_de_peche.gd` : ce que le joueur garde (niveau, prises, appâts).
- `au_bord.gd` : le joueur au ponton. `ecran_peche.gd`, `volet_peche.gd`, `dessins_peche.gd` : ce qu'on voit à l'écran.
- `pecheur.gd` : la canne, la ligne et les gestes. `modele_poisson.gd` : les poissons en 3D. `rivage.gd` : ce que les amis voient (l'hôte décide).
- `outils/poissons.gd` : refait les portraits du carnet (`textures/poissons.png`) quand un poisson change.

## L'Arcade LIFE

Quinze jeux, tous dessinés pour LIFE : flipper, labyrinthe, tir dans l'espace, casse-briques, chenille, mémoire, danse, basket,
rampe, chamboule-tout, fléchettes, bowling, tape-champignons, pince et hockey. Ils sont gratuits ; chaque partie rapporte des
tickets selon le score. Les tickets servent à la pince (trois parties offertes, puis dix tickets) et au comptoir, où l'on choisit son
lot. Rien ne s'achète avec de l'argent, et rien ne se mise.

La salle : une allée de marbre noir sous une voûte étoilée et des arches de néon, des rangées de bornes sur une moquette fluo, et le mur
des records tout au fond. Au-dessus de chaque jeu, un grand panneau montre ses cinq meilleurs scores ; ils sont gardés d'une fois sur
l'autre. Pour la pince et le hockey, on compte les lots différents et les victoires.

Avec des amis du même salon : on se voit lancer, les pinces contiennent les mêmes lots chez tous, les scores de chacun
s'inscrivent sur les mêmes panneaux, et le hockey se joue à deux. Celui dans le camp de qui le palet glisse le fait rebondir ; l'hôte tient le score.

- `scripts/plan_arcade.gd` : où est chaque borne. `scripts/arcade/jeux_arcade.gd` : la fiche de chaque jeu (règles, tickets, caméra).
- `jeu_ecran.gd` : ce que les jeux d'écran ont en commun ; un fichier par jeu (`flipper.gd`, `glouton.gd`, `meteores.gd`…).
- `epreuve.gd` : les jeux d'adresse, dans la salle (`panier.gd`, `rampe.gd`, `quilles.gd`…). `pince.gd`, `table_de_hockey.gd`.
- `au_arcade.gd` : le joueur devant une borne. `ecran_arcade.gd` : les commandes et les cartes. `salle_de_jeux.gd` : ce que l'hôte décide.
- `calque.gd` : le dessin des jeux d'écran, avec des images toutes prêtes (`textures/pions.png`) : redessiner des ronds à chaque image les
  faisait ramer. `arret_sur_image.gd` : la salle ne se redessine pas derrière un jeu d'écran.
- `palmares.gd` : les panneaux de scores, une seule feuille pour toute la salle.
- `lots.gd` : les seize lots en 3D. `vitrine.gd` : tickets, collection et records, gardés d'une fois sur l'autre. `ecran_vitrine.gd` : le comptoir.
- `outils/chantier_arcade.gd`, `peintre_arcade.gd` : la salle, les bornes et leurs images. `outils/portraits_lots.gd` : refait `textures/lots.png`.

## Le Théâtre des Ailes

Huit instruments attendent sur la scène : piano, batterie, contrebasse, harpe, guitare, violon, flûte et marimba. Chaque
ami du salon prend le sien ; les habitants tiennent les autres, et laissent leur place quand on arrive.

- **Improviser** : toutes les notes proposées vont avec l'accord du moment, on ne peut pas jouer faux.
- **Jouer un morceau** : six airs (traditionnels, anciens, ou écrits pour LIFE), une partie pour chaque instrument, et des
  notes qui descendent dans quatre couloirs. On gagne quelques pièces à la fin.

Les sons sont calculés par l'atelier (`outils/luthier.gd`) : aucun enregistrement. Pour jouer ensemble malgré le réseau,
les jeux partagent la même horloge : un morceau commence à la même heure chez tous, et les notes improvisées d'un ami sont
rejouées un temps plus tard, en mesure.

- `scripts/musique/concert.gd` : qui tient quoi, quel morceau, à quelle heure (l'hôte décide). `orchestre.gd` : ce qu'on entend et ce qu'on voit.
- `morceaux.gd` : les airs et leurs parties. `instruments.gd` : la place et la caméra de chaque instrument.
- `jeu_de_notes.gd` et `ecran_concert.gd` : la partie du joueur, et son panneau.

## Le Château LIFE

Derrière le grand arc du palais : le grand hall, la salle du trône, la salle de banquet, la bibliothèque, la chambre
royale, la salle du trésor et le jardin d'hiver. On s'assoit presque partout, et l'on peut danser sur le tapis rouge.

Qui s'assoit sur le trône porte la couronne : elle descend sur sa tête, et la cour s'incline puis applaudit. Tous les amis
du salon voient le même sacre, sans rien envoyer de plus : chaque jeu sait déjà qui est assis, et où.

- `scripts/plan_chateau.gd` : toutes les mesures. `scripts/chateau.gd` : le lieu. Il ne dessine que les pièces que l'on
  aperçoit à travers les portes, c'est ce qui le garde léger.
- `scripts/cour/au_chateau.gd` : le trône et la couronne.
- `outils/chantier_chateau.gd` et `chantier_mobilier.gd` : les pièces et les meubles. `peintre_chateau.gd` : vitraux, tapis, blason, livres.
- La vue de l'intérieur, à travers la porte, est une photo : `outils/tableaux/seuil.jpg` (`shaders/seuil.gdshader`). À refaire si le
  hall ou la nef changent : `voir.gd` avec `-Taille 720x720 -Suite "chateau champ=80 <image> 0,1.7,16.9,0,1.7,0"`, puis `textures.gd` avec `seuil`.

## La Forêt de Vipéria et Psykoria

Une nuit violette, la lune, des cascades, des ruines, et un **chaudron** : on y jette trois ingrédients parmi huit, seul ou à
plusieurs, et pouf ! Tous ceux qui sont autour changent pour quelques secondes. Géant, minuscule, grenouille, vipère,
citrouille, papillon qui vole, fantôme, arc-en-ciel… Douze recettes à trouver, une par indice du grimoire.

Contre un vieux mur de la forêt, un portail mène à **Psykoria**, un petit village de maisons-champignons qui n'apparaît dans
aucun menu : c'est le seul chemin. Ajjumma y tient sa cantine (son bouillon lève tous les sorts), des psk montent la garde, et
deux arbres enlacés rendent hommage à Ajju et à Nia.

- `scripts/plan_viperia.gd`, `plan_psykoria.gd` : les mesures. `viperia.gd`, `psykoria.gd` : les lieux ; `lieu_de_nuit.gd` : ce qu'ils partagent.
- `scripts/viperia/recettes.gd` : les ingrédients, les recettes et leurs indices. **Pour ajouter une recette, c'est ici.**
- `marmite.gd` : ce que contient le chaudron et qui est ensorcelé (l'hôte décide). `envoutement.gd` et `metamorphose.gd` : ce
  qu'on voit. `au_chaudron.gd` et `ecran_chaudron.gd` : le joueur et son panneau. `au_village.gd` : la cantine.
- `outils/chantier_viperia.gd`, `chantier_psykoria.gd`, `peintre_viperia.gd`, `peintre_psykoria.gd` : le décor et les images.
- Ce que l'on aperçoit à travers les arches du lac et de la forêt sont des photos : `outils/apercus.gd` (mode d'emploi en tête du fichier).

## Modifier

- `scripts/plan.gd`, `plan_lac.gd`, `plan_arcade.gd`, `plan_theatre.gd`, `plan_chateau.gd`, `plan_viperia.gd`, `plan_psykoria.gd` : où se trouve chaque chose, dans chaque lieu.
- `scripts/lieu.gd` : ce que les lieux ont en commun ; `place.gd`, `lac.gd`, `arcade.gd`, `theatre.gd` et `chateau.gd` : le reste.
- `outils/` : l'atelier. Il peint les images (`textures.gd`) et construit le décor avec sa lumière (`batir.gd`).
  Après un changement dans le plan ou un chantier : `outils\tester.ps1 -Script res://outils/batir.gd` (`-Suite "lac"`, `"arcade"`, `"theatre"`, `"chateau"`, `"viperia"` ou `"psykoria"` pour les autres lieux).
- `outils/cycle.ps1` : refait ce qu'on demande, photographie, et compare au visuel (`-Lac`, `-Arcade`, `-Theatre`, `-Chateau`, `-Viperia`, `-Psykoria`).
- `outils/essai.gd` : essaie le jeu par parties (`ecrans`, `place`, `lac`, `peche`, `danse`, `salon`, `amis`, `relais`, et celles de l'arcade, du théâtre, du château et de la forêt, listées en tête du fichier) et compte les défauts.
- `outils/studio.gd` : photographie un personnage ou un couple seul ; `outils/mains.gd` : mesure la danse (mains, pieds).
- `outils/publier.ps1` : envoie les changements sur GitHub, qui fabrique la version des testeurs.

Un seul Godot à la fois sur ce PC : `tester.ps1` attend son tour.

Ne pas baisser la résolution 3D (`scaling_3d_scale`) pour gagner en fluidité : sur un petit PC, cela double le temps de
calcul. Le réglage « Image » du menu retire des détails à la place (`Lieu.allege`).

## Personnages

Les visages des membres de LIFE ne sont ajoutés qu'avec leur accord explicite.
Les habitants viennent de la Microsoft Rocketbox Avatar Library (licence MIT, voir `habitants/LICENCE.md`), avec d'autres tenues.
Le décor, les images, les sons et les icônes sont fabriqués par le projet.
