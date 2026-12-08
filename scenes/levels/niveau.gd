extends Node2D
## Scène de niveau générique.
##
## 1. Lit les données du niveau en cours (scripts/niveaux.gd).
## 2. Construit le niveau case par case à partir de la carte en texte.
## 3. Gère la caméra, les pouvoirs à la souris (Ctrl+C/V, Ctrl+Z, Suppr),
##    les cadeaux, les dangers, la sortie et les écrans de fin.

const T := 32  # taille d'une case, en pixels

const SCENE_ICONE := preload("res://scenes/objets/icone_bureau.tscn")
const SCENE_CADEAU := preload("res://scenes/objets/cadeau.tscn")
const SCENE_SORTIE := preload("res://scenes/objets/sortie.tscn")
const SCENE_PLATEFORME := preload("res://scenes/objets/plateforme_mobile.tscn")
const SCENE_POPUP := preload("res://scenes/objets/popup.tscn")
const SCENE_CORROMPU := preload("res://scenes/objets/fichier_corrompu.tscn")
const SCENE_BONUS := preload("res://scenes/objets/bonus.tscn")
const SCENE_SPAM := preload("res://scenes/ennemis/spam.tscn")
const SCENE_CHAINE := preload("res://scenes/ennemis/chaine_lettres.tscn")
const SCENE_BOUTON := preload("res://scenes/boss/bouton_reporter.tscn")
const SCENE_BOSS := preload("res://scenes/boss/mise_a_jour.tscn")
const SCRIPT_ANTIVIRUS := preload("res://scenes/ennemis/antivirus.gd")
const SCRIPT_MOT_DE_PASSE := preload("res://scenes/objets/mot_de_passe.gd")
const SCRIPT_DOSSIER := preload("res://scenes/objets/dossier_verrouille.gd")
const SCRIPT_VENTILATEUR := preload("res://scenes/objets/ventilateur.gd")

## Batterie perdue quand le lutin est touché.
const DEGATS := 8.0
## Bugs aléatoires : un bug toutes les 9 à 13 secondes (après la fin du précédent).
const BUG_INTERVALLE := 9.0
const LAG_RETARD := 0.25
## Secondes de répit ajoutées après une réparation par la console.
const IMMUNITE_REPARATION := 6.0
## nom => [durée en secondes, titre de la fenêtre d'erreur, message]
const BUGS := {
	"lag": [4.0, "Ne répond pas", "PERE_NOEL_FINAL.exe ne répond pas. Les touches arrivent en retard..."],
	"inverse": [6.0, "Touches inversées", "Pilote clavier corrompu : gauche et droite sont inversées !"],
	"glace": [7.0, "Ça glisse", "Souris à boule encrassée : le bureau est devenu une patinoire !"],
	"turbo": [6.0, "Overclocking", "Overclocking accidentel : le lutin va BEAUCOUP trop vite !"],
	"lune": [7.0, "Gravité : Lune", "Pilote de gravité introuvable. Gravité réglée sur : Lune."],
	"espace": [5.0, "Espace coincée", "Touche Espace coincée (Mamie a renversé son chocolat chaud) !"],
	"sombre": [7.0, "Luminosité 5 %", "Économie d'énergie : luminosité réglée à 5 %. On n'y voit rien !"],
}

const MESSAGES_SPAM := [
	"VOUS AVEZ GAGNÉ UN RENNE ! Cliquez ici.",
	"Un prince nigérian veut vous offrir des cadeaux.",
	"Votre traîneau a un virus. Appelez le 0800 RENNE.",
	"Mamie, j'ai changé de numéro. Envoie des cookies.",
]

@onready var objets: Node2D = $Objets
@onready var lutin: CharacterBody2D = $Lutin
@onready var camera: Camera2D = $Camera
@onready var selection: Node2D = $Selection
@onready var hud: CanvasLayer = $HUD
@onready var fond_degrade: TextureRect = $Fond/Degrade
@onready var fond_texte: Label = $Fond/Texte
@onready var fond_anime: Control = $Fond/FondAnime

var donnees: Dictionary
var largeur := 0.0
var hauteur := 0.0
var boss: Node = null

## Pour les tests automatiques : si défini, remplace la position de la souris.
var souris_test: Variant = null
## Pour les tests : la caméra ne suit plus le lutin.
var camera_libre := false

# "jeu", "fin_niveau", "fin_jeu", "defaite" ou "secret" (fosse secrète)
var _etat := "jeu"
var _presse_papier: Node2D = null
var _cible: Node2D = null
## Cible verrouillée au clic droit (utilisée par la console).
var _verrou: Node2D = null
var _boutons: Array = []
var _cadeaux_total := 0
var _cadeaux_ramasses := 0
var _corbeille := 0
var _plantages := 0
var _temps := 0.0
var _delai_msg_sortie := 0.0
var _timer_popup := 14.0
var _moment_fin := 0
var _mots_de_passe: Array = []
var _delai_msg_dossier := 0.0
## Objet en train d'être déplacé à la souris (glisser-déposer).
var _glisse: Node2D = null
var _glisse_origine := Vector2.ZERO
## Bug aléatoire en cours ("" = aucun), temps restant, et temps avant le prochain.
var bug_actuel := ""
var _bug_restant := 0.0
var _timer_bug := 8.0
var _dernier_bug := ""
## Sauvegarde prise au départ et à chaque point de restauration : à la mort,
## tout ce qui a été fait depuis est annulé (cadeaux, icônes collées, suppressions...).
var _sauvegarde: Dictionary = {}
var _depart_niveau := Vector2.ZERO
var _i_icone := 0
var _i_note := 0
var _mur_gauche: StaticBody2D = null
## Mode infini : largeur déjà construite (en cases), distance max (en mètres), début du tronçon.
var _cases_construites := 0
var distance_infini := 0
var _x_depart_infini := 0.0
## Copies collées : [objet, instant (_temps)]. Sert à les retirer en cas d'annulation.
var _collages: Array = []


func _ready() -> void:
	add_to_group("niveau")
	if GameState.niveau_test != null:
		donnees = GameState.niveau_test
	else:
		donnees = Niveaux.donnees(GameState.niveau_actuel)
	GameState.reinitialiser(donnees.get("decharge", 0.5))
	GameState.batterie_vide.connect(_sur_batterie_vide)

	_construire()
	_preparer_fond()
	_preparer_camera()
	if donnees.get("infini", false) or GameState.mode == "histoire":
		_jouer_musique()

	hud.maj_infos("", 0)
	hud.commande_soumise.connect(_sur_commande)
	hud.console_basculee.connect(_sur_console_basculee)
	if GameState.console_debloquee and GameState.mode == "histoire":
		hud.activer_console()
	_maj_objectif()
	hud.temps_affiche = GameState.temps_total
	if donnees.get("infini", false) or GameState.mode == "perso":
		hud.preparer_libre(donnees["titre"], donnees.get("sous_titre", ""))
	else:
		hud.preparer(GameState.niveau_actuel + 1, Niveaux.nombre(), donnees["titre"], donnees.get("sous_titre", ""))
	if donnees.get("infini", false):
		_demarrer_infini()
	if boss != null:
		hud.masquer_aide(0.0)
	elif GameState.niveau_actuel > 0:
		hud.masquer_aide(15.0)
	get_tree().create_timer(3.2).timeout.connect(_apres_carte_titre)
	lutin.tombe.connect(_sur_chute)
	# Sauvegarde du départ, une fois que tous les objets sont prêts.
	_sauvegarder.call_deferred()


func _apres_carte_titre() -> void:
	if _etat != "jeu":
		return
	hud.afficher_message(donnees.get("intro", ""), 5.0)
	if boss != null:
		boss.demarrer(_boutons)


