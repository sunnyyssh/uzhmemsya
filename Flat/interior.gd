extends Node3D
# All dimensions in metres. Assets are original surface scans generated for this sketch.
var mats={}
var groups=[]
var walls=[]
var fridge_door:Node3D
var chair:Node3D
var pet:Node3D
var worklight:OmniLight3D
var led:OmniLight3D
var inside:OmniLight3D
var partition:Node3D
var cut:Node3D
var ceiling:Node3D
var plate:Node3D
var swings:Node3D
var desk_bulb:Node3D
var broth:Node3D
var laptop_screen:Node3D
var day_light:OmniLight3D
var highlights=[]
var cartons:Node3D
var flooring:Node3D
var pane:Node3D
var right_jamb:Node3D
var trim=[]
var front_wall:Node3D
var kitchen_glow:OmniLight3D
var kitchen_strip:Node3D
var skylight:OmniLight3D
var environment:Environment
var last_season=-1
var last_lamp=false
var hall_light:OmniLight3D
var warm_fill:OmniLight3D
var window_fill:OmniLight3D
var conflict_parts=[]
var tinted=[false,false,false,false]
var snow:Node3D
var flakes=[]
var elapsed=0.0

func group(base,p=Vector3.ZERO)->Node3D:
	var g=Node3D.new()
	base.add_child(g)
	g.position=p
	return g

func paint(id,col,rough=0.78,metal=0.0,glow=0.0):
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(col)
	m.roughness=rough
	m.metallic=metal
	if glow>0:
		m.emission_enabled=true
		m.emission=Color(col)
		m.emission_energy_multiplier=glow
	mats[id]=m
	return m

func png(path)->Image:
	if FileAccess.file_exists(path):
		var img=Image.new()
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK:return img
	return load(path).get_image()

func bind_surface(mat,tile:Image,depth:float):
	if depth>0.0:
		var bump=tile.duplicate()
		bump.bump_map_to_normal_map(depth)
		bump.generate_mipmaps()
		mat.normal_enabled=true
		mat.normal_scale=0.72
		mat.normal_texture=ImageTexture.create_from_image(bump)
	tile.generate_mipmaps()
	mat.albedo_texture=ImageTexture.create_from_image(tile)
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

func materials():
	var sheet=png("res://art/surfaces.png")
	var s=int(sheet.get_width()/3.0)
	var ids=["floor","paper","carpet","wood","enamel","plaid","osb","linen","tiles"]
	for i in 9:
		var tile=sheet.get_region(Rect2i(i%3*s+4,int(i/3.0)*s+4,s-8,s-8))
		var m=paint(ids[i],"ffffff",0.48 if i in [0,3,4,8] else 0.9)
		bind_surface(m,tile,[0.95,0.85,0.65,0.52,0.22,1.3,1.8,1.1,0.7][i])
		if i==1:
			m.albedo_color=Color("a5a198")
		if i==0:
			m.uv1_scale=Vector3(2.72,2.72,1.0)
			m.roughness=0.40
			m.albedo_color=Color("a29995")
		if i==4:m.albedo_color=Color("cac8bf")
		if i==8:m.albedo_color=Color("b0b5b6")
	var atlas=png("res://art/details.png")
	var half=atlas.get_width()>>1
	for i in 4:
		var tile=atlas.get_region(Rect2i(i%2*half+6,(i>>1)*half+6,half-12,half-12))
		if i<3:
			var mat=paint(["sochi","rug","gzhel"][i],["d1cbc2","c8b7aa","d1c5af"][i],[0.37,0.96,0.27][i])
			bind_surface(mat,tile,[0.17,0.62,0.27][i])
		else:
			tile.generate_mipmaps()
			var gauze=ShaderMaterial.new()
			gauze.shader=preload("res://lace.gdshader")
			gauze.set_shader_parameter("weave",ImageTexture.create_from_image(tile))
			mats["lace"]=gauze
	mats["osb"].albedo_color=Color("a99b8e")
	var view=paint("yard","a0b0c1")
	view.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	view.albedo_texture=ImageTexture.create_from_image(png("res://art/yard.png"))
	paint("night","101721")
	paint("packing","8d6546",0.9)
	paint("tape","a7875a",0.34)
	paint("sage","737360")
	paint("brass","9c7550",0.36,0.64)
	paint("oldwhite","ada590",0.62)
	paint("tea","442916",0.2)
	paint("snow","8dacc6",0.9,0,0.64)
	paint("jars","627667",0.21,0.35)
	paint("shade","383125",0.64)
	paint("border","694334",0.85)
	paint("plaster","aea98f")
	paint("dark","30261f")
	paint("steel","9da7a6",0.26,0.6)
	paint("ivory","e0d9c2",0.38)
	paint("glass","414949",0.22,0.3)
	paint("oak","91603e",0.44)
	paint("honey","bc7b46")
	paint("ginger","964f2c")
	paint("tabby","64371f")
	paint("red","893a2f")
	paint("bulb","ffcb81",0.4,0,1.6)
	paint("blue","9bc5eb",0.4,0,1.1)
	paint("gold","ffbf67",0.4,0,1.3)
	paint("bad","ff4735",0.4,0,1.45)
	paint("green","526045")
	paint("olive","848557")
	paint("book","435564")
	paint("plaid2","89786f")
	paint("lamp","424140",0.31,0.48)
	var m=paint("glaze","99acc1")
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a=0.085

