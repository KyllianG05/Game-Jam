extends CharacterBody2D
## Antivirus Mamie-Défense 2009 : patrouille sur sa plateforme et fonce sur le lutin
## quand il le voit (le lutin est un programme inconnu, donc un virus).
## Impossible à supprimer (« Accès refusé »). On peut le bloquer avec une icône.
## Tout le nœud est construit dans le code : pas besoin de scène.

const DESSIN := [
	"......RRRRWW....",
	"....RRRRRRRWW...",
	"..WWWWWWWWWWWW..",
	".gGGGGGGGGGGGGg.",
	".gGWWWGGGGWWWGg.",
	".gGWKKGGGGKKWGg.",
	".gGWKKGGGGKKWGg.",
	".gGGGGGGGGGGGGg.",
	".gGGGKKKKKKGGGg.",
	".gGGKGGGGGGKGGg.",
	"..gGGGGGGGGGGg..",
	"..gGGGRRRRGGGg..",
	"...gGGRYYRGGg...",
	"....gGGRRGGg....",
	".....gGGGGg.....",
	"......gGGg......",
]

@export var vitesse_patrouille: float = 40.0
@export var vitesse_poursuite: float = 85.0
## Distance à laquelle il repère le lutin (horizontale, verticale).
@export var vision: Vector2 = Vector2(220, 48)

var nom := "Antivirus Mamie-Défense 2009"
var en_alerte := false
var _sens := -1.0
var _sprite: Sprite2D
var _gravite := 900.0


func _ready() -> void:
	add_to_group("selectionnable")
	add_to_group("antivirus")
	# Calque 3 : le lutin ne le bloque pas (il le traverse et se fait mal),
	# mais lui se cogne au décor et aux icônes (masque 1).
	collision_layer = 4
	collision_mask = 1
	var forme := RectangleShape2D.new()
	forme.size = Vector2(24, 26)
	var collision := CollisionShape2D.new()
	collision.shape = forme
	add_child(collision)

	_sprite = Sprite2D.new()
	_sprite.texture = PixelArt.texture(DESSIN)
	_sprite.scale = Vector2(1.75, 1.75)
	add_child(_sprite)

	var zone_degats := Area2D.new()
	var forme_degats := RectangleShape2D.new()
	forme_degats.size = Vector2(30, 28)
	var collision_degats := CollisionShape2D.new()
	collision_degats.shape = forme_degats
	zone_degats.add_child(collision_degats)
	zone_degats.body_entered.connect(_sur_corps_entre)
	add_child(zone_degats)


func _physics_process(delta: float) -> void:
	var niveau := get_tree().get_first_node_in_group("niveau")
	var lutin := get_tree().get_first_node_in_group("joueur") as Node2D
	if niveau == null or niveau._etat != "jeu":
		return
	velocity.y = minf(velocity.y + _gravite * delta, 400.0)

	en_alerte = false
	if lutin != null:
		var ecart := lutin.global_position - global_position
		if absf(ecart.x) < vision.x and absf(ecart.y + 12.0) < vision.y:
			en_alerte = true
			_sens = signf(ecart.x) if absf(ecart.x) > 4.0 else _sens

	var vitesse := vitesse_poursuite if en_alerte else vitesse_patrouille
	# Il ne se jette jamais dans le vide : demi-tour au bord (ou arrêt s'il poursuit).
	var vide_devant := is_on_floor() and not test_move(global_transform.translated(Vector2(_sens * 14.0, 0)), Vector2(0, 10))
	if vide_devant:
		if en_alerte:
			vitesse = 0.0
		else:
			_sens = -_sens
	velocity.x = _sens * vitesse
	move_and_slide()
	if is_on_wall() and not en_alerte:
		_sens = -_sens

	_sprite.flip_h = _sens > 0.0
	_sprite.modulate = Color(1.0, 0.55, 0.5) if en_alerte else Color.WHITE
	_sprite.position.y = -absf(sin(Time.get_ticks_msec() / (90.0 if en_alerte else 160.0))) * 2.0


func zone() -> Rect2:
	return Rect2(global_position - Vector2(14, 14), Vector2(28, 28))


func _sur_corps_entre(corps: Node2D) -> void:
	if corps.is_in_group("joueur"):
		get_tree().get_first_node_in_group("niveau").danger_touche("L'antivirus a mis le lutin en quarantaine !")
