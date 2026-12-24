class_name TetrisBoard
extends Control

signal stats_changed(score: int, best_score: int, level: int, lines: int, combo: int)
signal hold_changed(piece_type: String, can_hold: bool)
signal next_queue_changed(next_pieces: Array)
signal action_banner(text: String)
signal game_over(final_score: int, best_score: int, final_level: int, final_lines: int)

const COLS: int = 10
const VISIBLE_ROWS: int = 20
const BUFFER_ROWS: int = 4
const TOTAL_ROWS: int = VISIBLE_ROWS + BUFFER_ROWS

const LOCK_DELAY_MAX: float = 0.5
const MAX_LOCK_RESETS: int = 15
const CLEAR_FLASH_DURATION: float = 0.18
const SAVE_PATH: String = "user://tetris_arcade_save.cfg"

var sfx: SoundFX

var grid: Array = []
var active_type: String = ""
var active_rot: int = 0
var active_pos: Vector2i = Vector2i(3, 2)

var hold_type: String = ""
var can_hold: bool = true
var bag: Array[String] = []
var next_queue: Array[String] = []

var score: int = 0
var best_score: int = 0
var start_level: int = 1
var level: int = 1
var lines: int = 0
var combo: int = -1
var back_to_back: bool = false

var is_paused: bool = true
var is_game_over: bool = false
var haptics_enabled: bool = true
var touch_sensitivity: float = 1.0

# Timers
var gravity_timer: float = 0.0
var lock_timer: float = 0.0
var lock_resets: int = 0
var is_grounded: bool = false

# Line clear hit-stop animation
var clearing_rows: Array[int] = []
var clear_anim_timer: float = 0.0

# Keyboard DAS / ARR
var das_delay: float = 0.13
var arr_interval: float = 0.032
var move_dir: int = 0
var das_timer: float = 0.0
var arr_timer: float = 0.0
var soft_dropping: bool = false

# Touch Gesture state
var touch_active: bool = false
var touch_start_pos: Vector2 = Vector2.ZERO
var touch_last_pos: Vector2 = Vector2.ZERO
var touch_start_time: float = 0.0
var touch_moved_horiz: bool = false
var touch_moved_vert: bool = false
var touch_accum_x: float = 0.0
var touch_accum_y: float = 0.0

# Arcade Visual Juice
var particles: Array[Dictionary] = []
var trails: Array[Dictionary] = []
var shake_strength: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_best_score()
	_init_empty_grid()
	queue_redraw()

func _init_empty_grid() -> void:
	grid.clear()
	for y in range(TOTAL_ROWS):
		var row: Array[String] = []
		row.resize(COLS)
		row.fill("")
		grid.append(row)

func start_new_game(p_start_level: int = 1) -> void:
	_init_empty_grid()
	score = 0
	start_level = clampi(p_start_level, 1, 10)
	level = start_level
	lines = 0
	combo = -1
	back_to_back = false
	hold_type = ""
	can_hold = true
	is_paused = false
	is_game_over = false
	clearing_rows.clear()
	clear_anim_timer = 0.0
	particles.clear()
	trails.clear()
	shake_strength = 0.0

	bag.clear()
	next_queue.clear()
	for i in range(5):
		next_queue.append(_draw_from_bag())

	_spawn_next_piece()
	_emit_all()
	queue_redraw()

func set_paused(paused: bool) -> void:
	is_paused = paused
	queue_redraw()

func _process(delta: float) -> void:
	_update_visual_effects(delta)
	if is_paused or is_game_over:
		if not particles.is_empty() or shake_strength > 0.01:
			queue_redraw()
		return

	# Line clear flash hit-stop
	if not clearing_rows.is_empty():
		clear_anim_timer -= delta
		if clear_anim_timer <= 0.0:
			_finish_line_clear()
		queue_redraw()
		return

	_handle_keyboard_das(delta)

	var grav_interval := _get_gravity_interval()
	if soft_dropping:
		grav_interval = minf(grav_interval, 0.038)

	gravity_timer += delta
	while gravity_timer >= grav_interval:
		gravity_timer -= grav_interval
		if _try_move(Vector2i(0, 1)):
			if soft_dropping:
				score += 1
				_update_best_score()
				stats_changed.emit(score, best_score, level, lines, maxi(0, combo))
		else:
			break

	is_grounded = not _can_place(active_type, active_rot, active_pos + Vector2i(0, 1))
	if is_grounded:
		lock_timer += delta
		if lock_timer >= LOCK_DELAY_MAX:
			_lock_active_piece()
	else:
		lock_timer = 0.0

	queue_redraw()

