extends SceneTree
# Exercise real button and motion events, including motion with no button held.
func _init():call_deferred("test")

func motion(g,p):
	var e=InputEventMouseMotion.new()
	e.position=p
	e.relative=p-g.ui.pointer
	e.button_mask=MOUSE_BUTTON_MASK_LEFT if g.pressed else 0
	g._input(e)

func mouse(g,p,down,button=MOUSE_BUTTON_LEFT):
	var e=InputEventMouseButton.new()
	e.position=p
	e.button_index=button
	e.pressed=down
	g._input(e)

func click(g,p):
	mouse(g,p,true)
	mouse(g,p,false)

func projected(g,pose):
	return g.cam.unproject_position(Vector3(pose.x+g.grabbed.x,g.grab_height,pose.y+g.grabbed.y))

func test():
	var g=load("res://flat.tscn").instantiate()
	g.test_mode=true
	root.add_child(g)
	await process_frame
	g.audio.silent=true
	var m=g.m
	# All heights follow on the very first mouse move after a click.
	for i in 4:
		var old=m.plan[i]
		var point=g.cam.unproject_position(g.flat.groups[i].position+Vector3.UP*m.HEIGHT[i]*0.55)
		assert(g.ui.hit(point)==0)
		click(g,point)
		assert(g.sel==i and not g.pressed)
		motion(g,point+Vector2(1.0,0.0))
		assert(m.plan[i]!=old)
		for p in [point+Vector2(-20,11),point+Vector2(26,34),point+Vector2(-51,-17)]:
			motion(g,p)
			assert(projected(g,m.plan[i]).distance_to(p)<0.02)
		mouse(g,point,true,MOUSE_BUTTON_RIGHT)
		mouse(g,point,false,MOUSE_BUTTON_RIGHT)
		assert(g.sel<0 and m.plan[i]==old)
	print("Grab anchor and cancel OK for four items")
	var fridge=g.cam.unproject_position(g.flat.groups[3].position+Vector3.UP)
	click(g,fridge)
	var clash=projected(g,Vector3(1.91,0.35,0))
	motion(g,clash)
	assert(m.fits(3,m.plan[3])!="")
	click(g,clash)
	assert(g.sel==3 and not g.pressed)
	var next=projected(g,Vector3(1.24,0.48,0))
	motion(g,next)
	assert(absf(m.plan[3].x-1.24)<0.001)
	var seen=m.plan[3]
	click(g,next)
	assert(g.sel==-1 and m.plan[3].is_equal_approx(seen))
	motion(g,next+Vector2(32,32))
	assert(m.plan[3].is_equal_approx(seen))
	g.undo()
	assert(m.plan[3]==m.START[3])
	mouse(g,fridge,true)
	motion(g,next)
	assert(g.pressed and g.dragging)
	mouse(g,next,false)
	assert(g.sel==-1 and m.plan[3].is_equal_approx(seen))
	print("Invalid retry, second click without jump, undo and held drag OK")
	check_stack(g)
	m.month=7
	m.cat=1
	m.plan=[Vector3(-1.43,0.70,PI),Vector3(-1.25,-1.27,0),Vector3(0.14,-1.03,-PI/2),Vector3(0.12,0.31,0)]
	g.sync()
	assert(not g.hints and g.ui.ghost==-1 and g.ui.target==-1)
	assert(g.ui.title.contains("Стол ближе ко входу") and not g.ui.detail.contains("кровать"))
	var initial=m.snapshot()
	# First try the desk on the bed via the optional guide.
	g.invoke(KEY_H)
	assert(g.advice.step=="desk" and g.ui.target==1 and g.ui.ghost==1)
	assert(m.snapshot()==initial and g.ui.hint_body.contains("Временно"))
	click(g,g.ui.marker.get_center())
	assert(g.sel==1 and not g.pressed)
	g.invoke(KEY_R)
	assert(is_equal_approx(m.plan[1].z,PI/2))
	var desk=projected(g,m.DESK_SPOT)
	motion(g,desk)
	assert(m.plan[1].is_equal_approx(m.DESK_SPOT))
	assert(g.ui.hint_heading.contains("временно"))
	click(g,desk)
	assert(g.sel<0 and g.ui.ghost==0 and g.current.id=="overlap")
	assert(g.advice.step=="bed" and not g.ui.marker.has_area())
	g.invoke(KEY_Z)
	assert(m.snapshot()==initial and g.conflicts.is_empty())
	g.invoke(KEY_H)
	# The opposite order must work with hints off and no spare floor space.
	var bed=g.cam.unproject_position(g.flat.groups[0].position+Vector3.UP*0.52)
	mouse(g,bed,true)
	assert(g.sel==0)
	var drop=projected(g,m.BED_SPOT)
	motion(g,drop)
	assert(g.dragging and g.flat.tinted==[true,true,false,false])
	mouse(g,drop,false)
	assert(g.sel<0 and g.current.id=="overlap" and not g.hints and g.ui.ghost==-1)
	assert(g.flat.tinted==[true,true,false,false] and g.ui.context.contains("названию"))
	assert(not g.ui.marker.has_area())
	g.invoke(KEY_SPACE)
	assert(not g.transitioning and g.message.contains("пересекается"))
	g.invoke(KEY_TAB)
	assert(not g.first)
	g.invoke(KEY_V)
	assert(not g.postcard)
	var aim=g.cam.unproject_position(Vector3(-1.37,0.55,-1.1))
	motion(g,Vector2(12,420))
	assert(g.ui.choice_rows.is_empty())
	motion(g,aim)
	assert(g.ui.choice_rows.keys()==[0,1])
	var choice=g.ui.choice_rows[1].get_center()
	for k in range(1,11):
		motion(g,aim.lerp(choice,k*0.1))
		assert(g.ui.choice_rows[1].get_center()==choice)
	assert(g.ui.hit(choice)==g.HUD.CHOOSE+1)
	click(g,choice)
	assert(g.sel==1 and not g.pressed and g.ui.choice_rows.is_empty())
	g.invoke(KEY_R)
	desk=projected(g,m.DESK_SPOT)
	motion(g,desk)
	assert(g.flat.tinted==[false,false,false,false])
	click(g,desk)
	assert(g.sel<0 and g.current.ok and m.plan[1].is_equal_approx(m.DESK_SPOT))
	g.invoke(KEY_Z)
	assert(g.current.id=="overlap" and g.flat.tinted==[true,true,false,false])
	motion(g,aim)
	choice=g.ui.choice_rows[1].get_center()
	mouse(g,choice,true)
	g.invoke(KEY_R)
	desk=projected(g,m.DESK_SPOT)
	motion(g,desk)
	mouse(g,desk,false)
	assert(g.sel<0 and g.current.ok and g.conflicts.is_empty())
	g.inspect_flat()
	await create_timer(2.9).timeout
	assert(m.month==8 and not g.hints and not g.ui.hint_box.has_area())
	g.queue_free()
	await process_frame
	print("PASS: click and drag, walls, both June swap orders, labels, undo and July")
	quit()

