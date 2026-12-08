extends CharacterBody2D

## Émis quand le lutin tombe hors de l'écran (le niveau décide quoi faire).
signal tombe
## Lutin_404 : le personnage jouable.
##
## Déplacement de platformer avec :
## - accélération / friction (le lutin ne démarre pas et ne s'arrête pas d'un coup)
## - saut à hauteur variable (relâcher la touche = saut plus court)
## - coyote time (on peut encore sauter juste après avoir quitté le bord)
## - jump buffer (appuyer sur saut juste avant d'atterrir fonctionne quand même)
## - Ctrl+Z : historique des positions, rejoué à l'envers
##
## Tous les réglages sont modifiables dans l'inspecteur de Godot.

@export_group("Déplacement")
@export var vitesse_max: float = 120.0
@export var acceleration: float = 1000.0
@export var friction: float = 1200.0
## Multiplicateur de contrôle en l'air (1 = autant qu'au sol).
@export_range(0.0, 1.0) var controle_air: float = 0.7

@export_group("Saut")
## Hauteur du saut en pixels.
@export var hauteur_saut: float = 76.0
## Temps pour atteindre le sommet du saut (secondes).
@export var duree_montee: float = 0.38
## Temps pour retomber depuis le sommet (secondes). Plus court = chute plus nerveuse.
@export var duree_descente: float = 0.28
@export var coyote_time: float = 0.1
@export var jump_buffer: float = 0.12
@export var vitesse_chute_max: float = 400.0
## Nombre de pixels max dont le lutin peut glisser pour éviter de se cogner la tête dans un coin.
@export var correction_coin: int = 10

@export_group("Ctrl+Z")
## Nombre de secondes que Ctrl+Z peut annuler.
@export var duree_historique: float = 3.0
## Nombre d'images d'historique rejouées à chaque frame pendant le retour en arrière.
@export var vitesse_rembobinage: int = 4

@export_group("Divers")
## En dessous de cette hauteur, le lutin est considéré comme tombé hors de l'écran.
@export var limite_chute: float = 420.0

@onready var sprite: Sprite2D = $Sprite

var _vitesse_saut: float
var _gravite_montee: float
var _gravite_descente: float
var _timer_coyote: float = 0.0
var _timer_buffer: float = 0.0
var _point_depart: Vector2
var _frames: Dictionary
var _temps_anim: float = 0.0
var _pas_precedent := false
var _pied := 0
var _etait_au_sol: bool = true
var _historique: Array = []
var _rembobine: bool = false
var _invincible: float = 0.0

## Mis à true par un ventilateur à chaque image où il souffle sur le lutin.
var souffle := false
## « Ne répond pas » : retard des touches en secondes (0 = normal).
var retard_touches := 0.0
## Bugs aléatoires (réglés par le niveau) :
var touches_inversees := false   # gauche et droite échangées
var mult_vitesse := 1.0          # « turbo »
var mult_gravite := 1.0          # « lune »
var adherence := 1.0             # « glace » : < 1 = ça glisse
var saut_automatique := false    # « touche Espace coincée »
var _entree := {"axe": 0.0, "saut_appui": false, "saut_tenu": false, "bas": false}
var _entrees_en_attente: Array = []


func _ready() -> void:
	# On calcule la gravité à partir de la hauteur et de la durée voulues :
	# c'est plus simple à régler que de deviner une valeur de gravité.
	_vitesse_saut = -2.0 * hauteur_saut / duree_montee
	_gravite_montee = 2.0 * hauteur_saut / (duree_montee * duree_montee)
	_gravite_descente = 2.0 * hauteur_saut / (duree_descente * duree_descente)
	_point_depart = global_position
	_frames = Art.frames_lutin()
	sprite.texture = _frames["immobile"]


