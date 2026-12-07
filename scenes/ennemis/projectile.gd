extends Area2D
## Projectile : mail volant (chaînes de lettres) ou fichier .dll (boss).

@export_enum("spam", "dll") var art: String = "spam"
var direction := Vector2.LEFT
var vitesse := 90.0
var duree_vie := 7.0
var message := ""


func _ready() -> void:
	add_to_group("danger")
	add_to_group("projectile")
	if art == "dll":
		$Sprite.texture = PixelArt.texture(Art.DLL)
		$Sprite.scale = Vector2(2, 2)
	else:
		$Sprite.texture = PixelArt.texture(Art.SPAM)
		$Sprite.scale = Vector2(1.5, 1.5)
		$Sprite.flip_h = direction.x < 0.0
	body_entered.connect(_sur_corps_entre)


func _physics_process(delta: float) -> void:
	position += direction * vitesse * delta
	if art == "dll":
		$Sprite.rotation += delta * 4.0
	duree_vie -= delta
	if duree_vie <= 0.0:
		queue_free()


func _sur_corps_entre(corps: Node2D) -> void:
	if corps.is_in_group("joueur"):
		get_tree().get_first_node_in_group("niveau").danger_touche(message)
		queue_free()
	elif corps is StaticBody2D and not corps.has_meta("supprime") and not corps.has_meta("traversable"):
		# Une icône (ou un mur) fait bouclier : le projectile s'écrase dessus.
		set_deferred("monitoring", false)
		var tween := create_tween()
		tween.tween_property(self, "scale", Vector2(1.6, 0.3), 0.1)
		tween.parallel().tween_property(self, "modulate:a", 0.0, 0.1)
		tween.tween_callback(queue_free)
