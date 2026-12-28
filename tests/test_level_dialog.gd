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
func fit_restricted(game):
	var size=root.get_visible_rect().size
	game.layout_ui(size,Rect2(0,size.y*0.2,size.x,size.y*0.6))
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
	game.wave=12
	game.killed=125
	game.end_game(true)
	fit_restricted(game)
	for frame in range(6): await process_frame
	var panel=game.overlay.get_child(0)
	var primary=game.overlay.find_child("DialogPrimary",true,false)
	assert(panel.get_global_rect().encloses(primary.get_global_rect()))
	assert(primary.text=="Nächstes Level")
	print("RESULT bounded panel=",panel.get_global_rect()," minimum=",panel.get_combined_minimum_size()," next=",primary.get_global_rect())
	if "--capture-dialog" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
		var snapshot=root.get_texture().get_image()
		snapshot.save_png("../tools/v062_result_%dx%d.png" % [snapshot.get_width(),snapshot.get_height()])
	var research_button=game.overlay.find_children("*","Button",true,false).filter(func(b): return b.text=="Entwicklungen")[0]
	await click_control(research_button)
	assert(game.menu_kind=="tree")
	var return_button=game.overlay.find_children("*","Button",true,false).filter(func(b): return b.text=="Zurück zum Spiel")[0]
	await click_control(return_button)
	assert(game.menu_kind=="end")
	primary=game.overlay.find_child("DialogPrimary",true,false)
	assert(game.overlay.get_child(0).get_global_rect().encloses(primary.get_global_rect()))
	await click_control(primary)
	game=current_scene
	assert(game.current_level==2 and game.wave==0 and not game.finished,"actual next-level click reloads level 2")
	assert(game.claimed.has(1) and game.diamonds==2,"earned diamonds and completion survive transition")
	print("PASS: victory -> research -> result -> actual next button -> scene reload -> level 2, reward and progress preserved")
	game.set_process(false)
	game.music_enabled=false
	game.sync_music()
	game.sound_on=false
	game.wave=5
	game.lives=0
	game.end_game(false)
	fit_restricted(game)
	for frame in range(5): await process_frame
	primary=game.overlay.find_child("DialogPrimary",true,false)
	assert(primary.text=="Level erneut spielen")
	await click_control(primary)
	game=current_scene
	assert(game.current_level==2 and game.wave==0 and game.lives==15)
	assert(game.diamonds==2 and game.claimed.size()==1,"retry does not duplicate rewards")
	print("PASS: defeat button -> same level restart, no duplicate reward")
	game.set_process(false)
	game.music_enabled=false
	game.sync_music()
	game.sound_on=false
	game.update_sound_pause()
	await create_timer(.15).timeout
	quit()