func mesh(parent,shape,p,mat):
	var n=MeshInstance3D.new()
	n.mesh=shape
	n.material_override=mats[mat]
	parent.add_child(n)
	n.position=p
	return n

# Each BoxMesh face occupies a cell in a 3 by 2 UV atlas. Unpack those
# cells before applying a single photograph or a repeating surface scan.
func unwrap_box(data,mat,dim):
	var uv=data[Mesh.ARRAY_TEX_UV]
	var normal=data[Mesh.ARRAY_NORMAL]
	var repeat_m={"paper":1.22,"wood":1.10,"osb":1.27,"tiles":0.84}.get(mat,0.0)
	for i in uv.size():
		var n=normal[i]
		var cell=Vector2.ZERO
		var span=Vector2(dim.x,dim.y)
		if absf(n.x)>0.9:
			cell=Vector2(1,0) if n.x>0 else Vector2(0,1)
			span.x=dim.z
		elif absf(n.y)>0.9:
			cell=Vector2(1,1) if n.y>0 else Vector2(2,1)
			span.y=dim.z
		elif n.z<0:cell=Vector2(2,0)
		var face=(uv[i]*Vector2(3,2)-cell).clamp(Vector2.ZERO,Vector2.ONE)
		if repeat_m>0.0:face=face*span/repeat_m
		uv[i]=face
	data[Mesh.ARRAY_TEX_UV]=uv

func b(parent,mat,x,y,z,w,h,d):
	var shape=BoxMesh.new()
	shape.size=Vector3(w,h,d)
	if mats[mat] is StandardMaterial3D and mats[mat].albedo_texture:
		var data=shape.get_mesh_arrays()
		unwrap_box(data,mat,shape.size)
		var custom=ArrayMesh.new()
		custom.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		return mesh(parent,custom,Vector3(x,y,z),mat)
	return mesh(parent,shape,Vector3(x,y,z),mat)

func sphere(parent,mat,x,y,z,w,h,d):
	var m=SphereMesh.new()
	m.radial_segments=24
	m.rings=12
	var n=mesh(parent,m,Vector3(x,y,z),mat)
	n.scale=Vector3(w,h,d)
	return n

func cyl(parent,mat,x,y,z,r,h,top=-1):
	var m=CylinderMesh.new()
	m.top_radius=r if top<0 else top
	m.bottom_radius=r
	m.height=h
	m.radial_segments=24
	return mesh(parent,m,Vector3(x,y,z),mat)

# Rounded edges and soft folds on fabric. UVs follow the original cuboid.
func soft(parent,mat,x,y,z,w,h,d,r,fold=0.0):
	var box=BoxMesh.new()
	box.size=Vector3(w,h,d)
	box.subdivide_width=18
	box.subdivide_height=8
	box.subdivide_depth=24
	var data=box.get_mesh_arrays()
	unwrap_box(data,mat,box.size)
	var v=data[Mesh.ARRAY_VERTEX]
	var normals=data[Mesh.ARRAY_NORMAL]
	var inner=box.size*0.5-Vector3.ONE*r
	for i in v.size():
		var a:Vector3=v[i]
		var core=a.clamp(-inner,inner)
		var nv=(a-core).normalized()
		var wave=sin(a.x*15.0+a.z*3.0)*0.45+cos(a.z*10.0+a.x*5.0)*0.55
		wave+=0.28*sin(33.0*a.x+8.0*a.z+sin(a.z*15.0))+0.12*cos(36.0*a.z-10.0*a.x)
		v[i]=core+nv*r+Vector3.UP*wave*fold
		normals[i]=(nv+Vector3(sin(a.x*21),0,cos(a.z*14))*fold*4.0).normalized()
	data[Mesh.ARRAY_VERTEX]=v
	data[Mesh.ARRAY_NORMAL]=normals
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh(parent,m,Vector3(x,y,z),mat)

func light(parent,p,col,energy,reach,shadows=false):
	var n=OmniLight3D.new()
	n.light_color=Color(col)
	n.light_energy=energy
	n.omni_range=reach
	n.omni_attenuation=1.35
	n.shadow_enabled=shadows
	n.shadow_bias=0.034
	n.shadow_normal_bias=0.58
	n.shadow_blur=1.55
	n.light_size=0.065 if shadows else 0.0
	parent.add_child(n)
	n.position=p
	return n

