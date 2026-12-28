extends RefCounted
## Original realtime 3D art. Gameplay lives in main.gd.
var g
var textures={}
var rocket_templates={}
var creature_templates={}
var static_meshes_before=0
var static_meshes_after=0
var pine_material
var grass_material
var rock_cache={}
var weather_time=0.0
var lava_material

func _init(game):
	g=game

func tex(name):
	if not textures.has(name): textures[name]=load("res://visuals/textures/%s.png" % name)
	return textures[name]

func surface(color,family="metal",metallic=0.0,roughness=0.85,scale=1.0):
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(color)
	m.metallic=metallic
	m.roughness=roughness
	if not family.is_empty():
		m.roughness_texture=tex(family+"_rough")
		m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if not family.is_empty():
		m.albedo_texture=tex(family)
		m.normal_enabled=true
		m.normal_texture=tex(family+"_normal")
		m.normal_scale=0.65 if family=="metal" else 0.9
		m.uv1_scale=Vector3.ONE*scale
		m.uv1_triplanar=true
		m.uv1_world_triplanar=true
	m.set_meta("family",family)
	return m

func solid(parent,mesh,material,pos=Vector3.ZERO):
	return g.mesh_node(parent,mesh,material,pos)

func cube(parent,size,pos,color="#aeb7b8",family="metal",metallic=0.35):
	var mesh=BoxMesh.new()
	mesh.size=size
	return solid(parent,mesh,surface(color,family,metallic,0.65 if metallic>0.1 else 0.93),pos)

func ball(parent,radius,pos,color,stretch=Vector3.ONE,family="chitin"):
	var mesh=SphereMesh.new()
	mesh.radius=radius
	mesh.height=radius*2
	mesh.radial_segments=24
	mesh.rings=12
	var node=solid(parent,mesh,surface(color,family,0.04,0.58 if family=="chitin" else 0.9),pos)
	node.scale=stretch
	return node

func tube(parent,radius,height,pos,color="#b8c2c6",top=-1.0,family="metal",metallic=0.55):
	var mesh=CylinderMesh.new()
	mesh.bottom_radius=radius
	mesh.top_radius=radius if top<0 else top
	mesh.height=height
	mesh.radial_segments=32 if radius>0.20 else 12
	return solid(parent,mesh,surface(color,family,metallic,0.4 if metallic>0.5 else 0.82),pos)

func strut(parent,a,b,radius,color="#65747a",family="metal"):
	var node=tube(parent,radius,a.distance_to(b),(a+b)*0.5,color,-1,family)
	node.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
	return node

func ring(parent,radius,y,color="#6e777b",thickness=0.018):
	var mesh=TorusMesh.new()
	mesh.inner_radius=radius-thickness
	mesh.outer_radius=radius+thickness
	mesh.rings=36
	mesh.ring_segments=5
	return solid(parent,mesh,surface(color,"metal",0.7,0.42),Vector3(0,y,0))

func lathe(parent,profile,color="#e2e4df",family="metal",metallic=0.3):
	var mesh=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(0)
	var segments=40
	for j in range(profile.size()-1):
		for i in range(segments):
			var a=TAU*i/segments
			var b=TAU*(i+1)/segments
			var p=profile[j]
			var q=profile[j+1]
			var verts=[Vector3(sin(a)*p.x,p.y,cos(a)*p.x),Vector3(sin(b)*p.x,p.y,cos(b)*p.x),Vector3(sin(b)*q.x,q.y,cos(b)*q.x),Vector3(sin(a)*p.x,p.y,cos(a)*p.x),Vector3(sin(b)*q.x,q.y,cos(b)*q.x),Vector3(sin(a)*q.x,q.y,cos(a)*q.x)]
			for vertex_index in [0,2,1,3,5,4]: mesh.add_vertex(verts[vertex_index])
	mesh.generate_normals()
	return solid(parent,mesh.commit(),surface(color,family,metallic,0.38 if metallic>0.5 else 0.68))

func triangle(parent,points,color,family="metal"):
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in points: tool.add_vertex(v)
	tool.generate_normals()
	var m=surface(color,family,0.3,0.62)
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	return solid(parent,tool.commit(),m)

func badge(parent,text,pos,color="#25333a",size=0.003):
	var node=Label3D.new()
	node.text=text
	node.font=g.font_bold
	node.font_size=42
	node.pixel_size=size
	node.modulate=Color(color)
	node.outline_size=0
	node.position=pos
	parent.add_child(node)
	return node

func material_key(m):
	if not m is StandardMaterial3D: return ""
	return str([m.albedo_color,m.metallic,m.roughness,m.albedo_texture,m.normal_texture,m.uv1_scale,m.uv1_triplanar,m.uv1_world_triplanar,m.transparency,m.shading_mode,m.emission_enabled,m.emission,m.cull_mode,m.billboard_mode])

func bake(root,skip=[]):
	# Merge by material. Moving subtrees, transparent effects and text stay independent.
	var groups={}
	var nodes=root.find_children("*","MeshInstance3D",true,false)
	for node in nodes:
		var excluded=false
		for item in skip:
			if item==node or item.is_ancestor_of(node): excluded=true;break
		if excluded or not node.visible or node.mesh==null: continue
		var material=node.material_override
		var key=material_key(material)
		if key.is_empty() or not material.transparency in [BaseMaterial3D.TRANSPARENCY_DISABLED,BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR] or material.billboard_mode!=BaseMaterial3D.BILLBOARD_DISABLED: continue
		if not groups.has(key): groups[key]={"nodes":[],"material":material}
		groups[key].nodes.append(node)
	var before=0
	var after=0
	for group in groups.values():
		if group.nodes.size()<2: continue
		var builder=SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		for node in group.nodes:
			var relative=root.global_transform.affine_inverse()*node.global_transform
			for i in range(node.mesh.get_surface_count()): builder.append_from(node.mesh,i,relative)
		var merged=solid(root,builder.commit(),group.material)
		merged.name="MaterialBatch"
		merged.cast_shadow=group.nodes[0].cast_shadow
		before+=group.nodes.size()
		after+=1
		for node in group.nodes:
			node.get_parent().remove_child(node)
			node.free()
	return Vector2i(before,after)

