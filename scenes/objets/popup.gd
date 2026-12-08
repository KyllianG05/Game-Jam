extends StaticBody2D
## Une fenêtre pop-up : bloque le passage, sert de plateforme,
## se supprime (Suppr) et se copie (Ctrl+C / Ctrl+V).

const TITRES := ["Promo Noël !", "Alerte Pôle Nord", "Cadeau gratuit !", "Sapin.exe", "Offre du Réveillon"]
const TEXTES := [
	"Vous êtes le 1 000 000e lutin !",
	"GAGNEZ UN RENNE D'OCCASION !",
	"Lutins célibataires près du Pôle Nord",
	"Installer la barre d'outils ViveLeVent+ ?",
	"Mamie, ton sapin virtuel a soif !",
	"Sonneries MIDI de Noël GRATUITES !",
	"12 bûches glacées attendent votre clic",
	"Cookies pour le Père Noël ? [Accepter]",
]

@export var nom: String = ""
@export var texte: String = ""


func _ready() -> void:
	if nom == "":
		nom = TITRES.pick_random()
	if texte == "":
		texte = TEXTES.pick_random()
	$TitreBarre/Titre.text = nom
	$Texte.text = texte


func taille() -> Vector2:
	return Vector2(96, 64)


func zone() -> Rect2:
	return Rect2(global_position - taille() / 2.0, taille())


func apparaitre() -> void:
	scale = Vector2(0.1, 0.1)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func supprimer() -> void:
	set_meta("supprime", true)
	remove_from_group("selectionnable")
	$CollisionShape2D.set_deferred("disabled", true)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.2, 0.05), 0.15)
	tween.tween_property(self, "modulate:a", 0.0, 0.1)
	tween.tween_callback(queue_free)
