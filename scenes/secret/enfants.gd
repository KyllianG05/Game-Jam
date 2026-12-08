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
		_enfants.append(enfant)
	_creer_interface()
	var musique := AudioStreamPlayer.new()
	musique.stream = Sfx.boite_a_musique_noel()
	musique.volume_db = -7.0
	add_child(musique)
	musique.play()
	_dire("Les enfants attendent leurs cadeaux près du sapin. Va les voir !", 4.0)
	_maj_cadeaux()


func _creer_interface() -> void:
	var calque := CanvasLayer.new()
	add_child(calque)
	_etiquette(calque, "★ Enfants.exe  -  Salon du Réveillon", Vector2(28, 12), Color(1, 0.96, 0.82), 10)
	_label_message = _etiquette(calque, "", Vector2(40, 284), Color(0.35, 0.08, 0.08), 11)
	_label_cadeaux = _etiquette(calque, "", Vector2(40, 302), Color(0.09, 0.32, 0.16), 11)
	_etiquette(calque, "Flèches / ZQSD : bouger     E ou Entrée : offrir un cadeau     Échap : quitter", Vector2(40, 322), Color("4a3830"), 9)


func _etiquette(parent: Node, texte: String, pos: Vector2, couleur: Color, taille: int) -> Label:
	var label := Label.new()
	label.text = texte
	label.position = pos
	label.add_theme_font_size_override("font_size", taille)
	label.add_theme_color_override("font_color", couleur)
	parent.add_child(label)
	return label


func _process(delta: float) -> void:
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
	var vue := get_viewport()
	if vue != null:
		vue.set_input_as_handled()


func _donner() -> void:
	var enfant := _enfant_proche()
	if enfant.is_empty():
		_dire("Approche-toi d'un enfant pour lui donner un cadeau.", 2.0)
		return
	enfant["recu"] = true
	_cadeaux -= 1
	Sfx.jouer("noel_cadeau")
	_maj_cadeaux()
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
	Sfx.jouer("noel_victoire")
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
	var t := Time.get_ticks_msec() / 350.0
	# Bureau enneigé autour de la fenêtre Enfants.exe
	draw_rect(Rect2(0, 0, 640, 360), Color(0.06, 0.24, 0.16))
	draw_rect(Rect2(18, 8, 604, 340), Color(0.10, 0.32, 0.18))
	draw_rect(Rect2(20, 10, 600, 336), Color(0.98, 0.95, 0.88))
	draw_rect(Rect2(20, 7, 600, 4), Color(0.96, 0.99, 1.0))
	draw_rect(Rect2(20, 10, 600, 20), Color(0.64, 0.10, 0.13))

	# Parquet chaleureux du salon du Réveillon
	draw_rect(SALLE, Color("5c3824"))
	for x in range(int(SALLE.position.x), int(SALLE.end.x), 32):
		draw_line(Vector2(x, SALLE.position.y), Vector2(x, SALLE.end.y), Color("4a2c1b"), 1.0)
	for y in range(int(SALLE.position.y), int(SALLE.end.y), 16):
		draw_line(Vector2(SALLE.position.x, y), Vector2(SALLE.end.x, y), Color("4a2c1b"), 1.0)

	# Grand tapis festif rouge & or au centre du salon
	var tapis := Rect2(205, 118, 230, 114)
	draw_rect(tapis.grow(4.0), Color(0.92, 0.76, 0.26))
	draw_rect(tapis, Color(0.68, 0.12, 0.15))
	draw_rect(tapis.grow(-6.0), Color(0.14, 0.44, 0.22), false, 2.0)

	# Cheminée en briques avec feu crépitant et chaussettes de Noël sur le mur du haut
	draw_rect(Rect2(286, 46, 68, 26), Color(0.45, 0.16, 0.12))
	draw_rect(Rect2(282, 44, 76, 5), Color(0.95, 0.92, 0.85))
	draw_rect(Rect2(300, 54, 40, 18), Color(0.12, 0.08, 0.08))
	var flamme := 7.0 + sin(t * 3.0) * 2.5
	draw_circle(Vector2(314, 66), flamme, Color(1.0, 0.48, 0.12, 0.9))
	draw_circle(Vector2(326, 66), flamme * 0.85, Color(1.0, 0.82, 0.22, 0.95))
	for ch in 3:
		var sx := 290.0 + ch * 26.0
		draw_rect(Rect2(sx, 49, 5, 3), Color.WHITE)
		draw_rect(Rect2(sx, 52, 5, 6), Color(0.84, 0.14, 0.16))
		draw_rect(Rect2(sx, 56, 7, 3), Color(0.84, 0.14, 0.16))

	# Grand sapin de Noël illuminé au cœur du salon + petits cadeaux au pied
	draw_texture_rect(PixelArt.texture(Art.SAPIN), Rect2(292, 116, 56, 70), false)
	var ampoules := [Color(1, 0.2, 0.2), Color(1, 0.88, 0.25), Color(0.3, 0.9, 1.0)]
	for b in 6:
		var bp := Vector2(308.0 + (b % 3) * 12.0, 142.0 + int(b / 3) * 18.0)
		var e := 0.5 + 0.5 * sin(t * 2.0 + b * 1.4)
		var col: Color = ampoules[b % ampoules.size()]
		draw_circle(bp, 3.5, Color(col.r, col.g, col.b, 0.35 * e))

	# Guirlande lumineuse le long du mur du salon
	draw_rect(SALLE, Color(0.12, 0.40, 0.20), false, 3.0)
	for gx in range(int(SALLE.position.x) + 16, int(SALLE.end.x), 28):
		var gc: Color = ampoules[(gx / 28) % ampoules.size()]
		var ge := 0.55 + 0.45 * sin(t * 1.8 + gx * 0.1)
		draw_circle(Vector2(gx, SALLE.position.y + 3), 2.3, gc.lerp(Color.WHITE, 0.25 * ge))

	for enfant in _enfants:
		_dessiner_enfant(enfant)
	draw_texture_rect(PixelArt.texture(LUTIN_DESSUS), Rect2(_lutin - Vector2(12, 12), Vector2(24, 24)), false)


func _dessiner_enfant(enfant: Dictionary) -> void:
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
	var teinte := Color.WHITE if recu else Color(0.45, 0.45, 0.45)
	draw_texture_rect(PixelArt.texture(Art.CADEAU), Rect2(p.x + 12, p.y - 14, 16, 16), false, teinte)
