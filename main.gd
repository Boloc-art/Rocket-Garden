extends Node3D
const RealisticVisuals=preload("res://visuals/realism.gd")
var visuals
var visual_quality=1
var camera_zoom=1.0
var camera_pan=Vector2.ZERO
var map_touches={}
var pinching=false
var pinch_distance=0.0
var pinch_zoom=1.0
## Entire game is procedural: no services, permissions, downloads or accounts.

var save_path = "user://rocket_garden_save.json"
const VERSION = "0.7.1"
const BOSS_TYPES = ["colossus","broodmother","phantom_king","heal_shaman"]
const BOSS_NAMES = {"colossus":"Panzerkoloss","colossus_core":"Kolosskern","broodmother":"Brutmutter","phantom_king":"Phantomkönig","heal_shaman":"Heilschamane"}
const ENEMY_WAVES = {"swift":1,"tank":3,"runner":6,"phantom":9,"shell":10,"regen":11}
var music_enabled = true
var music_player: AudioStreamPlayer
var music_fade: Tween
var side_panel: PanelContainer
var hud_strip: PanelContainer
var bottom_panel: PanelContainer
var detail_scroll: ScrollContainer
var map_rect = Rect2()
var layout_canvas_size = Vector2(1440,900)
var layout_poll_time = 0.0
var layout_signature = []
var preview_kind = -1
var ghost_model: Node3D
var ghost_kind = -1
var placement_button: Button
var placement_label: Label
var pointer_mode = ""
var pointer_id = -2
var pointer_start = Vector2.ZERO
var pointer_last = Vector2.ZERO
var pointer_scroll_start = 0
var pointer_tower = -1
var pointer_dragged = false
var suppress_click_until = 0
const RESEARCH_MAX = 5
const SKILL_DEFS = {
	"focus":{"name":"Präzisionsmatrix","requires":[["damage",2],["range",2]],"max":3,"cost":3,"desc":"Jeder 4. Schuss: +25 % Schaden je Stufe."},
	"breaker":{"name":"Panzerbrecher","requires":[["damage",2],["rate",2]],"max":3,"cost":3,"desc":"+20 % Schaden gegen äußere Schalen je Stufe."},
	"radar":{"name":"Phasenradar","requires":[["range",2],["rate",2]],"max":3,"cost":3,"desc":"Enttarnt Phantome nahe deinen Türmen: 3 / 4,5 / 6 Radius."},
	"cryo":{"name":"Zeitfeld","requires":[["focus",1],["radar",1]],"max":3,"cost":4,"desc":"Aktiv: alle Monster 5 s um 40 / 50 / 60 % verlangsamen."},
	"salvo":{"name":"Orbitalsalve","requires":[["focus",1],["breaker",1]],"max":3,"cost":4,"desc":"Aktiv: 3 sichtbare Ziele treffen, 200 / 250 / 300 Schaden."},
	"overdrive":{"name":"Überladung","requires":[["cryo",1],["salvo",1],["damage",3]],"max":2,"cost":6,"desc":"Aktiv: 6 s +15 % Schaden und +60 / 85 % Feuerrate."}
}
var skills: Dictionary = {"focus":0,"breaker":0,"radar":0,"cryo":0,"salvo":0,"overdrive":0}
var skill_cooldowns: Dictionary = {"cryo":0.0,"salvo":0.0,"overdrive":0.0}
var slow_remaining = 0.0
var overdrive_remaining = 0.0
var ability_buttons: Dictionary = {}
var levels_page = -1
var audio_voices: Array = []
var sound_bank: Dictionary = {}
const TOWER_SOUNDS = ["saturn","ariane","shuttle","laser","meteor","tesla","orbital_charge"]
const MAP_THEMES = [
	{"name":"Raketen-Garten","ground":"#538969","side":"#2b544e","path":"#d3b784","mark":"#a58c64","sky":"#162f3a","accent":"#93dca5","water":"#31565c","rock":"#8caa91","flora":"#2f6957"},
	{"name":"Kristallbucht","ground":"#a59a7d","side":"#4b7f83","path":"#d0c3a0","mark":"#bea477","sky":"#173d50","accent":"#6ce5e4","water":"#3b717d","rock":"#5ac3c2","flora":"#378d72"},
	{"name":"Roter Canyon","ground":"#b27150","side":"#6d4340","path":"#dfb185","mark":"#a97556","sky":"#3b2d35","accent":"#ffc37f","water":"#766457","rock":"#bc7859","flora":"#7c9b68"},
	{"name":"Froststation","ground":"#9fb5c2","side":"#6c8c9f","path":"#718998","mark":"#d2edf1","sky":"#1c344d","accent":"#b1e6ff","water":"#70b5d2","rock":"#8ec9e0","flora":"#518481"},
	{"name":"Mondbasis","ground":"#798393","side":"#414c61","path":"#b6bbc3","mark":"#616d7f","sky":"#0c182b","accent":"#8cddff","water":"#4c596d","rock":"#b0b8c2","flora":"#6c8095"},
	{"name":"Vulkanfestung","ground":"#4c4a53","side":"#2b303d","path":"#90877f","mark":"#cba273","sky":"#251e30","accent":"#ffb05f","water":"#ff6c30","rock":"#514650","flora":"#8e5c4d"}
]
var terrain_blocks: Array = []
var ambient_features: Array = []
var theme: Dictionary = {}
var landmark_counts: Dictionary = {}
const ROCKET_DESIGNS = ["Saturn V","Ariane 5","Space Shuttle","Spectrum · ISAR-inspiriert","Long March 5 · China-inspiriert","Falcon Heavy · SpaceX-inspiriert","Starship · SpaceX-inspiriert"]
const TOWER_HEIGHTS = [3.0,3.0,3.0,3.9,3.9,3.9,3.8]
const LEVEL_COUNT = 50
const WAVES_PER_LEVEL = 12
const TOWER_UNLOCKS = [1,1,1,2,3,4,5]
const RESEARCH_KEYS = ["damage","range","rate"]
const RESEARCH_NAMES = ["Sprengkraft","Zielsysteme","Antriebstechnik"]
const RESEARCH_STEP = [0.08,0.05,0.06]
const LEVEL_NAMES = ["Raketen-Garten","Kristallbucht","Roter Canyon","Froststation","Mondbasis","Vulkanfestung"]
var current_level = 1
var diamonds = 0
var claimed: Array = []
var research: Array = [0,0,0]
var checkpoint: Dictionary = {}
var disk_state: Dictionary = {}
var pad_positions: Array = []
var selected_point = Vector3.ZERO
var has_point = false
var preview: Node3D
var obstacles: Array = []
var level_label: Label
var diamond_label: Label
var menu_kind = ""
var migrated = false
var research_was_paused = false
var last_reward = 0

const BASE_STATS = [
	{"name":"SATURN", "tag":"Schnellfeuer", "cost":90, "damage":9.0, "range":4.7, "rate":1.8, "color":"#ffc466"},
	{"name":"ARIANE", "tag":"Flächenschaden", "cost":130, "damage":24.0, "range":4.8, "rate":0.6, "color":"#fb9579"},
	{"name":"SHUTTLE", "tag":"Frost · −40 % Tempo", "cost":110, "damage":5.0, "range":4.5, "rate":1.0, "color":"#8ce9e5"},
	{"name":"LASER", "tag":"Präzision · Starker Einzeltreffer", "cost":165, "damage":40.0, "range":5.6, "rate":0.8, "color":"#f29bc8"},
	{"name":"METEOR", "tag":"Große Explosion · Radius 2,3", "cost":210, "damage":60.0, "range":5.0, "rate":0.45, "color":"#ff9b52"},
	{"name":"TESLA", "tag":"Kettenblitz · Bis zu 3 Ziele", "cost":190, "damage":18.0, "range":4.8, "rate":1.0, "color":"#bca6ff"},
	{"name":"ORBITAL", "tag":"Orbitalstrahl · 0,65 s Zielerfassung", "cost":260, "damage":110.0, "range":7.0, "rate":0.32, "color":"#e5e99a"}
]
const UPGRADE_FACTORS = [1.20, 1.10, 1.15]
const UPGRADE_NAMES = ["Schaden", "Reichweite", "Feuerrate"]
const UPGRADE_BONUS = ["+20 %", "+10 %", "+15 %"]
const BASE_PATH = [Vector3(-13,0,-4),Vector3(-7,0,-4),Vector3(-7,0,2),Vector3(0,0,2),Vector3(0,0,-3),Vector3(7,0,-3),Vector3(7,0,5),Vector3(13,0,5)]
const LEGACY_PAD_POSITIONS = [Vector3(-10,0,-1.7),Vector3(-4.5,0,-1),Vector3(-4.5,0,4.7),Vector3(-2.5,0,-5.5),Vector3(2.6,0,-0.5),Vector3(4.5,0,-5.4),Vector3(9.5,0,0.2),Vector3(4.5,0,4.8)]

var PATH: Array = []
var camera: Camera3D
var scene_environment: WorldEnvironment
var scene_sun: DirectionalLight3D
var world: Node3D
var actors: Node3D
var pads: Array = []
var towers: Array = []
var enemies: Array = []
var projectiles: Array = []
var particles: Array = []
var effects: Array = []
var effect_serial = 0
var path_lengths: Array = []
var path_total = 0.0
var gold = 240
var lives = 15
var wave = 0
var active = false
var finished = false
var paused = false
var speed = 1.0
var selected = -1
var spawn_queue: Array = []
var spawn_timer = 0.0
var spawn_gap = 1.1
var elapsed = 0.0
var killed = 0
var restored = false
var smoke_timer = 0.0
var ui: Control
var money_label: Label
var lives_label: Label
var wave_label: Label
var status_label: Label
var detail_box: VBoxContainer
var start_button: Button
var pause_button: Button
var speed_button: Button
var toast_label: Label
var toast_time = 0.0
var range_disc: MeshInstance3D
var overlay: ColorRect
var font: Font
var font_bold: Font
var sound_on = true
var audio_player: AudioStreamPlayer

func _ready():
	get_tree().auto_accept_quit = false
	if "--self-test" in OS.get_cmdline_user_args():
		save_path = "user://rocket_garden_self_test.json"
		DirAccess.remove_absolute(save_path)
	elif "--dialog-test" in OS.get_cmdline_user_args():
		save_path="user://rocket_garden_dialog_test.json"
	elif Array(OS.get_cmdline_user_args()).any(func(arg): return arg.begins_with("--capture")):
		save_path = "user://rocket_garden_capture.json"
		DirAccess.remove_absolute(save_path)
	font = load("res://fonts/DejaVuSans.ttf")
	font_bold = load("res://fonts/DejaVuSans-Bold.ttf")
	visuals=RealisticVisuals.new(self)
	read_state()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--map="): current_level=clampi(int(argument.trim_prefix("--map=")),1,LEVEL_COUNT)
	if checkpoint.is_empty(): gold=starting_gold()
	configure_route()
	build_world()
	build_ui()
	setup_audio()
	load_game()
	layout_ui()
	get_viewport().size_changed.connect(layout_ui)
	refresh_ui()
	toast("Spielstand übernommen · Freies Bauen ist bereit!" if migrated else ("Spielstand geladen · Weiter geht’s" if restored else "Wähle einen Turm, ziehe die Vorschau und tippe auf Platzieren."), 7.0)
	if "--self-test" in OS.get_cmdline_user_args(): call_deferred("run_self_test")
	if "--capture" in OS.get_cmdline_user_args(): call_deferred("capture_demo")
	if "--capture-tree" in OS.get_cmdline_user_args(): call_deferred("capture_tree")
	if "--capture-levels" in OS.get_cmdline_user_args(): call_deferred("capture_levels")
	if "--capture-build" in OS.get_cmdline_user_args(): call_deferred("capture_build")
	if "--capture-rockets" in OS.get_cmdline_user_args(): call_deferred("capture_rockets")
	if "--capture-effects" in OS.get_cmdline_user_args(): call_deferred("capture_effects")
	if "--capture-maps" in OS.get_cmdline_user_args(): call_deferred("capture_map")
	if "--capture-orbital" in OS.get_cmdline_user_args(): call_deferred("capture_orbital")
	if "--capture-research" in OS.get_cmdline_user_args(): call_deferred("capture_research")
	if "--capture-enemies" in OS.get_cmdline_user_args(): call_deferred("capture_enemies")
	if "--capture-campaign" in OS.get_cmdline_user_args(): call_deferred("capture_campaign")
	if "--capture-battle" in OS.get_cmdline_user_args(): call_deferred("capture_battle")
	if "--capture-fullscreen" in OS.get_cmdline_user_args(): call_deferred("capture_fullscreen")
	if "--capture-bosses" in OS.get_cmdline_user_args(): call_deferred("capture_bosses")

func biome_for(number):
	return 6 if number==50 else 1+posmod(number-1,6)

func biome_id():
	return biome_for(current_level)

func level_name(number=-1):
	var n=current_level if number<0 else number
	if n==50: return "Vulkanfinale"
	var name=LEVEL_NAMES[biome_for(n)-1]
	if n>6: name+=" · %d" % (1+int((n-1)/6))
	return name

func starting_gold(number=-1):
	var n=current_level if number<0 else number
	return 240+int((n-1)/6)*40

func enemy_scaling():
	return (1.0+maxf(0,wave-1)*0.09)*(1.0+(current_level-1)*0.025)

func configure_route():
	var biome=biome_id()
	PATH = BASE_PATH.duplicate()
	if biome in [3,6]:
		PATH = [Vector3(-13,0,-5),Vector3(-9,0,-5),Vector3(-9,0,3),Vector3(-3,0,3),Vector3(-3,0,-3),Vector3(4,0,-3),Vector3(4,0,4),Vector3(13,0,4)]
	elif biome in [4,5]:
		PATH = [Vector3(-13,0,-4),Vector3(-5,0,-4),Vector3(-5,0,4),Vector3(2,0,4),Vector3(2,0,-3),Vector3(9,0,-3),Vector3(9,0,4),Vector3(13,0,4)]
	if biome in [2,4,6]:
		for i in range(PATH.size()): PATH[i].z = -PATH[i].z
	if current_level>6:
		var sector=int((current_level-1)/6)
		for i in range(1,PATH.size()-1):
			PATH[i].x+=0.46*sin(sector*0.81+i*1.1)
			PATH[i].z+=0.38*cos(sector*0.93+i*0.9)
	path_lengths.clear()
	path_total = 0.0
	for i in range(PATH.size()-1):
		var segment = PATH[i].distance_to(PATH[i+1])
		path_lengths.append(segment)
		path_total += segment

func unlocked_level():
	var highest = 1
	while highest in claimed and highest < LEVEL_COUNT: highest += 1
	return highest

func tower_unlocked(kind):
	return kind >= 0 and kind < BASE_STATS.size() and TOWER_UNLOCKS[kind] <= unlocked_level()

func placement_error(pos):
	if absf(pos.x)>12.5 or absf(pos.z)>7.1: return "Baue innerhalb des festen Kartenbodens."
	for i in range(PATH.size()-1):
		if Geometry3D.get_closest_point_to_segment(pos,PATH[i],PATH[i+1]).distance_to(pos) < 1.55:
			return "Der Weg muss für die Monster frei bleiben."
	for t in towers:
		if Vector2(pos.x-t.root.position.x,pos.z-t.root.position.z).length() < 1.85:
			return "Etwas mehr Abstand zum nächsten Turm."
	for obstacle in obstacles:
		if pos.distance_to(obstacle)<1.1: return "Hier steht bereits ein Baum oder Felsen."
	for block in terrain_blocks:
		var nearest=Geometry3D.get_closest_point_to_segment(pos,block.a,block.b)
		if nearest.distance_to(pos)<block.radius: return block.message
	return ""

func choose_position(pos):
	selected = -1
	has_point = true
	selected_point = Vector3(pos.x,0,pos.z)
	refresh_ui()

func add_position(pos):
	pad_positions.append(Vector3(pos.x,0,pos.z))
	selected = pad_positions.size()-1
	has_point = false

func mat(hex_color, metallic=0.0, roughness=0.8):
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(hex_color)
	m.metallic = metallic
	m.roughness = roughness
	return m

func mesh_node(parent, mesh, material, pos=Vector3.ZERO):
	var n = MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = material
	n.position = pos
	parent.add_child(n)
	return n

func box(parent, size, pos, color):
	var m = BoxMesh.new()
	m.size = size
	return mesh_node(parent,m,mat(color),pos)

func sphere(parent, radius, pos, color, stretch=Vector3.ONE):
	var m = SphereMesh.new()
	m.radius = radius
	m.height = radius*2
	m.radial_segments = 12
	m.rings = 6
	var n = mesh_node(parent,m,mat(color),pos)
	n.scale = stretch
	return n

func cylinder(parent, radius, height, pos, color, top=-1.0):
	var m = CylinderMesh.new()
	m.bottom_radius = radius
	m.top_radius = radius if top < 0 else top
	m.height = height
	m.radial_segments = 16
	return mesh_node(parent,m,mat(color),pos)

func build_world():
	visuals.lava_material=null
	ghost_model=null
	ghost_kind=-1
	if world:
		remove_child(world)
		world.queue_free()
		remove_child(actors)
		actors.queue_free()
		remove_child(camera)
		camera.queue_free()
		remove_child(scene_environment)
		scene_environment.queue_free()
		remove_child(scene_sun)
		scene_sun.queue_free()
	theme=MAP_THEMES[biome_id()-1]
	terrain_blocks.clear()
	landmark_counts.clear()
	ambient_features.clear()
	obstacles.clear()
	world = Node3D.new()
	add_child(world)
	actors = Node3D.new()
	add_child(actors)
	var env = WorldEnvironment.new()
	scene_environment=env
	var e = Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(theme.sky)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#d5e5e9")
	e.ambient_light_energy = 0.30 if biome_id() in [4,5,6] else 0.26
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.environment = e
	add_child(env)
	var sun = DirectionalLight3D.new()
	scene_sun=sun
	sun.rotation_degrees = Vector3(-58,-30,0)
	sun.light_color = Color("#d9edff" if biome_id() in [4,5] else ("#ffd2b3" if biome_id()==6 else "#fff0ce"))
	sun.light_energy = 0.74
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 65
	add_child(sun)
	visuals.configure_environment(e,sun)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 24.5
	camera.position = Vector3(0,26,25)
	add_child(camera)
	camera.look_at(Vector3(0,0,0))
	camera.h_offset = 4.0
	camera.current = true
	build_island()
	visuals.road()
	preview = Node3D.new()
	world.add_child(preview)
	cylinder(preview,0.83,0.08,Vector3(0,0.2,0),"#a8e1c0")
	box(preview,Vector3(0.7,0.03,0.12),Vector3(0,0.26,0),"#f4edd7")
	box(preview,Vector3(0.12,0.03,0.7),Vector3(0,0.26,0),"#f4edd7")
	preview.visible = false
	build_landscape()
	visuals.gate()
	visuals.base()
	var disc_mesh = CylinderMesh.new()
	disc_mesh.top_radius = 1
	disc_mesh.bottom_radius = 1
	disc_mesh.height = 0.025
	disc_mesh.radial_segments = 80
	range_disc = mesh_node(world,disc_mesh,mat("#8ce9e5"),Vector3(0,0.34,0))
	var range_mat = range_disc.material_override
	range_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	range_mat.albedo_color = Color(0.45,0.95,0.9,0.18)
	range_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	range_disc.visible = false
	visuals.finish_world()
	if ui: layout_ui()

func rocket_model(kind,parent):
	return visuals.rocket(kind,parent)

func stats(t):
	var base=BASE_STATS[t.kind]
	return {"damage":base.damage*pow(1.2,t.levels[0])*(1.0+research[0]*RESEARCH_STEP[0])*(1.15 if overdrive_remaining>0 else 1.0),"range":base.range*pow(1.1,t.levels[1])*(1.0+research[1]*RESEARCH_STEP[1]),"rate":base.rate*pow(1.15,t.levels[2])*(1.0+research[2]*RESEARCH_STEP[2])*(1.35+0.25*skills.overdrive if overdrive_remaining>0 else 1.0)}

func tower_at(index):
	for t in towers:
		if t.pad == index: return t
	return null

func build_tower(kind, pay=true):
	if finished or paused or kind < 0 or kind >= BASE_STATS.size(): return false
	if pay and not tower_unlocked(kind): return false
	var pos = selected_point if has_point else (pad_positions[selected] if selected >= 0 and selected < pad_positions.size() else Vector3(100,0,100))
	if selected >= 0 and tower_at(selected) != null: return false
	if not placement_error(pos).is_empty(): return false
	if pay and gold < BASE_STATS[kind].cost:
		toast("Dafür fehlen noch Münzen.")
		return false
	if pay: gold -= BASE_STATS[kind].cost
	if has_point: add_position(pos)
	var root = Node3D.new()
	root.position = pad_positions[selected]
	actors.add_child(root)
	visuals.tower_pad(root,kind)
	var model = rocket_model(kind,root)
	model.position.y = 0.25
	var t = {"pad":selected,"kind":kind,"levels":[0,0,0],"cooldown":0.2,"root":root,"model":model,"spent":BASE_STATS[kind].cost}
	towers.append(t)
	if pay: tone(550,0.07)
	refresh_ui()
	if pay: save_game()
	return true

func upgrade_cost(t, property):
	return int(round(BASE_STATS[t.kind].cost * (0.50 + t.levels[property]*0.40)))

func upgrade(property):
	var t = tower_at(selected)
	if finished or paused or t == null or property<0 or property>2 or t.levels[property] >= 3: return false
	var cost = upgrade_cost(t,property)
	if gold < cost:
		toast("Dafür fehlen noch Münzen.")
		return false
	gold -= cost
	t.spent += cost
	t.levels[property] += 1
	# Visible upgrade rings; each purchase adds a small colored light.
	add_upgrade_marker(t)
	tone(720,0.08)
	refresh_ui()
	save_game()
	return true

func add_upgrade_marker(t):
	var count = t.levels[0]+t.levels[1]+t.levels[2]
	var angle = count*TAU/9
	sphere(t.root,0.09,Vector3(cos(angle)*0.71,0.6,sin(angle)*0.71),BASE_STATS[t.kind].color)

func sell_tower():
	var t = tower_at(selected)
	if finished or paused or t == null: return
	gold += int(t.spent*0.65)
	selected_point = t.root.position
	has_point = true
	selected = -1
	t.root.queue_free()
	towers.erase(t)
	refresh_ui()
	save_game()

