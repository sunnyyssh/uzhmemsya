extends SceneTree
# Automated smoke test for native scene, furniture and the full lease.
func _init():
	call_deferred("test")

func test():
	var scene=load("res://flat.tscn").instantiate()
	scene.test_mode=true
	root.add_child(scene)
	await process_frame
	assert(scene.audio.cues.size()==5 and scene.audio.cues.has("drill") and scene.audio.hum.stream.get_length()>1.9)
	# Non-realtime runs do not have a playback clock.
	scene.audio.silent=DisplayServer.get_name()=="headless"
	var m=scene.m
	check_passages()
	print("Camera ",scene.cam.position,"  viewport ",root.get_visible_rect().size)
	for i in 4:
		assert(m.fits(i,m.plan[i])=="")
		var pos=scene.cam.unproject_position(scene.flat.groups[i].position+Vector3.UP*m.HEIGHT[i]*0.79)
		print(m.ITEMS[i]," ",pos," -> ",scene.pick(pos))
		assert(scene.pick(pos)==i)
	assert(m.hinge_test()[0]==36 and m.hinge_test()[1]=="Мини-кухня")
	# The initial 34.5 cm aisle now fits the player. The door is still blocked.
	assert(m.access()==[true,true,true,true])
	assert(scene.current.id=="hinge" and not scene.current.ok)
	var cursor=scene.cam.unproject_position(scene.flat.groups[3].position+Vector3.UP)
	scene.start_move(3,cursor)
	assert(scene.flat.swings.visible)
	scene.rotate_held(0.347)
	assert(absf(sin(m.plan[3].z)+sin(0.347))<0.0001)
	scene.update_move(cursor+Vector2(-56.82,41.08))
	scene.stop_move(false)
	assert(m.plan[3]==m.START[3])
	assert(scene.current.id=="hinge" and not scene.flat.swings.visible)
	assert(m.fits(3,Vector3(m.plan[0].x,m.plan[0].y,0))=="Кровать")
	scene.inspect_flat()
	assert(scene.message.contains("36"))
	await create_timer(1.8).timeout
	scene.enter()
	scene._process(0.03)
	assert(scene.first)
	scene.enter()
	scene.start_move(3,cursor)
	scene.rotate_held(PI/2)
	scene.stop_move(true)
	print("Quarter turn ",m.hinge_test()," ",m.access())
	assert(m.hinge_test()[0]==92)
	assert(not scene.flat.swings.visible)
	assert(not m.access().has(false))
	await play_day(scene)
	assert(scene.used[1] and scene.used[2] and scene.used[3])
	await create_timer(2.8).timeout
	assert(m.month==1)
	assert(m.fits(2,m.plan[2])!="")
	# Manual moves using the same click offsets as the player. Neither item is snapped.
	for i in [3,2]:
		var point=scene.cam.unproject_position(scene.flat.groups[i].position+Vector3.UP*0.49)
		scene.start_move(i,point)
		var target=scene.pointer_at(point)+Vector2(-1.027,0.008)
		scene.update_move(scene.cam.unproject_position(Vector3(target.x,scene.grab_height,target.y)))
		scene.stop_move(true)
		assert(scene.sel==-1)
	assert(m.plan[2].x<0.7)
	assert(m.hinge_test()[0]==92)
	assert(not scene.flat.swings.visible)
	assert(not m.access().has(false))
	for cat in 3:
		m.cat=cat
		print("Cat ",cat," ",m.scores())
	await play_day(scene)
	await create_timer(2.8).timeout
	assert(m.month==2 and not scene.finished)
	m.plan=m.LEGACY.duplicate()
	m.cat=1
	scene.sync()
	assert(not scene.blocked())
	assert(m.access()==[true,true,true,true])
	scene.postcard_mode(true)
	assert(scene.flat.ceiling.visible and not scene.flat.walls[2].visible)
	for i in 4:
		var projected=scene.cam.unproject_position(scene.flat.groups[i].position+Vector3.UP*m.HEIGHT[i]*0.55)
		print("View ",i," ",projected)
		assert(scene.cam.is_position_in_frustum(scene.flat.groups[i].position+Vector3.UP*m.HEIGHT[i]*0.55))
	scene.postcard_mode(false)
	scene.inspect_flat()
	assert(not scene.transitioning and not m.goal().is_empty())
	var bed=scene.cam.unproject_position(scene.flat.groups[0].position+Vector3.UP*0.52)
	scene.start_move(0,bed)
	m.plan[0]=m.BED_SPOT
	scene.stop_move(true)
	assert(scene.sel<0 and scene.current.id=="overlap")
	assert(save_round_trip(scene))
	scene.start_move(0,bed)
	m.plan[0]=m.LEGACY[0]
	scene.stop_move(false)
	assert(m.plan[0]==m.BED_SPOT and scene.blocked())
	scene.undo()
	assert(not scene.blocked() and m.plan==m.LEGACY)
	assert(check_old_saves(scene))
	# Play the actual imported December arrangement through January.
	scene.start_move(0,bed)
	scene.rotate_held(PI)
	scene.stop_move(true)
	m.cat=0
	scene.sync()
	assert(m.goal()=="")
	assert(save_round_trip(scene))
	for j in range(2,12):
		assert(m.month==j and not scene.finished)
		if j>2:scene.example()
		assert(not scene.blocked() and m.goal().is_empty())
		assert(scene.flat.cartons.visible==m.boxes())
		assert(is_equal_approx(scene.flat.partition.position.x,m.right()+0.06))
		assert(not m.access().has(false))
		for i in 4:assert(m.reason(i).is_empty())
		for i in 3:assert(m.scores()[i]>=m.minimum(i))
		print("OK ",m.MONTHS[j]," ",m.AREA[j]," m2 ",m.scores()," ",m.hinge_test())
		scene.inspect_flat()
		assert(scene.transitioning)
		await create_timer(2.8).timeout
	assert(scene.finished and m.month==11)
	assert(save_round_trip(scene))
	scene.reset(true)
	# Fixed FPS completes the finale before real-time input cooldown expires.
	scene.busy_until=0
	assert(m.month==0 and m.plan==m.START and not scene.finished)
	for j in 12:
		m.month=j
		scene.example()
		check_lighting(scene)
		assert(m.goal()=="" and not scene.blocked() and not m.access().has(false))
		for i in 4:assert(m.reason(i)=="")
		for i in 3:assert(m.scores()[i]>=m.minimum(i))
	scene.queue_free()
	await process_frame
	print("PASS: 12 months, lighting, placement, actions, overlapping and legacy saves, finale")
	quit()