func _physics_process(delta: float) -> void:
	if _rembobine:
		_etape_rembobinage()
		return

	_lire_entrees()
	_mettre_a_jour_timers(delta)
	_appliquer_gravite(delta)
	var direction := _gerer_deplacement(delta)
	_gerer_saut()
	_corriger_coin(delta)
	move_and_slide()
	_verifier_atterrissage()
	_verifier_chute()
	_enregistrer_historique()
	_animer(delta, direction)
	_gerer_invincibilite(delta)


# --- Déplacement ---------------------------------------------------------

func _mettre_a_jour_timers(delta: float) -> void:
	if is_on_floor():
		_timer_coyote = coyote_time
	else:
		_timer_coyote -= delta

	# Sur AZERTY, Ctrl+Z utilise la touche Z (= saut) : on ignore le saut quand Ctrl est enfoncé.
	if _entree["saut_appui"]:
		_timer_buffer = jump_buffer
	else:
		_timer_buffer -= delta


## Lit le clavier. Pendant un « Ne répond pas », les touches arrivent en retard.
func _lire_entrees() -> void:
	var maintenant := {
		"axe": Input.get_axis("move_left", "move_right") * (-1.0 if touches_inversees else 1.0),
		# Sur AZERTY, Ctrl+Z utilise la touche Z (= saut) : on ignore le saut quand Ctrl est enfoncé.
		"saut_appui": (Input.is_action_just_pressed("jump") and not Input.is_key_pressed(KEY_CTRL)) or (saut_automatique and is_on_floor()),
		"saut_tenu": Input.is_action_pressed("jump") or saut_automatique,
		"bas": Input.is_action_pressed("move_down"),
		"temps": Time.get_ticks_msec(),
	}
	if retard_touches <= 0.0:
		_entrees_en_attente.clear()
		_entree = maintenant
		return
	_entrees_en_attente.append(maintenant)
	var limite := Time.get_ticks_msec() - int(retard_touches * 1000.0)
	var saut_rate := false
	while _entrees_en_attente.size() > 1 and _entrees_en_attente[0]["temps"] <= limite:
		var vieille: Dictionary = _entrees_en_attente.pop_front()
		saut_rate = saut_rate or vieille["saut_appui"]
		_entree = vieille
	# Un appui sur saut ne doit pas se perdre si plusieurs images sortent d'un coup.
	_entree["saut_appui"] = saut_rate


func _appliquer_gravite(delta: float) -> void:
	# Ventilateur : le souffle remplace la gravité (S pour se laisser tomber).
	if souffle and not _entree["bas"]:
		souffle = false
		velocity.y = move_toward(velocity.y, -210.0, 1500.0 * delta)
		return
	souffle = false
	if is_on_floor() and velocity.y >= 0.0:
		return
	# Si on monte ET qu'on maintient le saut : gravité douce.
	# Sinon (relâché ou en chute) : gravité forte => saut à hauteur variable.
	var gravite := _gravite_descente
	var chute_max := vitesse_chute_max
	if velocity.y < 0.0 and _entree["saut_tenu"]:
		gravite = _gravite_montee
	# S (ou flèche bas) en l'air : on plonge plus vite.
	if _entree["bas"]:
		gravite *= 2.0
		chute_max *= 1.5
	velocity.y = minf(velocity.y + gravite * mult_gravite * delta, chute_max * minf(mult_gravite * 1.4, 1.0))


func _gerer_deplacement(delta: float) -> float:
	var direction: float = _entree["axe"]
	var force := acceleration if direction != 0.0 else friction
	if not is_on_floor():
		force *= controle_air
	if is_on_floor():
		force *= adherence
	velocity.x = move_toward(velocity.x, direction * vitesse_max * mult_vitesse, force * delta)
	return direction


func _gerer_saut() -> void:
	if _timer_buffer > 0.0 and _timer_coyote > 0.0:
		velocity.y = _vitesse_saut
		_timer_buffer = 0.0
		_timer_coyote = 0.0
		_deformer(Vector2(1.6, 2.5))
		Sfx.jouer("jump-1")


