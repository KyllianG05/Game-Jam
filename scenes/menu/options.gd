extends Control
## Écran Options : son (activation, volume en %) et touches du clavier reconfigurables.
## Une touche se capture avec ses modificateurs (ex. Ctrl+X, Alt+X). Échap annule une capture.

const SCENE_TITRE := "res://scenes/menu/titre.tscn"
const PAS_VOLUME := 5
const MODIFICATEURS := [KEY_CTRL, KEY_ALT, KEY_SHIFT, KEY_META]

var _actions: Array = []
var _labels: Array[Label] = []
var _indication: Label
var _choix := 0
## Vrai quand la ligne choisie attend une nouvelle combinaison de touches.
var _attente := false
## Valeurs en attente : rien n'est appliqué tant que « Appliquer » n'est pas choisi.
var _son := true
var _volume := 100
var _touches: Dictionary = {}


func _ready() -> void:
	_actions = GameState.ACTIONS_TOUCHES.keys()
	_son = GameState.son_actif
	_volume = GameState.volume
	_touches = GameState.touches_actuelles()
	_construire()
	_rafraichir()


func _construire() -> void:
	var fond := ColorRect.new()
	fond.color = Color(0, 0.45, 0.47)
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fond)

	var cadre := ColorRect.new()
	cadre.color = Color(0.06, 0.14, 0.48)
	cadre.position = Vector2(80, 20)
	cadre.size = Vector2(480, 320)
	add_child(cadre)

	var interieur := ColorRect.new()
	interieur.color = Color(0.86, 0.84, 0.79)
	interieur.position = Vector2(82, 36)
	interieur.size = Vector2(476, 302)
	add_child(interieur)

	var titre := Label.new()
	titre.position = Vector2(80, 22)
	titre.size = Vector2(480, 14)
	titre.text = "Options"
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_font_size_override("font_size", 10)
	titre.add_theme_color_override("font_color", Color(0.06, 0.14, 0.48))
	add_child(titre)

	for i in _nombre_lignes():
		var l := Label.new()
		l.position = Vector2(120, 56 + i * 16)
		l.size = Vector2(400, 14)
		l.add_theme_font_size_override("font_size", 10)
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.gui_input.connect(_sur_clic.bind(i))
		add_child(l)
		_labels.append(l)

	_indication = Label.new()
	_indication.position = Vector2(100, 312)
	_indication.size = Vector2(440, 14)
	_indication.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_indication.add_theme_font_size_override("font_size", 8)
	_indication.add_theme_color_override("font_color", Color(0.06, 0.14, 0.48))
	add_child(_indication)


## Lignes : son, volume, une par action, puis "Appliquer", "Réinitialiser" et "Retour".
func _nombre_lignes() -> int:
	return 2 + _actions.size() + 3


func _texte_ligne(i: int) -> String:
	var n := _actions.size()
	if i == 0:
		return "Son : " + ("activé" if _son else "désactivé")
	if i == 1:
		return "Volume : %d %%" % _volume
	if i < 2 + n:
		var action: String = _actions[i - 2]
		if _attente and i == _choix:
			return "%s : appuyez sur une touche..." % GameState.ACTIONS_TOUCHES[action]
		var noms: Array[String] = []
		for e in _touches.get(action, []):
			noms.append(e.as_text_keycode())
		var touches := ", ".join(PackedStringArray(noms)) if not noms.is_empty() else "aucune"
		return "%s : %s" % [GameState.ACTIONS_TOUCHES[action], touches]
	if i == 2 + n:
		return "Appliquer les options"
	if i == 3 + n:
		return "Réinitialiser (valeurs par défaut)"
	return "Retour"


func _rafraichir() -> void:
	for i in _labels.size():
		var l := _labels[i]
		l.text = ("> " + _texte_ligne(i) + " <") if i == _choix else ("   " + _texte_ligne(i))
		l.add_theme_color_override("font_color", Color(0.8, 0.1, 0.15) if i == _choix else Color(0.1, 0.1, 0.1))
	if _attente:
		_indication.text = "Ctrl / Alt / Maj possibles.   Échap : annuler"
	elif _modifie():
		_indication.text = "Modifications non appliquées : choisir Appliquer (sinon perdues au retour)"
	else:
		_indication.text = "Haut / Bas : choisir   Gauche / Droite : volume   Entrée : valider   Échap : retour"


