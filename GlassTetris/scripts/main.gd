extends Control

const SETTINGS_PATH: String = "user://tetris_arcade_save.cfg"
const ICON_SOUND_ON: Texture2D = preload("res://assets/icons/sound_on.svg")
const ICON_SOUND_OFF: Texture2D = preload("res://assets/icons/sound_off.svg")
const ICON_STATS: Texture2D = preload("res://assets/icons/stats.svg")
const ICON_SETTINGS: Texture2D = preload("res://assets/icons/settings.svg")
const ICON_HELP: Texture2D = preload("res://assets/icons/help.svg")
const ICON_HOME: Texture2D = preload("res://assets/icons/home.svg")
const ICON_MUSIC: Texture2D = preload("res://assets/icons/music.svg")
const ICON_VIBRATE: Texture2D = preload("res://assets/icons/vibrate.svg")
const ICON_GAMEPAD: Texture2D = preload("res://assets/icons/gamepad.svg")
const ICON_LEFT: Texture2D = preload("res://assets/icons/left.svg")
const ICON_ROT: Texture2D = preload("res://assets/icons/rot_cw.svg")
const ICON_DROP: Texture2D = preload("res://assets/icons/drop.svg")
const AMBER: Color = Color(0.98, 0.74, 0.2, 1.0)
const TEAL: Color = Color(0.30, 0.82, 0.86, 1.0)
const VIOLET: Color = Color(0.64, 0.50, 1.0, 1.0)
const CORAL: Color = Color(0.96, 0.46, 0.50, 1.0)

@onready var safe_margin: MarginContainer = %SafeMargin
@onready var bg_rect: ColorRect = %Background
@onready var sfx: SoundFX = %SoundFX
@onready var leaderboard: LeaderboardClient = %Leaderboard
@onready var board: TetrisBoard = %Board
@onready var score_label: Label = %ScoreValue
@onready var best_label: Label = %BestValue
@onready var level_label: Label = %LevelValue
@onready var lines_label: Label = %LinesValue
@onready var daily_time_label: Label = %DailyTimeLabel
@onready var hold_preview: PiecePreview = %HoldPreview
@onready var next_preview_1: PiecePreview = %NextPreview1
@onready var next_preview_2: PiecePreview = %NextPreview2
@onready var next_preview_3: PiecePreview = %NextPreview3
@onready var banner_label: Label = %BannerLabel
@onready var touch_bar: HBoxContainer = %TouchControlsBar
@onready var title_overlay: ColorRect = %TitleOverlay
@onready var title_best_label: Label = %TitleBestLabel
@onready var btn_play: Button = %BtnPlay
@onready var start_level_label: Label = %StartLevelLabel
@onready var pause_overlay: ColorRect = %PauseOverlay
@onready var settings_overlay: ColorRect = %SettingsOverlay
@onready var stats_overlay: ColorRect = %StatsOverlay
@onready var help_overlay: ColorRect = %HelpOverlay
@onready var limit_overlay: ColorRect = %LimitOverlay
@onready var game_over_overlay: ColorRect = %GameOverOverlay
@onready var final_stats_label: Label = %FinalStatsLabel
@onready var stats_body_label: Label = %StatsBodyLabel
@onready var lb_rows_vbox: VBoxContainer = %LbRowsVBox
@onready var lb_list_label: Label = %LbListLabel
@onready var limit_desc_label: Label = %LimitDescLabel
var btn_sound: Button = null
@onready var daily_ring: DailyRing = %DailyRing
@onready var play_area: Control = $SafeMargin/RootVBox/PlayArea
@onready var edit_nickname: LineEdit = %EditNickname
@onready var chk_sound: CheckButton = %ChkSound
@onready var chk_haptics: CheckButton = %ChkHaptics
@onready var chk_pad: CheckButton = %ChkPad
@onready var opt_palette: OptionButton = %OptPalette
@onready var opt_bg_theme: OptionButton = %OptBgTheme
@onready var sld_sensitivity: HSlider = %SldSensitivity
@onready var lbl_sens_val: Label = %LblSensVal

var banner_tween: Tween
var _score_tween: Tween
var _play_pulse_tween: Tween
var _last_displayed_score: int = 0
var _was_paused_before_modal: bool = false
var _daily_save_accum: float = 0.0
var _limit_notice_shown: bool = false
var selected_start_level: int = 1
var current_palette: String = "ceramic"
var current_bg_theme: String = "obsidian"
var stats_mgr: StatsManager = StatsManager.new()

# Phase 2 UI state
var menu_overlay: ColorRect
var _menu_was_paused: bool = false
var _return_to_menu: bool = false
var _best_at_start: int = 0
var _final_tween: Tween
var _record_label: Label
var _tile_sound: Button
var _tile_music: Button
var _tile_haptics: Button
var _tile_pad: Button
var _palette_btns: Array[Button] = []
var _bg_btns: Array[Button] = []

const PALETTE_KEYS: Array[String] = ["ceramic", "pastel", "classic", "ocean"]
const PALETTE_LABELS: Array[String] = ["Seramik", "Pastel", "Klasik", "Okyanus"]
const BG_KEYS: Array[String] = ["obsidian", "midnight", "forest", "warm_wood"]
const BG_LABELS: Array[String] = ["Obsidyen", "Gece Mavisi", "Orman", "Sıcak Kahve"]
const BG_THEMES: Dictionary = {
	"obsidian": {
		"top": Color(0.098, 0.106, 0.141),
		"bot": Color(0.063, 0.068, 0.094),
		"glow": Color(0.032, 0.036, 0.055),
	},
	"midnight": {
		"top": Color(0.065, 0.115, 0.215),
		"bot": Color(0.035, 0.058, 0.125),
		"glow": Color(0.025, 0.055, 0.115),
	},
	"forest": {
		"top": Color(0.068, 0.135, 0.110),
		"bot": Color(0.038, 0.078, 0.062),
		"glow": Color(0.022, 0.065, 0.048),
	},
	"warm_wood": {
		"top": Color(0.155, 0.105, 0.078),
		"bot": Color(0.088, 0.058, 0.042),
		"glow": Color(0.065, 0.038, 0.022),
	},
}

func _ready() -> void:
	board.sfx = sfx
	board.stats_changed.connect(_on_stats_changed)
	board.hold_changed.connect(_on_hold_changed)
	board.next_queue_changed.connect(_on_next_queue_changed)
	board.action_banner.connect(_on_action_banner)
	board.game_over.connect(_on_game_over)

	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)

	_setup_theme_options()
	_build_settings_tiles()
	_build_menu_overlay()
	_build_title_actions()
	_build_pause_extras()
	_build_help_pages()
	_build_nick_status()
	_build_name_picker()
	_load_settings()
	stats_mgr.load_data()
	board.best_score = maxi(board.best_score, stats_mgr.all_time_best)
	_update_daily_time_label()

	leaderboard.leaderboard_loaded.connect(_on_leaderboard_loaded)
	leaderboard.leaderboard_error.connect(_on_leaderboard_error)
	leaderboard.score_submitted.connect(_on_score_submitted)
	leaderboard.nickname_result.connect(_on_nickname_result)
	edit_nickname.text = leaderboard.nickname
	_request_leaderboard("daily")

	title_best_label.text = "EN İYİ SKOR: %d" % stats_mgr.all_time_best
	best_label.text = str(stats_mgr.all_time_best)

	title_overlay.visible = true
	pause_overlay.visible = false
	settings_overlay.visible = false
	stats_overlay.visible = false
	help_overlay.visible = false
	limit_overlay.visible = false
	game_over_overlay.visible = false
	banner_label.modulate.a = 0.0
	_update_start_level_label()
	call_deferred("_start_play_pulse")
	_wire_button_juice(self)
	sfx.start_music()
	call_deferred("_maybe_show_name_picker")

