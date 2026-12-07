extends Area2D
## Un cadeau à ramasser. Le niveau compte les cadeaux du groupe « cadeau ».

signal ramasse

var _pris := false


func _ready() -> void:
	$Sprite.texture = PixelArt.texture(Art.CADEAU)
	body_entered.connect(_sur_corps_entre)


func _process(_delta: float) -> void:
	# Petit flottement pour attirer l'œil.
	$Sprite.position.y = sin(Time.get_ticks_msec() / 250.0 + position.x) * 2.0


func zone() -> Rect2:
	return Rect2(global_position - Vector2(10, 10), Vector2(20, 20))


func _sur_corps_entre(corps: Node2D) -> void:
	if _pris or not corps.is_in_group("joueur"):
		return
	_pris = true
	set_meta("supprime", true)
	remove_from_group("selectionnable")
	set_deferred("monitoring", false)
	ramasse.emit()
	var tween := create_tween()
	tween.tween_property(self, "position:y", position.y - 24.0, 0.35).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.35)
	tween.tween_callback(queue_free)
