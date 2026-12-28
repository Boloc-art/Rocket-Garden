extends SceneTree
func _initialize(): call_deferred("capture")
func capture():
	var game=load("res://Main.tscn").instantiate();root.add_child(game)
	await process_frame
	game.set_process(false);game.music_enabled=false;game.sync_music();game.sound_on=false
	game.world.visible=false;game.ui.visible=false
	root.transparent_bg=true
	game.scene_environment.environment.background_mode=Environment.BG_COLOR
	game.scene_environment.environment.background_color=Color(0,0,0,0)
	game.scene_environment.environment.fog_enabled=false
	game.camera.position=Vector3(5,4.4,9)
	game.camera.look_at(Vector3(0,1.8,0));game.camera.size=4.4;game.camera.h_offset=0;game.camera.v_offset=0
	for kind in range(7):
		var model=game.visuals.rocket(kind,game.actors)
		for i in range(5): await process_frame
		root.get_texture().get_image().save_png("res://visuals/icons/tower_%d.png" % kind)
		game.actors.remove_child(model);model.free()
		print("Rendered launcher icon ",kind)
	game.update_sound_pause();await create_timer(.15).timeout;quit()