func wave_composition(number):
	if number<1 or number>WAVES_PER_LEVEL: return []
	var counts=[[5,3],[6,3],[8,4],[8,4],[9,5],[10,5],[11,6],[12,6],[12,7],[13,7],[14,8],[15,9]]
	var q: Array=[]
	var swift=counts[number-1][0]+int((current_level-1)/12)
	var tank=counts[number-1][1]+int((current_level-1)/24)
	var swift_index=0
	var tank_index=0
	while swift>0 or tank>0:
		for i in range(mini(2,swift)):
			var kind="runner" if number>=6 and swift_index%3==2 else "swift"
			if current_level>=6 and number>=9 and swift_index%5==3: kind="phantom"
			q.append(kind)
			swift-=1
			swift_index+=1
		if tank>0:
			var kind="tank" if number>=3 else "swift"
			if current_level>=6 and number>=10 and tank_index%4==1: kind="shell"
			if current_level>=9 and number>=11 and tank_index%4==2: kind="regen"
			q.append(kind)
			tank-=1
			tank_index+=1
	if number in [6,12]: q.append(boss_kind_for(number))
	if current_level==50 and number==12: q.append(boss_kind_for(number,1))
	return q

func start_wave():
	if active or finished or paused or wave >= WAVES_PER_LEVEL: return false
	if towers.is_empty():
		toast("Baue erst mindestens einen Werfer.")
		return false
	# Checkpoint is the start of this wave: interruptions replay it without lost coins.
	save_game()
	wave += 1
	active = true
	spawn_queue = wave_composition(wave)
	spawn_gap = maxf(0.60,1.25-(wave-1)*0.045-(current_level-1)*0.005)
	spawn_timer = 0.4
	var intro="Welle %d · Los geht’s!" % wave
	if wave==3: intro="Ab Welle 3 kommen Zähe mit mehr Leben dazu."
	elif wave==6: intro="Sprinter sind da · Boss: "+BOSS_NAMES[boss_kind_for(wave)]
	elif wave==9 and current_level>=6: intro="Phantome tauchen auf · zeitweise getarnt!"
	elif wave==10 and current_level>=6: intro="Panzerlinge kommen · nach der Schale bleibt ein Kernling."
	elif wave==11 and current_level>=9: intro="Regeneratoren sind da · sie heilen sich regelmäßig."
	elif wave==12: intro="Finale Bosswelle · "+BOSS_NAMES[boss_kind_for(wave)]
	toast(intro,6.0)
	tone(420,0.12)
	refresh_ui()
	return true

func spawn_enemy(kind):
	if kind=="boss": kind=boss_kind_for(wave)
	var root = Node3D.new()
	actors.add_child(root)
	var body = Node3D.new()
	root.add_child(body)
	var boss = is_boss_kind(kind)
	var tank = kind in ["tank","shell","regen"] or boss
	var runner = kind == "runner"
	if boss: body.scale=Vector3.ONE*1.6
	var max_hp = 46.0 if not tank else 165.0
	if boss: max_hp = 440.0 if wave==6 else 680.0
	if runner: max_hp = 34.0
	if kind=="phantom": max_hp=52.0
	if kind=="shell": max_hp=130.0
	if kind=="hatchling": max_hp=55.0
	if kind=="regen": max_hp=130.0
	if kind=="colossus": max_hp*=0.80
	if kind=="colossus_core": max_hp*=0.35
	if kind=="broodling": max_hp=18.0
	max_hp *= enemy_scaling()
	var hp_bg = box(root,Vector3(0.85,0.075,0.08),Vector3(0,1.7 if not boss else 2.8,0),"#354950")
	var hp_bar = box(root,Vector3(0.82,0.08,0.085),hp_bg.position+Vector3(0,0.006,0),"#a3ebad")
	var enemy = {"root":root,"body":body,"kind":kind,"distance":0.0,"hp":max_hp,"max_hp":max_hp,"speed":2.5 if runner else (2.0 if not tank else (0.7 if boss else 0.95)),"slow":0.0,"bar_bg":hp_bg,"bar":hp_bar,"phase":enemies.size()*1.7,"age":0.0,"hidden":false,"regen_timer":3.0,"reward":(0 if kind in ["shell","colossus"] else (25 if kind=="hatchling" else (11 if kind=="phantom" else (24 if kind=="regen" else (10 if runner else (9 if not tank else (95 if boss else 20)))))))}
	if kind=="phantom": enemy.speed=2.15
	if kind=="shell": enemy.speed=0.82
	if kind=="hatchling": enemy.speed=1.8
	if kind=="regen": enemy.speed=1.05
	if kind=="colossus": enemy.speed=0.45
	if kind=="colossus_core": enemy.speed=1.35
	if kind=="broodmother": enemy.speed=0.65
	if kind=="phantom_king": enemy.speed=0.9
	if kind=="heal_shaman": enemy.speed=0.65
	if kind=="broodling":
		enemy.speed=2.6
		enemy.reward=5
	add_boss_features(enemy)
	if kind=="shell": enemy.bar.material_override=mat("#f4c38b")
	visuals.creature(enemy)
	add_enemy_features(enemy)
	enemies.append(enemy)
	root.position = point_on_path(0)
	return enemy

func point_on_path(distance):
	var remaining = distance
	for i in range(path_lengths.size()):
		if remaining <= path_lengths[i]: return PATH[i].lerp(PATH[i+1],remaining/path_lengths[i])+Vector3(0,0.22,0)
		remaining -= path_lengths[i]
	return PATH[-1]+Vector3(0,0.22,0)

func fire(t, target):
	if not enemies.has(target) or not target_visible(target): return
	t["shots"]=int(t.get("shots",0))+1
	var s = stats(t)
	if skills.focus>0 and t.shots%4==0:
		s.damage*=1.0+0.25*skills.focus
		glowing_sphere(actors,0.25,t.root.position+Vector3(0,3,0),"#ffd67d",0.2)
	var muzzle = t.root.position+Vector3(0,TOWER_HEIGHTS[t.kind]-0.05,0)
	var impact = target.root.position+Vector3(0,0.65,0)
	if t.kind==3:
		laser_effect(muzzle,impact)
		hit(target,s.damage,3)
	elif t.kind==5:
		chain_lightning(muzzle,target,s.damage)
	elif t.kind==6:
		var marker=orbital_target(impact-Vector3(0,0.65,0))
		projectiles.append({"node":marker,"target":target,"kind":6,"damage":s.damage,"from":muzzle,"age":0.0,"life":0.65,"last":impact})
		glowing_sphere(actors,0.24,muzzle,"#a3e6ff",0.3)
	else:
		var n = Node3D.new()
		actors.add_child(n)
		var from = muzzle
		if t.kind==4:
			from = impact+Vector3(-4.5,8.5,-2.5)
			meteor_model(n)
			glowing_sphere(actors,0.17,muzzle,"#ffb34e",0.2)
		else:
			projectile_model(n,t.kind)
		n.position = from
		projectiles.append({"node":n,"target":target,"kind":t.kind,"damage":s.damage,"from":from,"age":0.0,"life":0.70 if t.kind==4 else 0.4,"last":impact})
	t.model.position.y = 0.16
	play_sfx(TOWER_SOUNDS[t.kind],-12.0)

func hit(enemy, damage, kind):
	if not enemies.has(enemy): return
	if enemy.kind in ["shell","colossus"]: damage*=1.0+skills.breaker*0.20
	enemy.hp -= damage
	if kind==2: enemy.slow = 2.0
	enemy.bar.scale.x = maxf(0.001,enemy.hp/enemy.max_hp)
	if enemy.hp <= 0:
		if enemy.kind in ["shell","colossus"]:
			break_shell(enemy)
			return
		gold += enemy.reward
		killed += 1
		burst(enemy.root.position+Vector3(0,0.6,0),"#ffe1a0",5)
		enemy.root.queue_free()
		enemies.erase(enemy)
		refresh_hud()

func burst(pos, color, count):
	for i in range(count):
		var n = sphere(actors,0.10,pos,color)
		var angle = i*TAU/count
		particles.append({"node":n,"velocity":Vector3(cos(angle)*1.8,1.8,sin(angle)*1.8),"ttl":0.45})

func _process(delta):
	# Android can change insets after the initial surface resize, including on resume.
	if OS.has_feature("android"):
		layout_poll_time-=delta
		if layout_poll_time<=0:
			layout_poll_time=0.25
			var signature=[get_viewport().get_visible_rect().size,DisplayServer.window_get_size(),DisplayServer.get_display_safe_area()]
			if signature!=layout_signature:
				layout_signature=signature
				layout_ui()
	if toast_time>0:
		toast_time -= delta
		toast_label.modulate.a = clampf(toast_time*2,0,1)
	update_sound_pause()
	if paused: return
	var dt = minf(delta,0.05)*speed
	update_effects(dt)
	update_landscape(dt)
	update_abilities(dt)
	if finished: return
	elapsed += dt
	if active:
		spawn_timer -= dt
		if spawn_timer<=0 and not spawn_queue.is_empty():
			spawn_enemy(spawn_queue.pop_front())
			spawn_timer += spawn_gap
	for enemy in enemies.duplicate():
		update_special_enemy(enemy,dt)
		enemy.slow = maxf(0,enemy.slow-dt)
		enemy.distance += enemy.speed*dt*minf(0.6 if enemy.slow>0 else 1.0,(0.70-0.10*skills.cryo) if slow_remaining>0 else 1.0)
		var pos = point_on_path(enemy.distance)
		var next = point_on_path(minf(enemy.distance+0.1,path_total))
		enemy.root.position = pos
		if next.distance_to(pos)>0.001: enemy.body.rotation.y = atan2(-(next.x-pos.x),-(next.z-pos.z))
		enemy.body.position.y = sin(elapsed*6+enemy.phase)*0.025
		visuals.animate_creature(enemy,elapsed)
		if enemy.distance >= path_total:
			lives -= 3 if is_boss_kind(enemy.kind) else 1
			enemy.root.queue_free()
			enemies.erase(enemy)
			refresh_hud()
			if lives<=0:
				lives=0
				end_game(false)
				return
	for t in towers:
		t.model.position.y = lerpf(t.model.position.y,0.25,minf(1,dt*12))
		t.cooldown -= dt
		if t.cooldown<=0:
			var target = null
			var farthest = -1.0
			var s = stats(t)
			for enemy in enemies:
				if target_visible(enemy) and Vector2(enemy.root.position.x-t.root.position.x,enemy.root.position.z-t.root.position.z).length()<=s.range and enemy.distance>farthest:
					target = enemy
					farthest = enemy.distance
			if target != null:
				fire(t,target)
				t.cooldown = 1.0/s.rate
	for p in projectiles.duplicate():
		p.age += dt
		if enemies.has(p.target) and target_visible(p.target): p.last = p.target.root.position+Vector3(0,0.65,0)
		if p.kind==6:
			p.node.position=p.last-Vector3(0,0.52,0)
			p.node.rotation.y+=dt*2.8
			p.node.scale=Vector3.ONE*(1.15-minf(1,p.age/p.life)*0.35)
			if p.age>=p.life:
				orbital_strike(p.last-Vector3(0,0.48,0))
				if enemies.has(p.target) and target_visible(p.target): hit(p.target,p.damage,6)
				p.node.queue_free()
				projectiles.erase(p)
			continue
		var f = minf(1,p.age/p.life)
		var previous = p.node.position
		p.node.position = p.from.lerp(p.last,f)+Vector3(0,sin(f*PI)*(0.4 if p.kind==4 else 1.8),0)
		var direction = p.node.position-previous
		if direction.length_squared()>0.00001:
			p.node.quaternion=Quaternion(Vector3.UP,direction.normalized())
		if f>=1:
			if p.kind in [1,4]:
				var radius = 2.3 if p.kind==4 else 1.65
				if p.kind==4: meteor_explosion(p.last-Vector3(0,0.4,0),radius)
				else:
					burst(p.last,"#ffba80",7)
					play_sfx("explosion",-15.0)
				for enemy in enemies.duplicate():
					if enemy.root.position.distance_to(p.last-Vector3(0,0.65,0))<=radius: hit(enemy,p.damage,p.kind)
			elif enemies.has(p.target) and target_visible(p.target):
				hit(p.target,p.damage,p.kind)
				burst(p.last,BASE_STATS[p.kind].color,2)
			p.node.queue_free()
			projectiles.erase(p)
	smoke_timer -= dt
	if smoke_timer<=0:
		smoke_timer = 0.07
		for p in projectiles:
			if p.kind==6: continue
			var meteor = p.kind==4
			var n = visuals.smoke(actors,.65 if meteor else .32,p.node.position,"#ffb070" if meteor else "#c2c2b9",.4,meteor)
			particles.append({"node":n,"velocity":Vector3(0,0.6,0),"ttl":0.4 if meteor else 0.23})
	for p in particles.duplicate():
		p.ttl -= dt
		p.node.position += p.velocity*dt
		p.node.scale *= maxf(0,1-dt*3)
		if p.ttl<=0:
			p.node.queue_free()
			particles.erase(p)
	if active and spawn_queue.is_empty() and enemies.is_empty() and projectiles.is_empty():
		active = false
		gold += wave_bonus(wave)
		if wave==WAVES_PER_LEVEL:
			end_game(true)
		else:
			toast("Welle geschafft! +%d Münzen · Zeit zum Aufrüsten" % wave_bonus(wave),5)
			save_game()
			refresh_ui()

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE: handle_back()

func wave_bonus(number):
	return 15+number*5

func style(bg, border="", radius=18):
	var s = StyleBoxFlat.new()
	s.bg_color = Color(bg)
	s.corner_radius_top_left=mini(radius,8)
	s.corner_radius_top_right=mini(radius,8)
	s.corner_radius_bottom_left=mini(radius,8)
	s.corner_radius_bottom_right=mini(radius,8)
	s.content_margin_left=18
	s.content_margin_right=18
	s.content_margin_top=12
	s.content_margin_bottom=12
	if border!="":
		s.border_color=Color(border)
		s.set_border_width_all(1)
	return s

func label(text_value, size=20, color="#f2f0df", bold=false):
	var l = Label.new()
	l.text = text_value
	l.add_theme_font_override("font",font_bold if bold else font)
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",Color(color))
	return l

func button(text_value, callback, accent=false):
	var b = Button.new()
	b.text = text_value
	b.action_mode=BaseButton.ACTION_MODE_BUTTON_RELEASE
	b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size.y = 72
	b.add_theme_font_override("font",font_bold)
	b.add_theme_font_size_override("font_size",18)
	b.add_theme_color_override("font_color",Color("#142a31") if accent else Color("#edf3e6"))
	b.add_theme_color_override("font_hover_color",Color("#142a31") if accent else Color("#ffffff"))
	b.add_theme_color_override("font_disabled_color",Color("#6b8787"))
	b.add_theme_stylebox_override("normal",style("#d3c59a" if accent else "#26333d","#43606a",13))
	b.add_theme_stylebox_override("hover",style("#eee0b4" if accent else "#3d4d56","#72a898",13))
	b.add_theme_stylebox_override("pressed",style("#b8a77a" if accent else "#15242e","#d3c59a",13))
	b.add_theme_stylebox_override("disabled",style("#1c333d","#2a464e",13))
	b.pressed.connect(func():
		if Time.get_ticks_msec()<suppress_click_until: return
		callback.call())
	return b

func rect_control(c, x,y,w,h):
	c.position = Vector2(x,y)
	c.size = Vector2(w,h)
	return c

func build_ui():
	var layer = CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	var title = label("ROCKET GARDEN",32,"#f6edd5",true)
	title.name="HudTitle"
	ui.add_child(rect_control(title,34,25,440,44))
	var subtitle = label("REALISMUS-TEST · MISSION CONTROL",13,"#a2bfae",true)
	subtitle.name="HudSubtitle"
	ui.add_child(rect_control(subtitle,36,73,500,24))
	var strip = PanelContainer.new()
	hud_strip=strip
	strip.add_theme_stylebox_override("panel",style("#142e38","#39565c",16))
	ui.add_child(rect_control(strip,560,26,505,64))
	var stats_row = HBoxContainer.new()
	stats_row.add_theme_constant_override("separation",26)
	strip.add_child(stats_row)
	money_label = label("",22,"#ffd18a",true)
	lives_label = label("",22,"#ffab98",true)
	wave_label = label("",20,"#c2e8de",true)
	stats_row.add_child(money_label)
	stats_row.add_child(lives_label)
	stats_row.add_child(wave_label)
	var panel = PanelContainer.new()
	side_panel=panel
	panel.add_theme_stylebox_override("panel",style("#142e38","#39565c",22))
	ui.add_child(rect_control(panel,1090,26,324,848))
	var layout = VBoxContainer.new()
	layout.add_theme_constant_override("separation",12)
	panel.add_child(layout)
	level_label = label("",17,"#a8e1c0",true)
	layout.add_child(level_label)
	var navigation = HBoxContainer.new()
	navigation.add_theme_constant_override("separation",8)
	var levels_button = button("Level",show_levels)
	levels_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	levels_button.custom_minimum_size.y=52
	navigation.add_child(levels_button)
	var tree_button = button("Forschung",show_research)
	tree_button.add_theme_font_size_override("font_size",15)
	tree_button.custom_minimum_size.y=52
	tree_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	navigation.add_child(tree_button)
	layout.add_child(navigation)
	diamond_label = label("",17,"#a7deef",true)
	layout.add_child(diamond_label)
	var abilities_row=HBoxContainer.new()
	abilities_row.add_theme_constant_override("separation",5)
	for key in ["cryo","salvo","overdrive"]:
		var ability_key=key
		var ability=button("",func(): activate_ability(ability_key))
		ability.custom_minimum_size=Vector2(88,58)
		ability.add_theme_font_size_override("font_size",12)
		for state in ["normal","hover","pressed","disabled"]:
			var compact=ability.get_theme_stylebox(state).duplicate()
			compact.content_margin_left=6
			compact.content_margin_right=6
			ability.add_theme_stylebox_override(state,compact)
		ability.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		abilities_row.add_child(ability)
		ability_buttons[key]=ability
	layout.add_child(abilities_row)
	detail_box = VBoxContainer.new()
	detail_box.add_theme_constant_override("separation",10)
	detail_box.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var scroll = ScrollContainer.new()
	detail_scroll=scroll
	scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.scroll_deadzone=12
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	detail_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(detail_box)
	var controls = HBoxContainer.new()
	controls.add_theme_constant_override("separation",8)
	pause_button = button("Pause",toggle_pause)
	pause_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	controls.add_child(pause_button)
	speed_button = button("1×",toggle_speed)
	speed_button.custom_minimum_size.x=65
	controls.add_child(speed_button)
	var audio_row=HBoxContainer.new()
	audio_row.add_theme_constant_override("separation",8)
	var audio_button = button("Effekte an",func():
		sound_on=not sound_on
		refresh_ui()
		save_game()
		tone(520,0.1))
	audio_button.name="AudioButton"
	audio_button.add_theme_font_size_override("font_size",14)
	audio_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	audio_button.custom_minimum_size.y=50
	audio_row.add_child(audio_button)
	var music_button=button("Musik an",func():
		music_enabled=not music_enabled
		sync_music()
		refresh_ui()
		save_game())
	music_button.name="MusicButton"
	music_button.add_theme_font_size_override("font_size",14)
	music_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	music_button.custom_minimum_size.y=50
	audio_row.add_child(music_button)
	layout.add_child(controls)
	layout.add_child(audio_row)
	start_button = button("Welle 1 starten",start_wave,true)
	start_button.custom_minimum_size.y=78
	layout.add_child(start_button)
	status_label = label("",15,"#9dbeb4")
	status_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status_label.custom_minimum_size.y=45
	layout.add_child(status_label)
	var bottom = PanelContainer.new()
	bottom_panel=bottom
	bottom.add_theme_stylebox_override("panel",style("#142e38","#39565c",16))
	ui.add_child(rect_control(bottom,32,815,1030,58))
	var hint = label("BAUEN · Ziehen und Platzieren   ZOOM · Zwei Finger   UPGRADES · Turm antippen",17,"#c4d6c6")
	bottom.add_child(hint)
	toast_label = label("",19,"#fff1c8",true)
	toast_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	ui.add_child(rect_control(toast_label,70,113,940,65))
	for floating_text in [title,subtitle,toast_label]:
		floating_text.add_theme_color_override("font_shadow_color",Color(0,0,0,.82))
		floating_text.add_theme_constant_override("shadow_offset_x",2)
		floating_text.add_theme_constant_override("shadow_offset_y",2)
	overlay = ColorRect.new()
	overlay.color=Color(0.025,0.06,0.08,0.9)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.visible=false
	ui.add_child(overlay)

func detail_label(text_value,size=18,color="#c2d6ca",bold=false):
	var l = label(text_value,size,color,bold)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	detail_box.add_child(l)
	return l

func refresh_hud():
	if money_label==null: return
	refresh_ability_buttons()
	if preview_kind>=0: update_build_status()
	money_label.text = "%d  Münzen" % gold
	lives_label.text = "%d  Leben" % lives
	wave_label.text = "Welle %d / %d" % [wave,WAVES_PER_LEVEL]
	level_label.text = "LEVEL %d · %s" % [current_level,level_name()]
	diamond_label.text = "%d Diamanten · Dauerhaft" % diamonds

