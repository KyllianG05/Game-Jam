extends Area2D
## Un mail de spam qui patrouille. S'il touche le lutin : retour au départ.
## Se supprime avec Suppr (en le visant à la souris).

signal touche_lutin

## Distance parcourue de chaque côté du point de départ.
@export var distance: float = 70.0
@export var vitesse: float = 60.0

var _depart: Vector2
var _sens: float = 1.0
var _supprime := false


func _ready() -> void:
	$Sprite.texture = PixelArt.texture(Art.SPAM)
	_depart = position
	body_entered.connect(_sur_corps_entre)


func _physics_process(delta: float) -> void:
	if _supprime:
		return
	position.x += _sens * vitesse * delta
	if absf(position.x - _depart.x) > distance:
		position.x = _depart.x + signf(position.x - _depart.x) * distance
		_sens = -_sens
	$Sprite.flip_h = _sens < 0.0
	$Sprite.position.y = sin(Time.get_ticks_msec() / 120.0) * 1.5


func zone() -> Rect2:
	return Rect2(global_position - Vector2(13, 11), Vector2(26, 22))


func supprimer() -> void:
	_supprime = true
	set_meta("supprime", true)
	remove_from_group("selectionnable")
	set_deferred("monitoring", false)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(0.1, 0.1), 0.2)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)


func _sur_corps_entre(corps: Node2D) -> void:
	if not _supprime and corps.is_in_group("joueur"):
		touche_lutin.emit()
