class_name PiecePreview
extends Control

var piece_type: String = ""
var dimmed: bool = false

func set_piece(p_type: String, is_dimmed: bool = false) -> void:
	piece_type = p_type
	dimmed = is_dimmed
	queue_redraw()

func _draw() -> void:
	if piece_type == "":
		return

	var cells := TetrominoData.get_cells(piece_type, 0)
	var min_x := 99
	var max_x := -99
	var min_y := 99
	var max_y := -99
	for c: Vector2i in cells:
		min_x = mini(min_x, c.x)
		max_x = maxi(max_x, c.x)
		min_y = mini(min_y, c.y)
		max_y = maxi(max_y, c.y)

	var w_cells := max_x - min_x + 1
	var h_cells := max_y - min_y + 1
	var cs := floorf(minf((size.x - 16.0) / float(maxi(w_cells, 2)), (size.y - 16.0) / float(maxi(h_cells, 2))))
	cs = minf(cs, 28.0)

	var total_w := w_cells * cs
	var total_h := h_cells * cs
	var ox := floorf((size.x - total_w) * 0.5)
	var oy := floorf((size.y - total_h) * 0.5)
	var color := TetrominoData.get_color(piece_type)
	var alpha := 0.32 if dimmed else 1.0

	for c: Vector2i in cells:
		var r := Rect2(ox + (c.x - min_x) * cs, oy + (c.y - min_y) * cs, cs, cs)
		TetrisBoard.draw_arcade_block(self, r, color, alpha)