func play_day(scene):
	scene.enter()
	assert(scene.first)
	for id in [3,2,1,0]:
		var pose=scene.m.plan[id]
		# Stand at a reachable side, then aim the first-person camera at the object.
		var offset=[Vector2(0.86,0.10),Vector2(0.36,0.72),Vector2(0,0.86),Vector2(-0.2,0.96)][id]
		var target=scene.m.to_room(pose,offset)
		assert(scene.m.can_walk(target))
		assert(scene.m.in_reach(target,id))
		scene.visitor=target
		var look=Vector3(pose.x,scene.m.HEIGHT[id]*0.68,pose.y)-Vector3(target.x,1.51,target.y)
		scene.yaw=atan2(-look.x,-look.z)
		scene.pitch=asin(look.normalized().y)
		scene.view()
		var hit=scene.pick(scene.get_viewport().get_visible_rect().size/2)
		print("First-person action #",id," at ",target," aiming at ",hit)
		assert(hit==id)
		scene.use_item(hit)
		if id!=0:await create_timer(1.86).timeout
		if id==3:assert(not scene.flat.broth.visible)
		if id==2:assert(scene.flat.plate.visible)
	assert(not scene.first)

func save_round_trip(scene):
	var store=load("res://diary.gd").new()
	store.path="user://trial-%s.json" % OS.get_process_id()
	var m=scene.m
	assert(store.write(m,scene.opening,scene.finished,scene.used,true))
	assert(store.write(m,scene.opening,scene.finished,scene.used,true))
	var fresh=load("res://layout.gd").new()
	var restored=store.read_into(fresh)
	assert(restored.size()==4 and restored[0]==scene.opening)
	assert(restored[1]==scene.finished and restored[2]==scene.used and restored[3])
	assert(fresh.month==m.month and fresh.snapshot()==m.snapshot())
	assert(DirAccess.remove_absolute(store.path)==OK)
	print("Save roundtrip OK, month ",fresh.month+1)
	return true