func _apply_safe_area() -> void:
	if not (OS.get_name() == "Android" or OS.get_name() == "iOS"):
		safe_margin.add_theme_constant_override("margin_top", 20)
		safe_margin.add_theme_constant_override("margin_bottom", 20)
		safe_margin.add_theme_constant_override("margin_left", 18)
		safe_margin.add_theme_constant_override("margin_right", 18)
		return

	var screen_size := Vector2(DisplayServer.screen_get_size())
	if screen_size.x <= 0.0 or screen_size.y <= 0.0:
		return
	var safe := DisplayServer.get_display_safe_area()
	var vp_size := get_viewport_rect().size
	var scale_y := vp_size.y / screen_size.y
	var scale_x := vp_size.x / screen_size.x

	var top_inset := clampi(int(round(safe.position.y * scale_y)), 0, 140)
	var bottom_inset := clampi(int(round((screen_size.y - (safe.position.y + safe.size.y)) * scale_y)), 0, 140)
	var left_inset := clampi(int(round(safe.position.x * scale_x)), 0, 80)
	var right_inset := clampi(int(round((screen_size.x - (safe.position.x + safe.size.x)) * scale_x)), 0, 80)

	safe_margin.add_theme_constant_override("margin_top", maxi(20, top_inset + 12))
	safe_margin.add_theme_constant_override("margin_bottom", maxi(20, bottom_inset + 12))
	safe_margin.add_theme_constant_override("margin_left", maxi(18, left_inset + 10))
	safe_margin.add_theme_constant_override("margin_right", maxi(18, right_inset + 10))

func _setup_theme_options() -> void:
	opt_palette.clear()
	for label in PALETTE_LABELS:
		opt_palette.add_item(label)
	opt_palette.item_selected.connect(_on_palette_selected)

	opt_bg_theme.clear()
	for label in BG_LABELS:
		opt_bg_theme.add_item(label)
	opt_bg_theme.item_selected.connect(_on_bg_theme_selected)

	_build_color_swatch_row(opt_palette, PALETTE_KEYS, PALETTE_LABELS, true)
	_build_color_swatch_row(opt_bg_theme, BG_KEYS, BG_LABELS, false)

func _build_color_swatch_row(opt: OptionButton, keys: Array[String], labels: Array[String], is_palette: bool) -> void:
	var row := opt.get_parent() as HBoxContainer
	if row == null:
		return
	opt.visible = false
	var old_lbl := row.get_node_or_null("Lbl") as Label
	if old_lbl:
		old_lbl.visible = false
	# Section header above the row
	var vb := row.get_parent() as VBoxContainer
	var header := _section_header("BLOK RENKLER\u0130" if is_palette else "ARKA PLAN")
	vb.add_child(header)
	vb.move_child(header, row.get_index())

	var strip := HBoxContainer.new()
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip.add_theme_constant_override("separation", 10)
	row.add_child(strip)

	for i in range(keys.size()):
		var key: String = keys[i]
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 96)
		btn.set_meta("key", key)

		var inner := VBoxContainer.new()
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_theme_constant_override("separation", 4)
		btn.add_child(inner)

		var prev := Control.new()
		prev.size_flags_vertical = Control.SIZE_EXPAND_FILL
		prev.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(prev)
		if is_palette:
			prev.draw.connect(func(): _draw_palette_preview(prev, key))
		else:
			prev.draw.connect(func(): _draw_bg_preview(prev, key))

		var lb := Label.new()
		lb.text = labels[i]
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.add_theme_font_size_override("font_size", 14)
		lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(lb)

		if is_palette:
			btn.pressed.connect(func():
				_apply_palette(key)
				_save_settings()
			)
			_palette_btns.append(btn)
		else:
			btn.pressed.connect(func():
				_apply_bg_theme(key)
				_save_settings()
			)
			_bg_btns.append(btn)
		strip.add_child(btn)
	_refresh_swatch_selection()

func _draw_palette_preview(c: Control, key: String) -> void:
	var pal: Dictionary = TetrominoData.PALETTES[key]
	var cs := floorf(minf(c.size.x / 3.4, c.size.y / 2.2))
	if cs < 4.0:
		return
	var ox := floorf((c.size.x - cs * 3.0) * 0.5)
	var oy := floorf((c.size.y - cs * 2.0) * 0.5)
	# Mini T-piece on top of an L-ish base, using several palette colors
	var cells := [
		[Vector2(1, 0), "T"], [Vector2(0, 1), "I"], [Vector2(1, 1), "T"], [Vector2(2, 1), "Z"], [Vector2(2, 0), "O"],
	]
	for cell in cells:
		var p: Vector2 = cell[0]
		var col: Color = pal[cell[1]]
		TetrisBoard.draw_arcade_block(c, Rect2(ox + p.x * cs, oy + p.y * cs, cs, cs), col, 1.0)

func _draw_bg_preview(c: Control, key: String) -> void:
	var t: Dictionary = BG_THEMES[key]
	var top: Color = t["top"]
	var bot: Color = t["bot"]
	var glow: Color = t["glow"]
	var r := Rect2(Vector2(2, 2), c.size - Vector2(4, 4))
	var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var cols := PackedColorArray([top.lightened(0.08), top.lightened(0.08), bot, bot])
	c.draw_polygon(pts, cols)
	c.draw_circle(r.get_center() + Vector2(0, -r.size.y * 0.08), minf(r.size.x, r.size.y) * 0.32, Color(glow.r * 3.0, glow.g * 3.0, glow.b * 3.0, 0.55))

func _swatch_style(selected: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.13, 0.19, 0.95) if not selected else Color(0.20, 0.17, 0.10, 0.95)
	sb.border_color = AMBER if selected else Color(0.40, 0.50, 0.70, 0.30)
	var w := 3 if selected else 1
	sb.border_width_left = w
	sb.border_width_top = w
	sb.border_width_right = w
	sb.border_width_bottom = w + 2
	sb.set_corner_radius_all(14)
	if selected:
		sb.shadow_color = Color(AMBER.r, AMBER.g, AMBER.b, 0.25)
		sb.shadow_size = 8
	return sb

func _refresh_swatch_selection() -> void:
	for b in _palette_btns:
		var sel: bool = str(b.get_meta("key")) == current_palette
		var sb := _swatch_style(sel)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)
		(b.get_child(0).get_child(0) as Control).queue_redraw()
	for b in _bg_btns:
		var sel: bool = str(b.get_meta("key")) == current_bg_theme
		var sb := _swatch_style(sel)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)

func _apply_palette(key: String) -> void:
	current_palette = key if PALETTE_KEYS.has(key) else "ceramic"
	TetrominoData.current_palette = current_palette
	_refresh_swatch_selection()
	board.queue_redraw()
	hold_preview.queue_redraw()
	next_preview_1.queue_redraw()
	next_preview_2.queue_redraw()
	next_preview_3.queue_redraw()

func _apply_bg_theme(key: String) -> void:
	current_bg_theme = key if BG_KEYS.has(key) else "obsidian"
	_refresh_swatch_selection()
	var t: Dictionary = BG_THEMES[current_bg_theme]
	var mat := bg_rect.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("top_color", t["top"])
		mat.set_shader_parameter("bot_color", t["bot"])
		mat.set_shader_parameter("glow_color", t["glow"])

func _on_palette_selected(idx: int) -> void:
	if idx >= 0 and idx < PALETTE_KEYS.size():
		_apply_palette(PALETTE_KEYS[idx])
		_save_settings()

func _on_bg_theme_selected(idx: int) -> void:
	if idx >= 0 and idx < BG_KEYS.size():
		_apply_bg_theme(BG_KEYS[idx])
		_save_settings()

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	var sound_on := true
	var haptics_on := true
	var pad_on := true
	var sens := 1.0
	var pal := "ceramic"
	var bg := "obsidian"
	var music_on := true
	if cfg.load(SETTINGS_PATH) == OK:
		sound_on = bool(cfg.get_value("settings", "sound", true))
		haptics_on = bool(cfg.get_value("settings", "haptics", true))
		pad_on = bool(cfg.get_value("settings", "show_pad", true))
		sens = float(cfg.get_value("settings", "sensitivity", 1.0))
		pal = str(cfg.get_value("settings", "palette", "ceramic"))
		bg = str(cfg.get_value("settings", "bg_theme", "obsidian"))
		music_on = bool(cfg.get_value("settings", "music", true))

	sfx.music_enabled = music_on
	sfx.enabled = sound_on
	board.haptics_enabled = haptics_on
	board.touch_sensitivity = sens
	touch_bar.visible = pad_on

	chk_sound.button_pressed = sound_on
	chk_haptics.button_pressed = haptics_on
	chk_pad.button_pressed = pad_on
	sld_sensitivity.value = sens
	lbl_sens_val.text = "%.1fx" % sens
	_apply_palette(pal)
	_apply_bg_theme(bg)
	opt_palette.selected = maxi(0, PALETTE_KEYS.find(current_palette))
	opt_bg_theme.selected = maxi(0, BG_KEYS.find(current_bg_theme))
	sld_sensitivity.get_parent().visible = not pad_on
	_sync_sound_icon()
	_sync_setting_tiles()

