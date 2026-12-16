extends SceneTree
# Drive the visible buttons and pointer rather than calling puzzle solutions.
func _init():call_deferred("test")

func click(g,p):
	var ev=InputEventMouseButton.new()
	ev.button_index=MOUSE_BUTTON_LEFT
	ev.position=p
	ev.pressed=true
	g._input(ev)
	ev.pressed=false
	g._input(ev)

func box(g,code):
	for item in g.ui.buttons:
		if item[0]==code:return item[1]
	return Rect2()

func test():
	var g=load("res://flat.tscn").instantiate()
	g.test_mode=true
	root.add_child(g)
	await process_frame
	g.audio.silent=true
	var m=g.m
	m.month=2
	m.plan=m.LEGACY.duplicate()
	m.cat=1
	g.postcard_mode(true)
	assert(g.ui.title.contains("год"))
	click(g,box(g,KEY_B).get_center())
	assert(g.cat_view and g.cam.fov==39)
	click(g,box(g,KEY_B).get_center())
	assert(g.postcard and not g.cat_view)
	click(g,box(g,KEY_ENTER).get_center())
	assert(not g.postcard and g.current.id=="zone")
	assert(not g.hints and not g.ui.highlight_zone and not g.ui.marker.has_area())
	assert(g.ui.hint_heading=="" and not box(g,g.HUD.APPLY_EXAMPLE).has_area())
	var initial=m.snapshot()
	var objective=g.ui.title
	assert(objective.begins_with("Задание"))
	click(g,box(g,KEY_H).get_center())
	assert(g.hints and g.ui.hint_box.has_area() and g.ui.title==objective and m.snapshot()==initial)
	assert(g.rows.size()==3 and g.ui.highlight_zone and g.ui.target==0)
	assert(g.ui.marker_text=="Подушка" and g.ui.marker.has_area())
	assert(g.ui.hint_body.contains("кровати"))
	click(g,box(g,KEY_F1).get_center())
	assert(g.ui.help)
	click(g,box(g,KEY_F1).get_center())
	assert(not g.ui.help)
	click(g,box(g,200).get_center())
	assert(g.sel==0 and box(g,KEY_T).has_area())
	click(g,box(g,KEY_T).get_center())
	assert(g.sel==0 and g.rows[0].ok and g.ui.hint_heading.contains("На месте"))
	click(g,box(g,KEY_ENTER).get_center())
	assert(g.sel==-1 and g.current.id=="cat")
	assert(g.ui.marker_text=="Барсик")
	click(g,box(g,KEY_C).get_center())
	assert(g.current.id=="cat" and m.cat==2)
	click(g,box(g,KEY_C).get_center())
	assert(g.current.ok and m.cat==0 and g.ui.positive)
	assert(box(g,KEY_SPACE).has_area() and g.ui.title.contains("месяц"))
	click(g,box(g,KEY_SPACE).get_center())
	assert(g.transitioning)
	await create_timer(2.9).timeout
	assert(m.month==3 and g.current.id=="fit" and not g.hints and not g.ui.hint_box.has_area())
	print("January by mouse only OK. February ",g.ui.title," / ",g.ui.detail)
	g.busy_until=0
	for j in 12:
		m.month=j
		m.example()
		g.sync()
		assert(g.current.ok and box(g,KEY_SPACE).has_area())
		assert(g.rows.all(func(q):return q.ok))
		g.enter()
		assert(g.first and g.ui.first_step==3)
		g.enter()
		if j<11:
			m.month+=1
			g.sync()
			assert(not g.current.ok)
			print(m.MONTHS[m.month]," / ",g.current.id," / ",g.ui.detail)
			assert(not g.ui.title.is_empty() and not g.ui.detail.is_empty())
			assert(not g.ui.marker.has_area() and box(g,KEY_H).has_area())
			assert(not g.ui.highlight_zone and g.ui.ghost==-1 and g.ui.target==-1)
			var before=m.snapshot()
			var title=g.ui.title
			g.invoke(KEY_H)
			assert(g.ui.hint_box.has_area() and not g.ui.hint_body.is_empty())
			assert(g.ui.title==title)
			g.invoke(KEY_H)
			assert(g.ui.title==title and not g.ui.hint_box.has_area() and g.ui.hint_body=="")
			assert(m.snapshot()==before)
	m.month=2
	m.plan=m.LEGACY.duplicate()
	m.cat=1
	g.sync()
	g.invoke(KEY_H)
	var pos=g.ui.marker.get_center()
	click(g,pos)
	assert(g.sel==0)
	g.invoke(KEY_ESCAPE)
	assert(g.sel==-1)
	m.month=0
	m.plan=m.START.duplicate()
	g.sync()
	assert(g.current.id=="hinge" and g.flat.swings.visible)
	g.invoke(KEY_H)
	assert(not g.flat.swings.visible and m.plan==m.START)
	g.invoke(g.HUD.APPLY_EXAMPLE)
	assert(m.plan==m.START)
	g.invoke(KEY_H)
	click(g,box(g,g.HUD.APPLY_EXAMPLE).get_center())
	assert(g.current.ok)
	g.invoke(KEY_Z)
	assert(g.current.id=="hinge")
	g.queue_free()
	await process_frame
	print("PASS: 12 goal lists, opt-in hints, mouse controls, 3D labels, help and close-up")
	quit()
