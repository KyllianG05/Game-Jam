extends Node2D
## Scène cachée (fosse secrète de « Le Bureau ») : le lutin donne ses 5 cadeaux à 5 enfants vivants.
## Vue du dessus, dessinée dans le code en pixel art. Échap : retour au niveau.

const SCENE_NIVEAU := "res://scenes/levels/niveau.tscn"
const VITESSE := 110.0
const PORTEE := 28.0
const SALLE := Rect2(40, 60, 560, 220)
const COULEUR_PEAU := Color("f2c29b")
const ENFANTS := [
	{"nom": "Léa", "pos": Vector2(100, 100), "tenue": Color("d62b2b"), "cheveux": Color("6b3e1f")},
	{"nom": "Tom", "pos": Vector2(190, 150), "tenue": Color("4a7bd9"), "cheveux": Color("f5c542")},
	{"nom": "Inès", "pos": Vector2(100, 215), "tenue": Color("f08fb0"), "cheveux": Color("3b2412")},
	{"nom": "Noé", "pos": Vector2(440, 100), "tenue": Color("2f9e44"), "cheveux": Color("1a1a1a")},
	{"nom": "Mila", "pos": Vector2(450, 150), "tenue": Color("f5c542"), "cheveux": Color("8f1a1a")},
	{"nom": "Hugo", "pos": Vector2(540, 215), "tenue": Color("6a4fb3"), "cheveux": Color("5a3418")},
]
const LUTIN_DESSUS := [
	"...Y....",
	"..RRRR..",
	".RWWWWR.",
	".GGGGGG.",
	"GGGGGGGG",
	"gGGGGGGg",
	"GG.GG.GG",
	"gg....gg",
]

var _lutin := Vector2(320, 250)
var _enfants: Array = []
var _cadeaux := ENFANTS.size()
var _fin := false
var _quitte := false
var _fermeture := 0.0
var _message_restant := 0.0
var _label_message: Label
var _label_cadeaux: Label


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	GameState.arreter()
	for e in ENFANTS:
		var enfant: Dictionary = e.duplicate()
		enfant["recu"] = false
		enfant["bulle"] = 0.0
		_enfants.append(enfant)
	_creer_interface()
	_dire("Les enfants attendent leurs cadeaux. Va les voir !", 4.0)
	_maj_cadeaux()


func _creer_interface() -> void:
	var calque := CanvasLayer.new()
	add_child(calque)
	_etiquette(calque, "Enfants.exe", Vector2(26, 12), Color.WHITE, 10)
	_label_message = _etiquette(calque, "", Vector2(40, 284), Color.BLACK, 12)
	_label_cadeaux = _etiquette(calque, "", Vector2(40, 302), Color.BLACK, 12)
	_etiquette(calque, "Flèches / ZQSD : bouger     E ou Entrée : donner un cadeau     Échap : quitter", Vector2(40, 322), Color("404040"), 9)


func _etiquette(parent: Node, texte: String, pos: Vector2, couleur: Color, taille: int) -> Label:
	var label := Label.new()
	label.text = texte
	label.position = pos
	label.add_theme_font_size_override("font_size", taille)
	label.add_theme_color_override("font_color", couleur)
	parent.add_child(label)
	return label


func _process(delta: float) -> void:
	for enfant in _enfants:
		enfant["bulle"] = maxf(enfant["bulle"] - delta, 0.0)
	if not _fin and _message_restant > 0.0:
		_message_restant -= delta
		if _message_restant <= 0.0:
			_label_message.text = ""
	if _fin:
		_fermeture -= delta
		if _fermeture <= 0.0:
			_quitter()
	else:
		_deplacer(delta)
	queue_redraw()


func _deplacer(delta: float) -> void:
	var direction := Vector2(Input.get_axis("move_left", "move_right"), 0.0)
	if Input.is_action_pressed("jump") or Input.is_key_pressed(KEY_W):
		direction.y -= 1.0
	if Input.is_action_pressed("move_down"):
		direction.y += 1.0
	_lutin += direction.normalized() * VITESSE * delta
	_lutin = _lutin.clamp(SALLE.position + Vector2(12, 12), SALLE.end - Vector2(12, 12))


func _unhandled_input(event: InputEvent) -> void:
	var touche := event as InputEventKey
	if _quitte or touche == null or not touche.pressed or touche.echo:
		return
	match touche.keycode:
		KEY_ESCAPE:
			_quitter()
		KEY_E, KEY_ENTER, KEY_KP_ENTER:
			if _fin:
				_quitter()
			else:
				_donner()
	accept_event()


