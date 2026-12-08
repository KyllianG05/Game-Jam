class_name Niveaux
extends RefCounted
## Les 5 niveaux du jeu, dessinés en texte. Une case = 32 x 32 pixels.
##
## Légende des cartes :
##   .  vide                       =  sol (solide)
##   -  barre d'outils (on la traverse par en dessous)
##   #  icône (plateforme copiable / supprimable / déplaçable / redimensionnable, noms dans "icones")
##   c  cadeau                     E  Traineau.exe (sortie)
##   L  départ du lutin            C  point de restauration (checkpoint)
##   s  spam (petite patrouille)   S  spam (grande patrouille)
##   x  fichier corrompu (danger)  b  chargeur (+25 % batterie)
##   m  plateforme mobile (va-et-vient horizontal)
##   v  plateforme mobile (monte et descend)
##   P  pop-up 3 x 2 cases (la lettre = coin en haut à gauche)
##   k  chaîne de lettres (tire des mails)
##   n  bloc-notes (affiche le texte suivant de "notes")
##   r  emplacement d'un bouton « Reporter » (niveau boss)
##   A  antivirus (patrouille, fonce sur le lutin, impossible à supprimer)
##   K  post-it avec un mot de passe (ouvre un dossier verrouillé)
##   D  dossier verrouillé (mur ; les cases D collées s'ouvrent ensemble)
##   @  icône secrète : la copier débloque une console (barre des tâches)
##   f  ventilateur (souffle sur 5 cases)   F  gros ventilateur (8 cases)
##   Z  déclencheur secret (sol plein, invisible au bord gauche) : le toucher ouvre une scène cachée
##
## Options d'un niveau : "bugs": [...] => bugs aléatoires qui se déclenchent régulièrement :
##   "lag" (touches en retard), "inverse" (gauche/droite inversées), "glace" (ça glisse),
##   "turbo" (trop rapide), "lune" (gravité basse), "espace" (saut automatique), "sombre" (écran noir).
##
## Règles de saut (pour dessiner des niveaux faisables) :
##   - monter de 2 cases : OK si la plateforme est collée ou à 1 case d'écart
##   - même hauteur : on saute au maximum un trou de 2 cases
##   - ventilateur : le lutin flotte au sommet de la colonne d'air ; une plateforme
##     posée à cette hauteur, juste à côté, est atteignable