func _exit_tree() -> void:
	_liberer_sauvegarde()
	if _presse_papier != null:
		_presse_papier.free()


func _jouer_musique() -> void:
	var lecteur := AudioStreamPlayer.new()
	var musique: AudioStreamMP3 = load("res://assets/sons/dominic251-city-468656.mp3")
	musique.loop = true
	lecteur.stream = musique
	add_child(lecteur)
	lecteur.play()


# --- Construction du niveau -------------------------------------------------

func _construire() -> void:
	var carte: Array = donnees["carte"]
	largeur = (carte[0] as String).length() * T
	hauteur = carte.size() * T

	if donnees.get("boss", false):
		boss = SCENE_BOSS.instantiate()
		objets.add_child(boss)

	_construire_carte(carte, 0)

	lutin.limite_chute = hauteur + 80.0
	# Murs invisibles à gauche et à droite : on ne sort pas de l'écran.
	# (Mode infini : seulement à gauche, et il avance avec le niveau.)
	for x in ([-16.0] if donnees.get("infini", false) else [-16.0, largeur + 16.0]):
		var mur := StaticBody2D.new()
		mur.add_to_group("decor")
		var forme := RectangleShape2D.new()
		forme.size = Vector2(32, hauteur + 600.0)
		var collision := CollisionShape2D.new()
		collision.shape = forme
		mur.add_child(collision)
		mur.position = Vector2(x, hauteur / 2.0 - 300.0)
		objets.add_child(mur)
		if _mur_gauche == null:
			_mur_gauche = mur


## Construit une carte en texte, décalée de `decalage` colonnes vers la droite.
func _construire_carte(carte: Array, decalage: int) -> void:
	var colonnes := (carte[0] as String).length()
	var icones: Array = donnees.get("icones", [])
	var notes: Array = donnees.get("notes", [])

	for r in carte.size():
		var ligne: String = carte[r]
		if ligne.length() != colonnes:
			push_error("Niveau « %s » : la ligne %d fait %d caractères au lieu de %d." % [donnees["titre"], r, ligne.length(), colonnes])
		var c := 0
		while c < ligne.length():
			var ch := ligne[c]
			var coin := Vector2((c + decalage) * T, r * T)
			var centre := coin + Vector2(T / 2.0, T / 2.0)
			var pieds := Vector2(centre.x, (r + 1) * T)
			match ch:
				"=", "-":
					var debut := c
					while c + 1 < ligne.length() and ligne[c + 1] == ch:
						c += 1
					_creer_barre(ch == "-", Vector2((debut + decalage) * T, r * T), c - debut + 1)
				"#":
					var icone := SCENE_ICONE.instantiate()
					if not icones.is_empty():
						var info: Array = icones[_i_icone % icones.size()]
						icone.nom = info[0]
						icone.type = info[1]
					_i_icone += 1
					_placer(icone, centre)
					# Icônes collées les unes aux autres : on cache les noms pour qu'ils ne se chevauchent pas.
					var voisin_gauche := c > 0 and ligne[c - 1] == "#"
					var voisin_droite := c + 1 < ligne.length() and ligne[c + 1] == "#"
					if voisin_gauche or voisin_droite:
						icone.get_node("Label").visible = false
				"@":
					var secret := SCENE_ICONE.instantiate()
					secret.nom = "Ne_pas_ouvrir.exe"
					secret.type = "fichier"
					secret.secret = true
					_placer(secret, centre)
				"c":
					var cadeau := _placer(SCENE_CADEAU.instantiate(), centre)
					cadeau.ramasse.connect(_sur_cadeau_ramasse)
					_cadeaux_total += 1
				"s", "S":
					var spam := SCENE_SPAM.instantiate()
					spam.distance = 40.0 if ch == "s" else 90.0
					_placer(spam, Vector2(centre.x, pieds.y - 12.0))
					spam.touche_lutin.connect(_sur_spam_touche)
				"x":
					_placer(SCENE_CORROMPU.instantiate(), centre)
				"m", "v":
					var plateforme := SCENE_PLATEFORME.instantiate()
					plateforme.deplacement = Vector2(3 * T, 0) if ch == "m" else Vector2(0, -4 * T)
					_placer(plateforme, coin + Vector2(T / 2.0, 6.0))
				"P":
					_placer(SCENE_POPUP.instantiate(), coin + Vector2(48.0, 32.0))
				"k":
					_placer(SCENE_CHAINE.instantiate(), centre)
				"Z":
					_creer_barre(false, coin, 1)
					_creer_declencheur_secret(coin)
				"b", "C", "n":
					var bonus := SCENE_BONUS.instantiate()
					bonus.genre = {"b": "chargeur", "C": "restauration", "n": "note"}[ch]
					if ch == "n":
						bonus.texte = notes[_i_note] if _i_note < notes.size() else "Note de Mamie : « Joyeux Noël ! »"
						_i_note += 1
					_placer(bonus, centre)
				"A":
					_placer(SCRIPT_ANTIVIRUS.new(), Vector2(centre.x, pieds.y - 14.0))
				"K":
					_placer(SCRIPT_MOT_DE_PASSE.new(), centre)
				"D":
					_placer(SCRIPT_DOSSIER.new(), centre)
				"f", "F":
					var ventilateur := SCRIPT_VENTILATEUR.new()
					ventilateur.cases = 5 if ch == "f" else 8
					_placer(ventilateur, pieds)
				"r":
					var bouton := _placer(SCENE_BOUTON.instantiate(), Vector2(centre.x, pieds.y - 10.0))
					_boutons.append(bouton)
				"L":
					lutin.global_position = pieds
					lutin.definir_point_depart(pieds)
					_depart_niveau = pieds
				"E":
					var sortie := _placer(SCENE_SORTIE.instantiate(), centre)
					sortie.lutin_arrive.connect(_sur_sortie)
				".":
					pass
				_:
					push_warning("Caractère inconnu « %s » dans la carte (ligne %d, colonne %d)." % [ch, r, c])
			c += 1


func _placer(noeud: Node2D, position_noeud: Vector2) -> Node2D:
	noeud.position = position_noeud
	objets.add_child(noeud)
	return noeud


## Déclencheur secret (Z) : invisible, collé au mur gauche ; le lutin qui le touche ouvre une scène cachée.
func _creer_declencheur_secret(coin: Vector2) -> void:
	var zone := Area2D.new()
	zone.position = coin + Vector2(0.0, -T)
	var forme := RectangleShape2D.new()
	forme.size = Vector2(12, 3 * T)
	var collision := CollisionShape2D.new()
	collision.shape = forme
	zone.add_child(collision)
	zone.body_entered.connect(_sur_fosse_secrete)
	objets.add_child(zone)


func _sur_fosse_secrete(corps: Node2D) -> void:
	if _etat != "jeu" or not corps.is_in_group("joueur"):
		return
	_etat = "secret"
	GameState.lancer_secret_enfants()


## Crée un morceau de sol enneigé (=) ou une barre sucre d'orge traversable (-) de n cases.
func _creer_barre(traversable: bool, coin: Vector2, n: int) -> void:
	var corps := StaticBody2D.new()
	corps.position = coin
	corps.add_to_group("decor")
	if traversable:
		corps.set_meta("traversable", true)
	var forme := RectangleShape2D.new()
	var collision := CollisionShape2D.new()
	var l := float(n * T)
	if traversable:
		forme.size = Vector2(l, 8)
		collision.position = Vector2(l / 2.0, 4)
		collision.one_way_collision = true
	else:
		forme.size = Vector2(l, T)
		collision.position = Vector2(l / 2.0, T / 2.0)
	var visuel := _DecorNoelBarre.new()
	visuel.traversable = traversable
	visuel.cases = n
	visuel.graine = int(coin.x * 0.13 + coin.y * 0.07)
	corps.add_child(visuel)
	collision.shape = forme
	corps.add_child(collision)
	objets.add_child(corps)


