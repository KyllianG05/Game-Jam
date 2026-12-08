class_name Sfx
extends RefCounted
## Sons d'action, d'interface (bibliothèques Tyrbo, CC0) et carillons de Noël synthétisés.
## Le bus Master est coupé / réglé par le menu Options.

const DOSSIERS := [
	"res://assets/sons/tyrbo-interface-sounds/ogg/",
	"res://assets/sons/tyrbo-jump-movement-sounds/ogg/",
]
const FREQ_ECHANTILLONNAGE := 22050

static var _cache: Dictionary = {}


## nom : nom du fichier sans extension (ex. "jump-1") ou carillon ("noel_cadeau", "noel_victoire", "noel_ouverture").
static func jouer(nom: String, volume_db: float = 0.0) -> void:
	var flux := _charger(nom)
	if flux == null:
		return
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = flux
	lecteur.volume_db = volume_db
	var racine := (Engine.get_main_loop() as SceneTree).root
	racine.add_child(lecteur)
	lecteur.finished.connect(lecteur.queue_free)
	lecteur.play()


## Renvoie une piste boîte à musique « Vive le vent » bouclée (pour le menu et Enfants.exe).
static func boite_a_musique_noel() -> AudioStreamWAV:
	if _cache.has("_boite_noel"):
		return _cache["_boite_noel"]
	# Mélodie « Vive le vent » (refrain complet en Do majeur : [fréquence Hz, durée en s])
	const E5 := 659.25
	const G5 := 783.99
	const C5 := 523.25
	const D5 := 587.33
	const F5 := 698.46
	const A5 := 880.00
	const B5 := 987.77
	const C6 := 1046.50
	const T := 0.22
	var notes := [
		# Vive le vent, vive le vent, vive le vent d'hiver
		[E5, T], [E5, T], [E5, T * 2.0],
		[E5, T], [E5, T], [E5, T * 2.0],
		[E5, T], [G5, T], [C5, T * 1.5], [D5, T * 0.5], [E5, T * 3.5], [0.0, T * 0.5],
		# Qui s'en va sifflant, soufflant dans les grands sapins verts
		[F5, T], [F5, T], [F5, T * 1.5], [F5, T * 0.5],
		[F5, T], [E5, T], [E5, T], [E5, T * 0.5], [E5, T * 0.5],
		[E5, T], [D5, T], [D5, T], [E5, T], [D5, T * 2.0], [G5, T * 2.0],
		# Vive le vent, vive le vent, vive le vent d'hiver
		[E5, T], [E5, T], [E5, T * 2.0],
		[E5, T], [E5, T], [E5, T * 2.0],
		[E5, T], [G5, T], [C5, T * 1.5], [D5, T * 0.5], [E5, T * 3.5], [0.0, T * 0.5],
		# Boule de neige et jour de l'an, et bonne année grand-mère !
		[F5, T], [F5, T], [F5, T * 1.5], [F5, T * 0.5],
		[F5, T], [E5, T], [E5, T], [E5, T * 0.5], [E5, T * 0.5],
		[G5, T], [G5, T], [F5, T], [D5, T], [C5, T * 3.2], [C6, T * 0.4], [0.0, T * 0.4],
	]
	var wav := _synthetiser_carillon(notes, 0.16, true)
	_cache["_boite_noel"] = wav
	return wav


static func _charger(nom: String) -> AudioStream:
	if _cache.has(nom):
		return _cache[nom]
	match nom:
		"noel_cadeau":
			_cache[nom] = _synthetiser_carillon([[1046.5, 0.07], [1318.5, 0.07], [1568.0, 0.18]], 0.24, false)
			return _cache[nom]
		"noel_ouverture":
			_cache[nom] = _synthetiser_carillon([[783.99, 0.08], [987.77, 0.08], [1174.66, 0.08], [1567.98, 0.22]], 0.22, false)
			return _cache[nom]
		"noel_victoire":
			_cache[nom] = _synthetiser_carillon([
				[659.25, 0.11], [659.25, 0.11], [659.25, 0.20],
				[659.25, 0.11], [783.99, 0.11], [523.25, 0.14], [587.33, 0.08], [659.25, 0.34]
			], 0.24, false)
			return _cache[nom]
	for dossier in DOSSIERS:
		var chemin: String = dossier + nom + ".ogg"
		if ResourceLoader.exists(chemin):
			_cache[nom] = load(chemin)
			return _cache[nom]
	push_warning("Son introuvable : " + nom)
	return null


## Génère un son de clochettes / boîte à musique rétro PC en PCM 16 bits.
static func _synthetiser_carillon(notes: Array, volume: float, boucler: bool) -> AudioStreamWAV:
	var duree_totale := 0.0
	for n in notes:
		duree_totale += float(n[1])
	var total := maxi(int(duree_totale * FREQ_ECHANTILLONNAGE), 1)
	var octets := PackedByteArray()
	octets.resize(total * 2)
	var curseur := 0
	for idx in notes.size():
		var freq: float = notes[idx][0]
		var duree: float = notes[idx][1]
		var nb := int(duree * FREQ_ECHANTILLONNAGE)
		# Basse douce d'accompagnement toutes les 4 notes sur la boîte à musique.
		var freq_basse := (261.63 if (idx / 4) % 2 == 0 else 196.0) if boucler else 0.0
		for i in nb:
			if curseur >= total:
				break
			var t := float(i) / FREQ_ECHANTILLONNAGE
			var s := 0.0
			if freq > 0.0:
				var env := exp(-t * 7.5) * minf(t * 180.0, 1.0)
				# Harmoniques cristallines façon clochette / boîte à musique + léger grelot
				s = (sin(TAU * freq * t) + 0.35 * sin(TAU * freq * 2.0 * t) + 0.14 * sin(TAU * freq * 3.01 * t)) * env
				if not boucler and t < 0.045:
					s += sin(TAU * 4800.0 * t) * sin(TAU * 6100.0 * t) * (1.0 - t / 0.045) * 0.22
			if freq_basse > 0.0:
				var env_b := exp(-t * 4.5) * 0.25
				s += sin(TAU * freq_basse * t) * env_b
			var val := clampi(int(s * volume * 32767.0), -32767, 32767)
			octets.encode_s16(curseur * 2, val)
			curseur += 1
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = FREQ_ECHANTILLONNAGE
	wav.stereo = false
	wav.data = octets
	if boucler:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = total
	return wav