func build(sizes):
	materials()
	var world=WorldEnvironment.new()
	var env=Environment.new()
	environment=env
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("10151d")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("a7b0be")
	env.ambient_light_energy=0.37
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=1.04
	env.tonemap_white=4.2
	env.adjustment_enabled=true
	env.adjustment_saturation=0.86
	env.adjustment_contrast=1.045
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		env.ssao_enabled=true
		env.ssao_radius=0.47
		env.ssao_intensity=2.35
		env.ssao_detail=0.88
		env.ssao_light_affect=0.52
		env.ssil_enabled=true
		env.ssil_radius=1.4
		env.ssil_intensity=0.55
		env.glow_enabled=true
		env.glow_intensity=0.32
		env.glow_hdr_threshold=1.12
		env.glow_bloom=0.025
	world.environment=env
	add_child(world)
	shell()
	for i in 4:
		var g=group(self)
		groups.append(g)
		var halo=group(g)
		highlights.append(halo)
		var w=sizes[i].x
		var d=sizes[i].y
		contact(g,w,d,0.011,0.42)
		for side in [-1,1]:
			b(halo,"gold",0,0.014,side*(d/2+0.013),w+0.042,0.007,0.012)
			b(halo,"gold",side*(w/2+0.013),0.014,0,0.012,0.007,d+0.042)
		b(halo,"gold",0,0.016,d/2+0.05,0.16,0.008,0.034)
		halo.hide()
	bed(groups[0])
	office(groups[1])
	kitchen(groups[2])
	fridge(groups[3])
	cat()
	movement_guides()
	cache_conflict_materials()

# The path of the handle is continuous with the real hinge, even when the
# appliance has a non-cardinal heading.
func movement_guides():
	swings=group(groups[3],Vector3(0.303,0.023,0.306))
	for deg in range(1,93,3):
		var a=deg_to_rad(deg)
		var segment=b(swings,"gold",-0.612*cos(a),0,0.612*sin(a),0.012,0.009,0.026)
		segment.rotation.y=a
	swings.hide()
	var sweep=group(groups[1],Vector3(0,0.019,0.625))
	for side in [-1,1]:
		b(sweep,"gold",side*0.24,0,0,0.012,0.009,0.30)
	b(sweep,"gold",0,0,0.15,0.492,0.009,0.012)
	sweep.name="SpaceForChair"
	sweep.hide()

func contact(parent,w,d,y,strength):
	var shadow=MeshInstance3D.new()
	var plane=PlaneMesh.new()
	plane.size=Vector2(w*1.35,d*1.35)
	shadow.mesh=plane
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://contact.gdshader")
	mat.set_shader_parameter("strength",strength)
	shadow.material_override=mat
	shadow.position.y=y
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(shadow)

func shell():
	flooring=b(self,"floor",0,-0.063,0,4.08,0.125,4.08)
	ceiling=b(self,"plaster",0,2.74,0,4.12,0.08,4.12)
	for i in 4:
		var g=group(self)
		walls.append(g)
		g.rotation.y=-PI/2*i
		# Rear, right, entrance and left
		if i==0:
			b(g,"paper",-1.69,1.35,-2.05,0.62,2.7,0.1)
			right_jamb=b(g,"paper",1.34,1.35,-2.05,1.32,2.7,0.1)
			pane=group(g)
			b(pane,"paper",-0.35,0.404,-2.05,2.06,0.808,0.1)
			b(pane,"paper",-0.35,2.535,-2.05,2.06,0.33,0.1)
			b(pane,"yard",-0.35,1.54,-2.12,2.19,1.66,0.01).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for x in [-1.375,-0.71,0.005,0.665]:
				b(pane,"enamel",x,1.59,-1.993,0.05,1.58,0.078)
			for y in [0.83,2.05,2.35]:
				b(pane,"enamel",-0.35,y,-1.986,2.08,0.047,0.085)
			b(pane,"glaze",-0.35,1.6,-2.014,2.03,1.51,0.009).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			b(pane,"enamel",-0.35,0.817,-1.96,2.2,0.055,0.26)
			for k in 16:
				soft(pane,"enamel",-0.99+k*0.084,0.39,-1.91,0.069,0.585,0.117,0.027)
			for y in [0.16,0.615]:
				cyl(pane,"ivory",-0.34,y,-1.904,0.024,1.58).rotation.z=PI/2
			cyl(pane,"steel",-0.35,2.485,-1.883,0.014,2.61).rotation.z=PI/2
			for side in [-1,1]:
				curtain(pane,side)
			winter(pane)
			var pot=group(pane,Vector3(-0.97,0.845,-1.92))
			cyl(pot,"red",0,0.075,0,0.064,0.15,0.094)
			for k in 14:
				var p=group(pot)
				p.rotation.y=k*2.4
				sphere(p,["green","olive"][k%2],0.07,0.21+k*0.006,0,0.19,0.072,0.062).rotation.z=0.3+k*0.05
		else:
			var surface=b(g,"paper",0,1.35,-2.051,4.07,2.7,0.10)
			if i==2:front_wall=surface
		var bottom=b(g,"wood",0,0.045,-1.994,4,0.09,0.035)
		var upper=b(g,"plaster",0,2.64,-1.994,4,0.09,0.035)
		if i in [0,2]:trim.append([bottom,upper])
		if i==3:
			b(g,"border",-0.57,1.40,-1.987,2.49,1.58,0.021)
			b(g,"rug",-0.57,1.40,-1.97,2.45,1.54,0.018)
			shelf(g)
		if i==2:
			b(g,"dark",0.15,1.05,-1.966,0.91,2.1,0.09)
			b(g,"wood",0.15,1.0,-1.91,0.806,2.0,0.042)
			sphere(g,"steel",-0.157,1.02,-1.85,0.057,0.059,0.06)
			cyl(g,"steel",0.15,1.54,-1.876,0.015,0.021).rotation.x=PI/2
		if i==1:
			b(g,"tiles",-0.93,1.32,-1.979,1.85,1.41,0.025)
			b(g,"wood",0.97,1.63,-1.96,0.58,0.77,0.049)
			b(g,"yard",0.97,1.63,-1.93,0.5,0.69,0.019)
	partition=group(self,Vector3(1.06,0,0))
	b(partition,"osb",0,1.35,0,0.12,2.7,4.05)
	for j in 6:
		b(partition,"oak",0.011,1.35,-1.96+j*0.78,0.15,2.7,0.046)
	cut=group(self)
	b(cut,"gold",0,0.006,0,0.016,0.009,4)
	packing()
	day_light=light(self,Vector3(-0.46,1.8,-1.59),"90b5de",0.57,4.5,true)
	day_light.light_size=0.28
	day_light.omni_attenuation=0.83
	skylight=light(self,Vector3(-0.62,2.31,0.65),"adc3df",0.24,4.16,true)
	skylight.light_size=0.24
	warm_fill=light(self,Vector3(-1.25,1.12,1.48),"d8b18f",0.116,2.15)
	# Cool bounce from the window and reflected light from the hallway.
	window_fill=light(self,Vector3(-0.49,0.96,-1.34),"91b9ed",0.238,2.73)
	window_fill.omni_attenuation=0.84
	hall_light=light(self,Vector3(-0.30,1.96,1.81),"ffc592",0.202,3.35)
	hall_light.omni_attenuation=0.97