const LISTE := [
	{
		"titre": "Le Bureau",
		"sous_titre": "Mamie a laissé l'ordinateur allumé. Grave erreur.",
		"intro": "Ramasse les cadeaux, puis rejoins Traineau.exe avant que la batterie lâche !",
		"texte_fond": "★ JOYEUX NOËL 2009 ★",
		"couleurs_fond": [Color(0.05, 0.24, 0.17), Color(0.10, 0.42, 0.26)],
		"decharge": 0.8,
		"icones": [
			["Mails Mamie", "mail"], ["Photos Noël 2009", "dossier"], ["Corbeille", "corbeille"],
			["Internet Exploreur", "internet"], ["Jeux", "dossier"], ["Mon Ordi", "ordi"],
		],
		"notes": [
			"Le cadeau tout en haut ? Vise une icône, Ctrl+C, puis vise le vide et Ctrl+V : tu te fabriques une marche !",
			"Traineau.exe est dans un dossier verrouillé. Le mot de passe est sur un post-it, là-haut. Mon Ordi est trop bas ? Clic maintenu dessus et glisse-le plus haut !",
		],
		"carte": [
			"................c........D....",
			".........................D....",
			".........................D....",
			".........................D....",
			"........c......#.......K.D....",
			"........#..............==D....",
			"......c......#...........D....",
			"......#....#.............D....",
			".L.n........s.....nc#....D.cE.",
			"Z===========..================",
		],
	},
	{
		"titre": "Photos Noël 2009",
		"sous_titre": "247 photos floues. Dont 200 de Tonton Gérard.",
		"intro": "Le diaporama de Noël 2009. Attention aux fichiers corrompus et à l'antivirus !",
		"texte_fond": "★ PHOTOS NOËL 2009 ★",
		"couleurs_fond": [Color(0.30, 0.08, 0.14), Color(0.50, 0.16, 0.22)],
		"decharge": 0.8,
		"bugs": ["inverse", "glace", "espace"],
		"icones": [
			["Tonton Gérard.jpg", "photo"], ["IMG_0001.jpg", "photo"], ["Mamie floue.jpg", "photo"],
			["Chat en bonnet.jpg", "photo"], ["Sapin penché.jpg", "photo"], ["Repas (37).jpg", "photo"],
			["Dinde ratée.jpg", "photo"], ["Selfie à l'envers.jpg", "photo"], ["Pouce devant.jpg", "photo"],
			["Pull moche.jpg", "photo"], ["Photo de groupe.jpg", "photo"],
		],
		"notes": [
			"Les photos de Tonton Gérard servent de plateformes. Pour une fois qu'elles servent à quelque chose.",
			"Trou trop large ? Ctrl+C sur une photo, puis Ctrl+V au bord du trou pour le raccourcir. Tonton fera un très bon pont.",
			"L'antivirus te prend pour un virus. Saute-lui par-dessus ou bloque-le avec une icône. Plus loin : molette sur une photo = « Grandes icônes ». Le bas ne bouge pas, ça fait une marche !",
		],
		"carte": [
			"............................................................",
			"............................................................",
			"..............................c.............................",
			"............................................................",
			"............................#.................c.b...........",
			"............................................#####.........c.",
			"......c...................#..............................==.",
			"......#........c............................................",
			"....#...................#.............c.....................",
			".L.n.........m........x....xx..Cn.s.......v....A..n....#..E.",
			"=============.....==================...=============..======",
		],
	},
	{
		"titre": "Les mails de Mamie",
		"sous_titre": "2 847 messages non lus. Dont 2 846 chaînes de lettres.",
		"intro": "Le ventilateur du PC va te propulser. Grimpe jusqu'à Traineau.exe... il est verrouillé !",
		"texte_fond": "★ LETTRES AU PÈRE NOËL (2847) ★",
		"couleurs_fond": [Color(0.04, 0.11, 0.26), Color(0.09, 0.28, 0.46)],
		"decharge": 0.8,
		"bugs": ["lag", "inverse", "lune", "glace", "sombre"],
		"icones": [
			["RE: RE: TR: Blague", "mail"], ["Recette bûche", "mail"],
			["Diaporama chats.pps", "mail"], ["Facture Internet", "mail"],
		],
		"notes": [
			"Traineau.exe est verrouillé : le post-it est juste à droite. Et l'antivirus ? Supprime l'icône sous ses pieds !",
		],
		"carte": [
			"..........D.........",
			"..........D.........",
			".........ED.........",
			"........----........",
			"..............c.....",
			"............-----...",
			"...................k",
			"......------........",
			"....................",
			"..----..............",
			".......C............",
			"......-----.........",
			"k............n....K.",
			"...........-----.--.",
			"........cA..........",
			".....@.####.........",
			"...b................",
			"...----.............",
			"..................ck",
			"........----....---.",
			"..............c.....",
			"............-----...",
			"k.........C.........",
			"......-----....---..",
			"....................",
			".-----..............",
			"......c.............",
			".....----...........",
			"...................k",
			"....................",
			".L............c...F.",
			"====================",
		],
	},
	{
		"titre": "Internet Exploreur",
		"sous_titre": "Page en cours de chargement depuis 2009...",
		"intro": "Des pop-ups partout ! Supprime-les (Suppr), copie-les ou déplace-les à la souris.",
		"texte_fond": "★ PÔLE NORD INTROUVABLE ★",
		"couleurs_fond": [Color(0.08, 0.15, 0.22), Color(0.16, 0.30, 0.38)],
		"decharge": 0.8,
		"popups_surprise": true,
		"bugs": ["lag", "inverse", "turbo", "espace", "sombre", "glace"],
		"icones": [
			["www.cadeaux-gratuits.fr", "internet"], ["Jeux flash", "internet"],
			["Météo", "internet"], ["Favoris (0)", "internet"],
		],
		"notes": [
			"Un antivirus garde le chemin, Traineau.exe est verrouillé et le mot de passe est tout en haut. Bonne chance.",
		],
		"carte": [
			"..................................................",
			"..................................................",
			"..................................................",
			"..................................................",
			"..................................................",
			"..................................................",
			"........................................cK........",
			"........................................--........",
			".......................................b....======",
			"......................................--......D...",
			"........c....c..............c.................D...",
			".......--...P...............--......--....P...D...",
			"....................S....--........c..........D...",
			".....--.....P.........--..........P.......P...D...",
			".L.n..#..........A............C.#.....x......cD.E.",
			"======================......======================",
		],
	},
	{
		"titre": "La Mise à jour",
		"sous_titre": "« Ne pas éteindre l'ordinateur. » Le boss final.",
		"intro": "Touche 6 boutons « Reporter » avant que la mise à jour atteigne 100 % ! Les icônes te protègent des .dll.",
		"texte_fond": ":(  23:59",
		"couleurs_fond": [Color(0.16, 0.06, 0.24), Color(0.06, 0.22, 0.48)],
		"decharge": 0.65,
		"boss": true,
		"bugs": ["lag", "inverse", "lune", "glace", "espace"],
		"icones": [
			["KB4578.dll", "fichier"], ["Mise à jour (1)", "fichier"], ["Pilote imprimante", "fichier"],
			["Antivirus expiré", "fichier"], ["Barre d'outils", "fichier"], ["Rapport d'erreur", "fichier"],
		],
		"notes": [],
		"carte": [
			"....................",
			"....................",
			"....................",
			".......r....r.......",
			"......###..###......",
			"....r.........r.....",
			"....##........##....",
			"..r......r.......r..",
			".###....####....###.",
			".L.........r...A....",
			"====================",
		],
	},
]


static func nombre() -> int:
	return LISTE.size()


static func donnees(index: int) -> Dictionary:
	return LISTE[clampi(index, 0, LISTE.size() - 1)].duplicate(true)
