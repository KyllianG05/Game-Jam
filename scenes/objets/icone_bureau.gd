@tool
extends StaticBody2D
## Une icône du bureau : sert de plateforme, peut être copiée,
## collée (Ctrl+C / Ctrl+V), supprimée (Suppr), déplacée (glisser à la souris)
## et agrandie / rétrécie (molette : petites, moyennes ou grandes icônes).
## Le nom et le type se règlent dans l'inspecteur (visible aussi dans l'éditeur).

const ECHELLES := [0.5, 1.0, 2.0]
const NOMS_TAILLES := ["Petites icônes", "Icônes moyennes", "Grandes icônes"]

@export var nom: String = "Dossier":
	set(valeur):
		nom = valeur
		if is_node_ready():
			$Label.text = valeur

@export_enum("ordi", "dossier", "mail", "internet", "corbeille", "photo", "fichier") var type: String = "dossier":
	set(valeur):
		type = valeur
		if is_node_ready():
			$Sprite.texture = Art.icone(valeur)

## 0 = petite, 1 = moyenne (normale), 2 = grande.
@export_range(0, 2) var niveau_taille: int = 1:
	set(valeur):
		niveau_taille = clampi(valeur, 0, 2)
		if is_node_ready():
			_appliquer_taille()


## Icône secrète : la copier débloque la console.
var secret := false


func _ready() -> void:
	$Label.text = nom
	$Sprite.texture = Art.icone(type)
	_appliquer_taille()


func echelle() -> float:
	return ECHELLES[niveau_taille]


func taille() -> Vector2:
	return Vector2(32, 32) * echelle()


## Taille qu'aurait l'icône à un autre niveau de taille.
func taille_pour(niveau: int) -> Vector2:
	return Vector2(32, 32) * float(ECHELLES[clampi(niveau, 0, 2)])


func _appliquer_taille() -> void:
	var e := echelle()
	# Nouvelle forme à chaque fois : la forme de la scène est partagée entre toutes les icônes.
	var forme := RectangleShape2D.new()
	forme.size = Vector2(32, 30) * e
	$CollisionShape2D.shape = forme
	$Sprite.scale = Vector2(2, 2) * e
	$Label.position = Vector2(-45, 16.0 * e)


## Rectangle utilisé pour le cadre de sélection à la souris.
func zone() -> Rect2:
	return Rect2(global_position - taille() / 2.0, taille())


func apparaitre() -> void:
	scale = Vector2(0.2, 0.2)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func supprimer() -> void:
	set_meta("supprime", true)
	remove_from_group("selectionnable")
	$CollisionShape2D.set_deferred("disabled", true)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(0.1, 0.1), 0.2)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)