func _get_gravity_interval() -> float:
	return maxf(0.045, pow(0.8 - ((level - 1) * 0.007), level - 1))

# --- Bag & Spawning ---

func _draw_from_bag() -> String:
	if bag.is_empty():
		bag = TetrominoData.TYPES.duplicate()
		bag.shuffle()
	return bag.pop_back()

func _spawn_next_piece() -> void:
	active_type = next_queue.pop_front()
	next_queue.append(_draw_from_bag())
	active_rot = 0
	active_pos = Vector2i(3, BUFFER_ROWS - 2)
	gravity_timer = 0.0
	lock_timer = 0.0
	lock_resets = 0
	can_hold = true

	if not _can_place(active_type, active_rot, active_pos):
		is_game_over = true
		_play_sfx("game_over")
		_vibrate(120)
		_save_best_score()
		game_over.emit(score, best_score, level, lines)

	next_queue_changed.emit(next_queue.slice(0, 3))
	hold_changed.emit(hold_type, can_hold)

# --- Movement & SRS ---

func _can_place(p_type: String, rot: int, pos: Vector2i) -> bool:
	for cell: Vector2i in TetrominoData.get_cells(p_type, rot):
		var gx := pos.x + cell.x
		var gy := pos.y + cell.y
		if gx < 0 or gx >= COLS or gy >= TOTAL_ROWS:
			return false
		if gy >= 0 and grid[gy][gx] != "":
			return false
	return true

func _try_move(offset: Vector2i) -> bool:
	if is_paused or is_game_over or not clearing_rows.is_empty():
		return false
	var target := active_pos + offset
	if _can_place(active_type, active_rot, target):
		active_pos = target
		if offset.x != 0 and is_grounded and lock_resets < MAX_LOCK_RESETS:
			lock_timer = 0.0
			lock_resets += 1
		queue_redraw()
		return true
	return false

func move_left() -> void:
	if _try_move(Vector2i(-1, 0)):
		_play_sfx("move")
		_vibrate(8)

func move_right() -> void:
	if _try_move(Vector2i(1, 0)):
		_play_sfx("move")
		_vibrate(8)

func set_hold_move(dir: int) -> void:
	if dir == 0:
		move_dir = 0
		return
	move_dir = dir
	das_timer = 0.0
	arr_timer = 0.0
	if dir < 0:
		move_left()
	else:
		move_right()

func rotate_piece(dir: int) -> void:
	if is_paused or is_game_over or not clearing_rows.is_empty():
		return
	var target_rot := (active_rot + dir + 4) % 4
	var kicks := TetrominoData.get_kicks(active_type, active_rot, target_rot)
	for kick: Vector2i in kicks:
		var test_pos := active_pos + kick
		if _can_place(active_type, target_rot, test_pos):
			active_rot = target_rot
			active_pos = test_pos
			if is_grounded and lock_resets < MAX_LOCK_RESETS:
				lock_timer = 0.0
				lock_resets += 1
			_play_sfx("rotate")
			_vibrate(12)
			queue_redraw()
			return

func soft_drop_step() -> void:
	if _try_move(Vector2i(0, 1)):
		score += 1
		_update_best_score()
		stats_changed.emit(score, best_score, level, lines, maxi(0, combo))

func hard_drop() -> void:
	if is_paused or is_game_over or not clearing_rows.is_empty():
		return
	var start_y := active_pos.y
	var drop_dist := 0
	while _can_place(active_type, active_rot, active_pos + Vector2i(0, 1)):
		active_pos.y += 1
		drop_dist += 1

	if drop_dist > 0:
		score += drop_dist * 2
		_update_best_score()
		_spawn_hard_drop_trail(start_y, active_pos.y)

	shake_strength = maxf(shake_strength, 5.0)
	_play_sfx("hard_drop")
	_vibrate(25)
	_lock_active_piece(true)

func hold_piece() -> void:
	if is_paused or is_game_over or not can_hold or not clearing_rows.is_empty():
		return
	var prev := active_type
	if hold_type == "":
		hold_type = prev
		_spawn_next_piece()
	else:
		active_type = hold_type
		hold_type = prev
		active_rot = 0
		active_pos = Vector2i(3, BUFFER_ROWS - 2)
		gravity_timer = 0.0
		lock_timer = 0.0
		lock_resets = 0
	can_hold = false
	_play_sfx("hold")
	_vibrate(14)
	hold_changed.emit(hold_type, can_hold)
	queue_redraw()

