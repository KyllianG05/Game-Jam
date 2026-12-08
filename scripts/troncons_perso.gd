class_name TronconsPerso
extends RefCounted
## Tronçons créés dans l'éditeur, ajoutés au mode infini quand ils sont actifs.
##
## Fichier user://troncons_perso.json : une liste de {"nom": String, "actif": bool, "carte": [lignes]}.

const MAX := 20
const CHEMIN := "user://troncons_perso.json"
const LARGEUR := 16
const HAUTEUR := 11


static func charger() -> Array:
	if not FileAccess.file_exists(CHEMIN):
		return []
	var donnees = JSON.parse_string(FileAccess.get_file_as_string(CHEMIN))
	if typeof(donnees) != TYPE_ARRAY:
		return []
	for i in donnees.size():
		if not donnees[i].has("nom"):
			donnees[i]["nom"] = "Tronçon %d" % (i + 1)
	return donnees


static func sauver(liste: Array) -> void:
	var f := FileAccess.open(CHEMIN, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(liste, "\t"))


## Renvoie "" si le tronçon est jouable, sinon le problème.
static func valider(carte: Array) -> String:
	var taille := "Un tronçon fait %d x %d cases." % [LARGEUR, HAUTEUR]
	if carte.size() != HAUTEUR:
		return taille
	for l in carte:
		if (l as String).length() != LARGEUR:
			return taille
	if carte[HAUTEUR - 1] != "=".repeat(LARGEUR):
		return "La ligne du bas doit être entièrement du sol (=)."
	for r in HAUTEUR - 1:
		if (carte[r] as String).substr(0, 2) != "..":
			return "Les deux premières colonnes doivent rester vides."
	for l in carte:
		if (l as String).contains("L") or (l as String).contains("E"):
			return "Pas de départ (L) ni de sortie (E) dans un tronçon."
	return ""


## Enregistre le tronçon sous ce nom : un nom déjà pris est écrasé. index_edite vaut -1 pour un nouveau tronçon.
static func enregistrer(nom: String, carte: Array, index_edite: int) -> String:
	var erreur := valider(carte)
	if erreur != "":
		return erreur
	var liste := charger()
	for i in range(liste.size() - 1, -1, -1):
		if i != index_edite and liste[i]["nom"] == nom:
			liste.remove_at(i)
			if i < index_edite:
				index_edite -= 1
	if index_edite >= 0 and index_edite < liste.size():
		liste[index_edite]["nom"] = nom
		liste[index_edite]["carte"] = carte.duplicate()
	else:
		if liste.size() >= MAX:
			return "limite de %d tronçons atteinte." % MAX
		liste.append({"nom": nom, "actif": true, "carte": carte.duplicate()})
	sauver(liste)
	return ""


static func basculer(i: int, actif: bool) -> void:
	var liste := charger()
	if i < liste.size():
		liste[i]["actif"] = actif
		sauver(liste)


static func supprimer(i: int) -> void:
	var liste := charger()
	if i < liste.size():
		liste.remove_at(i)
		sauver(liste)


## Tronçons actifs, au même format que Infini.TRONCONS (distance 0 : jouables dès le début).
static func actifs() -> Array:
	var resultat: Array = []
	for t in charger():
		if t.get("actif", false) and valider(t.get("carte", [])) == "":
			resultat.append(["perso", 0, t["carte"]])
	return resultat
