extends Node2D
## Créateur de niveaux : on dessine une carte case par case, puis on la joue.
##
## La carte utilise la même légende que scripts/niveaux.gd ; elle est enregistrée
## dans user://carte_perso.txt (1re ligne : options, puis une ligne par rangée).
## Toute l'interface est construite dans le code.

const T := 32
const LARGEUR_MIN := 20
const LARGEUR_MAX := 200
const HAUTEUR_MIN := 11
const HAUTEUR_MAX := 30
const ANTIVIRUS := preload("res://scenes/ennemis/antivirus.gd")
const MOT_DE_PASSE := preload("res://scenes/objets/mot_de_passe.gd")

## [caractère, nom]
const TUILES := [
	["=", "Sol"], ["-", "Barre d'outils (traversable)"], ["#", "Icône"], ["c", "Cadeau"],
	["L", "Départ du lutin"], ["E", "Traineau.exe (sortie)"], ["C", "Point de restauration"],
	["b", "Chargeur (+25 %)"], ["n", "Bloc-notes"], ["s", "Spam"], ["S", "Grand spam"],
	["x", "Fichier corrompu"], ["k", "Chaîne de lettres"], ["A", "Antivirus"],
	["K", "Post-it (mot de passe)"], ["D", "Dossier verrouillé"], ["f", "Ventilateur"],
	["F", "Gros ventilateur"], ["m", "Diaporama (gauche-droite)"], ["v", "Diaporama (haut-bas)"],
	["P", "Pop-up (3 x 2 cases)"],
]

var lignes: Array = []
var bugs_actifs := true
var outil := 0

var _camera: Camera2D
var _ui: CanvasLayer
var _label_outil: Label
var _label_message: Label
var _bouton_bugs: Button
var _boutons_palette: Array = []
var _peinture := 0  # 0 = rien, 1 = poser, 2 = effacer
var _timer_message := 0.0
var _textures := {}


func _ready() -> void:
	GameState.arreter()
	_preparer_textures()
	if not GameState.carte_editeur.is_empty():
		lignes = (GameState.carte_editeur["lignes"] as Array).duplicate()
		bugs_actifs = GameState.carte_editeur["bugs"]
	elif not charger():
		nouvelle_carte(40, 12)
	_construire_interface()
	_camera = Camera2D.new()
	_camera.zoom = Vector2(0.5, 0.5)
	add_child(_camera)
	_camera.make_current()
	_camera.position = Vector2(minf(largeur() * T / 2.0, 640.0), hauteur() * T / 2.0 - 40.0)
	choisir_outil(0)
	_message("Créateur de niveaux : dessine ta carte, puis Entrée pour la tester !")


func largeur() -> int:
	return (lignes[0] as String).length()


func hauteur() -> int:
	return lignes.size()


# --- Carte ------------------------------------------------------------------------

func nouvelle_carte(l: int, h: int) -> void:
	lignes.clear()
	for r in h:
		lignes.append("=".repeat(l) if r == h - 1 else ".".repeat(l))
	poser(2, h - 2, "L")
	poser(l - 3, h - 2, "E")
	poser(int(l / 2.0), h - 3, "c")


func case(c: int, r: int) -> String:
	if r < 0 or r >= hauteur() or c < 0 or c >= largeur():
		return ""
	return (lignes[r] as String)[c]


func poser(c: int, r: int, ch: String) -> void:
	if r < 0 or r >= hauteur() or c < 0 or c >= largeur() or case(c, r) == ch:
		return
	# Un seul départ : on efface l'ancien.
	if ch == "L":
		for rr in hauteur():
			var ancienne: String = lignes[rr]
			if ancienne.contains("L"):
				lignes[rr] = ancienne.replace("L", ".")
	var ligne: String = lignes[r]
	lignes[r] = ligne.substr(0, c) + ch + ligne.substr(c + 1)
	queue_redraw()


func changer_largeur(delta_cases: int) -> void:
	var nouvelle := clampi(largeur() + delta_cases, LARGEUR_MIN, LARGEUR_MAX)
	for r in hauteur():
		var ligne: String = lignes[r]
		if nouvelle > ligne.length():
			ligne += ("=" if r == hauteur() - 1 else ".").repeat(nouvelle - ligne.length())
		else:
			ligne = ligne.substr(0, nouvelle)
		lignes[r] = ligne
	_message("Largeur : %d cases" % nouvelle)
	queue_redraw()


