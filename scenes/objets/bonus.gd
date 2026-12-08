extends Area2D
## Petits objets que le lutin touche :
## - "chargeur"     : +25 % de batterie (une seule fois)
## - "restauration" : point de restauration système = checkpoint
## - "note"         : bloc-notes qui affiche un conseil

@export_enum("chargeur", "restauration", "note") var genre: String = "chargeur"
@export_multiline var texte: String = ""

var _utilise := false


func _ready() -> void:
	match genre:
		"chargeur":
			$Sprite.texture = PixelArt.texture(Art.CHARGEUR)
		"restauration":
			$Sprite.texture = PixelArt.texture(Art.DISQUETTE)
		"note":
			$Sprite.texture = PixelArt.texture(Art.BLOC_NOTES)
	body_entered.connect(_sur_corps_entre)


func _process(_delta: float) -> void:
	$Sprite.position.y = sin(Time.get_ticks_msec() / 300.0 + position.x) * 1.5


func _sur_corps_entre(corps: Node2D) -> void:
	if not corps.is_in_group("joueur"):
		return
	var niveau := get_tree().get_first_node_in_group("niveau")
	match genre:
		"chargeur":
			if _utilise:
				return
			_utilise = true
			var valeur: float = niveau.donnees.get("valeur_chargeur", 25.0)
			GameState.ajouter(valeur)
			Sfx.jouer("noel_ouverture", -3.0)
			niveau.hud.afficher_message("Mamie a branché la guirlande-chargeur ! +%d %% de batterie !" % int(valeur))
			var tween := create_tween()
			tween.tween_property(self, "scale", Vector2(1.8, 1.8), 0.25)
			tween.parallel().tween_property(self, "modulate:a", 0.0, 0.25)
			tween.tween_callback(queue_free)
		"restauration":
			niveau.point_restauration(Vector2(global_position.x, global_position.y + 16.0))
			if not _utilise:
				_utilise = true
				Sfx.jouer("noel_ouverture", -4.0)
				modulate = Color(1.0, 0.92, 0.55)
				niveau.hud.afficher_message("Point de restauration de Noël créé. Si tu plantes, tu reviens ici.")
		"note":
			niveau.hud.afficher_message("Bloc-notes : " + texte, 6.0)
