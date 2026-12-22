# LIFE — Grande Place

Le deuxième jeu de LIFE : un seul lieu, la Grande Place au coucher du soleil, d'après `reference/visuel.webp`.
Il est séparé de `life-jeu` : seuls les modèles 3D des personnages en viennent.

![En haut le visuel, en bas le jeu](reference/comparaison.jpg)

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

Le personnage se choisit à l'entrée, et se change dans le menu en haut à droite.
Le jeu à plusieurs et la voix n'existent pas encore.

## Modifier

- `scripts/plan.gd` : où se trouve chaque chose sur la place.
- `outils/` : l'atelier. Il peint les images (`textures.gd`) et construit le décor avec sa lumière (`batir.gd`).
  Après un changement dans le plan ou un chantier : `outils\tester.ps1 -Script res://outils/batir.gd`.
- `outils/cycle.ps1` : refait ce qu'on demande, photographie, et compare au visuel.
- `outils/essai.gd` : essaie tout le jeu et compte les fautes.
- `outils/publier.ps1` : envoie les changements sur GitHub, qui fabrique la version des testeurs.

Un seul Godot à la fois sur ce PC : `tester.ps1` attend son tour.

## Personnages

Les visages des membres de LIFE ne sont ajoutés qu'avec leur accord explicite.
Les passants viennent des personnages animés de Quaternius (CC0, domaine public), avec d'autres tenues.
Le décor, les images, les sons et les icônes sont fabriqués par le projet.