func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("settings", "sound", sfx.enabled)
	cfg.set_value("settings", "haptics", board.haptics_enabled)
	cfg.set_value("settings", "show_pad", touch_bar.visible)
	cfg.set_value("settings", "sensitivity", board.touch_sensitivity)
	cfg.set_value("settings", "palette", current_palette)
	cfg.set_value("settings", "bg_theme", current_bg_theme)
	cfg.set_value("settings", "music", sfx.music_enabled)
	cfg.save(SETTINGS_PATH)

func _sync_sound_icon() -> void:
	var tex := ICON_SOUND_ON if sfx.enabled else ICON_SOUND_OFF
	if btn_sound and btn_sound.has_meta("icon_rect"):
		(btn_sound.get_meta("icon_rect") as TextureRect).texture = tex
		(btn_sound.get_meta("caption") as Label).text = "Ses Açık" if sfx.enabled else "Ses Kapalı"
	if _tile_sound:
		_tile_sound.set_pressed_no_signal(sfx.enabled)
		_style_toggle_tile(_tile_sound, sfx.enabled)

func _process(delta: float) -> void:
	if not title_overlay.visible and not menu_overlay.visible and not pause_overlay.visible and not settings_overlay.visible and not stats_overlay.visible and not help_overlay.visible and not limit_overlay.visible and not game_over_overlay.visible and not board.is_paused and not board.is_game_over:
		stats_mgr.add_play_time(delta)
		_game_play_seconds += delta
		_daily_save_accum += delta
		_update_daily_time_label()
		if stats_mgr.is_daily_limit_reached() and not _limit_notice_shown:
			_limit_notice_shown = true
			_on_action_banner("SÜRE DOLDU — BU EL SON!", 3.2)
		if _daily_save_accum >= 5.0:
			_daily_save_accum = 0.0
			stats_mgr.save_data()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		stats_mgr.save_data()

func _update_daily_time_label() -> void:
	var total_sec := int(stats_mgr.daily_seconds)
	var mins := int(total_sec / 60)
	var secs := total_sec % 60
	daily_time_label.text = "BUGÜN %02d:%02d" % [mins, secs]
	if daily_ring:
		daily_ring.set_progress(stats_mgr.daily_seconds / stats_mgr.get_daily_limit_seconds(), mins)
	if mins >= 20:
		daily_time_label.add_theme_color_override("font_color", Color(0.96, 0.72, 0.18, 1.0))
	else:
		daily_time_label.add_theme_color_override("font_color", Color(0.88, 0.92, 0.98, 1.0))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			if settings_overlay.visible:
				_on_btn_close_settings_pressed()
			elif stats_overlay.visible:
				_on_btn_close_stats_pressed()
			elif help_overlay.visible:
				_on_btn_close_help_pressed()
			elif menu_overlay.visible:
				_close_menu()
			elif not title_overlay.visible and not limit_overlay.visible and not board.is_game_over:
				_toggle_pause()

