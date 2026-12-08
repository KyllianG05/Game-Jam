extends Area2D
## Un fichier corrompu : des pixels qui clignotent. Le toucher renvoie au dernier point de restauration.
## Astuce : on peut coller une icône par-dessus pour s'en servir de pont.

const COULEURS := [Color("e62e2e"), Color("2ecc52"), Color("ffd84d"), Color("ffffff"), Color("6be6ff"), Color("8f1111")]

var _temps := 0.0


func _ready() -> void:
	add_to_group("danger")
	body_entered.connect(_sur_corps_entre)


func _process(delta: float) -> void:
	_temps += delta
	if _temps > 0.08:
		_temps = 0.0
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-14, -14, 28, 28), Color(0, 0, 0, 0.55))
	for i in 16:
		var p := Vector2(randi_range(-14, 10), randi_range(-14, 10))
		draw_rect(Rect2(p, Vector2(4, 4)), COULEURS.pick_random())


func _sur_corps_entre(corps: Node2D) -> void:
	if corps.is_in_group("joueur"):
		get_tree().get_first_node_in_group("niveau").danger_touche("Fichier corrompu ! Lutin_404.exe a dû redémarrer.")
