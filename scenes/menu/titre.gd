extends Control
## Écran titre : faux démarrage de l'ordinateur de Mamie, puis le titre du jeu.

const LIGNES := [
	"FENÊTRES 98 - ÉDITION SPÉCIALE NOËL",
	"Vérification de la mémoire... 64 Mo (et 3 miettes de bûche) OK",
	"Détection de la guirlande USB... COURT-CIRCUIT OK",
	"Détection du clavier... OK (touche Z collée au chocolat chaud)",
	"Batterie : 3 %. Branchez le chargeur. (Mamie dort devant la télé.)",
	"",
	"Chargement de PERE_NOEL_FINAL_v2_VRAIFINAL(3).exe...",
	"AVERTISSEMENT : ce programme a été codé en 48 h par un lutin stagiaire.",
	"24 décembre, 23:12. Il reste 48 minutes pour sauver Noël !",
]

@onready var texte_demarrage: Label = $Demarrage
@onready var bloc_titre: Control = $BlocTitre
@onready var appuyez: Label = $BlocTitre/Appuyez
@onready var lutin: TextureRect = $BlocTitre/Lutin

var _caracteres := 0.0
var _texte_complet := ""
var _frames: Dictionary
var _musique: AudioStreamPlayer


func _ready() -> void:
	GameState.arreter()
	_texte_complet = "\n".join(PackedStringArray(LIGNES))
	texte_demarrage.text = ""
	bloc_titre.visible = false
	_frames = Art.frames_lutin()
	lutin.texture = _frames["immobile"]
	if GameState.retour_depuis_options or GameState.intro_faite:
		GameState.retour_depuis_options = false
		_afficher_titre()
	GameState.intro_faite = true


func _process(delta: float) -> void:
	if not bloc_titre.visible:
		_caracteres += delta * 55.0
		texte_demarrage.text = _texte_complet.substr(0, int(_caracteres))
		if _caracteres >= _texte_complet.length() + 40:
			_afficher_titre()
		return
	appuyez.visible = int(Time.get_ticks_msec() / 500) % 2 == 0
	# Le lutin danse sur place près du sapin.
	var t := Time.get_ticks_msec() / 1000.0
	lutin.texture = _frames["course_1"] if fmod(t, 0.5) < 0.25 else _frames["course_2"]


func _afficher_titre() -> void:
	texte_demarrage.visible = false
	bloc_titre.visible = true
	GameState.flash(1.0)
	_construire_menu()
	if _musique == null:
		_musique = AudioStreamPlayer.new()
		_musique.stream = Sfx.boite_a_musique_noel()
		_musique.volume_db = -8.0
		add_child(_musique)
		_musique.play()


# --- Menu ---------------------------------------------------------------------

const SCENE_OPTIONS := "res://scenes/menu/options.tscn"

const OPTIONS := [
	["Mode Histoire", "5 niveaux : livrer tous les cadeaux avant minuit !", "histoire"],
	["Mode Infini", "Courir dans la nuit de Noël en ramassant des batteries.", "infini"],
	["Créateur de niveaux", "Dessiner sa propre carte enneigée, puis la jouer.", "editeur"],
	["Options", "Son (volume, activation) et touches du clavier.", "options"],
	["Quitter", "Éteindre l'ordinateur de Mamie (Joyeux Noël !).", "quitter"],
]

var choix := 0
var _options: Array = []
var _labels: Array = []
var _description: Label


func _construire_menu() -> void:
	if not _labels.is_empty():
		return
	var decor := _DecorTitreNoel.new()
	decor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bloc_titre.add_child(decor)
	bloc_titre.move_child(decor, lutin.get_index())

	lutin.position = Vector2(168, 152)
	appuyez.text = "Z / S ou flèches : choisir     Entrée ou clic : valider"
	appuyez.add_theme_font_size_override("font_size", 8)
	$BlocTitre/Credits.text = "Q/D bouger  -  Z sauter  -  Souris + Ctrl+C / Ctrl+V / Suppr / Ctrl+Z / clic maintenu / molette"
	_options = OPTIONS.duplicate()
	if not GameState.partie_suspendue.is_empty():
		_options.push_front(["Reprendre", "Reprendre la partie en cours (le niveau repart de son d\u00e9but).", "reprendre"])
	for i in _options.size():
		var l := Label.new()
		l.position = Vector2(256, 118 + i * 19)
		l.size = Vector2(290, 17)
		l.add_theme_font_size_override("font_size", 12)
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.gui_input.connect(_sur_clic_option.bind(i))
		l.mouse_entered.connect(func(): _selectionner(i))
		bloc_titre.add_child(l)
		_labels.append(l)
	_description = Label.new()
	_description.position = Vector2(90, 240)
	_description.size = Vector2(460, 16)
	_description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_description.add_theme_font_size_override("font_size", 8)
	_description.add_theme_color_override("font_color", Color(0.10, 0.36, 0.18))
	bloc_titre.add_child(_description)
	appuyez.position.y = 262
	$BlocTitre/Credits.position.y = 294
	_selectionner(0)