func check_lighting(scene):
	var f=scene.flat
	var m=scene.m
	var snap=m.snapshot()
	m.lamp=true
	scene.sync()
	var lit=[f.environment.ambient_light_energy,f.skylight.light_energy,f.day_light.light_energy,f.hall_light.light_energy]
	var yard=f.mats["yard"].albedo_color
	assert(f.worklight.visible and f.desk_bulb.visible)
	scene.invoke(KEY_L)
	assert(not m.lamp and not f.worklight.visible and not f.desk_bulb.visible)
	assert(f.environment.ambient_light_energy<lit[0]*0.3 and f.skylight.light_energy<lit[1]*0.3)
	assert(f.day_light.light_energy>0 and f.day_light.light_energy<lit[2]*0.7)
	assert(f.hall_light.light_energy<lit[3]*0.2 and f.warm_fill.light_energy==0.0)
	assert(f.mats["yard"].albedo_color==yard)
	scene.sync()
	assert(f.environment.ambient_light_energy<lit[0]*0.3)
	scene.invoke(KEY_Z)
	assert(m.lamp and f.worklight.visible and f.desk_bulb.visible)
	assert(lit==[f.environment.ambient_light_energy,f.skylight.light_energy,f.day_light.light_energy,f.hall_light.light_energy])
	m.restore(snap)
	scene.sync()

func check_old_saves(scene):
	var store=load("res://diary.gd").new()
	store.path="user://legacy-test-%d.json" % OS.get_process_id()
	var old=load("res://layout.gd").new()
	var fresh=load("res://layout.gd").new()
	old.month=7
	old.example()
	var opening=old.snapshot()
	old.plan[0]=Vector3(-20,0,PI)
	old.plan[1]=Vector3(-1.25,-1.27,0)
	old.lamp=false
	assert(store.write(old,opening,false,scene.used,true))
	var data=store.read_into(fresh)
	assert(data[0]==opening and fresh.month==7 and not fresh.lamp)
	assert(fresh.plan[0]==opening[0][0] and fresh.plan[1]==old.plan[1])
	assert(fresh.checklist()[0].id=="overlap")
	old.month=11
	old.example()
	old.plan[2]=Vector3(-20,0,-0.46)
	assert(store.write(old,old.snapshot(),false,scene.used,false))
	data=store.read_into(fresh)
	assert(fresh.fixed_hit(2,fresh.plan[2])=="" and data[0]==fresh.snapshot())
	assert(DirAccess.remove_absolute(store.path)==OK)
	return true

# A tight August room. Check the same path by walking it and by pressing Space.
func check_passages():
	var m=load("res://layout.gd").new()
	m.month=9
	m.cat=1
	m.plan=[Vector3(-1.27336,-0.41517,PI),Vector3(-1.39810,1.26654,1.63265),
		Vector3(-0.10293,-0.69216,-PI/2),Vector3(-0.09128,0.60238,0)]
	assert(m.next_rule(m.checklist()).ok)
	assert(m.access()==[true,true,true,true])
	for fps in [20,60,120]:
		assert(walk_aisle(m,-0.60,fps).y< -0.5)
	# Slide both edges together across the old sampling grid. A straight
	# aisle at the threshold should pass regardless of its position.
	for offset in [-0.027,-0.013,0.0,0.011]:
		for cm in [31.9,32.0,32.5,36.0]:
			var edge=-0.76+offset
			m.plan[0].x=edge-m.DIM[0].x/2
			m.plan[2].x=edge+cm/100.0+m.DIM[2].y/2
			m.plan[3].x=edge+cm/100.0+m.DIM[3].x/2
			var wide=cm>=32.0
			var reach=m.access()
			assert(reach[0]==wide and reach[2]==wide)
			var point=walk_aisle(m,edge+cm/200.0,60)
			assert((point.y< -0.5)==wide)
			if not wide:
				var row=m.next_rule(m.checklist())
				assert(row.id=="path" and row.problem.contains("32 см"))
	# Slightly rotated fridge blocks the aisle until the bed moves.
	m.plan[0].x=-1.27336
	m.plan[2].x=-0.10293
	m.plan[3]=Vector3(-0.17754,0.47703,0.01598)
	assert(not m.access()[2] and walk_aisle(m,-0.62,60).y>0)
	m.plan[0].x-=0.05
	assert(m.next_rule(m.checklist()).ok and walk_aisle(m,-0.66,60).y< -0.5)
	print("Passage width, angled fridge and walking at 20/60/120 fps OK")

func walk_aisle(m,x:float,fps:int)->Vector2:
	var pt=m.ENTRANCE
	var stride=1.58/fps
	for j in ceili((pt.x-x)/stride):
		pt=m.walk_from(pt,Vector2(-minf(stride,pt.x-x),0))
		assert(m.can_walk(pt))
	for j in ceili(2.4/stride):
		pt=m.walk_from(pt,Vector2(0,-stride))
		assert(m.can_walk(pt))
	return pt