class _DecorNoelBarre extends Node2D:
	const AMPOULES := [
		Color(1.0, 0.22, 0.22),
		Color(1.0, 0.86, 0.25),
		Color(0.25, 0.92, 0.42),
		Color(0.38, 0.85, 1.0),
	]
	var traversable := false
	var cases := 1
	var graine := 0

	func _process(_delta: float) -> void:
		if not traversable:
			queue_redraw()

	func _draw() -> void:
		var l := float(cases * T)
		if traversable:
			# Barre sucre d'orge (rouge & blanc) coiffée d'un filet de neige et de houx.
			draw_rect(Rect2(0, 1, l, 7), Color(0.78, 0.14, 0.17))
			var pas := 8
			for x in range(0, int(l), pas * 2):
				var w := minf(float(pas), l - float(x))
				draw_rect(Rect2(x, 1, w, 7), Color(0.96, 0.95, 0.92))
			draw_rect(Rect2(0, 0, l, 2), Color(0.97, 0.99, 1.0))
			draw_rect(Rect2(0, 7, l, 1), Color(0.40, 0.08, 0.10))
			# Petites baies de houx aux extrémités
			draw_circle(Vector2(4, 4), 2.0, Color(0.15, 0.58, 0.24))
			draw_circle(Vector2(6, 4), 1.5, Color(0.92, 0.15, 0.18))
			if l >= 32.0:
				draw_circle(Vector2(l - 4, 4), 2.0, Color(0.15, 0.58, 0.24))
				draw_circle(Vector2(l - 6, 4), 1.5, Color(0.92, 0.15, 0.18))
			return

		# Sol de Noël : base boisée / brique chaude + frise sapin + manteau de neige + guirlande lumineuse.
		draw_rect(Rect2(0, 0, l, T), Color(0.32, 0.18, 0.14))
		draw_rect(Rect2(0, 7, l, 5), Color(0.11, 0.36, 0.19))
		draw_rect(Rect2(0, 12, l, 1), Color(0.86, 0.68, 0.22))
		# Briques chaleureuses en partie basse
		for r_b in range(14, T, 6):
			draw_line(Vector2(0, r_b), Vector2(l, r_b), Color(0.24, 0.13, 0.10), 1.0)
			var dec := 8 if ((r_b / 6) % 2 == 0) else 0
			for x_b in range(dec, int(l), 16):
				draw_line(Vector2(x_b, r_b), Vector2(x_b, mini(r_b + 6, T)), Color(0.24, 0.13, 0.10), 1.0)

		# Manteau de neige épais sur le dessus + coulures / stalactites de glace
		draw_rect(Rect2(0, 0, l, 6), Color(0.96, 0.98, 1.0))
		draw_rect(Rect2(0, 5, l, 2), Color(0.80, 0.90, 0.98))
		for i in range(0, int(l), 8):
			var h_coulure := 2 + ((i / 8 + graine) % 3) * 2
			draw_rect(Rect2(i + 1, 6, 4, h_coulure), Color(0.92, 0.97, 1.0))
			draw_rect(Rect2(i + 2, 6 + h_coulure, 2, 2), Color(0.74, 0.88, 0.98))

		# Guirlande électrique qui pend en festons avec ampoules clignotantes
		var t := Time.get_ticks_msec() / 420.0
		for c in cases:
			var x0 := float(c * T)
			var xm := x0 + T * 0.5
			var x1 := x0 + float(T)
			draw_line(Vector2(x0 + 2, 11), Vector2(xm, 17), Color(0.07, 0.22, 0.11), 1.5)
			draw_line(Vector2(xm, 17), Vector2(x1 - 2, 11), Color(0.07, 0.22, 0.11), 1.5)
			for k in 2:
				var pos_amp := Vector2(x0 + 8.0 + k * 16.0, 14.0 + k * 3.0)
				var idx_c := posmod(c * 2 + k + graine, AMPOULES.size())
				var coul: Color = AMPOULES[idx_c]
				var eclat := 0.55 + 0.45 * sin(t + float(c * 2 + k) * 1.3)
				draw_circle(pos_amp, 4.2, Color(coul.r, coul.g, coul.b, 0.22 * eclat))
				draw_circle(pos_amp, 2.1, coul.lerp(Color.WHITE, 0.25 * eclat))


func _rectangle(parent: Node, r: Rect2, couleur: Color) -> void:
	var rect := ColorRect.new()
	rect.position = r.position
	rect.size = r.size
	rect.color = couleur
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)


func _preparer_fond() -> void:
	var couleurs: Array = donnees.get("couleurs_fond", [Color(0.02, 0.33, 0.4), Color(0, 0.5, 0.5)])
	var degrade := Gradient.new()
	degrade.colors = PackedColorArray([couleurs[0], couleurs[1]])
	var texture := GradientTexture2D.new()
	texture.gradient = degrade
	texture.fill_to = Vector2(0, 1)
	fond_degrade.texture = texture
	fond_texte.text = donnees.get("texte_fond", "")
	# Mode infini : le décor avance en continu vers la droite, un peu plus marqué.
	if donnees.get("infini", false):
		fond_anime.vitesse_defilement = 12.0
		fond_anime.opacite_quadrillage = 0.12


func _preparer_camera() -> void:
	camera.limit_left = 0
	camera.limit_right = int(maxf(largeur, 640.0))
	camera.limit_top = -16
	camera.limit_bottom = int(maxf(hauteur + 20.0, 344.0))
	camera.global_position = lutin.global_position
	camera.reset_smoothing()


# --- Boucle de jeu ----------------------------------------------------------