func _get_ghost_y() -> int:
	var gy := active_pos.y
	while _can_place(active_type, active_rot, Vector2i(active_pos.x, gy + 1)):
		gy += 1
	return gy

func _lock_active_piece(from_hard_drop: bool = false) -> void:
	for cell: Vector2i in TetrominoData.get_cells(active_type, active_rot):
		var gx := active_pos.x + cell.x
		var gy := active_pos.y + cell.y
		if gy >= 0 and gy < TOTAL_ROWS and gx >= 0 and gx < COLS:
			grid[gy][gx] = active_type

	if not from_hard_drop:
		_play_sfx("lock")

	var full_rows := _find_completed_lines()
	if full_rows.is_empty():
		combo = -1
		_spawn_next_piece()
		stats_changed.emit(score, best_score, level, lines, maxi(0, combo))
	else:
		clearing_rows = full_rows
		clear_anim_timer = CLEAR_FLASH_DURATION
		if full_rows.size() == 4:
			_play_sfx("tetris")
		else:
			_play_sfx("clear")
		shake_strength = maxf(shake_strength, 4.0 + full_rows.size() * 2.5)
		_vibrate(30 + full_rows.size() * 15)
	queue_redraw()

func _find_completed_lines() -> Array[int]:
	var result: Array[int] = []
	for y in range(TOTAL_ROWS):
		var full := true
		for x in range(COLS):
			if grid[y][x] == "":
				full = false
				break
		if full:
			result.append(y)
	return result

func _finish_line_clear() -> void:
	var count := clearing_rows.size()
	for y in clearing_rows:
		for x in range(COLS):
			var c := TetrominoData.get_color(grid[y][x])
			_spawn_sparks(x, y - BUFFER_ROWS, c, 3 if count < 4 else 5)

	clearing_rows.reverse()
	for y in clearing_rows:
		grid.remove_at(y)
	for i in range(count):
		var new_row: Array[String] = []
		new_row.resize(COLS)
		new_row.fill("")
		grid.push_front(new_row)
	clearing_rows.clear()

	combo += 1
	var base_points := 0
	var label := ""
	match count:
		1:
			base_points = 100
			label = "SINGLE"
		2:
			base_points = 300
			label = "DOUBLE"
		3:
			base_points = 500
			label = "TRIPLE"
		4:
			base_points = 800
			label = "QUAD!"

	var is_difficult := (count == 4)
	if is_difficult and back_to_back:
		base_points = int(base_points * 1.5)
		label = "B2B " + label
	back_to_back = is_difficult

	var combo_bonus := combo * 50 * level if combo > 0 else 0
	score += (base_points * level) + combo_bonus
	_update_best_score()
	lines += count
	var new_level := maxi(start_level, 1 + int(lines / 10))
	if new_level > level:
		level = new_level
		_play_sfx("level_up")

	if combo > 0:
		label += "  x%d" % (combo + 1)

	action_banner.emit(label)
	_spawn_next_piece()
	stats_changed.emit(score, best_score, level, lines, maxi(0, combo))

func _emit_all() -> void:
	stats_changed.emit(score, best_score, level, lines, maxi(0, combo))
	hold_changed.emit(hold_type, can_hold)
	next_queue_changed.emit(next_queue.slice(0, 3))

# --- High Score Persistence ---

func _update_best_score() -> void:
	if score > best_score:
		best_score = score

func _load_best_score() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		best_score = int(cfg.get_value("scores", "best", 0))

func _save_best_score() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("scores", "best", best_score)
	cfg.save(SAVE_PATH)

# --- Input: Touch Gestures & Keyboard ---

