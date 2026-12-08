@tool
class_name Art
extends RefCounted
## Tous les dessins du jeu, en pixel art « texte » (voir PixelArt pour la palette).
## Remplacez-les par vos propres PNG quand vous aurez le temps.

# --- Lutin_404 (12 x 16) : le haut du corps est commun à toutes les poses ---
const LUTIN_HAUT := [
	"........YY..",
	".......RYW..",
	"......RR....",
	".....RRR....",
	"....RRRR....",
	"..WWWWWWWW..",
	"..SSSSSSSS..",
	"..SSSSKSSK..",
	"..SSSSSSSs..",
	"...SSRSSP...",
]
const LUTIN_IMMOBILE := [
	"..RGGGGGGg..",
	".SGGGYGGGGS.",
	"..bbbYYbbb..",
	"..RWR..RWR..",
	"..BBB..BBB..",
	".BBBB..BBBB.",
]
const LUTIN_COURSE_1 := [
	"..RGGGGGGg..",
	".SGGGYGGGGS.",
	"..bbbYYbbb..",
	"..RWR.RWR...",
	".BBB...BBB..",
	"BBB.....BBB.",
]
const LUTIN_COURSE_2 := [
	"..RGGGGGGg..",
	".SGGGYGGGGS.",
	"..bbbYYbbb..",
	"...RWRWR....",
	"...BBBBB....",
	"..BBB.BBB...",
]
const LUTIN_SAUT := [
	"S.RGGGGGGg.S",
	".SGGGYGGGGS.",
	"..bbbYYbbb..",
	"..RWRGGRWR..",
	"...BBB.BBB..",
	"............",
]

# --- Objets ---
const CADEAU := [
	".YY..YY.",
	"..YYYY..",
	"RRRYRRRR",
	"RMRYRRMR",
	"YYYYYYYY",
	"RRRYRRRR",
	"rrrYrrrr",
	"rrrYrrrr",
]

const CADEAU_VERT := [
	".RR..RR.",
	"..RRRR..",
	"GGGRGGGG",
	"GVGRGGVG",
	"RRRRRRRR",
	"GGGRGGGG",
	"gggRgggg",
	"gggRgggg",
]

const CADEAU_BLEU := [
	".YY..YY.",
	"..YYYY..",
	"LLLYLLLL",
	"LCLYLLCL",
	"YYYYYYYY",
	"LLLYLLLL",
	"lllYllll",
	"lllYllll",
]

const CADEAUX := [CADEAU, CADEAU_VERT, CADEAU_BLEU]

const SPAM := [
	"....RRRRW...",
	"..RRRRRRWW..",
	"wwwwwwwwwwww",
	"wWWWWWWWWWWw",
	"wKWWWWWWWWKw",
	"wWKWWWWWWKWw",
	"wWWKKWWKKWWw",
	"wWWRKWWKRWWw",
	"wWWKKKKKKWWw",
	"wWWWWWWWWWWw",
	"wwwwwwwwwwww",
]

const CHARGEUR := [
	"...YYYY...",
	"..nRRRRn..",
	"..nWWWWn..",
	"..nGGGGn..",
	"..nGYYGn..",
	"..nGYYGn..",
	"..nGGGGn..",
	"..nRRRRn..",
	"..nnnnnn..",
	"..........",
]

const DISQUETTE := [
	"RRRRRRRRR.",
	"RRMMMMMRRR",
	"RRMMMMMRnR",
	"RRMMMMMRRR",
	"GGGGGGGGGG",
	"GGWWWWWWGG",
	"GGWRRRRWGG",
	"GGWWWWWWGG",
	"GGWGGGWWGG",
	"GGWWWWWWGG",
]

const BLOC_NOTES := [
	"rrrrrrrrrr",
	"rMMMMMMMMr",
	"rMGGGGGGMr",
	"rMMMMMMMMr",
	"rMRRRRRMMr",
	"rMMMMMMMMr",
	"rMKKKKKKMr",
	"rMMMMMMMMr",
	"rMKKKMMMMr",
	"rMMMMMMMMr",
	"rrrrrrrrrr",
]

