extends SceneTree
# Tests automatiques du jeu complet. Lancer depuis le dossier du projet :
#   Godot_v4.7.2-stable_win64_console.exe --path . --script res://tests/test_runner.gd
# Captures d'écran enregistrées dans tests/captures/.

var gs: Node
var niveau: Node2D
var lutin: CharacterBody2D
var erreurs := 0
var dossier := ""


func _initialize() -> void:
	dossier = ProjectSettings.globalize_path("res://tests/captures")
	DirAccess.make_dir_recursive_absolute(dossier)
	gs = root.get_node("GameState")
	# Fichiers de test : on ne touche pas au record ni à la carte du joueur.
	gs.fichier_records = "user://test_records.cfg"
	gs.fichier_carte = "user://test_carte_perso.txt"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(gs.fichier_records))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(gs.fichier_carte))
	_lancer.call_deferred()


func _lancer() -> void:
	await _test_sauts()
	await _test_vues_niveaux()
	await _test_niveau_1()
	await _test_niveau_2()
	await _test_niveau_3()
	await _test_bouclier()
	await _test_bugs()
	await _test_sauvegarde()
	await _test_niveau_4()
	await _test_boss()
	await _test_infini()
	await _test_editeur()
	await _test_editeur_souris()
	await _test_titre()
	print("=== TESTS TERMINÉS : %d erreur(s) ===" % erreurs)
	quit()


# --- Outils -------------------------------------------------------------------

func _attendre(n: int) -> void:
	for i in n:
		await process_frame


func _charger(index: int, test: Variant = null) -> void:
	gs.niveau_test = test
	gs.mode = "histoire"
	gs.niveau_actuel = index
	change_scene_to_file("res://scenes/levels/niveau.tscn")
	await _attendre(6)
	niveau = current_scene
	lutin = niveau.get_node("Lutin")
	niveau.set("_timer_bug", 9999.0)  # pas de bug aléatoire pendant les tests


func _carte_test(carte: Array) -> Dictionary:
	return {"titre": "Test", "carte": carte, "decharge": 0.0, "icones": [["Test", "dossier"]], "notes": []}


func _teleporter(p: Vector2) -> void:
	lutin.global_position = p
	lutin.velocity = Vector2.ZERO
	lutin.get("_historique").clear()


