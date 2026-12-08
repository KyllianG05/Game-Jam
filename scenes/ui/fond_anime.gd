extends Control
## Fond d'écran animé « Noël 2009 » de Mamie :
## - guirlande lumineuse qui clignote sous la barre de titre,
## - paysage enneigé en bas avec sapins décorés, chalet illuminé et bonhomme de neige,
## - étoiles, flocons qui dérivent et silhouette du traîneau du Père Noël dans le ciel,
## - fenêtres d'erreur enneigées pendant un debuff.

const MAX_FENETRES := 8
const DUREE_FENETRE := 2.4
const TITRES_FENETRE := ["PERE_NOEL_FINAL.exe", "Sapin_Virtuel.exe", "Guirlande98.dll", "Traineau.sys", "ViveLeVent.mid"]
const AMPOULES := [
	Color(1.0, 0.22, 0.22),
	Color(1.0, 0.86, 0.25),
	Color(0.25, 0.92, 0.42),
	Color(0.38, 0.85, 1.0),
]

## Défilement horizontal du motif (px/s, vers la droite) et son opacité.
var vitesse_defilement := 9.0
var opacite_quadrillage := 0.06

var _temps := 0.0
var _defilement_x := 0.0
var _delai := 0.0
var _fenetres: Array[Control] = []
var _tex_sapin: ImageTexture
var _tex_bonhomme: ImageTexture
var _tex_flocon: ImageTexture
var _tex_traineau: ImageTexture


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tex_sapin = PixelArt.texture(Art.SAPIN)
	_tex_bonhomme = PixelArt.texture(Art.BONHOMME_NEIGE)
	_tex_flocon = PixelArt.texture(Art.FLOCON)
	_tex_traineau = Art.icone("traineau")


## titre_bug / message_bug vides = pas de debuff actif.
func maj(delta: float, titre_bug: String, message_bug: String) -> void:
	_temps += delta
	_defilement_x += delta * vitesse_defilement
	queue_redraw()
	if titre_bug == "":
		_delai = 0.0
		return
	_delai -= delta
	if _delai <= 0.0 and _fenetres.size() < MAX_FENETRES:
		_delai = randf_range(0.2, 0.55)
		_ouvrir_fenetre(titre_bug, message_bug)


