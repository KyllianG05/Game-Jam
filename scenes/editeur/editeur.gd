extends Node2D
## Créateur de niveaux : on dessine une carte case par case, puis on la joue.
##
## La carte utilise la même légende que scripts/niveaux.gd ; elle est enregistrée
## dans user://carte_perso.txt (1re ligne : options, puis une ligne par rangée).
## Toute l'interface est construite dans le code.

const T := 32
const TITRE_NIVEAU := "★ Atelier du Père Noël - Créateur de niveaux"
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
var _mode_troncon := false
var _carte_niveau: Array = []
var _bouton_mode: Button
var _bouton_panneau: Button
var _panneau: Control
var _titre_panneau: Label
var _liste_troncons: VBoxContainer
var _barre: ColorRect
var _titre_barre: Label
var _boutons_niveau: Array = []
var _index_edite := -1
var _dialogue_nom: AcceptDialog
var _champ_nom: LineEdit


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
	if _mode_troncon:
		_message("Taille fixe en mode tronçon.")
		return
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
	if _mode_troncon:
		_message("Taille fixe en mode tronçon.")
		return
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
	if _mode_troncon:
		_demander_nom()
		return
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
	if _mode_troncon:
		_message("Teste le niveau, pas le tronçon : quitte le mode tronçon.")
		return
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
		_style_palette(_boutons_palette[j], j == outil)


func _style_palette(b: Button, actif: bool) -> void:
	var fond := Color(1, 0.93, 0.55) if actif else Color(0.98, 0.96, 0.90)
	var bord := Color(0.78, 0.12, 0.12) if actif else Color(0.60, 0.55, 0.50)
	b.add_theme_stylebox_override("normal", _style(fond, bord, 2 if actif else 1))
	b.add_theme_stylebox_override("hover", _style(fond.lightened(0.08), bord, 1))
	b.add_theme_stylebox_override("pressed", _style(fond.darkened(0.1), bord, 1))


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
		_menu()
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
	var bord := Color(0.3, 0.9, 1.0, 0.9) if _mode_troncon else Color(1, 1, 0.4, 0.8)
	draw_rect(Rect2(0, 0, l * T, h * T), bord, false, 3.0)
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

	# Barre du haut : titre et les deux panneaux du mode tronçon.
	_barre = _ajouter_fond(Rect2(0, 0, 640, 30), Color(0.62, 0.10, 0.13))
	_titre_barre = _ajouter_label(TITRE_NIVEAU, Vector2(8, 8), 9, Color(1, 0.96, 0.8))
	var haut := HBoxContainer.new()
	haut.position = Vector2(372, 4)
	haut.add_theme_constant_override("separation", 6)
	_ui.add_child(haut)
	_bouton_mode = _bouton("Mode tron\u00e7on", basculer_mode_troncon, 8, Color(0.16, 0.42, 0.60))
	haut.add_child(_bouton_mode)
	_bouton_panneau = _bouton("Tron\u00e7ons", basculer_panneau, 8, Color(0.16, 0.42, 0.60))
	haut.add_child(_bouton_panneau)

	# Barre d'outils : actions sur la carte.
	_ajouter_fond(Rect2(0, 30, 640, 28), Color(0.96, 0.93, 0.85))
	var outils := HBoxContainer.new()
	outils.position = Vector2(6, 35)
	outils.add_theme_constant_override("separation", 4)
	_ui.add_child(outils)
	var actions := [
		["Tester (Entrée)", tester, Color(0.16, 0.50, 0.24), true],
		["Sauver", sauver, Color(0.20, 0.35, 0.60), false],
		["Recharger", _recharger, Color(0.45, 0.35, 0.30), true],
		["Vider", _vider, Color(0.45, 0.35, 0.30), false],
		["Larg. -", changer_largeur.bind(-5), Color(0.45, 0.35, 0.30), true],
		["Larg. +", changer_largeur.bind(5), Color(0.45, 0.35, 0.30), true],
		["Haut. -", changer_hauteur.bind(-1), Color(0.45, 0.35, 0.30), true],
		["Haut. +", changer_hauteur.bind(1), Color(0.45, 0.35, 0.30), true],
		["Bugs : non", _basculer_bugs, Color(0.45, 0.35, 0.30), false],
		["Menu (Échap)", _menu, Color(0.45, 0.35, 0.30), false],
	]
	for info in actions:
		var b := _bouton(info[0], info[1], 8, info[2])
		outils.add_child(b)
		if info[3]:
			_boutons_niveau.append(b)
		if info[0] == "Bugs : non":
			_bouton_bugs = b
	_maj_bouton_bugs()

	_construire_panneau()
	_rafraichir_panneau()

	# Bas de l'écran : palette des outils et légende.
	_ajouter_fond(Rect2(0, 298, 640, 62), Color(0.96, 0.93, 0.85))
	_ajouter_fond(Rect2(0, 298, 640, 2), Color(0.11, 0.34, 0.18))
	for i in TUILES.size():
		var b := Button.new()
		var ch: String = TUILES[i][0]
		if _textures.has(ch):
			b.icon = _textures[ch]
			b.expand_icon = true
		else:
			b.text = ch
			b.add_theme_font_size_override("font_size", 9)
		b.tooltip_text = TUILES[i][1]
		b.position = Vector2(6 + i * 30, 304)
		b.size = Vector2(26, 26)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(choisir_outil.bind(i))
		_ui.add_child(b)
		_boutons_palette.append(b)
	_label_outil = _ajouter_label("", Vector2(6, 336), 9, Color(0.1, 0.1, 0.2))
	_label_message = _ajouter_label("", Vector2(250, 336), 9, Color(0.6, 0.05, 0.05))
	_ajouter_label("Clic gauche : poser  |  Clic droit : effacer  |  Molette / 1-9 : outil  |  ZQSD : vue  |  Ctrl+S : sauver",
		Vector2(6, 348), 7, Color(0.2, 0.2, 0.3))