func configure_environment(environment,sun):
	var cold=g.biome_id() in [4,5]
	var volcanic=g.biome_id()==6
	var material=ProceduralSkyMaterial.new()
	material.sky_top_color=Color("#142238" if g.biome_id()==5 else "#384e63")
	material.sky_horizon_color=Color("#182b42" if g.biome_id()==5 else "#9aa5a4")
	material.ground_bottom_color=Color("#17212b")
	material.ground_horizon_color=material.sky_horizon_color
	material.sky_curve=0.22
	var sky=Sky.new()
	sky.sky_material=material
	sky.radiance_size=Sky.RADIANCE_SIZE_128
	environment.sky=sky
	environment.background_mode=Environment.BG_SKY
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	environment.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	environment.ambient_light_color=Color("#b2c9dc")
	environment.ambient_light_energy=0.37
	environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure=0.95
	environment.fog_enabled=true
	environment.fog_light_color=Color("#415972" if cold else ("#675244" if volcanic else "#76847f"))
	environment.fog_density=0.0015
	environment.fog_sky_affect=0.15
	environment.ssao_enabled=g.visual_quality>0
	environment.ssao_radius=0.6
	environment.ssao_intensity=1.25
	environment.ssao_power=1.3
	environment.glow_enabled=g.visual_quality>0
	environment.glow_intensity=0.6
	environment.glow_bloom=0.12
	sun.rotation_degrees=Vector3(-36,-36,0)
	sun.light_color=Color("#c2d9ed" if cold else "#ffddb1")
	sun.light_energy=1.42 if not volcanic else 1.20
	sun.shadow_enabled=g.visual_quality>0
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=70
	sun.directional_shadow_blend_splits=true
	sun.shadow_blur=1.5
	if volcanic:
		material.sky_top_color=Color("#19232f")
		material.sky_horizon_color=Color("#56545a")
		environment.ambient_light_energy=.30
		environment.fog_density=.003
		sun.light_energy=.94
	elif g.biome_id()==5:
		material.sky_top_color=Color("#02040a")
		material.sky_horizon_color=Color("#070d17")
		environment.fog_enabled=false
		environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		environment.ambient_light_color=Color("#798caa")
		environment.ambient_light_energy=.32
	g.get_viewport().msaa_3d=Viewport.MSAA_2X if g.visual_quality>0 else Viewport.MSAA_DISABLED

func ground():
	var biome=g.biome_id()
	var family=["grass","sand","sand","snow","stone","stone"][biome-1]
	var tint=["#8a957d","#b0b7a3","#bbaa91","#e4edf0","#9aa1af","#6d6864"][biome-1]
	var mat=surface(tint,family,0.0,0.98,0.65)
	var noise=FastNoiseLite.new()
	noise.seed=770+biome
	noise.frequency=0.13
	noise.fractal_octaves=4
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	var craters=[]
	if biome==5:
		for sample in [[Vector2(-10.6,-.5),1.3],[Vector2(-10.5,5.4),1.4],[Vector2(-1.7,-6.4),1.1],[Vector2(7.2,-6.5),1.3],[Vector2(-1.3,6.5),1.15]]:
			if g.feature_allowed(Vector3(sample[0].x,0,sample[0].y),sample[1]): craters.append(sample)
	var step=0.4 if biome==5 else 0.8
	var size=Vector2i(200,144) if biome==5 else Vector2i(100,72)
	mat.vertex_color_use_as_albedo=true
	for z in range(size.y):
		for x in range(size.x):
			var a=Vector2((x-size.x*0.5)*step,(z-size.y*0.5)*step)
			for p in [a,a+Vector2(step,0),a+Vector2(step,step),a,a+Vector2(step,step),a+Vector2(0,step)]:
				var edge=maxf(maxf(absf(p.x)-14.0,absf(p.y)-8.6),0.0)
				var wave=noise.get_noise_2d(p.x,p.y)
				var height=0.04+wave*0.025+minf(edge*0.17,4.0)*(0.4+wave*1.1)
				var shade=1.0
				for hole in craters:
					var d=p.distance_to(hole[0])/hole[1]
					if d<1.3:
						height-=.30*pow(maxf(0,1.0-d*d),1.3)
						height+=.12*exp(-pow((d-1.0)/.18,2))
						shade=minf(shade,.68+minf(1,d)*.32)
				tool.set_color(Color(shade,shade,shade))
				tool.add_vertex(Vector3(p.x,height,p.y))
	tool.generate_normals()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	solid(g.world,tool.commit(),mat)
	# Large eroded ridges sit beyond the usable ground, never over saved towers.
	for i in range(11):
		var pos=Vector3(-34+i*6.8,-1.3,-17-absf(sin(i*2.7))*6)
		rock(g.world,pos,2.2+fmod(i*1.7,3),Vector3(1.7,1.3+fmod(i*.23,1.3),1.2))
	for i in range(5):
		rock(g.world,Vector3(-20-i*3,-0.5,2-i*6),2.0+i*.25,Vector3(1.4,1.4,1.0))

