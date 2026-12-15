extends Node3D
# A wall-mounted deck. Local +Z points into the room.
var music
var platter:Node3D
var arm:Node3D
var lamp:MeshInstance3D
var jacket:StandardMaterial3D
var indicator_on:Material
var indicator_off:Material
var visual_id=-1
const BODY=AABB(Vector3(-0.435,-0.01,-0.22),Vector3(0.87,0.19,0.44))
const SLEEVE=AABB(Vector3(0.092,0.07,-0.21),Vector3(0.33,0.34,0.18))
const SITES=[1.17,0.69,0.20,-0.29,1.52,-1.23]

func build(f,radio):
	music=radio
	f.walls[3].add_child(self)
	position=Vector3(-SITES[0],1.30,-1.754)
	f.paint("ebony","191819",0.30,0.28)
	f.paint("vinyl","13141a",0.18,0.34)
	f.paint("groove","373641",0.24,0.48)
	f.paint("chrome","ccc7bc",0.22,0.80)
	f.paint("fascia","b9aa8e",0.44,0.48)
	indicator_on=f.paint("pilot","ff8a36",0.4,0,2.4)
	indicator_off=f.mats["red"]
	jacket=f.paint("sleeve","ffffff",0.77)
	jacket.albedo_texture=music.cover(0)
	jacket.emission_enabled=true
	jacket.emission=Color.WHITE
	jacket.emission_energy_multiplier=0.16
	jacket.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	jacket.cull_mode=BaseMaterial3D.CULL_DISABLED
	# Walnut shelf with steel angle brackets.
	f.b(self,"wood",0,0,0,0.89,0.04,0.454)
	f.b(self,"oak",0,0,0.228,0.89,0.031,0.006)
	for x in [-0.356,0.356]:
		f.b(self,"lamp",x,-0.114,-0.207,0.027,0.188,0.017)
		f.b(self,"lamp",x,-0.117,-0.096,0.021,0.283,0.014).rotation.x=0.85
	# A tilted paper sleeve, showing the same edition as the centre label.
	var stand=f.group(self,Vector3(0.25,0.18,-0.092))
	stand.rotation.x=-0.48
	f.b(stand,"ivory",0,0,0,0.32,0.32,0.009)
	f.b(stand,"sleeve",0,0,0.005,0.318,0.318,0.002)
	f.b(self,"brass",0.25,0.043,0.009,0.335,0.028,0.023)
	# Wooden plinth, brushed front, strobe, speed selector, power and volume.
	var deck=f.group(self,Vector3(-0.167,0,0.01))
	for x in [-0.19,0.19]:
		for z in [-0.131,0.131]:f.cyl(deck,"ebony",x,0.034,z,0.024,0.028)
	f.soft(deck,"wood",0,0.079,0,0.497,0.075,0.384,0.011)
	f.b(deck,"lamp",0,0.119,0,0.474,0.008,0.362)
	f.b(deck,"fascia",0,0.079,0.193,0.474,0.054,0.006)
	f.b(deck,"ebony",-0.136,0.08,0.197,0.143,0.03,0.004)
	for k in range(13):
		f.b(deck,"fascia",-0.195+k*0.01,0.079,0.20,0.002,0.009 if k%3 else 0.016,0.002)
	for x in [0.104,0.164,0.205]:
		f.cyl(deck,"chrome",x,0.078,0.207,0.019 if x==0.104 else 0.014,0.023).rotation.x=PI/2
		f.b(deck,"ebony",x,0.088,0.22,0.002,0.01,0.002)
	f.b(deck,"ebony",0.20,0.126,0.085,0.008,0.007,0.128)
	f.b(deck,"chrome",0.2,0.133,0.061,0.038,0.011,0.018)
	lamp=f.sphere(deck,"red",-0.211,0.135,0.145,0.017,0.014,0.017)
	f.cyl(deck,"chrome",-0.211,0.129,0.145,0.012,0.009)
	platter=f.group(deck,Vector3(-0.055,0.132,0))
	for data in [["chrome",0.163,0.0,0.016],["ebony",0.161,0.009,0.006],["vinyl",0.156,0.014,0.005]]:
		var drum=f.cyl(platter,data[0],0,data[2],0,data[1],data[3])
		drum.mesh.radial_segments=80
	for k in 15:
		var r=0.073+k*0.0054
		ring(f,r-0.0007,r,0.0169,"groove")
	ring(f,0.0,0.067,0.0174,"sleeve")
	f.cyl(platter,"chrome",0,0.022,0,0.0047,0.013)
	f.cyl(deck,"ebony",0.15,0.14,-0.119,0.04,0.035)
	arm=f.group(deck,Vector3(0.15,0.167,-0.119))
	f.cyl(arm,"chrome",0,0,0,0.026,0.03)
	f.cyl(arm,"chrome",0,0.008,0.10,0.0054,0.30).rotation.x=PI/2
	f.cyl(arm,"ebony",0,0.008,-0.042,0.019,0.033).rotation.x=PI/2
	f.b(arm,"chrome",-0.007,0.008,0.245,0.025,0.012,0.04).rotation.y=-0.24
	f.b(arm,"ebony",-0.008,-0.005,0.252,0.019,0.016,0.026)
	f.b(arm,"red",-0.008,-0.014,0.252,0.013,0.006,0.012)
	music.changed.connect(sync_album)
	sync_album()

func ring(f,inner:float,outer:float,y:float,material:String):
	var mesh=ArrayMesh.new()
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	var vertices=PackedVector3Array()
	var normals=PackedVector3Array()
	var uvs=PackedVector2Array()
	for i in 81:
		var d=Vector2.from_angle(i*TAU/80)
		for r in [outer,inner]:
			vertices.append(Vector3(r*d.x,0,r*d.y))
			normals.append(Vector3.UP)
			uvs.append(Vector2(0.5,0.5)+d*(r/(2*outer)))
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_TEX_UV]=uvs
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP,data)
	f.mesh(platter,mesh,Vector3(0,y,0),material).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func sync_album():
	if visual_id!=music.current:
		visual_id=music.current
		jacket.albedo_texture=music.cover(visual_id)
		jacket.emission_texture=jacket.albedo_texture
		platter.rotation.y=0
	lamp.material_override=indicator_on if music.state==music.State.PLAYING else indicator_off

func _process(dt):
	if music.state==music.State.PLAYING:
		platter.rotation.y=wrapf(platter.rotation.y-dt*TAU*5.0/9.0,-PI,PI)
	var on_record=music.state in [music.State.PLAYING,music.State.PAUSED]
	var angle=-0.43-0.29*music.at()/maxf(1.0,music.duration()) if on_record else 0.0
	arm.rotation.y=move_toward(arm.rotation.y,angle,dt*1.6)

func place(m):
	# A high fridge or cupboard may occupy the wall. Keep the existing floor puzzle intact.
	for z in SITES:
		var ok=true
		for i in [2,3]:
			if m.intersect(Vector3(-1.75,z,0),Vector2(0.50,0.90),m.plan[i],m.DIM[i]):
				ok=false
				break
		if ok:
			position.x=-z
			return

func hit_at(origin:Vector3,direction:Vector3):
	if not is_visible_in_tree():return null
	var inv=global_transform.affine_inverse()
	var a=inv*origin
	var ray=inv.basis*direction
	var hit=BODY.intersects_ray(a,ray)
	var art=SLEEVE.intersects_ray(a,ray)
	if art!=null and (hit==null or a.distance_squared_to(art)<a.distance_squared_to(hit)):hit=art
	return global_transform*hit if hit!=null else null