const DLL := [
	"....YY....",
	"...nnnn...",
	"..RRRRRR..",
	".RrYYYYrR.",
	"RrWWrrWWrR",
	"RrrWrrWrrR",
	"RrYYYYYYrR",
	"RrrWWWWrrR",
	".RrWrrWrR.",
	"..RRRRRR..",
]

# --- Décorations de Noël ---
const SAPIN := [
	".......YY.......",
	"......YYYY......",
	".......YY.......",
	"......gGGg......",
	".....gGVVGg.....",
	"....gGGRGGGg....",
	"...gGGYYYYGGg...",
	"....gGGGGGGg....",
	"...gGVGGGGTGg...",
	"..gGGGGGGGRGGg..",
	".gGGYYYYYYYYGGg.",
	"...gGGGGGGGGg...",
	"..gGRGGGGGGVGg..",
	".gGGGGGTGGGGGGg.",
	"gGGYYYYYYYYYYGGg",
	"gggggggggggggggg",
	"......BBBB......",
	"......BBBB......",
	".....rRRRRr.....",
	".....rrrrrr.....",
]

const BONHOMME_NEIGE := [
	"...KKKKKK...",
	"...KRRRRK...",
	"..KKKKKKKK..",
	"....WWWW....",
	"...WKWWKW...",
	"...WWOOOW...",
	"....WWWW....",
	"...RRRRRR...",
	"..WWWWWRWW..",
	".WWWWWRWWWW.",
	".WWWWKWWWWW.",
	".WWWWWWWWWW.",
	"..WWWWKWWW..",
	"..WWWWWWWW..",
]

const HOUX := [
	".gg....gg.",
	"gGGg..gGGg",
	".gGGggGGg.",
	"...RRRR...",
	"..RR..RR..",
	"...RRRR...",
]

const FLOCON := [
	"...W...",
	".W.W.W.",
	"..WWW..",
	"WWWWWWW",
	"..WWW..",
	".W.W.W.",
	"...W...",
]

