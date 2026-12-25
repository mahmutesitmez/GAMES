extends SceneTree

# Run from C:\Work\Codes\GAMES:
#   1) Copy-Item docs\tools\ui_smoke_test.gd GlassTetris\
#   2) godot --path GlassTetris --resolution 720x1280 -s res://ui_smoke_test.gd
#   3) Remove-Item GlassTetris\ui_smoke_test.gd*   (keep it out of the export)
# Screenshots are written to docs/screenshots/.
var OUT: String = ProjectSettings.globalize_path("res://").path_join("../docs/screenshots/").simplify_path() + "/"
var main: Node

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()

func _frames(n: int) -> void:
	for i in range(n):
		await process_frame

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img:
		img.save_png(OUT + name + ".png")
	print("SHOT ", name)

func _run() -> void:
	await _frames(40)
	await _shot("00_name_picker")
	if main.has_method("_on_picker_confirm") and main._picker_overlay.visible:
		main._on_picker_confirm()
		await _frames(30)
		print("picker closed=", not main._picker_overlay.visible, " nickname=", main.leaderboard.nickname)
	await _shot("01_title")
	main._on_btn_play_pressed()
	await _frames(50)
	for i in range(5):
		main.board.hard_drop()
		await _frames(6)
	await _frames(20)
	await _shot("02_game")
	main._on_btn_menu_pressed()
	await _frames(30)
	print("menu visible=", main.menu_overlay.visible, " paused=", main.board.is_paused)
	await _shot("03_menu")
	main._menu_open("settings")
	await _frames(40)
	print("settings visible=", main.settings_overlay.visible)
	await _shot("04_settings")
	main._on_btn_close_settings_pressed()
	await _frames(40)
	print("back to menu=", main.menu_overlay.visible)
	main._menu_open("help")
	await _frames(40)
	await _shot("05_help")
	main._on_btn_close_help_pressed()
	await _frames(40)
	main._close_menu()
	await _frames(30)
	print("after close: menu=", main.menu_overlay.visible, " paused=", main.board.is_paused)
	for i in range(45):
		if main.board.is_game_over:
			break
		main.board.hard_drop()
		await _frames(3)
	await _frames(120)
	print("game_over=", main.board.is_game_over, " overlay=", main.game_over_overlay.visible)
	print("pending_games=", main.leaderboard.pending_count())
	await _shot("06_gameover")
	main._go_to_title()
	await _frames(40)
	print("title again=", main.title_overlay.visible)
	print("SMOKE_OK")
	quit()