func _selectionner(i: int) -> void:
	choix = wrapi(i, 0, _options.size())
	for j in _labels.size():
		var l: Label = _labels[j]
		var texte: String = _options[j][0]
		l.text = ("★ " + texte + " ★") if j == choix else ("   " + texte)
		l.add_theme_color_override("font_color", Color(0.78, 0.10, 0.14) if j == choix else Color(0.12, 0.28, 0.16))
	var description: String = _options[choix][1]
	if _options[choix][2] == "infini":
		description += "  Record : %d m" % GameState.record_infini()
	_description.text = description


class _DecorTitreNoel extends Control:
	const AMPOULES := [
		Color(1.0, 0.20, 0.20),
		Color(1.0, 0.84, 0.22),
		Color(0.20, 0.85, 0.38),
		Color(0.32, 0.82, 1.0),
	]
	var _sapin: ImageTexture
	var _bonhomme: ImageTexture
	var _cadeaux: Array[ImageTexture] = []
	var _houx: ImageTexture

	func _ready() -> void:
		size = Vector2(640, 360)
		_sapin = PixelArt.texture(Art.SAPIN)
		_bonhomme = PixelArt.texture(Art.BONHOMME_NEIGE)
		_houx = PixelArt.texture(Art.HOUX)
		for c in Art.CADEAUX:
			_cadeaux.append(PixelArt.texture(c))

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() / 380.0
		# Colline de neige en bas de l'écran derrière la fenêtre
		draw_rect(Rect2(0, 336, 640, 24), Color(0.92, 0.97, 1.0, 0.9))
		draw_texture_rect(_bonhomme, Rect2(20, 300, 30, 38), false)
		draw_texture_rect(_sapin, Rect2(586, 286, 42, 52), false)

		# Stalactites de neige en haut de la fenêtre + guirlande lumineuse sous le titre de fenêtre
		for x in range(72, 568, 14):
			var h := 3 + (x % 3) * 2
			draw_rect(Rect2(x, 28, 5, h), Color(0.95, 0.99, 1.0))
		for seg in range(74, 560, 28):
			var xm := seg + 14.0
			draw_line(Vector2(seg, 46), Vector2(xm, 51), Color(0.10, 0.38, 0.18), 1.5)
			draw_line(Vector2(xm, 51), Vector2(seg + 28, 46), Color(0.10, 0.38, 0.18), 1.5)
			var c: Color = AMPOULES[(seg / 28) % AMPOULES.size()]
			var e := 0.55 + 0.45 * sin(t + seg * 0.09)
			draw_circle(Vector2(xm, 52), 4.0, Color(c.r, c.g, c.b, 0.22 * e))
			draw_circle(Vector2(xm, 52), 2.1, c.lerp(Color.WHITE, 0.25 * e))

		# Grand sapin de Noël décoré et pile de cadeaux à côté de Lutin_404
		draw_texture_rect(_sapin, Rect2(92, 122, 72, 92), false)
		for b in 7:
			var bp := Vector2(114.0 + (b % 3) * 14.0, 154.0 + int(b / 3) * 18.0)
			var col: Color = AMPOULES[b % AMPOULES.size()]
			var eb := 0.5 + 0.5 * sin(t * 1.8 + b * 1.3)
			draw_circle(bp, 4.0, Color(col.r, col.g, col.b, 0.35 * eb))
		draw_texture_rect(_cadeaux[0], Rect2(88, 208, 20, 20), false)
		draw_texture_rect(_cadeaux[1], Rect2(112, 210, 18, 18), false)
		draw_texture_rect(_cadeaux[2], Rect2(144, 206, 22, 22), false)

		# Feuilles de houx aux coins intérieurs de la fenêtre
		draw_texture_rect(_houx, Rect2(78, 52, 20, 12), false)
		draw_texture_rect(_houx, Rect2(542, 52, 20, 12), false)


func _sur_clic_option(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_selectionner(i)
		valider()


func valider() -> void:
	Sfx.jouer("confirm")
	match _options[choix][2]:
		"reprendre":
			GameState.reprendre_partie()
		"histoire":
			GameState.lancer_histoire()
		"infini":
			GameState.lancer_infini()
		"editeur":
			GameState.ouvrir_editeur()
		"options":
			get_tree().change_scene_to_file(SCENE_OPTIONS)
		"quitter":
			get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if not bloc_titre.visible:
		if event.is_action_pressed("ui_accept"):
			_afficher_titre()
		return
	if event.is_action_pressed("ui_accept"):
		valider()
	elif event.is_action_pressed("jump") or event.is_action_pressed("ui_up"):
		_selectionner(choix - 1)
		Sfx.jouer("cursor-move")
	elif event.is_action_pressed("move_down") or event.is_action_pressed("ui_down"):
		_selectionner(choix + 1)
		Sfx.jouer("cursor-move")
