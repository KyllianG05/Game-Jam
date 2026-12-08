extends Control
## Fond animé du niveau : quadrillage de bureau qui défile en permanence,
## et fenêtres d'erreur qui apparaissent un peu partout pendant un debuff.

const MAX_FENETRES := 8
const DUREE_FENETRE := 2.4
const TITRES_FENETRE := ["PERE_NOEL_FINAL.exe", "explorer.exe", "Setup_final.exe", "cmd.exe", "winword.exe"]

## Défilement horizontal du quadrillage (px/s, vers la droite) et son opacité.
var vitesse_defilement := 9.0
var opacite_quadrillage := 0.05

var _temps := 0.0
var _defilement_x := 0.0
var _delai := 0.0
var _fenetres: Array[Control] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## titre_bug / message_bug vides = pas de debuff actif.
func maj(delta: float, titre_bug: String, message_bug: String) -> void:
	_temps += delta
	_defilement_x += delta * vitesse_defilement
	queue_redraw()
	if titre_bug == "":
		_delai = 0.0
		return
	_delai -= delta
	if _delai <= 0.0 and _fenetres.size() < MAX_FENETRES:
		_delai = randf_range(0.2, 0.55)
		_ouvrir_fenetre(titre_bug, message_bug)


func _draw() -> void:
	var actif := not _fenetres.is_empty()
	var couleur := Color(1.0, 0.35, 0.35, 0.10) if actif else Color(1, 1, 1, opacite_quadrillage)
	var decalage := Vector2(fmod(_defilement_x, 32.0), fmod(_temps * 5.0, 32.0))
	for x in range(-32, 672, 32):
		for y in range(-32, 392, 32):
			draw_rect(Rect2(Vector2(x, y) + decalage, Vector2(2, 2)), couleur)


func _ouvrir_fenetre(titre: String, message: String) -> void:
	var fenetre := Control.new()
	fenetre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fenetre.size = Vector2(190, 74)
	fenetre.clip_contents = true
	fenetre.position = Vector2(randf_range(0.0, 640.0 - 190.0), randf_range(18.0, 280.0))

	var barre := ColorRect.new()
	barre.size = Vector2(190, 14)
	barre.color = Color(0.85, 0.1, 0.1)
	barre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fenetre.add_child(barre)

	var titre_label := Label.new()
	titre_label.text = "%s - %s" % [TITRES_FENETRE.pick_random(), titre]
	titre_label.position = Vector2(4, 0)
	titre_label.size = Vector2(182, 14)
	titre_label.clip_text = true
	titre_label.add_theme_font_size_override("font_size", 8)
	titre_label.add_theme_color_override("font_color", Color.WHITE)
	barre.add_child(titre_label)

	var corps := ColorRect.new()
	corps.position = Vector2(2, 14)
	corps.size = Vector2(186, 58)
	corps.color = Color(0.97, 0.95, 0.93)
	corps.clip_contents = true
	corps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fenetre.add_child(corps)

	var texte := Label.new()
	texte.text = message
	texte.position = Vector2(6, 4)
	texte.size = Vector2(172, 50)
	texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texte.add_theme_font_size_override("font_size", 8)
	texte.add_theme_color_override("font_color", Color(0.05, 0.05, 0.1))
	corps.add_child(texte)

	add_child(fenetre)
	_fenetres.append(fenetre)
	fenetre.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(fenetre, "modulate:a", 1.0, 0.15)
	tween.tween_interval(DUREE_FENETRE)
	tween.tween_property(fenetre, "modulate:a", 0.0, 0.4)
	tween.tween_callback(_retirer_fenetre.bind(fenetre))


func _retirer_fenetre(fenetre: Control) -> void:
	_fenetres.erase(fenetre)
	fenetre.queue_free()