func _draw() -> void:
	var alerte := not _fenetres.is_empty()

	# 1. Étoiles d'hiver scintillantes dans le haut du bureau
	for i in 22:
		var sx := fmod(i * 73.0 + 19.0, 630.0) + 5.0
		var sy := 24.0 + fmod(i * 37.0, 175.0)
		var sc := 0.25 + 0.22 * sin(_temps * 2.2 + i * 1.7)
		var c_et := Color(1.0, 0.45, 0.4, sc) if alerte else Color(1.0, 0.96, 0.78, sc)
		draw_rect(Rect2(sx - 1, sy, 3, 1), c_et)
		draw_rect(Rect2(sx, sy - 1, 1, 3), c_et)

	# 2. Motif « papier peint de Noël » (petits flocons en quinconce qui défilent doucement)
	var couleur_motif := Color(1.0, 0.35, 0.35, 0.11) if alerte else Color(1.0, 1.0, 1.0, opacite_quadrillage)
	var decalage := Vector2(fmod(_defilement_x, 64.0), fmod(_temps * 4.5, 64.0))
	for x in range(-64, 704, 64):
		for y in range(-64, 416, 64):
			var p := Vector2(x, y) + decalage
			draw_texture_rect(_tex_flocon, Rect2(p, Vector2(7, 7)), false, couleur_motif)
			draw_rect(Rect2(p + Vector2(32, 32), Vector2(2, 2)), couleur_motif)

	# 3. Traîneau du Père Noël qui traverse le ciel en arrière-plan toutes les ~16 secondes
	var cycle_traineau := fmod(_temps * 42.0, 920.0) - 140.0
	if cycle_traineau > -80.0 and cycle_traineau < 700.0:
		var ty := 58.0 + sin(cycle_traineau * 0.02) * 10.0
		var teinte_tr := Color(1.0, 0.92, 0.65, 0.24)
		draw_texture_rect(_tex_traineau, Rect2(Vector2(cycle_traineau, ty), Vector2(24, 24)), false, teinte_tr)
		# Deux petits rennes devant le traîneau + fil doré
		for r in 2:
			var rx := cycle_traineau + 28.0 + r * 14.0
			var ry := ty + 8.0 + sin(_temps * 7.0 + r) * 1.5
			draw_rect(Rect2(rx, ry, 7, 4), teinte_tr)
			draw_rect(Rect2(rx + 5, ry - 3, 3, 4), teinte_tr)
			draw_line(Vector2(rx + 7, ry - 3), Vector2(rx + 9, ry - 6), teinte_tr, 1.0)
		draw_line(Vector2(cycle_traineau + 22, ty + 12), Vector2(cycle_traineau + 44, ty + 10), Color(1.0, 0.9, 0.5, 0.16), 1.0)

	# 4. Collines enneigées, sapins de Noël et petit chalet illuminé au bas de l'écran
	var colline_fond := Color(0.85, 0.93, 1.0, 0.10)
	var colline_avant := Color(0.94, 0.98, 1.0, 0.15)
	for x in range(0, 640, 8):
		var h1 := 308.0 + sin(x * 0.014 + 0.6) * 12.0
		var h2 := 320.0 + cos(x * 0.021) * 8.0
		draw_rect(Rect2(x, h1, 8, 340.0 - h1), colline_fond)
		draw_rect(Rect2(x, h2, 8, 340.0 - h2), colline_avant)

	# Petit chalet enneigé au loin avec fenêtres chaudes et fumée
	var cx := 472.0
	var cy := 296.0
	draw_rect(Rect2(cx, cy + 10, 34, 20), Color(0.32, 0.18, 0.12, 0.35))
	draw_colored_polygon(PackedVector2Array([Vector2(cx - 4, cy + 10), Vector2(cx + 17, cy - 2), Vector2(cx + 38, cy + 10)]), Color(0.95, 0.98, 1.0, 0.38))
	draw_rect(Rect2(cx + 24, cy - 1, 5, 8), Color(0.45, 0.18, 0.14, 0.38))
	for f in 2:
		var lueur := 0.40 + 0.12 * sin(_temps * 3.0 + f)
		draw_rect(Rect2(cx + 6 + f * 15, cy + 15, 7, 7), Color(1.0, 0.86, 0.35, lueur))
	for fum in 3:
		var fy := cy - 5.0 - fmod(_temps * 10.0 + fum * 7.0, 20.0)
		var fx := cx + 26.0 + sin(_temps * 2.0 + fum) * 3.0
		draw_circle(Vector2(fx, fy), 2.0 + fum * 0.6, Color(0.95, 0.97, 1.0, 0.14))

	# Sapins décorés et bonhomme de neige en silhouette douce sur les collines
	var teinte_decor := Color(1.0, 1.0, 1.0, 0.32)
	for pos_sapin in [Vector2(34, 286), Vector2(92, 294), Vector2(236, 292), Vector2(396, 288), Vector2(566, 284), Vector2(604, 296)]:
		draw_texture_rect(_tex_sapin, Rect2(pos_sapin, Vector2(28, 36)), false, teinte_decor)
	draw_texture_rect(_tex_bonhomme, Rect2(Vector2(148, 302), Vector2(18, 22)), false, Color(1.0, 1.0, 1.0, 0.30))

	# 5. Grande guirlande de sapin & ampoules de Noël suspendue sous la barre de titre (y = 16)
	draw_rect(Rect2(0, 16, 640, 3), Color(0.08, 0.30, 0.14, 0.85))
	for seg in range(0, 640, 32):
		var xm := seg + 16.0
		draw_line(Vector2(seg, 18), Vector2(xm, 25), Color(0.10, 0.38, 0.18, 0.85), 2.0)
		draw_line(Vector2(xm, 25), Vector2(seg + 32, 18), Color(0.10, 0.38, 0.18, 0.85), 2.0)
		# Petite baie de houx à chaque attache
		draw_circle(Vector2(seg, 18), 2.0, Color(0.88, 0.14, 0.16, 0.9))
		# Ampoule lumineuse au creux du feston
		var idx := (seg / 32) % AMPOULES.size()
		var coul: Color = Color(1.0, 0.18, 0.18) if alerte else AMPOULES[idx]
		var eclat := 0.55 + 0.45 * sin(_temps * (8.0 if alerte else 2.8) + seg * 0.08)
		draw_circle(Vector2(xm, 26), 5.0, Color(coul.r, coul.g, coul.b, 0.24 * eclat))
		draw_circle(Vector2(xm, 26), 2.3, coul.lerp(Color.WHITE, 0.3 * eclat))


func _ouvrir_fenetre(titre: String, message: String) -> void:
	var fenetre := Control.new()
	fenetre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fenetre.size = Vector2(190, 78)
	fenetre.clip_contents = true
	fenetre.position = Vector2(randf_range(0.0, 640.0 - 190.0), randf_range(26.0, 276.0))

	var neige := ColorRect.new()
	neige.size = Vector2(190, 3)
	neige.color = Color(0.96, 0.99, 1.0)
	neige.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fenetre.add_child(neige)

	var barre := ColorRect.new()
	barre.position = Vector2(0, 3)
	barre.size = Vector2(190, 14)
	barre.color = Color(0.76, 0.12, 0.15)
	barre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fenetre.add_child(barre)

	var titre_label := Label.new()
	titre_label.text = "* %s - %s" % [TITRES_FENETRE.pick_random(), titre]
	titre_label.position = Vector2(4, 0)
	titre_label.size = Vector2(182, 14)
	titre_label.clip_text = true
	titre_label.add_theme_font_size_override("font_size", 8)
	titre_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.75))
	barre.add_child(titre_label)

	var corps := ColorRect.new()
	corps.position = Vector2(2, 17)
	corps.size = Vector2(186, 58)
	corps.color = Color(0.98, 0.95, 0.89)
	corps.clip_contents = true
	corps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fenetre.add_child(corps)

	var texte := Label.new()
	texte.text = message
	texte.position = Vector2(6, 4)
	texte.size = Vector2(172, 50)
	texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texte.add_theme_font_size_override("font_size", 8)
	texte.add_theme_color_override("font_color", Color(0.12, 0.08, 0.08))
	corps.add_child(texte)

	add_child(fenetre)
	_fenetres.append(fenetre)
	fenetre.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(fenetre, "modulate:a", 1.0, 0.15)
	tween.tween_interval(DUREE_FENETRE)
	tween.tween_property(fenetre, "modulate:a", 0.0, 0.4)
	tween.tween_callback(_retirer_fenetre.bind(fenetre))


func _retirer_fenetre(fenetre: Control) -> void:
	_fenetres.erase(fenetre)
	fenetre.queue_free()