func _ajouter_fond(r: Rect2, couleur: Color) -> ColorRect:
	var f := ColorRect.new()
	f.position = r.position
	f.size = r.size
	f.color = couleur
	_ui.add_child(f)
	return f


func _bouton(texte: String, action: Callable, taille: int, fond: Color) -> Button:
	var b := Button.new()
	b.text = texte
	b.add_theme_font_size_override("font_size", taille)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	_habiller_bouton(b, fond)
	return b


func _habiller_bouton(b: Button, fond: Color) -> void:
	var bord := fond.darkened(0.45)
	b.add_theme_stylebox_override("normal", _style(fond, bord, 1))
	b.add_theme_stylebox_override("hover", _style(fond.lightened(0.18), bord, 1))
	b.add_theme_stylebox_override("pressed", _style(fond.darkened(0.2), bord, 1))
	b.add_theme_stylebox_override("disabled", _style(fond.darkened(0.5), bord, 1))
	b.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	b.add_theme_color_override("font_disabled_color", Color(0.7, 0.65, 0.6))


func _style(fond: Color, bord: Color, epaisseur: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.border_color = bord
	s.set_border_width_all(epaisseur)
	s.set_corner_radius_all(3)
	s.content_margin_left = 4.0
	s.content_margin_right = 4.0
	s.content_margin_top = 2.0
	s.content_margin_bottom = 2.0
	return s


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
	if _mode_troncon:
		_message("Pas de rechargement en mode tronçon.")
		return
	if charger():
		_message("Carte rechargée depuis le fichier.")
		queue_redraw()
	else:
		_message("Aucune carte enregistrée.")


func _vider() -> void:
	if _mode_troncon:
		lignes = _carte_vide_troncon()
	else:
		nouvelle_carte(largeur(), hauteur())
	_message("Carte vidée.")


func _menu() -> void:
	if _mode_troncon:
		quitter_mode_troncon()
	_memoriser()
	sauver()
	GameState.retour_titre()


# --- Tronçons du mode infini ------------------------------------------------------

func basculer_mode_troncon() -> void:
	if _mode_troncon:
		quitter_mode_troncon()
		return
	_mode_troncon = true
	_index_edite = -1
	_carte_niveau = lignes.duplicate()
	lignes = _carte_vide_troncon()
	_bouton_mode.text = "Retour niveau"
	_titre_barre.text = "MODE TRONÇON (%d x %d)" % [TronconsPerso.LARGEUR, TronconsPerso.HAUTEUR]
	_barre.color = Color(0.10, 0.42, 0.45)
	_maj_modes()
	_message('Mode tron\u00e7on (%d x %d) : pas de d\u00e9part ni de sortie. Ctrl+S pour enregistrer.' % [TronconsPerso.LARGEUR, TronconsPerso.HAUTEUR])
	queue_redraw()


func quitter_mode_troncon() -> void:
	_mode_troncon = false
	_index_edite = -1
	lignes = _carte_niveau.duplicate()
	_carte_niveau = []
	_titre_barre.text = TITRE_NIVEAU
	_barre.color = Color(0.62, 0.10, 0.13)
	_maj_modes()
	_bouton_mode.text = "Mode tron\u00e7on"
	_panneau.visible = false
	_message("Retour au niveau.")
	queue_redraw()


func _carte_vide_troncon() -> Array:
	var carte: Array = []
	for r in TronconsPerso.HAUTEUR:
		carte.append(("=" if r == TronconsPerso.HAUTEUR - 1 else ".").repeat(TronconsPerso.LARGEUR))
	return carte


func _demander_nom() -> void:
	if _dialogue_nom == null:
		_dialogue_nom = AcceptDialog.new()
		_dialogue_nom.title = "Nom du tronçon"
		_dialogue_nom.size = Vector2i(320, 130)
		_dialogue_nom.ok_button_text = "Enregistrer"
		_champ_nom = LineEdit.new()
		_champ_nom.position = Vector2(12, 20)
		_champ_nom.size = Vector2(296, 28)
		_champ_nom.max_length = 24
		_dialogue_nom.add_child(_champ_nom)
		_dialogue_nom.register_text_enter(_champ_nom)
		_dialogue_nom.confirmed.connect(_confirmer_nom)
		add_child(_dialogue_nom)
	var liste := TronconsPerso.charger()
	if _index_edite >= 0 and _index_edite < liste.size():
		_champ_nom.text = str(liste[_index_edite]["nom"])
	else:
		_champ_nom.text = "Tronçon %d" % (liste.size() + 1)
	_dialogue_nom.popup_centered()
	_champ_nom.select_all()
	_champ_nom.grab_focus()


func _confirmer_nom() -> void:
	var nom := _champ_nom.text.strip_edges()
	if nom == "":
		_message("Donne un nom au tronçon.")
		_demander_nom()
		return
	var erreur := TronconsPerso.enregistrer(nom, lignes, _index_edite)
	if erreur != "":
		_message("Tronçon refusé : " + erreur)
		return
	_index_edite = -1
	var liste := TronconsPerso.charger()
	for i in liste.size():
		if liste[i]["nom"] == nom:
			_index_edite = i
	_message("Tronçon « %s » enregistré." % nom)
	_rafraichir_panneau()


func nouveau_troncon() -> void:
	if not _mode_troncon:
		basculer_mode_troncon()
	lignes = _carte_vide_troncon()
	_index_edite = -1
	_panneau.visible = false
	_message("Nouveau tronçon : dessine-le puis Ctrl+S pour le nommer.")
	queue_redraw()


func modifier_troncon(i: int) -> void:
	var liste := TronconsPerso.charger()
	if i >= liste.size():
		return
	if not _mode_troncon:
		basculer_mode_troncon()
	lignes = (liste[i]["carte"] as Array).duplicate()
	_index_edite = i
	_panneau.visible = false
	_message("Tronçon %d chargé : modifie-le puis Ctrl+S pour enregistrer." % (i + 1))
	queue_redraw()


func basculer_panneau() -> void:
	_panneau.visible = not _panneau.visible
	_rafraichir_panneau()


func _construire_panneau() -> void:
	_panneau = PanelContainer.new()
	_panneau.position = Vector2(404, 34)
	_panneau.custom_minimum_size = Vector2(228, 0)
	_panneau.visible = false
	_panneau.add_theme_stylebox_override("panel", _style(Color(0.96, 0.93, 0.85), Color(0.62, 0.10, 0.13), 2))
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 4)
	_panneau.add_child(colonne)
	var entete := HBoxContainer.new()
	colonne.add_child(entete)
	_titre_panneau = Label.new()
	_titre_panneau.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_titre_panneau.add_theme_font_size_override("font_size", 8)
	_titre_panneau.add_theme_color_override("font_color", Color(0.6, 0.05, 0.05))
	entete.add_child(_titre_panneau)
	entete.add_child(_bouton("Nouveau", nouveau_troncon, 7, Color(0.20, 0.50, 0.25)))
	entete.add_child(_bouton("Fermer", basculer_panneau, 7, Color(0.45, 0.35, 0.30)))
	var aide := Label.new()
	aide.text = "Coch\u00e9 = pr\u00e9sent dans le mode infini."
	aide.add_theme_font_size_override("font_size", 7)
	aide.add_theme_color_override("font_color", Color(0.2, 0.2, 0.3))
	colonne.add_child(aide)
	var defilement := ScrollContainer.new()
	defilement.custom_minimum_size = Vector2(0, 180)
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	colonne.add_child(defilement)
	_liste_troncons = VBoxContainer.new()
	_liste_troncons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liste_troncons.add_theme_constant_override("separation", 3)
	defilement.add_child(_liste_troncons)
	_ui.add_child(_panneau)