var bed_frame
var bed_legs=[]
func bed(g):
	bed_frame=b(g,"wood",0,0.249,0,0.966,0.185,1.985)
	for z in [-0.94,0.94]:
		for x in [-0.415,0.415]:bed_legs.append(b(g,"oak",x,0.11,z,0.083,0.22,0.083))
	soft(g,"wood",0,0.485,-0.963,0.972,0.58,0.068,0.021)
	soft(g,"linen",0,0.405,0,0.958,0.189,1.9,0.075,0.008)
	soft(g,"linen",-0.059,0.558,-0.684,0.667,0.159,0.396,0.076,0.015).rotation.y=-0.08
	soft(g,"plaid",0,0.509,0.273,0.994,0.124,1.409,0.055,0.027)
	soft(g,"plaid",0,0.603,-0.302,0.969,0.088,0.21,0.043,0.017).rotation.y=0.06
	soft(g,"plaid",0.463,0.422,0.27,0.078,0.27,1.34,0.038,0.026)
	# Soft slippers tucked under the bed, both inside its footprint.
	for j in 2:
		var shoe=group(g,Vector3(0.35,0.019,0.15+j*0.136))
		shoe.rotation.y=0.12 if j==0 else -0.07
		soft(shoe,"dark",0,0,0,0.244,0.031,0.11,0.015)
		soft(shoe,"linen",0,0.017,0,0.223,0.019,0.10,0.009)
		soft(shoe,"sage",0.053,0.039,0,0.124,0.056,0.11,0.027)
		b(shoe,"oldwhite",0.018,0.068,0,0.011,0.004,0.087)

func office(g):
	b(g,"wood",0,0.75,-0.137,1.15,0.055,0.62)
	for x in [-0.524,0.524]:b(g,"wood",x,0.36,-0.138,0.048,0.72,0.57)
	b(g,"wood",0,0.526,-0.406,1.09,0.337,0.044)
	chair=group(g,Vector3(0,0,0.244))
	for x in [-0.178,0.178]:
		for z in [-0.151,0.151]:cyl(chair,"oak",x,0.22,z,0.017,0.44,0.025)
		cyl(chair,"wood",x,0.589,0.165,0.021,0.63)
	soft(chair,"wood",0,0.793,0.166,0.40,0.193,0.044,0.02)
	soft(chair,"plaid2",0,0.45,0,0.435,0.076,0.398,0.032)
	b(g,"lamp",-0.004,0.79,-0.068,0.382,0.02,0.254)
	for j in 6:b(g,"night",-0.004,0.801,-0.173+0.022*j,0.344,0.003,0.016)
	laptop_screen=group(g,Vector3(0,0.804,-0.193))
	var panel=group(laptop_screen,Vector3(0,0.123,0))
	laptop_screen.rotation.x=-0.16
	b(panel,"night",0,0,0,0.38,0.246,0.016)
	b(panel,"yard",0,0.006,0.01,0.359,0.209,0.004)
	b(panel,"blue",0.082,0.005,0.015,0.155,0.143,0.002)
	for j in 7:b(panel,"book",0.075,0.053-0.017*j,0.017,0.118,0.004,0.002)
	cyl(g,"gzhel",0.38,0.834,-0.017,0.044,0.109,0.05)
	cyl(g,"dark",0.38,0.89,-0.017,0.045,0.002)
	sphere(g,"ivory",0.429,0.84,-0.017,0.061,0.056,0.015)
	cyl(g,"lamp",-0.399,0.79,-0.228,0.101,0.024)
	cyl(g,"lamp",-0.399,0.977,-0.228,0.011,0.37)
	cyl(g,"lamp",-0.363,1.168,-0.215,0.115,0.119,0.047).rotation.z=0.30
	desk_bulb=sphere(g,"bulb",-0.347,1.11,-0.196,0.129,0.058,0.126)
	worklight=light(g,Vector3(-0.326,1.058,-0.146),"ffb269",0.46,1.93,true)
	worklight.omni_attenuation=1.18
	light(worklight,Vector3(0.065,0.085,0.27),"ffae5d",0.235,2.45).omni_attenuation=0.9
	desk_details(g)
	contact(chair,0.39,0.37,0.012,0.32)