func refresh_ui():
	refresh_hud()
	placement_button=null
	placement_label=null
	for child in detail_box.get_children():
		detail_box.remove_child(child)
		child.queue_free()
	update_build_preview()
	range_disc.visible=false
	range_disc.material_override.albedo_color=Color(0.45,0.95,0.9,0.18)
	if selected<0:
		if preview_kind>=0:
			detail_label(BASE_STATS[preview_kind].name+" vorbereiten",23,BASE_STATS[preview_kind].color,true)
			detail_label("Vorschau auf dem Gelände ziehen. Erst Platzieren baut den Turm.",16)
			placement_label=detail_label("",15,"#a8e1c0")
			placement_button=button("Platzieren · %d Münzen" % BASE_STATS[preview_kind].cost,confirm_build,true)
			placement_button.custom_minimum_size.y=66
			detail_box.add_child(placement_button)
			var cancel=button("Abbrechen",cancel_build)
			cancel.custom_minimum_size.y=48
			detail_box.add_child(cancel)
			detail_label("Anderen Turm wählen · Liste wischen",14,"#9dbeaf")
		else:
			detail_label("Deine Rakete.\nDein Bauplatz.",25,"#f4edd7",true)
			detail_label("Turm wählen, Vorschau ziehen, Platzieren. Die Liste lässt sich mit dem Finger wischen.",16)
		for kind in range(BASE_STATS.size()):
			var data=BASE_STATS[kind]
			var k=kind
			var available=tower_unlocked(kind)
			var description="%s · %d Münzen\n%s\n%.0f Schaden · %.1f Radius · %.1f/s" % [data.name,data.cost,data.tag,data.damage*(1.0+research[0]*RESEARCH_STEP[0]),data.range*(1.0+research[1]*RESEARCH_STEP[1]),data.rate*(1.0+research[2]*RESEARCH_STEP[2])]
			if not available: description="%s · Ab Level %d\n%s" % [data.name,TOWER_UNLOCKS[kind],data.tag]
			var b=button(description,func(): select_build_type(k))
			b.add_theme_font_size_override("font_size",16)
			b.custom_minimum_size.y=118
			b.disabled=not available
			var icon_path="res://visuals/icons/tower_%d.png" % kind
			if ResourceLoader.exists(icon_path):
				for state in ["normal","hover","pressed","disabled"]:
					var skin=b.get_theme_stylebox(state).duplicate()
					skin.content_margin_left=88
					skin.content_margin_right=12
					b.add_theme_stylebox_override(state,skin)
				var photo=TextureRect.new()
				photo.texture=load(icon_path)
				photo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
				photo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				photo.mouse_filter=Control.MOUSE_FILTER_IGNORE
				if not available: photo.modulate=Color(.7,.7,.7,.8)
				b.add_child(rect_control(photo,10,12,68,94))
			detail_box.add_child(b)
		update_build_status()
	else:
		var t=tower_at(selected)
		if t!=null:
			var stats_now=stats(t)
			detail_label(BASE_STATS[t.kind].name,28,BASE_STATS[t.kind].color,true)
			detail_label(BASE_STATS[t.kind].tag,17)
			detail_label(ROCKET_DESIGNS[t.kind],14,"#9dbeaf")
			range_disc.visible=true
			range_disc.position=pad_positions[selected]+Vector3(0,0.34,0)
			range_disc.scale=Vector3(stats_now.range,1,stats_now.range)
			var values=[stats_now.damage,stats_now.range,stats_now.rate]
			for property in range(3):
				var prop=property
				var level=t.levels[prop]
				var value_text="%.1f → %.1f   (%s)" % [values[prop],values[prop]*UPGRADE_FACTORS[prop],UPGRADE_BONUS[prop]]
				if level==3: value_text="%.1f · Voll ausgebaut" % values[prop]
				var cost_text="Maximum" if level==3 else "Aufrüsten · %d Münzen" % upgrade_cost(t,prop)
				var upgrade_button=button("%s · %d / 3\n%s\n%s" % [UPGRADE_NAMES[prop],level,value_text,cost_text],func(): upgrade(prop))
				upgrade_button.add_theme_font_size_override("font_size",16)
				upgrade_button.custom_minimum_size.y=88
				upgrade_button.disabled=level==3
				detail_box.add_child(upgrade_button)
			var sell=button("Verkaufen · +%d Münzen" % int(t.spent*0.65),sell_tower)
			sell.custom_minimum_size.y=60
			sell.add_theme_font_size_override("font_size",15)
			detail_box.add_child(sell)
	start_button.text = "Welle läuft …" if active else "Welle %d starten" % mini(WAVES_PER_LEVEL,wave+1)
	start_button.disabled=active or finished or paused
	pause_button.text="Weiter" if paused else "Pause"
	speed_button.text="2×" if speed==2 else "1×"
	var a = ui.find_child("AudioButton",true,false)
	if a: a.text="Effekte an" if sound_on else "Effekte aus"
	var m=ui.find_child("MusicButton",true,false)
	if m: m.text="Musik an" if music_enabled else "Musik aus"
	status_label.text="Welle %d · Raketen bereit!" % wave if active else "Baupause · Du bestimmst, wann es losgeht."

func toast(message,duration=3.0):
	toast_label.text=message
	toast_label.modulate.a=1
	toast_time=duration

func toggle_speed():
	speed=2.0 if speed==1 else 1.0
	refresh_ui()

func toggle_pause():
	if finished: return
	paused=not paused
	menu_kind = "pause" if paused else ""
	if paused:
		show_overlay("Kurze Pause", "Deine Raketen warten auf dich.\nDer letzte Wellenstart bleibt gespeichert.","Weiterspielen",func(): toggle_pause(),false)
	else:
		overlay.visible=false
	refresh_ui()

func handle_back():
	if menu_kind in ["tree","levels"]:
		close_menu()
	elif menu_kind=="confirm":
		menu_kind="pause"
		paused=false
		toggle_pause()
	elif not finished:
		toggle_pause()

func show_overlay(title,body,action,callback,with_restart):
	for child in overlay.get_children():
		overlay.remove_child(child)
		child.queue_free()
	var p = PanelContainer.new()
	p.add_theme_stylebox_override("panel",style("#18353f","#56796e",24))
	overlay.add_child(rect_control(p,420,210,600,480))
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation",22)
	p.add_child(v)
	var badge = label("ROCKET GARDEN  /  v"+VERSION,22,"#a8e1c0",true)
	v.add_child(badge)
	v.add_child(label(title,42,"#fff0d4",true))
	# Wrapped text can briefly request thousands of pixels before its width is
	# assigned. A scroll viewport isolates that minimum from the dialog height.
	var body_scroll=ScrollContainer.new()
	body_scroll.name="DialogBody"
	body_scroll.custom_minimum_size.y=84
	body_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	body_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_SHOW_NEVER
	v.add_child(body_scroll)
	var desc = label(body,32,"#c8ded2")
	desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body_scroll.add_child(desc)
	var primary=button(action,callback,true)
	primary.name="DialogPrimary"
	primary.add_theme_font_size_override("font_size",30)
	primary.custom_minimum_size.y=84
	v.add_child(primary)
	if with_restart:
		var secondary=button("Zurück zur Pause",func():
			paused=false
			toggle_pause())
		secondary.add_theme_font_size_override("font_size",26)
		v.add_child(secondary)
	else:
		var secondary=button("Neu beginnen …",func():
			menu_kind="confirm"
			show_overlay("Level neu starten?","Nur der aktuelle Levelversuch wird zurückgesetzt. Diamanten und Entwicklungen bleiben erhalten.","Ja, Level neu starten",restart_game,true))
		secondary.add_theme_font_size_override("font_size",26)
		v.add_child(secondary)
	if menu_kind=="pause":
		var graphics=button("Grafik: Detailreich" if visual_quality>0 else "Grafik: Flüssig",func():
			visual_quality=1-visual_quality
			visuals.configure_environment(scene_environment.environment,scene_sun)
			save_game()
			paused=false
			toggle_pause())
		graphics.add_theme_font_size_override("font_size",24)
		graphics.custom_minimum_size.y=60
		v.add_child(graphics)
	overlay.visible=true
	layout_overlay()

func end_game(won):
	finished=true
	active=false
	last_reward = 0
	if won and not current_level in claimed:
		claimed.append(current_level)
		diamonds += 2
		last_reward = 2
	checkpoint = {}
	save_game()
	show_end_screen(won)
	tone(700 if won else 180,0.2)
	refresh_hud()

func show_end_screen(won):
	menu_kind = "end"
	var title = "Level %d geschafft!" % current_level if won else "Die Monster waren fixer."
	var desc = "Zwölf Wellen geschafft. %d Monster besiegt · %d Leben übrig.\n" % [killed,lives] if won else "Bis Welle %d gekommen. Deine Entwicklungen bleiben erhalten.\n" % wave
	if won:
		desc += "+2 Diamanten!" if last_reward>0 else "Für dieses Level hast du die Diamanten bereits erhalten."
		if current_level < 5: desc += "\nNeu verfügbar: %s ab Level %d." % [BASE_STATS[current_level+2].name,current_level+1]
	var action = "Nächstes Level" if won and current_level < LEVEL_COUNT else "Level erneut spielen"
	show_overlay(title,desc,action,func(): start_level(current_level+1 if won and current_level<LEVEL_COUNT else current_level),false)
	var v = overlay.get_child(0).get_child(0)
	var last = v.get_child(v.get_child_count()-1)
	v.remove_child(last)
	last.queue_free()
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	for item in [["Entwicklungen",show_research],["Levelauswahl",show_levels]]:
		var b = button(item[0],item[1])
		b.add_theme_font_size_override("font_size",28)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(b)
	v.add_child(row)
	layout_overlay()
	call_deferred("layout_overlay")

func start_level(number):
	if number<1 or number>unlocked_level(): return false
	current_level = number
	checkpoint = {"level":number,"gold":starting_gold(number),"lives":15,"wave":0,"killed":0,"towers":[]}
	write_state(checkpoint)
	get_tree().reload_current_scene()
	return true

func restart_game():
	start_level(current_level)

func run_snapshot():
	var run = {"level":current_level,"gold":gold,"lives":lives,"wave":wave,"killed":killed,"cooldowns":skill_cooldowns.duplicate(),"slow_remaining":slow_remaining,"overdrive_remaining":overdrive_remaining,"towers":[]}
	for t in towers:
		run.towers.append({"position":[t.root.position.x,t.root.position.z],"kind":t.kind,"levels":t.levels.duplicate(),"spent":t.spent})
	return run

func write_state(run):
	var data = {"version":2,"sound":sound_on,"music":music_enabled,"graphics":visual_quality,"profile":{"diamonds":diamonds,"claimed":claimed,"research":research,"skills":skills},"run":run}
	var temporary = save_path+".tmp"
	var file = FileAccess.open(temporary,FileAccess.WRITE)
	if not file:
		if toast_label: toast("Spielstand konnte nicht gespeichert werden.")
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	var result = DirAccess.rename_absolute(temporary,save_path)
	if result!=OK:
		if toast_label: toast("Spielstand konnte nicht gespeichert werden.")
		return false
	return true

func save_game():
	if finished:
		write_state({})
		return
	if not active: checkpoint = run_snapshot()
	write_state(checkpoint)

func read_state():
	if not FileAccess.file_exists(save_path): return
	var data = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not data is Dictionary: return
	if int(data.get("version",0))==1:
		migrated = true
		data = migrate_v1(data)
	if int(data.get("version",0))!=2: return
	disk_state = data
	var profile = data.get("profile",{})
	if profile is Dictionary:
		var saved_claimed = profile.get("claimed",[])
		if saved_claimed is Array:
			for n in saved_claimed:
				var value = int(n)
				if value>=1 and value<=LEVEL_COUNT and not value in claimed: claimed.append(value)
		diamonds = clampi(int(profile.get("diamonds",0)),0,LEVEL_COUNT*2)
		var saved_research = profile.get("research",[])
		if saved_research is Array and saved_research.size()==3:
			for i in range(3): research[i] = clampi(int(saved_research[i]),0,RESEARCH_MAX)
		var saved_skills=profile.get("skills",{})
		if saved_skills is Dictionary:
			for key in SKILL_DEFS: skills[key]=clampi(int(saved_skills.get(key,0)),0,SKILL_DEFS[key].max)
	sound_on = bool(data.get("sound",true))
	music_enabled=bool(data.get("music",true))
	visual_quality=clampi(int(data.get("graphics",1)),0,1)
	var run = data.get("run",{})
	if run is Dictionary and not run.is_empty():
		checkpoint = run.duplicate(true)
		current_level = clampi(int(run.get("level",1)),1,unlocked_level())
	else:
		current_level = unlocked_level()

func migrate_v1(data):
	var old_wave = clampi(int(data.get("wave",0)),0,2)
	var run = {"level":1,"gold":data.get("gold",240),"lives":data.get("lives",15),"wave":[0,1,3][old_wave],"killed":data.get("killed",0),"towers":[]}
	var old_towers = data.get("towers",[])
	if old_towers is Array:
		for t in old_towers:
			if not t is Dictionary: continue
			var index = int(t.get("pad",-1))
			if index<0 or index>=LEGACY_PAD_POSITIONS.size(): continue
			var pos = LEGACY_PAD_POSITIONS[index]
			run.towers.append({"position":[pos.x,pos.z],"kind":t.get("kind",0),"levels":t.get("levels",[0,0,0]),"spent":t.get("spent",90)})
	return {"version":2,"sound":data.get("sound",false),"profile":{"diamonds":0,"claimed":[],"research":[0,0,0]},"run":run}

func load_game():
	if checkpoint.is_empty(): return
	var run = checkpoint.duplicate(true)
	var timers=run.get("cooldowns",{})
	if timers is Dictionary:
		for key in skill_cooldowns: skill_cooldowns[key]=clampf(float(timers.get(key,0)),0,90)
	slow_remaining=clampf(float(run.get("slow_remaining",0)),0,5)
	overdrive_remaining=clampf(float(run.get("overdrive_remaining",0)),0,6)
	gold=clampi(int(run.get("gold",240)),0,100000)
	lives=clampi(int(run.get("lives",15)),1,15)
	wave=clampi(int(run.get("wave",0)),0,WAVES_PER_LEVEL-1)
	killed=maxi(0,int(run.get("killed",0)))
	var saved_towers = run.get("towers",[])
	if not saved_towers is Array: saved_towers=[]
	for saved in saved_towers:
		if not saved is Dictionary: continue
		var pos = saved.get("position",[])
		var kind = int(saved.get("kind",-1))
		var levels = saved.get("levels",[])
		if not pos is Array or pos.size()!=2 or not levels is Array or levels.size()!=3: continue
		if kind<0 or kind>=BASE_STATS.size(): continue
		selected_point = Vector3(float(pos[0]),0,float(pos[1]))
		has_point=true
		selected=-1
		if not build_tower(kind,false): continue
		var t = tower_at(selected)
		for prop in range(3):
			for j in range(clampi(int(levels[prop]),0,3)):
				t.levels[prop]+=1
				add_upgrade_marker(t)
		t.spent=maxi(BASE_STATS[kind].cost,int(saved.get("spent",BASE_STATS[kind].cost)))
	selected=-1
	has_point=false
	restored=true
	if migrated: save_game()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_RESUMED and ui: call_deferred("layout_ui")
	if what==NOTIFICATION_APPLICATION_PAUSED:
		if not paused and not finished: toggle_pause()
		save_game()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		if paused and menu_kind=="pause":
			save_game()
			get_tree().quit()
		else: handle_back()
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()
		get_tree().quit()

func setup_audio():
	for name in ["saturn","ariane","shuttle","laser","meteor","tesla","orbital_charge","explosion","meteor_impact","orbital_impact","shell_break","ui"]:
		sound_bank[name]=load("res://audio/%s.wav" % name)
	for i in range(16):
		var voice=AudioStreamPlayer.new()
		add_child(voice)
		audio_voices.append(voice)
	audio_player=audio_voices[0]
	music_player=AudioStreamPlayer.new()
	music_player.stream=load("res://audio/ambient_loop.wav")
	var loop=music_player.stream as AudioStreamWAV
	loop.loop_begin=0
	loop.loop_end=roundi(loop.get_length()*loop.mix_rate)
	loop.loop_mode=AudioStreamWAV.LOOP_FORWARD
	music_player.volume_db=-21.0
	add_child(music_player)
	sync_music()

func _exit_tree():
	if music_fade and music_fade.is_valid(): music_fade.kill()
	if music_player:
		music_player.stop()
		music_player.stream=null
	for voice in audio_voices:
		voice.stop()
		voice.stream=null
	sound_bank.clear()

func tone(_frequency,_duration,volume=0.12):
	play_sfx("ui",-18.0+linear_to_db(maxf(0.01,volume/0.12)))

func clear_overlay():
	for child in overlay.get_children():
		overlay.remove_child(child)
		child.queue_free()

func menu_panel(title,subtitle):
	clear_overlay()
	var p=PanelContainer.new()
	p.name="LevelWindow"
	p.add_theme_stylebox_override("panel",style("#18353f","#56796e",24))
	overlay.add_child(p)
	var v=VBoxContainer.new()
	v.add_theme_constant_override("separation",16)
	p.add_child(v)
	v.add_child(label(title,42,"#fff0d4",true))
	# One short line avoids a transient wrapped-label minimum enlarging this window.
	var desc=label(subtitle,26,"#c8ded2")
	desc.clip_text=true
	v.add_child(desc)
	overlay.visible=true
	layout_overlay()
	return v

func show_levels():
	if menu_kind!="levels":
		research_was_paused=paused
		levels_page=int((unlocked_level()-1)/6)
	paused=true
	menu_kind="levels"
	levels_page=clampi(levels_page,0,8)
	var v=menu_panel("Levelauswahl", "50 Level · je 12 Wellen · Erster Sieg: +2 Diamanten")
	# The list can scroll without increasing the minimum height of the window.
	var scroll=ScrollContainer.new()
	scroll.name="LevelScroll"
	scroll.custom_minimum_size.y=200
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_SHOW_NEVER
	v.add_child(scroll)
	var grid=GridContainer.new()
	grid.name="LevelGrid"
	grid.columns=3
	grid.add_theme_constant_override("h_separation",18)
	grid.add_theme_constant_override("v_separation",18)
	grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	for number in range(levels_page*6+1,mini(LEVEL_COUNT+1,levels_page*6+7)):
		var n=number
		var extra="12 Wellen · Sektor %d" % (1+int((n-1)/6))
		if n<=5: extra="3 Starttürme" if n==1 else "Neu: "+BASE_STATS[n+1].name
		elif n==6: extra="Neu: Phantom + Panzerling"
		elif n==9: extra="Neu: Regenerator"
		elif n==50: extra="Finale · zwei Endbosse"
		var state="Geschafft · Diamanten erhalten" if n in claimed else ("Gesperrt · schaffe Level %d" % (n-1) if n>unlocked_level() else "Erster Sieg: +2 Diamanten")
		var b=button("LEVEL %d · %s\n%s\n%s" % [n,level_name(n),extra,state],func(): request_level(n),n==current_level)
		b.name="Mission%d" % n
		b.add_theme_color_override("font_disabled_color",Color("#b7cbd0"))
		b.add_theme_font_size_override("font_size",30)
		b.custom_minimum_size=Vector2(0,194)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.disabled=n>unlocked_level()
		grid.add_child(b)
	var row=HBoxContainer.new()
	row.add_theme_constant_override("separation",18)
	v.add_child(row)
	for item in [["‹ Vorherige Seite",-1],["Nächste Seite ›",1]]:
		var step=item[1]
		var b=button(item[0],func():
			levels_page+=step
			show_levels())
		b.name="PreviousPage" if step<0 else "NextPage"
		b.custom_minimum_size.y=68
		b.add_theme_font_size_override("font_size",28)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.disabled=(levels_page==0 and step<0) or (levels_page==8 and step>0)
		row.add_child(b)
	row.add_child(label("Seite %d / 9" % (levels_page+1),28,"#a8e1c0",true))
	var back=button("Zurück zum Spiel",close_menu)
	back.name="BackToGame"
	back.add_theme_font_size_override("font_size",30)
	back.custom_minimum_size.y=76
	v.add_child(back)
	layout_overlay()
	call_deferred("layout_overlay")
	refresh_ui()

func request_level(number):
	if number>unlocked_level(): return
	if not finished and (wave>0 or not towers.is_empty()):
		menu_kind="confirm"
		show_overlay("Level %d starten?" % number,"Dein laufender Levelversuch wird ersetzt. Diamanten und Entwicklungen bleiben erhalten.","Level starten",func(): start_level(number),true)
	else:
		start_level(number)

func research_cost(rank):
	return 2+rank

func can_buy_research(branch,rank):
	return branch>=0 and branch<3 and rank>=0 and rank<RESEARCH_MAX and not active and research[branch]==rank and diamonds>=research_cost(rank)

func buy_research(branch,rank):
	if not can_buy_research(branch,rank): return false
	diamonds -= research_cost(rank)
	research[branch] += 1
	save_game()
	refresh_ui()
	if menu_kind=="tree": show_research()
	return true

func reset_research():
	if active: return false
	for branch in range(3):
		for rank in range(research[branch]): diamonds+=research_cost(rank)
		research[branch]=0
	for key in SKILL_DEFS:
		for rank in range(skills[key]): diamonds+=skill_cost(key,rank)
		skills[key]=0
	slow_remaining=0
	overdrive_remaining=0
	save_game()
	refresh_ui()
	if menu_kind=="tree": show_research()
	return true

func show_research():
	var previous_scroll=0
	if menu_kind=="tree":
		var existing_scroll=overlay.find_child("ResearchScroll",true,false)
		if existing_scroll: previous_scroll=existing_scroll.scroll_vertical
	if menu_kind!="tree": research_was_paused=paused
	paused=true
	menu_kind="tree"
	clear_overlay()
	var panel=PanelContainer.new()
	panel.add_theme_stylebox_override("panel",style("#132d38","#56796e",24))
	overlay.add_child(rect_control(panel,32,28,1376,844))
	var layout=VBoxContainer.new()
	layout.add_theme_constant_override("separation",12)
	panel.add_child(layout)
	layout.add_child(label("Forschungsbaum · %d Diamanten" % diamonds,30,"#fff0d4",true))
	layout.add_child(label("Verbindungen zeigen die Voraussetzungen. Zum unteren Teil des Baums nach unten scrollen.",17,"#bbd9cc"))
	var scroll=ScrollContainer.new()
	scroll.name="ResearchScroll"
	scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	var canvas=Control.new()
	canvas.custom_minimum_size=Vector2(1220,1140)
	canvas.mouse_filter=Control.MOUSE_FILTER_PASS
	scroll.add_child(canvas)
	var positions={"damage":Vector2(25,150),"range":Vector2(425,150),"rate":Vector2(825,150),"focus":Vector2(25,400),"breaker":Vector2(425,400),"radar":Vector2(825,400),"salvo":Vector2(225,670),"cryo":Vector2(625,670),"overdrive":Vector2(425,940)}
	for key in positions:
		if key in RESEARCH_KEYS:
			add_tree_link(canvas,Vector2(595,100),positions[key]+Vector2(170,0),tree_rank(key)>0)
		else:
			for requirement in SKILL_DEFS[key].requires:
				add_tree_link(canvas,positions[requirement[0]]+Vector2(170,180),positions[key]+Vector2(170,0),tree_rank(requirement[0])>=requirement[1])
	var root=PanelContainer.new()
	root.add_theme_stylebox_override("panel",style("#294b53","#a8e1c0",18))
	canvas.add_child(rect_control(root,425,20,340,80))
	var root_label=label("RAKETENFORSCHUNG\nGrundlagen → Kombinationen → Fähigkeiten",17,"#c9efda",true)
	root_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(root_label)
	for key in positions: add_research_card(canvas,key,positions[key])
	var row=HBoxContainer.new()
	row.add_theme_constant_override("separation",16)
	layout.add_child(row)
	var reset=button("Diamanten neu verteilen",reset_research)
	reset.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	reset.custom_minimum_size.y=58
	reset.disabled=active or (research==[0,0,0] and skills.values().all(func(rank): return rank==0))
	row.add_child(reset)
	var back=button("Zurück zum Spiel",close_menu,true)
	back.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	back.custom_minimum_size.y=58
	row.add_child(back)
	overlay.visible=true
	layout_overlay()
	scroll.set_deferred("scroll_vertical",previous_scroll)
	refresh_ui()

