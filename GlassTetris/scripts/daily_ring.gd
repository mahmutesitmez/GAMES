class_name DailyRing
extends Control

## Circular progress ring showing today's calm-play minutes (30 min = full ring).

var ratio: float = 0.0
var minutes: int = 0

func set_progress(p_ratio: float, p_minutes: int) -> void:
	ratio = clampf(p_ratio, 0.0, 1.0)
	minutes = p_minutes
	queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	var rad := minf(size.x, size.y) * 0.5 - 5.0
	if rad <= 4.0:
		return
	draw_circle(c, rad + 3.0, Color(0.06, 0.07, 0.11, 0.85))
	draw_arc(c, rad, 0.0, TAU, 64, Color(1, 1, 1, 0.09), 5.0, true)
	var col := Color(0.30, 0.82, 0.86, 1.0)
	if ratio >= 0.95:
		col = Color(0.96, 0.42, 0.40, 1.0)
	elif ratio >= 0.66:
		col = Color(0.98, 0.74, 0.20, 1.0)
	if ratio > 0.001:
		draw_arc(c, rad, -PI * 0.5, -PI * 0.5 + TAU * ratio, 64, col, 5.0, true)
	var font := get_theme_default_font()
	var fs := int(rad * 0.62)
	var txt := str(minutes)
	var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, Vector2(c.x - tw * 0.5, c.y + fs * 0.18), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.96, 0.97, 1.0, 1.0))
	var sub := "dk"
	var sfs := int(fs * 0.5)
	var sw := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs).x
	draw_string(font, Vector2(c.x - sw * 0.5, c.y + fs * 0.18 + sfs + 2.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs, Color(0.72, 0.78, 0.9, 0.9))