var extended=false
var kettle
var oven
func kitchen(g):
	b(g,"dark",0,0.07,0,1.26,0.14,0.51)
	b(g,"enamel",0,0.48,-0.01,1.35,0.76,0.562)
	for i in 3:
		b(g,"enamel",i*0.444-0.444,0.47,0.281,0.432,0.726,0.025)
		sphere(g,"steel",i*0.444-0.31,0.736,0.304,0.027,0.031,0.024)
	b(g,"wood",0,0.881,0,1.379,0.051,0.628)
	cabinets(g)
	b(g,"steel",0.37,0.914,0.034,0.498,0.017,0.384)
	soft(g,"glass",0.37,0.924,0.034,0.443,0.015,0.331,0.006)
	cyl(g,"steel",0.371,1.051,-0.185,0.018,0.286)
	cyl(g,"steel",0.371,1.184,-0.084,0.014,0.218).rotation.x=PI/2
	cyl(g,"steel",0.371,1.16,0.017,0.015,0.059)
	kettle=group(g,Vector3(-0.025,0.906,-0.14))
	oven=group(g,Vector3(-0.419,0.906,-0.08))
	soft(kettle,"steel",0,0.102,0,0.173,0.2,0.173,0.067)
	cyl(kettle,"dark",0,0.207,0,0.059,0.021)
	cyl(kettle,"lamp",0,0.018,0,0.092,0.036)
	soft(oven,"ivory",0,0.165,0,0.486,0.312,0.382,0.019)
	b(oven,"night",-0.047,0.166,0.197,0.346,0.231,0.015)
	b(oven,"glass",-0.047,0.166,0.206,0.293,0.172,0.01)
	for y in [0.104,0.230]:cyl(oven,"ivory",0.182,y,0.202,0.033,0.036).rotation.x=PI/2
	led=light(oven,Vector3(-0.031,0.179,0.30),"ff9944",0.0,0.83)
	plate=group(g,Vector3(-0.039,0.914,0.141))
	cyl(plate,"gzhel",0,0,0,0.074,0.044,0.13)
	cyl(plate,"red",0,0.024,0,0.106,0.002)
	plate.hide()

func fridge(g):
	b(g,"steel",0,0.055,-0.04,0.53,0.097,0.51)
	soft(g,"enamel",0,1.441,-0.032,0.633,0.532,0.61,0.019)
	soft(g,"enamel",0,1.442,0.3,0.632,0.508,0.076,0.017)
	b(g,"enamel",0,0.638,-0.298,0.63,1.08,0.07)
	for x in [-0.299,0.299]:b(g,"enamel",x,0.633,-0.025,0.034,1.086,0.582)
	for y in [0.108,0.357,0.659,0.931,1.165]:b(g,"ivory",0,y,-0.008,0.604,0.036,0.554)
	for j in 3:
		cyl(g,["green","red","honey"][j],-0.175+j*0.146,0.764,0.104,0.056,0.171)
		cyl(g,"gold",-0.175+j*0.146,0.856,0.104,0.06,0.016)
	broth=group(g)
	cyl(broth,"ivory",0.082,0.232,0.068,0.128,0.175)
	cyl(broth,"steel",0.082,0.329,0.068,0.134,0.019)
	inside=light(g,Vector3(0,0.96,0.199),"ffdb96",0.0,0.92)
	fridge_door=group(g,Vector3(0.303,0,0.306))
	soft(fridge_door,"enamel",-0.304,0.635,0,0.623,1.061,0.068,0.021)
	soft(fridge_door,"steel",-0.564,0.986,0.043,0.037,0.228,0.04,0.01)
	soft(g,"steel",-0.261,1.316,0.343,0.037,0.167,0.041,0.01)
	b(g,"sochi",0,1.442,0.339,0.594,0.474,0.003)
	# A pile of old magazines on top of the freezer.
	for j in (0 if extended else 3):
		var paper=group(g,Vector3(-0.073,1.713+j*0.011,-0.072))
		paper.rotation.y=0.275*sin(3.9*j)
		b(paper,"oldwhite",0,0,0,0.277,0.009,0.357)
		b(paper,["red","book","sage"][j],0,0.005,0,0.28,0.002,0.36)
		b(paper,"tape",0,0.007,-0.121,0.216,0.002,0.047)
		b(paper,"yard",-0.018,0.007,0.013,0.181,0.002,0.124)
	b(g,"steel",-0.178,1.615,0.342,0.117,0.031,0.006)
	b(g,"dark",-0.178,1.615,0.346,0.099,0.014,0.002)
	for x in [-0.245,0.245]:
		for z in [-0.25,0.22]:
			cyl(g,"night",x,0.035,z,0.023,0.07)

