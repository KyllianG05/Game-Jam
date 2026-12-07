extends StaticBody2D
## Une case de dossier verrouillé : un mur solide.
## Si le lutin le touche avec un mot de passe, tout le mur (les cases voisines) s'ouvre.

var nom := "Dossier verrouillé"
var _ouvert := false


func _ready() -> void:
	add_to_group("selectionnable")
	add_to_group("dossier_verrouille")
	var forme := RectangleShape2D.new()
	forme.size = Vector2(32, 32)
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	collision.shape = forme
	add_child(collision)
	# Zone un peu plus grande que le mur : on « frappe à la porte » en la touchant.
	var detecteur := Area2D.new()
	var forme_detecteur := RectangleShape2D.new()
	forme_detecteur.size = Vector2(40, 36)
	var collision_detecteur := CollisionShape2D.new()
	collision_detecteur.shape = forme_detecteur
	detecteur.add_child(collision_detecteur)
	detecteur.body_entered.connect(_sur_corps_entre)
	add_child(detecteur)


func _draw() -> void:
	# Dossier jaune foncé avec un gros cadenas.
	draw_rect(Rect2(-16, -16, 32, 32), Color(0.55, 0.42, 0.12))
	draw_rect(Rect2(-14, -12, 28, 26), Color(0.85, 0.66, 0.2))
	draw_rect(Rect2(-14, -14, 12, 3), Color(0.85, 0.66, 0.2))
	draw_rect(Rect2(-14, -12, 28, 2), Color(1.0, 0.85, 0.4))
	draw_arc(Vector2(0, -1), 5.0, PI, TAU, 10, Color(0.25, 0.25, 0.3), 2.0)
	draw_rect(Rect2(-7, -1, 14, 10), Color(0.3, 0.3, 0.36))
	draw_rect(Rect2(-1, 2, 2, 4), Color(0.95, 0.85, 0.3))


func zone() -> Rect2:
	return Rect2(global_position - Vector2(16, 16), Vector2(32, 32))


func _sur_corps_entre(corps: Node2D) -> void:
	if not _ouvert and corps.is_in_group("joueur"):
		get_tree().get_first_node_in_group("niveau").toucher_dossier_verrouille(self)


## Ouvre cette case et toutes les cases de dossier verrouillé collées à elle.
func ouvrir() -> void:
	if _ouvert:
		return
	_ouvert = true
	set_meta("supprime", true)
	remove_from_group("selectionnable")
	$CollisionShape2D.set_deferred("disabled", true)
	for autre in get_tree().get_nodes_in_group("dossier_verrouille"):
		if autre != self and autre.global_position.distance_to(global_position) < 40.0:
			autre.ouvrir()
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(0.05, 1.2), 0.25)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.25)
	tween.tween_callback(queue_free)
