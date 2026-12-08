extends Area2D
## Un cadeau à ramasser. Le niveau compte les cadeaux du groupe « cadeau ».

signal ramasse

var _pris := false


func _ready() -> void:
	var variante := int(absf(position.x * 0.31 + position.y * 0.17)) % Art.CADEAUX.size()
	$Sprite.texture = PixelArt.texture(Art.CADEAUX[variante])
	body_entered.connect(_sur_corps_entre)


func _process(_delta: float) -> void:
	# Petit flottement et étincelles dorées de Noël pour attirer l'œil.
	$Sprite.position.y = sin(Time.get_ticks_msec() / 250.0 + position.x) * 2.0
	queue_redraw()


func _draw() -> void:
	if _pris:
		return
	var t := Time.get_ticks_msec() / 320.0 + position.x * 0.05
	var pulse := 0.16 + 0.08 * sin(t)
	draw_circle(Vector2(0, $Sprite.position.y), 12.0, Color(1.0, 0.9, 0.4, pulse))
	for i in 3:
		var a := t * 0.9 + i * TAU / 3.0
		var e := Vector2(cos(a) * 11.0, sin(a * 1.3) * 8.0 + $Sprite.position.y)
		var l := 1.5 + 0.8 * sin(t * 2.0 + i)
		draw_line(e - Vector2(l, 0), e + Vector2(l, 0), Color(1.0, 0.96, 0.65, 0.75), 1.0)
		draw_line(e - Vector2(0, l), e + Vector2(0, l), Color(1.0, 0.96, 0.65, 0.75), 1.0)


func zone() -> Rect2:
	return Rect2(global_position - Vector2(10, 10), Vector2(20, 20))


func _sur_corps_entre(corps: Node2D) -> void:
	if _pris or not corps.is_in_group("joueur"):
		return
	_pris = true
	set_meta("supprime", true)
	remove_from_group("selectionnable")
	set_deferred("monitoring", false)
	Sfx.jouer("noel_cadeau")
	ramasse.emit()
	var tween := create_tween()
	tween.tween_property(self, "position:y", position.y - 24.0, 0.35).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.35)
	tween.tween_callback(queue_free)