func _process(delta: float) -> void:
	_delai_msg_sortie = maxf(_delai_msg_sortie - delta, 0.0)
	if donnees.get("infini", false):
		_camera_x_infini += VITESSE_CAMERA_INFINI * delta
		if _etat == "jeu":
			# Le lutin avancé suffisamment fait avancer la caméra ; le défilement le pousse s'il reste à la traîne.
			_camera_x_infini = maxf(_camera_x_infini, lutin.global_position.x - 420.0)
			if lutin.global_position.x < _camera_x_infini + 8.0:
				lutin.global_position.x = _camera_x_infini + 8.0
		camera.global_position = Vector2(_camera_x_infini + 320.0, lutin.global_position.y - 24.0)
	elif not camera_libre:
		camera.global_position = lutin.global_position + Vector2(0, -24)

	_delai_msg_dossier = maxf(_delai_msg_dossier - delta, 0.0)
	var debuff_actif := _etat == "jeu" and bug_actuel != "" and bug_actuel != "lag"
	fond_anime.maj(delta, BUGS[bug_actuel][1] if debuff_actif else "", BUGS[bug_actuel][2] if debuff_actif else "")
	if _etat != "jeu":
		selection.cible = null
		selection.montrer_apercu = false
		_annuler_glisser()
		_fin_bug()
		return

	_temps += delta
	hud.temps_affiche = GameState.temps_total + _temps
	_gerer_bugs(delta)
	if donnees.get("infini", false):
		_maj_infini()

	if _glisse != null:
		# L'objet suit la souris (aligné sur la grille de 8 px).
		if not is_instance_valid(_glisse) or _glisse.has_meta("supprime"):
			_glisse = null
		else:
			_glisse.global_position = _position_collage(_glisse.taille())
			selection.cible = _glisse
			selection.montrer_apercu = false
			return

	_cible = _objet_sous_souris()
	selection.cible = _cible_visee()
	selection.montrer_apercu = _presse_papier != null and _cible == null
	if _presse_papier != null:
		selection.taille_apercu = _presse_papier.taille()
		selection.apercu_collage = _position_collage(_presse_papier.taille())

	if donnees.get("popups_surprise", false):
		_timer_popup -= delta
		if _timer_popup <= 0.0:
			_timer_popup = 15.0
			_popup_surprise()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		GameState.quitter_niveau()
		return
	if _etat == "fin_niveau" and _est_validation(event):
		GameState.niveau_suivant()
		return
	if _etat == "fin_jeu" and _est_validation(event):
		if GameState.mode == "perso":
			GameState.ouvrir_editeur()
		else:
			GameState.retour_titre()
		return
	if event.is_action_pressed("restart") and (_etat == "jeu" or _etat == "defaite"):
		GameState.recommencer_niveau()
		return
	if _etat != "jeu" or lutin.est_en_rembobinage():
		return

	if event is InputEventMouseButton:
		var bouton := event as InputEventMouseButton
		if bouton.button_index == MOUSE_BUTTON_LEFT:
			if bouton.pressed:
				_activer_secret_au_clic()
				commencer_glisser()
			else:
				lacher()
		elif bouton.pressed and bouton.button_index == MOUSE_BUTTON_RIGHT:
			_verrouiller_cible()
		elif bouton.pressed and bouton.button_index == MOUSE_BUTTON_WHEEL_UP:
			changer_taille(1)
		elif bouton.pressed and bouton.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			changer_taille(-1)
		return

	if event.is_action_pressed("copy"):
		_copier()
	elif event.is_action_pressed("paste"):
		_coller()
	elif event.is_action_pressed("undo"):
		_annuler()
	elif event.is_action_pressed("delete"):
		_supprimer()
	elif event.is_action_pressed("switch_window"):
		hud.afficher_message("Ctrl+Tab : une seule fenêtre ouverte. Mamie n'a jamais su en ouvrir deux.")


func _est_validation(event: InputEvent) -> bool:
	# Petit délai pour ne pas passer l'écran de fin par accident en sautant.
	return event.is_action_pressed("ui_accept") and Time.get_ticks_msec() - _moment_fin > 800


# --- Souris -----------------------------------------------------------------

func _position_souris() -> Vector2:
	if souris_test != null:
		return souris_test
	return get_global_mouse_position()


func _position_collage(taille: Vector2) -> Vector2:
	# Les objets collés s'alignent sur une grille de 8 px et restent dans le niveau.
	var p := _position_souris().snapped(Vector2(8, 8))
	return Vector2(
		clampf(p.x, taille.x / 2.0, largeur - taille.x / 2.0),
		clampf(p.y, taille.y / 2.0, hauteur - taille.y / 2.0)
	)


func _objet_sous_souris() -> Node2D:
	var requete := PhysicsPointQueryParameters2D.new()
	requete.position = _position_souris()
	requete.collide_with_areas = true
	requete.collide_with_bodies = true
	for resultat in get_world_2d().direct_space_state.intersect_point(requete, 8):
		var objet: Node = resultat["collider"]
		if objet.is_in_group("selectionnable") and not objet.has_meta("supprime"):
			return objet
	return null


## Renvoie ce qui empêche de poser un objet de cette taille ici (ou null).
## `ignorer` : un objet à ne pas compter (celui qu'on déplace ou qu'on agrandit).
func _obstacle_a(centre: Vector2, taille: Vector2, ignorer: CollisionObject2D = null) -> Node:
	var forme := RectangleShape2D.new()
	forme.size = taille - Vector2(2, 2)
	var requete := PhysicsShapeQueryParameters2D.new()
	requete.shape = forme
	requete.transform = Transform2D(0.0, centre)
	requete.collide_with_areas = true
	requete.collide_with_bodies = true
	if ignorer != null:
		requete.exclude = [ignorer.get_rid()]
	var resultats := get_world_2d().direct_space_state.intersect_shape(requete, 16)
	for resultat in resultats:
		if resultat["collider"] == lutin:
			return lutin
	for resultat in resultats:
		var objet: Node = resultat["collider"]
		# On peut coller par-dessus un danger (pour faire un pont), un objet qui disparaît,
		# ou dans la colonne d'air d'un ventilateur (pour la boucher).
		if objet.is_in_group("danger") or objet.has_meta("supprime") or objet.is_in_group("ventilateur"):
			continue
		if objet.get_parent() != null and objet.get_parent().is_in_group("dossier_verrouille") and objet is Area2D:
			continue
		return objet
	return null


# --- Pouvoirs ---------------------------------------------------------------

func _copier() -> void:
	if _cible == null:
		hud.afficher_message("Rien à copier. Visez une icône avec la souris.")
		return
	if _cible.is_in_group("cadeau"):
		hud.afficher_message("Copier un cadeau ? C'est de la contrefaçon. Le Père Noël porte plainte.")
		return
	if _cible.is_in_group("spam"):
		hud.afficher_message("Copier du spam ? Il y en a déjà 2 847 dans la boîte de réception.")
		return
	if _cible.is_in_group("chaine"):
		hud.afficher_message("Copier une chaîne de lettres ?! Vous voulez vraiment 7 ans de malheur ?")
		return
	if _cible.is_in_group("sortie"):
		hud.afficher_message("Traineau.exe est protégé contre la copie (DRM du Pôle Nord).")
		return
	if _cible.is_in_group("antivirus"):
		hud.afficher_message("Copier l'antivirus ? Il a déjà du mal à exister en un seul exemplaire.")
		return
	if _cible.is_in_group("dossier_verrouille"):
		hud.afficher_message("Dossier verrouillé. Il faut le mot de passe (Mamie l'a sûrement noté sur un post-it).")
		return
	if not _cible.is_in_group("copiable"):
		hud.afficher_message("Impossible de copier ça.")
		return
	if not GameState.consommer_pouvoir("copy"):
		_batterie_insuffisante()
		return

	if _presse_papier != null:
		_presse_papier.free()
	_presse_papier = _cible.duplicate()
	_presse_papier.scale = Vector2.ONE
	_presse_papier.modulate = Color.WHITE
	hud.maj_infos(_presse_papier.nom, _corbeille)
	hud.afficher_message("« %s » copié. Ctrl+V pour coller là où vous visez." % _presse_papier.nom)
	Sfx.jouer("click-2")


func _coller() -> void:
	if _presse_papier == null:
		hud.afficher_message("Presse-papiers vide. Visez une icône et faites Ctrl+C d'abord.")
		return
	var taille: Vector2 = _presse_papier.taille()
	var position_collage := _position_collage(taille)
	var obstacle := _obstacle_a(position_collage, taille)
	if obstacle == lutin:
		hud.afficher_message("Impossible de coller sur un lutin. Il a déjà assez mal.")
		return
	if obstacle != null:
		hud.afficher_message("Il y a déjà quelque chose ici.")
		return
	if not GameState.consommer_pouvoir("paste"):
		_batterie_insuffisante()
		return

	var copie: Node2D = _presse_papier.duplicate()
	copie.nom = "Copie de " + _presse_papier.nom
	copie.position = position_collage
	objets.add_child(copie)
	copie.apparaitre()
	_collages.append([copie, _temps])
	Sfx.jouer("pop")


func _annuler() -> void:
	if not lutin.peut_rembobiner():
		hud.afficher_message("Rien à annuler.")
		return
	if not GameState.consommer_pouvoir("undo"):
		_batterie_insuffisante()
		return
	_retirer_collages_recents()
	lutin.rembobiner()
	hud.afficher_message("Ctrl+Z : annulation des 3 dernières secondes.", 1.5)


