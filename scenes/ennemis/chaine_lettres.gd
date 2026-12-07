extends StaticBody2D
## Chaîne de lettres : tire des mails vers le lutin quand il passe à proximité.
## Se supprime avec Suppr. Ne se copie pas (7 ans de malheur).

const PROJECTILE := preload("res://scenes/ennemis/projectile.tscn")

@export var intervalle: float = 1.9
@export var portee: Vector2 = Vector2(420, 150)

var nom := "Chaîne de lettres"
var _timer := 1.0
var _supprime := false


func _ready() -> void:
	$Sprite.texture = Art.icone("chaine")
	_timer = randf_range(0.6, intervalle)


func _physics_process(delta: float) -> void:
	if _supprime:
		return
	_timer -= delta
	# Elle tremble juste avant de tirer : le joueur peut anticiper.
	$Sprite.position.x = sin(Time.get_ticks_msec() / 25.0) * 1.0 if _timer < 0.5 else 0.0
	if _timer <= 0.0:
		_timer = intervalle
		_tirer()


func _tirer() -> void:
	var lutin := get_tree().get_first_node_in_group("joueur") as Node2D
	if lutin == null:
		return
	var ecart := lutin.global_position - global_position
	if absf(ecart.x) > portee.x or absf(ecart.y) > portee.y:
		return
	var p := PROJECTILE.instantiate()
	p.art = "spam"
	p.direction = Vector2(1.0 if ecart.x >= 0.0 else -1.0, 0.0)
	p.vitesse = 115.0
	p.message = "Une chaîne de lettres vous a touché ! 7 ans de malheur."
	p.position = position + Vector2(p.direction.x * 26.0, 4.0)
	get_parent().add_child(p)


func taille() -> Vector2:
	return Vector2(32, 32)


func zone() -> Rect2:
	return Rect2(global_position - taille() / 2.0, taille())


func supprimer() -> void:
	_supprime = true
	set_meta("supprime", true)
	remove_from_group("selectionnable")
	$CollisionShape2D.set_deferred("disabled", true)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(0.1, 0.1), 0.2)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)