func close_menu():
	overlay.visible=false
	menu_kind=""
	paused=research_was_paused
	if finished:
		paused=false
		show_end_screen(lives>0 and wave==WAVES_PER_LEVEL)
	elif paused:
		paused=false
		toggle_pause()
	refresh_ui()

func capture_demo():
	claimed=[1,2,3,4]
	gold=1500
	choose_position(Vector3(-4.5,0,-1))
	build_tower(0)
	upgrade(0)
	choose_position(Vector3(2.6,0,-0.5))
	build_tower(4)
	choose_position(Vector3(9.5,0,0.2))
	build_tower(5)
	selected=-1
	has_point=false
	start_wave()
	for i in range(8):
		var enemy=spawn_enemy("tank" if i%3==0 else "swift")
		enemy.distance=8+i*3.1
		enemy.root.position=point_on_path(enemy.distance)
	refresh_ui()
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("../deliverables/Rocket_Garden_v0.4.0_Vorschau.png")
	get_tree().quit()

func capture_tree():
	claimed=[1,2,3]
	diamonds=4
	research=[1,0,0]
	show_research()
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("../deliverables/Rocket_Garden_v0.4.0_Entwicklungsbaum.png")
	get_tree().quit()

func clear_test_run():
	for child in actors.get_children():
		actors.remove_child(child)
		child.queue_free()
	towers.clear()
	enemies.clear()
	projectiles.clear()
	particles.clear()
	effects.clear()
	pad_positions.clear()
	selected=-1
	has_point=false
	preview_kind=-1
	pointer_mode=""
	pointer_id=-2
	active=false
	finished=false
	paused=false
	wave=0
	gold=starting_gold()
	lives=15
	killed=0
	spawn_queue.clear()
	skill_cooldowns={"cryo":0.0,"salvo":0.0,"overdrive":0.0}
	slow_remaining=0
	overdrive_remaining=0
	checkpoint={}
	overlay.visible=false
	menu_kind=""

func run_self_test():
	set_process(false)
	await run_expansion_tests()

func capture_levels():
	claimed=[1,2]
	show_levels()
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("../tools/level_menu.png")
	get_tree().quit()

func capture_build():
	choose_position(Vector3(-4.3,0,-0.8))
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("../tools/build_menu.png")
	get_tree().quit()

# Distinct launcher silhouettes based on public manufacturer reference images.
# Gameplay labels remain the existing LASER/METEOR/TESLA/ORBITAL save IDs.
func nozzle_cluster(parent,center,count,spacing=0.11):
	cylinder(parent,0.24,0.14,center,"#313d4b")
	for i in range(count):
		var angle = TAU*i/maxi(1,count-1)
		var offset = Vector3.ZERO if i==count-1 else Vector3(cos(angle)*spacing,0,sin(angle)*spacing)
		cylinder(parent,0.052,0.16,center+offset-Vector3(0,0.09,0),"#485261",0.035)

func swept_fin(parent,pos,size,color,angle=0.0):
	var mesh = PrismMesh.new()
	mesh.size=size
	var n=mesh_node(parent,mesh,mat(color,0.2,0.55),pos)
	n.rotation.z=angle
	return n

func model_badge(parent,text_value,pos,color):
	var badge = Label3D.new()
	badge.text=text_value
	badge.font=font_bold
	badge.font_size=42
	badge.pixel_size=0.0048
	badge.modulate=Color(color)
	badge.outline_size=0
	badge.position=pos
	badge.no_depth_test=false
	parent.add_child(badge)

func new_rocket_model(kind,model):
	var white="#f3f4ea"
	var black="#202c3b"
	if kind==3:
		# Spectrum: slender single core, dark interstage, wider pointed fairing.
		cylinder(model,0.25,1.9,Vector3(0,1.5,0),white)
		cylinder(model,0.26,0.32,Vector3(0,2.38,0),black)
		cylinder(model,0.25,0.28,Vector3(0,2.66,0),white)
		cylinder(model,0.35,0.46,Vector3(0,2.94,0),white)
		cylinder(model,0.35,0.55,Vector3(0,3.44,0),white,0.015)
		cylinder(model,0.255,0.10,Vector3(0,0.82,0),"#166dba")
		cylinder(model,0.352,0.07,Vector3(0,2.82,0),"#398dd8")
		box(model,Vector3(0.10,0.85,0.025),Vector3(-0.15,1.58,0.236),"#216bb2")
		model_badge(model,"ISAR",Vector3(0,1.65,0.27),"#225987")
		nozzle_cluster(model,Vector3(0,0.51,0),9,0.14)
		glowing_sphere(model,0.085,Vector3(0,3.71,0),"#ff6cb7")
	elif kind==4:
		model.rotation_degrees.y=23
		# Long March 5: broad core, bulbous payload fairing, FOUR separate boosters.
		cylinder(model,0.37,1.75,Vector3(0,1.38,0),white)
		cylinder(model,0.39,0.18,Vector3(0,2.20,0),"#e2c89b")
		cylinder(model,0.43,0.67,Vector3(0,2.6,0),white)
		cylinder(model,0.43,0.62,Vector3(0,3.24,0),white,0.035)
		cylinder(model,0.44,0.09,Vector3(0,2.32,0),"#d96046")
		for i in range(4):
			var angle = PI/4+i*PI/2
			var offset=Vector3(cos(angle)*0.63,0,sin(angle)*0.63)
			cylinder(model,0.23,1.55,offset+Vector3(0,1.26,0),white)
			cylinder(model,0.23,0.44,offset+Vector3(0,2.25,0),white,0.025)
			cylinder(model,0.235,0.09,offset+Vector3(0,0.98,0),"#d94f3e")
			cylinder(model,0.19,0.15,offset+Vector3(0,0.45,0),black,0.12)
			box(model,Vector3(0.09,0.52,0.035),offset+Vector3(0,1.3,0.23),"#d94f3e")
		model_badge(model,"CZ-5",Vector3(0,2.63,0.445),"#b23f35")
		nozzle_cluster(model,Vector3(0,0.48,0),4,0.19)
	elif kind==5:
		# Falcon Heavy: THREE parallel cores, black interstages, grid fins and legs.
		for x in [-0.57,0.0,0.57]:
			var center = is_zero_approx(x)
			cylinder(model,0.245,1.9,Vector3(x,1.43,0),white)
			cylinder(model,0.252,0.29,Vector3(x,2.30,0),black)
			if center:
				cylinder(model,0.25,0.38,Vector3(x,2.63,0),white)
				cylinder(model,0.34,0.40,Vector3(x,2.98,0),white)
				cylinder(model,0.34,0.49,Vector3(x,3.42,0),white,0.015)
			else:
				cylinder(model,0.245,0.44,Vector3(x,2.66,0),white,0.01)
				box(model,Vector3(0.14,0.25,0.42),Vector3(x,2.16,0),black)
			for z in [-1,1]:
				var leg = box(model,Vector3(0.07,0.72,0.10),Vector3(x,0.96,z*0.25),black)
				leg.rotation.x=z*0.14
			nozzle_cluster(model,Vector3(x,0.44,0),9,0.14)
		box(model,Vector3(1.3,0.09,0.11),Vector3(0,1.55,0),"#d4d8d6")
		model_badge(model,"FH",Vector3(0,1.71,0.255),"#283848")
		glowing_sphere(model,0.08,Vector3(0,3.70,0),"#c8d6ff")
	else:
		# Starship upper stage: silver tank, welded rings, dark heat shield, big flaps.
		var steel=mat("#c4d2da",0.32,0.38)
		var hull=CylinderMesh.new()
		hull.top_radius=0.43
		hull.bottom_radius=0.43
		hull.height=2.05
		hull.radial_segments=24
		mesh_node(model,hull,steel,Vector3(0,1.56,0))
		var nose=cylinder(model,0.43,0.86,Vector3(0,3.00,0),"#becbd3",0.015)
		nose.material_override=steel
		for y in [0.72,1.02,1.32,1.62,1.92,2.22,2.52]:
			cylinder(model,0.437,0.023,Vector3(0,y,0),"#81939f")
		# Front shield uses a curved partial shell, not a differently colored pedestal.
		var surface=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(10):
			var a=deg_to_rad(-55+i*11)
			var b=deg_to_rad(-55+(i+1)*11)
			var pa=Vector3(sin(a)*0.441,0,cos(a)*0.441)
			var pb=Vector3(sin(b)*0.441,0,cos(b)*0.441)
			for v in [pa+Vector3(0,0.6,0),pa+Vector3(0,2.55,0),pb+Vector3(0,2.55,0),pa+Vector3(0,0.6,0),pb+Vector3(0,2.55,0),pb+Vector3(0,0.6,0)]:
				surface.add_vertex(v)
		surface.generate_normals()
		var shield_mat=mat("#253442",0.1,0.85)
		shield_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		var shield=mesh_node(model,surface.commit(),shield_mat)
		shield.rotation_degrees.y=65
		for x in [-1,1]:
			swept_fin(model,Vector3(x*0.58,0.98,0),Vector3(0.66,0.90,0.10),"#8c9da7",x*-0.32)
			swept_fin(model,Vector3(x*0.46,2.94,0),Vector3(0.36,0.47,0.08),"#8c9da7",x*-0.28)
		nozzle_cluster(model,Vector3(0,0.45,0),6,0.23)
		model_badge(model,"SHIP",Vector3(-0.06,1.73,0.451),"#263847")

func glow_material(color,alpha=1.0):
	var material=StandardMaterial3D.new()
	material.albedo_color=Color(color)
	material.albedo_color.a=alpha
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.emission_enabled=true
	material.emission=Color(color)
	material.emission_energy_multiplier=1.2
	if alpha<1.0:
		material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test=false
	return material

func glowing_sphere(parent,radius,pos,color,lifetime=0.0):
	var n=sphere(parent,radius,pos,color)
	n.material_override=glow_material(color)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if lifetime>0: effects.append({"node":n,"mode":"flash","age":0.0,"life":lifetime})
	return n

func beam_segment(parent,a,b,width,color,alpha=1.0):
	var offset=b-a
	if offset.length()<0.001: return null
	var mesh=CylinderMesh.new()
	mesh.top_radius=width
	mesh.bottom_radius=width
	mesh.height=offset.length()
	mesh.radial_segments=6
	var n=mesh_node(parent,mesh,glow_material(color,alpha),(a+b)*0.5)
	n.quaternion=Quaternion(Vector3.UP,offset.normalized())
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func laser_effect(from,to):
	var root=Node3D.new()
	actors.add_child(root)
	beam_segment(root,from,to,0.13,"#fd5ca8",0.30)
	beam_segment(root,from,to,0.045,"#fff1fc")
	glowing_sphere(root,0.14,from,"#ff9ace")
	glowing_sphere(root,0.20,to,"#ff86ca")
	effects.append({"node":root,"mode":"laser","age":0.0,"life":0.28})

func lightning_effect(from,to):
	effect_serial+=1
	var root=Node3D.new()
	actors.add_child(root)
	var direction=(to-from).normalized()
	var side=direction.cross(Vector3.UP)
	if side.length()<0.01: side=Vector3.RIGHT
	side=side.normalized()
	var normal=direction.cross(side).normalized()
	var last=from
	for i in range(1,10):
		var f=float(i)/9
		var jitter=(side*sin(i*7.3+effect_serial*2.7)+normal*cos(i*4.9+effect_serial))*0.24*sin(PI*f)
		var point=from.lerp(to,f)+jitter+Vector3(0,sin(f*PI)*0.20,0)
		beam_segment(root,last,point,0.095,"#719dff",0.40)
		beam_segment(root,last,point,0.035,"#dceeff")
		last=point
	glowing_sphere(root,0.16,to,"#c4ecff")
	effects.append({"node":root,"mode":"lightning","age":0.0,"life":0.30})

func chain_lightning(from,target,damage):
	var remaining=enemies.duplicate()
	var next=target
	var origin=from
	for jump in range(3):
		if next==null or not enemies.has(next) or not target_visible(next): break
		var ground=next.root.position
		var point=ground+Vector3(0,2.1 if is_boss_kind(next.kind) else 1.45,0)
		lightning_effect(origin,point)
		remaining.erase(next)
		hit(next,damage*pow(0.8,jump),5)
		origin=point
		next=null
		var nearest=3.3
		for candidate in remaining:
			if not enemies.has(candidate) or not target_visible(candidate): continue
			var distance=candidate.root.position.distance_to(ground)
			if distance<nearest:
				nearest=distance
				next=candidate

func projectile_model(parent,kind):
	var ship=kind==6
	cylinder(parent,0.14 if ship else 0.10,0.48 if ship else 0.32,Vector3.ZERO,"#bacbd6" if ship else "#f6edd7")
	cylinder(parent,0.14 if ship else 0.10,0.26,Vector3(0,0.34 if ship else 0.27,0),"#bacbd6" if ship else BASE_STATS[kind].color,0.0)
	for x in [-1,1]:
		var fin=box(parent,Vector3(0.12,0.16,0.045),Vector3(x*0.14,-0.17,0),"#536877")
		fin.rotation.z=x*0.25
	var flame=cylinder(parent,0.0,0.50,Vector3(0,-0.45,0),"#ffb64d",0.10)
	flame.material_override=glow_material("#ffb64d")
	glowing_sphere(parent,0.07,Vector3(0,-0.25,0),"#fff0ad")

func meteor_model(parent):
	var rock=sphere(parent,0.34,Vector3.ZERO,"#644438",Vector3(1.0,1.25,0.9))
	rock.rotation_degrees=Vector3(21,37,12)
	for i in range(5):
		var angle=TAU*i/5
		glowing_sphere(parent,0.10,Vector3(cos(angle)*0.27,sin(angle)*0.18,sin(angle)*0.27),"#ff6d2b")
		if i%2==0: sphere(parent,0.17,Vector3(cos(angle)*0.24,0.13,sin(angle)*0.25),"#473b35")
	var flame=cylinder(parent,0.0,1.5,Vector3(0,-1.05,0),"#ff8434",0.35)
	flame.material_override=glow_material("#ff8434",0.72)
	var inner=cylinder(parent,0.0,0.95,Vector3(0,-0.69,0),"#ffe194",0.26)
	inner.material_override=glow_material("#ffe194")

func meteor_explosion(pos,radius):
	play_sfx("meteor_impact",-10.0)
	var root=Node3D.new()
	root.position=pos
	actors.add_child(root)
	var ball=visuals.smoke(root,2.4,Vector3(0,0.40,0),"#ffb66c",.9,true)
	visuals.explosion_light(root,Vector3(0,.8,0))
	ball.name="Fireball"
	var ring=TorusMesh.new()
	ring.inner_radius=radius*0.88
	ring.outer_radius=radius
	ring.rings=32
	ring.ring_segments=8
	var shock=mesh_node(root,ring,glow_material("#ffd178",0.70),Vector3(0,0.05,0))
	shock.name="Shockwave"
	shock.scale=Vector3.ONE*0.12
	burst(pos+Vector3(0,0.2,0),"#ffb66d",12)
	for i in range(7):
		var angle=TAU*i/7
		var stone=sphere(actors,0.12,pos+Vector3(0,0.35,0),"#746154")
		particles.append({"node":stone,"velocity":Vector3(cos(angle)*3.2,1.6+i%3*0.4,sin(angle)*3.2),"ttl":0.7})
	for i in range(4):
		var smoke=visuals.smoke(root,1.3,Vector3((i%2-0.5)*0.55,0.55+(i/2)*0.22,(i/2-0.5)*0.45),"#8e918c",0)
		smoke.name="Smoke%d" % i
		var smoke_mat=smoke.material_override
		smoke_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		smoke_mat.albedo_color.a=0.0
		smoke.material_override=smoke_mat
	effects.append({"node":root,"mode":"explosion","age":0.0,"life":0.70})

func update_effects(dt):
	for effect in effects.duplicate():
		effect.age+=dt
		var f=clampf(effect.age/effect.life,0,1)
		if effect.mode=="explosion":
			var shock=effect.node.get_node("Shockwave")
			shock.scale=Vector3.ONE*lerpf(0.12,1.0,sqrt(f))
			shock.material_override.albedo_color.a=(1.0-f)*0.70
			var ball=effect.node.get_node("Fireball")
			ball.scale=Vector3.ONE*(0.6+sin(f*PI)*1.5)*(1.0-f*0.75)
			ball.position.y=0.4+f*0.5
			for i in range(4):
				var smoke=effect.node.get_node("Smoke%d" % i)
				smoke.scale=Vector3.ONE*(0.6+f*2.8)
				smoke.position.y=0.6+i*0.10+f*1.1
				smoke.material_override.albedo_color.a=sin(f*PI)*0.44
		elif effect.mode=="orbital":
			var beam=effect.node.get_node("Shaft")
			beam.scale.x=maxf(0.01,pow(1.0-f,1.8))
			beam.scale.z=beam.scale.x
			var halo=effect.node.get_node("Halo")
			halo.scale.x=maxf(0.01,1.0-f)
			halo.scale.z=halo.scale.x
			var pulse=effect.node.get_node("Pulse")
			pulse.scale=Vector3.ONE*(0.2+f*2.5)
			pulse.material_override.albedo_color.a=(1.0-f)*0.8
			effect.node.get_node("Orbits").rotation.y+=dt*5.0
			effect.node.get_node("Core").scale=Vector3.ONE*(1.0-f)*1.6
		elif effect.mode in ["laser","lightning","healing"]:
			for node in effect.node.get_children():
				if node is MeshInstance3D:
					node.scale.x=maxf(0.01,1.0-f)
					node.scale.z=maxf(0.01,1.0-f)
		else:
			effect.node.scale=Vector3.ONE*(1.0-f)
		if f>=1:
			effect.node.queue_free()
			effects.erase(effect)

func capture_rockets():
	set_process(false)
	world.visible=false
	ui.visible=false
	camera.h_offset=0
	camera.size=13.8
	camera.position=Vector3(0,8,18)
	camera.look_at(Vector3(0,1.7,0))
	box(actors,Vector3(22,0.3,7),Vector3(0,-0.05,0),"#24414c")
	var layer=CanvasLayer.new()
	add_child(layer)
	var caption=Control.new()
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(caption)
	caption.add_child(rect_control(label("ROCKET GARDEN · RAKETENWERKSTATT",31,"#f6edd5",true),50,35,1300,50))
	caption.add_child(rect_control(label("Vier neue Silhouetten für Laser, Meteor, Tesla und Orbital",20,"#a8c9bc"),52,90,1200,40))
	var names=["Spectrum / ISAR","Long March 5 / China","Falcon Heavy / SpaceX","Starship / SpaceX"]
	for i in range(4):
		var kind=i+3
		var base=Node3D.new()
		base.position=Vector3(-7.2+i*4.8,0,0)
		actors.add_child(base)
		cylinder(base,0.95,0.22,Vector3(0,0.26,0),"#142c38")
		cylinder(base,0.85,0.10,Vector3(0,0.42,0),BASE_STATS[kind].color)
		var model=rocket_model(kind,base)
		model.position.y=0.25
		model.rotation_degrees.y=-15 if kind==6 else 0
		var anchor=camera.unproject_position(base.position+Vector3(0,0,1.75))
		var title=label(BASE_STATS[kind].name,26,BASE_STATS[kind].color,true)
		title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		caption.add_child(rect_control(title,anchor.x-172,anchor.y+10,344,44))
		var desc=label(names[i],17,"#d3e2d9")
		desc.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		caption.add_child(rect_control(desc,anchor.x-172,anchor.y+58,344,36))
	caption.add_child(rect_control(label("FlyPix",18,"#8ba69f",true),36,844,200,30))
	caption.add_child(rect_control(label("v0.3.0 · Stilisierte Spielmodelle",16,"#8ba69f"),1080,844,340,30))
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("../deliverables/Rocket_Garden_v0.4.0_Raketen.png")
	get_tree().quit()

func capture_effects():
	set_process(false)
	claimed=[1,2,3,4]
	gold=2000
	wave=3
	for item in [[Vector3(-4.5,0,-1),3],[Vector3(2.6,0,-0.5),5],[Vector3(9.5,0,0.2),4]]:
		choose_position(item[0])
		build_tower(item[1])
	for distance in [13.5,26.5,27.2,28.0,37.0]:
		var enemy=spawn_enemy("runner" if distance==13.5 else "tank")
		enemy.distance=distance
		enemy.root.position=point_on_path(distance)
	fire(towers[0],enemies[0])
	fire(towers[1],enemies[1])
	fire(towers[2],enemies[4])
	var meteor=projectiles[0]
	meteor.age=0.40
	meteor.node.position=meteor.from.lerp(meteor.last,meteor.age/meteor.life)
	meteor.node.quaternion=Quaternion(Vector3.UP,(meteor.last-meteor.from).normalized())
	meteor_explosion(point_on_path(34.0),2.3)
	update_effects(0.06)
	selected=-1
	has_point=false
	refresh_ui()
	toast("Laserstrahl · Kettenblitz · Meteoriteneinschlag",8.0)
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("../tools/v030_effects.png")
	get_tree().quit()