## Fait disparaître (avec l'animation) les copies collées pendant la fenêtre d'annulation.
func _retirer_collages_recents() -> void:
	for entree in _collages:
		var copie: Node2D = entree[0] if is_instance_valid(entree[0]) else null
		if copie == null or copie.has_meta("supprime"):
			continue
		if _temps - float(entree[1]) <= lutin.duree_historique:
			if copie.has_method("supprimer"):
				copie.supprimer()
			else:
				copie.queue_free()
	_collages.clear()


func _supprimer() -> void:
	if _cible == null:
		hud.afficher_message("Rien à supprimer. Visez un objet avec la souris.")
		return
	if _cible.is_in_group("cadeau"):
		hud.afficher_message("Supprimer un cadeau ?! Le Père Noël a été prévenu.")
		return
	if _cible.is_in_group("sortie"):
		hud.afficher_message("Impossible de supprimer Traineau.exe : fichier utilisé par le Père Noël.")
		return
	if _cible.is_in_group("antivirus"):
		hud.afficher_message("Accès refusé. L'antivirus ne peut pas être désinstallé (abonnement jusqu'en 2031).")
		return
	if _cible.is_in_group("dossier_verrouille"):
		hud.afficher_message("Accès refusé : dossier protégé par mot de passe.")
		return
	if not _cible.is_in_group("supprimable"):
		return
	if _sous_les_pieds(_cible):
		hud.afficher_message("Impossible de supprimer « %s » : le fichier est utilisé par Lutin_404." % _cible.nom)
		return
	if not GameState.consommer_pouvoir("delete"):
		_batterie_insuffisante()
		return

	var texte := ""
	if _cible.is_in_group("spam"):
		texte = "Spam supprimé. Plus que 2 846 dans la boîte de réception."
	elif _cible.is_in_group("chaine"):
		texte = "Chaîne de lettres supprimée. Mamie ne saura jamais qu'elle devait la transférer à 10 amis."
	elif _cible.is_in_group("popup"):
		texte = "Pop-up « %s » fermé. Il en reviendra d'autres." % _cible.nom
	elif _cible.get("type") == "corbeille":
		texte = "Vous avez mis la Corbeille à la corbeille. Bravo."
	else:
		texte = "« %s » envoyé à la Corbeille." % _cible.nom
	_corbeille += 1
	_cible.supprimer()
	Sfx.jouer("cancel")
	_cible = null
	hud.maj_infos(_presse_papier.nom if _presse_papier != null else "", _corbeille)
	hud.afficher_message(texte)


## Vrai si le lutin est debout sur cet objet.
func _sous_les_pieds(objet: Node2D) -> bool:
	if not objet.has_method("zone") or not lutin.is_on_floor():
		return false
	var pieds := Rect2(lutin.global_position + Vector2(-7, -1), Vector2(14, 4))
	return pieds.intersects(objet.zone())


## Clic gauche maintenu sur une icône ou un pop-up : on le prend.
func commencer_glisser() -> void:
	if _glisse != null:
		return
	var objet := _objet_sous_souris()
	if objet == null:
		return
	if not objet.is_in_group("copiable") or objet.is_in_group("cadeau"):
		if objet.is_in_group("selectionnable") and not objet.is_in_group("cadeau") and not objet.is_in_group("sortie"):
			_verrou = objet
			hud.ecrire_console("Cible sélectionnée : « %s ». Tape kill." % _nom_objet(objet))
		elif objet.is_in_group("antivirus"):
			hud.afficher_message("L'antivirus refuse d'être déplacé. Il est très attaché à son bout de bureau.")
		elif objet.is_in_group("dossier_verrouille"):
			hud.afficher_message("Dossier verrouillé : impossible de le déplacer.")
		else:
			hud.afficher_message("Impossible de déplacer ça.")
		return
	if _sous_les_pieds(objet):
		hud.afficher_message("Impossible de déplacer « %s » : le lutin est dessus." % objet.nom)
		return
	if GameState.batterie < GameState.COUT_POUVOIRS["glisser"]:
		_batterie_insuffisante()
		return
	_glisse = objet
	_glisse_origine = objet.global_position
	objet.get_node("CollisionShape2D").set_deferred("disabled", true)
	objet.modulate.a = 0.55
	objet.z_index = 5


## Relâchement du clic : on pose l'objet s'il y a la place, sinon il revient.
func lacher() -> void:
	if _glisse == null:
		return
	var objet := _glisse
	_glisse = null
	if not is_instance_valid(objet):
		return
	var taille: Vector2 = objet.taille()
	var arrivee := _position_collage(taille)
	var obstacle := _obstacle_a(arrivee, taille, objet)
	var message := ""
	if arrivee.distance_to(_glisse_origine) < 4.0:
		arrivee = _glisse_origine
	elif obstacle == lutin:
		message = "Impossible de poser une icône sur un lutin."
		arrivee = _glisse_origine
	elif obstacle != null:
		message = "Il y a déjà quelque chose ici."
		arrivee = _glisse_origine
	elif not GameState.consommer_pouvoir("glisser"):
		_batterie_insuffisante()
		arrivee = _glisse_origine
	else:
		message = "« %s » déplacé." % objet.nom
	objet.global_position = arrivee
	objet.modulate.a = 1.0
	objet.z_index = 0
	objet.get_node("CollisionShape2D").set_deferred("disabled", false)
	if message != "":
		hud.afficher_message(message, 1.5)


func _annuler_glisser() -> void:
	if _glisse == null:
		return
	var objet := _glisse
	_glisse = null
	if is_instance_valid(objet):
		objet.global_position = _glisse_origine
		objet.modulate.a = 1.0
		objet.z_index = 0
		objet.get_node("CollisionShape2D").set_deferred("disabled", false)


## Molette sur une icône : petites / moyennes / grandes icônes (comme dans l'explorateur).
## Le bas de l'icône reste en place : si le lutin est dessus, il monte avec elle.
func changer_taille(sens: int) -> void:
	var objet := _objet_sous_souris()
	if objet == null or not objet.has_method("taille_pour"):
		if objet != null:
			hud.afficher_message("La molette ne marche que sur les icônes.")
		return
	var actuel: int = objet.niveau_taille
	var suivant := clampi(actuel + sens, 0, 2)
	if suivant == actuel:
		hud.afficher_message("« %s » est déjà en %s." % [objet.nom, objet.NOMS_TAILLES[actuel].to_lower()], 1.5)
		return
	var ancienne: Vector2 = objet.taille()
	var nouvelle: Vector2 = objet.taille_pour(suivant)
	var bas: float = objet.global_position.y + ancienne.y / 2.0
	var centre := Vector2(objet.global_position.x, bas - nouvelle.y / 2.0)
	var porte_lutin := _sous_les_pieds(objet)
	var montee := nouvelle.y - ancienne.y
	var obstacle := _obstacle_a(centre, nouvelle, objet)
	if obstacle == lutin and porte_lutin and montee > 0.0:
		# Le lutin est sur l'icône : il est soulevé, s'il a la place au-dessus.
		if lutin.test_move(lutin.global_transform, Vector2(0, -montee - 1.0)):
			hud.afficher_message("Pas la place d'agrandir : le lutin se cognerait la tête.")
			return
	elif obstacle != null:
		hud.afficher_message("Pas la place pour des %s ici." % objet.NOMS_TAILLES[suivant].to_lower())
		return
	if not GameState.consommer_pouvoir("taille"):
		_batterie_insuffisante()
		return
	if porte_lutin and montee > 0.0:
		lutin.global_position.y -= montee + 1.0
	objet.niveau_taille = suivant
	objet.global_position = centre
	hud.afficher_message("Affichage : %s." % objet.NOMS_TAILLES[suivant], 1.2)