func _gui_input(event: InputEvent) -> void:
	if is_paused or is_game_over or not clearing_rows.is_empty():
		return

	if event is InputEventScreenTouch:
		var ev := event as InputEventScreenTouch
		if ev.pressed:
			touch_active = true
			touch_start_pos = ev.position
			touch_last_pos = ev.position
			touch_start_time = Time.get_ticks_msec() / 1000.0
			touch_moved_horiz = false
			touch_moved_vert = false
			touch_accum_x = 0.0
			touch_accum_y = 0.0
		else:
			if touch_active:
				_handle_touch_release(ev.position)
			touch_active = false

	elif event is InputEventScreenDrag and touch_active:
		var ev := event as InputEventScreenDrag
		var delta := ev.position - touch_last_pos
		touch_last_pos = ev.position
		touch_accum_x += delta.x
		touch_accum_y += delta.y

		var cell_size := _get_cell_size()
		var sens := clampf(touch_sensitivity, 0.5, 2.0)
		var step_x := maxf(18.0, (cell_size * 0.80) / sens)
		var step_y := maxf(16.0, (cell_size * 0.70) / sens)

		while touch_accum_x >= step_x:
			touch_accum_x -= step_x
			touch_moved_horiz = true
			move_right()
		while touch_accum_x <= -step_x:
			touch_accum_x += step_x
			touch_moved_horiz = true
			move_left()

		if touch_accum_y >= step_y and absf(delta.y) >= absf(delta.x) * 0.8:
			while touch_accum_y >= step_y:
				touch_accum_y -= step_y
				touch_moved_vert = true
				soft_drop_step()

func _handle_touch_release(end_pos: Vector2) -> void:
	var dt := (Time.get_ticks_msec() / 1000.0) - touch_start_time
	var total := end_pos - touch_start_pos

	if total.y > 75.0 and dt < 0.24 and absf(total.y) > absf(total.x) * 1.4:
		hard_drop()
		return

	if total.y < -70.0 and dt < 0.28 and absf(total.y) > absf(total.x) * 1.4:
		hold_piece()
		return

	if not touch_moved_horiz and not touch_moved_vert and total.length() < 26.0 and dt < 0.28:
		if end_pos.x >= size.x * 0.5:
			rotate_piece(1)
		else:
			rotate_piece(-1)

func _unhandled_input(event: InputEvent) -> void:
	if is_paused or is_game_over:
		return
	if event is InputEventKey and not event.echo:
		var ev := event as InputEventKey
		if ev.pressed:
			match ev.keycode:
				KEY_LEFT, KEY_A:
					move_dir = -1
					das_timer = 0.0
					arr_timer = 0.0
					move_left()
				KEY_RIGHT, KEY_D:
					move_dir = 1
					das_timer = 0.0
					arr_timer = 0.0
					move_right()
				KEY_DOWN, KEY_S:
					soft_dropping = true
				KEY_UP, KEY_X, KEY_W:
					rotate_piece(1)
				KEY_Z, KEY_CTRL:
					rotate_piece(-1)
				KEY_SPACE:
					hard_drop()
				KEY_C, KEY_SHIFT:
					hold_piece()
		else:
			match ev.keycode:
				KEY_LEFT, KEY_A:
					if move_dir == -1:
						move_dir = 0
				KEY_RIGHT, KEY_D:
					if move_dir == 1:
						move_dir = 0
				KEY_DOWN, KEY_S:
					soft_dropping = false

func _handle_keyboard_das(delta: float) -> void:
	if move_dir == 0:
		return
	das_timer += delta
	if das_timer >= das_delay:
		arr_timer += delta
		while arr_timer >= arr_interval:
			arr_timer -= arr_interval
			if move_dir < 0:
				move_left()
			else:
				move_right()

func _play_sfx(sfx_name: String) -> void:
	if sfx != null:
		sfx.play(sfx_name)

func _vibrate(ms: int) -> void:
	if haptics_enabled:
		Input.vibrate_handheld(ms)

# --- Modern Classic Arcade Rendering ---

func _get_cell_size() -> float:
	# Leave room for the 12px tray rim drawn outside the grid so it never spills onto the side pockets
	return floorf(minf((size.x - 30.0) / float(COLS), (size.y - 30.0) / float(VISIBLE_ROWS)))

func _get_board_rect() -> Rect2:
	var cs := _get_cell_size()
	var w := cs * COLS
	var h := cs * VISIBLE_ROWS
	var ox := floorf((size.x - w) * 0.5)
	var oy := floorf((size.y - h) * 0.5)
	return Rect2(ox, oy, w, h)

func _spawn_sparks(gx: int, vis_y: int, color: Color, count: int) -> void:
	var br := _get_board_rect()
	var cs := _get_cell_size()
	var center := br.position + Vector2((gx + 0.5) * cs, (vis_y + 0.5) * cs)
	for i in range(count):
		var angle := randf_range(0.0, TAU)
		var spd := randf_range(110.0, 360.0)
		particles.append({
			"pos": center + Vector2(randf_range(-cs * 0.35, cs * 0.35), randf_range(-cs * 0.35, cs * 0.35)),
			"vel": Vector2(cos(angle), sin(angle)) * spd + Vector2(0, -80.0),
			"size": randf_range(4.0, 8.5),
			"color": color,
			"life": randf_range(0.32, 0.62),
			"max_life": 0.62,
		})