func road():
	var color=["#b9aa89","#c4b598","#b89b7c","#9ca8aa","#8a8e94","#9d9688"][g.biome_id()-1]
	var m=surface(color,"soil",0,0.97,1.0)
	m.albedo_texture=tex("track")
	m.uv1_triplanar=false
	m.uv1_world_triplanar=false
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold=.4
	for i in range(g.PATH.size()-1):
		var a=g.PATH[i]
		var b=g.PATH[i+1]
		var mesh=PlaneMesh.new()
		mesh.size=Vector2(1.72,a.distance_to(b)+1.42)
		var local_material=m.duplicate()
		local_material.uv1_scale=Vector3(1,a.distance_to(b)/2.8,1)
		var node=solid(g.world,mesh,local_material,(a+b)*.5+Vector3(0,.086+i*.001,0))
		node.rotation.y=atan2(b.x-a.x,b.z-a.z)
		var length=a.distance_to(b)
		for j in range(int(length/1.1)):
			var pos=a.lerp(b,(j+.5)*1.1/length)
			for side in [-1,1]:
				var normal=(b-a).normalized().cross(Vector3.UP)*side
				var stone=cube(g.world,Vector3(.17,.05,.22),pos+normal*.77+Vector3(0,.10,0),"#8b8b7c","stone",0)
				stone.rotation.y=i*.4+j*.7
		# Small amber route beacons, with physical supports rather than candy stripes.
		for j in range(maxi(1,int(length/4))):
			var pos=a.lerp(b,(j+.4)/maxf(1,int(length/4)))+(b-a).normalized().cross(Vector3.UP)*1.0
			tube(g.world,.035,.28,pos+Vector3(0,.18,0),"#687276")
			g.glowing_sphere(g.world,.04,pos+Vector3(0,.34,0),"#ffc27b")

func grass():
	if not g.biome_id() in [1,2,4]: return
	var material=surface("#a4ae83" if g.biome_id()!=4 else "#8f9a94","grass",0,0.98)
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(5):
		var angle=TAU*i/5
		var side=Vector3(cos(angle),0,sin(angle))*.035
		var tip=Vector3(sin(angle)*.06,.22+i%3*.04,cos(angle)*.06)
		for v in [-side,side,tip]: tool.add_vertex(v)
	tool.generate_normals()
	var mesh=tool.commit()
	var rng=RandomNumberGenerator.new()
	rng.seed=7070+g.current_level
	var places=[]
	for i in range(2200 if g.visual_quality>0 else 900):
		var pos=Vector3(rng.randf_range(-18,18),.06,rng.randf_range(-10,12))
		var distance=100.0
		for j in range(g.PATH.size()-1): distance=minf(distance,Geometry3D.get_closest_point_to_segment(pos,g.PATH[j],g.PATH[j+1]).distance_to(pos))
		if distance<1.0: continue
		var blocked=false
		for block in g.terrain_blocks:
			if Geometry3D.get_closest_point_to_segment(pos,block.a,block.b).distance_to(pos)<block.radius:
				blocked=true;break
		if blocked: continue
		if g.biome_id()==2 and rng.randf()>.35: continue
		var transform=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.6,1.5)),pos)
		places.append(transform)
	var instances=MultiMesh.new()
	instances.transform_format=MultiMesh.TRANSFORM_3D
	instances.mesh=mesh
	instances.instance_count=places.size()
	for i in range(places.size()): instances.set_instance_transform(i,places[i])
	var node=MultiMeshInstance3D.new()
	node.multimesh=instances
	node.material_override=material
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.world.add_child(node)

func rock(parent,pos,radius,stretch=Vector3.ONE):
	var mesh=SphereMesh.new()
	mesh.radius=radius
	mesh.height=radius*2
	mesh.radial_segments=16
	mesh.rings=9
	var arrays=mesh.surface_get_arrays(0)
	var vertices=arrays[Mesh.ARRAY_VERTEX]
	var noise=FastNoiseLite.new()
	noise.seed=904+int(absf(pos.x*3+pos.z*7))%19
	noise.frequency=2.7/maxf(radius,.1)
	for i in range(vertices.size()):
		var v=vertices[i]
		v*=1.0+noise.get_noise_3dv(v)*.23
		v.y=maxf(v.y,-radius*.55)
		vertices[i]=v
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=null
	var raw=ArrayMesh.new()
	raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var surface_tool=SurfaceTool.new()
	surface_tool.create_from(raw,0)
	surface_tool.generate_normals()
	var color=["#9b9e8e","#a6aaa2","#aa7960","#b4c3c4","#898e9c","#68686a"][g.biome_id()-1]
	var node=solid(parent,surface_tool.commit(),surface(color,"stone",0,0.96,.6),pos+Vector3(0,radius*.48,0))
	node.scale=stretch
	node.rotation.y=pos.x*.19+pos.z*.11
	return node