func run_weapon_tests():
	clear_test_run()
	assert(not "runner" in wave_composition(1) and not "runner" in wave_composition(2))
	for number in range(3,8): assert(("runner" in wave_composition(number))==(number>=6),"sprinters begin at wave six")
	var normal=spawn_enemy("swift")
	var runner=spawn_enemy("runner")
	assert(is_equal_approx(runner.speed,normal.speed*1.25))
	assert(runner.hp<normal.hp)
	_process(0.04)
	assert(runner.distance>normal.distance)
	hit(runner,1,2)
	assert(runner.slow==2.0,"Frost also slows the new enemy")
	clear_test_run()
	claimed=[1,2,3,4]
	gold=10000
	choose_position(Vector3(-4.5,0,-1))
	assert(build_tower(3))
	towers[0].cooldown=100
	var target=spawn_enemy("tank")
	target.distance=14
	target.root.position=point_on_path(14)
	var hp=target.hp
	fire(towers[0],target)
	assert(is_equal_approx(target.hp,hp-40.0),"laser hits instantly")
	assert(projectiles.is_empty(),"laser never emits a generic rocket projectile")
	assert(effects.any(func(effect): return effect.mode=="laser"),"visible laser beam")
	paused=true
	_process(0.04)
	assert(effects[0].age==0.0,"pause freezes beam animation")
	paused=false
	_process(0.04)
	assert(effects[0].age>0)
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	click.position=camera.unproject_position(towers[0].root.position+Vector3(0,3.7,0))
	selected=-1
	pointer_begin(click.position,-1,false)
	pointer_end(click.position,-1)
	assert(selected==0,"tall rocket nose remains selectable")
	clear_test_run()
	gold=10000
	choose_position(Vector3(-4.5,0,-1))
	assert(build_tower(5))
	towers[0].cooldown=100
	var targets: Array=[]
	for distance in [14.0,16.0,18.0,24.0]:
		var enemy=spawn_enemy("tank")
		enemy.distance=distance
		enemy.root.position=point_on_path(distance)
		targets.append(enemy)
	targets[0].hp=1
	var remaining_hp=targets[1].hp
	fire(towers[0],targets[0])
	assert(not enemies.has(targets[0]),"Tesla may kill its primary target")
	assert(is_equal_approx(targets[1].hp,remaining_hp-18.0*0.8))
	assert(is_equal_approx(targets[2].hp,remaining_hp-18.0*0.64),"chain jumps from previous monster, beyond first target radius")
	assert(is_equal_approx(targets[3].hp,remaining_hp),"at most three targets and bounded jump distance")
	assert(projectiles.is_empty())
	assert(effects.filter(func(effect): return effect.mode=="lightning").size()==3,"three visible arc connections")
	update_effects(1.0)
	assert(effects.is_empty(),"electrical effects are cleaned up")
	clear_test_run()
	gold=10000
	choose_position(Vector3(-4.5,0,-1))
	assert(build_tower(4))
	towers[0].cooldown=100
	targets=[]
	for distance in [14.0,14.7,24.0]:
		var enemy=spawn_enemy("tank")
		enemy.distance=distance
		enemy.root.position=point_on_path(distance)
		targets.append(enemy)
	hp=targets[0].hp
	fire(towers[0],targets[0])
	assert(projectiles.size()==1 and projectiles[0].kind==4)
	assert(projectiles[0].from.y>targets[0].root.position.y+7.0,"meteor descends from the sky")
	for i in range(10): _process(0.04)
	assert(is_equal_approx(targets[0].hp,hp),"meteor damage waits for impact")
	for i in range(10): _process(0.04)
	assert(targets[0].hp<hp and targets[1].hp<hp and is_equal_approx(targets[2].hp,hp))
	assert(effects.any(func(effect): return effect.mode=="explosion"),"impact creates fireball and shockwave")
	update_effects(2.0)
	assert(effects.is_empty(),"explosions and flashes are cleaned up")
	clear_test_run()
	# Existing v0.2.0 format remains compatible, including currency and upgrades.
	var prior={"version":2,"sound":false,"profile":{"diamonds":3,"claimed":[1,2],"research":[1,0,1]},"run":{"level":2,"gold":180,"lives":13,"wave":2,"killed":17,"towers":[{"position":[-4.5,1.0],"kind":3,"levels":[1,0,0],"spent":248}]}}
	var file=FileAccess.open(save_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(prior))
	file.close()
	claimed=[]
	research=[0,0,0]
	diamonds=0
	read_state()
	configure_route()
	load_game()
	assert(current_level==2 and diamonds==3 and claimed==[1,2] and research==[1,0,1])
	assert(towers.size()==1 and towers[0].kind==3 and towers[0].levels==[1,0,0] and wave==2 and gold==180)
	clear_test_run()
	current_level=1
	configure_route()
	claimed=[]
	research=[0,0,0]
	diamonds=0
	print("PASS: laser hits and beam, chained lightning after kills, meteor descent and impact, FX pause/cleanup, sprinters from wave 6, v0.2.0 progress compatibility")

func protected_ground():
	var points: Array=[]
	var positions=[Vector3(-4.5,0,-1),Vector3(2.6,0,-0.5),Vector3(9.5,0,0.2),Vector3(-2.5,0,-5.5)]
	if biome_id() in [3,6]: positions=[Vector3(-6,0,0),Vector3(0.5,0,0),Vector3(7,0,0),Vector3(0.5,0,-5.5)]
	elif biome_id() in [4,5]: positions=[Vector3(-1.6,0,0.5),Vector3(5.5,0,0),Vector3(11.5,0,0),Vector3(-7.8,0,0)]
	if biome_id() in [2,4,6]:
		for i in range(positions.size()): positions[i].z=-positions[i].z
	points.append_array(positions)
	if biome_id()==1: points.append_array(LEGACY_PAD_POSITIONS)
	for saved in checkpoint.get("towers",[]):
		if saved is Dictionary:
			var pos=saved.get("position",[])
			if pos is Array and pos.size()==2: points.append(Vector3(float(pos[0]),0,float(pos[1])))
	return points

func feature_allowed(pos,radius,allow_water=false):
	if absf(pos.x)>13.3 or absf(pos.z)>7.8: return false
	for i in range(PATH.size()-1):
		if Geometry3D.get_closest_point_to_segment(pos,PATH[i],PATH[i+1]).distance_to(pos)<radius+0.95: return false
	for safe in protected_ground():
		if pos.distance_to(safe)<radius+1.10: return false
	for block in terrain_blocks:
		if allow_water and block.get("is_channel",false): continue
		if Geometry3D.get_closest_point_to_segment(pos,block.a,block.b).distance_to(pos)<radius+block.radius: return false
	return true

func block_ground(pos,radius,message="Hier steht bereits ein Felsen oder Gebäude."):
	terrain_blocks.append({"a":Vector3(pos.x,0,pos.z),"b":Vector3(pos.x,0,pos.z),"radius":radius,"message":message})

func build_island():
	visuals.ground()

func build_landscape():
	var rng=RandomNumberGenerator.new()
	rng.seed=73241+current_level*719
	if biome_id()!=5: landscape_channel(biome_id()==6,biome_id()==4,biome_id()==3)
	if biome_id()==1:
		landmark_station(Vector3(10.8,0,-6.3),"garden")
		landmark_pond(Vector3(-10.9,0,4.4),1.5)
		landmark_windmill(Vector3(-1.3,0,6.6))
		for i in range(30):
			var pos=Vector3(rng.randf_range(-12,12),0,rng.randf_range(-6.8,6.8))
			if not feature_allowed(pos,0.12): continue
			for j in range(3):
				var flower=Vector3(pos.x+j*0.12,0.12,pos.z+(j%2)*0.10)
				sphere(world,0.07,flower,["#f0cb6e","#efb1a3","#cfe8b4"][i%3])
	elif biome_id()==2:
		landmark_pond(Vector3(-10.6,0,-4.4),1.85)
		landmark_station(Vector3(10.8,0,6.4),"coast")
		landmark_crystals(Vector3(-1.1,0,-6.4))
		landmark_crystals(Vector3(3.0,0,6.5))
	elif biome_id()==3:
		landmark_mesa(Vector3(-11.5,0,4.8),1.25,2.3)
		landmark_mesa(Vector3(10.4,0,-6.4),1.5,2.0)
		landmark_mesa(Vector3(-0.4,0,6.5),1.2,1.5)
		landmark_station(Vector3(9.6,0,6.7),"desert")
	elif biome_id()==4:
		landmark_crystals(Vector3(-10.6,0,-4.0))
		landmark_crystals(Vector3(3.0,0,6.6))
		landmark_station(Vector3(10.3,0,6.4),"ice")
		landmark_windmill(Vector3(-1.8,0,-6.6))
	elif biome_id()==5:
		for item in [[Vector3(-10.6,0,-0.5),1.3],[Vector3(-10.5,0,5.4),1.4],[Vector3(-1.7,0,-6.4),1.1],[Vector3(7.2,0,-6.5),1.3],[Vector3(-1.3,0,6.5),1.15]]:
			landmark_crater(item[0],item[1])
		landmark_station(Vector3(11.3,0,-6.4),"moon")
		landmark_solar(Vector3(-6.5,0,6.6))

	else:
		landmark_mesa(Vector3(-11.6,0,-4.9),1.3,2.4)
		landmark_mesa(Vector3(10.9,0,6.3),1.6,2.4)
		landmark_ruins(Vector3(10.0,0,-6.6))
		landmark_crystals(Vector3(-1.6,0,-6.4))

	# Perimeter vegetation/crystals/boulders have different geometry in each biome.
	for i in range(28):
		var pos=Vector3(rng.randf_range(-12.8,12.8),0,(-7.25 if i%2==0 else 7.25)+rng.randf_range(-0.2,0.2))
		if i%5==0: pos=Vector3(-12.5 if i%2==0 else 12.5,0,rng.randf_range(-5.8,5.8))
		if not feature_allowed(pos,0.42): continue
		if biome_id()==1:
			landscape_tree(pos,rng.randf_range(1.0,1.8),false)
		elif biome_id()==2:
			if i%3==0: crystal_cluster(pos,0.7)
			else: palm_tree(pos,1.4+i%3*0.2)
		elif biome_id()==3:
			if i%3==0: cactus(pos,1.2)
			else: landscape_rock(pos,0.48+i%3*0.16)
		elif biome_id()==4:
			if i%3==0: crystal_cluster(pos,0.8)
			else: landscape_tree(pos,1.4+i%3*0.25,true)
		elif biome_id()==5:
			landscape_rock(pos,0.34+i%3*0.13)
		else:
			if i%3==0: crystal_cluster(pos,0.95)
			else: landscape_rock(pos,0.55+i%3*0.16)
		block_ground(pos,1.0,"Hier stehen Bäume, Kristalle oder Felsen.")

func landscape_tree(pos,height,snow):
	visuals.tree(pos,height,snow)

func landscape_rock(pos,size):
	visuals.rock(world,pos,size,Vector3(1.25,.8,.9))

func crystal_cluster(pos,size):
	visuals.crystals(pos,size)

func palm_tree(pos,height):
	visuals.tree(pos,height,false,true)

func cactus(pos,height):
	cylinder(world,0.18,height,pos+Vector3(0,height*0.5,0),"#73936c",0.14)
	for x in [-1,1]:
		box(world,Vector3(0.4,0.14,0.13),pos+Vector3(x*0.22,height*0.57,0),"#73936c")
		cylinder(world,0.09,height*0.40,pos+Vector3(x*0.41,height*0.78,0),"#8eaa76")

func landscape_channel(lava,ice,dry):
	var points: Array=[]
	for i in range(18):
		var pos=Vector3(-10.7+sin(i*0.6)*0.48,0,-8.2+i*0.97)
		# Find a continuous channel that leaves existing towers and key clearings dry.
		var chosen=null
		var best=1000.0
		for sample in range(28):
			var candidate=Vector3(-13.1+sample*0.19,0,pos.z)
			var safe_channel=true
			for safe in protected_ground():
				if candidate.distance_to(safe)<1.9:
					safe_channel=false
					break
				if not points.is_empty() and Geometry3D.get_closest_point_to_segment(safe,points[-1],candidate).distance_to(safe)<1.80:
					safe_channel=false
					break
			if not safe_channel: continue
			var score=absf(candidate.x-pos.x)
			if not points.is_empty(): score+=absf(candidate.x-points[-1].x)*0.45
			if score<best:
				best=score
				chosen=candidate
		if chosen==null: return
		points.append(chosen)
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var width=0.63 if not dry else 0.50
	for i in range(points.size()-1):
		var a=points[i]+Vector3(0,0.075,0)
		var b=points[i+1]+Vector3(0,0.075,0)
		var side_a=(points[mini(i+1,points.size()-1)]-points[maxi(0,i-1)]).normalized().cross(Vector3.UP)*width
		var side_b=(points[mini(i+2,points.size()-1)]-points[i]).normalized().cross(Vector3.UP)*width
		for vertex in [a-side_a,a+side_a,b+side_b,a-side_a,b+side_b,b-side_b]: surface.add_vertex(vertex)
		if not dry:
			terrain_blocks.append({"a":points[i],"b":points[i+1],"radius":width+0.74,"is_channel":true,"message":"Die Lava ist zu heiß zum Bauen." if lava else "Hier ist Wasser oder Eis. Wähle festen Boden."})
	for i in range(1,points.size()-1,2):
		var tangent=(points[i+1]-points[i-1]).normalized().cross(Vector3.UP)
		for side in [-1,1]:
			var shore=points[i]+tangent*side*(width+.08)
			var near_path=false
			for segment in range(PATH.size()-1):
				if Geometry3D.get_closest_point_to_segment(shore,PATH[segment],PATH[segment+1]).distance_to(shore)<1.4: near_path=true
			if not near_path: visuals.rock(world,shore-Vector3(0,.02,0),.14+i%3*.03,Vector3(1,.6,1))
	surface.generate_normals()
	var material=visuals.lava() if lava else visuals.water(theme.water)
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh_node(world,surface.commit(),material)
	var bridges: Array=[]
	for i in range(PATH.size()-1):
		for j in range(points.size()-1):
			var cross=Geometry2D.segment_intersects_segment(Vector2(PATH[i].x,PATH[i].z),Vector2(PATH[i+1].x,PATH[i+1].z),Vector2(points[j].x,points[j].z),Vector2(points[j+1].x,points[j+1].z))
			if cross==null: continue
			var pos=Vector3(cross.x,0,cross.y)
			if bridges.any(func(p): return p.distance_to(pos)<1.5): continue
			bridges.append(pos)
			landscape_bridge(pos,(PATH[i+1]-PATH[i]).normalized(),lava or ice)
	# Water/lava ripples and small luminous glints convey motion without shaders.
	for i in range(2,points.size()-2,3):
		var ring=TorusMesh.new()
		ring.inner_radius=0.11
		ring.outer_radius=0.14
		ring.rings=12
		ring.ring_segments=4
		var n=mesh_node(world,ring,glow_material("#ffd174" if lava else "#acdfe2",0.6),points[i]+Vector3(0,0.09,0))
		ambient_features.append({"node":n,"mode":"ripple","phase":float(i),"base":n.position})

func landscape_bridge(pos,direction,metal):
	visuals.bridge(pos,direction,metal)

func landmark_pond(pos,radius):
	if not feature_allowed(pos,radius,true): return
	landmark_counts["pond"]=landmark_counts.get("pond",0)+1
	visuals.pond(pos,radius)
	block_ground(pos,radius+0.75,"Hier ist ein Teich. Wähle festen Boden.")

func landmark_mesa(pos,radius,height):
	if not feature_allowed(pos,radius): return
	landmark_counts["mesa"] = landmark_counts.get("mesa",0)+1
	for i in range(4):
		var offset=Vector3(sin(i*2.3)*radius*.24,i*height*.19,cos(i*2.3)*radius*.24)
		visuals.rock(world,pos+offset,radius*(1.0-i*.13),Vector3(1.0,.62,1.0))
	block_ground(pos,radius+0.70)

func landmark_crystals(pos):
	if not feature_allowed(pos,1.0): return
	landmark_counts["crystals"] = landmark_counts.get("crystals",0)+1
	for i in range(4):
		crystal_cluster(pos+Vector3((i%2-0.5)*0.65,0,(i/2-0.5)*0.65),0.9+i%2*0.25)
	block_ground(pos,1.65,"Die Kristallformation bleibt frei.")

func landmark_crater(pos,radius):
	if not feature_allowed(pos,radius): return
	landmark_counts["crater"]=landmark_counts.get("crater",0)+1
	visuals.crater(pos,radius)
	block_ground(pos,radius+0.70,"Hier liegt ein Mondkrater. Wähle ebenen Boden.")

func landmark_solar(pos):
	if not feature_allowed(pos,1.2): return
	landmark_counts["solar"] = landmark_counts.get("solar",0)+1
	var root=Node3D.new()
	root.position=pos
	world.add_child(root)
	for x in [-1,1]:
		cylinder(root,0.07,0.8,Vector3(x*0.65,0.4,0),"#aab4bf")
		var panel=box(root,Vector3(1.15,0.08,1.0),Vector3(x*0.65,0.85,0),"#335c94")
		panel.rotation_degrees.x=-20
		for j in range(3): box(root,Vector3(0.025,0.025,0.94),Vector3(x*0.65-0.35+j*0.35,0.91,0),"#7ca4c5")
	block_ground(pos,1.6,"Hier steht eine Solaranlage.")

func landmark_station(pos,kind):
	if not feature_allowed(pos,1.25): return
	landmark_counts["station"]=landmark_counts.get("station",0)+1
	visuals.station(pos,kind)
	block_ground(pos,1.80,"Hier steht ein Außenposten.")

func landmark_windmill(pos):
	if not feature_allowed(pos,0.8): return
	landmark_counts["windmill"] = landmark_counts.get("windmill",0)+1
	cylinder(world,0.16,1.8,pos+Vector3(0,0.9,0),"#b4c6c5",0.08)
	var rotor=Node3D.new()
	rotor.position=pos+Vector3(0,1.9,0.12)
	world.add_child(rotor)
	for i in range(3):
		var blade=box(rotor,Vector3(0.11,0.95,0.06),Vector3(sin(TAU*i/3)*0.42,cos(TAU*i/3)*0.42,0),"#eceddb")
		blade.rotation.z=-TAU*i/3
	sphere(rotor,0.13,Vector3(0,0,0.04),theme.accent)
	ambient_features.append({"node":rotor,"mode":"rotor","phase":0.0,"base":rotor.position})
	block_ground(pos,1.1,"Hier steht ein Windrad.")

func landmark_ruins(pos):
	if not feature_allowed(pos,1.1): return
	landmark_counts["ruins"] = landmark_counts.get("ruins",0)+1
	for x in [-1,1]:
		box(world,Vector3(0.45,1.65,0.55),pos+Vector3(x*0.72,0.83,0),"#706878")
	box(world,Vector3(1.9,0.42,0.6),pos+Vector3(0,1.75,0),"#8d7b81")
	for x in [-1,1]:
		var rune=box(world,Vector3(0.08,0.48,0.03),pos+Vector3(x*0.72,1.10,0.30),theme.accent)
		rune.material_override=glow_material(theme.accent)
	block_ground(pos,1.75,"Hier stehen die Ruinen der Festung.")

func update_landscape(dt):
	visuals.advance(dt)
	for feature in ambient_features:
		feature.phase+=dt
		if feature.mode=="rotor": feature.node.rotation.z+=dt*0.75
		elif feature.mode=="buoy": feature.node.position.y=feature.base.y+sin(feature.phase*1.8)*0.045
		else:
			feature.node.scale=Vector3.ONE*(0.7+fmod(feature.phase,1.8)*0.35)
			feature.node.material_override.albedo_color.a=(1.0-fmod(feature.phase,1.8)/1.8)*0.55

func orbital_target(pos):
	var root=Node3D.new()
	root.position=pos+Vector3(0,0.13,0)
	actors.add_child(root)
	var ring=TorusMesh.new()
	ring.inner_radius=0.69
	ring.outer_radius=0.74
	ring.rings=32
	ring.ring_segments=6
	mesh_node(root,ring,glow_material("#a6e4ff"))
	for i in range(4):
		var angle=TAU*i/4
		var tick=box(root,Vector3(0.09,0.035,0.28),Vector3(sin(angle)*0.94,0.01,cos(angle)*0.94),"#ffe292")
		tick.material_override=glow_material("#ffe292")
		tick.rotation.y=angle
	box(root,Vector3(0.48,0.025,0.04),Vector3(0,0.02,0),"#e1faff").material_override=glow_material("#e1faff")
	box(root,Vector3(0.04,0.025,0.48),Vector3(0,0.02,0),"#e1faff").material_override=glow_material("#e1faff")
	return root

func orbital_strike(pos):
	var root=Node3D.new()
	root.position=pos
	actors.add_child(root)
	var shaft=beam_segment(root,Vector3(0,0.05,0),Vector3(0,10.5,0),0.14,"#f6fcff")
	shaft.name="Shaft"
	var halo=beam_segment(root,Vector3(0,0.05,0),Vector3(0,10.5,0),0.39,"#84cfff",0.25)
	halo.name="Halo"
	var core=glowing_sphere(root,0.55,Vector3(0,0.55,0),"#d2f3ff")
	core.name="Core"
	var ring=TorusMesh.new()
	ring.inner_radius=0.87
	ring.outer_radius=1.0
	ring.rings=32
	ring.ring_segments=8
	var pulse=mesh_node(root,ring,glow_material("#ffd98b",0.8),Vector3(0,0.05,0))
	pulse.name="Pulse"
	var orbits=Node3D.new()
	orbits.name="Orbits"
	orbits.position.y=0.7
	root.add_child(orbits)
	for i in range(3):
		var orbit=mesh_node(orbits,ring,glow_material("#97e0ff",0.65))
		orbit.rotation_degrees=Vector3(45+i*30,i*60,25)
		orbit.scale=Vector3.ONE*(0.75+i*0.18)
	burst(pos+Vector3(0,0.4,0),"#a8e7ff",14)
	effects.append({"node":root,"mode":"orbital","age":0.0,"life":0.72})
	if sound_on: play_sfx("orbital_impact",-9.0)

