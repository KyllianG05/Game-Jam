extends AnimatableBody2D
## Plateforme « diaporama » qui fait des allers-retours. Le lutin est transporté dessus.

## Déplacement total (de la position de départ jusqu'au bout).
@export var deplacement: Vector2 = Vector2(96, 0)
## Durée d'un aller simple, en secondes.
@export var duree: float = 2.5

var _depart: Vector2
var _temps := 0.0


func _ready() -> void:
	_depart = position


func _physics_process(delta: float) -> void:
	_temps += delta
	# Va-et-vient en douceur (ralentit aux extrémités).
	var f := 0.5 - 0.5 * cos(_temps * PI / duree)
	position = _depart + deplacement * f
