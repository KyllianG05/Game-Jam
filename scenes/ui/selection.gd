extends Node2D
## Dessine le cadre de sélection autour de l'objet visé à la souris,
## et l'aperçu de l'endroit où Ctrl+V va coller.

var cible: Node2D = null
var apercu_collage := Vector2.ZERO
var montrer_apercu := false
var taille_apercu := Vector2(32, 32)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var clignote := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 120.0)

	if cible != null and is_instance_valid(cible) and cible.has_method("zone"):
		var r: Rect2 = cible.zone().grow(3.0)
		draw_rect(r, Color(1, 1, 0.3, clignote), false, 1.0)
		_dessiner_coins(r, Color(1, 1, 0.3))
	elif montrer_apercu:
		var r := Rect2(apercu_collage - taille_apercu / 2.0, taille_apercu)
		draw_rect(r, Color(0.6, 1, 1, 0.15))
		_dessiner_pointilles(r, Color(0.6, 1, 1, clignote))


func _dessiner_coins(r: Rect2, couleur: Color) -> void:
	var l := 4.0
	for coin in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		var sx := 1.0 if coin.x == r.position.x else -1.0
		var sy := 1.0 if coin.y == r.position.y else -1.0
		draw_line(coin, coin + Vector2(l * sx, 0), couleur, 2.0)
		draw_line(coin, coin + Vector2(0, l * sy), couleur, 2.0)


func _dessiner_pointilles(r: Rect2, couleur: Color) -> void:
	draw_dashed_line(r.position, Vector2(r.end.x, r.position.y), couleur, 1.0, 3.0)
	draw_dashed_line(Vector2(r.end.x, r.position.y), r.end, couleur, 1.0, 3.0)
	draw_dashed_line(r.end, Vector2(r.position.x, r.end.y), couleur, 1.0, 3.0)
	draw_dashed_line(Vector2(r.position.x, r.end.y), r.position, couleur, 1.0, 3.0)