func _donner() -> void:
	var enfant := _enfant_proche()
	if enfant.is_empty():
		_dire("Approche-toi d'un enfant pour lui donner un cadeau.", 2.0)
		return
	enfant["recu"] = true
	enfant["bulle"] = 2.0
	_cadeaux -= 1
	Sfx.jouer("pop")
	_maj_cadeaux()
	_dire("%s : « Merci Lutin ! »" % enfant["nom"], 2.0)
	if _cadeaux == 0:
		_terminer()


func _enfant_proche() -> Dictionary:
	for enfant in _enfants:
		if not enfant["recu"] and _lutin.distance_to(enfant["pos"]) <= PORTEE:
			return enfant
	return {}


func _terminer() -> void:
	_fin = true
	_fermeture = 8.0
	Sfx.jouer("confirm")
	_dire("Les 6 enfants sont bien vivants. Ils ont leurs cadeaux. Joyeux Noël !     Entrée : retour", 0.0)


func _maj_cadeaux() -> void:
	_label_cadeaux.text = "Cadeaux en main : %d / %d" % [_cadeaux, _enfants.size()]


func _dire(texte: String, duree: float) -> void:
	_label_message.text = texte
	_message_restant = duree


func _quitter() -> void:
	if _quitte:
		return
	_quitte = true
	get_tree().change_scene_to_file(SCENE_NIVEAU)


func _draw() -> void:
	var police := ThemeDB.fallback_font
	draw_rect(Rect2(0, 0, 640, 360), Color("008080"))
	draw_rect(Rect2(20, 10, 600, 336), Color("c0c0c0"))
	draw_rect(Rect2(20, 10, 600, 20), Color("000080"))
	draw_rect(SALLE, Color("2a5c46"))
	for x in range(int(SALLE.position.x), int(SALLE.end.x), 32):
		draw_line(Vector2(x, SALLE.position.y), Vector2(x, SALLE.end.y), Color("235039"))
	for y in range(int(SALLE.position.y), int(SALLE.end.y), 32):
		draw_line(Vector2(SALLE.position.x, y), Vector2(SALLE.end.x, y), Color("235039"))
	draw_rect(SALLE, Color("404040"), false, 2.0)
	for enfant in _enfants:
		_dessiner_enfant(enfant, police)
	draw_texture_rect(PixelArt.texture(LUTIN_DESSUS), Rect2(_lutin - Vector2(12, 12), Vector2(24, 24)), false)


func _dessiner_enfant(enfant: Dictionary, police: Font) -> void:
	var p: Vector2 = enfant["pos"]
	var recu: bool = enfant["recu"]
	var tenue: Color = enfant["tenue"]
	var cheveux: Color = enfant["cheveux"]
	draw_rect(Rect2(p.x - 9, p.y - 1, 18, 3), Color(0, 0, 0, 0.25))
	draw_rect(Rect2(p.x - 6, p.y - 4, 5, 5), Color("3b2412"))
	draw_rect(Rect2(p.x + 1, p.y - 4, 5, 5), Color("3b2412"))
	var bras_y := p.y - 22.0 if recu else p.y - 13.0
	draw_rect(Rect2(p.x - 11, bras_y, 3, 9), COULEUR_PEAU)
	draw_rect(Rect2(p.x + 8, bras_y, 3, 9), COULEUR_PEAU)
	draw_rect(Rect2(p.x - 8, p.y - 14, 16, 11), tenue)
	draw_rect(Rect2(p.x - 6, p.y - 26, 12, 12), COULEUR_PEAU)
	draw_rect(Rect2(p.x - 6, p.y - 27, 12, 4), cheveux)
	draw_rect(Rect2(p.x - 4, p.y - 20, 2, 2), Color("1a1a1a"))
	draw_rect(Rect2(p.x + 2, p.y - 20, 2, 2), Color("1a1a1a"))
	draw_rect(Rect2(p.x - 3, p.y - 17, 6, 1), Color("8f1a1a"))
	draw_string(police, Vector2(p.x - 30, p.y + 15), enfant["nom"], HORIZONTAL_ALIGNMENT_CENTER, 60, 10, Color.WHITE)
	var teinte := Color.WHITE if recu else Color(0.45, 0.45, 0.45)
	draw_texture_rect(PixelArt.texture(Art.CADEAU), Rect2(p.x + 12, p.y - 14, 16, 16), false, teinte)
	if enfant["bulle"] > 0.0:
		draw_rect(Rect2(p.x - 26, p.y - 48, 52, 15), Color.WHITE)
		draw_string(police, Vector2(p.x - 26, p.y - 37), "Merci !", HORIZONTAL_ALIGNMENT_CENTER, 52, 10, Color.BLACK)
