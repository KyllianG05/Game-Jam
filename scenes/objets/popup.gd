extends StaticBody2D
## Une fenêtre pop-up : bloque le passage, sert de plateforme,
## se supprime (Suppr) et se copie (Ctrl+C / Ctrl+V).

const TITRES := ["Félicitations !", "Attention !", "Offre spéciale", "Information", "Alerte sécurité"]
const TEXTES := [
	"Vous êtes le 1 000 000e visiteur !",
	"Votre PC est lent ? Cliquez ici !",
	"Lutins célibataires près de chez vous",
	"Installer la barre d'outils Recherche+ ?",
	"Mamie, ton antivirus a expiré.",
	"Gagnez un baladeur MP3 !",
	"Vous avez (1) nouveau virus.",
	"Cookies ? (les vrais, au chocolat)",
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