func _spawn_hard_drop_trail(from_y: int, to_y: int) -> void:
	var br := _get_board_rect()
	var cs := _get_cell_size()
	var color := TetrominoData.get_color(active_type)
	for cell: Vector2i in TetrominoData.get_cells(active_type, active_rot):
		var gx := active_pos.x + cell.x
		var y1 := maxi(0, from_y + cell.y - BUFFER_ROWS)
		var y2 := maxi(0, to_y + cell.y - BUFFER_ROWS)
		if y2 > y1:
			trails.append({
				"rect": Rect2(br.position.x + gx * cs + 2, br.position.y + y1 * cs, cs - 4, (y2 - y1) * cs),
				"color": color,
				"life": 0.16,
				"max_life": 0.16,
			})

func _update_visual_effects(delta: float) -> void:
	if shake_strength > 0.0:
		shake_strength = maxf(0.0, shake_strength - delta * 28.0)

	for i in range(particles.size() - 1, -1, -1):
		var p := particles[i]
		p["life"] -= delta
		if p["life"] <= 0.0:
			particles.remove_at(i)
		else:
			p["vel"].y += 720.0 * delta
			p["pos"] += p["vel"] * delta

	for i in range(trails.size() - 1, -1, -1):
		var t := trails[i]
		t["life"] -= delta
		if t["life"] <= 0.0:
			trails.remove_at(i)

func _draw() -> void:
	var br := _get_board_rect()
	var cs := _get_cell_size()
	var shake := Vector2(randf_range(-shake_strength, shake_strength), randf_range(-shake_strength, shake_strength)) if shake_strength > 0.1 else Vector2.ZERO
	var origin := br.position + shake

	# Frosted-glass elevated tray with warm rim light and deep shadow
	var tray_rect := Rect2(origin - Vector2(12, 12), br.size + Vector2(24, 24))
	var tray_sb := StyleBoxFlat.new()
	tray_sb.bg_color = Color(0.088, 0.10, 0.145, 0.92)
	tray_sb.border_color = Color(0.52, 0.66, 0.88, 0.24)
	tray_sb.border_width_left = 1
	tray_sb.border_width_top = 2
	tray_sb.border_width_right = 1
	tray_sb.border_width_bottom = 3
	tray_sb.set_corner_radius_all(20)
	tray_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	tray_sb.shadow_size = 28
	tray_sb.shadow_offset = Vector2(0, 10)
	draw_style_box(tray_sb, tray_rect)

	# Smooth dark glass inner well + minimalist intersection dot grid
	var well_sb := StyleBoxFlat.new()
	well_sb.bg_color = Color(0.052, 0.062, 0.095, 0.94)
	well_sb.border_color = Color(0.0, 0.0, 0.0, 0.35)
	well_sb.border_width_top = 2
	well_sb.border_width_left = 1
	well_sb.border_width_right = 1
	well_sb.set_corner_radius_all(12)
	draw_style_box(well_sb, Rect2(origin, br.size))

	var dot_color := Color(0.72, 0.82, 0.98, 0.16)
	var dot_radius := maxf(1.4, cs * 0.045)
	for y in range(1, VISIBLE_ROWS):
		for x in range(1, COLS):
			draw_circle(Vector2(origin.x + x * cs, origin.y + y * cs), dot_radius, dot_color)

	# Hard drop trails
	for t in trails:
		var alpha: float = (float(t["life"]) / float(t["max_life"])) * 0.24
		var c: Color = t["color"]
		c.a = alpha
		var r: Rect2 = t["rect"]
		r.position += shake
		draw_rect(r, c, true)

	# Locked blocks
	var flash_ratio := clampf(clear_anim_timer / CLEAR_FLASH_DURATION, 0.0, 1.0)
	for y in range(BUFFER_ROWS, TOTAL_ROWS):
		var vis_y := y - BUFFER_ROWS
		var is_clearing := clearing_rows.has(y)
		for x in range(COLS):
			var cell_type: String = grid[y][x]
			if cell_type != "":
				var cell_rect := Rect2(origin.x + x * cs, origin.y + vis_y * cs, cs, cs)
				if is_clearing:
					var base := TetrominoData.get_color(cell_type)
					var flash_col := base.lerp(Color(1.0, 0.98, 0.92, 1.0), 0.55 + 0.45 * sin(flash_ratio * PI * 3.0))
					draw_arcade_block(self, cell_rect, flash_col, 1.0)
				else:
					draw_arcade_block(self, cell_rect, TetrominoData.get_color(cell_type), 1.0)

	# Ghost & Active piece
	if not is_game_over and active_type != "" and clearing_rows.is_empty():
		var ghost_y := _get_ghost_y()
		var p_color := TetrominoData.get_color(active_type)
		for cell: Vector2i in TetrominoData.get_cells(active_type, active_rot):
			var gx := active_pos.x + cell.x
			var gy := ghost_y + cell.y - BUFFER_ROWS
			if gy >= 0 and gy < VISIBLE_ROWS:
				var g_rect := Rect2(origin.x + gx * cs, origin.y + gy * cs, cs, cs)
				_draw_ghost_block(g_rect, p_color)

		for cell: Vector2i in TetrominoData.get_cells(active_type, active_rot):
			var ax := active_pos.x + cell.x
			var ay := active_pos.y + cell.y - BUFFER_ROWS
			if ay >= 0 and ay < VISIBLE_ROWS:
				var a_rect := Rect2(origin.x + ax * cs, origin.y + ay * cs, cs, cs)
				draw_arcade_block(self, a_rect, p_color, 1.0)

	# Arcade spark particles
	for p in particles:
		var ratio: float = clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var c: Color = p["color"].lightened(0.35)
		c.a = ratio
		var sz: float = float(p["size"]) * ratio
		draw_rect(Rect2(p["pos"] - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz)), c, true)