func tree(pos,height,snow=false,palm=false):
	var root=Node3D.new()
	root.position=pos
	g.world.add_child(root)
	var rng=RandomNumberGenerator.new()
	rng.seed=int(absf(pos.x*713+pos.z*917))+27
	var h=height*1.35
	var trunk=tube(root,.11,h*.84,Vector3(0,h*.42,0),"#625949",.045,"soil",0)
	trunk.rotation.z=.06
	if snow:
		if pine_material==null:
			pine_material=StandardMaterial3D.new()
			pine_material.albedo_texture=tex("conifer")
			pine_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			pine_material.alpha_scissor_threshold=.4
			pine_material.cull_mode=BaseMaterial3D.CULL_DISABLED
			pine_material.roughness=1
		for i in range(4):
			var mesh=QuadMesh.new();mesh.size=Vector2(h*.86,h*1.12)
			var branches=solid(root,mesh,pine_material,Vector3(0,h*.63,0))
			branches.rotation.y=i*PI/4+pos.x*.1
	elif palm:
		for j in range(9):
			var a=TAU*j/9
			var mid=Vector3(cos(a)*.52,h+.17,sin(a)*.52)
			var tip=Vector3(cos(a)*1.12,h-.25,sin(a)*1.12)
			var side=Vector3(-sin(a),0,cos(a))*.18
			triangle(root,[Vector3(0,h,0),mid+side,tip,Vector3(0,h,0),tip,mid-side],"#617657","grass")
			for k in range(6):
				var c=mid.lerp(tip,float(k)/6)
				triangle(root,[c-side*.8,c+side*.8,c+(tip-mid)*.25-Vector3(0,.12,0)],"#597451","grass")
	else:
		if grass_material==null:
			grass_material=StandardMaterial3D.new()
			grass_material.albedo_texture=tex("leaves")
			grass_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			grass_material.alpha_scissor_threshold=.4
			grass_material.cull_mode=BaseMaterial3D.CULL_DISABLED
			grass_material.roughness=1
			grass_material.backlight_enabled=true
			grass_material.backlight=Color("#121a0c")
			grass_material.albedo_color=Color("#8ca36e")
		for i in range(5):
			var a=TAU*i/5+.3
			var tip=Vector3(sin(a)*.5,h*(.65+i%2*.12),cos(a)*.5)
			strut(root,Vector3(0,h*.4,0),tip,.035,"#665d49","soil")
		for i in range(15):
			var a=rng.randf()*TAU
			var r=rng.randf_range(.15,.55)
			var mesh=QuadMesh.new()
			mesh.size=Vector2(1.4,1.3)*rng.randf_range(.7,1.15)
			var leaves=solid(root,mesh,grass_material,Vector3(cos(a)*r,h*(.66+rng.randf()*.3),sin(a)*r))
			leaves.rotation=Vector3(rng.randf_range(-.8,.8),a,rng.randf_range(-.5,.5))
	return root

func station(pos,kind):
	var root=Node3D.new()
	root.position=pos
	g.world.add_child(root)
	cube(root,Vector3(2.4,.15,2.0),Vector3(0,.12,0),"#9c9b8e","concrete",0)
	cube(root,Vector3(1.55,.9,1.25),Vector3(0,.62,0),"#89959b")
	cube(root,Vector3(1.67,.1,1.35),Vector3(0,1.12,0),"#515d62")
	cube(root,Vector3(1.2,.22,.025),Vector3(0,.86,.64),"#1b303a","",.6)
	cube(root,Vector3(.32,.68,.035),Vector3(-.44,.55,.65),"#36454b")
	for i in range(6): cube(root,Vector3(.035,.2,.04),Vector3(-.5+i*.2,.86,.66),"#657a83")
	for j in range(6): cube(root,Vector3(.035,.38,.04),Vector3(.80,.58,-.45+j*.16),"#56636b")
	for i in range(2):
		cube(root,Vector3(.40,.39,.42),Vector3(-.75+i*.55,.36,.83),"#747965")
		for x in [-1,1]: cube(root,Vector3(.025,.35,.44),Vector3(-.75+i*.55+x*.14,.38,.83),"#3f4a45")
	tube(root,.025,1.6,Vector3(.8,1.18,0),"#bec6c4")
	var dish=ball(root,.3,Vector3(.8,2.01,0),"#c4c7bb",Vector3(1,.18,1),"metal")
	dish.rotation.z=.5
	strut(root,Vector3(.8,2.01,0),Vector3(.72,2.25,0),.015)
	g.glowing_sphere(root,.035,Vector3(.8,2.33,0),"#e39e71")
	badge(root,"AUX / 0%d" % g.biome_id(),Vector3(.20,.39,.659),"#ccd0bc",.002)

func gate():
	var root=Node3D.new()
	root.position=g.PATH[0]+Vector3(.3,0,0)
	g.world.add_child(root)
	for z in [-1,1]:
		cube(root,Vector3(.55,2.35,.42),Vector3(0,1.08,z*1.08),"#626b6d","concrete",0)
		cube(root,Vector3(.58,.14,.47),Vector3(0,2.27,z*1.08),"#38454b")
		for j in range(4): cube(root,Vector3(.06,.12,.19),Vector3(.30,.5+j*.35,z*1.09),"#c9a653")
		g.glowing_sphere(root,.06,Vector3(.32,1.85,z*1.08),"#e48b65")
	cube(root,Vector3(.55,.28,2.65),Vector3(0,2.38,0),"#4c575c")
	# Tensioned wire fence on either side of the containment checkpoint.
	for z in [-1,1]:
		for j in range(3):
			var zz=z*(1.55+j*.62)
			strut(root,Vector3(0,.1,zz),Vector3(0,1.30,zz),.025)
		for y in [.3,.7,1.1]: strut(root,Vector3(0,y,z*1.3),Vector3(0,y,z*3),.012)

func base():
	var root=Node3D.new()
	root.position=g.PATH[-1]+Vector3(-.2,0,0)
	g.world.add_child(root)
	tube(root,1.1,.22,Vector3(0,.15,0),"#91958c",-1,"concrete",0)
	cube(root,Vector3(1.55,.85,1.4),Vector3(0,.69,0),"#788993")
	for x in [-1,1]:
		cube(root,Vector3(.15,1.1,1.55),Vector3(x*.78,.7,0),"#495c65")
		cube(root,Vector3(.10,.07,1.58),Vector3(x*.78,1.26,0),"#d0b078")
	var dome=ball(root,.69,Vector3(0,1.16,0),"#6e8995",Vector3(1,.65,1),"metal")
	for j in range(6):
		var a=TAU*j/6
		strut(root,Vector3(sin(a)*.67,1.21,cos(a)*.67),Vector3(0,1.63,0),.018,"#b9c9cc")
	cube(root,Vector3(.5,.60,.05),Vector3(0,.6,.73),"#24343d")
	cube(root,Vector3(.7,.12,.04),Vector3(0,.99,.73),"#7aa7b5","",0.2)
	for i in range(3): cube(root,Vector3(.15,.1,.04),Vector3(-.25+i*.25,.99,.758),"#9bc7c9","",0.1)
	strut(root,Vector3(.8,.3,0),Vector3(.8,2.25,0),.025)
	g.glowing_sphere(root,.045,Vector3(.8,2.3,0),"#a3d8d0")
	badge(root,"CONTROL",Vector3(0,.8,.763),"#c2d0cb",.0025)

