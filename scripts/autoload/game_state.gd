extends Node
## État global du jeu (chargé automatiquement, accessible partout via `GameState`).
##
## - La batterie de l'ordinateur de Mamie : chronomètre + ressource des pouvoirs.
## - La progression : niveau en cours, statistiques de la partie.

signal batterie_changee(valeur: float)
signal batterie_vide

const SCENE_TITRE := "res://scenes/menu/titre.tscn"
const SCENE_NIVEAU := "res://scenes/levels/niveau.tscn"
const SCENE_SECRET := "res://scenes/secret/enfants.tscn"

## Coût de chaque pouvoir, en pourcentage de batterie.
const COUT_POUVOIRS := {
	"copy": 3.0,
	"paste": 5.0,
	"undo": 8.0,
	"delete": 4.0,
	"glisser": 3.0,
	"taille": 2.0,
	"kill": 5.0,
}

## Pourcentage perdu chaque seconde (réglé par chaque niveau).
var decharge_par_seconde: float = 0.6
var batterie: float = 100.0
var en_jeu: bool = true
## Pic de corruption visuelle (0 à 1) déclenché par les pouvoirs. Redescend tout seul.
var flash_glitch: float = 0.0

# --- Progression de la partie ---
var niveau_actuel: int = 0
var temps_total: float = 0.0
var corbeille_total: int = 0
var plantages_total: int = 0
var redemarrages: int = 0
## Console cachée : débloquée en copiant l'icône secrète du niveau 3.
var console_debloquee: bool = false
## Secondes restantes pendant lesquelles la batterie se vide plus vite (aide de la console).
var drain_accelere := 0.0
const FACTEUR_DRAIN_ACCELERE := 2.0
## Pour les tests : remplace les données du niveau (Dictionary) si défini.
var niveau_test: Variant = null


func _ready() -> void:
	# On garde les touches par défaut du projet avant de les remplacer par les réglages du joueur.
	for action in ACTIONS_TOUCHES:
		_touches_defaut[action] = InputMap.action_get_events(action)
	charger_options()


func _process(delta: float) -> void:
	flash_glitch = maxf(flash_glitch - delta * 2.5, 0.0)
	if en_jeu:
		var facteur := FACTEUR_DRAIN_ACCELERE if drain_accelere > 0.0 else 1.0
		drain_accelere = maxf(drain_accelere - delta, 0.0)
		_modifier_batterie(-decharge_par_seconde * facteur * delta)


# --- Progression ----------------------------------------------------------

func nouvelle_partie() -> void:
	partie_suspendue = {}
	niveau_actuel = 0
	temps_total = 0.0
	corbeille_total = 0
	plantages_total = 0
	redemarrages = 0
	console_debloquee = false
	get_tree().change_scene_to_file(SCENE_NIVEAU)


## Renvoie true uniquement la première fois (pour afficher le message une seule fois).
func debloquer_console() -> bool:
	if console_debloquee:
		return false
	console_debloquee = true
	return true


func niveau_suivant() -> void:
	niveau_actuel += 1
	get_tree().change_scene_to_file(SCENE_NIVEAU)


func recommencer_niveau() -> void:
	redemarrages += 1
	get_tree().reload_current_scene()


func retour_titre() -> void:
	niveau_test = null
	en_jeu = false
	batterie = 100.0
	flash_glitch = 0.0
	batterie_changee.emit(batterie)
	get_tree().change_scene_to_file(SCENE_TITRE)


# --- Batterie -------------------------------------------------------------

func accelerer_drain(duree: float) -> void:
	drain_accelere = duree


## Essaie de payer un pouvoir. Renvoie false s'il n'y a plus assez de batterie.
func consommer_pouvoir(nom: String) -> bool:
	var cout: float = COUT_POUVOIRS.get(nom, 0.0)
	if not en_jeu or batterie < cout:
		return false
	_modifier_batterie(-cout)
	flash()
	return true


func retirer(montant: float) -> void:
	if en_jeu:
		_modifier_batterie(-montant)
		flash()


func ajouter(montant: float) -> void:
	if en_jeu:
		_modifier_batterie(montant)


func flash(force: float = 0.7) -> void:
	flash_glitch = maxf(flash_glitch, force)


func arreter() -> void:
	en_jeu = false


func reinitialiser(decharge: float = 0.6) -> void:
	decharge_par_seconde = decharge
	batterie = 100.0
	en_jeu = true
	flash_glitch = 0.0
	batterie_changee.emit(batterie)


func _modifier_batterie(delta_batterie: float) -> void:
	batterie = clampf(batterie + delta_batterie, 0.0, 100.0)
	batterie_changee.emit(batterie)
	if batterie <= 0.0 and en_jeu:
		en_jeu = false
		batterie_vide.emit()


# --- Modes de jeu -----------------------------------------------------------

const SCENE_EDITEUR := "res://scenes/editeur/editeur.tscn"
## Fichiers de sauvegarde (les tests les remplacent pour ne pas toucher à ceux du joueur).
var fichier_records := "user://records.cfg"
var fichier_carte := "user://carte_perso.txt"

## "histoire", "infini" ou "perso" (carte du créateur de niveaux).
var mode: String = "histoire"
## Carte en cours dans le créateur de niveaux (gardée quand on va la tester).
var carte_editeur: Dictionary = {}
## Partie quittée avec Échap (histoire ou infini), reprenable depuis le menu.
var partie_suspendue: Dictionary = {}


func lancer_histoire() -> void:
	mode = "histoire"
	niveau_test = null
	nouvelle_partie()


