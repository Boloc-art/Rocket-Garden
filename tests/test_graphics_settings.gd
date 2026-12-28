extends SceneTree
func _initialize(): call_deferred("verify")
func click(control):
	var point=control.get_global_rect().get_center()
	for down in [true,false]:
		var event=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.position=point;event.pressed=down
		root.push_input(event,true);await process_frame
	for f in range(5): await process_frame
func verify():
	DirAccess.remove_absolute("user://rocket_garden_dialog_test.json")
	var game=load("res://Main.tscn").instantiate();root.add_child(game);current_scene=game
	await process_frame
	game.set_process(false);game.music_enabled=false;game.sync_music();game.sound_on=false
	game.toggle_pause()
	for f in range(5): await process_frame
	var graphics=game.overlay.find_children("*","Button",true,false).filter(func(b): return b.text.begins_with("Grafik:"))[0]
	assert(game.overlay.get_child(0).get_global_rect().encloses(graphics.get_global_rect()))
	await click(graphics)
	assert(game.visual_quality==0 and game.paused)
	assert(not game.scene_sun.shadow_enabled and game.get_viewport().msaa_3d==Viewport.MSAA_DISABLED)
	await click(game.overlay.find_child("DialogPrimary",true,false))
	assert(not game.paused and not game.overlay.visible)
	reload_current_scene()
	for f in range(6): await process_frame
	game=current_scene;game.set_process(false)
	assert(game.visual_quality==0 and not game.scene_sun.shadow_enabled)
	assert(game.current_level==1 and game.gold==240)
	game.music_enabled=false;game.sync_music();game.sound_on=false;game.update_sound_pause()
	await create_timer(.15).timeout
	print("PASS graphics setting: actual pause button click changes quality without losing the run; preference survives scene reload")
	quit()