## Correction de coin : si la tête va cogner le bord d'une plateforme pendant un saut,
## on décale le lutin de quelques pixels pour qu'il passe à côté (comme dans Celeste).
func _corriger_coin(delta: float) -> void:
	if velocity.y >= 0.0:
		return
	var mouvement := velocity * delta
	var mouvement_horizontal := Vector2(mouvement.x, 0)
	# On ne corrige que si c'est la montée qui cogne (pas un mur sur le côté).
	if not test_move(global_transform, mouvement) or test_move(global_transform, mouvement_horizontal):
		return
	for decalage in range(1, correction_coin + 1):
		for sens in [-1, 1]:
			var essai := Vector2(decalage * sens, 0)
			if not test_move(global_transform, essai) and not test_move(global_transform.translated(essai), mouvement):
				global_position.x += decalage * sens
				return


func _verifier_atterrissage() -> void:
	var au_sol := is_on_floor()
	if au_sol and not _etait_au_sol:
		_deformer(Vector2(2.5, 1.5))
		Sfx.jouer("land-1")
	_etait_au_sol = au_sol


func _verifier_chute() -> void:
	if global_position.y > limite_chute:
		if tombe.get_connections().is_empty():
			reapparaitre()
		else:
			tombe.emit()


## Change l'endroit où le lutin réapparaît (départ du niveau, points de restauration).
func definir_point_depart(position_pieds: Vector2) -> void:
	_point_depart = position_pieds


func reapparaitre() -> void:
	global_position = _point_depart
	velocity = Vector2.ZERO
	_historique.clear()


## Appelé quand un ennemi touche le lutin. Renvoie false s'il était invincible.
func blesser() -> bool:
	if _invincible > 0.0 or _rembobine:
		return false
	reapparaitre()
	_invincible = 1.5
	Sfx.jouer("error")
	return true


# --- Ctrl+Z ---------------------------------------------------------------

func _enregistrer_historique() -> void:
	_historique.append([global_position, velocity])
	var taille_max := int(duree_historique * Engine.physics_ticks_per_second)
	while _historique.size() > taille_max:
		_historique.pop_front()


func peut_rembobiner() -> bool:
	return not _rembobine and _historique.size() > 10


func rembobiner() -> void:
	_rembobine = true
	Sfx.jouer("whoosh")
	sprite.modulate = Color(0.4, 1.0, 1.0, 0.75)


func est_en_rembobinage() -> bool:
	return _rembobine


func _etape_rembobinage() -> void:
	for i in vitesse_rembobinage:
		if _historique.is_empty():
			break
		var etat: Array = _historique.pop_back()
		global_position = etat[0]
		velocity = etat[1]
	if _historique.is_empty():
		_rembobine = false
		sprite.modulate = Color.WHITE


# --- Visuel ---------------------------------------------------------------

func _animer(delta: float, direction: float) -> void:
	if direction != 0.0:
		sprite.flip_h = direction < 0.0

	if not is_on_floor():
		sprite.texture = _frames["saut"]
	elif absf(velocity.x) > 10.0:
		_temps_anim += delta
		var pas := fmod(_temps_anim, 0.24) < 0.12
		if pas != _pas_precedent:
			_pas_precedent = pas
			Sfx.jouer("footstep-1" if _pied == 0 else "footstep-2")
			_pied = 1 - _pied
		sprite.texture = _frames["course_1"] if pas else _frames["course_2"]
	else:
		_temps_anim = 0.0
		sprite.texture = _frames["immobile"]


func _deformer(echelle: Vector2) -> void:
	# Petit effet « squash & stretch » : le sprite est à l'échelle 2 au repos.
	sprite.scale = echelle
	var tween := create_tween()
	tween.tween_property(sprite, "scale", Vector2(2, 2), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _gerer_invincibilite(delta: float) -> void:
	if _invincible > 0.0:
		_invincible -= delta
		sprite.visible = int(_invincible * 12.0) % 2 == 0
		if _invincible <= 0.0:
			sprite.visible = true
