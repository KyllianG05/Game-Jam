extends Area2D
## Traineau.exe : la sortie du niveau. Le niveau décide si on a gagné.

signal lutin_arrive


func _ready() -> void:
	$Sprite.texture = Art.icone("traineau")
	body_entered.connect(_sur_corps_entre)


func _process(_delta: float) -> void:
	$Sprite.rotation = sin(Time.get_ticks_msec() / 300.0) * 0.06


func zone() -> Rect2:
	return Rect2(global_position - Vector2(16, 16), Vector2(32, 32))


func _sur_corps_entre(corps: Node2D) -> void:
	if corps.is_in_group("joueur"):
		lutin_arrive.emit()