func capture_map():
	set_process(false)
	ui.visible=false
	camera.h_offset=0
	camera.size=22.0
	var layer=CanvasLayer.new()
	add_child(layer)
	var frame=Control.new()
	layer.add_child(frame)
	frame.add_child(rect_control(label("LEVEL %d · %s" % [current_level,level_name().to_upper()],32,"#f6edd5",true),50,34,1320,55))
	frame.add_child(rect_control(label(["Flussbrücke, Blumenwiesen und kleine Außenposten","Palmen, türkisfarbenes Wasser und leuchtende Kristalle","Felsplateaus, Kakteen und ein trockener Canyon","Schneefichten, Eisformationen und eine Forschungsstation","Mondkrater, Solaranlagen und eine ferne blaue Welt","Lavaströme, Basaltsäulen und glühende Festungsruinen"][biome_id()-1],20,theme.accent),52,94,1320,40))
	frame.add_child(rect_control(label("FlyPix",18,"#97b6ae",true),36,844,200,30))
	frame.add_child(rect_control(label("ROCKET GARDEN · v0.4.0",16,"#97b6ae"),1120,844,300,30))
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("../tools/v040_map_%d.png" % current_level)
	get_tree().quit()

func capture_orbital():
	set_process(false)
	claimed=[1,2,3,4]
	gold=2000
	wave=3
	choose_position(Vector3(-1.6,0,0.5))
	build_tower(6)
	towers[0].cooldown=100
	for distance in [26.0,23.0,34.0]:
		var enemy=spawn_enemy("tank")
		enemy.distance=distance
		enemy.root.position=point_on_path(distance)
	fire(towers[0],enemies[0])
	projectiles[0].age=0.63
	fire(towers[0],enemies[1])
	_process(0.04)
	update_effects(0.09)
	selected=0
	has_point=false
	refresh_ui()
	range_disc.visible=false
	toast("Orbitalturm · Zielerfassung → Energieschlag aus dem All",8.0)
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("../deliverables/Rocket_Garden_v0.4.0_Orbital.png")
	get_tree().quit()

func run_orbital_tests():
	clear_test_run()
	claimed=[1,2,3,4]
	gold=10000
	choose_position(Vector3(-4.5,0,-1))
	assert(build_tower(6))
	towers[0].cooldown=100
	var target=spawn_enemy("tank")
	target.distance=14
	target.root.position=point_on_path(14)
	var hp=target.hp
	fire(towers[0],target)
	assert(projectiles.size()==1 and projectiles[0].kind==6)
	assert(projectiles[0].node.get_child_count()==7,"orbital attack starts with ring, four ticks and crosshair")
	paused=true
	_process(0.04)
	assert(projectiles[0].age==0.0 and target.hp==hp)
	paused=false
	for i in range(10): _process(0.04)
	assert(target.hp==hp,"target lock does not damage before the strike")
	assert(projectiles[0].node.position.distance_to(target.root.position+Vector3(0,0.13,0))<0.001,"target lock tracks its monster")
	for i in range(10): _process(0.04)
	assert(is_equal_approx(target.hp,hp-110.0),"orbital strike preserves exact single-target damage")
	assert(projectiles.is_empty())
	assert(effects.any(func(effect): return effect.mode=="orbital"),"orbital impact creates sky beam and expanding energy pulse")
	update_effects(2.0)
	assert(effects.is_empty(),"orbital visuals are cleaned up")
	clear_test_run()
	gold=10000
	choose_position(Vector3(-4.5,0,-1))
	assert(build_tower(6))
	towers[0].cooldown=100
	target=spawn_enemy("swift")
	fire(towers[0],target)
	hit(target,10000,0)
	var coins=gold
	for i in range(20): _process(0.04)
	assert(gold==coins and projectiles.is_empty(),"lost target gives no duplicate reward or unrelated damage")
	clear_test_run()
	claimed=[]
	diamonds=0
	research=[0,0,0]
	print("PASS: orbital lock, moving target, pause, delayed single hit, lost target and effect cleanup")

func run_map_tests():
	clear_test_run()
	var requirements=[{"station":1,"pond":1,"windmill":1},{"station":1,"pond":1,"crystals":1},{"mesa":2,"station":1},{"station":1,"crystals":1,"windmill":1},{"crater":3,"station":1,"solar":1},{"mesa":1,"ruins":1,"crystals":1}]
	for mission in range(1,7):
		current_level=mission
		checkpoint={}
		configure_route()
		build_world()
		for key in requirements[mission-1]:
			assert(landmark_counts.get(key,0)>=requirements[mission-1][key],"biome %d must include %s; got %s" % [mission,key,landmark_counts])
		var available=0
		for x in range(-12,13):
			for z in range(-6,7):
				if placement_error(Vector3(x,0,z)).is_empty(): available+=1
		assert(available>=65,"every map retains ample freely buildable ground")
		for safe in protected_ground():
			if mission!=1 or not safe in LEGACY_PAD_POSITIONS:
				assert(placement_error(safe).is_empty(),"opening clearings remain usable")
		for block in terrain_blocks:
			if block.get("is_channel",false):
				for safe in protected_ground():
					assert(Geometry3D.get_closest_point_to_segment(safe,block.a,block.b).distance_to(safe)>=block.radius,"rivers leave saved tower positions dry")
		print("MAP ",mission,": landmarks=",landmark_counts," free sampled positions=",available)
	current_level=1
	configure_route()
	checkpoint={"level":1,"gold":180,"lives":13,"wave":2,"killed":17,"towers":[]}
	for pos in [[-12.2,0.0],[0.5,6.5],[10.8,-6.3]]:
		checkpoint.towers.append({"position":pos,"kind":0,"levels":[0,0,0],"spent":90})
	build_world()
	load_game()
	assert(towers.size()==3,"new terrain preserves old towers even where new rivers or landmarks would have appeared")
	clear_test_run()
	checkpoint={}
	current_level=1
	configure_route()
	build_world()
	print("PASS: six biome landmarks, free building space, shore clearance and saved tower preservation")

func tree_rank(key):
	var index=RESEARCH_KEYS.find(key)
	return research[index] if index>=0 else int(skills.get(key,0))

func requirements_met(key):
	if not SKILL_DEFS.has(key): return false
	for requirement in SKILL_DEFS[key].requires:
		if tree_rank(requirement[0])<requirement[1]: return false
	return true

func skill_cost(key,rank):
	return int(SKILL_DEFS[key].cost)+rank

func buy_skill(key):
	if active or not SKILL_DEFS.has(key) or not requirements_met(key): return false
	var rank=skills[key]
	if rank>=SKILL_DEFS[key].max or diamonds<skill_cost(key,rank): return false
	diamonds-=skill_cost(key,rank)
	skills[key]+=1
	play_sfx("ui",-13)
	save_game()
	refresh_ui()
	if menu_kind=="tree": show_research()
	return true

func add_tree_link(canvas,from,to,ready):
	var line=Line2D.new()
	line.width=3.0
	line.default_color=Color("#83c6a9" if ready else "#3b5762")
	var center_y=(from.y+to.y)*0.5
	line.points=PackedVector2Array([from,Vector2(from.x,center_y),Vector2(to.x,center_y),to])
	line.joint_mode=Line2D.LINE_JOINT_ROUND
	canvas.add_child(line)

func add_research_card(canvas,key,pos):
	var base=key in RESEARCH_KEYS
	var rank=tree_rank(key)
	var maximum=RESEARCH_MAX if base else int(SKILL_DEFS[key].max)
	var ready=base or requirements_met(key)
	var card=PanelContainer.new()
	card.add_theme_stylebox_override("panel",style("#23444e" if ready else "#1a303d","#9acaac" if rank>0 else "#42616a",16))
	canvas.add_child(rect_control(card,pos.x,pos.y,340,180))
	var column=VBoxContainer.new()
	column.add_theme_constant_override("separation",5)
	card.add_child(column)
	var branch=RESEARCH_KEYS.find(key)
	var title=UPGRADE_NAMES[branch] if base else SKILL_DEFS[key].name
	column.add_child(label("%s · %d / %d" % [title,rank,maximum],20,"#ffd38e" if base else "#a7dfff",true))
	var desc="Aktuell +%d %% · dauerhaft für alle Türme" % roundi(rank*RESEARCH_STEP[branch]*100) if base else SKILL_DEFS[key].desc
	var description=label(desc,14,"#c3d9ce")
	description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	description.custom_minimum_size.y=38
	column.add_child(description)
	var prereq="Grundlage · jede Stufe baut auf der vorherigen auf"
	if not base:
		var texts: Array[String]=[]
		for requirement in SKILL_DEFS[key].requires:
			var index=RESEARCH_KEYS.find(requirement[0])
			texts.append((UPGRADE_NAMES[index] if index>=0 else SKILL_DEFS[requirement[0]].name)+" "+str(requirement[1]))
		prereq=" + ".join(texts)
	var requirement_label=label(prereq,12,"#94b7a9" if ready else "#dbb58d")
	requirement_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	column.add_child(requirement_label)
	var cost=research_cost(rank) if base else skill_cost(key,rank)
	var action=button("Maximal ausgebaut" if rank==maximum else ("Aufwerten · %d Diamanten" % cost if ready else "Voraussetzungen fehlen"),func():
		if base: buy_research(branch,research[branch])
		else: buy_skill(key),ready and rank<maximum and diamonds>=cost and not active)
	action.custom_minimum_size.y=46
	action.add_theme_font_size_override("font_size",14)
	action.disabled=rank>=maximum or not ready or diamonds<cost or active
	column.add_child(action)

func refresh_ability_buttons():
	for key in ability_buttons:
		var names={"cryo":"Zeitfeld","salvo":"Salve","overdrive":"Überladung"}
		var button_node=ability_buttons[key]
		var state="Baum" if skills[key]==0 else ("%d s" % ceili(skill_cooldowns[key]) if skill_cooldowns[key]>0 else "bereit")
		button_node.text=names[key]+"\n"+state
		button_node.disabled=skills[key]==0 or skill_cooldowns[key]>0 or not active or paused or finished

func update_abilities(dt):
	for key in skill_cooldowns: skill_cooldowns[key]=maxf(0,skill_cooldowns[key]-dt)
	slow_remaining=maxf(0,slow_remaining-dt)
	overdrive_remaining=maxf(0,overdrive_remaining-dt)
	refresh_ability_buttons()

func activate_ability(key):
	if not skill_cooldowns.has(key) or skills[key]<=0 or skill_cooldowns[key]>0 or not active or paused or finished: return false
	if key=="cryo":
		slow_remaining=5.0
		skill_cooldowns[key]=50-skills[key]*5
		for enemy in enemies: glowing_sphere(actors,0.25,enemy.root.position+Vector3(0,0.7,0),"#8ce9e5",0.3)
		play_sfx("shuttle",-8)
	elif key=="salvo":
		var targets=enemies.filter(func(enemy): return target_visible(enemy))
		if targets.is_empty(): return false
		targets.sort_custom(func(a,b): return a.distance>b.distance)
		for i in range(mini(3,targets.size())):
			orbital_strike(targets[i].root.position)
			hit(targets[i],150+50*skills[key],6)
		skill_cooldowns[key]=70-skills[key]*5
	else:
		overdrive_remaining=6.0
		skill_cooldowns[key]=65-skills[key]*10
		for tower in towers: glowing_sphere(actors,0.25,tower.root.position+Vector3(0,3,0),"#ffca7f",0.4)
		play_sfx("orbital_charge",-10)
	refresh_ability_buttons()
	return true

func target_visible(enemy):
	if not enemy.get("hidden",false): return true
	if skills.radar<=0: return false
	var radius=1.5+skills.radar*1.5
	for tower in towers:
		if Vector2(tower.root.position.x-enemy.root.position.x,tower.root.position.z-enemy.root.position.z).length()<=radius: return true
	return false

func add_enemy_features(enemy):
	if enemy.kind in ["phantom","phantom_king"]:
		enemy["cloak_materials"]=[]
		for node in enemy.body.find_children("*","MeshInstance3D",true,false):
			var material=node.material_override.duplicate()
			material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			node.material_override=material
			enemy.cloak_materials.append(material)
	elif enemy.kind in ["hatchling","broodling"]:
		enemy.bar.position.y=1.2
		enemy.bar_bg.position.y=1.2

func update_special_enemy(enemy,dt):
	enemy.age+=dt
	update_boss_abilities(enemy,dt)
	if enemy.kind in ["phantom","phantom_king"]:
		enemy.hidden=fmod(enemy.age,6.2 if enemy.kind=="phantom_king" else 6.0)>=(4.8 if enemy.kind=="phantom_king" else 4.2)
		var alpha=0.18 if enemy.hidden and not target_visible(enemy) else (0.65 if enemy.hidden else 1.0)
		for material in enemy.cloak_materials: material.albedo_color.a=alpha
		enemy.bar.visible=not enemy.hidden or target_visible(enemy)
		enemy.bar_bg.visible=enemy.bar.visible
	elif enemy.kind=="regen":
		enemy.regen_timer-=dt
		if enemy.regen_timer<=0:
			enemy.regen_timer+=3.0
			if enemy.hp<enemy.max_hp:
				enemy.hp=minf(enemy.max_hp,enemy.hp+enemy.max_hp*0.12)
				enemy.bar.scale.x=enemy.hp/enemy.max_hp
				glowing_sphere(actors,0.35,enemy.root.position+Vector3(0,1.1,0),"#a9efb5",0.5)

func break_shell(enemy):
	var inner_kind="colossus_core" if enemy.kind=="colossus" else "hatchling"
	var distance=enemy.distance
	var pos=enemy.root.position
	for i in range(7):
		var angle=TAU*i/7
		var plate=box(actors,Vector3(0.23,0.35,0.10),pos+Vector3(sin(angle)*0.4,0.8,cos(angle)*0.4),"#d7b186")
		particles.append({"node":plate,"velocity":Vector3(sin(angle)*2.1,1.8,cos(angle)*2.1),"ttl":0.6})
	enemy.root.queue_free()
	enemies.erase(enemy)
	var inner=spawn_enemy(inner_kind)
	inner.distance=distance
	inner.root.position=point_on_path(distance)
	play_sfx("shell_break",-11)

func play_sfx(name,volume=-12.0):
	if not sound_on or not sound_bank.has(name) or sound_bank[name]==null or audio_voices.is_empty(): return
	var chosen=null
	for voice in audio_voices:
		if not voice.playing:
			chosen=voice
			break
	if chosen==null: chosen=audio_voices[0]
	chosen.stream=sound_bank[name]
	chosen.volume_db=volume
	chosen.pitch_scale=1.0
	chosen.stream_paused=false
	chosen.play()

func update_sound_pause():
	sync_music()
	if music_player: music_player.stream_paused=paused
	for voice in audio_voices:
		voice.stream_paused=paused
		if not sound_on and voice.playing: voice.stop()

func reset_test_profile():
	claimed=[]
	research=[0,0,0]
	diamonds=0
	for key in skills: skills[key]=0
	current_level=1

func run_expansion_tests():
	sound_on=false
	reset_test_profile()
	assert(LEVEL_COUNT==50 and WAVES_PER_LEVEL==12)
	assert(not start_wave())
	assert(wave_composition(0).is_empty() and wave_composition(13).is_empty())
	for mission in range(1,51):
		current_level=mission
		for number in range(1,13):
			var composition=wave_composition(number)
			assert(not composition.is_empty())
			assert(("phantom" in composition)==(mission>=6 and number>=9))
			assert(("shell" in composition)==(mission>=6 and number>=10))
			assert(("regen" in composition)==(mission>=9 and number>=11))
			assert(composition.any(func(kind): return is_boss_kind(kind))==(number in [6,12]))
	reset_test_profile()
	configure_route()
	build_world()
	run_weapon_tests()
	run_orbital_tests()
	run_map_tests()
	test_realism()
	test_v060_bosses()
	await test_v060_controls()
	reset_test_profile()
	clear_test_run()
	gold=10000
	choose_position(Vector3(-4.37,0,-0.89))
	assert(build_tower(0))
	var before_gold=gold
	assert(not build_tower(1))
	choose_position(PATH[2])
	assert(not build_tower(0) and gold==before_gold)
	selected=0
	has_point=false
	var tower=towers[0]
	var before=stats(tower)
	assert(upgrade(0) and is_equal_approx(stats(tower).damage,before.damage*1.2))
	assert(upgrade(0) and upgrade(0) and not upgrade(0))
	var invested=tower.spent
	before_gold=gold
	sell_tower()
	assert(gold==before_gold+int(invested*0.65))
	test_new_enemies()
	test_expanded_research()
	for name in TOWER_SOUNDS: assert(sound_bank[name] is AudioStreamWAV)
	assert(audio_voices.size()==16)
	sound_on=true
	play_sfx("saturn")
	play_sfx("laser")
	assert(audio_voices.filter(func(voice): return voice.playing).size()>=2,"weapon sounds may overlap")
	paused=true
	update_sound_pause()
	assert(audio_voices[0].stream_paused)
	paused=false
	sound_on=false
	update_sound_pause()
	assert(audio_voices.all(func(voice): return not voice.playing))
	print("PASS: all 600 wave definitions, new enemy gates, research DAG, skills, sounds and upgrade compatibility")
	if "--quick-test" not in OS.get_cmdline_user_args(): await test_full_campaign()
	DirAccess.remove_absolute(save_path)
	music_enabled=false
	sync_music()
	for voice in audio_voices: voice.stop()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.12).timeout
	get_tree().quit()

func test_new_enemies():
	clear_test_run()
	reset_test_profile()
	claimed=[1,2,3,4,5]
	gold=10000
	choose_position(Vector3(-4.5,0,-1))
	assert(build_tower(3))
	towers[0].cooldown=100
	var phantom=spawn_enemy("phantom")
	phantom.root.position=towers[0].root.position+Vector3(2,0,0)
	phantom.age=4.3
	update_special_enemy(phantom,0.01)
	assert(phantom.hidden and not target_visible(phantom))
	var hp=phantom.hp
	fire(towers[0],phantom)
	assert(phantom.hp==hp and projectiles.is_empty(),"turrets cannot fire at a hidden phantom")
	skills.radar=1
	assert(target_visible(phantom),"researched radar reveals a nearby phantom")
	fire(towers[0],phantom)
	assert(phantom.hp<hp)
	phantom.root.position=towers[0].root.position+Vector3(5,0,0)
	assert(not target_visible(phantom),"radar is range-limited")
	phantom.age=6.1
	update_special_enemy(phantom,0.01)
	assert(not phantom.hidden and target_visible(phantom),"phantom naturally reappears")
	clear_test_run()
	skills.radar=0
	var shell=spawn_enemy("shell")
	shell.distance=13
	shell.root.position=point_on_path(13)
	var coins=gold
	var kills=killed
	hit(shell,10000,0)
	assert(enemies.size()==1 and enemies[0].kind=="hatchling")
	assert(enemies[0].distance==13 and enemies[0].hp==enemies[0].max_hp)
	assert(enemies[0].body.scale.x<1.0 and enemies[0].speed>shell.speed)
	assert(gold==coins and killed==kills,"breaking shell is a phase change, not a second kill")
	hit(enemies[0],10000,0)
	assert(enemies.is_empty() and gold==coins+25 and killed==kills+1)
	var regenerator=spawn_enemy("regen")
	hit(regenerator,60,0)
	hp=regenerator.hp
	update_special_enemy(regenerator,3.01)
	assert(regenerator.hp>hp and regenerator.hp<=regenerator.max_hp)
	regenerator.hp=regenerator.max_hp-1
	regenerator.regen_timer=0
	update_special_enemy(regenerator,0.01)
	assert(is_equal_approx(regenerator.hp,regenerator.max_hp),"regeneration cannot exceed the life bar")
	clear_test_run()
	reset_test_profile()
	print("PASS: timed invisibility, radar counter, armor break into small full-health monster, single reward and capped regeneration")

func test_expanded_research():
	clear_test_run()
	reset_test_profile()
	diamonds=100
	assert(not buy_skill("focus"))
	assert(buy_research(0,0) and buy_research(0,1))
	assert(not requirements_met("focus"))
	assert(buy_research(1,0) and buy_research(1,1))
	assert(requirements_met("focus") and buy_skill("focus"),"damage 2 plus range 2 opens precision matrix")
	assert(not buy_skill("radar") and not buy_skill("overdrive"))
	assert(buy_research(2,0) and buy_research(2,1))
	assert(buy_skill("radar") and buy_skill("breaker"))
	assert(buy_skill("cryo") and buy_skill("salvo"))
	assert(buy_research(0,2) and buy_skill("overdrive"))
	var remaining_diamonds=diamonds
	var expected=stats({"kind":0,"levels":[0,0,0]})
	active=true
	assert(not buy_skill("focus") and not reset_research())
	assert(activate_ability("cryo") and slow_remaining==5.0)
	assert(not activate_ability("cryo"),"active skill has a real cooldown")
	assert(activate_ability("overdrive"))
	var buffed=stats({"kind":0,"levels":[0,0,0]})
	assert(is_equal_approx(buffed.rate,expected.rate*1.6) and is_equal_approx(buffed.damage,expected.damage*1.15))
	assert(not activate_ability("salvo"),"empty battlefield cannot waste salvo")
	var target=spawn_enemy("tank")
	target.hp=1000
	assert(activate_ability("salvo") and is_equal_approx(target.hp,800))
	active=false
	claimed=[1,2,3,4]
	gold=10000
	choose_position(Vector3(-4.5,0,-1))
	assert(build_tower(3))
	towers[0]["shots"]=3
	var before_shot=target.hp
	var shot_damage=stats(towers[0]).damage
	fire(towers[0],target)
	assert(is_equal_approx(target.hp,before_shot-shot_damage*1.25),"precision matrix enhances every fourth shot")
	var shell=spawn_enemy("shell")
	var shell_hp=shell.hp
	hit(shell,10,0)
	assert(is_equal_approx(shell.hp,shell_hp-12.0),"armor breaker adds its real damage bonus")
	save_game()
	var data=JSON.parse_string(FileAccess.get_file_as_string(save_path))
	assert(int(data.profile.skills.overdrive)==1 and int(data.profile.diamonds)==remaining_diamonds)
	assert(data.run.cooldowns.cryo>0 and data.run.overdrive_remaining>0)
	clear_test_run()
	reset_test_profile()
	read_state()
	load_game()
	assert(skills.overdrive==1 and diamonds==remaining_diamonds and overdrive_remaining>0 and skill_cooldowns.cryo>0,"new research and ability timers survive reload")
	assert(reset_research())
	assert(diamonds==100 and research==[0,0,0] and skills.values().all(func(rank): return rank==0),"refunds include every research node")
	assert(slow_remaining==0 and overdrive_remaining==0)
	diamonds=100
	for rank in range(5): assert(buy_research(0,rank))
	assert(research[0]==5 and not buy_research(0,5))
	reset_research()
	clear_test_run()
	reset_test_profile()
	print("PASS: combined prerequisites, upgraded branches, active effects, cooldowns, persisted skill state and exact refunds")