func changer_hauteur(delta_cases: int) -> void:
	var nouvelle := clampi(hauteur() + delta_cases, HAUTEUR_MIN, HAUTEUR_MAX)
	# On ajoute / retire des rangées en haut : le sol reste en bas.
	while hauteur() < nouvelle:
		lignes.push_front(".".repeat(largeur()))
	while hauteur() > nouvelle:
		lignes.pop_front()
	_message("Hauteur : %d cases" % nouvelle)
	queue_redraw()


func _memoriser() -> void:
	GameState.carte_editeur = {"lignes": lignes.duplicate(), "bugs": bugs_actifs}


func sauver() -> void:
	_memoriser()
	var f := FileAccess.open(GameState.fichier_carte, FileAccess.WRITE)
	if f == null:
		_message("Erreur : impossible d'enregistrer la carte.")
		return
	f.store_line("bugs=%d" % (1 if bugs_actifs else 0))
	for l in lignes:
		f.store_line(l)
	_message("Carte enregistrée (%d x %d cases)." % [largeur(), hauteur()])


func charger() -> bool:
	if not FileAccess.file_exists(GameState.fichier_carte):
		return false
	var f := FileAccess.open(GameState.fichier_carte, FileAccess.READ)
	if f == null:
		return false
	var lues: Array = []
	var options := f.get_line()
	while not f.eof_reached():
		var l := f.get_line().strip_edges()
		if l != "":
			lues.append(l)
	if lues.size() < HAUTEUR_MIN:
		return false
	for l in lues:
		if (l as String).length() != (lues[0] as String).length():
			return false
	lignes = lues
	bugs_actifs = options.contains("bugs=1")
	return true


## Vérifie la carte. Renvoie "" si elle est jouable, sinon le problème.
func probleme() -> String:
	var departs := 0
	var sorties := 0
	for l in lignes:
		departs += (l as String).count("L")
		sorties += (l as String).count("E")
	if departs == 0:
		return "Il manque le départ du lutin (L)."
	if sorties == 0:
		return "Il manque Traineau.exe, la sortie (E)."
	return ""


func donnees_niveau() -> Dictionary:
	return {
		"titre": "Ma carte",
		"sous_titre": "Une carte faite maison. Mamie est fière.",
		"intro": "Ta carte ! Ramasse tous les cadeaux et rejoins Traineau.exe.",
		"texte_fond": "★ MA CARTE DE NOËL ★",
		"couleurs_fond": [Color(0.05, 0.24, 0.17), Color(0.10, 0.42, 0.26)],
		"decharge": 0.8,
		"bugs": ["lag", "inverse", "glace", "turbo", "lune", "espace", "sombre"] if bugs_actifs else [],
		"icones": [
			["Mes documents", "dossier"], ["Photos", "photo"], ["Mails", "mail"], ["Internet", "internet"],
			["Corbeille", "corbeille"], ["Mon Ordi", "ordi"], ["sans titre.txt", "fichier"],
		],
		"notes": [],
		"carte": lignes.duplicate(),
	}


func tester() -> void:
	var p := probleme()
	if p != "":
		_message("Impossible de tester : " + p)
		return
	sauver()
	GameState.lancer_perso(donnees_niveau())


# --- Commandes -----------------------------------------------------------------------

func choisir_outil(i: int) -> void:
	outil = wrapi(i, 0, TUILES.size())
	_label_outil.text = "Outil : %s  (%s)" % [TUILES[outil][1], TUILES[outil][0]]
	for j in _boutons_palette.size():
		(_boutons_palette[j] as Button).modulate = Color(1.0, 1.0, 0.4) if j == outil else Color(0.8, 0.8, 0.8)


func _case_sous_souris(position_ecran: Variant = null) -> Vector2i:
	# Position de l'événement (convertie de l'écran vers la carte), sinon celle de la souris.
	var p: Vector2 = get_global_mouse_position() if position_ecran == null else get_canvas_transform().affine_inverse() * (position_ecran as Vector2)
	return Vector2i(floori(p.x / T), floori(p.y / T))