# --- Mots de passe, dossiers verrouillés ------------------------------------

func ramasser_mot_de_passe(mot: String) -> void:
	_mots_de_passe.append(mot)
	hud.afficher_message("Post-it trouvé ! Mot de passe : « %s ». Touche un dossier verrouillé pour l'ouvrir." % mot, 3.5)


func toucher_dossier_verrouille(dossier: Node) -> void:
	if _etat != "jeu":
		return
	if _mots_de_passe.is_empty():
		if _delai_msg_dossier <= 0.0:
			_delai_msg_dossier = 2.5
			hud.afficher_message("Dossier verrouillé. Mot de passe incorrect (3 essais restants... depuis 2014).")
		return
	var mot: String = _mots_de_passe.pop_front()
	dossier.ouvrir()
	Sfx.jouer("noel_ouverture")
	GameState.flash(0.5)
	hud.afficher_message("Mot de passe « %s » accepté. Cadeau-dossier déballé !" % mot, 2.5)


# --- Mode infini ------------------------------------------------------------------

var _record_infini := 0
var _troncon_actuel := 0
## Vitesse du défilement automatique (px/s) et position gauche de l'écran.
const VITESSE_CAMERA_INFINI := 30.0
var _camera_x_infini := 0.0


func _demarrer_infini() -> void:
	_record_infini = GameState.record_infini()
	_x_depart_infini = lutin.global_position.x
	_cases_construites = Infini.LARGEUR
	_maj_infini()


## Construit la suite du niveau devant le lutin, efface ce qui est loin derrière.
func _maj_infini() -> void:
	var largeur_troncon := Infini.LARGEUR * T
	while lutin.global_position.x + 900.0 > _cases_construites * T:
		var distance_troncon := int((_cases_construites * T - _x_depart_infini) / T)
		_construire_carte(Infini.troncon(distance_troncon), _cases_construites)
		_cases_construites += Infini.LARGEUR
	largeur = _cases_construites * T
	camera.limit_right = int(largeur)

	var distance := maxi(int((lutin.global_position.x - _x_depart_infini) / T), 0)
	if distance > distance_infini:
		distance_infini = distance
		GameState.decharge_par_seconde = Infini.decharge(distance_infini)
		_maj_objectif()

	# Nouveau tronçon atteint : on réapparaîtra à son entrée (2e case, sur le sol).
	var troncon := int(lutin.global_position.x / largeur_troncon)
	if troncon > _troncon_actuel and lutin.is_on_floor():
		_troncon_actuel = troncon
		lutin.definir_point_depart(Vector2(troncon * largeur_troncon + 1.5 * T, hauteur - T))
		# On efface ce qui est à plus de 2 tronçons derrière, et le mur invisible avance.
		var limite := (troncon - 2) * largeur_troncon
		if limite > 0.0:
			for o in objets.get_children():
				if o != _mur_gauche and o is Node2D and (o as Node2D).position.x < limite:
					o.queue_free()
			_mur_gauche.position.x = limite - 16.0
			camera.limit_left = int(limite)


# --- Bugs aléatoires -------------------------------------------------------------

func _gerer_bugs(delta: float) -> void:
	if bug_actuel != "":
		_bug_restant -= delta
		hud.maj_bug(BUGS[bug_actuel][1], _bug_restant)
		if bug_actuel == "sombre":
			hud.maj_obscurite(lutin.get_global_transform_with_canvas().origin)
		if _bug_restant <= 0.0:
			_fin_bug()
		return
	var possibles: Array = donnees.get("bugs", [])
	if possibles.is_empty():
		return
	_timer_bug -= delta
	if _timer_bug <= 0.0:
		# Jamais deux fois le même bug de suite.
		var choix := possibles.filter(func(b): return b != _dernier_bug)
		if choix.is_empty():
			choix = possibles
		declencher_bug(choix.pick_random())


## Lance un bug ("lag", "inverse", "glace", "turbo", "lune", "espace" ou "sombre").
func declencher_bug(nom: String) -> void:
	_fin_bug()
	if not BUGS.has(nom):
		return
	bug_actuel = nom
	_dernier_bug = nom
	_bug_restant = BUGS[nom][0]
	_timer_bug = BUG_INTERVALLE + randf_range(0.0, 4.0)
	if donnees.get("infini", false):
		# Plus on va loin, plus les bugs sont fréquents.
		_timer_bug *= maxf(0.5, 1.0 - distance_infini / 800.0)
	match nom:
		"lag":
			lutin.retard_touches = LAG_RETARD
			hud.afficher_lag(true)
		"inverse":
			lutin.touches_inversees = true
		"glace":
			lutin.adherence = 0.12
		"turbo":
			lutin.mult_vitesse = 1.7
		"lune":
			lutin.mult_gravite = 0.55
		"espace":
			lutin.saut_automatique = true
		"sombre":
			hud.afficher_obscurite(true)
	GameState.flash(0.7)
	hud.afficher_bug(BUGS[nom][1], BUGS[nom][2])


func _fin_bug() -> void:
	if bug_actuel == "":
		return
	bug_actuel = ""
	_bug_restant = 0.0
	lutin.retard_touches = 0.0
	lutin.touches_inversees = false
	lutin.adherence = 1.0
	lutin.mult_vitesse = 1.0
	lutin.mult_gravite = 1.0
	lutin.saut_automatique = false
	hud.afficher_lag(false)
	hud.afficher_obscurite(false)
	hud.maj_bug("", 0.0)


func est_en_lag() -> bool:
	return bug_actuel == "lag"


func _batterie_insuffisante() -> void:
	hud.afficher_message("Erreur : batterie insuffisante pour cette opération.")
	Sfx.jouer("error")


# --- Console cachée ---------------------------------------------------------

func _sur_console_basculee(ouverte: bool) -> void:
	# Pendant que la console est ouverte, le lutin est figé.
	if _etat == "jeu":
		lutin.set_physics_process(not ouverte)


func _sur_commande(texte: String) -> void:
	var mots := texte.strip_edges().to_lower().split(" ", false)
	if mots.is_empty():
		return
	match mots[0]:
		"aide", "help":
			hud.ecrire_console("kill : supprime la cible (clic droit pour la verrouiller)")
			hud.ecrire_console("reparer [bug] : retire le bug en cours, batterie x2 pendant 20 s")
			hud.ecrire_console("bug : affiche le bug en cours    cible : affiche la cible    cls : efface")
		"kill":
			_tuer_cible()
		"reparer":
			_reparer(mots[1] if mots.size() > 1 else "")
		"bug":
			hud.ecrire_console("Bug en cours : %s" % (bug_actuel if bug_actuel != "" else "aucun"))
		"cible":
			var cible := _cible_visee()
			hud.ecrire_console("Cible : %s" % (_nom_objet(cible) if cible != null else "aucune"))
		"cls":
			hud.vider_console()
		_:
			hud.ecrire_console("Commande inconnue. Tape « aide ».")


func _reparer(nom: String) -> void:
	if bug_actuel == "":
		hud.ecrire_console("Aucun bug en cours.")
		return
	if nom != "" and nom != bug_actuel:
		hud.ecrire_console("Le bug en cours est « %s », pas « %s »." % [bug_actuel, nom])
		return
	var retire := bug_actuel
	_fin_bug()
	_timer_bug += IMMUNITE_REPARATION
	GameState.accelerer_drain(20.0)
	hud.ecrire_console("%s retiré. Batterie consommée x2 pendant 20 s." % retire)


