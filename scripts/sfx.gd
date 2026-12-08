class_name Sfx
extends RefCounted
## Sons d'action et d'interface (bibliothèques Tyrbo, CC0). Le bus Master est coupé par les options.

const DOSSIERS := [
	"res://assets/sons/tyrbo-interface-sounds/ogg/",
	"res://assets/sons/tyrbo-jump-movement-sounds/ogg/",
]

static var _cache: Dictionary = {}


## nom : nom du fichier sans extension (ex. "jump-1").
static func jouer(nom: String) -> void:
	var flux := _charger(nom)
	if flux == null:
		return
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = flux
	var racine := (Engine.get_main_loop() as SceneTree).root
	racine.add_child(lecteur)
	lecteur.finished.connect(lecteur.queue_free)
	lecteur.play()


static func _charger(nom: String) -> AudioStream:
	if _cache.has(nom):
		return _cache[nom]
	for dossier in DOSSIERS:
		var chemin: String = dossier + nom + ".ogg"
		if ResourceLoader.exists(chemin):
			_cache[nom] = load(chemin)
			return _cache[nom]
	push_warning("Son introuvable : " + nom)
	return null