func tower_pad(root,kind):
	tube(root,.83,.15,Vector3(0,.29,0),"#a1a39b",-1,"concrete",0)
	tube(root,.70,.08,Vector3(0,.40,0),"#53616a")
	for i in range(12):
		var a=TAU*i/12
		var warning=cube(root,Vector3(.16,.015,.15),Vector3(sin(a)*.73,.377,cos(a)*.73),"#c1a55f" if i%2==0 else "#303d42","",0)
		warning.rotation.y=a
	for x in [-1,1]:
		cube(root,Vector3(.10,.16,1.1),Vector3(x*.42,.47,0),"#2f3c43")
		cube(root,Vector3(.15,.14,.13),Vector3(x*.65,.37,.45),"#bec3b4")
	# Low umbilical mast and diagonal bracing.
	var x=-.66
	for z in [-.20,.20]: strut(root,Vector3(x,.45,z),Vector3(x,1.45,z),.025)
	for i in range(3):
		var y=.5+i*.29
		strut(root,Vector3(x,y,-.20),Vector3(x,y+.28,.20),.018)
	strut(root,Vector3(x,1.45,.20),Vector3(-.3,1.45,.20),.025,"#c3ab76")
	bake_colored(root,"metal")
	bake_colored(root,"")
	bake(root)

func nozzle(parent,pos,radius):
	var bell=Node3D.new()
	bell.position=pos
	parent.add_child(bell)
	lathe(bell,[Vector2(radius*.55,.20),Vector2(radius*.43,.14),Vector2(radius*.65,.04),Vector2(radius,0)],"#485258","metal",.8)
	tube(bell,radius*.81,.008,Vector3(0,.004,0),"#151d22",-1,"",0)

func engines(parent,pos,count,radius):
	for i in range(count):
		var angle=TAU*i/maxi(1,count-1)
		var offset=Vector3.ZERO if i==count-1 else Vector3(cos(angle)*radius,0,sin(angle)*radius)
		nozzle(parent,pos+offset,.058 if count>6 else .10)