func _peindre(position_ecran: Vector2) -> void:
	var cs := _case_sous_souris(position_ecran)
	poser(cs.x, cs.y, TUILES[outil][0] if _peinture == 1 else ".")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var b := event as InputEventMouseButton
		if b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_UP:
			choisir_outil(outil - 1)
		elif b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			choisir_outil(outil + 1)
		elif b.button_index == MOUSE_BUTTON_LEFT or b.button_index == MOUSE_BUTTON_RIGHT:
			_peinture = (1 if b.button_index == MOUSE_BUTTON_LEFT else 2) if b.pressed else 0
			if _peinture != 0:
				_peindre(event.position)
		return
	if event is InputEventMouseMotion and _peinture != 0:
		_peindre(event.position)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k := event as InputEventKey
		if k.ctrl_pressed and k.keycode == KEY_S:
			sauver()
			return
		if k.keycode >= KEY_1 and k.keycode <= KEY_9:
			choisir_outil(k.keycode - KEY_1)
			return
	if event.is_action_pressed("ui_cancel"):
		_memoriser()
		sauver()
		GameState.retour_titre()
	elif event.is_action_pressed("ui_accept"):
		tester()


func _process(delta: float) -> void:
	# Déplacement de la vue (ZQSD ou flèches).
	var dir := Vector2(Input.get_axis("move_left", "move_right"), 0.0)
	if Input.is_action_pressed("jump") and not Input.is_key_pressed(KEY_SPACE):
		dir.y -= 1.0
	if Input.is_action_pressed("move_down") and not Input.is_key_pressed(KEY_CTRL):
		dir.y += 1.0
	_camera.position += dir * 600.0 * delta
	_camera.position.x = clampf(_camera.position.x, 0.0, maxf(largeur() * T, 640.0))
	_camera.position.y = clampf(_camera.position.y, -200.0, hauteur() * T + 200.0)
	if _timer_message > 0.0:
		_timer_message -= delta
		if _timer_message <= 0.0:
			_label_message.text = ""
	queue_redraw()


func _message(texte: String) -> void:
	_label_message.text = texte
	_timer_message = 4.0


# --- Dessin de la carte ------------------------------------------------------------

func _preparer_textures() -> void:
	_textures = {
		"#": Art.icone("dossier"), "c": PixelArt.texture(Art.CADEAU), "s": PixelArt.texture(Art.SPAM),
		"S": PixelArt.texture(Art.SPAM), "b": PixelArt.texture(Art.CHARGEUR), "C": PixelArt.texture(Art.DISQUETTE),
		"n": PixelArt.texture(Art.BLOC_NOTES), "k": Art.icone("chaine"), "E": Art.icone("traineau"),
		"L": Art.frames_lutin()["immobile"], "A": PixelArt.texture(ANTIVIRUS.DESSIN),
		"K": PixelArt.texture(MOT_DE_PASSE.DESSIN),
	}


func _draw() -> void:
	var l := largeur()
	var h := hauteur()
	draw_rect(Rect2(0, 0, l * T, h * T), Color(0.07, 0.28, 0.19))
	var couleur_grille := Color(1, 1, 1, 0.07)
	for c in l + 1:
		draw_line(Vector2(c * T, 0), Vector2(c * T, h * T), couleur_grille, 1.0)
	for r in h + 1:
		draw_line(Vector2(0, r * T), Vector2(l * T, r * T), couleur_grille, 1.0)
	for r in h:
		var ligne: String = lignes[r]
		for c in l:
			var ch := ligne[c]
			if ch != ".":
				_dessiner_tuile(ch, Rect2(c * T, r * T, T, T))
	draw_rect(Rect2(0, 0, l * T, h * T), Color(1, 1, 0.4, 0.8), false, 2.0)
	# Case sous la souris.
	var cs := _case_sous_souris()
	if cs.x >= 0 and cs.y >= 0 and cs.x < l and cs.y < h:
		var r := Rect2(cs.x * T, cs.y * T, T, T)
		_dessiner_tuile(TUILES[outil][0], r, 0.5)
		draw_rect(r, Color(1, 1, 0.3), false, 2.0)


