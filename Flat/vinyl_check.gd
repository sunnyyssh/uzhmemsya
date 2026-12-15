extends SceneTree
# Local checks never start a network request. Pass -- --online for a live audio test.
func _init():call_deferred("test")

func click(g,p:Vector2):
	var mouse=InputEventMouseButton.new()
	mouse.position=p
	mouse.button_index=MOUSE_BUTTON_LEFT
	mouse.pressed=true
	g._input(mouse)
	mouse.pressed=false
	g._input(mouse)

func test():
	var g=load("res://flat.tscn").instantiate()
	g.test_mode=true
	root.add_child(g)
	await process_frame
	g.audio.silent=true
	var m=g.music
	m.local_dir="user://vinyl-check-%d" % OS.get_process_id()
	m.set_muted(true)
	var menu=g.records
	assert(m.covers.size()==4 and m.SONGS.size()==7)
	assert(m.audio_url('data-tralbum="{&quot;trackinfo&quot;:[]}"',0)=="")
	for j in 12:
		g.m.month=j
		g.m.example()
		g.sync()
		var p=g.cam.unproject_position(g.deck.platter.global_position)
		assert(g.ui.hit(p)==0 and g.over_deck(p))
		assert(g.current.ok)
	g.m.month=9
	g.m.example()
	g.sync()
	var start=g.m.snapshot()
	var pos=g.cam.unproject_position(g.deck.platter.global_position)
	click(g,pos)
	assert(menu.active and g.sel<0 and m.state==m.State.IDLE)
	await process_frame
	var origin=menu.origin(g.ui)
	for i in 7:
		click(g,origin+menu.row(i).get_center())
		assert(menu.active and m.current==i and g.deck.jacket.albedo_texture==m.cover(i))
		assert(m.state==m.State.FAILED and m.error!="")
		await process_frame
	g.invoke(KEY_RIGHT)
	assert(m.current==0 and menu.active)
	g.invoke(KEY_LEFT)
	assert(m.current==6)
	g.invoke(KEY_SPACE)
	assert(menu.active and not g.transitioning)
	click(g,origin+menu.X_BUTTON.get_center())
	assert(not menu.active and g.m.snapshot()==start)
	g.enter()
	assert(g.first)
	var dir=g.deck.platter.global_position-g.cam.global_position
	g.pitch=asin(dir.normalized().y)
	g.yaw=atan2(-dir.x,-dir.z)
	g.view()
	var center=root.get_visible_rect().size/2
	assert(g.over_deck(center))
	click(g,Vector2(45,76))
	assert(menu.active and g.first and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE)
	var before=g.cam.transform
	var event=InputEventMouseMotion.new()
	event.relative=Vector2(230,110)
	event.position=origin+menu.row(1).get_center()
	g._input(event)
	await process_frame
	assert(g.cam.transform==before)
	g.invoke(KEY_ESCAPE)
	assert(not menu.active and g.first)
	g.invoke(KEY_F)
	assert(menu.active and g.first)
	g.invoke(KEY_ESCAPE)
	g.enter()
	assert(not g.first and g.m.snapshot()==start and not g.used.has(true))
	g.postcard_mode(true)
	click(g,g.cam.unproject_position(g.deck.global_transform*Vector3(0.25,0.19,-0.09)))
	assert(menu.active and g.postcard)
	g.invoke(KEY_ESCAPE)
	g.postcard_mode(false)
	m.stop()
	m.current=0
	m.changed.emit()
	m.speaker.finished.emit()
	assert(m.current==1)
	m.stop()
	if "--online" in OS.get_cmdline_user_args():
		m.online=true
		await live(g)
	g.queue_free()
	await process_frame
	await process_frame
	print("PASS: vinyl deck in 12 layouts, menu, record label, first person, postcard, mouse capture and controls")
	quit()

func live(g):
	var menu=g.records
	var m=g.music
	g.show_records(true)
	var origin=menu.origin(g.ui)
	click(g,origin+menu.row(6).get_center())
	var token=m.generation
	click(g,origin+menu.row(2).get_center())
	assert(m.current==2 and m.generation!=token)
	m._response(HTTPRequest.RESULT_SUCCESS,200,PackedStringArray(),PackedByteArray(),6,true,token)
	assert(m.current==2 and m.state==m.State.BUFFERING)
	click(g,origin+menu.row(2).get_center())
	assert(m.state==m.State.IDLE and m.pending==-1 and not m.speaker.playing)
	for i in 7:
		click(g,origin+menu.row(i).get_center())
		while m.state==m.State.BUFFERING:await create_timer(0.1).timeout
		assert(m.state==m.State.PLAYING and m.current==i and m.speaker.playing)
		assert(absf(m.duration()-m.SONGS[i][3])<3)
		print("PLAY ",i+1," ",m.SONGS[i][0],"  ",m.duration())
		var angle=g.deck.platter.rotation.y
		await create_timer(0.12).timeout
		assert(not is_equal_approx(g.deck.platter.rotation.y,angle))
		click(g,origin+menu.PLAY)
		assert(m.state==m.State.PAUSED and m.speaker.stream_paused)
		click(g,origin+menu.PLAY)
		assert(m.state==m.State.PLAYING)
	g.invoke(KEY_ESCAPE)
	assert(not menu.active and m.speaker.playing)
	m.speaker.seek(m.duration()-14)
	for i in 75:
		await create_timer(0.1).timeout
		if m.next_index==0:break
	if m.current==6:m.speaker.seek(m.duration()-0.35)
	for i in 300:
		await create_timer(0.1).timeout
		if m.current==0 and m.state==m.State.PLAYING:break
	assert(m.current==0 and m.speaker.playing and g.deck.jacket.albedo_texture==m.cover(0))
	m.stop()
	await create_timer(0.25).timeout
	print("PASS: full streams, fast selection, pause, resume, rotation, automatic 7 to 1")