func cat():
	pet=preload("res://barsik.gd").new()
	pet.name="Барсик"
	add_child(pet)
	pet.make(self)

# Only duplicate materials, never their texture maps. Helpers keep their own colours.
func cache_conflict_materials():
	var variants={}
	var aisle=groups[1].get_node("SpaceForChair")
	for i in groups.size():
		var parts=[]
		for piece in groups[i].find_children("*","MeshInstance3D",true,false):
			if highlights[i].is_ancestor_of(piece) or swings.is_ancestor_of(piece) or aisle.is_ancestor_of(piece):continue
			var base=piece.material_override
			if not base is StandardMaterial3D:continue
			if not variants.has(base):
				var red=base.duplicate()
				red.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				red.albedo_color=Color(1.0,0.35,0.31,0.29)*base.albedo_color.lerp(Color.WHITE,0.42)
				red.rim_enabled=true
				red.rim=0.56
				red.rim_tint=0.87
				red.emission_enabled=true
				red.emission=Color("ff3020")
				# Separate the fabric, wood and smaller details in dim light.
				var glow=lerpf(0.055,0.26,base.albedo_color.get_luminance())
				if base==mats["wood"]:glow=0.11
				if base==mats["linen"]:glow=0.58
				if base==mats["plaid"]:glow=0.34
				red.emission_energy_multiplier=glow
				variants[base]=red
			parts.append([piece,base,variants[base],piece.cast_shadow])
		conflict_parts.append(parts)

func tint_conflict(i:int,on:bool):
	if tinted[i]==on:return
	tinted[i]=on
	for part in conflict_parts[i]:
		part[0].material_override=part[2] if on else part[1]
		part[0].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if on else part[3]

func sync(m,sel:int,valid:bool,conflicts:Dictionary):
	if last_season!=m.month or last_lamp!=m.lamp:
		season(m)
	var extent=m.right()
	var spill=false
	for i in 4:
		if m.plan[i].x+m.extent(m.DIM[i],m.plan[i].z).x*0.5>extent:spill=true
	var edge=2.0 if spill else extent
	flooring.position.x=(edge-2)*0.5
	flooring.scale.x=(edge+2.08)/4.08
	mats["floor"].uv1_scale.x=2.72*flooring.scale.x
	partition.position.x=extent+0.06
	cut.position.x=extent-0.015
	front_wall.scale.x=(edge+2.03)/4.07
	front_wall.position.x=(2-edge)*0.5
	for j in 2:
		for node in trim[j]:
			node.scale.x=(edge+2.0)/4.0
			node.position.x=(edge-2)*0.5*(1 if j==0 else -1)
	var frame_end=minf(0.68,extent-0.16)
	pane.scale.x=(frame_end+1.38)/2.06
	pane.position.x=-1.38*(1-pane.scale.x)
	right_jamb.position.x=(frame_end+edge)*0.5
	right_jamb.scale.x=(edge-frame_end)/1.32
	cartons.visible=m.boxes()
	cartons.position=Vector3(m.parcel().x,0,m.parcel().y)
	swings.visible=sel==3
	if swings.visible:
		var clearance=m.hinge_test()[0]
		for i in swings.get_child_count():
			swings.get_child(i).material_override=mats["gold" if valid and i*3<=clearance else "bad"]
	var aisle=groups[1].get_node("SpaceForChair")
	aisle.visible=sel==1
	if aisle.visible:
		for guide in aisle.get_children():guide.material_override=mats["gold" if valid and m.chair_test().is_empty() else "bad"]
	for i in 4:
		var p=m.plan[i]
		groups[i].position=Vector3(p.x,0,p.y)
		groups[i].rotation.y=p.z
		tint_conflict(i,conflicts.has(i))
		highlights[i].visible=i==sel or tinted[i]
		if highlights[i].visible:
			for n in highlights[i].get_children():n.material_override=mats["gold" if valid and not tinted[i] else "bad"]
	if m.cat==1:
		pet.position=pane.transform*Vector3(-0.18,0.846,-1.929)
		pet.rotation.y=-0.04
	else:
		var parent=groups[0 if m.cat==0 else 1]
		pet.position=parent.transform*(Vector3(0.04,0.568,0.32) if m.cat==0 else Vector3(0,0.807,-0.016))
		pet.rotation.y=(0.08 if m.cat==0 else parent.rotation.y-0.12)

func cutaway(eye:Vector3,edge:float,physical:bool):
	ceiling.visible=physical
	walls[0].visible=eye.z> -1.99
	walls[1].visible=eye.x<2 and edge>=2
	walls[2].visible=eye.z<2
	walls[3].visible=eye.x> -2
	partition.visible=edge<2 and eye.x<edge
	cut.visible=edge<2 and not physical

func animate_hinge(degrees):
	var t=create_tween()
	inside.light_energy=0.38
	t.tween_property(fridge_door,"rotation:y",deg_to_rad(float(degrees)),0.46).set_trans(Tween.TRANS_SINE)
	t.tween_interval(0.84)
	t.tween_property(fridge_door,"rotation:y",0.0,0.36)
	t.tween_callback(func():inside.light_energy=0.0)

