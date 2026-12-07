# PERE_NOEL_FINAL_v2_VRAIFINAL(3).exe — Merry CrashMas

> 24 décembre, 23:12. Le logiciel de livraison du Père Noël tourne sur le vieil ordinateur
> de Mamie Josette. Lutin_404 doit traverser 5 niveaux avant que la batterie meure.

## Lancer le jeu

1. Ouvrir **Godot 4.7.2**, cliquer sur **Importer**, choisir `project.godot`.
2. Appuyer sur **F5** : le jeu démarre sur l'écran titre.

## Contrôles

| Action | Touche |
|---|---|
| Se déplacer | Q / D ou ← → |
| Sauter (maintenir = plus haut) | Z, Espace ou ↑ |
| Descendre plus vite (en l'air) | S ou ↓ |
| Viser un objet | Souris (cadre jaune) |
| Copier l'icône / le pop-up visé | Ctrl+C (3 % de batterie) |
| Coller là où on vise | Ctrl+V (5 %) : l'aperçu en pointillés montre où |
| Déplacer une icône / un pop-up | Clic gauche maintenu, puis relâcher (3 %) |
| Petites / moyennes / grandes icônes | Molette sur une icône (2 %) : le bas reste en place, le lutin monte avec |
| Revenir 3 secondes en arrière | Ctrl+Z (8 %) |
| Supprimer (icône, spam, pop-up, chaîne de lettres) | Suppr (4 %) |
| Recommencer le niveau | R |
| Retour au menu | Échap |
| Valider (écrans de fin) | Entrée |

Se faire toucher (ou tomber dans le vide) **charge la dernière sauvegarde** : le jeu sauvegarde la partie
complète au départ du niveau et à chaque point de restauration. À la mort, tout revient comme au moment de la
sauvegarde : position, cadeaux, icônes collées, déplacées ou supprimées, ennemis, post-its, dossiers, presse-papiers
et **batterie** (moins 8 % de pénalité). Prendre un chargeur puis mourir ne rapporte donc rien.
(Au boss : pas de sauvegarde, un coup coûte simplement 8 %.)

## Les modes de jeu (menu de l'écran titre)

Au menu : Z / S (ou flèches) pour choisir, Entrée ou clic pour valider.

- **Mode Histoire** : les 5 niveaux ci-dessous, environ 10 minutes.
- **Mode Infini** : le niveau se fabrique tout seul au fur et à mesure (15 tronçons tirés au hasard, de plus en
  plus durs avec la distance). Il faut aller le plus loin possible vers la droite avant que la batterie meure.
  Les batteries (+20 %) sont de plus en plus rares, la batterie se vide de plus en plus vite et les bugs arrivent
  de plus en plus souvent. Chaque cadeau rend 3 %. Pas de point de restauration : un coup coûte 8 % et on
  réapparaît au début du tronçon. Le record (en mètres, 1 m = 1 case) est enregistré.
- **Créateur de niveaux** : on dessine sa carte case par case, puis on la joue.
  - Clic gauche : poser l'outil choisi ; clic droit : effacer.
  - Molette, touches 1 à 9 ou palette en bas : choisir l'outil (sol, icône, cadeau, ennemis, ventilateur...).
  - Z Q S D ou flèches : déplacer la vue.
  - Boutons : largeur et hauteur de la carte, bugs aléatoires oui / non, vider, recharger.
  - Entrée (ou « Tester ») : jouer la carte. Il faut un départ (L) et une sortie (E).
    À la fin (ou avec Échap), on revient dans l'éditeur.
  - La carte est enregistrée automatiquement (Ctrl+S pour le faire à la main).

## Les 5 niveaux (environ 10 minutes au total)

| # | Niveau | Nouveautés |
|---|---|---|
| 1 | **Le Bureau** | Copier-coller pour atteindre le cadeau du haut, glisser « Mon Ordi » pour monter, post-it + dossier verrouillé |
| 2 | **Photos Noël 2009** | Diaporamas mobiles, trous, fichiers corrompus, pont par copier-coller, premier antivirus, molette « Grandes icônes », premiers bugs |
| 3 | **Les mails de Mamie** | Ventilateur qui propulse, chaînes de lettres, antivirus à faire tomber, Traineau.exe verrouillé, bugs |
| 4 | **Internet Exploreur** | Murs de pop-ups, pop-ups surprises, antivirus de garde, mot de passe tout en haut, bugs |
| 5 | **La Mise à jour** (boss) | 6 boutons « Reporter » sous une pluie de .dll, antivirus et bugs |

Mécaniques :
- 🛡️ **Antivirus** : patrouille, fonce sur le lutin quand il le voit, impossible à supprimer. On lui saute dessus,
  on le bloque avec une icône, ou on supprime l'icône sous ses pieds pour le faire tomber.
- 🔑 **Post-it / dossier verrouillé** : le post-it donne un mot de passe de Mamie, qui ouvre un mur de dossiers.
- 🌀 **Ventilateur** : souffle le lutin vers le haut (S pour se laisser retomber). Une icône collée dans la colonne coupe l'air.
- 🐞 **Bugs aléatoires** (dès le niveau 2) : toutes les 9 à 13 secondes, une fenêtre d'erreur annonce un bug
  de quelques secondes (un bandeau rouge affiche le temps restant) :
  - **Ne répond pas** : l'écran blanchit, les touches arrivent avec un quart de seconde de retard ;
  - **Touches inversées** : gauche et droite sont échangées ;
  - **Ça glisse** : le bureau devient une patinoire ;
  - **Overclocking** : le lutin va beaucoup trop vite ;
  - **Gravité : Lune** : on saute presque deux fois plus haut (à exploiter !) ;
  - **Espace coincée** : le lutin saute tout seul ;
  - **Luminosité 5 %** : tout est noir sauf autour du lutin.
- 🧱 Les icônes servent aussi de **bouclier** : les mails et les .dll s'écrasent dessus.

Objets communs : 💾 point de restauration (checkpoint), 🔋 chargeur (+25 %), 📝 bloc-notes (conseils).

## Structure

```
project.godot                  Config, touches, GameState en autoload, démarre sur le titre
scripts/
  niveaux.gd                   LES 5 NIVEAUX, dessinés en texte (légende en haut du fichier)
  infini.gd                    Tronçons du mode infini et réglages de difficulté
  pixel_art.gd                 Transforme des dessins en texte en textures (+ palette)
  art.gd                       Tous les dessins : lutin, icônes, cadeau, spam, dll...
  autoload/game_state.gd       Batterie, progression, statistiques de la partie
scenes/
  menu/titre.*                 Écran titre (faux démarrage) + menu des modes de jeu
  editeur/                     Créateur de niveaux
  levels/niveau.*              Scène de niveau générique : construit la carte, caméra, pouvoirs
  player/lutin.*               Déplacement, saut, correction de coin, Ctrl+Z, animations
  objets/                      Icône, cadeau, sortie, plateforme mobile, pop-up,
                               fichier corrompu, bonus (chargeur / checkpoint / note),
                               post-it, dossier verrouillé, ventilateur
  ennemis/                     Spam, chaîne de lettres, projectiles, antivirus
  boss/                        Mise à jour + boutons « Reporter »
  ui/                          HUD, cadre de sélection, effet de corruption (CRT)
shaders/corruption.gdshader    Glitch : bandes décalées, couleurs séparées, balayage
tests/                         Tests automatiques
```

## Modifier ou créer un niveau

Tout se passe dans `scripts/niveaux.gd`. Chaque niveau a une `carte` où **un caractère = une case
de 32 px** (`=` sol, `#` icône, `c` cadeau, `L` départ, `E` sortie... voir la légende en haut du fichier).
Toutes les lignes d'une carte doivent avoir la même longueur (Godot affiche une erreur sinon).

Règles de saut pour dessiner des niveaux faisables :
- monter de 2 cases : OK si la plateforme est collée ou à 1 case d'écart ;
- à la même hauteur : on saute au maximum un trou de 2 cases (3 cases = impossible sans copier-coller).
- ventilateur : le lutin flotte juste au-dessus du haut de la colonne ; une plateforme à cette hauteur, juste à côté, est atteignable.

## Tests automatiques

Depuis le dossier du projet (adapter le chemin de Godot) :

```
Godot_v4.7.2-stable_win64_console.exe --path . --script res://tests/test_runner.gd
Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_clavier.gd
```

`test_runner.gd` vérifie (94 tests) : les sauts avec de vrais appuis clavier, la construction
des 5 niveaux, chaque pouvoir (dont glisser-déposer et molette), l'antivirus, les mots de passe,
le ventilateur, chaque bug aléatoire, la sauvegarde au checkpoint, le menu, le mode infini,
le créateur de niveaux, les dangers, le boss, les écrans de fin et le titre.
Il enregistre des captures dans `tests/captures/`, dont une vue d'ensemble de chaque niveau.

## Idées pour la suite

1. Sons : bips façon haut-parleur de PC, « ding » d'erreur, *Vive le vent* qui déraille.
2. Faux crash : un écran d'erreur crédible que le lutin déchire.
3. Remplacer les dessins de `art.gd` par de vrais sprites PNG.
4. Sortie du jeu sur le vrai bureau du joueur (nœud `Window`) pour la fin.
