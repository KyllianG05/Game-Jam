extends Area2D
## Ventilateur du PC (il tourne à fond depuis 2009) : souffle le lutin vers le haut.
## Le ventilateur est posé dans sa case du bas ; la colonne d'air monte de `cases` cases.
## S (ou flèche bas) : on se laisse retomber.
## On peut couper le souffle en collant une icône dans la colonne.

@export var cases: int = 4

var _angle := 0.0


func _ready() -> void:
	add_to_group("ventilateur")
	# +24 px : le lutin flotte un peu au-dessus du haut de la colonne, pour se poser à côté.
	var hauteur_colonne := cases * 32.0 + 24.0
	var forme := RectangleShape2D.new()
	forme.size = Vector2(24, hauteur_colonne)
	var collision := CollisionShape2D.new()
	collision.shape = forme
	# L'origine est en bas du ventilateur.
	collision.position = Vector2(0, -hauteur_colonne / 2.0)
	add_child(collision)


func _physics_process(delta: float) -> void:
	_angle += delta * 18.0
	queue_redraw()
	for corps in get_overlapping_bodies():
		if corps.is_in_group("joueur") and _air_libre(corps):
			corps.souffle = true


## Le souffle ne passe pas à travers une icône collée entre le ventilateur et le lutin.
func _air_libre(corps: Node2D) -> bool:
	var requete := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -4), corps.global_position + Vector2(0, -2))
	requete.exclude = [corps.get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(requete).is_empty()


func _draw() -> void:
	var h := cases * 32.0 + 24.0
	# Souffle givré et petits flocons de neige qui tourbillonnent vers le haut.
	var t := Time.get_ticks_msec() / 1000.0
	for i in 7:
		var x := -10.0 + (i % 3) * 10.0 + sin(t * 4.0 + i) * 2.5
		var y := -fmod(t * 140.0 + i * 33.0, h)
		var alpha := 0.55 * (1.0 + y / h)
		draw_line(Vector2(x, y), Vector2(x, y - 10.0), Color(0.82, 0.96, 1.0, alpha * 0.7), 1.0)
		var fp := Vector2(x, y - 4.0)
		draw_line(fp - Vector2(2, 0), fp + Vector2(2, 0), Color(1.0, 1.0, 1.0, alpha), 1.0)
		draw_line(fp - Vector2(0, 2), fp + Vector2(0, 2), Color(1.0, 1.0, 1.0, alpha), 1.0)
	# Boîtier sucre d'orge (rouge & blanc) et pales givrées.
	draw_rect(Rect2(-14, -10, 28, 10), Color(0.75, 0.14, 0.16))
	for s in range(-12, 12, 8):
		draw_rect(Rect2(s, -10, 4, 10), Color(0.95, 0.96, 0.98))
	draw_rect(Rect2(-14, -10, 28, 2), Color(0.88, 0.96, 1.0))
	for k in 3:
		var a := _angle + k * TAU / 3.0
		var largeur := absf(cos(a)) * 11.0
		draw_rect(Rect2(-largeur, -8, largeur * 2.0, 2), Color(0.75, 0.95, 1.0))
	draw_circle(Vector2(0, -5), 2.2, Color(0.98, 0.82, 0.25))