func _maj_modes() -> void:
	for b in _boutons_niveau:
		(b as Button).disabled = _mode_troncon


func _rafraichir_panneau() -> void:
	for c in _liste_troncons.get_children():
		_liste_troncons.remove_child(c)
		c.queue_free()
	var liste := TronconsPerso.charger()
	_titre_panneau.text = "Tron\u00e7ons infinis : %d / %d" % [liste.size(), TronconsPerso.MAX]
	_bouton_panneau.text = "Tron\u00e7ons (%d/%d)" % [liste.size(), TronconsPerso.MAX]
	if liste.is_empty():
		var vide := Label.new()
		vide.text = "Aucun tron\u00e7on. Passe en mode tron\u00e7on, dessine-en un puis Ctrl+S."
		vide.autowrap_mode = TextServer.AUTOWRAP_WORD
		vide.custom_minimum_size = Vector2(210, 0)
		vide.add_theme_font_size_override("font_size", 7)
		_liste_troncons.add_child(vide)
		return
	for i in liste.size():
		var ligne := HBoxContainer.new()
		_liste_troncons.add_child(ligne)
		var cb := CheckBox.new()
		cb.text = str(liste[i]["nom"])
		cb.button_pressed = bool(liste[i].get("actif", true))
		cb.add_theme_font_size_override("font_size", 8)
		cb.focus_mode = Control.FOCUS_NONE
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.toggled.connect(_basculer_troncon.bind(i))
		ligne.add_child(cb)
		ligne.add_child(_bouton("Modifier", modifier_troncon.bind(i), 7, Color(0.16, 0.42, 0.60)))
		ligne.add_child(_bouton("Supprimer", _supprimer_troncon.bind(i), 7, Color(0.62, 0.10, 0.13)))


func _basculer_troncon(actif: bool, i: int) -> void:
	TronconsPerso.basculer(i, actif)


func _supprimer_troncon(i: int) -> void:
	_index_edite = -1
	TronconsPerso.supprimer(i)
	_message("Tron\u00e7on supprim\u00e9.")
	_rafraichir_panneau()
