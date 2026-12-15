extends SceneTree
func _init():
	call_deferred("exercise")

func hit(g,k):
	var key=InputEventKey.new()
	key.physical_keycode=k
	key.pressed=true
	g._input(key)

func loadgame(savefile):
	var obj=load("res://flat.tscn").instantiate()
	obj.diary.path=savefile
	root.add_child(obj)
	obj.audio.silent=true
	return obj

func exercise():
	var file="user://first-run-test-%d.json" % OS.get_process_id()
	var g=loadgame(file)
	await process_frame
	assert(g.postcard and g.m.month==2 and g.m.plan==g.m.LEGACY)
	var lit=g.flat.environment.ambient_light_energy
	hit(g,KEY_L)
	assert(g.postcard and not g.m.lamp and not g.flat.worklight.visible)
	g.queue_free()
	await process_frame
	g=loadgame(file)
	await process_frame
	assert(g.postcard and not g.m.lamp and g.flat.environment.ambient_light_energy<lit*0.3)
	hit(g,KEY_L)
	assert(g.m.lamp and g.flat.worklight.visible and g.flat.environment.ambient_light_energy==lit)
	hit(g,KEY_ENTER)
	assert(not g.postcard)
	hit(g,KEY_N)
	assert(g.confirm_key==KEY_N and g.m.month==2)
	hit(g,KEY_ESCAPE)
	assert(not g.confirm_key and g.m.month==2)
	hit(g,KEY_C)
	hit(g,KEY_C)
	var ev=InputEventMouseButton.new()
	ev.button_index=MOUSE_BUTTON_LEFT
	ev.position=g.cam.unproject_position(g.flat.groups[0].position+Vector3.UP*0.50)
	ev.pressed=true
	g._input(ev)
	assert(g.sel==0)
	hit(g,KEY_T)
	g._input(ev)
	assert(g.sel==-1 and g.m.cat==0 and g.m.goal().is_empty())
	var snap=g.m.snapshot()
	g.queue_free()
	await process_frame
	g=loadgame(file)
	await process_frame
	assert(g.postcard and g.m.snapshot()==snap and g.m.month==2)
	hit(g,KEY_ENTER)
	hit(g,KEY_SPACE)
	assert(g.transitioning)
	await create_timer(2.9).timeout
	assert(g.m.month==3 and not g.transitioning)
	g.queue_free()
	await process_frame
	g=loadgame(file)
	await process_frame
	assert(g.m.month==3 and not g.postcard)
	hit(g,KEY_H)
	assert(g.hints and g.blocked())
	g.invoke(g.HUD.APPLY_EXAMPLE)
	assert(not g.blocked())
	hit(g,KEY_R)
	hit(g,KEY_R)
	assert(g.m.month==3 and g.m.snapshot()==snap)
	hit(g,KEY_N)
	hit(g,KEY_N)
	assert(g.m.month==0 and g.m.plan==g.m.START)
	g.queue_free()
	await process_frame
	DirAccess.remove_absolute(file)
	print("PASS: cold launch, January mouse, T, C, Space, light toggle and reload, R and N")
	quit()