func _touche(code: Key, ctrl: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.ctrl_pressed = ctrl
	ev.pressed = true
	Input.parse_input_event(ev)
	var relache: InputEventKey = ev.duplicate()
	relache.pressed = false
	Input.parse_input_event(relache)
	await _attendre(3)


func _verifier(condition: bool, description: String) -> void:
	print(("OK    " if condition else "ECHEC ") + description)
	if not condition:
		erreurs += 1


func _capture(nom: String) -> void:
	await _attendre(2)
	root.get_texture().get_image().save_png(dossier.path_join(nom + ".png"))


func _compter(groupe: String) -> int:
	var n := 0
	for o in get_nodes_in_group(groupe):
		if not o.has_meta("supprime"):
			n += 1
	return n


## Comme un vrai joueur : court vers la droite et saute juste avant le bord (x_bord).
func _saut_avec_elan(x_bord: float, frames_apres: int = 60) -> void:
	Input.action_press("move_right")
	var garde := 0
	while lutin.global_position.x < x_bord - 2.0 and garde < 300:
		await process_frame
		garde += 1
	Input.action_press("jump")
	await _attendre(28)
	Input.action_release("jump")
	await _attendre(frames_apres)
	Input.action_release("move_right")
	await _attendre(20)


func _saut(direction: String, frames_course_avant: int, frames: int) -> void:
	Input.action_press(direction)
	await _attendre(frames_course_avant)
	Input.action_press("jump")
	await _attendre(frames)
	Input.action_release("jump")
	Input.action_release(direction)
	await _attendre(40)


# --- Tests ----------------------------------------------------------------------

func _test_sauts() -> void:
	print("--- Sauts (vrais appuis clavier) ---")
	# A : monter de 2 cases avec 1 case d'écart.
	await _charger(0, _carte_test([
		"..........", "..........", "..........", "..........", "..........",
		"..........", "....#.....", "..........", "###.L.....", "==========",
	]))
	_teleporter(Vector2(80, 256))
	await _saut("move_right", 4, 30)
	_verifier(lutin.is_on_floor() and absf(lutin.global_position.y - 192.0) < 2.0, "monter de 2 cases avec 1 case d'écart (y=%.0f)" % lutin.global_position.y)

	# B : même hauteur, trou de 2 cases.
	await _charger(0, _carte_test([
		"..........", "..........", "..........", "..........", "..........",
		"..........", "..........", "..........", "###..###L.", "==========",
	]))
	_teleporter(Vector2(20, 256))
	await _saut_avec_elan(96.0, 0)
	_verifier(lutin.is_on_floor() and absf(lutin.global_position.y - 256.0) < 2.0 and lutin.global_position.x > 150.0, "sauter un trou de 2 cases (x=%.0f y=%.0f)" % [lutin.global_position.x, lutin.global_position.y])

	# C : traverser une barre d'outils par en dessous.
	await _charger(0, _carte_test([
		"..........", "..........", "..........", "..........", "..........",
		"..........", "..........", "...----...", "....L.....", "==========",
	]))
	await _saut("move_right", 0, 30)
	_verifier(lutin.is_on_floor() and absf(lutin.global_position.y - 224.0) < 2.0, "monter sur une barre d'outils par en dessous (y=%.0f)" % lutin.global_position.y)


func _test_vues_niveaux() -> void:
	print("--- Construction des 5 niveaux ---")
	for i in 5:
		await _charger(i)
		var d: Dictionary = niveau.donnees
		var attendus := 0
		for ligne in d["carte"]:
			attendus += (ligne as String).count("c")
		_verifier(niveau.get("_cadeaux_total") == attendus, "niveau %d « %s » : %d cadeaux construits" % [i + 1, d["titre"], attendus])
		# Vue d'ensemble du niveau entier.
		niveau.camera_libre = true
		var cam: Camera2D = niveau.get_node("Camera")
		cam.position_smoothing_enabled = false
		cam.limit_left = -10000
		cam.limit_top = -10000
		cam.limit_right = 10000
		cam.limit_bottom = 10000
		var z := minf(640.0 / niveau.largeur, 360.0 / (niveau.hauteur + 40.0))
		z = minf(z, 1.0)
		cam.zoom = Vector2(z, z)
		cam.global_position = Vector2(niveau.largeur / 2.0, niveau.hauteur / 2.0)
		niveau.get_node("HUD").visible = false
		niveau.get_node("EcranCRT").visible = false
		await _capture("vue_niveau_%d" % (i + 1))


func _sauter_sur_place(frames: int = 30) -> void:
	Input.action_press("jump")
	await _attendre(frames)
	Input.action_release("jump")
	await _attendre(40)


func _retirer_antivirus() -> void:
	for a in get_nodes_in_group("antivirus"):
		a.free()


func _icone_a(p: Vector2) -> Node2D:
	for o in get_nodes_in_group("selectionnable"):
		if o.has_method("taille_pour") and o.global_position.distance_to(p) < 4.0:
			return o
	return null


func _test_niveau_1() -> void:
	print("--- Niveau 1 : copier-coller, glisser-déposer, mot de passe ---")
	await _charger(0)
	await _attendre(200)  # la carte de titre disparaît
	await _capture("n1_debut")
	# Copier « Mails Mamie » (r4 c15) et coller en r2 c16.
	niveau.souris_test = Vector2(15 * 32 + 16, 4 * 32 + 16)
	await _touche(KEY_C, true)
	niveau.souris_test = Vector2(16 * 32 + 16, 2 * 32 + 16)
	await _touche(KEY_V, true)
	await _attendre(20)
	var copie := false
	for o in niveau.objets.get_children():
		if str(o.get("nom")).begins_with("Copie de"):
			copie = true
	_verifier(copie, "Ctrl+C / Ctrl+V collent une icône")
	await _capture("n1_colle")
	_teleporter(Vector2(15 * 32 + 10, 4 * 32))
	var avant: int = niveau.get("_cadeaux_ramasses")
	await _saut("move_right", 0, 18)
	_verifier(lutin.is_on_floor() and absf(lutin.global_position.y - 64.0) < 2.0, "saut sur l'icône collée (y=%.0f)" % lutin.global_position.y)
	Input.action_press("move_right")
	await _attendre(8)
	Input.action_release("move_right")
	await _attendre(20)
	Input.action_press("jump")
	await _attendre(40)
	Input.action_release("jump")
	await _attendre(40)
	_verifier(niveau.get("_cadeaux_ramasses") == avant + 1, "le cadeau tout en haut s'attrape depuis l'icône collée")
	# Suppr sur le spam.
	var spam: Node2D = get_nodes_in_group("spam")[0]
	niveau.souris_test = spam.global_position
	await _touche(KEY_DELETE, false)
	await _attendre(20)
	_verifier(_compter("spam") == 0, "Suppr supprime le spam")
	# Ctrl+Z.
	_teleporter(Vector2(300, 288))
	Input.action_press("move_left")
	await _attendre(40)
	Input.action_release("move_left")
	var x_avant := lutin.global_position.x
	await _touche(KEY_Z, true)
	await _attendre(60)
	_verifier(lutin.global_position.x > x_avant + 20.0, "Ctrl+Z ramène le lutin en arrière")
	# Glisser-déposer : impossible si le lutin est dessus.
	var ordi := _icone_a(Vector2(20 * 32 + 16, 8 * 32 + 16))
	_teleporter(Vector2(20 * 32 + 16, 8 * 32))
	await _attendre(10)
	niveau.souris_test = ordi.global_position
	await _attendre(2)
	niveau.commencer_glisser()
	_verifier(niveau.get("_glisse") == null, "on ne peut pas déplacer l'icône sous les pieds du lutin")
	# Vrai glisser-déposer à la souris (clic maintenu, déplacement, relâchement).
	_teleporter(Vector2(17 * 32, 288))
	await _attendre(5)
	var batterie_avant: float = gs.batterie
	await _clic_souris(true)
	_verifier(niveau.get("_glisse") == ordi, "clic maintenu : Mon Ordi est attrapé")
	niveau.souris_test = Vector2(22 * 32 + 16, 7 * 32 + 16)
	await _attendre(5)
	await _capture("n1_glisser")
	await _clic_souris(false)
	await _attendre(3)
	_verifier(ordi.global_position.distance_to(Vector2(22 * 32 + 16, 7 * 32 + 16)) < 1.0 and gs.batterie < batterie_avant - 2.5, "Mon Ordi déplacé en r7 c22 (et la batterie a payé)")
	# Déposer sur un obstacle : l'icône revient.
	niveau.souris_test = ordi.global_position
	await _attendre(2)
	niveau.commencer_glisser()
	niveau.souris_test = Vector2(23 * 32 + 16, 5 * 32 + 16)  # le rebord
	await _attendre(3)
	niveau.lacher()
	_verifier(ordi.global_position.distance_to(Vector2(22 * 32 + 16, 7 * 32 + 16)) < 1.0, "déposer sur le rebord est refusé : l'icône revient")
	# Le dossier verrouillé bloque sans mot de passe.
	_teleporter(Vector2(24 * 32 + 10, 288))
	Input.action_press("move_right")
	await _attendre(30)
	Input.action_release("move_right")
	_verifier(_compter("dossier_verrouille") == 9 and lutin.global_position.x < 25 * 32, "sans mot de passe, le dossier verrouillé bloque")
	# Depuis Mon Ordi déplacé : sauter sur le rebord (le post-it est dessus).
	_teleporter(Vector2(22 * 32 + 20, 7 * 32))
	await _saut("move_right", 0, 30)
	_verifier(lutin.is_on_floor() and absf(lutin.global_position.y - 160.0) < 2.0, "de Mon Ordi au rebord (y=%.0f)" % lutin.global_position.y)
	_verifier(niveau.get("_mots_de_passe").size() == 1, "le post-it donne un mot de passe")
	Input.action_press("move_right")
	await _attendre(30)
	Input.action_release("move_right")
	await _attendre(20)
	_verifier(_compter("dossier_verrouille") == 0, "le mot de passe ouvre tout le dossier verrouillé")
	await _capture("n1_dossier_ouvert")
	# Ramasser tout puis sortir.
	for c in get_nodes_in_group("cadeau"):
		if not c.has_meta("supprime"):
			_teleporter(c.global_position + Vector2(0, 12))
			await _attendre(4)
	_teleporter(Vector2(28 * 32 + 16, 288))
	await _attendre(10)
	_verifier(niveau.get("_etat") == "fin_niveau", "écran de fin de niveau")
	await _capture("n1_fin")
	await _attendre(60)
	await _valider()
	await _attendre(10)
	_verifier(gs.niveau_actuel == 1 and current_scene.get("donnees")["titre"] == "Photos Noël 2009", "Entrée passe au niveau 2")


func _clic_souris(appui: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = appui
	ev.position = Vector2(10, 10)
	Input.parse_input_event(ev)
	await _attendre(2)


func _molette(vers_le_haut: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_WHEEL_UP if vers_le_haut else MOUSE_BUTTON_WHEEL_DOWN
	ev.pressed = true
	Input.parse_input_event(ev)
	await _attendre(2)
	var relache: InputEventMouseButton = ev.duplicate()
	relache.pressed = false
	Input.parse_input_event(relache)
	await _attendre(2)


func _test_niveau_2() -> void:
	print("--- Niveau 2 : diaporama, corrompus, antivirus, molette ---")
	await _charger(1)
	await _attendre(120)
	# L'antivirus repère le lutin et lui fonce dessus.
	var antivirus: Node2D = get_nodes_in_group("antivirus")[0]
	var x_antivirus := antivirus.global_position.x
	_teleporter(Vector2(x_antivirus - 80.0, 320))
	await _attendre(20)
	_verifier(antivirus.en_alerte and antivirus.global_position.x < x_antivirus - 5.0, "l'antivirus repère le lutin et fonce sur lui")
	await _attendre(150)
	_verifier(niveau.get("_plantages") >= 1, "l'antivirus met le lutin en quarantaine")
	antivirus = get_nodes_in_group("antivirus")[0]
	niveau.souris_test = antivirus.global_position
	await _attendre(2)
	await _touche(KEY_DELETE, false)
	_verifier(_compter("antivirus") == 1, "Suppr sur l'antivirus : accès refusé")
	await _capture("n2_antivirus")
	_retirer_antivirus()
	niveau.souris_test = null
	var plateformes := []
	for o in niveau.objets.get_children():
		if o is AnimatableBody2D:
			plateformes.append([o, o.global_position])
	await _attendre(60)
	var bougent := true
	for p in plateformes:
		if p[0].global_position.distance_to(p[1]) < 5.0:
			bougent = false
	_verifier(plateformes.size() == 2 and bougent, "les 2 plateformes du diaporama bougent")
	# Checkpoint puis fichier corrompu : on doit revenir au checkpoint.
	_teleporter(Vector2(31 * 32 + 16, 320))
	await _attendre(10)
	_teleporter(Vector2(27 * 32 + 16, 320))
	await _attendre(10)
	_verifier(absf(lutin.global_position.x - (31 * 32 + 16)) < 4.0, "fichier corrompu => retour au point de restauration")
	await _attendre(100)  # fin de l'invincibilité
	# Chargeur.
	gs.batterie = 50.0
	_teleporter(Vector2(48 * 32 + 16, 4 * 32 + 30))
	await _attendre(10)
	_verifier(gs.batterie > 70.0, "le chargeur redonne de la batterie (%.0f %%)" % gs.batterie)
	gs.batterie = 100.0
	# Le trou du segment D (3 cases) est trop large : sans pont, on tombe.
	_teleporter(Vector2(34 * 32, 320))
	await _saut_avec_elan(36 * 32.0, 0)
	await _attendre(40)
	_verifier(lutin.global_position.x < 39 * 32 and niveau.get("_plantages") >= 2, "sans pont, le grand trou est infranchissable (et tomber = mort)")
	niveau.souris_test = Vector2(24 * 32 + 16, 8 * 32 + 16)
	await _touche(KEY_C, true)
	niveau.souris_test = Vector2(36 * 32 + 16, 10 * 32 + 16)
	await _touche(KEY_V, true)
	await _attendre(20)
	_teleporter(Vector2(34 * 32, 320))
	var cadeaux_avant: int = niveau.get("_cadeaux_ramasses")
	await _saut_avec_elan(37 * 32.0, 0)
	_verifier(lutin.global_position.x > 39 * 32 - 8 and absf(lutin.global_position.y - 320.0) < 2.0, "le pont collé permet de traverser le grand trou")
	_verifier(niveau.get("_cadeaux_ramasses") == cadeaux_avant + 1, "le cadeau au-dessus du trou s'attrape pendant le saut")
	# Molette : la photo grandit et soulève le lutin qui est dessus.
	var photo := _icone_a(Vector2(55 * 32 + 16, 9 * 32 + 16))
	_teleporter(Vector2(55 * 32 + 16, 9 * 32))
	await _attendre(10)
	niveau.souris_test = photo.global_position + Vector2(0, 8)
	await _attendre(2)
	await _molette(true)
	await _attendre(10)
	_verifier(photo.niveau_taille == 2 and absf(photo.global_position.y - 288.0) < 1.0, "molette : la photo passe en grandes icônes, le bas reste au sol")
	_verifier(lutin.is_on_floor() and absf(lutin.global_position.y - 258.0) < 3.0, "le lutin est soulevé par l'icône qui grandit (y=%.0f)" % lutin.global_position.y)
	await _capture("n2_grande_icone")
	await _saut("move_right", 10, 30)
	_verifier(lutin.is_on_floor() and absf(lutin.global_position.y - 192.0) < 2.0, "de la grande photo au rebord (y=%.0f)" % lutin.global_position.y)
	await _molette(false)
	await _attendre(5)
	_verifier(photo.niveau_taille == 1, "molette vers le bas : la photo rétrécit")


func _test_niveau_3() -> void:
	print("--- Niveau 3 : ventilateur, chaînes, antivirus, mot de passe, lag ---")
	await _charger(2)
	await _attendre(120)

	# Les chaînes tirent ; une icône bloque les mails.
	_teleporter(Vector2(14 * 32, 30 * 32))
	await _attendre(200)
	var projectiles := 0
	for o in niveau.objets.get_children():
		if o.has_method("_sur_corps_entre") and o.get("art") == "spam":
			projectiles += 1
	_verifier(projectiles > 0 or niveau.get("_plantages") > 0, "les chaînes de lettres tirent des mails")
	await _capture("n3_chaine")
	var chaine: Node2D = null
	for k in get_nodes_in_group("chaine"):
		if chaine == null or k.global_position.y > chaine.global_position.y:
			chaine = k
	niveau.souris_test = chaine.global_position
	var avant := _compter("chaine")
	await _touche(KEY_DELETE, false)
	await _attendre(20)
	_verifier(_compter("chaine") == avant - 1, "Suppr supprime une chaîne de lettres")
	niveau.souris_test = null
	await _attendre(100)
	# Ventilateur : il souffle le lutin jusqu'en haut de la colonne.
	_teleporter(Vector2(18 * 32 + 16, 30 * 32 + 32))
	await _attendre(90)
	_verifier(lutin.global_position.y < 24 * 32, "le ventilateur souffle le lutin vers le haut (y=%.0f)" % lutin.global_position.y)
	await _capture("n3_ventilateur")
	Input.action_press("move_left")
	await _attendre(20)
	Input.action_release("move_left")
	await _attendre(40)
	_verifier(lutin.is_on_floor() and absf(lutin.global_position.y - 23 * 32) < 2.0, "depuis le souffle, on se pose sur la barre d'à côté (y=%.0f)" % lutin.global_position.y)
	# Antivirus sur les icônes : on supprime l'icône sous ses pieds, il tombe.
	var antivirus: Node2D = get_nodes_in_group("antivirus")[0]
	await _attendre(5)
	var y_av := antivirus.global_position.y
	var sous: Node2D = null
	for o in get_nodes_in_group("selectionnable"):
		if o.has_method("taille_pour") and (sous == null or absf(o.global_position.x - antivirus.global_position.x) < absf(sous.global_position.x - antivirus.global_position.x)):
			sous = o
	niveau.souris_test = sous.global_position
	await _attendre(2)
	await _touche(KEY_DELETE, false)
	await _attendre(60)
	_verifier(antivirus.global_position.y > y_av + 40.0, "supprimer l'icône sous l'antivirus le fait tomber")
	niveau.souris_test = null
	# Traineau.exe est verrouillé : sans mot de passe on bute contre le dossier.
	_teleporter(Vector2(11 * 32 + 16, 3 * 32))
	Input.action_press("move_left")
	await _attendre(40)
	Input.action_release("move_left")
	_verifier(_compter("dossier_verrouille") == 3 and lutin.global_position.x > 10 * 32, "Traineau.exe est derrière un dossier verrouillé")
	_teleporter(Vector2(18 * 32 + 16, 12 * 32 + 30))
	await _attendre(5)
	_teleporter(Vector2(11 * 32 + 16, 3 * 32))
	Input.action_press("move_left")
	await _attendre(40)
	Input.action_release("move_left")
	await _attendre(10)
	_verifier(_compter("dossier_verrouille") == 0, "avec le post-it, le dossier s'ouvre")
	await _capture("n3_ouvert")


func _test_bugs() -> void:
	print("--- Bugs aléatoires ---")
	var carte := _carte_test([
		"....................", "....................", "....................", "....................",
		"....................", "....................", "....................", "....................",
		".L..................", "====================",
	])
	carte["bugs"] = ["lag", "inverse", "glace", "turbo", "lune", "espace", "sombre"]
	await _charger(0, carte)
	await _attendre(10)
	# Déclenchement automatique quand le minuteur arrive à 0.
	niveau.set("_timer_bug", 0.0)
	await _attendre(3)
	_verifier(niveau.bug_actuel in carte["bugs"], "un bug aléatoire se déclenche tout seul (%s)" % niveau.bug_actuel)
	niveau.call("_fin_bug")
	niveau.set("_timer_bug", 9999.0)
	# Lag : les touches arrivent en retard.
	_teleporter(Vector2(48, 288))
	await _attendre(5)
	niveau.declencher_bug("lag")
	await _attendre(3)
	_verifier(niveau.est_en_lag() and niveau.get_node("HUD").get_node("VoileLag").visible, "bug « Ne répond pas » : voile blanc")
	await _capture("bug_ne_repond_pas")
	var x0 := lutin.global_position.x
	Input.action_press("move_right")
	await _attendre(6)
	var x_tot := lutin.global_position.x
	await _attendre(30)
	Input.action_release("move_right")
	_verifier(absf(x_tot - x0) < 1.0 and lutin.global_position.x > x0 + 20.0, "pendant le lag, le lutin réagit en retard")
	niveau.call("_fin_bug")
	await _attendre(20)
	_verifier(not niveau.est_en_lag() and lutin.retard_touches == 0.0, "fin du bug : tout redevient normal")
	# Touches inversées.
	_teleporter(Vector2(300, 288))
	niveau.declencher_bug("inverse")
	Input.action_press("move_right")
	await _attendre(30)
	Input.action_release("move_right")
	_verifier(lutin.global_position.x < 290.0, "touches inversées : D fait aller à gauche")
	await _capture("bug_inverse")
	niveau.call("_fin_bug")
	# Glace : le lutin glisse longtemps après avoir lâché la touche.
	_teleporter(Vector2(48, 288))
	niveau.declencher_bug("glace")
	Input.action_press("move_right")
	await _attendre(90)
	Input.action_release("move_right")
	var x_lache := lutin.global_position.x
	await _attendre(30)
	_verifier(lutin.global_position.x > x_lache + 30.0, "glace : le lutin glisse (%.0f px)" % (lutin.global_position.x - x_lache))
	niveau.call("_fin_bug")
	# Turbo.
	_teleporter(Vector2(48, 288))
	niveau.declencher_bug("turbo")
	Input.action_press("move_right")
	await _attendre(40)
	_verifier(lutin.velocity.x > 160.0, "turbo : le lutin va plus vite (%.0f px/s)" % lutin.velocity.x)
	Input.action_release("move_right")
	niveau.call("_fin_bug")
	# Gravité lunaire : on saute bien plus haut.
	_teleporter(Vector2(300, 288))
	await _attendre(30)
	niveau.declencher_bug("lune")
	var y_min := 999.0
	Input.action_press("jump")
	for i in 70:
		await process_frame
		y_min = minf(y_min, lutin.global_position.y)
	Input.action_release("jump")
	_verifier(y_min < 288.0 - 110.0, "gravité Lune : saut de %.0f px (76 normalement)" % (288.0 - y_min))
	niveau.call("_fin_bug")
	await _attendre(80)
	# Touche Espace coincée : le lutin saute tout seul.
	niveau.declencher_bug("espace")
	y_min = 999.0
	for i in 40:
		await process_frame
		y_min = minf(y_min, lutin.global_position.y)
	_verifier(y_min < 288.0 - 40.0, "Espace coincée : le lutin saute tout seul")
	niveau.call("_fin_bug")
	await _attendre(60)
	# Luminosité 5 %.
	niveau.declencher_bug("sombre")
	await _attendre(5)
	_verifier(niveau.get_node("HUD").get_node("Obscurite").visible, "luminosité 5 % : écran noir autour du lutin")
	await _capture("bug_sombre")
	niveau.call("_fin_bug")
	await _attendre(3)
	_verifier(not niveau.get_node("HUD").get_node("Obscurite").visible, "la luminosité revient")


func _test_sauvegarde() -> void:
	print("--- Point de restauration : la mort annule tout ---")
	await _charger(0, _carte_test([
		"..........", "..........", "..........", "..........", "..........",
		"..........", "..........", "..........", ".L.C.#bc.s", "==========",
	]))
	await _attendre(10)
	_teleporter(Vector2(3 * 32 + 16, 288))
	await _attendre(5)
	_teleporter(Vector2(1 * 32 + 16, 288))
	await _attendre(3)
	# Après le checkpoint : on ramasse le cadeau, on supprime l'icône, on colle une copie.
	niveau.souris_test = Vector2(5 * 32 + 16, 8 * 32 + 16)
	await _touche(KEY_C, true)
	await _touche(KEY_DELETE, false)
	niveau.souris_test = Vector2(2 * 32 + 16, 5 * 32 + 16)
	await _touche(KEY_V, true)
	niveau.souris_test = null
	# On « consomme » de la batterie puis on prend le chargeur.
	gs.batterie = 50.0
	_teleporter(Vector2(6 * 32 + 16, 288))
	await _attendre(5)
	_teleporter(Vector2(7 * 32 + 16, 288))
	await _attendre(5)
	_teleporter(Vector2(1 * 32 + 16, 288))
	await _attendre(20)
	var icones_avant := 0
	for o in get_nodes_in_group("selectionnable"):
		if o.has_method("taille_pour"):
			icones_avant += 1
	_verifier(niveau.get("_cadeaux_ramasses") == 1 and icones_avant == 1, "avant la mort : cadeau pris, icône supprimée, copie collée")
	var batterie: float = gs.batterie
	niveau.danger_touche("Test")
	await _attendre(5)
	var originale := 0
	var copies := 0
	for o in get_nodes_in_group("selectionnable"):
		if o.has_method("taille_pour"):
			if str(o.nom).begins_with("Copie de"):
				copies += 1
			else:
				originale += 1
	_verifier(niveau.get("_cadeaux_ramasses") == 0 and _compter("cadeau") == 1, "après la mort : le cadeau est à reprendre")
	_verifier(originale == 1 and copies == 0, "après la mort : l'icône supprimée revient, la copie disparaît")
	_verifier(absf(lutin.global_position.x - (3 * 32 + 16)) < 2.0, "le lutin repart du point de restauration")
	_verifier(absf(gs.batterie - 92.0) < 1.0, "la batterie revient à celle de la sauvegarde, moins 8 %% (%.0f %%)" % gs.batterie)
	var chargeurs := 0
	for o in niveau.objets.get_children():
		if o.get("genre") == "chargeur":
			chargeurs += 1
	_verifier(chargeurs == 1, "le chargeur revient, mais la batterie gagnée avec lui est perdue")
	await _capture("sauvegarde_restauree")
	# Tomber dans le vide compte aussi comme une mort.
	await _attendre(130)
	niveau.souris_test = get_nodes_in_group("spam")[0].global_position
	await _touche(KEY_DELETE, false)
	niveau.souris_test = null
	_verifier(_compter("spam") == 0, "spam supprimé après le checkpoint")
	batterie = gs.batterie
	_teleporter(Vector2(5 * 32, niveau.hauteur + 200.0))
	await _attendre(10)
	_verifier(_compter("spam") == 1 and absf(gs.batterie - 84.0) < 1.0, "tomber dans le vide : retour à la sauvegarde -8 %% et le spam revient (%.0f %%)" % gs.batterie)


func _test_bouclier() -> void:
	print("--- Les icônes arrêtent les mails ---")
	await _charger(0, _carte_test([
		"..........", "..........", "..........", "..........", "..........",
		"..........", "..........", "..........", "k...#...L.", "==========",
	]))
	await _attendre(300)
	_verifier(niveau.get("_plantages") == 0, "une icône entre la chaîne et le lutin bloque les mails")
	niveau.souris_test = Vector2(4 * 32 + 16, 8 * 32 + 16)
	await _touche(KEY_DELETE, false)
	await _attendre(300)
	_verifier(niveau.get("_plantages") >= 1, "sans l'icône, les mails touchent le lutin")


func _test_niveau_4() -> void:
	print("--- Niveau 4 : pop-ups ---")
	await _charger(3)
	await _attendre(120)
	var avant := _compter("popup")
	# Supprimer le pop-up du bas du mur (B, r13 c12).
	niveau.souris_test = Vector2(12 * 32 + 48, 13 * 32 + 32)
	await _touche(KEY_DELETE, false)
	await _attendre(20)
	_verifier(_compter("popup") == avant - 1, "Suppr ferme un pop-up")
	# Copier un pop-up et le coller ailleurs.
	niveau.souris_test = Vector2(12 * 32 + 48, 11 * 32 + 32)
	await _touche(KEY_C, true)
	niveau.souris_test = Vector2(16 * 32, 5 * 32)
	await _touche(KEY_V, true)
	await _attendre(20)
	_verifier(_compter("popup") == avant, "Ctrl+C / Ctrl+V sur un pop-up")
	# Pop-up surprise.
	niveau.set("_timer_popup", 0.0)
	await _attendre(10)
	_verifier(_compter("popup") == avant + 1, "un pop-up surprise apparaît")
	await _capture("n4_popups")


func _test_boss() -> void:
	print("--- Niveau 5 : boss Mise à jour ---")
	await _charger(4)
	await _attendre(230)
	var boss: Node = niveau.boss
	_verifier(boss != null and boss.get("_demarre"), "le boss démarre après la carte de titre")
	await _attendre(120)
	await _capture("n5_boss")
	_verifier(boss.progression > 0.5, "la barre de mise à jour avance (%.1f %%)" % boss.progression)
	for i in 6:
		var actif: Node2D = boss.get("_actif")
		_teleporter(actif.global_position + Vector2(0, 10))
		await _attendre(15)
		_teleporter(Vector2(48, 288))
		await _attendre(10)
	_verifier(boss.appuis == 6, "6 boutons Reporter appuyés")
	await _attendre(150)
	_verifier(niveau.get("_etat") == "fin_jeu", "écran de fin du jeu")
	await _capture("n5_fin_jeu")
	# Défaite : la barre atteint 100 %.
	await _charger(4)
	await _attendre(230)
	niveau.boss.progression = 99.9
	await _attendre(20)
	_verifier(niveau.get("_etat") == "defaite", "défaite quand la mise à jour atteint 100 %")
	await _capture("n5_defaite")


func _test_infini() -> void:
	print("--- Mode infini ---")
	# Chaque tronçon doit s'enchaîner : 16 x 11, du sol au début et à la fin.
	var valides := true
	for t in Infini.TRONCONS:
		var carte: Array = t[2]
		var bas: String = carte[10]
		if carte.size() != 11 or bas.substr(0, 2) != "==" or bas.substr(14, 2) != "==":
			valides = false
		for ligne in carte:
			if (ligne as String).length() != 16:
				valides = false
	_verifier(valides, "les %d tronçons du mode infini sont bien formés" % Infini.TRONCONS.size())
	gs.lancer_infini()
	await _attendre(6)
	niveau = current_scene
	lutin = niveau.get_node("Lutin")
	niveau.set("_timer_bug", 9999.0)
	await _attendre(30)
	var largeur_debut: float = niveau.largeur
	_verifier(largeur_debut >= 32 * 32, "le début du niveau infini est construit (%d cases)" % int(largeur_debut / 32))
	await _capture("infini_debut")
	# On avance de 80 m : le niveau se construit devant, et s'efface derrière.
	var x0 := lutin.global_position.x
	for pas in 10:
		_teleporter(Vector2(x0 + (pas + 1) * 8 * 32, 200))
		await _attendre(45)
	_verifier(niveau.distance_infini >= 75, "la distance augmente (%d m)" % niveau.distance_infini)
	_verifier(niveau.largeur > largeur_debut + 64 * 32, "de nouveaux tronçons apparaissent devant le lutin")
	var derriere := 0
	var limite: float = niveau.get_node("Camera").limit_left
	for o in niveau.objets.get_children():
		if o is Node2D and (o as Node2D).position.x < limite - 40.0 and not o.is_queued_for_deletion():
			derriere += 1
	_verifier(limite > 0.0 and derriere == 0, "ce qui est loin derrière est effacé")
	_verifier(gs.decharge_par_seconde > 0.75, "la batterie se vide plus vite avec la distance (%.2f %%/s)" % gs.decharge_par_seconde)
	await _capture("infini_loin")
	# Batterie vide : fin de partie et record.
	var distance: int = niveau.distance_infini
	gs.retirer(200.0)
	await _attendre(10)
	_verifier(niveau.get("_etat") == "defaite" and gs.record_infini() == distance, "batterie vide : fin de partie, record enregistré (%d m)" % gs.record_infini())
	await _capture("infini_fin")


## Envoie un vrai événement souris à l'écran, à l'endroit d'une position du monde.
func _souris_monde(scene: Node2D, monde: Vector2, ev: InputEventMouse) -> void:
	var ecran: Vector2 = scene.get_canvas_transform() * monde
	ev.position = ecran
	ev.global_position = ecran
	root.push_input(ev, true)
	await _attendre(2)


func _clic_monde(scene: Node2D, monde: Vector2, bouton: MouseButton, appui: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = bouton
	ev.pressed = appui
	await _souris_monde(scene, monde, ev)


func _test_editeur_souris() -> void:
	print("--- Créateur de niveaux : vrais clics souris ---")
	gs.carte_editeur = {}
	gs.ouvrir_editeur()
	await _attendre(10)
	var ed: Node2D = current_scene
	ed.nouvelle_carte(30, 12)
	await _attendre(3)
	# Choisir l'outil « Cadeau » en cliquant sur la palette.
	var bouton_cadeau: Button = ed.get("_boutons_palette")[3]
	var ev_palette := InputEventMouseButton.new()
	ev_palette.button_index = MOUSE_BUTTON_LEFT
	ev_palette.pressed = true
	ev_palette.position = bouton_cadeau.get_global_rect().get_center()
	root.push_input(ev_palette, true)
	await _attendre(2)
	var relache_palette: InputEventMouseButton = ev_palette.duplicate()
	relache_palette.pressed = false
	root.push_input(relache_palette, true)
	await _attendre(3)
	_verifier(ed.outil == 3, "clic sur la palette : outil Cadeau choisi")
	# Clic gauche dans la carte : pose un cadeau.
	var case_monde := Vector2(5 * 32 + 16, 6 * 32 + 16)
	var survol := InputEventMouseMotion.new()
	await _souris_monde(ed, case_monde, survol)
	await _clic_monde(ed, case_monde, MOUSE_BUTTON_LEFT, true)
	await _clic_monde(ed, case_monde, MOUSE_BUTTON_LEFT, false)
	_verifier(ed.case(5, 6) == "c", "clic gauche dans la carte : un cadeau est posé (« %s »)" % ed.case(5, 6))
	# Clic maintenu + glisser : on dessine une ligne de sol.
	ed.choisir_outil(0)
	await _clic_monde(ed, Vector2(8 * 32 + 16, 4 * 32 + 16), MOUSE_BUTTON_LEFT, true)
	for c in range(9, 13):
		var glisse := InputEventMouseMotion.new()
		glisse.button_mask = MOUSE_BUTTON_MASK_LEFT
		await _souris_monde(ed, Vector2(c * 32 + 16, 4 * 32 + 16), glisse)
	await _clic_monde(ed, Vector2(12 * 32 + 16, 4 * 32 + 16), MOUSE_BUTTON_LEFT, false)
	_verifier((ed.lignes[4] as String).substr(8, 5) == "=====", "clic maintenu : on dessine une ligne de sol (%s)" % (ed.lignes[4] as String).substr(8, 5))
	# Clic droit : efface.
	await _clic_monde(ed, case_monde, MOUSE_BUTTON_RIGHT, true)
	await _clic_monde(ed, case_monde, MOUSE_BUTTON_RIGHT, false)
	_verifier(ed.case(5, 6) == ".", "clic droit : la case est effacée")
	# Molette : change d'outil.
	await _clic_monde(ed, case_monde, MOUSE_BUTTON_WHEEL_DOWN, true)
	await _clic_monde(ed, case_monde, MOUSE_BUTTON_WHEEL_DOWN, false)
	_verifier(ed.outil == 1, "molette : outil suivant")
	# Clavier : touche 3 = cadeau, et la vue se déplace avec D.
	await _touche(KEY_3, false)
	_verifier(ed.outil == 2, "touche 3 : 3e outil")
	var cam_x: float = ed.get("_camera").position.x
	Input.action_press("move_right")
	await _attendre(20)
	Input.action_release("move_right")
	_verifier(ed.get("_camera").position.x > cam_x + 50.0, "D déplace la vue")
	await _capture("editeur_souris")
	gs.carte_editeur = {}


func _test_editeur() -> void:
	print("--- Créateur de niveaux ---")
	gs.carte_editeur = {}
	gs.ouvrir_editeur()
	await _attendre(10)
	var ed: Node = current_scene
	_verifier(ed.name == "Editeur" and ed.probleme() == "", "l'éditeur s'ouvre avec une carte jouable par défaut")
	# On dessine une petite carte : un trou, une icône, un cadeau en hauteur.
	ed.nouvelle_carte(30, 12)
	for c in [10, 11]:
		ed.poser(c, 11, ".")
	ed.poser(6, 9, "#")
	ed.poser(6, 8, "c")
	ed.poser(15, 10, "s")
	ed.changer_largeur(5)
	_verifier(ed.largeur() == 35 and ed.case(34, 11) == "=", "on peut agrandir la carte")
	ed.poser(3, 10, "L")
	var departs := 0
	for l in ed.lignes:
		departs += (l as String).count("L")
	_verifier(departs == 1, "un seul départ : poser L efface l'ancien")
	ed.choisir_outil(3)
	ed.queue_redraw()
	await _capture("editeur")
	ed.poser(27, 10, ".")
	_verifier(ed.probleme() != "", "sans sortie, la carte n'est pas jouable")
	ed.poser(32, 10, "E")
	ed.sauver()
	_verifier(FileAccess.file_exists(gs.fichier_carte), "la carte est enregistrée dans un fichier")
	var lignes_avant: Array = ed.lignes.duplicate()
	# Tester la carte.
	ed.tester()
	await _attendre(8)
	niveau = current_scene
	lutin = niveau.get_node("Lutin")
	niveau.set("_timer_bug", 9999.0)
	_verifier(niveau.name == "Niveau" and gs.mode == "perso" and niveau.get("_cadeaux_total") == 2, "la carte se joue (2 cadeaux)")
	await _attendre(200)
	await _capture("editeur_test")
	for c in get_nodes_in_group("cadeau"):
		_teleporter(c.global_position + Vector2(0, 12))
		await _attendre(4)
	_teleporter(Vector2(32 * 32 + 16, 11 * 32))
	await _attendre(10)
	_verifier(niveau.get("_etat") == "fin_jeu", "arriver à la sortie termine la carte")
	await _attendre(60)
	await _valider()
	await _attendre(10)
	ed = current_scene
	_verifier(ed.name == "Editeur" and ed.lignes == lignes_avant, "Entrée ramène à l'éditeur, la carte est intacte")
	# Échap pendant la partie : retour à l'éditeur aussi.
	ed.tester()
	await _attendre(8)
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _attendre(10)
	_verifier(current_scene.name == "Editeur", "Échap pendant le test : retour à l'éditeur")
	gs.carte_editeur = {}
	gs.mode = "histoire"


func _test_titre() -> void:
	print("--- Écran titre et menu ---")
	change_scene_to_file("res://scenes/menu/titre.tscn")
	await _attendre(60)
	await _capture("titre_demarrage")
	await _valider()
	await _attendre(20)
	var menu: Node = current_scene
	await _touche(KEY_S, false)
	_verifier(menu.choix == 1, "S descend dans le menu (Mode Infini)")
	await _touche(KEY_S, false)
	await _capture("titre")
	_verifier(menu.choix == 2, "S encore : Créateur de niveaux")
	await _touche(KEY_Z, false)
	await _touche(KEY_Z, false)
	_verifier(menu.choix == 0, "Z remonte : Mode Histoire")
	await _valider()
	await _attendre(10)
	_verifier(current_scene.name == "Niveau" and gs.niveau_actuel == 0 and gs.mode == "histoire", "Entrée sur Mode Histoire lance le niveau 1")
	gs.retour_titre()
	await _attendre(10)
	await _valider()
	await _attendre(5)
	current_scene.call("_selectionner", 1)
	await _valider()
	await _attendre(10)
	_verifier(current_scene.name == "Niveau" and gs.mode == "infini", "Mode Infini depuis le menu")
	gs.retour_titre()
	await _attendre(10)
	await _valider()
	await _attendre(5)
	current_scene.call("_selectionner", 2)
	await _valider()
	await _attendre(10)
	_verifier(current_scene.name == "Editeur", "Créateur de niveaux depuis le menu")


## Simule un appui sur Entrée (envoyé comme un vrai événement, reçu par _unhandled_input).
func _valider() -> void:
	var ev := InputEventAction.new()
	ev.action = "ui_accept"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _attendre(2)
	var relache := InputEventAction.new()
	relache.action = "ui_accept"
	relache.pressed = false
	Input.parse_input_event(relache)
	await _attendre(2)