# Sheer fabric hangs in front of the window. Fold geometry catches the light.
func curtain(parent,side):
	var sheet=QuadMesh.new()
	sheet.size=Vector2(0.54,1.63)
	sheet.subdivide_width=56
	sheet.subdivide_depth=12
	var data=sheet.get_mesh_arrays()
	var verts=data[Mesh.ARRAY_VERTEX]
	var norms=data[Mesh.ARRAY_NORMAL]
	for i in verts.size():
		var a=verts[i]
		var phase=70*a.x+0.4*sin(3*a.y)+side
		verts[i].z=0.036*cos(phase)
		verts[i].y+=0.012*sin(phase*0.42)-0.02*a.x
		verts[i].x*=1.02-0.09*a.y
		norms[i]=Vector3(2.4*sin(phase),0.05,1).normalized()
	data[Mesh.ARRAY_VERTEX]=verts
	data[Mesh.ARRAY_NORMAL]=norms
	var folds=ArrayMesh.new()
	folds.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var x=-0.35+side*0.896
	var n=mesh(parent,folds,Vector3(x,1.637,-1.899),"lace")
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for j in 7:
		var hanger=x-0.227+0.075*j
		cyl(parent,"brass",hanger,2.462,-1.887,0.008,0.066)
	for j in 4:
		var px=x+side*(0.175+j*0.041)
		soft(parent,"linen",px,1.64,-1.921+cos(j*2.7)*0.024,0.063,1.65,0.068,0.026,0.009)

func winter(parent):
	snow=group(parent)
	var rng=RandomNumberGenerator.new()
	rng.seed=12120
	for i in 65:
		var flake=QuadMesh.new()
		flake.size=Vector2.ONE*rng.randf_range(0.002,0.006)
		var p=Vector3(rng.randf_range(-1.35,0.67),rng.randf_range(0.83,2.34),rng.randf_range(-2.10,-2.047))
		var n=mesh(snow,flake,p,"snow")
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flakes.append([n,p,rng.randf_range(0.13,0.34)])

func _process(dt):
	if not snow or not snow.visible or not walls[0].visible:return
	elapsed+=dt
	for f in flakes:
		f[0].position.y=wrapf(f[1].y-elapsed*f[2],0.81,2.36)
		f[0].position.x=f[1].x+0.047*sin(elapsed+f[1].y*18)

func shelf(parent):
	var g=group(parent,Vector3(1.19,1.71,-1.885))
	b(g,"wood",0,0,0,1.02,0.041,0.204)
	for side in [-1,1]:
		b(g,"brass",side*0.336,-0.092,-0.079,0.026,0.175,0.019)
		b(g,"brass",side*0.336,-0.092,-0.012,0.019,0.193,0.016).rotation.x=0.72
	for j in 7:
		var x=-0.145+j*0.049
		var h=0.21+0.019*sin(j*4)
		b(g,["book","red","dark","oak","sage"][j%5],x,0.021+h/2,0,0.046,h,0.138)
		for y in [0.062,h-0.014]:
			b(g,"tape",x,y,0.07,0.045,0.006,0.003)
	b(g,"oak",0.332,0.12,0,0.208,0.188,0.02).rotation.x=-0.12
	b(g,"ivory",0.332,0.12,0.012,0.182,0.167,0.01).rotation.x=-0.12
	b(g,"yard",0.332,0.12,0.02,0.16,0.146,0.004).rotation.x=-0.12
	cyl(g,"gzhel",-0.36,0.092,0,0.068,0.141,0.093)
	cyl(g,"dark",-0.36,0.163,0,0.082,0.005)
	for k in 20:
		var t=float(k)/19
		var x=-0.36-0.10*sin(t*4.3)
		var y=0.212-t*t*0.69
		var z=0.034+0.115*sin(t*2.1)
		sphere(g,"green",x,y,z,0.012,0.091,0.011).rotation.z=0.47*cos(t*4.3)
		sphere(g,"green" if k%2 else "olive",x+0.035*cos(k*3.1),y,z+0.022,0.059,0.102,0.018).rotation.z=cos(k*3.1)*0.88

func desk_details(g):
	var book=group(g,Vector3(-0.355,0.795,0.042))
	book.rotation.y=0.16
	b(book,"book",0,0,0,0.215,0.024,0.155)
	b(book,"ivory",0,0.003,0.004,0.208,0.018,0.153)
	b(book,"linen",0,0.014,0.004,0.21,0.003,0.154)
	for i in 7:
		b(book,"sage",-0.026,0.016,-0.056+i*0.013,0.116+0.035*cos(i*3),0.0007,0.002)
	cyl(book,"lamp",0.047,0.022,0.025,0.004,0.135).rotation=Vector3(PI/2,-0.39,0)
	if not extended:soft(g,"night",0.304,0.787,-0.263,0.081,0.014,0.148,0.006).rotation.y=-0.23
	if not extended:b(g,"glass",0.304,0.795,-0.263,0.074,0.002,0.135).rotation.y=-0.23
	b(g,"steel",0,0.802,0.016,0.133,0.002,0.067)
	for i in 13:b(g,"lamp",-0.15+0.024*i,0.803,-0.119,0.002,0.002,0.13)
	cyl(g,"brass",-0.399,0.84,-0.228,0.021,0.083)
	cyl(g,"brass",-0.364,1.224,-0.215,0.034,0.036)
	cyl(g,"tea",0.38,0.891,-0.017,0.041,0.002)
	var mouse=soft(g,"lamp",0.248,0.799,0.013,0.058,0.04,0.096,0.018)
	mouse.rotation.y=-0.21

