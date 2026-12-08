extends Area2D
## Post-it collé sur l'écran avec un mot de passe de Mamie.
## Le lutin le ramasse : il peut ensuite ouvrir un dossier verrouillé.

const MOTS_DE_PASSE := ["Noel2009", "BucheChoco", "Rudolphe12", "Mamie1942", "PereNoel!", "SapinVert", "Josette2412"]
const DESSIN := [
	"GGGGGRRGGGGG",
	"YYYYGRRGYYYY",
	"YKKKYKKYKKYY",
	"YYYYYYYYYYYY",
	"YRRRRKGGGGYY",
	"YYYYYYYYYYYY",
	"YKKKKYKKKYYY",
	"YYYYYYYYYYYY",
	"YYYYYYYYYYyy",
	"YYYYYYYYYyy.",
	"YYYYYYYYyy..",
]

var mot_de_passe := ""
var _pris := false


func _ready() -> void:
	add_to_group("mot_de_passe")
	if mot_de_passe == "":
		mot_de_passe = MOTS_DE_PASSE.pick_random()
	var forme := RectangleShape2D.new()
	forme.size = Vector2(22, 22)
	var collision := CollisionShape2D.new()
	collision.shape = forme
	add_child(collision)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = PixelArt.texture(DESSIN)
	sprite.scale = Vector2(1.5, 1.5)
	sprite.rotation = -0.15
	add_child(sprite)
	body_entered.connect(_sur_corps_entre)


func _process(_delta: float) -> void:
	$Sprite.position.y = sin(Time.get_ticks_msec() / 250.0) * 2.0


func _sur_corps_entre(corps: Node2D) -> void:
	if _pris or not corps.is_in_group("joueur"):
		return
	_pris = true
	get_tree().get_first_node_in_group("niveau").ramasser_mot_de_passe(mot_de_passe)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.6, 1.6), 0.2)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)
