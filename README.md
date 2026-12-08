# Merry CrashMas

Un jeu de plateforme en pixel art, réalisé en Game Jam en TEC 3. Le logiciel de livraison du Père Noël tourne sur le vieil ordinateur de Mamie Josette : Lutin_404 doit traverser les niveaux avant que la batterie ne meure.

## Auteurs

- Titouan GASSIER
- Kyllian GARCIA
- Julien (nom de famille à compléter)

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

## Modes de jeu

Dans le menu, Z / S (ou flèches) pour choisir, Entrée ou clic pour valider.

- **Histoire** : les 5 niveaux ci-dessous, une dizaine de minutes.
- **Infini** : le niveau se construit au fur et à mesure, avec des tronçons tirés au hasard. Plus on va loin, plus c'est dur : les chargeurs (+20 %) se font rares, la batterie se vide plus vite et les bugs arrivent plus souvent. Chaque cadeau rend 3 %. Pas de point de restauration : un coup coûte 8 % et on repart au début du tronçon. Le record (en mètres) est enregistré. Les tronçons créés dans l'éditeur peuvent y apparaître.
- **Créateur de niveaux** : on dessine sa carte case par case, puis on la teste.

### Créateur de niveaux

- Clic gauche : poser l'outil ; clic droit : effacer.
- Molette, touches 1 à 9 ou palette du bas : changer d'outil.
- ZQSD ou flèches : déplacer la vue.
- Boutons du haut : largeur, hauteur, bugs aléatoires oui / non, vider, recharger.
- Entrée ou « Tester » : jouer la carte. Il faut un départ (L) et une sortie (E). À la fin (ou avec Échap), on revient dans l'éditeur.
- Ctrl+S : enregistrer la carte.

### Tronçons pour le mode infini

Le bouton **Mode tronçon** dessine un tronçon de 16 x 11 cases. La ligne du bas doit être du sol entier, les deux premières colonnes restent vides, et il n'y a ni départ ni sortie.

- Ctrl+S ouvre une fenêtre pour donner un nom. Si le nom existe déjà, le tronçon existant est remplacé.
- Le bouton **Tronçons** ouvre la liste (20 maximum) : cocher pour activer un tronçon dans le mode infini, **Modifier** pour le reprendre dans l'éditeur (le nom d'origine est proposé à la sauvegarde), **Supprimer**, et **Nouveau** pour repartir d'une feuille vierge.

## Les 5 niveaux

| # | Niveau | Nouveautés |
|---|---|---|
| 1 | **Le Bureau** | Copier-coller pour atteindre le cadeau du haut, glisser « Mon Ordi » pour monter, post-it + dossier verrouillé |
| 2 | **Photos Noël 2009** | Diaporamas mobiles, trous, fichiers corrompus, pont par copier-coller, premier antivirus, molette « Grandes icônes », premiers bugs |
| 3 | **Les mails de Mamie** | Ventilateur qui propulse, chaînes de lettres, antivirus à faire tomber, Traineau.exe verrouillé, bugs |
| 4 | **Internet Exploreur** | Murs de pop-ups, pop-ups surprises, antivirus de garde, mot de passe tout en haut, bugs |
| 5 | **La Mise à jour** (boss) | 6 boutons « Reporter » sous une pluie de .dll, antivirus et bugs |

### Mécaniques

- **Antivirus** : il patrouille et fonce sur le lutin quand il le voit. Impossible à supprimer. On peut lui sauter dessus, le bloquer avec une icône, ou supprimer l'icône sous ses pieds pour le faire tomber.
- **Post-it et dossier verrouillé** : le post-it donne un mot de passe de Mamie, qui ouvre un mur de dossiers.
- **Ventilateur** : souffle le lutin vers le haut (S pour se laisser retomber). Une icône collée dans la colonne coupe l'air.
- **Bugs aléatoires** (dès le niveau 2) : toutes les 9 à 13 secondes, une fenêtre d'erreur annonce un bug de quelques secondes, avec un bandeau rouge qui affiche le temps restant :
  - Ne répond pas : l'écran blanchit, les touches arrivent avec un quart de seconde de retard.
  - Touches inversées : gauche et droite sont échangées.
  - Ça glisse : le bureau devient une patinoire.
  - Overclocking : le lutin va beaucoup trop vite.
  - Gravité : Lune : on saute presque deux fois plus haut, à exploiter.
  - Espace coincée : le lutin saute tout seul.
  - Luminosité 5 % : tout est noir sauf autour du lutin.
- Les icônes servent aussi de bouclier : les mails et les .dll s'écrasent dessus.

Objets : point de restauration (checkpoint), chargeur (+25 %), bloc-notes (conseils).

## Structure

```
project.godot                  Configuration, touches, autoloads
scripts/
  niveaux.gd                   Les 5 niveaux, dessinés en texte (légende en haut du fichier)
  infini.gd                    Tronçons du mode infini et réglages de difficulté
  troncons_perso.gd            Tronçons créés dans l'éditeur (sauvegarde, validation)
  pixel_art.gd                 Transforme des dessins en texte en textures
  art.gd                       Dessins : lutin, icônes, cadeau, spam, dll...
  autoload/game_state.gd       Batterie, progression, statistiques
scenes/
  menu/titre.*                 Écran titre et menu des modes
  editeur/                     Créateur de niveaux et tronçons
  levels/niveau.*              Scène de niveau générique
  player/lutin.*               Déplacement, saut, Ctrl+Z, animations
  objets/                      Icône, cadeau, sortie, plateforme, pop-up, bonus...
  ennemis/                     Spam, chaîne de lettres, projectiles, antivirus
  boss/                        Mise à jour et boutons « Reporter »
  ui/                          HUD, cadre de sélection, effet CRT
shaders/corruption.gdshader    Effet de glitch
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

## Tests

Depuis le dossier du projet, avec le binaire de Godot :

```
godot --path . --script res://tests/test_runner.gd
godot --headless --path . --script res://tests/test_clavier.gd
```

`test_runner.gd` couvre les niveaux, les pouvoirs, les bugs, la sauvegarde, les menus, le mode infini et l'éditeur. Il écrit aussi des captures dans `tests/captures/`.

## Idées pour la suite

- Sons : bips façon haut-parleur, « ding » d'erreur, *Vive le vent* qui déraille.
- Faux crash : un écran d'erreur crédible que le lutin déchire.
- Vrais sprites PNG à la place des dessins de `art.gd`.
- Sortie vers le vrai bureau du joueur (nœud `Window`) pour la fin.