func _draw_ghost_block(rect: Rect2, base_color: Color) -> void:
	var r := rect.grow(-1.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(base_color.r, base_color.g, base_color.b, 0.10)
	sb.border_color = Color(base_color.r, base_color.g, base_color.b, 0.45)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(maxi(2, int(r.size.x * 0.09)))
	draw_style_box(sb, r)

# Tight Classic-Modern 3D Ceramic Tetromino Tile
static func draw_arcade_block(canvas: CanvasItem, rect: Rect2, base_color: Color, alpha_mult: float = 1.0) -> void:
	var r := rect.grow(-0.5)
	var radius := maxi(2, int(r.size.x * 0.08))

	# 1. Crisp 3D beveled tile body
	var body_sb := StyleBoxFlat.new()
	body_sb.bg_color = Color(base_color.r, base_color.g, base_color.b, base_color.a * alpha_mult)
	body_sb.border_color = base_color.darkened(0.36)
	body_sb.border_color.a = alpha_mult
	body_sb.border_width_bottom = maxi(2, int(r.size.y * 0.12))
	body_sb.border_width_right = maxi(1, int(r.size.x * 0.07))
	body_sb.border_width_top = 1
	body_sb.border_width_left = 1
	body_sb.set_corner_radius_all(radius)
	canvas.draw_style_box(body_sb, r)

	# 2. Inner lit ceramic facet
	var core_rect := r.grow(-maxf(2.5, r.size.x * 0.12))
	if core_rect.size.x > 4.0 and core_rect.size.y > 4.0:
		var core_col := base_color.lightened(0.14)
		var core_sb := StyleBoxFlat.new()
		core_sb.bg_color = Color(core_col.r, core_col.g, core_col.b, 0.55 * alpha_mult)
		core_sb.border_color = Color(1.0, 1.0, 1.0, 0.22 * alpha_mult)
		core_sb.border_width_top = 1
		core_sb.border_width_left = 1
		core_sb.set_corner_radius_all(maxi(1, radius - 1))
		canvas.draw_style_box(core_sb, core_rect)

	# 3. Subtle upper specular highlight
	if r.size.x >= 12.0:
		var gloss_h := maxf(2.5, r.size.y * 0.22)
		var gloss_rect := Rect2(
			r.position.x + r.size.x * 0.10,
			r.position.y + r.size.y * 0.08,
			r.size.x * 0.80,
			gloss_h
		)
		var gloss_sb := StyleBoxFlat.new()
		gloss_sb.bg_color = Color(1.0, 1.0, 1.0, 0.26 * alpha_mult)
		gloss_sb.set_corner_radius_all(2)
		canvas.draw_style_box(gloss_sb, gloss_rect)