func rocket(kind,parent):
	if rocket_templates.has(kind):
		var instance=rocket_templates[kind].instantiate()
		parent.add_child(instance)
		return instance
	var root=Node3D.new()
	root.name="Launcher"
	parent.add_child(root)
	var white="#f0f0e8"
	var carbon="#293139"
	if kind==0:
		lathe(root,[Vector2(.31,.38),Vector2(.31,1.35),Vector2(.24,1.42),Vector2(.24,1.97),Vector2(.15,2.10),Vector2(.15,2.40),Vector2(.075,2.51),Vector2(.055,2.74),Vector2(0,2.91)],white)
		for y in [.55,1.3,1.45,1.95]: tube(root,.315 if y<1.4 else .245,.12,Vector3(0,y,0),carbon)
		for i in range(4):
			var a=TAU*i/4
			var stripe=cube(root,Vector3(.12,.52,.025),Vector3(sin(a)*.306,.94,cos(a)*.306),carbon)
			stripe.rotation.y=a
			triangle(root,[Vector3(sin(a)*.29,.43,cos(a)*.29),Vector3(sin(a)*.48,.43,cos(a)*.48),Vector3(sin(a)*.31,.84,cos(a)*.31)],"#bec5c4")
		engines(root,Vector3(0,.30,0),5,.18)
		badge(root,"SATURN",Vector3(0,1.70,.249),carbon,.0024)
	elif kind==1:
		lathe(root,[Vector2(.33,.4),Vector2(.33,1.92),Vector2(.37,2.12),Vector2(.37,2.48),Vector2(.30,2.69),Vector2(.12,2.91),Vector2(0,2.98)],white)
		tube(root,.337,.13,Vector3(0,1.90,0),"#50788d")
		for x in [-1,1]:
			var booster=Node3D.new();booster.position.x=x*.53;root.add_child(booster)
			lathe(booster,[Vector2(.19,.38),Vector2(.19,1.88),Vector2(.17,2.08),Vector2(.06,2.28),Vector2(0,2.34)],white)
			for y in [.52,1.55]: tube(booster,.195,.055,Vector3(0,y,0),"#9eaaa9")
			nozzle(booster,Vector3(0,.24,0),.14)
			strut(root,Vector3(x*.28,.68,0),Vector3(x*.54,.68,0),.055)
		engines(root,Vector3(0,.25,0),1,0)
		badge(root,"ARIANE 5",Vector3(0,2.32,.376),"#436f8a",.0023)
	elif kind==2:
		lathe(root,[Vector2(.30,.42),Vector2(.30,2.02),Vector2(.27,2.30),Vector2(.12,2.59),Vector2(0,2.66)],"#b38557","soil",0)
		for x in [-1,1]:
			var booster=Node3D.new();booster.position=Vector3(x*.48,0,.03);root.add_child(booster)
			lathe(booster,[Vector2(.135,.30),Vector2(.135,2.05),Vector2(.10,2.27),Vector2(0,2.43)],white)
			for y in [.5,.9,1.3,1.7]: ring(booster,.14,y,"#939b9a",.007)
			nozzle(booster,Vector3(0,.18,0),.12)
		var ship=Node3D.new();ship.position=Vector3(0,0,.49);root.add_child(ship)
		var fuselage=lathe(ship,[Vector2(.16,.45),Vector2(.23,.89),Vector2(.22,1.72),Vector2(.16,2.13),Vector2(.06,2.40),Vector2(0,2.49)],white)
		fuselage.scale=Vector3(.84,1,1.04)
		for x in [-1,1]:
			triangle(ship,[Vector3(x*.14,.65,.0),Vector3(x*.80,.60,.02),Vector3(x*.18,1.63,.02)],white)
			triangle(ship,[Vector3(x*.13,.60,.07),Vector3(x*.77,.60,.07),Vector3(x*.16,1.58,.07)],carbon)
		cube(ship,Vector3(.27,.16,.025),Vector3(0,1.98,.17),"#243e4d","",.6)
		triangle(ship,[Vector3(0,.60,.12),Vector3(0,.59,.56),Vector3(0,1.23,.13)],white)
		engines(ship,Vector3(0,.35,0),3,.1)
	elif kind in [3,4,5]:
		g.new_rocket_model(kind,root)
		# Structural welds, cable raceways and real engine bells add a second scale of detail.
		for y in [.88,1.12,1.44,1.75,2.01]:
			ring(root,.254 if kind in [3,5] else .375,y,"#a8b0ad",.006)
		strut(root,Vector3(.20,.6,.15),Vector3(.20,2.15,.15),.015,"#9aa4a5")
		if kind==5:
			for x in [-.57,.57]:
				for y in [.9,1.4,1.9]:
					var weld=ring(root,.25,y,"#a8b0ad",.006);weld.position.x=x
				for z in [-1,1]:
					for row in range(3): cube(root,Vector3(.13,.018,.13),Vector3(x,2.16+row*.055,z*.255),carbon)
	else:
		lathe(root,[Vector2(.40,.39),Vector2(.43,.58),Vector2(.43,2.48),Vector2(.40,2.80),Vector2(.30,3.10),Vector2(.16,3.39),Vector2(.02,3.62),Vector2(0,3.66)],"#c8d0d2","metal",.85)
		for y in [.65,.89,1.13,1.37,1.61,1.85,2.09,2.33,2.57]: ring(root,.433,y,"#738088",.007)
		var shell=SurfaceTool.new();shell.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(16):
			var a=deg_to_rad(-55+i*6.875);var b=deg_to_rad(-55+(i+1)*6.875)
			var pa=Vector3(sin(a)*.441,0,cos(a)*.441);var pb=Vector3(sin(b)*.441,0,cos(b)*.441)
			for v in [pa+Vector3(0,.61,0),pb+Vector3(0,.61,0),pb+Vector3(0,2.54,0),pa+Vector3(0,.61,0),pb+Vector3(0,2.54,0),pa+Vector3(0,2.54,0)]: shell.add_vertex(v)
		shell.generate_normals()
		var shield=solid(root,shell.commit(),surface("#657078","tiles",.1,.96,2.8));shield.rotation.y=.42
		for x in [-1,1]:
			triangle(root,[Vector3(x*.40,.65,.01),Vector3(x*.77,.51,.04),Vector3(x*.43,1.58,.01)],"#909fa6")
			triangle(root,[Vector3(x*.37,2.72,.01),Vector3(x*.62,2.43,.04),Vector3(x*.34,3.15,.01)],"#909fa6")
		engines(root,Vector3(0,.25,0),6,.22)
		badge(root,"STARSHIP",Vector3(-.06,1.78,-.435),"#22323a",.0028).rotation.y=PI
	for mesh in root.find_children("*","MeshInstance3D",true,false):
		var m=mesh.material_override
		if m is StandardMaterial3D and not m.emission_enabled and m.albedo_texture==null:
			mesh.material_override=surface(m.albedo_color,"metal",.3,.65)
	# Narrow service pipes, a structural bottom ring and rivets are visible at close range.
	for x in [-1,1]: strut(root,Vector3(x*.24,.65,.11),Vector3(x*.24,1.81,.11),.014,"#879398")
	for i in range(12):
		var a=TAU*i/12
		ball(root,.016,Vector3(sin(a)*.32,.58,cos(a)*.32),"#9badaf",Vector3.ONE,"metal")
	bake_colored(root,"metal",[],0)
	bake_colored(root,"metal",[],1)
	bake(root)
	for mesh in root.find_children("*","MeshInstance3D",true,false):
		mesh.material_override.uv1_world_triplanar=false
	for child in root.find_children("*","Node",true,false): child.owner=root
	var scene=PackedScene.new();scene.pack(root);rocket_templates[kind]=scene
	return root