func _dessiner_tuile(ch: String, r: Rect2, alpha: float = 1.0) -> void:
	var blanc := Color(1, 1, 1, alpha)
	if _textures.has(ch):
		draw_texture_rect(_textures[ch], r.grow(-2.0), false, blanc)
		if ch == "S":
			draw_string(ThemeDB.fallback_font, r.position + Vector2(22, 30), "XL", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, blanc)
		return
	match ch:
		"=":
			draw_rect(r, Color(0.32, 0.18, 0.14, alpha))
			draw_rect(Rect2(r.position + Vector2(0, 7), Vector2(T, 5)), Color(0.11, 0.36, 0.19, alpha))
			draw_rect(Rect2(r.position, Vector2(T, 6)), Color(0.96, 0.98, 1.0, alpha))
			draw_circle(r.position + Vector2(10, 15), 2.0, Color(1.0, 0.22, 0.22, alpha))
			draw_circle(r.position + Vector2(22, 16), 2.0, Color(1.0, 0.86, 0.25, alpha))
		"-":
			draw_rect(Rect2(r.position, Vector2(T, 8)), Color(0.78, 0.14, 0.17, alpha))
			draw_rect(Rect2(r.position, Vector2(8, 8)), Color(0.96, 0.95, 0.92, alpha))
			draw_rect(Rect2(r.position + Vector2(16, 0), Vector2(8, 8)), Color(0.96, 0.95, 0.92, alpha))
			draw_rect(Rect2(r.position, Vector2(T, 2)), Color(0.97, 0.99, 1.0, alpha))
		"x":
			draw_rect(r.grow(-3.0), Color(0.28, 0.06, 0.08, alpha))
			draw_string(ThemeDB.fallback_font, r.position + Vector2(10, 22), "X", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.3, 0.3, alpha))
		"D":
			draw_rect(r, Color(0.16, 0.50, 0.24, alpha))
			draw_rect(Rect2(r.position + Vector2(13, 0), Vector2(6, T)), Color(0.84, 0.16, 0.18, alpha))
			draw_rect(Rect2(r.position + Vector2(0, 14), Vector2(T, 5)), Color(0.84, 0.16, 0.18, alpha))
			draw_rect(Rect2(r.position + Vector2(10, 12), Vector2(12, 10)), Color(0.95, 0.76, 0.22, alpha))
		"f", "F":
			var n := 5 if ch == "f" else 8
			draw_rect(Rect2(r.position + Vector2(0, -(n - 1) * T), Vector2(T, n * T)), Color(0.85, 0.97, 1.0, 0.15 * alpha))
			draw_rect(Rect2(r.position + Vector2(2, 22), Vector2(28, 10)), Color(0.75, 0.14, 0.16, alpha))
		"m", "v":
			draw_rect(Rect2(r.position + Vector2(0, 2), Vector2(T, 8)), Color(0.78, 0.14, 0.16, alpha))
			draw_rect(Rect2(r.position + Vector2(0, 1), Vector2(T, 2)), Color(0.96, 0.99, 1.0, alpha))
			var fin := r.position + (Vector2(3 * T + 16, 6) if ch == "m" else Vector2(16, -4 * T + 6))
			draw_line(r.position + Vector2(16, 6), fin, Color(1, 0.9, 0.4, 0.7 * alpha), 2.0)
		"P":
			draw_rect(Rect2(r.position, Vector2(96, 64)), Color(0.98, 0.95, 0.88, 0.88 * alpha))
			draw_rect(Rect2(r.position, Vector2(96, 10)), Color(0.76, 0.13, 0.16, alpha))
		_:
			draw_string(ThemeDB.fallback_font, r.position + Vector2(10, 22), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, blanc)


# --- Interface ------------------------------------------------------------------------

