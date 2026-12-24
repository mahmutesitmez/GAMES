class_name TetrominoData
extends RefCounted

const TYPES: Array[String] = ["I", "O", "T", "S", "Z", "J", "L"]

# Dark Premium Ceramic Palette (rich, balanced, harmonious on warm charcoal)
static var current_palette: String = "ceramic"

# Multiple harmonious color palettes selectable from Settings
const PALETTES: Dictionary = {
	"ceramic": {
		"I": Color(0.17, 0.77, 0.80, 1.0),
		"O": Color(0.96, 0.72, 0.18, 1.0),
		"T": Color(0.61, 0.42, 1.00, 1.0),
		"S": Color(0.20, 0.78, 0.48, 1.0),
		"Z": Color(0.94, 0.33, 0.40, 1.0),
		"J": Color(0.29, 0.48, 0.96, 1.0),
		"L": Color(0.97, 0.51, 0.23, 1.0),
	},
	"pastel": {
		"I": Color(0.49, 0.85, 0.88, 1.0),
		"O": Color(0.98, 0.85, 0.47, 1.0),
		"T": Color(0.76, 0.63, 0.96, 1.0),
		"S": Color(0.55, 0.87, 0.66, 1.0),
		"Z": Color(0.96, 0.57, 0.62, 1.0),
		"J": Color(0.56, 0.70, 0.97, 1.0),
		"L": Color(0.98, 0.70, 0.50, 1.0),
	},
	"classic": {
		"I": Color(0.00, 0.88, 0.95, 1.0),
		"O": Color(0.99, 0.86, 0.10, 1.0),
		"T": Color(0.72, 0.24, 0.98, 1.0),
		"S": Color(0.12, 0.88, 0.28, 1.0),
		"Z": Color(0.96, 0.18, 0.24, 1.0),
		"J": Color(0.18, 0.40, 0.98, 1.0),
		"L": Color(0.99, 0.52, 0.08, 1.0),
	},
	"ocean": {
		"I": Color(0.22, 0.82, 0.88, 1.0),
		"O": Color(0.95, 0.78, 0.42, 1.0),
		"T": Color(0.42, 0.52, 0.92, 1.0),
		"S": Color(0.24, 0.74, 0.66, 1.0),
		"Z": Color(0.92, 0.44, 0.42, 1.0),
		"J": Color(0.18, 0.42, 0.76, 1.0),
		"L": Color(0.92, 0.62, 0.34, 1.0),
	},
}

const COLORS: Dictionary = {
	"I": Color(0.17, 0.77, 0.80, 1.0), # Turquoise Ceramic (#2CC4CB)
	"O": Color(0.96, 0.72, 0.18, 1.0), # Honey Amber (#F5B82E)
	"T": Color(0.61, 0.42, 1.00, 1.0), # Plum Violet (#9B6BFF)
	"S": Color(0.20, 0.78, 0.48, 1.0), # Jade Green (#34C77B)
	"Z": Color(0.94, 0.33, 0.40, 1.0), # Coral Red (#F05365)
	"J": Color(0.29, 0.48, 0.96, 1.0), # Royal Indigo (#4B7BF5)
	"L": Color(0.97, 0.51, 0.23, 1.0), # Tangerine (#F7823B)
}

const SHAPES: Dictionary = {
	"I": [
		[Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1)],
		[Vector2i(2, 0), Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3)],
		[Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2)],
		[Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(1, 3)],
	],
	"O": [
		[Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(2, 1)],
		[Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(2, 1)],
		[Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(2, 1)],
		[Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(2, 1)],
	],
	"T": [
		[Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
		[Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)],
		[Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)],
		[Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 2)],
	],
	"S": [
		[Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1)],
		[Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2)],
		[Vector2i(1, 1), Vector2i(2, 1), Vector2i(0, 2), Vector2i(1, 2)],
		[Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 2)],
	],
	"Z": [
		[Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1)],
		[Vector2i(2, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)],
		[Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2)],
		[Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2)],
	],
	"J": [
		[Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
		[Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(1, 2)],
		[Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2)],
		[Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 2), Vector2i(1, 2)],
	],
	"L": [
		[Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
		[Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2)],
		[Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(0, 2)],
		[Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2)],
	],
}

const KICKS_JLSTZ: Dictionary = {
	"0>1": [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, 2), Vector2i(-1, 2)],
	"1>0": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, -2), Vector2i(1, -2)],
	"1>2": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, -2), Vector2i(1, -2)],
	"2>1": [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, 2), Vector2i(-1, 2)],
	"2>3": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, 2), Vector2i(1, 2)],
	"3>2": [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, -2), Vector2i(-1, -2)],
	"3>0": [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, -2), Vector2i(-1, -2)],
	"0>3": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, 2), Vector2i(1, 2)],
}

const KICKS_I: Dictionary = {
	"0>1": [Vector2i(0, 0), Vector2i(-2, 0), Vector2i(1, 0), Vector2i(-2, 1), Vector2i(1, -2)],
	"1>0": [Vector2i(0, 0), Vector2i(2, 0), Vector2i(-1, 0), Vector2i(2, -1), Vector2i(-1, 2)],
	"1>2": [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(2, 0), Vector2i(-1, -2), Vector2i(2, 1)],
	"2>1": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-2, 0), Vector2i(1, 2), Vector2i(-2, -1)],
	"2>3": [Vector2i(0, 0), Vector2i(2, 0), Vector2i(-1, 0), Vector2i(2, -1), Vector2i(-1, 2)],
	"3>2": [Vector2i(0, 0), Vector2i(-2, 0), Vector2i(1, 0), Vector2i(-2, 1), Vector2i(1, -2)],
	"3>0": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-2, 0), Vector2i(1, 2), Vector2i(-2, -1)],
	"0>3": [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(2, 0), Vector2i(-1, -2), Vector2i(2, 1)],
}

static func get_cells(piece_type: String, rotation_idx: int) -> Array:
	return SHAPES[piece_type][rotation_idx % 4]

static func get_kicks(piece_type: String, from_rot: int, to_rot: int) -> Array:
	if piece_type == "O":
		return [Vector2i.ZERO]
	var key := "%d>%d" % [from_rot, to_rot]
	if piece_type == "I":
		return KICKS_I.get(key, [Vector2i.ZERO])
	return KICKS_JLSTZ.get(key, [Vector2i.ZERO])

static func get_color(piece_type: String) -> Color:
	var pal: Dictionary = PALETTES.get(current_palette, PALETTES["ceramic"])
	return pal.get(piece_type, Color.WHITE)