# --- Icônes du bureau (16 x 16) ---
const ICONES := {
	"ordi": [
		"..WWWW..WWWWW...",
		".nWWWWnnWWWWWWn.",
		".nLLLLLLYLLLLLn.",
		".nLLLLYGGYLLLLn.",
		".nLLLLGGGGLLLLn.",
		".nLLLGRGGYGLLLn.",
		".nLLGGGGGGGGLLn.",
		".nLLLLBBBBLLLLn.",
		".nWWWWWWWWWWWWn.",
		".nnnnnnnnnnnnnn.",
		"......nnnn......",
		"....NNNNNNNN....",
		"..NNNNNNNNNNNN..",
		"..NRRnnnnnnGGN..",
		"..NNNNNNNNNNNN..",
		"................",
	],
	"dossier": [
		"................",
		"..WWWW..........",
		".yWWWWy.........",
		".yYYYYy.WWWWWWW.",
		".yYYYYYyyyyyyyy.",
		".yYYYYRRYYYYYYy.",
		".yyyyyRRyyyyyyy.",
		".yYYYYRRYYYYYYy.",
		".yRRRRRRRRRRRRy.",
		".yYYYYRRYYYYYYy.",
		".yYYYYRRYYYYYYy.",
		".yYYYYRRYYYYYYy.",
		".yYYYYYYYYGGGYy.",
		".yyyyyyyyyyyyyy.",
		"................",
		"................",
	],
	"mail": [
		"................",
		"................",
		"..WWWWW...WWWW..",
		".wWWWWWwwwWWWWw.",
		".wRWWWWWWWWWWGw.",
		".wWRWWWWWWWWGWw.",
		".wWWRWWWWWWGWWr.",
		".wWWWRWWWWGWWWw.",
		".wWWWWYYYYWWWWw.",
		".wWWWWWWWWWWWWw.",
		".wWWWWWWWWWGGWw.",
		".wWWWWWWWWWWRRw.",
		".wWWWWWWWWWWRRw.",
		".wwwwwwwwwwwwww.",
		"................",
		"................",
	],
	"internet": [
		".....WWWWWW.....",
		"...WWLLLLLLWW...",
		"..WLLGGLLLLLLW..",
		"..LGGGGLLLLWLL..",
		"..LGGGGGLLGGLL..",
		".LLLGGGLLLGGGLL.",
		".LWLLGLLLGGGGLL.",
		".LLLLLLLLGGGGGL.",
		".LLLLWLLLLGGGLL.",
		".LLGGLLLLLLGLLL.",
		"..LGGGLLLLWLLL..",
		"..WWWWWWWWWWWW..",
		"...rrrrrrrrrr...",
		"....rYYYYYYr....",
		"................",
		"................",
	],
	"corbeille": [
		"......WWWW......",
		"..WWWWnnnnWWWW..",
		"..nnnnnnnnnnnn..",
		"..RRRRRRRRRRRR..",
		"...NnNNnNNnNN...",
		"...NnNNnNNnNN...",
		"...NnGRnRGnNN...",
		"...NnGGnGGnNN...",
		"...NnNNnNNnNN...",
		"...NnNNnNNnNN...",
		"...NnNNnNNnNN...",
		"...NnNNnNNnNN...",
		"....NNNNNNNN....",
		"................",
		"................",
		"................",
	],
	"photo": [
		"................",
		"..WWWWW..WWWWW..",
		".wWWWWWwwWWWWWw.",
		".wllWllllllYYlw.",
		".wllllllYllYYlw.",
		".wlllllGGGllllw.",
		".wllllGGRGGlllw.",
		".wlllGGGGGYGllw.",
		".wllGGGGGGGGGgw.",
		".wlllllBBBllllw.",
		".wWWWWWWWWWWWWw.",
		".wWWWWWWWWWWWWw.",
		".wwwwwwwwwwwwww.",
		"................",
		"................",
		"................",
	],
	"fichier": [
		"................",
		"...WWWWWWWW.....",
		"...wWWWWWWww....",
		"...wWRRWWWwWw...",
		"...wGGRRGGwwww..",
		"...wWWWWWWWWWw..",
		"...wWrrrrrrWWw..",
		"...wWWWWWWWWWw..",
		"...wWgggggggWw..",
		"...wWWWWWWWWWw..",
		"...wWrrrrrWWWw..",
		"...wWWWWWWWWWw..",
		"...wWgggggggWw..",
		"...wWWWWWWWWWw..",
		"...wwwwwwwwwww..",
		"................",
	],
	"chaine": [
		"................",
		".....RRRRWW.....",
		"...RRRRRRRRWW...",
		".rrrrrrrrrrrrrr.",
		".rRWWWWWWWWWWRr.",
		".rWRWWWWWWWWRWr.",
		".rWWRWWWWWWRWWr.",
		".rWWWRWWWWRWWWr.",
		".rWWWWRRRRWWWWr.",
		".rWKKWWWWWWKKWr.",
		".rWWKWWWWWWKWWr.",
		".rWWWWWWWWWWWWr.",
		".rWWWKKKKKKWWWr.",
		".rrrrrrrrrrrrrr.",
		"................",
		"................",
	],
	"traineau": [
		"....Y......Y....",
		"..........RRY...",
		"..Y.......RYR...",
		"Y........YYYY...",
		"YR.....RRRRRRR..",
		".RRRRRYYYYRRRRR.",
		".RRRRRRRRRRRRRR.",
		"..RRRRYYYYRRRR..",
		"...RRRRRRRRRR...",
		"....Y......Y....",
		"Y...Y......Y...Y",
		"YYYYYYYYYYYYYYYY",
		".yyyyyyyyyyyyyy.",
		"................",
		"................",
		"................",
	],
}


static func icone(type: String) -> ImageTexture:
	return PixelArt.texture(ICONES.get(type, ICONES["dossier"]))


static func frames_lutin() -> Dictionary:
	return {
		"immobile": PixelArt.texture(LUTIN_HAUT + LUTIN_IMMOBILE),
		"course_1": PixelArt.texture(LUTIN_HAUT + LUTIN_COURSE_1),
		"course_2": PixelArt.texture(LUTIN_HAUT + LUTIN_COURSE_2),
		"saut": PixelArt.texture(LUTIN_HAUT + LUTIN_SAUT),
	}