func campaign_spend():
	var spots=protected_ground()
	if wave>=1 and towers.size()<3 and gold>=110:
		choose_position(spots[2])
		build_tower(2)
	var desired=3
	if wave>=2: desired=4
	if wave>=4: desired=5
	if wave>=6: desired=6
	while towers.size()<desired:
		var kind=2 if towers.size()==2 else (mini(current_level+1,6) if towers.size()==3 else (5 if towers.size()==4 and current_level>=4 else (3 if towers.size()==5 and current_level>=2 else 1)))
		if gold<BASE_STATS[kind].cost: return
		var pos=spots[2] if towers.size()==2 else (spots[3] if towers.size()==3 else best_build_position(kind))
		choose_position(pos)
		if not build_tower(kind): return
	for pass_number in range(4):
		for tower in towers:
			selected=tower.pad
			has_point=false
			for property in [0,2,1]:
				if tower.levels[property]<3 and gold>=upgrade_cost(tower,property): upgrade(property)

func best_build_position(kind):
	var best=Vector3(99,0,99)
	var score=-1.0
	for x in range(-23,24,2):
		for z in range(-13,14,2):
			var pos=Vector3(x*0.5,0,z*0.5)
			if not placement_error(pos).is_empty(): continue
			var coverage=0.0
			for sample in range(int(path_total/1.5)):
				var point=point_on_path(sample*1.5)
				if Vector2(point.x-pos.x,point.z-pos.z).length()<=BASE_STATS[kind].range: coverage+=1
			if coverage>score:
				score=coverage
				best=pos
	return best

func campaign_research():
	var plan=["damage","rate","range","damage","range","rate","radar","focus","breaker","cryo","salvo","damage","overdrive","damage","rate","range","focus","breaker","radar","salvo","cryo","damage","rate","range","focus","breaker","radar","salvo","cryo","overdrive"]
	var targets={"damage":0,"range":0,"rate":0,"focus":0,"breaker":0,"radar":0,"cryo":0,"salvo":0,"overdrive":0}
	for key in plan:
		targets[key]+=1
		if tree_rank(key)>=targets[key]: continue
		var bought=buy_research(RESEARCH_KEYS.find(key),tree_rank(key)) if key in RESEARCH_KEYS else buy_skill(key)
		if not bought: break

func test_full_campaign():
	reset_test_profile()
	var waves_played=0
	for mission in range(1,51):
		clear_test_run()
		current_level=mission
		configure_route()
		build_world()
		gold=starting_gold()
		var spots=protected_ground()
		choose_position(spots[0])
		assert(build_tower(0),"normal starting position must be buildable")
		choose_position(spots[1])
		assert(build_tower(1))
		speed=2.0
		for number in range(1,13):
			campaign_spend()
			assert(start_wave())
			assert(not start_wave())
			var snapshot=JSON.parse_string(FileAccess.get_file_as_string(save_path))
			assert(int(snapshot.run.wave)==number-1)
			var steps=0
			while active and not finished and steps<5000:
				if not enemies.is_empty():
					for key in ["cryo","salvo","overdrive"]:
						if skills[key]>0 and skill_cooldowns[key]<=0: activate_ability(key)
				_process(0.05)
				steps+=1
			assert(steps<5000 and lives>0,"mission %d wave %d must be beatable with regular income" % [mission,number])
			waves_played+=1
			await get_tree().process_frame
		assert(finished and wave==12 and mission in claimed)
		var reward=diamonds
		end_game(true)
		assert(diamonds==reward,"no duplicate diamonds on repeated victory")
		campaign_research()
		print("LEVEL ",mission," / 50 complete · lives=",lives," · towers=",towers.size()," · diamonds=",diamonds," · waves=",waves_played)
	assert(waves_played==600 and claimed.size()==50 and unlocked_level()==50)
	print("PASS: complete 50-level campaign, all 600 waves, regular income and earned research, no duplicate rewards")

func capture_research():
	set_process(false)
	diamonds=8
	research=[3,2,2]
	skills={"focus":1,"breaker":1,"radar":1,"cryo":1,"salvo":1,"overdrive":0}
	show_research()
	var scroll=overlay.find_child("ResearchScroll",true,false)
	var canvas=scroll.get_child(0)
	scroll.remove_child(canvas)
	var viewport=SubViewport.new()
	viewport.size=Vector2i(1280,1340)
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var background=ColorRect.new()
	background.color=Color("#102833")
	background.size=Vector2(1280,1340)
	viewport.add_child(background)
	viewport.add_child(canvas)
	canvas.position=Vector2(30,140)
	var title=label("ROCKET GARDEN · FORSCHUNGSBAUM",30,"#f6edd5",true)
	title.position=Vector2(40,25)
	viewport.add_child(title)
	var subtitle=label("Grundlagen kombinieren · neue Ausbauten erforschen · aktive Fähigkeiten freischalten",17,"#acd9c2")
	subtitle.position=Vector2(40,77)
	viewport.add_child(subtitle)
	var footer=label("FlyPix   ·   v0.5.0   ·   Beispielstand mit erfüllten Voraussetzungen",16,"#8ba69f")
	footer.position=Vector2(40,1295)
	viewport.add_child(footer)
	await get_tree().process_frame
	await get_tree().process_frame
	viewport.get_texture().get_image().save_png("../deliverables/Rocket_Garden_v0.6.0_Forschungsbaum.png")
	get_tree().quit()

func capture_enemies():
	set_process(false)
	world.visible=false
	ui.visible=false
	camera.h_offset=0
	camera.size=12.8
	camera.position=Vector3(0,7,17)
	camera.look_at(Vector3(0,1.5,0))
	box(actors,Vector3(22.5,0.2,6),Vector3(0,-0.05,0),"#24414c")
	var layer=CanvasLayer.new()
	add_child(layer)
	var frame=Control.new()
	layer.add_child(frame)
	frame.add_child(rect_control(label("NEUE GEGNER · NEUE TAKTIKEN",32,"#f6edd5",true),50,34,1320,55))
	frame.add_child(rect_control(label("Ab Level 6: Tarnung und Schalen · ab Level 9: Regeneration",20,"#acd9c2"),52,95,1320,40))
	var kinds=["phantom","shell","hatchling","regen"]
	var names=["PHANTOM","PANZERLING","KERNLING","REGENERATOR"]
	var descriptions=["Ab Level 6 · tarnt sich zeitweise","Ab Level 6 · äußere Schale","Kommt aus der zerbrochenen Schale","Ab Level 9 · heilt sich alle 3 s"]
	for i in range(4):
		var enemy=spawn_enemy(kinds[i])
		enemy.root.position=Vector3(-6.75+i*4.5,0,0)
		enemy.body.scale*=1.8
		enemy.body.rotation.y=PI
		enemy.bar.position.y=3.0 if i!=2 else 1.65
		enemy.bar_bg.position.y=enemy.bar.position.y
		var anchor=camera.unproject_position(enemy.root.position+Vector3(0,0,1.75))
		var title=label(names[i],24,["#a3bbff","#edc28e","#f7cf80","#c0f1bd"][i],true)
		title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		frame.add_child(rect_control(title,anchor.x-175,anchor.y+15,350,44))
		var desc=label(descriptions[i],14,"#d3e2d9")
		desc.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		frame.add_child(rect_control(desc,anchor.x-195,anchor.y+60,390,40))
	frame.add_child(rect_control(label("FlyPix",18,"#8ba69f",true),36,844,200,30))
	frame.add_child(rect_control(label("ROCKET GARDEN · v0.5.0",16,"#8ba69f"),1100,844,310,30))
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("../deliverables/Rocket_Garden_v0.6.0_Gegner.png")
	get_tree().quit()

func capture_campaign():
	set_process(false)
	claimed=range(1,50)
	current_level=50
	show_levels()
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("../tools/v050_campaign.png")
	get_tree().quit()

func capture_battle():
	set_process(false)
	claimed=range(1,10)
	diamonds=7
	research=[3,2,2]
	skills={"focus":1,"breaker":1,"radar":1,"cryo":1,"salvo":1,"overdrive":1}
	gold=1500
	wave=9
	var spots=protected_ground()
	for i in range(3):
		choose_position(spots[i])
		build_tower([0,5,4][i])
	for item in [["shell",13.0],["hatchling",17.0],["phantom",26.0],["regen",29.5],["tank",33.0]]:
		var enemy=spawn_enemy(item[0])
		enemy.distance=item[1]
		enemy.root.position=point_on_path(enemy.distance)
	active=true
	selected=-1
	has_point=false
	refresh_ui()
	toast("Neue Gegner · aktive Fähigkeiten bereit · Welle 9 / 12",8.0)
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("../tools/v050_battle.png")
	get_tree().quit()

func screen_safe_rect(viewport_size,physical,safe):
	var full=Rect2(Vector2.ZERO,viewport_size)
	if physical.x<=0 or physical.y<=0 or safe.size.x<=0 or safe.size.y<=0: return full
	# Ignore stale portrait data while the Android surface rotates to landscape.
	var clipped=Rect2(safe).intersection(Rect2(Vector2.ZERO,physical))
	if clipped.size.x<physical.x*0.5 or clipped.size.y<physical.y*0.5: return full
	var ratio=viewport_size/physical
	return Rect2(clipped.position*ratio,clipped.size*ratio)

func layout_ui(canvas_size=Vector2.ZERO,safe_override=Rect2()):
	if not ui or not side_panel or not camera: return
	var viewport_size=get_viewport().get_visible_rect().size if canvas_size==Vector2.ZERO else canvas_size
	var safe=Rect2(Vector2.ZERO,viewport_size)
	if OS.has_feature("android"):
		safe=screen_safe_rect(viewport_size,Vector2(DisplayServer.window_get_size()),Rect2(DisplayServer.get_display_safe_area()))
	if safe_override.size.x>0 and safe_override.size.y>0: safe=safe_override
	var start=safe.position.max(Vector2(14,14))
	var end=safe.end.min(viewport_size-Vector2(14,14))
	# Keep all controls at their tested minimum height. Scale the complete UI
	# uniformly when system bars leave less height, rather than clipping buttons.
	var fit=minf(1.0,(end.y-start.y-24.0)/848.0)
	fit=maxf(fit,0.1)
	ui.scale=Vector2.ONE*fit
	ui.position=start+Vector2(12,12)-Vector2(26,26)*fit
	layout_canvas_size=(end-start-Vector2(24,24))/fit+Vector2(52,52)
	ui.size=layout_canvas_size
	var width=layout_canvas_size.x
	var height=layout_canvas_size.y
	var left=26.0
	var right=26.0
	var top=26.0
	var bottom=26.0
	var panel_width=clampf(width*0.225,324,390)
	side_panel.position=Vector2(width-right-panel_width,top)
	side_panel.size=Vector2(panel_width,height-top-bottom)
	var field_width=side_panel.position.x-left-24
	var stats_width=minf(505,field_width*0.55)
	hud_strip.position=Vector2(side_panel.position.x-24-stats_width,top)
	hud_strip.size=Vector2(stats_width,64)
	ui.get_node("HudTitle").position=Vector2(left+8,top-1)
	ui.get_node("HudSubtitle").position=Vector2(left+10,top+47)
	bottom_panel.position=Vector2(left,height-bottom-60)
	bottom_panel.size=Vector2(field_width,58)
	toast_label.position=Vector2(left+35,top+86)
	toast_label.size=Vector2(field_width-70,65)
	map_rect=Rect2(ui.position+Vector2(left,top+82)*fit,Vector2(field_width,height-top-bottom-164)*fit)
	var gameplay_top=ui.position.y+(top+150)*fit
	var gameplay_bottom=ui.position.y+(height-bottom-95)*fit
	var pixels_per_unit=minf(field_width*fit/30.6,(gameplay_bottom-gameplay_top)/15.4)*camera_zoom
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.size=viewport_size.y/pixels_per_unit
	camera.h_offset=(viewport_size.x*0.5-(ui.position.x+(left+field_width*0.5)*fit))/pixels_per_unit+camera_pan.x
	camera.v_offset=((gameplay_top+gameplay_bottom)*0.5-viewport_size.y*0.5)/pixels_per_unit+camera_pan.y
	layout_overlay()

func layout_overlay(canvas_size=Vector2.ZERO):
	if not overlay: return
	var viewport_size=layout_canvas_size if canvas_size==Vector2.ZERO else canvas_size
	if overlay.get_child_count()==0: return
	var panel=overlay.get_child(0) as Control
	if not panel: return
	if menu_kind in ["tree","levels"]:
		panel.scale=Vector2.ONE
		panel.position=Vector2(32,28)
		panel.size=viewport_size-Vector2(64,56)
	else:
		var desired=Vector2(minf(1120,viewport_size.x-96),660)
		var content_size=desired.max(panel.get_combined_minimum_size())
		var available=viewport_size-Vector2(64,64)
		var fit=minf(1.0,minf(available.x/content_size.x,available.y/content_size.y))
		panel.scale=Vector2.ONE*fit
		panel.size=content_size
		panel.position=(viewport_size-content_size*fit)*0.5

func sync_music():
	if not music_player: return
	if not music_enabled:
		if music_fade and music_fade.is_valid(): music_fade.kill()
		music_player.stop()
	elif not music_player.playing:
		music_player.volume_db=-35.0
		music_player.play()
		music_fade=create_tween()
		music_fade.tween_property(music_player,"volume_db",-21.0,1.0)

func select_build_type(kind):
	if paused or finished or not tower_unlocked(kind): return false
	preview_kind=kind
	selected=-1
	if not has_point:
		selected_point=protected_ground()[0]
		if not placement_error(selected_point).is_empty(): selected_point=best_build_position(kind)
	has_point=true
	refresh_ui()
	detail_scroll.scroll_vertical=0
	return true

func cancel_build():
	preview_kind=-1
	has_point=false
	selected=-1
	refresh_ui()

func confirm_build():
	if preview_kind<0 or not has_point: return false
	var kind=preview_kind
	if not build_tower(kind): return false
	preview_kind=-1
	has_point=false
	refresh_ui()
	return true

func update_build_preview():
	if not preview: return
	preview.visible=has_point and selected<0
	if has_point: preview.position=selected_point
	if ghost_kind!=preview_kind:
		if is_instance_valid(ghost_model):
			preview.remove_child(ghost_model)
			ghost_model.queue_free()
		ghost_model=null
		ghost_kind=preview_kind
		if preview_kind>=0:
			ghost_model=rocket_model(preview_kind,preview)
			ghost_model.position.y=0.25
			for mesh in ghost_model.find_children("*","MeshInstance3D",true,false):
				mesh.material_override=mesh.material_override.duplicate()
				mesh.material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				mesh.material_override.albedo_color.a=0.52
				mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	update_build_status()

func update_build_status():
	if not preview: return
	var problem=placement_error(selected_point) if has_point else ""
	preview.get_child(0).material_override=mat("#a8e1c0" if problem.is_empty() else "#ed7e79")
	if preview_kind<0: return
	if placement_label:
		placement_label.text=problem if not problem.is_empty() else ("Hier kannst du bauen." if gold>=BASE_STATS[preview_kind].cost else "Für diesen Turm fehlen noch Münzen.")
		placement_label.add_theme_color_override("font_color",Color("#a8e1c0" if problem.is_empty() else "#ffab98"))
	if placement_button: placement_button.disabled=not problem.is_empty() or gold<BASE_STATS[preview_kind].cost or paused or finished
	if is_instance_valid(ghost_model):
		for mesh in ghost_model.find_children("*","MeshInstance3D",true,false):
			mesh.material_override.albedo_color.a=0.52
	if has_point and range_disc:
		var radius=stats({"kind":preview_kind,"levels":[0,0,0]}).range
		range_disc.visible=true
		range_disc.position=selected_point+Vector3(0,0.34,0)
		range_disc.scale=Vector3(radius,1,radius)
		range_disc.material_override.albedo_color=Color(0.45,0.95,0.9,0.15) if problem.is_empty() else Color(1.0,0.35,0.32,0.15)

func move_build_preview(point):
	selected=-1
	has_point=true
	selected_point=Vector3(point.x,0,point.z)
	preview.visible=true
	preview.position=selected_point
	update_build_status()

func ground_from_screen(point):
	var origin=camera.project_ray_origin(point)
	var direction=camera.project_ray_normal(point)
	if absf(direction.y)<0.001: return Vector3(99,0,99)
	return origin+direction*((0.12-origin.y)/direction.y)

func tower_from_screen(point):
	for tower in towers:
		var top=camera.unproject_position(tower.root.position+Vector3(0,TOWER_HEIGHTS[tower.kind],0))
		var foot=camera.unproject_position(tower.root.position+Vector3(0,0.2,0))
		var bounds=Rect2(Vector2(top.x-32,minf(top.y,foot.y)-10),Vector2(64,absf(foot.y-top.y)+20))
		if bounds.has_point(point): return tower.pad
	return -1

func pointer_begin(point,id,_touch):
	if pointer_id!=-2 or paused or finished or overlay.visible: return false
	pointer_id=id
	pointer_start=point
	pointer_last=point
	pointer_dragged=false
	pointer_tower=-1
	if detail_scroll.get_global_rect().has_point(point):
		pointer_mode="scroll"
		pointer_scroll_start=detail_scroll.scroll_vertical
		return false
	if map_rect.has_point(point):
		pointer_tower=tower_from_screen(point) if preview_kind<0 else -1
		pointer_mode="tower" if pointer_tower>=0 else "build"
		if pointer_mode=="build": move_build_preview(ground_from_screen(point))
		return true
	pointer_id=-2
	pointer_mode=""
	return false

func pointer_move(point,id):
	if id!=pointer_id or pointer_mode.is_empty(): return false
	var distance=point.distance_to(pointer_start)
	if distance>12: pointer_dragged=true
	if pointer_mode in ["scroll","native_scroll"]:
		if pointer_dragged:
			suppress_click_until=Time.get_ticks_msec()+200
			if pointer_mode=="scroll": detail_scroll.scroll_vertical=pointer_scroll_start+roundi((pointer_start.y-point.y)/ui.scale.y)
		pointer_last=point
		return pointer_mode=="scroll" and pointer_dragged
	if camera_zoom>1.01 and preview_kind<0 and pointer_dragged and map_rect.has_point(point):
		pointer_mode="pan"
		var pixels=get_viewport().get_visible_rect().size.y/camera.size
		var delta=point-pointer_last
		camera_pan+=Vector2(-delta.x,delta.y)/pixels
		var limit=(camera_zoom-1.0)*7
		camera_pan=camera_pan.clamp(Vector2.ONE*-limit,Vector2.ONE*limit)
		has_point=false
		preview.visible=false
		layout_ui()
	elif pointer_mode=="build" and map_rect.has_point(point): move_build_preview(ground_from_screen(point))
	pointer_last=point
	return true

func pointer_end(point,id):
	if id!=pointer_id or pointer_mode.is_empty(): return false
	var mode=pointer_mode
	if mode in ["scroll","native_scroll"] and pointer_dragged: suppress_click_until=Time.get_ticks_msec()+200
	if mode=="tower" and not pointer_dragged:
		selected=pointer_tower
		has_point=false
		preview_kind=-1
		refresh_ui()
	elif mode=="build":
		if map_rect.has_point(point): move_build_preview(ground_from_screen(point))
		refresh_ui()
	elif mode=="pan": refresh_ui()
	pointer_id=-2
	pointer_mode=""
	return mode in ["tower","build","pan"]

func _input(event):
	if handle_camera_input(event):
		get_viewport().set_input_as_handled()
		return
	var handled=false
	if event is InputEventScreenTouch:
		handled=pointer_begin(event.position,event.index,true) if event.pressed else pointer_end(event.position,event.index)
	elif event is InputEventScreenDrag:
		handled=pointer_move(event.position,event.index)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.device!=-1:
		handled=pointer_begin(event.position,-1,false) if event.pressed else pointer_end(event.position,-1)
	elif event is InputEventMouseMotion and event.device!=-1:
		handled=pointer_move(event.position,-1)
	if handled: get_viewport().set_input_as_handled()

func is_boss_kind(kind):
	return kind in BOSS_TYPES or kind=="colossus_core" or kind=="boss"

func boss_kind_for(number,offset=0):
	return BOSS_TYPES[posmod((current_level-1)*2+(0 if number==6 else 1)+offset,BOSS_TYPES.size())]

func add_boss_features(enemy):
	if not is_boss_kind(enemy.kind): return
	enemy["brood_timer"]=4.0
	enemy["brood_count"]=0
	enemy["heal_timer"]=4.0
	if enemy.kind=="colossus": enemy.bar.material_override=mat("#d0aa72")
	elif enemy.kind=="colossus_core": enemy.body.scale=Vector3.ONE*1.18
	elif enemy.kind=="broodmother": enemy.body.scale=Vector3(1.8,1.55,1.9)

func update_boss_abilities(enemy,dt):
	if enemy.kind=="broodmother":
		enemy.brood_timer-=dt
		if enemy.brood_timer<=0 and enemy.brood_count<8:
			enemy.brood_timer+=6.0
			for i in range(2):
				var child=spawn_enemy("broodling")
				child.distance=clampf(enemy.distance+0.35+i*0.55,0,path_total-0.1)
				child.root.position=point_on_path(child.distance)
				enemy.brood_count+=1
			burst(enemy.root.position+Vector3(0,0.8,0),"#e9b5d7",5)
	elif enemy.kind=="heal_shaman":
		enemy.heal_timer-=dt
		if enemy.heal_timer<=0:
			enemy.heal_timer+=4.0
			for ally in enemies:
				if ally==enemy or ally.hp>=ally.max_hp: continue
				if ally.root.position.distance_to(enemy.root.position)>4.5: continue
				ally.hp=minf(ally.max_hp,ally.hp+ally.max_hp*0.08)
				ally.bar.scale.x=ally.hp/ally.max_hp
				var root=Node3D.new()
				actors.add_child(root)
				beam_segment(root,enemy.root.position+Vector3(0,2.4,0),ally.root.position+Vector3(0,1.0,0),0.045,"#9ce5ac",0.7)
				effects.append({"node":root,"mode":"healing","age":0.0,"life":0.4})
				glowing_sphere(actors,0.24,ally.root.position+Vector3(0,0.8,0),"#a6edb8",0.4)