func cabinets(g):
	# A freestanding wall unit moves with the countertop.
	b(g,"wood",0,1.52,-0.29,1.34,1.29,0.034)
	b(g,"tiles",0,1.236,-0.265,1.326,0.698,0.021)
	b(g,"oldwhite",0,1.899,-0.141,1.344,0.666,0.309)
	for i in 3:
		var x=-0.447+i*0.447
		soft(g,"enamel",x,1.904,0.032,0.439,0.648,0.036,0.012)
		sphere(g,"brass",x+0.143,1.665,0.066,0.032,0.033,0.034)
	kitchen_strip=b(g,"bulb",0.195,1.553,-0.027,0.762,0.015,0.032)
	kitchen_glow=light(g,Vector3(0.215,1.445,0.008),"ffbb75",0.18,1.33,true)
	kitchen_glow.light_size=0.095
	kitchen_glow.omni_attenuation=1.03
	light(kitchen_glow,Vector3(0,0.083,0.25),"ffb66c",0.15,1.52).omni_attenuation=0.81
	var rail=cyl(g,"brass",-0.437,0.795,0.313,0.009,0.305)
	rail.rotation.z=PI/2
	for j in 7:
		var dx=-0.535+j*0.031
		var z=0.319+0.009*cos(j*2.6)
		soft(g,"linen",dx,0.627+0.014*sin(j*1.6),z,0.047,0.377,0.032,0.015,0.009)
		b(g,"sage",dx,0.463+0.014*sin(j*1.6),z+0.017,0.031,0.013,0.004)
	cyl(g,"jars",0.582,1.008,-0.166,0.038,0.208,0.03)
	cyl(g,"ivory",0.582,1.123,-0.166,0.018,0.028)
	if not extended:sphere(g,"dark",-0.11,1.027,-0.14,0.087,0.161,0.048)
	if not extended:b(g,"brass",-0.421,1.221,0.097,0.35,0.004,0.024)

func packing():
	cartons=group(self)
	for j in 2:
		var row=group(cartons,Vector3(0,j*0.391,0))
		row.rotation.y=j*0.11
		var w=0.51-0.095*j
		var d=0.55-0.09*j
		b(row,"packing",0,0.195,0,w,0.388,d)
		b(row,"tape",0,0.315,0,0.073,0.151,d+0.003)
		b(row,"tape",0,0.389,0,0.073,0.004,d)
		b(row,"oldwhite",0,0.213,-d/2-0.002,0.153,0.095,0.004)
		for i in 6:b(row,"dark",-0.041+i*0.015,0.211,-d/2-0.005,0.004+i*0.0006,0.047,0.002)
	contact(cartons,0.51,0.55,0.009,0.56)

func season(m):
	last_season=m.month
	var light_level=[0.35,0.28,0.31,0.48,0.61,0.69,0.78,0.84,0.78,0.63,0.49,0.33][m.month]
	snow.visible=m.month in [0,1,2,3]
	var blue=Color("82a6de").lerp(Color("f4dbae"),smoothstep(0.36,0.88,light_level))
	last_lamp=m.lamp
	worklight.visible=m.lamp
	desk_bulb.visible=m.lamp
	# The room loses warm bounce when the desk light goes out. The view
	# outside and interface keep their brightness, even in a winter month.
	day_light.light_color=blue if m.lamp else blue.lerp(Color("83aadd"),0.64)
	day_light.light_energy=(0.24+light_level*0.83)*(1.0 if m.lamp else 0.60)
	window_fill.light_energy=0.238 if m.lamp else 0.118
	skylight.light_energy=(0.155+light_level*0.25)*(1.0 if m.lamp else 0.26)
	environment.ambient_light_color=Color("a7b0be") if m.lamp else Color("829bc1")
	environment.ambient_light_energy=(0.285+light_level*0.23)*(1.0 if m.lamp else 0.27)
	warm_fill.light_energy=0.116 if m.lamp else 0.0
	hall_light.light_energy=0.202 if m.lamp else 0.034
	mats["yard"].albedo_color=Color("8799bc").lerp(Color("fff3dc"),light_level)
	kitchen_glow.light_energy=0.35 if light_level<0.7 else 0.18

func guide(task:Dictionary,m):
	var id=task.target
	if id<0 or id>3 or tinted[id]:return
	highlights[id].show()
	for part in highlights[id].get_children():
		part.material_override=mats["bad" if task.id=="fit" else "gold"]
	if task.id=="hinge":
		swings.show()
		var arc=m.hinge_test()[0]
		for k in swings.get_child_count():
			swings.get_child(k).material_override=mats["gold" if k*3<=arc else "bad"]
	if task.id=="chair":
		var space=groups[1].get_node("SpaceForChair")
		space.show()
		for part in space.get_children():part.material_override=mats["bad"]
