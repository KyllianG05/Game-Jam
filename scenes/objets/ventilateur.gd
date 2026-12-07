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
	# Courants d'air qui montent.
	var t := Time.get_ticks_msec() / 1000.0
	for i in 6:
		var x := -9.0 + (i % 3) * 9.0
		var y := -fmod(t * 140.0 + i * 37.0, h)
		draw_line(Vector2(x, y), Vector2(x, y - 10.0), Color(0.85, 0.95, 1.0, 0.45 * (1.0 + y / h)), 1.0)
	# Boîtier et pales.
	draw_rect(Rect2(-14, -10, 28, 10), Color(0.25, 0.27, 0.3))
	draw_rect(Rect2(-14, -10, 28, 2), Color(0.55, 0.58, 0.62))
	for k in 3:
		var a := _angle + k * TAU / 3.0
		var largeur := absf(cos(a)) * 11.0
		draw_rect(Rect2(-largeur, -8, largeur * 2.0, 2), Color(0.8, 0.82, 0.85))
	draw_circle(Vector2(0, -5), 2.0, Color(0.9, 0.3, 0.3))