func test_v060_bosses():
	reset_test_profile()
	clear_test_run()
	wave=12
	var tank_boss=spawn_enemy("colossus")
	tank_boss.distance=24
	tank_boss.root.position=point_on_path(24)
	var outer_hp=tank_boss.max_hp
	var outer_speed=tank_boss.speed
	var money_before=gold
	hit(tank_boss,100000,0)
	assert(enemies.size()==1 and enemies[0].kind=="colossus_core")
	assert(enemies[0].distance==24 and enemies[0].hp==enemies[0].max_hp)
	assert(enemies[0].hp<outer_hp and enemies[0].speed>outer_speed)
	assert(gold==money_before and killed==0)
	hit(enemies[0],100000,0)
	assert(gold==money_before+95 and killed==1,"colossus phases award one boss reward")
	clear_test_run()
	var mother=spawn_enemy("broodmother")
	mother.distance=22
	mother.root.position=point_on_path(22)
	mother.brood_timer=0
	update_special_enemy(mother,0.01)
	assert(enemies.filter(func(e): return e.kind=="broodling").size()==2)
	for child in enemies:
		if child==mother: continue
		assert(child.distance>=mother.distance and child.speed>mother.speed)
	for i in range(10): update_special_enemy(mother,6.1)
	assert(mother.brood_count==8 and enemies.size()==9,"broodmother releases small fast enemies with a bounded population")
	clear_test_run()
	var king=spawn_enemy("phantom_king")
	king.age=5.0
	update_special_enemy(king,0.01)
	assert(king.hidden and not target_visible(king))
	king.age=6.4
	update_special_enemy(king,0.01)
	assert(not king.hidden and target_visible(king))
	clear_test_run()
	var shaman=spawn_enemy("heal_shaman")
	shaman.root.position=Vector3.ZERO
	shaman.hp-=20
	var self_hp=shaman.hp
	var near=spawn_enemy("tank")
	near.root.position=Vector3(2,0,0)
	near.hp-=40
	var near_hp=near.hp
	var distant=spawn_enemy("tank")
	distant.root.position=Vector3(8,0,0)
	distant.hp-=40
	var distant_hp=distant.hp
	shaman.heal_timer=0
	update_special_enemy(shaman,0.01)
	assert(near.hp>near_hp and near.hp<=near.max_hp)
	assert(distant.hp==distant_hp and shaman.hp==self_hp,"shaman heals nearby allies, not distant units or itself")
	assert(effects.any(func(effect): return effect.mode=="healing"))
	for level in range(1,51):
		current_level=level
		for number in range(1,13):
			var composition=wave_composition(number)
			for kind in composition:
				if ENEMY_WAVES.has(kind): assert(number>=ENEMY_WAVES[kind],"monster types respect their wave gate")
			if number<=2: assert(composition.all(func(kind): return kind=="swift"),"first waves contain only the simple monster")
	assert(boss_kind_for(12)!=boss_kind_for(12,1))
	clear_test_run()
	reset_test_profile()
	print("PASS: four boss abilities, colossus phases and reward, brood spawns, king cloak, shaman radius and staggered roster")

func test_v060_controls():
	reset_test_profile()
	clear_test_run()
	configure_route()
	build_world()
	assert(ProjectSettings.get_setting("display/window/stretch/aspect")=="expand")
	for size in [Vector2(1440,900),Vector2(2000,900),Vector2(2200,900),Vector2(1440,1080)]:
		layout_ui(size)
		assert(is_equal_approx(side_panel.position.x+side_panel.size.x,size.x-26),"HUD follows right screen edge")
		assert(is_equal_approx(side_panel.position.y+side_panel.size.y,size.y-26))
		assert(bottom_panel.position.x+bottom_panel.size.x<side_panel.position.x)
	layout_ui()
	gold=240
	var initial_gold=gold
	assert(select_build_type(0))
	assert(towers.is_empty() and gold==initial_gold and is_instance_valid(ghost_model))
	var start=camera.unproject_position(Vector3(-4.5,0.12,-1))
	var destination=camera.unproject_position(Vector3(2.6,0.12,-0.5))
	assert(pointer_begin(start,1,true))
	assert(pointer_move(destination,1))
	assert(pointer_end(destination,1))
	assert(selected_point.distance_to(Vector3(2.6,0,-0.5))<0.01)
	assert(gold==initial_gold and towers.is_empty(),"moving a preview never spends coins")
	assert(confirm_build())
	assert(gold==initial_gold-90 and towers.size()==1)
	assert(select_build_type(1))
	move_build_preview(PATH[1])
	var coins=gold
	assert(not confirm_build() and gold==coins and towers.size()==1,"invalid terrain cannot be confirmed")
	cancel_build()
	clear_test_run()
	refresh_ui()
	layout_ui(Vector2(1440,900))
	await get_tree().process_frame
	await get_tree().process_frame
	layout_ui(Vector2(1440,900))
	await get_tree().process_frame
	assert(detail_scroll.vertical_scroll_mode==ScrollContainer.SCROLL_MODE_SHOW_NEVER)
	var area=detail_scroll.get_global_rect()
	var touch_from=area.position+Vector2(area.size.x*0.5,area.size.y*0.8)
	var touch_to=touch_from-Vector2(0,150)
	var touch=InputEventScreenTouch.new()
	touch.index=0
	touch.position=touch_from
	touch.pressed=true
	get_viewport().push_input(touch,true)
	await get_tree().process_frame
	var drag=InputEventScreenDrag.new()
	drag.index=0
	drag.position=touch_to
	drag.relative=Vector2(0,-150)
	get_viewport().push_input(drag,true)
	await get_tree().process_frame
	touch=InputEventScreenTouch.new()
	touch.index=0
	touch.position=touch_to
	touch.pressed=false
	get_viewport().push_input(touch,true)
	await get_tree().process_frame
	assert(detail_scroll.scroll_vertical>0,"touch swipe scrolls the tower list without using a scrollbar")
	assert(towers.is_empty() and gold==240 and preview_kind==-1,"swiping over buttons does not purchase or select a tower")
	assert(not detail_scroll.get_v_scroll_bar().visible)
	suppress_click_until=0
	music_enabled=true
	sound_on=false
	update_sound_pause()
	assert(music_player.playing and audio_voices.all(func(voice): return not voice.playing))
	music_enabled=false
	sound_on=true
	sync_music()
	play_sfx("laser")
	assert(not music_player.playing and audio_voices.any(func(voice): return voice.playing),"music and effects can be switched independently")
	music_enabled=true
	sound_on=false
	save_game()
	var preferences=JSON.parse_string(FileAccess.get_file_as_string(save_path))
	assert(preferences.music and not preferences.sound)
	music_enabled=false
	sound_on=true
	read_state()
	assert(music_enabled and not sound_on,"both audio preferences survive reload separately")
	music_enabled=false
	sync_music()
	clear_test_run()
	reset_test_profile()
	await test_height_fit()
	await test_result_dialogs()
	await test_readable_levels()
	print("PASS: responsive screen edges, movable confirmed construction, touch drag scrolling, no accidental purchases and independent audio preferences")

func capture_fullscreen():
	set_process(false)
	music_enabled=false
	sync_music()
	sound_on=false
	claimed=range(1,10)
	gold=1500
	var spots=protected_ground()
	choose_position(spots[0])
	build_tower(0)
	choose_position(spots[2])
	build_tower(5)
	select_build_type(6)
	move_build_preview(spots[1])
	for item in [["shell",13.0],["runner",17.0],["phantom",26.0],["regen",29.5]]:
		var enemy=spawn_enemy(item[0])
		enemy.distance=item[1]
		enemy.root.position=point_on_path(enemy.distance)
	toast("Vorschau ziehen · erst Platzieren baut die Rakete",7.0)
	await get_tree().process_frame
	await get_tree().process_frame
	layout_ui()
	if "--capture-insets" in OS.get_cmdline_user_args():
		var screen=get_viewport().get_visible_rect().size
		layout_ui(screen,Rect2(0,80,screen.x,screen.y-200))
	await get_tree().process_frame
	var logical=get_viewport().get_visible_rect().size
	assert(side_panel.get_global_rect().end.x<=logical.x and side_panel.get_global_rect().end.y<=logical.y,"sidebar fits actual viewport")
	assert(not detail_scroll.get_v_scroll_bar().visible)
	var snapshot=get_viewport().get_texture().get_image()
	snapshot.save_png("../tools/v061_%s_%dx%d.png" % ["insets" if "--capture-insets" in OS.get_cmdline_user_args() else "fullscreen",snapshot.get_width(),snapshot.get_height()])
	print("PASS rendered full canvas ",snapshot.get_size()," logical=",logical," right HUD edge=",side_panel.position.x+side_panel.size.x)
	get_tree().quit()

func capture_bosses():
	set_process(false)
	music_enabled=false
	sync_music()
	sound_on=false
	world.visible=false
	ui.visible=false
	camera.h_offset=0
	camera.v_offset=0
	camera.size=14.0
	camera.position=Vector3(0,8,18)
	camera.look_at(Vector3(0,1.7,0))
	box(actors,Vector3(22.5,0.2,6),Vector3(0,-0.05,0),"#24414c")
	var layer=CanvasLayer.new()
	add_child(layer)
	var frame=Control.new()
	layer.add_child(frame)
	frame.add_child(rect_control(label("VIER BOSSE · VIER HERAUSFORDERUNGEN",31,"#f6edd5",true),50,34,1320,55))
	frame.add_child(rect_control(label("Panzerung brechen · Brut bekämpfen · Tarnung erkennen · Heilung stoppen",19,"#acd9c2"),52,95,1320,40))
	var descriptions=["Schale bricht · Kern wird schneller","Setzt kleine, schnelle Gegner frei","Tarnt sich vorübergehend","Heilt Monster in seiner Nähe"]
	wave=12
	for i in range(4):
		var boss=spawn_enemy(BOSS_TYPES[i])
		boss.root.position=Vector3(-7.2+i*4.8,0,0)
		boss.body.rotation.y=PI
		boss.bar.position.y=3.45
		boss.bar_bg.position.y=3.45
		var anchor=camera.unproject_position(boss.root.position+Vector3(0,0,1.9))
		var title=label(BOSS_NAMES[BOSS_TYPES[i]].to_upper(),23,["#edc28e","#e4b7df","#a3c8ff","#b3efc1"][i],true)
		title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		frame.add_child(rect_control(title,anchor.x-185,anchor.y+15,370,44))
		var desc=label(descriptions[i],14,"#d3e2d9")
		desc.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		frame.add_child(rect_control(desc,anchor.x-200,anchor.y+60,400,40))
	frame.add_child(rect_control(label("FlyPix",18,"#8ba69f",true),36,844,200,30))
	frame.add_child(rect_control(label("ROCKET GARDEN · v0.6.0",16,"#8ba69f"),1100,844,310,30))
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("../deliverables/Rocket_Garden_v0.6.0_Bosse.png")
	get_tree().quit()

func test_height_fit():
	clear_test_run()
	refresh_ui()
	for size in [Vector2(1440,900),Vector2(2000,720),Vector2(2200,600),Vector2(1600,540)]:
		for inset in [0,48,100]:
			var safe=Rect2(Vector2(0,inset),Vector2(size.x,size.y-inset*2))
			layout_ui(size,safe)
			await get_tree().process_frame
			await get_tree().process_frame
			var panel=side_panel.get_global_rect()
			assert(panel.position.y>=safe.position.y,"sidebar top respects safe area")
			assert(panel.end.y<=safe.end.y+0.5,"sidebar bottom fits available height")
			assert(start_button.get_global_rect().end.y<=safe.end.y,"start button stays reachable")
			assert(detail_scroll.get_global_rect().size.y>180*ui.scale.y,"tower list keeps usable height")
			assert(panel.end.x<=size.x,"width stays inside screen")
			for action in [show_levels,show_research]:
				action.call()
				await get_tree().process_frame
				layout_overlay()
				await get_tree().process_frame
				var popup=overlay.get_child(0).get_global_rect()
				assert(popup.position.y>=safe.position.y and popup.end.y<=safe.end.y+0.5,"menus fit height too")
				close_menu()
	# Correct scaling of physical Android insets, plus stale rotation information.
	var normal=screen_safe_rect(Vector2(2100,900),Vector2(2520,1080),Rect2(0,60,2520,960))
	assert(normal.is_equal_approx(Rect2(0,50,2100,800)))
	assert(screen_safe_rect(Vector2(2100,900),Vector2(2520,1080),Rect2(0,0,1080,2520))==Rect2(0,0,2100,900))
	var actual=get_viewport().get_visible_rect().size
	layout_ui(actual,Rect2(0,actual.y*0.3,actual.x,actual.y*0.4))
	await get_tree().process_frame
	gold=240
	assert(select_build_type(0))
	var start=camera.unproject_position(Vector3(-4.5,0.12,-1))
	var destination=camera.unproject_position(Vector3(2.6,0.12,-0.5))
	assert(map_rect.has_point(start) and map_rect.has_point(destination))
	assert(pointer_begin(start,1,true) and pointer_move(destination,1) and pointer_end(destination,1))
	assert(selected_point.distance_to(Vector3(2.6,0,-0.5))<0.01,"camera and touch agree after UI height scaling")
	await get_tree().process_frame
	var confirm_point=placement_button.get_global_rect().get_center()
	assert(pointer_id==-2 and not placement_button.disabled)
	for down in [true,false]:
		var mouse=InputEventMouseButton.new()
		mouse.button_index=MOUSE_BUTTON_LEFT
		mouse.position=confirm_point
		mouse.pressed=down
		get_viewport().push_input(mouse,true)
		await get_tree().process_frame
	assert(towers.size()==1 and gold==150,"scaled confirmation button receives the click")
	cancel_build()
	clear_test_run()
	layout_ui()
	print("PASS: height fit at 900/720/600/540, inset changes, reachable start and tower list, level/research menus and scaled build gesture")

func test_result_dialogs():
	var original_level=current_level
	var original_reward=last_reward
	var original_wave=wave
	for size in [Vector2(1440,900),Vector2(2200,600),Vector2(1600,540)]:
		for sample in [[1,true,2],[4,true,2],[9,true,0],[49,true,2],[50,true,2],[1,false,0]]:
			layout_ui(size,Rect2(0,48,size.x,size.y-96))
			current_level=sample[0]
			last_reward=sample[2]
			wave=12 if sample[1] else 5
			show_end_screen(sample[1])
			for frame in range(5): await get_tree().process_frame
			var panel=overlay.get_child(0)
			var bounds=panel.get_global_rect()
			var primary=overlay.find_child("DialogPrimary",true,false)
			assert(bounds.position.y>=48 and bounds.end.y<=size.y-48,"result window stays inside safe height")
			assert(bounds.position.x>=0 and bounds.end.x<=size.x,"result window stays inside width")
			assert(bounds.encloses(primary.get_global_rect()),"next level button is fully inside result window")
			assert(primary.text==("Nächstes Level" if sample[1] and current_level<LEVEL_COUNT else "Level erneut spielen"))
			var body=overlay.find_child("DialogBody",true,false)
			assert(body.size.y>=84,"body is bounded separately from fixed actions")
	clear_overlay()
	overlay.visible=false
	menu_kind=""
	current_level=original_level
	last_reward=original_reward
	wave=original_wave
	layout_ui()
	print("PASS: bounded victory/replay/defeat dialogs at three heights, wrapped result text and reachable next-level button")

func test_readable_levels():
	var original_level=current_level
	var original_claimed=claimed.duplicate()
	for level in range(1,50):
		if not level in claimed: claimed.append(level)
	for size in [Vector2(1440,900),Vector2(2200,900),Vector2(1600,600)]:
		layout_ui(size)
		show_levels()
		for page in range(9):
			levels_page=page
			show_levels()
			for frame in range(5): await get_tree().process_frame
			var panel=overlay.get_child(0)
			var scroll=overlay.find_child("LevelScroll",true,false)
			var grid=overlay.find_child("LevelGrid",true,false)
			assert(panel.scale==Vector2.ONE,"level window is never shrunk to fit transient text")
			assert(is_equal_approx(panel.size.x,layout_canvas_size.x-64))
			assert(is_equal_approx(panel.size.y,layout_canvas_size.y-56))
			assert(panel.get_global_rect().end.y<=size.y,"large selector still fits height")
			assert(grid.get_child_count()==(2 if page==8 else 6))
			for card in grid.get_children():
				assert(card.get_theme_font_size("font_size")==30,"mission text is over twice the previous font size")
				assert(card.size.y<360,"wrapping settles instead of inflating the cards")
				assert(card.size.x>=370,"cards have enough width for readable text")
			assert(panel.get_global_rect().encloses(overlay.find_child("BackToGame",true,false).get_global_rect()))
			assert(scroll.size.y>=200)
			assert(overlay.find_child("PreviousPage",true,false).disabled==(page==0))
			assert(overlay.find_child("NextPage",true,false).disabled==(page==8))
	clear_overlay()
	overlay.visible=false
	menu_kind=""
	paused=false
	claimed=original_claimed
	current_level=original_level
	layout_ui()
	print("PASS: full-size readable level selector, 30-point cards, all nine pages and 50 missions, reachable page/back buttons without shrinking")

func handle_camera_input(event):
	if overlay.visible or paused or finished:
		map_touches.clear()
		pinching=false
		return false
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and map_rect.has_point(event.position):
		camera_zoom=clampf(camera_zoom*(1.12 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.12),1.0,2.4)
		if camera_zoom==1.0: camera_pan=Vector2.ZERO
		layout_ui()
		return true
	if event is InputEventScreenTouch:
		if event.pressed:
			if map_rect.has_point(event.position): map_touches[event.index]=event.position
			if map_touches.size()==2:
				var points=map_touches.values()
				pinch_distance=points[0].distance_to(points[1])
				pinch_zoom=camera_zoom
				pinching=true
				pointer_id=-2
				pointer_mode=""
				return true
		else:
			map_touches.erase(event.index)
			if pinching:
				if map_touches.is_empty(): pinching=false
				return true
	elif event is InputEventScreenDrag and map_touches.has(event.index):
		map_touches[event.index]=event.position
		if pinching:
			if map_touches.size()==2 and pinch_distance>10:
				var points=map_touches.values()
				camera_zoom=clampf(pinch_zoom*points[0].distance_to(points[1])/pinch_distance,1.0,2.4)
				if camera_zoom==1.0: camera_pan=Vector2.ZERO
				layout_ui()
			return true
	return false

func test_realism():
	clear_test_run()
	reset_test_profile()
	camera_zoom=1.0;camera_pan=Vector2.ZERO
	layout_ui()
	assert(visuals.static_meshes_before>500 and visuals.static_meshes_after<60,"static scenery is batched for rendering")
	for kind in range(7):
		var model=visuals.rocket(kind,actors)
		assert(not model.find_children("*","MeshInstance3D",true,false).is_empty())
		actors.remove_child(model);model.free()
	assert(visuals.rocket_templates.size()==7)
	var cylinder_check=visuals.lathe(actors,[Vector2(.4,0),Vector2(.4,1)],"#ffffff")
	var geometry=cylinder_check.mesh.surface_get_arrays(0)
	var vertices=geometry[Mesh.ARRAY_VERTEX];var normals=geometry[Mesh.ARRAY_NORMAL]
	for i in range(vertices.size()): assert(Vector3(vertices[i].x,0,vertices[i].z).normalized().dot(normals[i])>.98,"closed hull normals face outwards")
	cylinder_check.get_parent().remove_child(cylinder_check);cylinder_check.free()
	var points=[map_rect.get_center()-Vector2(70,0),map_rect.get_center()+Vector2(70,0)]
	for i in range(2):
		var touch=InputEventScreenTouch.new();touch.index=i;touch.position=points[i];touch.pressed=true
		_input(touch)
	var drag=InputEventScreenDrag.new();drag.index=1;drag.position=points[1]+Vector2(100,0)
	_input(drag)
	assert(camera_zoom>1.5 and gold==240 and towers.is_empty(),"pinch zoom does not purchase a tower")
	for i in range(2):
		var touch=InputEventScreenTouch.new();touch.index=i;touch.position=points[i];touch.pressed=false
		_input(touch)
	var origin=map_rect.get_center()
	assert(pointer_begin(origin,3,true))
	pointer_move(origin+Vector2(45,0),3)
	pointer_end(origin+Vector2(45,0),3)
	assert(camera_pan.x<0,"one-finger dragging pans a zoomed view")
	assert(select_build_type(0))
	var start=camera.unproject_position(Vector3(-4.5,.12,-1))
	var end=camera.unproject_position(Vector3(2.6,.12,-.5))
	assert(pointer_begin(start,4,true) and pointer_move(end,4) and pointer_end(end,4))
	assert(selected_point.distance_to(Vector3(2.6,0,-.5))<.01 and confirm_build(),"preview stays attached to terrain after camera movement")
	clear_test_run()
	camera_zoom=1.0;camera_pan=Vector2.ZERO;map_touches.clear();pinching=false
	layout_ui()
	var phantom=spawn_enemy("phantom")
	var other=spawn_enemy("phantom")
	update_special_enemy(phantom,4.3)
	assert(phantom.hidden and phantom.cloak_materials.all(func(m): return is_equal_approx(m.albedo_color.a,.18)))
	assert(other.cloak_materials.all(func(m): return is_equal_approx(m.albedo_color.a,1.0)),"one cloaked creature never changes another template instance")
	clear_test_run()
	visual_quality=0;visuals.configure_environment(scene_environment.environment,scene_sun)
	assert(not scene_sun.shadow_enabled and not scene_environment.environment.ssao_enabled)
	save_game()
	var saved=JSON.parse_string(FileAccess.get_file_as_string(save_path));assert(saved.graphics==0)
	visual_quality=1;read_state();assert(visual_quality==0)
	visual_quality=1;visuals.configure_environment(scene_environment.environment,scene_sun)
	assert(scene_sun.shadow_enabled and scene_environment.environment.ssao_enabled)
	reset_test_profile()
	print("PASS: realistic hull normals, seven cached launchers, scenery batches, pinch/pan placement, independent cloaked materials and persisted graphics modes")