func _start_play_pulse() -> void:
	if btn_play == null:
		return
	btn_play.pivot_offset = btn_play.size * 0.5
	if _play_pulse_tween and _play_pulse_tween.is_valid():
		_play_pulse_tween.kill()
	_play_pulse_tween = create_tween().set_loops()
	_play_pulse_tween.tween_property(btn_play, "scale", Vector2(1.035, 1.035), 1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_play_pulse_tween.tween_property(btn_play, "scale", Vector2.ONE, 1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _kill_overlay_tween(overlay: Control) -> void:
	if overlay.has_meta("tw"):
		var t = overlay.get_meta("tw")
		if t is Tween and (t as Tween).is_valid():
			(t as Tween).kill()

func _show_modal(overlay: Control) -> void:
	_kill_overlay_tween(overlay)
	overlay.visible = true
	overlay.modulate.a = 0.0
	var card := overlay.get_node_or_null("Center/Card") as Control
	var tw := create_tween().set_parallel(true)
	tw.tween_property(overlay, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if card:
		card.pivot_offset = card.size * 0.5
		card.scale = Vector2(0.92, 0.92)
		tw.tween_property(card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	overlay.set_meta("tw", tw)

## Fades + shrinks an overlay out, then hides it and runs `after` (if given).
func _hide_modal(overlay: Control, after: Callable = Callable()) -> void:
	_kill_overlay_tween(overlay)
	if not overlay.visible:
		if after.is_valid():
			after.call()
		return
	var card := overlay.get_node_or_null("Center/Card") as Control
	var tw := create_tween().set_parallel(true)
	tw.tween_property(overlay, "modulate:a", 0.0, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	if card:
		card.pivot_offset = card.size * 0.5
		tw.tween_property(card, "scale", Vector2(0.94, 0.94), 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func():
		overlay.visible = false
		overlay.modulate.a = 1.0
		if card:
			card.scale = Vector2.ONE
		if after.is_valid():
			after.call()
	)
	overlay.set_meta("tw", tw)

func _on_stats_changed(score: int, best_score: int, level: int, lines: int, _combo: int) -> void:
	stats_mgr.record_score(score)
	score_label.text = str(score)
	if score > _last_displayed_score:
		score_label.pivot_offset = score_label.size * 0.5
		if _score_tween and _score_tween.is_valid():
			_score_tween.kill()
		score_label.scale = Vector2(1.16, 1.16)
		_score_tween = create_tween()
		_score_tween.tween_property(score_label, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_last_displayed_score = score
	best_label.text = str(maxi(best_score, stats_mgr.all_time_best))
	level_label.text = str(level)
	lines_label.text = str(lines)

func _on_hold_changed(piece_type: String, can_hold: bool) -> void:
	hold_preview.set_piece(piece_type, not can_hold)

func _on_next_queue_changed(next_pieces: Array) -> void:
	var previews: Array[PiecePreview] = [next_preview_1, next_preview_2, next_preview_3]
	for i in range(previews.size()):
		if i < next_pieces.size():
			previews[i].set_piece(next_pieces[i], false)
		else:
			previews[i].set_piece("", false)

func _on_action_banner(text: String, hold_time: float = 0.4) -> void:
	banner_label.text = text
	if banner_tween and banner_tween.is_valid():
		banner_tween.kill()
	banner_label.modulate.a = 1.0
	banner_label.scale = Vector2(1.22, 1.22)
	banner_tween = create_tween().set_parallel(true)
	banner_tween.tween_property(banner_label, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	banner_tween.tween_property(banner_label, "modulate:a", 0.0, 0.85).set_delay(hold_time)

func _on_game_over(final_score: int, best_score: int, final_level: int, final_lines: int) -> void:
	stats_mgr.record_score(final_score)
	stats_mgr.save_data()
	_set_gameover_lb_status("Sıralama güncelleniyor...")
	_lb_after_submit_period = "daily"
	leaderboard.submit_game(final_score, final_lines, final_level, maxi(1, int(_game_play_seconds)), int(stats_mgr.daily_seconds))
	var best := maxi(best_score, stats_mgr.all_time_best)
	var is_record := final_score > 0 and final_score > _best_at_start
	_animate_final_stats(final_score, best, final_level, final_lines, is_record)
	if is_record:
		_on_action_banner("YENİ REKOR!", 1.6)
		sfx.play("tetris")
	title_best_label.text = "EN İYİ SKOR: %d" % best
	if stats_mgr.is_daily_limit_reached():
		_show_daily_limit_modal()
	else:
		_show_modal(game_over_overlay)

func _show_daily_limit_modal() -> void:
	var limit_mins := int(stats_mgr.get_daily_limit_seconds() / 60.0)
	limit_desc_label.text = "Bugünkü %d dakikalık sakin oyun süreni tamamladın.\n\nBugünkü En İyi Skorun: %d\nYarın yeni bir başlangıçla görüşmek üzere." % [limit_mins, stats_mgr.daily_best]
	game_over_overlay.visible = false
	pause_overlay.visible = false
	_show_modal(limit_overlay)

func _toggle_pause() -> void:
	var next_paused := not board.is_paused
	board.set_paused(next_paused)
	if next_paused:
		_show_modal(pause_overlay)
	else:
		pause_overlay.visible = false

# --- Button Handlers ---

func _on_btn_play_pressed() -> void:
	if stats_mgr.is_daily_limit_reached():
		title_overlay.visible = false
		_show_daily_limit_modal()
		return
	_hide_modal(title_overlay, _start_game)

func _update_start_level_label() -> void:
	start_level_label.text = "BAŞLANGIÇ SEVİYESİ: %d" % selected_start_level

func _on_btn_lvl_prev_pressed() -> void:
	selected_start_level = maxi(1, selected_start_level - 1)
	_update_start_level_label()

func _on_btn_lvl_next_pressed() -> void:
	selected_start_level = mini(10, selected_start_level + 1)
	_update_start_level_label()

func _on_btn_help_pressed() -> void:
	_show_modal(help_overlay)

func _on_btn_close_help_pressed() -> void:
	_hide_modal(help_overlay, _after_child_closed)

func _on_btn_quit_pressed() -> void:
	stats_mgr.save_data()
	_save_settings()
	get_tree().quit()

func _on_btn_pause_pressed() -> void:
	if not title_overlay.visible and not menu_overlay.visible and not board.is_game_over and not settings_overlay.visible and not stats_overlay.visible and not limit_overlay.visible:
		_toggle_pause()

func _on_btn_resume_pressed() -> void:
	_toggle_pause()

func _on_btn_restart_pressed() -> void:
	if stats_mgr.is_daily_limit_reached():
		_show_daily_limit_modal()
		return
	_start_game()

func _on_btn_sound_pressed() -> void:
	sfx.enabled = not sfx.enabled
	chk_sound.button_pressed = sfx.enabled
	_sync_sound_icon()
	_save_settings()

func _on_btn_stats_pressed() -> void:
	if stats_overlay.visible:
		return
	_was_paused_before_modal = board.is_paused
	if not title_overlay.visible and not board.is_game_over:
		board.set_paused(true)
	stats_mgr.refresh_if_period_changed()
	_update_daily_time_label()
	var pending := leaderboard.pending_count()
	var rank_status := "Sıralamadaki adın: %s" % leaderboard.nickname
	if pending > 0:
		rank_status += "  ·  %d oyun gönderilmeyi bekliyor" % pending
	stats_body_label.text = "BUGÜN: %d  |  HAFTA: %d  |  AY: %d  |  EN İYİ: %d\n%s" % [
		stats_mgr.daily_best, stats_mgr.weekly_best, stats_mgr.monthly_best, stats_mgr.all_time_best, rank_status
	]
	_show_modal(stats_overlay)
	_clear_leaderboard_cards()
	lb_list_label.visible = true
	lb_list_label.text = "Yükleniyor..."
	leaderboard.fetch_leaderboard("daily")

const LB_TOP_N: int = 10
var _lb_after_submit_period: String = ""
var _game_play_seconds: float = 0.0

func _on_score_submitted(_ok: bool) -> void:
	if _lb_after_submit_period != "":
		var p := _lb_after_submit_period
		_lb_after_submit_period = ""
		leaderboard.fetch_leaderboard(p)

func _clear_leaderboard_cards() -> void:
	for child in lb_rows_vbox.get_children():
		if child != lb_list_label:
			child.queue_free()

func _request_leaderboard(period: String) -> void:
	_clear_leaderboard_cards()
	lb_list_label.visible = true
	lb_list_label.text = "Yükleniyor..."
	leaderboard.fetch_leaderboard(period)

## Server rows: {rank, nickname, best_score, is_me}. Top N, plus the caller's own row if ranked lower.
func _split_rows(rows: Array) -> Dictionary:
	var top: Array = []
	var me_row = null
	for r in rows:
		if typeof(r) != TYPE_DICTIONARY:
			continue
		if int(r.get("rank", 999)) <= LB_TOP_N and top.size() < LB_TOP_N:
			top.append(r)
		elif bool(r.get("is_me", false)):
			me_row = r
	return {"top": top, "me": me_row}

func _card_from_row(row: Dictionary, compact: bool = false) -> PanelContainer:
	return _create_leaderboard_card(int(row.get("rank", 0)), str(row.get("nickname", "Oyuncu")), int(row.get("best_score", 0)), _is_me_row(row), compact)

func _gap_label() -> Label:
	var l := Label.new()
	l.text = "· · ·"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", Color(0.6, 0.66, 0.78, 0.8))
	return l

func _on_leaderboard_loaded(_period: String, rows: Array) -> void:
	_clear_leaderboard_cards()
	var parts := _split_rows(rows)
	var top: Array = parts["top"]
	_fill_gameover_lb(parts)
	if top.is_empty():
		lb_list_label.visible = true
		lb_list_label.text = "Henüz sıralamaya giren oyuncu yok."
		return
	lb_list_label.visible = false
	for row in top:
		lb_rows_vbox.add_child(_card_from_row(row))
	if parts["me"] != null:
		lb_rows_vbox.add_child(_gap_label())
		lb_rows_vbox.add_child(_card_from_row(parts["me"]))

func _is_me_row(row: Dictionary) -> bool:
	return bool(row.get("is_me", false))

# ---- Game-over mini leaderboard (top 10) ----
var _go_lb_box: VBoxContainer
var _go_lb_status: Label

func _set_gameover_lb_status(text: String) -> void:
	if _go_lb_box == null:
		return
	for c in _go_lb_box.get_children():
		c.queue_free()
	_go_lb_status.text = text
	_go_lb_status.visible = text != ""

func _fill_gameover_lb(parts: Dictionary) -> void:
	if _go_lb_box == null:
		return
	for c in _go_lb_box.get_children():
		c.queue_free()
	var top: Array = parts["top"]
	if top.is_empty():
		_go_lb_status.text = "Henüz sıralamaya giren oyuncu yok."
		_go_lb_status.visible = true
		return
	for row in top:
		_go_lb_box.add_child(_card_from_row(row, true))
	if parts["me"] != null:
		_go_lb_box.add_child(_gap_label())
		_go_lb_box.add_child(_card_from_row(parts["me"], true))
	if leaderboard.pending_count() > 0:
		_go_lb_status.text = "Skorun internet gelince gönderilecek."
		_go_lb_status.visible = true
	else:
		_go_lb_status.visible = false

func _create_leaderboard_card(rank: int, nick: String, sc: int, is_me: bool, compact: bool = false) -> PanelContainer:
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.content_margin_left = 12.0 if compact else 14.0
	sb.content_margin_right = 14.0 if compact else 16.0
	sb.content_margin_top = 4.0 if compact else 9.0
	sb.content_margin_bottom = 4.0 if compact else 9.0
	sb.set_corner_radius_all(10 if compact else 12)

	var rank_color := Color(0.75, 0.80, 0.90, 1.0)
	if rank == 1:
		sb.bg_color = Color(0.98, 0.76, 0.18, 0.16)
		sb.border_color = Color(0.98, 0.78, 0.22, 0.72)
		rank_color = Color(1.0, 0.84, 0.28, 1.0)
	elif rank == 2:
		sb.bg_color = Color(0.78, 0.84, 0.94, 0.12)
		sb.border_color = Color(0.80, 0.86, 0.95, 0.55)
		rank_color = Color(0.88, 0.92, 0.98, 1.0)
	elif rank == 3:
		sb.bg_color = Color(0.86, 0.54, 0.30, 0.14)
		sb.border_color = Color(0.88, 0.56, 0.32, 0.60)
		rank_color = Color(0.94, 0.64, 0.38, 1.0)
	else:
		sb.bg_color = Color(0.14, 0.165, 0.23, 0.75)
		sb.border_color = Color(0.40, 0.50, 0.70, 0.22)

	if is_me:
		sb.border_color = Color(0.98, 0.76, 0.20, 0.92)
		sb.bg_color = sb.bg_color.lerp(Color(0.96, 0.72, 0.18, 0.22), 0.35)

	sb.border_width_left = 2
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 2
	card.add_theme_stylebox_override("panel", sb)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	card.add_child(hbox)

	var fs := 16 if compact else 19
	var lbl_rank := Label.new()
	lbl_rank.custom_minimum_size = Vector2(36 if compact else 40, 0)
	lbl_rank.text = "#%d" % rank
	lbl_rank.add_theme_font_size_override("font_size", fs)
	lbl_rank.add_theme_color_override("font_color", rank_color)
	hbox.add_child(lbl_rank)

	var lbl_nick := Label.new()
	lbl_nick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_nick.text = ("%s (Sen)" % nick) if is_me else nick
	lbl_nick.add_theme_font_size_override("font_size", fs)
	lbl_nick.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84, 1.0) if is_me else Color(0.94, 0.96, 1.0, 1.0))
	hbox.add_child(lbl_nick)

	var lbl_score := Label.new()
	lbl_score.text = str(sc)
	lbl_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_score.add_theme_font_size_override("font_size", fs + 1)
	lbl_score.add_theme_color_override("font_color", rank_color if rank <= 3 else Color(0.96, 0.78, 0.30, 1.0))
	hbox.add_child(lbl_score)

	return card

func _on_leaderboard_error(message: String) -> void:
	_clear_leaderboard_cards()
	lb_list_label.visible = true
	lb_list_label.text = message
	_set_gameover_lb_status("Sıralama şu an alınamadı (internet?).")

func _on_btn_lb_daily_pressed() -> void:
	_request_leaderboard("daily")

func _on_btn_lb_weekly_pressed() -> void:
	_request_leaderboard("weekly")

func _on_btn_lb_monthly_pressed() -> void:
	_request_leaderboard("monthly")

func _on_btn_lb_yearly_pressed() -> void:
	_request_leaderboard("yearly")

func _on_btn_close_stats_pressed() -> void:
	_hide_modal(stats_overlay, _after_child_closed)
	if not title_overlay.visible and not board.is_game_over and not pause_overlay.visible and not limit_overlay.visible:
		board.set_paused(_was_paused_before_modal)

func _on_btn_close_limit_pressed() -> void:
	limit_overlay.visible = false
	title_overlay.visible = true

func _on_btn_settings_pressed() -> void:
	if settings_overlay.visible:
		return
	_was_paused_before_modal = board.is_paused
	if not title_overlay.visible and not board.is_game_over:
		board.set_paused(true)
	_show_modal(settings_overlay)

func _on_btn_close_settings_pressed() -> void:
	var wanted := edit_nickname.text.strip_edges()
	if wanted != "" and wanted != leaderboard.nickname:
		if wanted.length() < 3:
			_set_nick_status(NICK_ERRORS["invalid"], true)
			return
		leaderboard.set_nickname(wanted)
		if leaderboard.has_session():
			_settings_wait_nick = true
			_set_nick_status("Kaydediliyor...", false)
			return
	_finish_close_settings()

func _finish_close_settings() -> void:
	_settings_wait_nick = false
	_set_nick_status("", false)
	edit_nickname.text = leaderboard.nickname
	if leaderboard.nickname != "":
		_mark_name_chosen()
	_hide_modal(settings_overlay, _after_child_closed)
	if not title_overlay.visible and not board.is_game_over and not pause_overlay.visible and not limit_overlay.visible:
		board.set_paused(_was_paused_before_modal)
	_save_settings()

func _on_chk_sound_toggled(toggled_on: bool) -> void:
	sfx.enabled = toggled_on
	_sync_sound_icon()
	_save_settings()

func _on_chk_haptics_toggled(toggled_on: bool) -> void:
	board.haptics_enabled = toggled_on
	_save_settings()

func _on_chk_pad_toggled(toggled_on: bool) -> void:
	touch_bar.visible = toggled_on
	sld_sensitivity.get_parent().visible = not toggled_on
	_save_settings()

func _on_sld_sensitivity_value_changed(value: float) -> void:
	board.touch_sensitivity = value
	lbl_sens_val.text = "%.1fx" % value
	_save_settings()

func _on_hold_box_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		board.hold_piece()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		board.hold_piece()

func _on_btn_left_down() -> void:
	board.set_hold_move(-1)

func _on_btn_left_up() -> void:
	if board.move_dir == -1:
		board.set_hold_move(0)

func _on_btn_right_down() -> void:
	board.set_hold_move(1)

func _on_btn_right_up() -> void:
	if board.move_dir == 1:
		board.set_hold_move(0)

func _on_btn_rot_ccw_pressed() -> void:
	board.rotate_piece(-1)

func _on_btn_rot_cw_pressed() -> void:
	board.rotate_piece(1)

func _on_btn_drop_pressed() -> void:
	board.hard_drop()

# =====================================================================
# Phase 2 — Game-style UI: menu, tiles, visual rules, transitions, juice
# =====================================================================

func _section_header(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", Color(0.70, 0.78, 0.92, 0.85))
	return l

func _tile_style(accent: Color, hi: bool, on: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	if on:
		sb.bg_color = Color(accent.r * 0.28, accent.g * 0.28, accent.b * 0.28, 0.98)
	elif hi:
		sb.bg_color = Color(0.17, 0.20, 0.29, 1.0)
	else:
		sb.bg_color = Color(0.12, 0.145, 0.215, 0.95)
	var a := 0.95 if (on or hi) else 0.35
	sb.border_color = Color(accent.r, accent.g, accent.b, a)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 5
	sb.set_corner_radius_all(20)
	sb.shadow_color = Color(accent.r, accent.g, accent.b, 0.28) if on else Color(0, 0, 0, 0.35)
	sb.shadow_size = 10 if on else 7
	sb.shadow_offset = Vector2(0, 3)
	return sb

## Big square game tile: icon on top, caption below. Children ignore the mouse so the Button receives input.
func _make_tile(icon: Texture2D, caption: String, accent: Color, min_size: Vector2 = Vector2(0, 118)) -> Button:
	var b := Button.new()
	b.custom_minimum_size = min_size
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", _tile_style(accent, false))
	b.add_theme_stylebox_override("hover", _tile_style(accent, true))
	b.add_theme_stylebox_override("pressed", _tile_style(accent, true, true))
	b.add_theme_stylebox_override("hover_pressed", _tile_style(accent, true, true))

	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 8)
	b.add_child(vb)

	var tr := TextureRect.new()
	tr.texture = icon
	tr.custom_minimum_size = Vector2(42, 42)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.modulate = accent.lightened(0.2)
	vb.add_child(tr)

	var lb := Label.new()
	lb.text = caption
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.add_theme_font_size_override("font_size", 18)
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(lb)

	b.set_meta("icon_rect", tr)
	b.set_meta("caption", lb)
	b.set_meta("accent", accent)
	return b

# ---------------- Settings: toggle tiles ----------------

func _make_toggle_tile(icon: Texture2D, caption: String, accent: Color, on_toggle: Callable) -> Button:
	var b := _make_tile(icon, caption, accent, Vector2(0, 100))
	b.toggle_mode = true
	(b.get_meta("caption") as Label).add_theme_font_size_override("font_size", 15)
	b.toggled.connect(func(on: bool):
		_style_toggle_tile(b, on)
		on_toggle.call(on)
	)
	return b

func _style_toggle_tile(b: Button, on: bool) -> void:
	if b == null:
		return
	var accent: Color = b.get_meta("accent")
	var tr := b.get_meta("icon_rect") as TextureRect
	var lb := b.get_meta("caption") as Label
	tr.modulate = accent.lightened(0.25) if on else Color(0.55, 0.60, 0.70, 0.55)
	lb.add_theme_color_override("font_color", Color(1, 0.97, 0.88, 1) if on else Color(0.62, 0.68, 0.78, 0.8))

func _build_settings_tiles() -> void:
	var vb := chk_sound.get_parent() as VBoxContainer
	var header := _section_header("SES VE KONTROL")
	vb.add_child(header)
	vb.move_child(header, chk_sound.get_index())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)
	vb.move_child(row, chk_sound.get_index())
	chk_sound.visible = false
	chk_haptics.visible = false
	chk_pad.visible = false

	_tile_sound = _make_toggle_tile(ICON_SOUND_ON, "Efektler", AMBER, func(on: bool):
		chk_sound.button_pressed = on
	)
	_tile_music = _make_toggle_tile(ICON_MUSIC, "M\u00fczik", VIOLET, func(on: bool):
		sfx.set_music_enabled(on)
		_save_settings()
	)
	_tile_haptics = _make_toggle_tile(ICON_VIBRATE, "Titre\u015fim", TEAL, func(on: bool):
		chk_haptics.button_pressed = on
	)
	_tile_pad = _make_toggle_tile(ICON_GAMEPAD, "Tu\u015flar", CORAL, func(on: bool):
		chk_pad.button_pressed = on
	)
	for t in [_tile_sound, _tile_music, _tile_haptics, _tile_pad]:
		row.add_child(t)

func _sync_setting_tiles() -> void:
	var pairs := [
		[_tile_sound, sfx.enabled],
		[_tile_music, sfx.music_enabled],
		[_tile_haptics, board.haptics_enabled],
		[_tile_pad, touch_bar.visible],
	]
	for p in pairs:
		var b: Button = p[0]
		if b:
			b.set_pressed_no_signal(p[1])
			_style_toggle_tile(b, p[1])

# ---------------- Game menu (replaces the old toolbar) ----------------

func _modal_panel_style() -> StyleBox:
	return (settings_overlay.get_node("Center/Card") as Control).get_theme_stylebox("panel")

func _build_menu_overlay() -> void:
	menu_overlay = ColorRect.new()
	menu_overlay.name = "MenuOverlay"
	menu_overlay.color = Color(0.03, 0.04, 0.07, 0.80)
	menu_overlay.visible = false
	add_child(menu_overlay)
	menu_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.name = "Center"
	menu_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var card := PanelContainer.new()
	card.name = "Card"
	card.custom_minimum_size = Vector2(500, 0)
	card.add_theme_stylebox_override("panel", _modal_panel_style())
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	card.add_child(vb)

	var title := Label.new()
	title.text = "MEN\u00dc"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", AMBER)
	vb.add_child(title)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	vb.add_child(grid)

	var t_stats := _make_tile(ICON_STATS, "S\u0131ralama", AMBER)
	t_stats.pressed.connect(func(): _menu_open("stats"))
	var t_set := _make_tile(ICON_SETTINGS, "Ayarlar", TEAL)
	t_set.pressed.connect(func(): _menu_open("settings"))
	var t_help := _make_tile(ICON_HELP, "Nas\u0131l Oynan\u0131r", VIOLET)
	t_help.pressed.connect(func(): _menu_open("help"))
	btn_sound = _make_tile(ICON_SOUND_ON, "Ses A\u00e7\u0131k", CORAL)
	btn_sound.pressed.connect(_on_btn_sound_pressed)
	for t in [t_stats, t_set, t_help, btn_sound]:
		grid.add_child(t)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	vb.add_child(row)

	var home := Button.new()
	home.text = "  ANA MEN\u00dc"
	home.icon = ICON_HOME
	home.expand_icon = false
	home.custom_minimum_size = Vector2(0, 56)
	home.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	home.add_theme_font_size_override("font_size", 18)
	home.pressed.connect(_go_to_title)
	row.add_child(home)

	var resume := Button.new()
	resume.text = "DEVAM"
	resume.custom_minimum_size = Vector2(0, 56)
	resume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resume.add_theme_font_size_override("font_size", 20)
	_apply_accent_styles(resume)
	resume.pressed.connect(_close_menu)
	row.add_child(resume)

func _apply_accent_styles(b: Button) -> void:
	for s in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(s, btn_play.get_theme_stylebox(s))
	b.add_theme_color_override("font_color", Color(0.1, 0.08, 0.04, 1))
	b.add_theme_color_override("font_hover_color", Color(0.08, 0.06, 0.02, 1))
	b.add_theme_color_override("font_pressed_color", Color(0.1, 0.08, 0.04, 1))

func _on_btn_menu_pressed() -> void:
	if menu_overlay.visible or title_overlay.visible or limit_overlay.visible:
		return
	_menu_was_paused = board.is_paused
	if not board.is_game_over:
		board.set_paused(true)
	_show_modal(menu_overlay)

func _close_menu() -> void:
	_hide_modal(menu_overlay)
	if not title_overlay.visible and not board.is_game_over and not pause_overlay.visible and not game_over_overlay.visible:
		board.set_paused(_menu_was_paused)

func _menu_open(which: String) -> void:
	_return_to_menu = true
	_hide_modal(menu_overlay, func():
		match which:
			"stats":
				_on_btn_stats_pressed()
			"settings":
				_on_btn_settings_pressed()
			"help":
				_on_btn_help_pressed()
	)

func _after_child_closed() -> void:
	if _return_to_menu:
		_return_to_menu = false
		_show_modal(menu_overlay)

func _go_to_title() -> void:
	_return_to_menu = false
	board.set_paused(true)
	for o in [menu_overlay, pause_overlay, game_over_overlay, settings_overlay, stats_overlay, help_overlay]:
		(o as Control).visible = false
	stats_mgr.save_data()
	title_best_label.text = "EN \u0130Y\u0130 SKOR: %d" % stats_mgr.all_time_best
	_show_modal(title_overlay)

func _start_game() -> void:
	for o in [title_overlay, menu_overlay, pause_overlay, settings_overlay, stats_overlay, help_overlay, limit_overlay, game_over_overlay]:
		(o as Control).visible = false
	_return_to_menu = false
	_best_at_start = stats_mgr.all_time_best
	_last_displayed_score = 0
	_game_play_seconds = 0.0
	board.start_new_game(selected_start_level)
	play_area.pivot_offset = play_area.size * 0.5
	play_area.modulate.a = 0.0
	play_area.scale = Vector2(0.96, 0.96)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(play_area, "modulate:a", 1.0, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(play_area, "scale", Vector2.ONE, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# ---------------- Title screen & pause extras ----------------

func _round_icon_style(hi: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.17, 0.20, 0.29, 1) if hi else Color(0.13, 0.155, 0.225, 1)
	sb.border_color = Color(AMBER.r, AMBER.g, AMBER.b, 0.85) if hi else Color(0.40, 0.52, 0.74, 0.5)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 4
	sb.set_corner_radius_all(32)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	return sb

func _make_round_action(icon: Texture2D, caption: String, cb: Callable) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	var b := Button.new()
	b.icon = icon
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(64, 64)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", _round_icon_style(false))
	b.add_theme_stylebox_override("hover", _round_icon_style(true))
	b.add_theme_stylebox_override("pressed", _round_icon_style(true))
	b.pressed.connect(cb)
	vb.add_child(b)
	var lb := Label.new()
	lb.text = caption
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.add_theme_font_size_override("font_size", 14)
	lb.add_theme_color_override("font_color", Color(0.78, 0.84, 0.94, 0.9))
	vb.add_child(lb)
	return vb

func _build_title_actions() -> void:
	var row := title_overlay.get_node_or_null("Center/Card/VBox/TitleActionsRow") as HBoxContainer
	if row == null:
		return
	for c in row.get_children():
		(c as Control).visible = false
	row.add_theme_constant_override("separation", 28)
	row.add_child(_make_round_action(ICON_STATS, "S\u0131ralama", _on_btn_stats_pressed))
	row.add_child(_make_round_action(ICON_SETTINGS, "Ayarlar", _on_btn_settings_pressed))
	row.add_child(_make_round_action(ICON_HELP, "Kurallar", _on_btn_help_pressed))
	var hint := title_overlay.get_node_or_null("Center/Card/VBox/HintLabel") as Label
	if hint:
		hint.visible = false

func _build_pause_extras() -> void:
	var vb := pause_overlay.get_node_or_null("Center/Card/VBox") as VBoxContainer
	if vb == null:
		return
	var resume := vb.get_node_or_null("BtnResume") as Button
	if resume:
		_apply_accent_styles(resume)
		resume.custom_minimum_size = Vector2(260, 60)
		resume.add_theme_font_size_override("font_size", 22)
	var restart := vb.get_node_or_null("BtnRestartPause") as Button
	if restart:
		restart.custom_minimum_size = Vector2(260, 52)
	var home := Button.new()
	home.text = "  ANA MEN\u00dc"
	home.icon = ICON_HOME
	home.custom_minimum_size = Vector2(260, 52)
	home.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	home.add_theme_font_size_override("font_size", 17)
	home.pressed.connect(_go_to_title)
	vb.add_child(home)
	_build_game_over_extras()

func _build_game_over_extras() -> void:
	var gvb := game_over_overlay.get_node_or_null("Center/Card/VBox") as VBoxContainer
	if gvb == null:
		return
	_record_label = Label.new()
	_record_label.text = "\u2605  YEN\u0130 REKOR  \u2605"
	_record_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_record_label.add_theme_font_size_override("font_size", 24)
	_record_label.add_theme_color_override("font_color", AMBER)
	_record_label.visible = false
	gvb.add_child(_record_label)
	gvb.move_child(_record_label, final_stats_label.get_index())
	final_stats_label.add_theme_font_size_override("font_size", 21)
	# Today's top 10, refreshed after every game
	var lb_head := _section_header("BUG\u00dcN\u00dcN \u0130LK 10'U")
	lb_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gvb.add_child(lb_head)
	_go_lb_box = VBoxContainer.new()
	_go_lb_box.custom_minimum_size = Vector2(380, 0)
	_go_lb_box.add_theme_constant_override("separation", 4)
	gvb.add_child(_go_lb_box)
	_go_lb_status = Label.new()
	_go_lb_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_go_lb_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_go_lb_status.custom_minimum_size = Vector2(380, 0)
	_go_lb_status.add_theme_font_size_override("font_size", 15)
	_go_lb_status.add_theme_color_override("font_color", Color(0.78, 0.84, 0.94, 0.9))
	gvb.add_child(_go_lb_status)
	var restart_btn := gvb.get_node_or_null("BtnRestartOver")
	if restart_btn:
		gvb.move_child(restart_btn, gvb.get_child_count() - 1)
	var home := Button.new()
	home.text = "  ANA MEN\u00dc"
	home.icon = ICON_HOME
	home.custom_minimum_size = Vector2(230, 50)
	home.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	home.add_theme_font_size_override("font_size", 17)
	home.pressed.connect(_go_to_title)
	gvb.add_child(home)

# ---------------- Visual rules (3 pages) ----------------

func _build_help_pages() -> void:
	var vb := help_overlay.get_node_or_null("Center/Card/VBox") as VBoxContainer
	if vb == null:
		return
	var scroll := vb.get_node_or_null("HelpScroll") as Control
	if scroll:
		scroll.visible = false
	var title := vb.get_node_or_null("Title") as Label
	if title:
		title.text = "NASIL OYNANIR"
		title.add_theme_font_size_override("font_size", 30)
	var close_btn := vb.get_node("BtnCloseHelp") as Control

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	vb.add_child(tabs)
	vb.move_child(tabs, close_btn.get_index())

	var host := VBoxContainer.new()
	host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(host)
	vb.move_child(host, close_btn.get_index())

	var pages: Array[Control] = [_help_page_controls(), _help_page_scoring(), _help_page_why()]
	var names := ["Oynan\u0131\u015f", "Puanlama", "Neden 30 dk?"]
	var group := ButtonGroup.new()
	for i in range(pages.size()):
		host.add_child(pages[i])
		pages[i].visible = (i == 0)
		var tb := Button.new()
		tb.text = names[i]
		tb.toggle_mode = true
		tb.button_group = group
		tb.button_pressed = (i == 0)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 46)
		tb.focus_mode = Control.FOCUS_NONE
		tb.add_theme_font_size_override("font_size", 16)
		tb.add_theme_stylebox_override("pressed", _tile_style(AMBER, true, true))
		tb.add_theme_stylebox_override("hover_pressed", _tile_style(AMBER, true, true))
		var idx := i
		tb.pressed.connect(func():
			for j in range(pages.size()):
				pages[j].visible = (j == idx)
		)
		tabs.add_child(tb)

func _help_row(icon: Texture2D, piece_key: String, head: String, desc: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(60, 60)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.17, 0.25, 1)
	sb.border_color = Color(0.40, 0.52, 0.74, 0.45)
	sb.set_border_width_all(1)
	sb.border_width_bottom = 3
	sb.set_corner_radius_all(16)
	badge.add_theme_stylebox_override("panel", sb)
	row.add_child(badge)
	if icon:
		var tr := TextureRect.new()
		tr.texture = icon
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(34, 34)
		tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tr.modulate = AMBER.lightened(0.15)
		badge.add_child(tr)
	else:
		var pv := Control.new()
		badge.add_child(pv)
		pv.draw.connect(func():
			var cs := 14.0
			var o := (pv.size - Vector2(cs * 2, cs * 2)) * 0.5
			var col := TetrominoData.get_color(piece_key)
			for p in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
				TetrisBoard.draw_arcade_block(pv, Rect2(o + p * cs, Vector2(cs, cs)), col, 1.0)
		)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_theme_constant_override("separation", 2)
	row.add_child(tv)
	var h := Label.new()
	h.text = head
	h.add_theme_font_size_override("font_size", 19)
	tv.add_child(h)
	var d := Label.new()
	d.text = desc
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_theme_font_size_override("font_size", 15)
	d.add_theme_color_override("font_color", Color(0.72, 0.78, 0.90, 0.95))
	tv.add_child(d)
	return row

func _help_page_controls() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	page.add_child(_help_row(ICON_LEFT, "", "Sa\u011fa / sola s\u00fcr\u00fckle", "Par\u00e7ay\u0131 yatayda hareket ettirir."))
	page.add_child(_help_row(ICON_ROT, "", "Ekrana dokun", "Par\u00e7ay\u0131 d\u00f6nd\u00fcr\u00fcr."))
	page.add_child(_help_row(ICON_DROP, "", "A\u015fa\u011f\u0131 f\u0131rlat", "Par\u00e7ay\u0131 an\u0131nda yere indirir."))
	page.add_child(_help_row(null, "O", "SAKLA kutusuna dokun", "Par\u00e7ay\u0131 sonraya saklar; her turda bir kez."))
	page.add_child(_help_row(ICON_GAMEPAD, "", "Alt tu\u015flar", "\u0130stersen Ayarlar'dan a\u00e7\u0131p kapatabilirsin."))
	return page

func _score_row(lines_n: int, name: String, points: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var strip := Control.new()
	strip.custom_minimum_size = Vector2(84, 50)
	row.add_child(strip)
	var keys := ["I", "T", "Z", "O"]
	strip.draw.connect(func():
		var cs := 11.0
		var total_h := cs * lines_n
		var oy := (strip.size.y - total_h) * 0.5
		for r in range(lines_n):
			var col := TetrominoData.get_color(keys[r % keys.size()])
			for c in range(6):
				TetrisBoard.draw_arcade_block(strip, Rect2(6 + c * cs, oy + r * cs, cs, cs), col, 1.0)
	)
	var n := Label.new()
	n.text = name
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.add_theme_font_size_override("font_size", 19)
	row.add_child(n)
	var p := Label.new()
	p.text = points
	p.add_theme_font_size_override("font_size", 19)
	p.add_theme_color_override("font_color", AMBER)
	row.add_child(p)
	return row

func _pill_line(text: String) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.17, 0.25, 0.85)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	pc.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", Color(0.86, 0.90, 0.98, 1))
	pc.add_child(l)
	return pc

func _help_page_scoring() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	page.add_child(_score_row(1, "Tek sat\u0131r", "100 \u00d7 Sv"))
	page.add_child(_score_row(2, "\u00c7ift sat\u0131r", "300 \u00d7 Sv"))
	page.add_child(_score_row(3, "\u00dc\u00e7 sat\u0131r", "500 \u00d7 Sv"))
	page.add_child(_score_row(4, "QUAD!", "800 \u00d7 Sv"))
	page.add_child(_pill_line("Arka arkaya QUAD  \u2192  \u00d71,5 bonus"))
	page.add_child(_pill_line("Kombo  \u2192  +50 \u00d7 kombo \u00d7 Sv"))
	page.add_child(_pill_line("H\u0131zl\u0131 indirme  \u2192  +1 / sert indirme +2"))
	return page

func _help_page_why() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	var ring := DailyRing.new()
	ring.custom_minimum_size = Vector2(130, 130)
	ring.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	page.add_child(ring)
	ring.set_progress(1.0, 30)
	var texts := [
		"StillDrop ekran ba\u011f\u0131ml\u0131l\u0131\u011f\u0131 i\u00e7in de\u011fil, sakin bir mola i\u00e7in tasarland\u0131.",
		"G\u00fcnl\u00fck 30 dakika doldu\u011funda oyun yar\u0131da kesilmez; elini bitirirsin ve yar\u0131n devam edersin.",
		"S\u0131ralamada her oyunun skoru say\u0131l\u0131r; listede o d\u00f6nemdeki en iyi skorun g\u00f6r\u00fcn\u00fcr.",
	]
	for t in texts:
		var l := Label.new()
		l.text = t
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 17)
		l.add_theme_color_override("font_color", Color(0.86, 0.90, 0.98, 1))
		page.add_child(l)
	return page

# ---------------- Game over count-up ----------------

func _final_stats_text(score: int, best: int, lvl: int, lines_n: int, _is_record: bool) -> String:
	return "SKOR  %d\nEN \u0130Y\u0130  %d\nSEV\u0130YE %d  \u00b7  %d SATIR" % [score, best, lvl, lines_n]

func _animate_final_stats(score: int, best: int, lvl: int, lines_n: int, is_record: bool) -> void:
	if _final_tween and _final_tween.is_valid():
		_final_tween.kill()
	if _record_label:
		_record_label.visible = is_record
		if is_record:
			_record_label.pivot_offset = _record_label.size * 0.5
			_record_label.scale = Vector2(0.6, 0.6)
			create_tween().tween_property(_record_label, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT).set_delay(0.25)
	final_stats_label.text = _final_stats_text(0, best, lvl, lines_n, is_record)
	var dur := clampf(float(score) / 2500.0, 0.5, 1.6)
	_final_tween = create_tween()
	_final_tween.tween_interval(0.2)
	_final_tween.tween_method(func(v: float):
		final_stats_label.text = _final_stats_text(int(v), best, lvl, lines_n, is_record)
	, 0.0, float(score), dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

# ---------------- Button press feedback ----------------

func _wire_button_juice(root: Node) -> void:
	for child in root.get_children():
		if child is Button and child != btn_play and not child.has_meta("juiced"):
			var b := child as Button
			b.set_meta("juiced", true)
			b.button_down.connect(_on_juice_down.bind(b))
			b.button_up.connect(_on_juice_up.bind(b))
			if not touch_bar.is_ancestor_of(b):
				b.pressed.connect(func(): sfx.play("ui_tap"))
		_wire_button_juice(child)

func _on_juice_down(b: Button) -> void:
	if b.has_meta("jtw"):
		var t = b.get_meta("jtw")
		if t is Tween and (t as Tween).is_valid():
			(t as Tween).kill()
	b.pivot_offset = b.size * 0.5
	var tw := create_tween()
	tw.tween_property(b, "scale", Vector2(0.94, 0.94), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	b.set_meta("jtw", tw)

func _on_juice_up(b: Button) -> void:
	if b.has_meta("jtw"):
		var t = b.get_meta("jtw")
		if t is Tween and (t as Tween).is_valid():
			(t as Tween).kill()
	var tw := create_tween()
	tw.tween_property(b, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	b.set_meta("jtw", tw)

# =====================================================================
# Online identity UI: nickname status, first-launch name picker
# =====================================================================

const NICK_ERRORS: Dictionary = {
	"taken": "Bu isim al\u0131nm\u0131\u015f, ba\u015fka bir isim dene.",
	"invalid": "3\u201318 karakter; harf, rakam, bo\u015fluk ve _ . - kullan\u0131labilir.",
	"network": "\u0130nternet yok; ismin ba\u011flant\u0131 gelince kaydedilecek.",
	"not_authenticated": "Oturum a\u00e7\u0131lamad\u0131, l\u00fctfen tekrar dene.",
}
var _settings_wait_nick: bool = false
var _nick_status: Label
var _picker_overlay: ColorRect
var _picker_edit: LineEdit
var _picker_status: Label
var _picker_waiting: bool = false

func _status_label() -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 15)
	l.visible = false
	return l

func _build_nick_status() -> void:
	var box := edit_nickname.get_parent()
	_nick_status = _status_label()
	box.add_child(_nick_status)
	edit_nickname.text_changed.connect(func(_t): _set_nick_status("", false))

func _set_nick_status(text: String, is_error: bool) -> void:
	if _nick_status == null:
		return
	_nick_status.text = text
	_nick_status.visible = text != ""
	_nick_status.add_theme_color_override("font_color", CORAL if is_error else Color(0.78, 0.84, 0.94, 0.9))

func _on_nickname_result(ok: bool, err: String, nick: String) -> void:
	if _picker_waiting:
		_picker_waiting = false
		if ok or err == "network":
			_mark_name_chosen()
			_hide_modal(_picker_overlay)
		else:
			_picker_status.text = NICK_ERRORS.get(err, "Bir sorun olu\u015ftu, tekrar dene.")
			_picker_status.visible = true
		return
	if _settings_wait_nick:
		if ok or err == "network":
			_finish_close_settings()
		else:
			_settings_wait_nick = false
			_set_nick_status(NICK_ERRORS.get(err, "Bir sorun olu\u015ftu, tekrar dene."), true)
		return
	if not settings_overlay.visible:
		edit_nickname.text = nick

# ---------------- first-launch name picker ----------------

func _name_chosen() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return false
	return bool(cfg.get_value("profile", "name_chosen", false))

func _mark_name_chosen() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("profile", "name_chosen", true)
	cfg.save(SETTINGS_PATH)

func _build_name_picker() -> void:
	_picker_overlay = ColorRect.new()
	_picker_overlay.name = "NamePickerOverlay"
	_picker_overlay.color = Color(0.03, 0.04, 0.07, 0.86)
	_picker_overlay.visible = false
	add_child(_picker_overlay)
	_picker_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.name = "Center"
	_picker_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var card := PanelContainer.new()
	card.name = "Card"
	card.custom_minimum_size = Vector2(500, 0)
	card.add_theme_stylebox_override("panel", _modal_panel_style())
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	card.add_child(vb)

	var title := Label.new()
	title.text = "HO\u015e GELD\u0130N!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", AMBER)
	vb.add_child(title)

	var sub := Label.new()
	sub.text = "S\u0131ralamada g\u00f6r\u00fcnecek ad\u0131n\u0131 se\u00e7.\nSonra Ayarlar'dan de\u011fi\u015ftirebilirsin."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 17)
	sub.add_theme_color_override("font_color", Color(0.80, 0.86, 0.96, 0.95))
	vb.add_child(sub)

	_picker_edit = LineEdit.new()
	_picker_edit.max_length = 18
	_picker_edit.custom_minimum_size = Vector2(0, 56)
	_picker_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_picker_edit.add_theme_font_size_override("font_size", 22)
	_picker_edit.add_theme_stylebox_override("normal", edit_nickname.get_theme_stylebox("normal"))
	_picker_edit.add_theme_stylebox_override("focus", edit_nickname.get_theme_stylebox("focus"))
	_picker_edit.text_changed.connect(func(_t): _picker_status.visible = false)
	_picker_edit.text_submitted.connect(func(_t): _on_picker_confirm())
	vb.add_child(_picker_edit)

	_picker_status = _status_label()
	_picker_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_picker_status.add_theme_color_override("font_color", CORAL)
	vb.add_child(_picker_status)

	var go := Button.new()
	go.text = "BA\u015eLA"
	go.custom_minimum_size = Vector2(260, 60)
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.add_theme_font_size_override("font_size", 22)
	_apply_accent_styles(go)
	go.pressed.connect(_on_picker_confirm)
	vb.add_child(go)

func _maybe_show_name_picker() -> void:
	if _name_chosen() or leaderboard.nickname_confirmed:
		return
	var suggestion := leaderboard.nickname
	if suggestion != "" and not suggestion.begins_with("Oyuncu") and not suggestion.begins_with("Lentis_"):
		_mark_name_chosen()
		return
	if suggestion == "":
		suggestion = "Oyuncu%04d" % randi_range(1000, 9999)
	_picker_edit.text = suggestion
	_show_modal(_picker_overlay)

func _on_picker_confirm() -> void:
	if _picker_waiting:
		return
	var wanted := _picker_edit.text.strip_edges()
	if wanted.length() < 3:
		_picker_status.text = NICK_ERRORS["invalid"]
		_picker_status.visible = true
		return
	if wanted == leaderboard.nickname and leaderboard.nickname_confirmed:
		_mark_name_chosen()
		_hide_modal(_picker_overlay)
		return
	_picker_waiting = true
	_picker_status.text = "Kaydediliyor..."
	_picker_status.visible = true
	leaderboard.set_nickname(wanted)
	if not leaderboard.has_session():
		# Offline / auth not ready yet: the name is queued and sent when a session exists.
		_picker_waiting = false
		_mark_name_chosen()
		_hide_modal(_picker_overlay)
