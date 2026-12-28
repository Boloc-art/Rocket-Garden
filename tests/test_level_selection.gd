extends SceneTree
func _initialize(): call_deferred("verify")
func click_control(control):
	var point=control.get_global_rect().get_center()
	for down in [true,false]:
		var event=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=point
		event.pressed=down
		root.push_input(event,true)
		await process_frame
	for frame in range(5): await process_frame
func snapshot(name):
	if "--capture-selection" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
		var picture=root.get_texture().get_image()
		picture.save_png("../tools/v063_%s_%dx%d.png" % [name,picture.get_width(),picture.get_height()])
func verify():
	DirAccess.remove_absolute("user://rocket_garden_dialog_test.json")
	var game=load("res://Main.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	await process_frame
	game.set_process(false)
	game.music_enabled=false
	game.sync_music()
	game.sound_on=false
	game.show_levels()
	for frame in range(6): await process_frame
	var panel=game.overlay.get_child(0)
	assert(panel.scale==Vector2.ONE)
	assert(game.overlay.find_child("Mission1",true,false).disabled==false)
	assert(game.overlay.find_child("Mission2",true,false).disabled==true)
	print("PASS initial selection size=",panel.get_global_rect()," scale=",panel.scale," card font=",game.overlay.find_child("Mission1",true,false).get_theme_font_size("font_size"))
	snapshot("levelauswahl")
	var visited=[]
	for page in range(9):
		assert(game.levels_page==page)
		var grid=game.overlay.find_child("LevelGrid",true,false)
		for card in grid.get_children(): visited.append(int(str(card.name).trim_prefix("Mission")))
		if page<8: await click_control(game.overlay.find_child("NextPage",true,false))
	assert(visited==range(1,51),"page clicks expose all 50 missions exactly once")
	await click_control(game.overlay.find_child("PreviousPage",true,false))
	assert(game.levels_page==7)
	await click_control(game.overlay.find_child("BackToGame",true,false))
	assert(not game.overlay.visible and not game.paused)
	game.claimed=range(1,50)
	game.save_game()
	game.show_levels()
	for frame in range(6): await process_frame
	assert(game.levels_page==8)
	snapshot("finale")
	await click_control(game.overlay.find_child("Mission50",true,false))
	game=current_scene
	assert(game.current_level==50 and game.wave==0 and not game.finished)
	assert(game.claimed.size()==49)
	print("PASS actual page/back clicks, all 50 mission cards, locked levels and choosing unlocked level 50 with progress preserved")
	game.set_process(false)
	game.music_enabled=false
	game.sync_music()
	game.sound_on=false
	game.update_sound_pause()
	await create_timer(.15).timeout
	quit()
