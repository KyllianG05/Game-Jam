extends Area2D
## Bouton « Reporter » du boss. Invisible tant que le boss ne l'active pas.

signal appuye

var actif := false


func _ready() -> void:
	visible = false
	body_entered.connect(_sur_corps_entre)


func _process(_delta: float) -> void:
	if actif:
		var pulse := 1.0 + sin(Time.get_ticks_msec() / 120.0) * 0.08
		scale = Vector2(pulse, pulse)


func activer() -> void:
	actif = true
	visible = true
	scale = Vector2(0.1, 0.1)
	# Si le lutin est déjà dessus, il faut quand même pouvoir l'appuyer.
	for corps in get_overlapping_bodies():
		_sur_corps_entre.call_deferred(corps)


func _sur_corps_entre(corps: Node2D) -> void:
	if actif and corps.is_in_group("joueur"):
		actif = false
		visible = false
		appuye.emit()
