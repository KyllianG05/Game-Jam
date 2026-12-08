@tool
class_name PixelArt
extends RefCounted
## Transforme des dessins écrits en texte en textures Godot.
##
## Chaque caractère = un pixel, '.' = transparent. Les couleurs sont dans PALETTE.
## Pratique en game jam : on peut retoucher un sprite directement dans le code,
## puis le remplacer plus tard par un vrai PNG.

const PALETTE := {
	"R": Color("d62b2b"), "r": Color("8f1a1a"),
	"W": Color("ffffff"), "w": Color("b8c4d0"),
	"S": Color("f2c29b"), "s": Color("d99a74"),
	"K": Color("1a1a1a"),
	"G": Color("2f9e44"), "g": Color("1e6b2e"),
	"Y": Color("f5c542"), "y": Color("b8892a"),
	"B": Color("6b3e1f"), "b": Color("3b2412"),
	"L": Color("4a7bd9"), "l": Color("2d4f99"),
	"C": Color("bfeaf5"),
	"N": Color("a3acb6"), "n": Color("5f6770"),
	"P": Color("f08fb0"),
	"O": Color("f7882f"), "T": Color("5bc0eb"),
	"V": Color("52d165"), "M": Color("fff6d6"),
}

static var _cache := {}


static func texture(lignes: Array) -> ImageTexture:
	var cle := "|".join(PackedStringArray(lignes))
	if _cache.has(cle):
		return _cache[cle]

	var hauteur := lignes.size()
	var largeur := 0
	for ligne in lignes:
		largeur = maxi(largeur, (ligne as String).length())

	var image := Image.create_empty(largeur, hauteur, false, Image.FORMAT_RGBA8)
	for y in hauteur:
		var ligne: String = lignes[y]
		for x in ligne.length():
			var caractere := ligne[x]
			if PALETTE.has(caractere):
				image.set_pixel(x, y, PALETTE[caractere])

	var tex := ImageTexture.create_from_image(image)
	_cache[cle] = tex
	return tex