func check_stack(g):
	var m=g.m
	var f=g.flat
	m.plan=[Vector3.ZERO,Vector3(0,0,0.23),Vector3.ZERO,Vector3(0,0,PI/2)]
	m.lamp=false
	g.sync()
	var stack=m.snapshot()
	var top=g.cam.unproject_position(Vector3(0,2.1,0))
	assert(g.pick(top)==2)
	motion(g,top)
	assert(g.ui.choice_rows.keys()==[0,1,2,3])
	for i in 4:
		assert(f.tinted[i] and f.highlights[i].visible)
		assert(not f.conflict_parts[i].is_empty())
		for part in f.conflict_parts[i]:
			var material=part[0].material_override
			assert(material==part[2] and material!=part[1])
			assert(material.albedo_color.a<0.6 and material.emission_enabled)
			assert(material.emission.r>material.emission.g)
			assert(part[0].cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	g.invoke(KEY_F1)
	assert(g.ui.help and not g.ui.chooser.has_area())
	g.invoke(KEY_ESCAPE)
	assert(g.ui.choice_rows.size()==4)
	var label=g.ui.choice_rows[0].get_center()
	motion(g,label)
	click(g,label)
	assert(g.sel==0 and g.grabbed==Vector2.ZERO)
	assert(projected(g,m.plan[0]).distance_to(label)<0.02)
	g.invoke(KEY_ESCAPE)
	assert(m.snapshot()==stack)
	motion(g,top)
	click(g,g.ui.choice_rows[0].get_center())
	var dest=projected(g,m.START[0])
	motion(g,dest)
	click(g,dest)
	assert(g.sel<0 and f.tinted==[false,true,true,true])
	for part in f.conflict_parts[0]:
		assert(part[0].material_override==part[1] and part[0].cast_shadow==part[3])
	g.invoke(KEY_Z)
	assert(m.snapshot()==stack and g.conflicts.size()==4)
	# Each neighbour touches only the next object, at arbitrary angles.
	m.plan=[Vector3(-1.26,0,0),Vector3(-0.31,0,0.17),Vector3(0.65,0,0),Vector3(1.47,0,0.38)]
	g.sync()
	assert(g.conflicts=={0:[1],1:[0,2],2:[1,3],3:[2]})
	motion(g,g.cam.unproject_position(Vector3(-1.26,0.53,0)))
	assert(g.ui.choice_rows.keys()==[0,1,2,3])
	m.plan[2].x=0.93
	m.plan[1].x=-0.65
	g.sync()
	assert(g.conflicts=={0:[1],1:[0],2:[3],3:[2]})
	assert(g.ui.choice_rows.keys()==[0,1])
	motion(g,g.cam.unproject_position(Vector3(1.47,1.5,0)))
	assert(g.ui.choice_rows.keys()==[2,3])
	m.plan=m.START.duplicate()
	m.lamp=true
	g.sync()
	assert(g.ui.choice_rows.is_empty() and not f.tinted.has(true))
	for i in 4:
		for part in f.conflict_parts[i]:assert(part[0].material_override==part[1])
	print("Four items, partial separation, multiple pairs and material restoration OK")
