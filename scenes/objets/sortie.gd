extends Area2D
## Traineau.exe : la sortie du niveau. Le niveau décide si on a gagné.

signal lutin_arrive


func _ready() -> void:
	$Sprite.texture = Art.icone("traineau")
	body_entered.connect(_sur_corps_entre)


func _process(_delta: float) -> void:
	$Sprite.rotation = sin(Time.get_ticks_msec() / 300.0) * 0.06
	queue_redraw()


func _draw() -> void:
	var t := Time.get_ticks_msec() / 350.0
	draw_circle(Vector2.ZERO, 18.0 + sin(t) * 2.0, Color(1.0, 0.85, 0.3, 0.16))
	draw_arc(Vector2.ZERO, 17.0, 0.0, TAU, 20, Color(1.0, 0.92, 0.45, 0.35), 1.0)
	for i in 4:
		var a := t * 0.8 + i * TAU / 4.0
		var p := Vector2(cos(a) * 16.0, sin(a) * 13.0)
		var c := Color(1.0, 0.95, 0.5, 0.85) if i % 2 == 0 else Color(0.9, 0.98, 1.0, 0.85)
		draw_line(p - Vector2(2, 0), p + Vector2(2, 0), c, 1.0)
		draw_line(p - Vector2(0, 2), p + Vector2(0, 2), c, 1.0)


func zone() -> Rect2:
	return Rect2(global_position - Vector2(16, 16), Vector2(32, 32))


func _sur_corps_entre(corps: Node2D) -> void:
	if corps.is_in_group("joueur"):
		lutin_arrive.emit()
