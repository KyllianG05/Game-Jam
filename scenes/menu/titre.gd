extends Control
## Écran titre : faux démarrage de l'ordinateur de Mamie, puis le titre du jeu.

const LIGNES := [
	"FENÊTRES 98 - ÉDITION FAMILIALE",
	"Vérification de la mémoire... 64 Mo OK",
	"Détection du clavier... OK (touche Z un peu collante)",
	"Batterie : 3 %. Branchez le chargeur. (Mamie ne le fera pas.)",
	"",
	"Chargement de PERE_NOEL_FINAL_v2_VRAIFINAL(3).exe...",
	"AVERTISSEMENT : ce programme a été codé en 48 h par un lutin stagiaire.",
	"24 décembre, 23:12. Il reste 48 minutes pour livrer les cadeaux.",
]

@onready var texte_demarrage: Label = $Demarrage
@onready var bloc_titre: Control = $BlocTitre
@onready var appuyez: Label = $BlocTitre/Appuyez
@onready var lutin: TextureRect = $BlocTitre/Lutin

var _caracteres := 0.0
var _texte_complet := ""
var _frames: Dictionary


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
	# Le lutin danse sur place.
	var t := Time.get_ticks_msec() / 1000.0
	lutin.texture = _frames["course_1"] if fmod(t, 0.5) < 0.25 else _frames["course_2"]


func _afficher_titre() -> void:
	texte_demarrage.visible = false
	bloc_titre.visible = true
	GameState.flash(1.0)
	_construire_menu()


# --- Menu ---------------------------------------------------------------------

const SCENE_OPTIONS := "res://scenes/menu/options.tscn"

const OPTIONS := [
	["Mode Histoire", "5 niveaux : livrer les cadeaux avant minuit.", "histoire"],
	["Mode Infini", "Aller le plus loin possible en ramassant des batteries.", "infini"],
	["Créateur de niveaux", "Dessiner sa propre carte, puis la jouer.", "editeur"],
	["Options", "Son (volume, activation) et touches du clavier.", "options"],
	["Quitter", "Éteindre l'ordinateur de Mamie (enfin).", "quitter"],
]

var choix := 0
var _options: Array = []
var _labels: Array = []
var _description: Label


func _construire_menu() -> void:
	if not _labels.is_empty():
		return
	lutin.position = Vector2(150, 140)
	appuyez.text = "Z / S ou flèches : choisir     Entrée ou clic : valider"
	appuyez.add_theme_font_size_override("font_size", 8)
	$BlocTitre/Credits.text = "Q/D bouger  -  Z sauter  -  Souris + Ctrl+C / Ctrl+V / Suppr / Ctrl+Z / clic maintenu / molette"
	_options = OPTIONS.duplicate()
	if not GameState.partie_suspendue.is_empty():
		_options.push_front(["Reprendre", "Reprendre la partie en cours (le niveau repart de son d\u00e9but).", "reprendre"])
	for i in _options.size():
		var l := Label.new()
		l.position = Vector2(250, 136 + i * 18)
		l.size = Vector2(260, 16)
		l.add_theme_font_size_override("font_size", 12)
		l.add_theme_color_override("font_shadow_color", Color.BLACK)
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.gui_input.connect(_sur_clic_option.bind(i))
		l.mouse_entered.connect(func(): _selectionner(i))
		bloc_titre.add_child(l)
		_labels.append(l)
	_description = Label.new()
	_description.position = Vector2(100, 258)
	_description.size = Vector2(440, 12)
	_description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_description.add_theme_font_size_override("font_size", 8)
	_description.add_theme_color_override("font_color", Color(0.06, 0.14, 0.48))
	bloc_titre.add_child(_description)
	appuyez.position.y = 248
	_selectionner(0)


func _selectionner(i: int) -> void:
	choix = wrapi(i, 0, _options.size())
	for j in _labels.size():
		var l: Label = _labels[j]
		var texte: String = _options[j][0]
		l.text = ("> " + texte + " <") if j == choix else ("   " + texte)
		l.add_theme_color_override("font_color", Color(1, 1, 0.4) if j == choix else Color(0.85, 0.88, 0.95))
	var description: String = _options[choix][1]
	if _options[choix][2] == "infini":
		description += "  Record : %d m" % GameState.record_infini()
	_description.text = description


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