func _construire_interface() -> void:
	var fond := CanvasLayer.new()
	fond.layer = -1
	var couleur := ColorRect.new()
	couleur.color = Color(0.04, 0.13, 0.09)
	couleur.size = Vector2(640, 360)
	# Le fond ne doit pas « manger » les clics : sinon on ne peut pas dessiner.
	couleur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fond.add_child(couleur)
	add_child(fond)

	_ui = CanvasLayer.new()
	add_child(_ui)
	var barre := ColorRect.new()
	barre.color = Color(0.62, 0.10, 0.13)
	var bande := ColorRect.new()
	bande.color = Color(0.96, 0.93, 0.85)
	bande.position = Vector2(0, 16)
	bande.size = Vector2(640, 22)
	bande.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barre.size = Vector2(640, 38)
	barre.mouse_filter = Control.MOUSE_FILTER_STOP
	_ui.add_child(barre)
	_ui.add_child(bande)
	_ajouter_label("★ Atelier du Père Noël - Créateur de niveaux (carte_perso.txt)", Vector2(6, 1), 8, Color(1, 0.96, 0.8))

	var boutons := [
		["Tester (Entrée)", tester], ["Sauver", sauver], ["Recharger", _recharger], ["Vider", _vider],
		["Largeur -", changer_largeur.bind(-5)], ["Largeur +", changer_largeur.bind(5)],
		["Hauteur -", changer_hauteur.bind(-1)], ["Hauteur +", changer_hauteur.bind(1)],
		["Bugs : non", _basculer_bugs], ["Menu (Échap)", _menu],
	]
	var x := 4.0
	for info in boutons:
		var b := Button.new()
		b.text = info[0]
		b.add_theme_font_size_override("font_size", 8)
		b.position = Vector2(x, 19)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(info[1])
		_ui.add_child(b)
		x += b.get_combined_minimum_size().x + 3.0
		if info[0] == "Bugs : non":
			_bouton_bugs = b
	_maj_bouton_bugs()

	var bas := ColorRect.new()
	bas.color = Color(0.96, 0.93, 0.85)
	bas.position = Vector2(0, 300)
	bas.size = Vector2(640, 60)
	bas.mouse_filter = Control.MOUSE_FILTER_STOP
	_ui.add_child(bas)
	var neige_bas := ColorRect.new()
	neige_bas.color = Color(0.11, 0.34, 0.18)
	neige_bas.position = Vector2(0, 299)
	neige_bas.size = Vector2(640, 2)
	neige_bas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(neige_bas)
	for i in TUILES.size():
		var b := Button.new()
		var ch: String = TUILES[i][0]
		if _textures.has(ch):
			b.icon = _textures[ch]
			b.expand_icon = true
		else:
			b.text = ch
		b.tooltip_text = TUILES[i][1]
		b.add_theme_font_size_override("font_size", 10)
		b.position = Vector2(4 + i * 30, 303)
		b.custom_minimum_size = Vector2(27, 24)
		b.size = Vector2(27, 24)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(choisir_outil.bind(i))
		_ui.add_child(b)
		_boutons_palette.append(b)
	_label_outil = _ajouter_label("", Vector2(6, 329), 9, Color(0.1, 0.1, 0.2))
	_ajouter_label("Clic gauche : poser   Clic droit : effacer   Molette / 1-9 : outil   ZQSD / flèches : vue   Ctrl+S : sauver",
		Vector2(6, 344), 7, Color(0.2, 0.2, 0.3))
	_label_message = _ajouter_label("", Vector2(250, 329), 9, Color(0.6, 0.05, 0.05))


func _ajouter_label(texte: String, position_label: Vector2, taille: int, couleur: Color) -> Label:
	var l := Label.new()
	l.text = texte
	l.position = position_label
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(l)
	return l


func _basculer_bugs() -> void:
	bugs_actifs = not bugs_actifs
	_maj_bouton_bugs()
	_message("Bugs aléatoires : %s" % ("oui" if bugs_actifs else "non"))


func _maj_bouton_bugs() -> void:
	_bouton_bugs.text = "Bugs : %s" % ("oui" if bugs_actifs else "non")


func _recharger() -> void:
	if charger():
		_message("Carte rechargée depuis le fichier.")
		queue_redraw()
	else:
		_message("Aucune carte enregistrée.")


func _vider() -> void:
	nouvelle_carte(largeur(), hauteur())
	_message("Carte vidée.")


func _menu() -> void:
	_memoriser()
	sauver()
	GameState.retour_titre()