func _selectionner(i: int) -> void:
	_choix = wrapi(i, 0, _labels.size())
	_rafraichir()


func _activer(i: int) -> void:
	var n := _actions.size()
	if i == 0:
		_son = not _son
		Sfx.jouer("toggle-on" if _son else "toggle-off")
	elif i == 1:
		_ajuster_volume(PAS_VOLUME)
	elif i < 2 + n:
		_attente = true
	elif i == 2 + n:
		_appliquer()
	elif i == 3 + n:
		_reinitialiser()
	else:
		_retour_titre()
		return
	_rafraichir()


func _appliquer() -> void:
	GameState.appliquer_options(_son, _volume, _touches)
	Sfx.jouer("confirm")


## Remet les valeurs en attente par défaut (à appliquer ensuite).
func _reinitialiser() -> void:
	_son = true
	_volume = 100
	_touches = GameState.touches_par_defaut()
	Sfx.jouer("back")


## Donne la combinaison à l'action et la retire des autres actions.
func _capturer_touche(action: String, e: InputEventKey) -> void:
	for autre in _touches:
		_touches[autre] = _touches[autre].filter(func(x): return not _meme(x, e))
	_touches[action] = [e]
	Sfx.jouer("select-1")


func _meme(a: InputEventKey, b: InputEventKey) -> bool:
	return a.keycode == b.keycode and a.ctrl_pressed == b.ctrl_pressed \
		and a.alt_pressed == b.alt_pressed and a.shift_pressed == b.shift_pressed


## Vrai si les valeurs en attente diffèrent de celles appliquées.
func _modifie() -> bool:
	return _signature(_son, _volume, _touches) != _signature(GameState.son_actif, GameState.volume, GameState.touches_actuelles())


func _signature(son: bool, pourcentage: int, touches: Dictionary) -> Array:
	var combos := {}
	for action in touches:
		var liste := []
		for e in touches[action]:
			liste.append([e.keycode, e.ctrl_pressed, e.alt_pressed, e.shift_pressed])
		combos[action] = liste
	return [son, pourcentage, combos]


func _retour_titre() -> void:
	Sfx.jouer("back")
	GameState.retour_depuis_options = true
	get_tree().change_scene_to_file(SCENE_TITRE)


func _ajuster_volume(pas: int) -> void:
	var nouveau := _volume + pas
	if nouveau > 100:
		nouveau = 0
	elif nouveau < 0:
		nouveau = 100
	_volume = nouveau
	Sfx.jouer("tick")


func _sur_clic(event: InputEvent, i: int) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	_selectionner(i)
	if event.button_index == MOUSE_BUTTON_LEFT:
		_activer(i)
	elif event.button_index == MOUSE_BUTTON_RIGHT and i == 1:
		_ajuster_volume(-PAS_VOLUME)
		_rafraichir()


func _unhandled_input(event: InputEvent) -> void:
	if _attente:
		if event is InputEventKey and event.pressed and not event.echo:
			get_viewport().set_input_as_handled()
			if event.keycode == KEY_ESCAPE:
				_attente = false
			elif event.keycode in MODIFICATEURS or event.keycode == KEY_UNKNOWN:
				return
			else:
				_capturer_touche(_actions[_choix - 2], event.duplicate() as InputEventKey)
				_attente = false
			_rafraichir()
		return

	if event.is_action_pressed("ui_cancel"):
		_retour_titre()
	elif event.is_action_pressed("ui_up"):
		_selectionner(_choix - 1)
		Sfx.jouer("cursor-move")
	elif event.is_action_pressed("ui_down"):
		_selectionner(_choix + 1)
		Sfx.jouer("cursor-move")
	elif event.is_action_pressed("ui_left") and _choix == 1:
		_ajuster_volume(-PAS_VOLUME)
		_rafraichir()
	elif event.is_action_pressed("ui_right") and _choix == 1:
		_ajuster_volume(PAS_VOLUME)
		_rafraichir()
	elif event.is_action_pressed("ui_accept"):
		_activer(_choix)