func creature(enemy):
	var kind=enemy.kind
	var body=enemy.body
	var core
	if creature_templates.has(kind):
		core=creature_templates[kind].instantiate()
		body.add_child(core)
	else:
		core=Node3D.new();core.name="Organism";body.add_child(core)
		var tough=kind in ["tank","shell","colossus","colossus_core"]
		var spider=kind=="broodmother"
		var swift=kind in ["swift","runner","hatchling","broodling","colossus_core"]
		var phantom=kind in ["phantom","phantom_king"]
		var healer=kind in ["regen","heal_shaman"]
		var tint="#7b8570" if tough else ("#586c60" if swift else "#5c526a")
		if phantom: tint="#485a72"
		if healer: tint="#718863"
		if kind in ["hatchling","colossus_core"]: tint="#ac7b57"
		var r=.50 if tough else (.44 if spider else .34)
		var abdomen=ball(core,r,Vector3(0,.52,.25),tint,Vector3(1,.70,1.35))
		ball(core,r*.62,Vector3(0,.48,-.25),tint,Vector3(.85,.70,1.15))
		# Overlapping elytra with a dark central seam and a rough, pebbled carapace.
		for side in [-1,1]:
			var plate=ball(core,r*.91,Vector3(side*r*.29,.61,.20),Color(tint).lightened(.08),Vector3(.72,.44,1.4))
			plate.rotation.z=side*-.12
			for j in range(3):
				var line=ball(core,.035,Vector3(side*(r*.40+j*.04),.73-j*.025,.12+j*.16),"#8a9580",Vector3(.65,.60,2.4))
		ball(core,.22,Vector3(0,.39,-.50),Color(tint).darkened(.25),Vector3(1,.70,.9))
		# Small inset eyes, not oversized cartoon whites.
		for side in [-1,1]:
			ball(core,.05,Vector3(side*.14,.48,-.63),"#d0a570",Vector3(.8,.6,.7),"metal")
			var jaw=tube(core,.065,.24,Vector3(side*.17,.30,-.69),"#a39c7c",.005,"chitin",0)
			jaw.rotation=Vector3(.85,0,side*.4)
			strut(core,Vector3(side*.15,.50,-.59),Vector3(side*.26,.70,-.82),.016,"#848d79","chitin")
		var legs=[]
		var pairs=4 if spider else 3
		for side in [-1,1]:
			for j in range(pairs):
				var leg=Node3D.new()
				leg.name="CreatureLeg%d" % legs.size()
				leg.position=Vector3(side*r*.65,.35,-.32+j*.29)
				core.add_child(leg)
				var reach=.59 if swift else (.72 if spider else .55)
				var knee=Vector3(side*reach,.12,(j-1)*.15)
				var foot=Vector3(side*(reach+.18),-.31,(j-1)*.25-.09)
				strut(leg,Vector3.ZERO,knee,.05 if tough else .034,"#414b44","chitin")
				strut(leg,knee,foot,.032 if tough else .021,"#414b44","chitin")
				ball(leg,.055,knee,"#586151",Vector3.ONE,"chitin")
				bake_colored(leg,"chitin")
				legs.append(leg)
		if tough:
			for i in range(5):
				var armor=ball(core,.34,Vector3(0,.80,-.13+i*.16),"#989883" if kind in ["colossus","shell"] else "#828b78",Vector3(1.47,.40,.48))
				armor.rotation.x=-.16
			for side in [-1,1]:
				var horn=tube(core,.11,.44,Vector3(side*.29,.71,-.40),"#a7a48a",0,"chitin",0)
				horn.rotation=Vector3(-.5,0,side*.4)
		if spider:
			ball(core,.50,Vector3(0,.57,.45),"#564553",Vector3(1.05,.70,1.35))
			for i in range(7):
				var a=TAU*i/7
				ball(core,.13,Vector3(sin(a)*.37,.39,cos(a)*.39+.4),"#bbb19d",Vector3(.85,1.1,.9))
		if kind=="runner":
			for i in range(3):
				var spike=tube(core,.07,.29,Vector3(0,.74,.15+i*.21),"#81917c",0,"chitin",0)
				spike.rotation.x=.45
		if phantom:
			for i in range(4):
				var fin=tube(core,.045,.36 if kind=="phantom" else .65,Vector3((i-1.5)*.16,.83,.25),"#8cabc5",0,"chitin",.1)
				fin.rotation.z=(i-1.5)*-.21
				g.glowing_sphere(core,.027,Vector3((i-1.5)*.16,.69,-.27),"#789fb8")
		if healer:
			for i in range(4 if kind=="regen" else 7):
				var a=TAU*i/7
				var pos=Vector3(sin(a)*.29,.71+cos(a)*.12,.25+cos(a)*.28)
				ball(core,.13,pos,"#9aa879",Vector3(.8,1.3,1))
				g.glowing_sphere(core,.035,pos+Vector3(0,.14,0),"#afc68a")
		if kind=="heal_shaman":
			for i in range(3):
				var stem=Vector3((i-1)*.21,1.10+i%2*.18,.35)
				strut(core,stem-Vector3(0,.5,0),stem,.026,"#7a8a62","chitin")
				ball(core,.18,stem,"#b4b28b",Vector3(1.0,.22,.85))
		bake_colored(core,"chitin",legs)
		bake(core,legs)
		for mesh in core.find_children("*","MeshInstance3D",true,false):
			if mesh.material_override is StandardMaterial3D: mesh.material_override.uv1_world_triplanar=false
		for child in core.find_children("*","Node",true,false): child.owner=core
		var packed=PackedScene.new();packed.pack(core);creature_templates[kind]=packed
	enemy["visual_legs"]=core.find_children("CreatureLeg*","Node3D",true,false)
	if kind in ["hatchling","broodling"]: enemy.body.scale=Vector3.ONE*(.55 if kind=="broodling" else .65)

func animate_creature(enemy,time):
	var legs=enemy.get("visual_legs",[])
	for i in range(legs.size()):
		var leg=legs[i]
		var step=sin(time*(10 if enemy.kind in ["runner","broodling"] else 6)+i*PI*.72+enemy.phase)
		leg.rotation.y=step*.18
		leg.rotation.z=step*.10
		leg.position.y=.35+maxf(step,0)*.05

func smoke(parent,size,pos,color="#b9b8ae",alpha=.5,fire=false):
	var mesh=QuadMesh.new();mesh.size=Vector2.ONE*size
	var material=StandardMaterial3D.new()
	material.albedo_texture=tex("flare" if fire else "smoke")
	material.albedo_color=Color(color);material.albedo_color.a=alpha
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	material.no_depth_test=false
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	if fire: material.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	var node=solid(parent,mesh,material,pos)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func explosion_light(root,pos):
	if g.visual_quality==0 or g.effects.size()>16: return
	var light=OmniLight3D.new()
	light.position=pos
	light.light_color=Color("#ffa25b")
	light.light_energy=2.2
	light.omni_range=4
	light.shadow_enabled=false
	root.add_child(light)