func _tuer_cible() -> void:
	var cible := _cible_visee()
	if cible == null:
		hud.ecrire_console("Aucune cible. Vise un objet ou verrouille-le avec le clic droit.")
		return
	if cible.is_in_group("cadeau") or cible.is_in_group("sortie"):
		hud.ecrire_console("Accès refusé : processus protégé par le Pôle Nord.")
		return
	if not GameState.consommer_pouvoir("kill"):
		hud.ecrire_console("Erreur : batterie insuffisante.")
		return
	var nom := _nom_objet(cible)
	if cible.has_method("supprimer"):
		cible.supprimer()
	else:
		# Antivirus et autres : pas de méthode supprimer(), on les retire proprement.
		cible.set_meta("supprime", true)
		cible.remove_from_group("selectionnable")
		cible.queue_free()
	hud.ecrire_console("kill : « %s » terminé." % nom)
	_cible = null
	_verrou = null


## Clic droit : verrouille la cible visée (second clic : déverrouille).
func _verrouiller_cible() -> void:
	if _cible == null or _cible == _verrou:
		_verrou = null
	else:
		_verrou = _cible


func _cible_visee() -> Node2D:
	if is_instance_valid(_verrou) and not _verrou.has_meta("supprime"):
		return _verrou
	return _cible


## Le secret se débloque par un clic sur l'icône, pas par une copie.
func _activer_secret_au_clic() -> void:
	if _cible == null or _cible.get("secret") != true:
		return
	if GameState.debloquer_console():
		hud.activer_console()
		hud.afficher_message("Fichier secret ouvert : une console est apparue dans la barre des tâches !", 5.0)


func _nom_objet(o: Node) -> String:
	var nom: Variant = o.get("nom")
	return str(nom) if nom != null else o.name


func _popup_surprise() -> void:
	var centre_vue := camera.get_screen_center_position()
	for essai in 15:
		var p := (centre_vue + Vector2(randf_range(-250, 250), randf_range(-110, 90))).snapped(Vector2(8, 8))
		p.x = clampf(p.x, 48.0, largeur - 48.0)
		p.y = clampf(p.y, 48.0, hauteur - 64.0)
		if p.distance_to(lutin.global_position) < 100.0:
			continue
		if _obstacle_a(p, Vector2(104, 72)) != null:
			continue
		var popup := SCENE_POPUP.instantiate()
		_placer(popup, p)
		popup.apparaitre()
		GameState.flash(0.4)
		hud.afficher_message("Nouvelle fenêtre : « %s »" % popup.texte, 2.0)
		return


# --- Événements -------------------------------------------------------------

## Appelé par tout ce qui fait mal au lutin (spam, fichiers corrompus, projectiles).
func danger_touche(message: String = "") -> void:
	if _etat != "jeu":
		return
	if lutin.blesser():
		_mort(message if message != "" else MESSAGES_SPAM.pick_random())


## Le lutin a planté : batterie perdue, et retour à la dernière sauvegarde.
func _mort(texte: String) -> void:
	_plantages += 1
	var retour := "le point de restauration" if lutin.get("_point_depart") != _depart_niveau else "le début du niveau"
	if boss != null or _sauvegarde.is_empty():
		# Boss et mode infini : pas de sauvegarde, on perd juste de la batterie.
		GameState.retirer(DEGATS)
		hud.afficher_message("%s  (-%d %% batterie)" % [texte, int(DEGATS)])
	else:
		# La batterie revient à sa valeur de la sauvegarde, moins la pénalité.
		GameState.flash()
		hud.afficher_message("%s\nRestauration système : retour à %s (batterie de la sauvegarde -%d %%)." % [texte, retour, int(DEGATS)], 3.5)
		_restaurer.call_deferred()


func point_restauration(position_pieds: Vector2) -> void:
	lutin.definir_point_depart(position_pieds)
	_sauvegarder()


## Le lutin est tombé dans le vide : comme un coup, mais il réapparaît même s'il clignote.
func _sur_chute() -> void:
	if _etat != "jeu":
		lutin.reapparaitre()
		return
	if lutin.blesser():
		_mort("Le lutin est tombé dans le vide. Écran bleu.")
	else:
		lutin.reapparaitre()


# --- Sauvegarde au point de restauration ---------------------------------------

## Décrit un objet qui peut changer pendant la partie (ou {} s'il ne change jamais).
func _decrire(o: Node) -> Dictionary:
	if o.has_meta("supprime") or o.is_queued_for_deletion():
		return {}
	var p: Vector2 = o.position
	if o.has_method("taille_pour"):
		return {"k": "icone", "p": p, "nom": o.nom, "type": o.type, "taille": o.niveau_taille, "label": o.get_node("Label").visible, "secret": o.secret}
	if o.is_in_group("popup"):
		return {"k": "popup", "p": p, "nom": o.nom, "texte": o.texte}
	if o.is_in_group("cadeau"):
		return {"k": "cadeau", "p": p}
	if o.is_in_group("spam"):
		return {"k": "spam", "p": o.get("_depart"), "distance": o.distance}
	if o.is_in_group("chaine"):
		return {"k": "chaine", "p": p}
	if o.is_in_group("antivirus"):
		return {"k": "antivirus", "p": p}
	if o.is_in_group("mot_de_passe"):
		return {} if o.get("_pris") else {"k": "mot_de_passe", "p": p, "mot": o.mot_de_passe}
	if o.is_in_group("dossier_verrouille"):
		return {"k": "dossier", "p": p}
	if o.get("genre") == "chargeur":
		return {} if o.get("_utilise") else {"k": "chargeur", "p": p}
	return {}


## Vrai pour les objets que la restauration efface puis recrée.
func _est_restaurable(o: Node) -> bool:
	if o.has_method("taille_pour") or o.get("genre") == "chargeur":
		return true
	for groupe in ["popup", "cadeau", "spam", "chaine", "antivirus", "mot_de_passe", "dossier_verrouille", "projectile"]:
		if o.is_in_group(groupe):
			return true
	return false


## Sauvegarde complète de la partie : objets, cadeaux, batterie, presse-papiers...
func _sauvegarder() -> void:
	if _etat != "jeu" or boss != null or donnees.get("infini", false):
		return
	var liste: Array = []
	for o in objets.get_children():
		var d := _decrire(o)
		if not d.is_empty():
			liste.append(d)
	_liberer_sauvegarde()
	_sauvegarde = {
		"objets": liste,
		"cadeaux": _cadeaux_ramasses,
		"corbeille": _corbeille,
		"mots_de_passe": _mots_de_passe.duplicate(),
		"batterie": GameState.batterie,
		"presse_papier": _presse_papier.duplicate() if _presse_papier != null else null,
		"timer_popup": _timer_popup,
	}


func _liberer_sauvegarde() -> void:
	var ancienne: Variant = _sauvegarde.get("presse_papier")
	if ancienne != null and is_instance_valid(ancienne):
		(ancienne as Node).free()


## Remet la partie exactement comme au moment de la sauvegarde
## (y compris la batterie), moins la pénalité de la mort.
func _restaurer() -> void:
	if _sauvegarde.is_empty() or _etat != "jeu":
		return
	_fin_bug()
	GameState.definir_batterie(maxf(float(_sauvegarde["batterie"]) - DEGATS, 1.0))
	_timer_popup = _sauvegarde["timer_popup"]
	if _presse_papier != null:
		_presse_papier.free()
		_presse_papier = null
	var pp_sauve: Variant = _sauvegarde["presse_papier"]
	if pp_sauve != null:
		_presse_papier = (pp_sauve as Node2D).duplicate()
	_annuler_glisser()
	_cible = null
	for o in objets.get_children():
		if _est_restaurable(o):
			objets.remove_child(o)
			o.free()
	for d in _sauvegarde["objets"]:
		_recreer(d)
	_cadeaux_ramasses = _sauvegarde["cadeaux"]
	_corbeille = _sauvegarde["corbeille"]
	_mots_de_passe = (_sauvegarde["mots_de_passe"] as Array).duplicate()
	_maj_objectif()
	hud.maj_infos(_presse_papier.nom if _presse_papier != null else "", _corbeille)