func lancer_infini() -> void:
	partie_suspendue = {}
	mode = "infini"
	niveau_test = Infini.donnees()
	temps_total = 0.0
	get_tree().change_scene_to_file(SCENE_NIVEAU)


func lancer_perso(donnees_niveau: Dictionary) -> void:
	mode = "perso"
	niveau_test = donnees_niveau
	temps_total = 0.0
	get_tree().change_scene_to_file(SCENE_NIVEAU)


## Fosse secrète de « Le Bureau » : mini-scène cachée, puis retour au niveau (recommencé).
func lancer_secret_enfants() -> void:
	en_jeu = false
	get_tree().change_scene_to_file.call_deferred(SCENE_SECRET)


func ouvrir_editeur() -> void:
	en_jeu = false
	mode = "perso"
	niveau_test = null
	get_tree().change_scene_to_file(SCENE_EDITEUR)


## Échap pendant un niveau : retour à l'éditeur pour une carte perso, sinon au menu (partie reprenable).
func quitter_niveau() -> void:
	if mode == "perso":
		ouvrir_editeur()
		return
	partie_suspendue = {"mode": mode, "niveau_actuel": niveau_actuel, "niveau_test": niveau_test, "temps_total": temps_total}
	retour_titre()


## Relance la partie suspendue (le niveau repart de son début).
func reprendre_partie() -> void:
	if partie_suspendue.is_empty():
		return
	mode = partie_suspendue["mode"]
	niveau_actuel = partie_suspendue["niveau_actuel"]
	niveau_test = partie_suspendue["niveau_test"]
	temps_total = partie_suspendue["temps_total"]
	partie_suspendue = {}
	get_tree().change_scene_to_file(SCENE_NIVEAU)


func definir_batterie(valeur: float) -> void:
	_modifier_batterie(valeur - batterie)


func record_infini() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(fichier_records) != OK:
		return 0
	return int(cfg.get_value("infini", "distance", 0))


## Enregistre la distance si c'est un record. Renvoie true si c'est un nouveau record.
func proposer_record_infini(distance: int) -> bool:
	if distance <= record_infini():
		return false
	var cfg := ConfigFile.new()
	cfg.load(fichier_records)
	cfg.set_value("infini", "distance", distance)
	cfg.save(fichier_records)
	return true


# --- Options (son et touches) -----------------------------------------------

const FICHIER_OPTIONS := "user://options.cfg"
## Actions reconfigurables, avec leur nom affiché dans le menu Options.
const ACTIONS_TOUCHES := {
	"move_left": "Aller à gauche",
	"move_right": "Aller à droite",
	"jump": "Sauter",
	"move_down": "Descendre",
	"copy": "Copier",
	"paste": "Coller",
	"delete": "Supprimer",
	"undo": "Annuler",
	"restart": "Recommencer",
}
## Vrai au retour du menu Options : le titre affiche directement le menu, sans rejouer l'intro.
var retour_depuis_options := false
## Vrai une fois l'intro de démarrage jouée (elle ne se rejoue pas au retour au menu).
var intro_faite := false
var son_actif := true
## Volume en pourcentage (0 à 100).
var volume := 100
var _touches_defaut := {}


func charger_options() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(FICHIER_OPTIONS) == OK:
		son_actif = cfg.get_value("son", "actif", true)
		volume = clampi(cfg.get_value("son", "volume", 100), 0, 100)
		for action in ACTIONS_TOUCHES:
			if cfg.has_section_key("touches", action):
				var combinaisons: Array = cfg.get_value("touches", action)
				InputMap.action_erase_events(action)
				for c in combinaisons:
					InputMap.action_add_event(action, _vers_evenement(c))
	appliquer_audio()


func sauver_options() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("son", "actif", son_actif)
	cfg.set_value("son", "volume", volume)
	for action in ACTIONS_TOUCHES:
		var combinaisons: Array = []
		for e in InputMap.action_get_events(action):
			if e is InputEventKey:
				combinaisons.append(_depuis_evenement(e))
		cfg.set_value("touches", action, combinaisons)
	cfg.save(FICHIER_OPTIONS)


func appliquer_audio() -> void:
	AudioServer.set_bus_mute(0, not son_actif)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume / 100.0, 0.0001)))


## Applique et sauvegarde les options.
## touches : action -> Array d'InputEventKey (remplace les touches actuelles de chaque action).
func appliquer_options(son: bool, pourcentage: int, touches: Dictionary) -> void:
	son_actif = son
	volume = clampi(pourcentage, 0, 100)
	for action in touches:
		InputMap.action_erase_events(action)
		for e in touches[action]:
			InputMap.action_add_event(action, e.duplicate())
	appliquer_audio()
	sauver_options()


## Touches actuellement actives : action -> Array d'InputEventKey.
func touches_actuelles() -> Dictionary:
	var resultat := {}
	for action in ACTIONS_TOUCHES:
		resultat[action] = _touches_clavier(InputMap.action_get_events(action))
	return resultat


## Touches par défaut : action -> Array d'InputEventKey.
func touches_par_defaut() -> Dictionary:
	var resultat := {}
	for action in ACTIONS_TOUCHES:
		resultat[action] = _touches_clavier(_touches_defaut[action])
	return resultat


func _touches_clavier(evenements: Array) -> Array:
	var resultat: Array = []
	for e in evenements:
		if e is InputEventKey:
			resultat.append(e.duplicate())
	return resultat


func _depuis_evenement(e: InputEventKey) -> Array:
	return [e.keycode, e.ctrl_pressed, e.alt_pressed, e.shift_pressed]


func _vers_evenement(c: Array) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = c[0]
	e.ctrl_pressed = c[1]
	e.alt_pressed = c[2]
	e.shift_pressed = c[3]
	return e