func finish_world():
	grass()
	# Background woods extend the same biome naturally past the placement boundary.
	if g.biome_id() in [1,4]:
		var rng=RandomNumberGenerator.new();rng.seed=337+g.current_level
		for i in range(35 if g.visual_quality>0 else 17):
			var pos=Vector3(rng.randf_range(-24,24),0,rng.randf_range(-17,-10))
			tree(pos,rng.randf_range(1.3,2.7),g.biome_id()==4)
	var skip=[g.preview,g.range_disc]
	for feature in g.ambient_features: skip.append(feature.node)
	var counts=bake(g.world,skip)
	static_meshes_before=counts.x
	static_meshes_after=counts.y

func bake_colored(root,family,skip=[],metal_class=-1):
	var nodes=[]
	for node in root.find_children("*","MeshInstance3D",true,false):
		var excluded=false
		for item in skip:
			if item==node or item.is_ancestor_of(node): excluded=true;break
		if excluded: continue
		var m=node.material_override
		if not m is StandardMaterial3D or m.get_meta("family","not-set")!=family: continue
		if m.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or m.emission_enabled: continue
		if metal_class>=0 and int(m.metallic>.65)!=metal_class: continue
		nodes.append(node)
	if nodes.size()<2: return
	var tool=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for node in nodes:
		var transform=root.global_transform.affine_inverse()*node.global_transform
		var normal_basis=transform.basis.inverse().transposed()
		for surf in range(node.mesh.get_surface_count()):
			var data=node.mesh.surface_get_arrays(surf)
			var vertices=data[Mesh.ARRAY_VERTEX];var normals=data[Mesh.ARRAY_NORMAL];var indices=data[Mesh.ARRAY_INDEX]
			if indices==null or indices.is_empty(): indices=range(vertices.size())
			for index in indices:
				tool.set_normal((normal_basis*normals[index]).normalized())
				tool.set_color(node.material_override.albedo_color)
				tool.add_vertex(transform*vertices[index])
	var material=surface(Color.WHITE,family,.80 if metal_class==1 else (.2 if family=="metal" else .04),.42 if metal_class==1 else .66)
	material.vertex_color_use_as_albedo=true
	material.uv1_world_triplanar=false
	solid(root,tool.commit(),material).name="ColoredBatch"
	for node in nodes:
		node.get_parent().remove_child(node);node.free()

func water(color):
	var material=surface(color,"stone",.03,.30,1.3)
	material.normal_scale=.18
	material.albedo_texture=null
	return material

func pond(pos,radius):
	var tool=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pieces=36
	for i in range(pieces):
		var a=TAU*i/pieces;var b=TAU*(i+1)/pieces
		var r1=radius*(1+sin(a*5)*.045);var r2=radius*(1+sin(b*5)*.045)
		for v in [Vector3(0,.092,0),Vector3(sin(b)*r2,.092,cos(b)*r2*.76),Vector3(sin(a)*r1,.092,cos(a)*r1*.76)]: tool.add_vertex(v)
	tool.generate_normals()
	var m=water("#325a60");m.cull_mode=BaseMaterial3D.CULL_DISABLED
	solid(g.world,tool.commit(),m,pos)
	for i in range(10):
		var a=TAU*i/10
		rock(g.world,pos+Vector3(sin(a)*(radius+.06),-.04,cos(a)*radius*.76),.15+i%3*.05,Vector3(1,.6,1))

func bridge(pos,direction,metal):
	var root=Node3D.new();root.position=pos;root.rotation.y=atan2(direction.x,direction.z);g.world.add_child(root)
	for j in range(9): cube(root,Vector3(1.70,.10,.27),Vector3(0,.21,-1.16+j*.29),"#6f7877" if metal else "#8a8067","metal" if metal else "soil",.3 if metal else 0)
	for side in [-1,1]:
		strut(root,Vector3(side*.88,.58,-1.3),Vector3(side*.88,.58,1.3),.025)
		strut(root,Vector3(side*.88,.41,-1.3),Vector3(side*.88,.41,1.3),.016)
		for z in [-1.25,0,1.25]: strut(root,Vector3(side*.88,.14,z),Vector3(side*.88,.61,z),.025)

func crystals(pos,size):
	for i in range(3):
		var mat=surface("#89a5af" if g.biome_id()==2 else ("#a0bbc9" if g.biome_id()==4 else "#8d6e5c"),"stone",.2,.23,1)
		mat.normal_scale=.10
		var mesh=CylinderMesh.new();mesh.radial_segments=6
		mesh.bottom_radius=size*.20;mesh.top_radius=0;mesh.height=size*(1.4+i%2*.5)
		var node=solid(g.world,mesh,mat,pos+Vector3((i-1)*.25,size*(.6+i%2*.25),i%2*.12))
		node.rotation.z=(i-1)*.24

func crater(pos,radius):
	for i in range(13):
		var angle=TAU*i/13
		var r=radius*(.94+.10*sin(i*2.7))
		var rock_pos=pos+Vector3(sin(angle)*r,.015,cos(angle)*r)
		rock(g.world,rock_pos,.11+i%4*.035,Vector3(1,.6,1))

func lava():
	lava_material=surface(Color.WHITE,"lava",.03,.86,1.2)
	lava_material.emission_enabled=true
	lava_material.emission=Color.WHITE
	lava_material.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
	lava_material.emission_texture=tex("lava_emission")
	lava_material.emission_energy_multiplier=1.35
	return lava_material

func advance(dt):
	if lava_material:
		weather_time+=dt
		lava_material.uv1_offset=Vector3(weather_time*.025,0,weather_time*.045)