func _recreer(d: Dictionary) -> void:
	var p: Vector2 = d["p"]
	match d["k"]:
		"icone":
			var icone := SCENE_ICONE.instantiate()
			icone.nom = d["nom"]
			icone.type = d["type"]
			icone.secret = d["secret"]
			icone.niveau_taille = d["taille"]
			_placer(icone, p)
			icone.get_node("Label").visible = d["label"]
		"popup":
			var popup := SCENE_POPUP.instantiate()
			popup.nom = d["nom"]
			popup.texte = d["texte"]
			_placer(popup, p)
		"cadeau":
			_placer(SCENE_CADEAU.instantiate(), p).ramasse.connect(_sur_cadeau_ramasse)
		"spam":
			var spam := SCENE_SPAM.instantiate()
			spam.distance = d["distance"]
			_placer(spam, p)
			spam.touche_lutin.connect(_sur_spam_touche)
		"chaine":
			_placer(SCENE_CHAINE.instantiate(), p)
		"antivirus":
			_placer(SCRIPT_ANTIVIRUS.new(), p)
		"mot_de_passe":
			var post_it := SCRIPT_MOT_DE_PASSE.new()
			post_it.mot_de_passe = d["mot"]
			_placer(post_it, p)
		"dossier":
			_placer(SCRIPT_DOSSIER.new(), p)
		"chargeur":
			var bonus := SCENE_BONUS.instantiate()
			bonus.genre = "chargeur"
			_placer(bonus, p)


func _sur_spam_touche() -> void:
	danger_touche(MESSAGES_SPAM.pick_random())


func _sur_cadeau_ramasse() -> void:
	_cadeaux_ramasses += 1
	_maj_objectif()
	if donnees.get("infini", false):
		GameState.ajouter(3.0)
		hud.afficher_message("Cadeau ! Le Père Noël envoie un peu de batterie (+3 %).", 1.5)
	elif _cadeaux_ramasses >= _cadeaux_total:
		hud.afficher_message("Tous les cadeaux sont là ! Vite, direction Traineau.exe !", 3.0)
	else:
		hud.afficher_message("Cadeau récupéré ! (%d / %d)" % [_cadeaux_ramasses, _cadeaux_total], 1.5)


func _maj_objectif() -> void:
	if donnees.get("infini", false):
		hud.maj_objectif("Distance : %d m    Record : %d m    Cadeaux : %d" % [distance_infini, maxi(_record_infini, distance_infini), _cadeaux_ramasses])
	elif boss != null:
		hud.maj_objectif("Reporter la mise à jour : %d / %d" % [boss.appuis, boss.APPUIS_REQUIS])
	else:
		hud.maj_objectif("Cadeaux : %d / %d" % [_cadeaux_ramasses, _cadeaux_total])


func _sur_sortie() -> void:
	if _etat != "jeu":
		return
	if _cadeaux_ramasses < _cadeaux_total:
		if _delai_msg_sortie <= 0.0:
			var reste := _cadeaux_total - _cadeaux_ramasses
			hud.afficher_message("Traineau.exe : il manque encore %d cadeau%s !" % [reste, "x" if reste > 1 else ""])
			_delai_msg_sortie = 2.0
		return
	terminer_niveau()


## Appelé par le boss à chaque bouton « Reporter ».
func boss_progression(message: String) -> void:
	_maj_objectif()
	hud.afficher_message(message, 2.5)


func boss_defaite() -> void:
	_defaite("REDÉMARRAGE EN COURS...\n\nMise à jour 247 sur 247 installée.\nMamie a perdu tous ses favoris\net le lutin est coincé dans le BIOS.\n\nR : recommencer le niveau     Échap : menu")


func terminer_niveau() -> void:
	if _etat != "jeu":
		return
	GameState.arreter()
	Sfx.jouer("noel_victoire")
	_moment_fin = Time.get_ticks_msec()
	lutin.set_physics_process(false)
	GameState.temps_total += _temps
	GameState.corbeille_total += _corbeille
	GameState.plantages_total += _plantages
	hud.temps_affiche = GameState.temps_total

	if GameState.mode == "perso":
		_etat = "fin_jeu"
		var duree := int(_temps)
		hud.afficher_fin(
			"TA CARTE EST TERMINÉE !\n\n"
			+ "Temps : %d:%02d\n" % [duree / 60, duree % 60]
			+ "Batterie restante : %d %%\n" % ceili(GameState.batterie)
			+ "Plantages : %d\n\n" % _plantages
			+ "Entrée : retour au créateur de niveaux     R : rejouer",
			Color(0.05, 0.3, 0.15, 0.92))
	elif GameState.niveau_actuel >= Niveaux.nombre() - 1:
		_etat = "fin_jeu"
		var total := int(GameState.temps_total)
		hud.afficher_fin(
			"MERRY CRASHMAS !\n\n"
			+ "Tous les cadeaux ont été livrés. La mise à jour est reportée à 2031.\n"
			+ "Mamie n'a rien remarqué (elle dormait devant la télé).\n\n"
			+ "Temps total : %d min %02d s\n" % [total / 60, total % 60]
			+ "Fichiers mis à la corbeille : %d\n" % GameState.corbeille_total
			+ "Plantages du lutin : %d     Redémarrages : %d\n\n" % [GameState.plantages_total, GameState.redemarrages]
			+ "Un jeu codé en 48 h par un lutin stagiaire.\n\nEntrée : retour au menu",
			Color(0.05, 0.3, 0.15, 0.95))
	else:
		_etat = "fin_niveau"
		var t := int(_temps)
		hud.afficher_fin(
			"NIVEAU TERMINÉ : %s\n\n" % donnees["titre"].to_upper()
			+ "Temps : %d:%02d\n" % [t / 60, t % 60]
			+ "Batterie restante : %d %%\n" % ceili(GameState.batterie)
			+ "Fichiers mis à la corbeille : %d\n" % _corbeille
			+ "Plantages : %d\n\n" % _plantages
			+ "Prochain niveau : %s\n\nEntrée : continuer" % Niveaux.donnees(GameState.niveau_actuel + 1)["titre"],
			Color(0.05, 0.3, 0.15, 0.92))


func _sur_batterie_vide() -> void:
	if donnees.get("infini", false):
		var nouveau := GameState.proposer_record_infini(distance_infini)
		_defaite("BATTERIE ÉPUISÉE.\n\nDistance parcourue : %d m\nCadeaux ramassés : %d\n%s\n\nR : rejouer     Échap : menu" % [
			distance_infini, _cadeaux_ramasses,
			"NOUVEAU RECORD !" if nouveau else "Record : %d m" % GameState.record_infini()])
		return
	_defaite("BATTERIE ÉPUISÉE.\n\n« Bon bah, tant pis. »  -  Mamie Josette\n\nR : recommencer le niveau     Échap : menu")


func _defaite(texte: String) -> void:
	if _etat != "jeu":
		return
	_etat = "defaite"
	GameState.arreter()
	_moment_fin = Time.get_ticks_msec()
	lutin.set_physics_process(false)
	hud.afficher_fin(texte, Color(0, 0, 0, 0.94))
