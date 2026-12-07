extends CanvasLayer
## Interface : barre de titre, barre des tâches, messages d'erreur,
## carte de titre du niveau, écrans de fin.

@onready var titre_fenetre: Label = $BarreTitre/Titre
@onready var label_batterie: Label = $BarreTitre/LabelBatterie
@onready var label_objectif: Label = $LabelObjectif
@onready var label_infos: Label = $BarreTaches/LabelInfos
@onready var label_heure: Label = $BarreTaches/Heure
@onready var boite_message: ColorRect = $BoiteMessage
@onready var label_message: Label = $BoiteMessage/Fond/Label
@onready var carte_titre: ColorRect = $CarteTitre
@onready var label_carte: Label = $CarteTitre/Label
@onready var ecran_fin: ColorRect = $EcranFin
@onready var label_fin: Label = $EcranFin/Label

var _timer_message: float = 0.0
## Secondes écoulées dans la partie (pour l'horloge qui avance vers minuit).
var temps_affiche: float = 0.0


func _ready() -> void:
	GameState.batterie_changee.connect(_sur_batterie_changee)
	boite_message.visible = false
	carte_titre.visible = false
	ecran_fin.visible = false
	_sur_batterie_changee(GameState.batterie)


func _process(delta: float) -> void:
	if _timer_message > 0.0:
		_timer_message -= delta
		if _timer_message <= 0.0:
			boite_message.visible = false
	# La batterie clignote quand elle est critique.
	if GameState.batterie <= 20.0 and GameState.en_jeu:
		label_batterie.visible = int(Time.get_ticks_msec() / 300) % 2 == 0
	else:
		label_batterie.visible = true
	# L'horloge part de 23:12 et avance avec le temps de jeu réel.
	var minutes := 12 + int(temps_affiche) / 60
	if minutes < 60:
		label_heure.text = "23:%02d" % minutes
	else:
		label_heure.text = "00:%02d" % mini(minutes - 60, 59)


func preparer(numero: int, total: int, titre: String, sous_titre: String) -> void:
	titre_fenetre.text = "PERE_NOEL_FINAL_v2_VRAIFINAL(3).exe  -  Niveau %d/%d : %s  (Ne répond pas)" % [numero, total, titre]
	label_carte.text = "NIVEAU %d / %d\n\n%s\n\n%s" % [numero, total, titre.to_upper(), sous_titre]
	carte_titre.visible = true
	carte_titre.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(2.6)
	tween.tween_property(carte_titre, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func(): carte_titre.visible = false)


## Carte de titre pour le mode infini et les cartes du créateur (pas de numéro de niveau).
func preparer_libre(titre: String, sous_titre: String) -> void:
	preparer(1, 1, titre, sous_titre)
	titre_fenetre.text = "PERE_NOEL_FINAL_v2_VRAIFINAL(3).exe  -  %s  (Ne répond pas)" % titre
	label_carte.text = "%s\n\n%s" % [titre.to_upper(), sous_titre]


## Fait disparaître l'aide des touches après `delai` secondes (0 = tout de suite).
func masquer_aide(delai: float) -> void:
	var tween := create_tween()
	tween.tween_interval(delai)
	tween.tween_property($LabelAide, "modulate:a", 0.0, 1.0)


## « Ne répond pas » : voile blanc façon Windows figé + message.
func afficher_lag(actif: bool) -> void:
	if not has_node("VoileLag"):
		var voile := ColorRect.new()
		voile.name = "VoileLag"
		voile.color = Color(1, 1, 1, 0.28)
		voile.position = Vector2(0, 16)
		voile.size = Vector2(640, 324)
		voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var label := Label.new()
		label.text = "PERE_NOEL_FINAL_v2_VRAIFINAL(3).exe ne répond pas.\nLes touches arrivent en retard... Patientez."
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.position = Vector2(0, 120)
		label.size = Vector2(640, 40)
		label.add_theme_font_size_override("font_size", 12)
		label.add_theme_color_override("font_color", Color(0.1, 0.1, 0.2))
		voile.add_child(label)
		add_child(voile)
		move_child(voile, 0)
	$VoileLag.visible = actif
	titre_fenetre.modulate = Color(0.6, 0.6, 0.6) if actif else Color.WHITE


## Fenêtre d'erreur au début d'un bug aléatoire.
func afficher_bug(titre: String, message: String) -> void:
	afficher_message("ERREUR SYSTÈME - %s\n%s" % [titre, message], 3.0)


## Bandeau en haut à droite pendant un bug : « BUG : Touches inversées (4 s) ».
func maj_bug(titre: String, restant: float) -> void:
	if not has_node("BandeauBug"):
		var bandeau := Label.new()
		bandeau.name = "BandeauBug"
		bandeau.position = Vector2(400, 20)
		bandeau.size = Vector2(234, 14)
		bandeau.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		bandeau.add_theme_font_size_override("font_size", 10)
		bandeau.add_theme_color_override("font_color", Color(1, 0.4, 0.35))
		bandeau.add_theme_color_override("font_shadow_color", Color.BLACK)
		add_child(bandeau)
	var bandeau_bug: Label = $BandeauBug
	bandeau_bug.visible = titre != ""
	bandeau_bug.text = "/!\\ BUG : %s (%d s)" % [titre, ceili(restant)]
	bandeau_bug.modulate.a = 0.6 + 0.4 * sin(Time.get_ticks_msec() / 100.0)


## « Luminosité 5 % » : tout est noir sauf un petit cercle autour du lutin.
func afficher_obscurite(actif: bool) -> void:
	if not has_node("Obscurite"):
		var degrade := Gradient.new()
		degrade.offsets = PackedFloat32Array([0.06, 0.14])
		degrade.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.97)])
		var texture := GradientTexture2D.new()
		texture.gradient = degrade
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1.0, 0.5)
		texture.width = 256
		texture.height = 256
		var obscurite := TextureRect.new()
		obscurite.name = "Obscurite"
		obscurite.texture = texture
		obscurite.stretch_mode = TextureRect.STRETCH_SCALE
		obscurite.size = Vector2(1400, 1400)
		obscurite.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(obscurite)
		move_child(obscurite, 0)
	$Obscurite.visible = actif


func maj_obscurite(position_lutin_ecran: Vector2) -> void:
	if has_node("Obscurite"):
		$Obscurite.position = position_lutin_ecran + Vector2(0, -13) - Vector2(700, 700)


func afficher_message(texte: String, duree: float = 2.8) -> void:
	label_message.text = texte
	boite_message.visible = true
	_timer_message = duree


func maj_objectif(texte: String) -> void:
	label_objectif.text = texte


func maj_infos(presse_papier: String, corbeille: int) -> void:
	var pp := presse_papier if presse_papier != "" else "(vide)"
	var s := "" if corbeille <= 1 else "s"
	label_infos.text = "Presse-papiers : %s     |     Corbeille : %d élément%s" % [pp, corbeille, s]


func afficher_fin(texte: String, couleur: Color) -> void:
	boite_message.visible = false
	carte_titre.visible = false
	ecran_fin.color = couleur
	label_fin.text = texte
	ecran_fin.visible = true
	ecran_fin.modulate.a = 0.0
	create_tween().tween_property(ecran_fin, "modulate:a", 1.0, 0.4)


func _sur_batterie_changee(valeur: float) -> void:
	label_batterie.text = "Batterie : %d %%" % ceili(valeur)
	var couleur := Color.WHITE if valeur > 20.0 else Color(1, 0.35, 0.35)
	label_batterie.add_theme_color_override("font_color", couleur)
