extends Node2D
## Boss final : « Mise à jour en cours... Ne pas éteindre l'ordinateur ».
##
## La barre de progression monte toute seule. Si elle atteint 100 % : défaite.
## Le lutin doit toucher APPUIS_REQUIS boutons « Reporter » (un seul visible à la fois),
## pendant que la mise à jour lâche des fichiers .dll sur lui.

const PROJECTILE := preload("res://scenes/ennemis/projectile.tscn")
const APPUIS_REQUIS := 6
const MESSAGES := [
	"Mise à jour reportée de 10 minutes. Elle n'a pas aimé.",
	"Rappel dans 1 heure. La mise à jour s'énerve !",
	"Rappel demain. Elle sort l'artillerie lourde !",
	"Rappel dans 3 jours. ELLE EST FURIEUSE.",
	"Rappel la semaine prochaine. Elle appelle l'antivirus à l'aide !",
	"Rappel... jamais ? La mise à jour s'effondre !",
]

## Pourcentage gagné par seconde par la mise à jour.
@export var vitesse: float = 1.2
## Pourcentage retiré à chaque bouton « Reporter ».
@export var recul: float = 18.0

var progression := 0.0
var appuis := 0
var _boutons: Array = []
var _actif: Node = null
var _demarre := false
var _fini := false
var _timer_tir := 2.0

@onready var barre: ColorRect = $Fenetre/BarreFond/Barre
@onready var label_etape: Label = $Fenetre/Etape
@onready var fenetre: Node2D = $Fenetre


func demarrer(boutons: Array) -> void:
	_boutons = boutons
	for b in _boutons:
		b.appuye.connect(_sur_appui)
	_demarre = true
	_activer_suivant()


func _process(delta: float) -> void:
	_maj_visuel()
	if not _demarre or _fini:
		return
	var niveau := get_tree().get_first_node_in_group("niveau")
	if niveau._etat != "jeu":
		return

	progression += vitesse * (1.0 + appuis * 0.2) * delta
	if progression >= 100.0:
		progression = 100.0
		_fini = true
		niveau.boss_defaite()
		return

	_timer_tir -= delta
	if _timer_tir <= 0.0:
		_timer_tir = lerpf(1.6, 0.55, float(appuis) / APPUIS_REQUIS)
		_tirer()
		if appuis >= 3:
			_tirer()


func _maj_visuel() -> void:
	barre.size.x = ((barre.get_parent() as Control).size.x - 2.0) * progression / 100.0
	var etape := 1 + int(progression * 2.46)
	label_etape.text = "Installation de la mise à jour %d sur 247...  (%d %%)" % [etape, int(progression)]
	# La fenêtre tremble de plus en plus quand la barre approche de 100 %.
	var tremblement := maxf(progression - 60.0, 0.0) / 40.0 * 2.0
	fenetre.position = Vector2(randf_range(-tremblement, tremblement), randf_range(-tremblement, tremblement))


func _tirer() -> void:
	var p := PROJECTILE.instantiate()
	p.art = "dll"
	p.direction = Vector2(randf_range(-0.2, 0.2), 1.0).normalized()
	p.vitesse = randf_range(85.0, 135.0)
	p.duree_vie = 3.5
	p.message = "Une boule de Noël .dll vous est tombée dessus. Ça pique !"
	p.position = Vector2(randf_range(40.0, 600.0), 106.0)
	get_parent().add_child(p)


func _activer_suivant() -> void:
	var choix := _boutons.filter(func(b): return b != _actif)
	_actif = choix.pick_random()
	_actif.activer()


func _sur_appui() -> void:
	if _fini:
		return
	appuis += 1
	progression = maxf(progression - recul, 0.0)
	GameState.flash(0.9)
	var niveau := get_tree().get_first_node_in_group("niveau")
	niveau.boss_progression(MESSAGES[mini(appuis - 1, MESSAGES.size() - 1)])
	if appuis >= APPUIS_REQUIS:
		_fini = true
		_vaincu(niveau)
	else:
		_activer_suivant()


func _vaincu(niveau: Node) -> void:
	# La fenêtre de mise à jour s'écrase, puis le niveau se termine.
	for p in get_tree().get_nodes_in_group("danger"):
		p.queue_free()
	var tween := create_tween()
	tween.tween_property(fenetre, "scale", Vector2(1.0, 0.02), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(fenetre, "modulate:a", 0.0, 0.2)
	tween.tween_interval(1.5)
	tween.tween_callback(niveau.terminer_niveau)
