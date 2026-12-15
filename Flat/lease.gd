extends "res://main.gd"
var save_path="user://lease-v4.dat"
var new_campaign=true
var page="home"
var exists=false
var issue=""
var hot=-1
var before=[]
var spin=0.0
var cursor=Vector2.ZERO
var tween:Tween
var animation=0.0
var clock=0.0
var moving_deck=false
var inventory=false
var saved_data=[]
var photo
var tv=false
var cat_hint=0.0
var drag_width=0.0
var layer_mode=0
var entry_swing=[90,""]
var closet_swing={}
func _ready():
	flat.free()
	ui.free()
	flat=preload("res://rooms.gd").new()
	ui=preload("res://lease_ui.gd").new()
	m=preload("res://lease_plan.gd").new()
	if not test_mode:
		DisplayServer.set_icon(flat.png("res://art/window.png"))
	if disk_enabled():read_games()
	add_child(audio)
	music.online=not test_mode
	add_child(music)
	music.speaker.bus=audio.bus
	music.set_muted(audio.silent)
	add_child(flat)
	flat.furnish(m,deck,music)
	add_child(cam)
	cam.current=true
	cam.near=.023
	cam.far=60
	add_child(ui)
	opening=m.snapshot()
	audio.start()
	sync()
var games={}
var active_slot=0
var last_slot=0
var revision=0
var list_page=0

func disk_enabled():
	return not test_mode or save_path.begins_with("user://test-")

func slot_file(id):
	return save_path if id==1 else save_path.get_basename()+"-slot-%d.dat"%id

func arrival_file():
	return "user://arrival.png" if active_slot==1 else slot_file(active_slot).get_basename()+".png"

func read_games():
	# Version 0.8.2's single file remains the first game, with its original photo.
	var ids=[1]
	var prefix=save_path.get_file().get_basename()+"-slot-"
	for name in DirAccess.get_files_at(save_path.get_base_dir()):
		if not name.begins_with(prefix) or not name.ends_with(".dat"):continue
		var id=name.trim_prefix(prefix).trim_suffix(".dat").to_int()
		if id>1 and name==slot_file(id).get_file():ids.append(id)
	for id in ids:
		var path=slot_file(id)
		if not FileAccess.file_exists(path):continue
		last_slot=maxi(last_slot,id)
		var file=FileAccess.open(path,FileAccess.READ)
		if not file:continue
		var data=file.get_var(false)
		if not (data is Array and data.size() in [7,8] and data[0] in range(12) and data[1] is Array and data[1].size()==7 and data[1][0] is Array and data[1][0].size()==16):continue
		var order=file.get_64() if file.get_position()+8<=file.get_length() else 0
		games[id]=data
		if not exists or order>revision:
			revision=order
			active_slot=id
			saved_data=data
			exists=true
	if exists:
		audio.silent=saved_data[5]
		music.volume=saved_data[6]

func store_progress():
	if sel>=0 or transitioning:return
	if page=="" or page=="end":
		saved_data=[m.month,m.snapshot(),opening,finished,used.duplicate(),audio.silent,music.volume,m.modern]
		exists=true
	if not exists:return
	saved_data[5]=audio.silent
	saved_data[6]=music.volume
	games[active_slot]=saved_data
	if not disk_enabled():return
	var path=slot_file(active_slot)
	var file=FileAccess.open(path+".tmp",FileAccess.WRITE)
	saved=false
	if file:
		file.store_var(saved_data)
		revision+=1
		file.store_64(revision)
		file.flush()
		var ok=file.get_error()==OK
		file.close()
		saved=ok and DirAccess.rename_absolute(path+".tmp",path)==OK

func split_at(month):
	return m.split_x(month)
func width_view():
	var edge=m.right()
	for i in m.plan.size():edge=maxf(edge,m.plan[i].x+m.extent(m.footprint_size(i),m.plan[i].z).x/2)
	return edge
func view():
	var edge=m.right()
	var split=split_at(m.month)
	var width=width_view() if sel<0 else maxf(m.right(),drag_width)
	if transitioning:
		edge=lerpf(edge,m.right_at(m.month+1),animation)
		split=lerpf(split,split_at(m.month+1),animation)
	var home=page in ["home","options","games"]
	flat.contract.visible=home
	flat.groups[10].visible=not home
	flat.architecture(m,edge,split,first or cat_view or home or postcard)
	if cat_view:
		cam.fov=39
		cam.position=flat.pet.global_transform*Vector3(-.02,.295,.551)
		cam.look_at(flat.pet.global_position+Vector3.UP*.053)
	elif home:
		cam.fov=54
		cam.position=Vector3(-.24,1.42,.49)
		cam.look_at(Vector3(-1.68,1.05,-1.62))
	elif first:
		cam.fov=73
		cam.position=Vector3(visitor.x,1.51,visitor.y)
		cam.rotation=Vector3(pitch,yaw,0)
	elif postcard:
		cam.fov=69
		cam.position=Vector3(-.25,1.9,2.52)
		cam.look_at(Vector3(-.48,.9,-.35))
	else:
		cam.fov=51
		var focus=Vector3((width+m.west())*.5,.75,0)
		var d=radius*maxf(1.0,(width+2)/5.25)
		cam.position=focus+d*Vector3(sin(azimuth)*cos(elevation),sin(elevation),cos(azimuth)*cos(elevation))
		cam.look_at(focus)
	flat.cutaway(cam.position,edge,first or cat_view or home or postcard)
	flat.walls[1].visible=cam.position.x<edge and (width<edge+.005 or first or home or transitioning)
	flat.reshape(m,animation if transitioning else 0.0,cam.position,first or cat_view or home or postcard)
	flat.partition.hide()
	flat.cut.visible=not m.modern and not (home or first or postcard or cat_view)
	audio.position_in_room(visitor if first else Vector2(-1,0),m)
func sync():
	conflicts=m.conflicts()
	entry_swing=m.entrance_test()
	for side in [-1,1]:closet_swing[side]=m.wardrobe_test(side)
	if sel<0:issue=m.evaluate(conflicts)
	flat.display(m,sel,conflicts)
	view()
	refresh()
func travel():
	var start=cam.transform
	var f=cam.fov
	view()
	var end=cam.transform
	var target=cam.fov
	cam.transform=start
	cam.fov=f
	if tween:tween.kill()
	tween=create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(cam,"transform",end,.61)
	tween.tween_property(cam,"fov",target,.61)
func begin(resume):
	if not resume:
		last_slot+=1
		while disk_enabled() and FileAccess.file_exists(slot_file(last_slot)):last_slot+=1
		active_slot=last_slot
	photo=null
	clock=0
	page=""
	past.clear()
	hints=false
	inventory=false
	hot=-1
	until=0
	radius=7.65
	azimuth=.075
	elevation=1.02
	if resume:
		m.modern=saved_data.size()>7 and saved_data[7]
		m.month=saved_data[0]
		m.restore(saved_data[1])
		opening=saved_data[2]
		finished=saved_data[3]
		used=saved_data[4].duplicate()
	else:
		m.modern=new_campaign
		m.start_year()
		finished=false
		used.fill(false)
		opening=m.snapshot()
	restore_actions()
	if finished:page="end"
	flat.display(m,-1,m.conflicts())
	travel()
	conflicts=m.conflicts()
	entry_swing=m.entrance_test()
	for side in [-1,1]:closet_swing[side]=m.wardrobe_test(side)
	issue=m.evaluate(conflicts)
	store_progress()
	refresh()
	if not resume and not test_mode:
		var captured_slot=active_slot
		await get_tree().create_timer(.75).timeout
		if captured_slot!=active_slot:return
		if page=="" and m.month==0 and DisplayServer.get_name()!="headless":
			var img=get_viewport().get_texture().get_image()
			if img:img.save_png(arrival_file())
func home():
	ui.screen.show()
	if first:enter()
	if sel>=0:stop_move(false)
	store_progress()
	page="home"
	cat_view=false
	audio.close=false
	postcard=false
	inventory=false
	hints=false
	orbiting=false
	flat.plate.hide()
	m.modern=false
	m.start_year()
	sync()
func inspect_flat():
	if sel>=0 or transitioning:return
	ui.screen.show()
	if issue!="":
		say(issue)
		return
	if first:enter()
	if m.month==11:
		finished=true
		page="end"
		store_progress()
		refresh()
		return
	page="letter"
	hints=false
	inventory=false
	orbiting=false
	until=0
	azimuth=.07
	elevation=1.06
	radius=8.6
	travel()
	refresh()
func shrink():
	if page!="letter":return
	page="work"
	transitioning=true
	clock=0
	animation=0
	audio.cue("drill")
func next_month():
	transitioning=false
	m.month+=1
	page="bill"
	past.clear()
	used.fill(false)
	opening=m.snapshot()
	restore_actions()
	sync()
	page=""
	store_progress()
	page="bill"
	refresh()
func hit3(i,pos):
	var frame=flat.groups[i].global_transform
	var inv=frame.affine_inverse()
	var d=m.size3(i)
	var box=AABB(Vector3(-d.x/2,0,-d.z/2),d)
	var ray=inv.basis*cam.project_ray_normal(pos)
	var origin=inv*cam.project_ray_origin(pos)
	var p=box.intersects_ray(origin,ray)
	if i==2 or i==1:
		var low=.91 if i==2 else .78
		box.size.y=low
		p=box.intersects_ray(origin,ray)
		var back=AABB(Vector3(-.69,.91,-.315),Vector3(1.38,1.32,.37)) if i==2 else AABB(Vector3(-.56,.78,-.34),Vector3(.76,.46,.39))
		var q=back.intersects_ray(origin,ray)
		if q!=null and (p==null or q.distance_to(origin)<p.distance_to(origin)):p=q
	return frame*p if p!=null else null
func pick(pos:Vector2)->int:
	if not first:
		var nearest=-1
		var distance=INF
		for small in [7,8]:
			if m.base[small]!=2 or hit3(small,pos)==null:continue
			var center=cam.unproject_position(flat.groups[small].position+Vector3.UP*m.size3(small).y*.86)
			if pos.distance_to(center)<distance:
				distance=pos.distance_to(center)
				nearest=small
		if nearest>=0:return nearest
	var closest=100.0
	var id=-1
	for i in m.plan.size():
		var p=hit3(i,pos)
		if p!=null and p.distance_to(cam.position)<closest:
			id=i
			closest=p.distance_to(cam.position)
	return id
func point_at(pos,height):
	var p=Plane(Vector3.UP,height).intersects_ray(cam.position,cam.project_ray_normal(pos))
	if p==null:return Vector2.ZERO
	return Vector2(p.x,p.z)
func start_move(i,pos,from_choice=false):
	if i<0:return
	drag_width=width_view()
	before=m.snapshot()
	sel=i
	layer_mode=0
	spin=m.plan[i].z
	screen_start=pos
	cursor=pos
	dragging=false
	pressed=not from_choice
	inventory=false
	until=0
	var p=null if from_choice else hit3(i,pos)
	grab_height=p.y-m.level[i] if p!=null else m.size3(i).y*.55
	grabbed=m.to_local(m.plan[i],Vector2(p.x,p.z)) if p!=null else Vector2.ZERO
	sync()
func update_move(pos):
	cursor=pos
	var offset=grabbed.rotated(-spin)
	var pt=point_at(pos,grab_height)-offset
	var parent=-1
	var best=0.0
	var d=m.footprint_size(sel)
	if layer_mode==0 and sel>=4 and sel not in [12,13]:
		var aligned=spin
		for i in m.plan.size():
			if m.follows(i,sel) or m.surface(i)<=best:continue
			var h=m.surface(i)
			var pose=m.plan[i]
			var direct=m.to_local(pose,point_at(pos,h))
			var local=m.to_local(pose,point_at(pos,h+grab_height)-offset)
			var angle=spin
			var ranges=m.support_ranges(sel,i,angle)
			if ranges.is_empty() and sel in [5,6] and i in [5,6]:
				angle=pose.z+roundf((spin-pose.z)/PI)*PI
				ranges=m.support_ranges(sel,i,angle)
			for pair in ranges:
				var zone=pair[0]
				var safe=pair[1]
				var target=local
				if zone.has_point(direct):target=direct
				elif not zone.grow(.025).has_point(local):
					if i not in [5,6] or hit3(i,pos)==null:continue
					target=zone.get_center()
				if safe.size.x<.065 and safe.size.y<.065:target=safe.get_center()
				var center=target.clamp(safe.position,safe.end)
				pt=m.to_room(pose,center)
				aligned=angle
				parent=i
				best=h
				break
		spin=aligned
	var under=false
	if m.modern and layer_mode!=2 and sel>=4 and sel not in [12,13]:
		var tallest=0.0
		for j in m.plan.size():
			if m.follows(j,sel):tallest=maxf(tallest,m.top(j)-m.level[sel])
		for i in [4,1,0]:
			if m.follows(i,sel) or m.below(i):continue
			var h=m.level[i]
			var local=m.to_local(m.plan[i],point_at(pos,h+grab_height)-offset)
			var body=m.footprint_size(i)*.5
			var hovering=hit3(i,pos)!=null
			if not Rect2(-body,body*2).has_point(local) and not (layer_mode==1 and hovering):continue
			if layer_mode==0 and (parent>=0 or not hovering):continue
			for pocket in m.pockets(i):
				if tallest>pocket[1]:continue
				var r=pocket[0]
				var a=spin
				var half=m.extent(d,a-m.plan[i].z)/2
				if half.x*2>r.size.x or half.y*2>r.size.y:
					a=m.plan[i].z+roundf((spin-m.plan[i].z)/PI)*PI
					half=d/2
					if half.x*2>r.size.x or half.y*2>r.size.y:continue
				parent=i
				spin=a
				pt=m.to_room(m.plan[i],local.clamp(r.position+half,r.end-half))
				under=true
				break
			if under:break
	if sel==11 and parent<0 and layer_mode==0:
		var wall=point_at(pos,1.38+grab_height)
		var row=clampi(floori(wall.y+2),0,3)
		var west=m.edge(m.month,row)
		var east=m.edge(m.month,row+4)
		if absf(wall.x-west)<.29 or absf(wall.x-east)<.29:
			var left=absf(wall.x-west)<.29
			spin=PI/2 if left else -PI/2
			pt=Vector2(west+.09 if left else east-.09,wall.y)
			parent=-2
	var bounds=m.extent(d,spin)*.5+Vector2.ONE*.007
	if parent==-1:
		pt=pt.clamp(Vector2(m.west(),-2)+bounds,Vector2(m.right(),2)-bounds)
		if m.modern:
			var left=m.west()
			var right=m.right()
			for k in 4:
				if pt.y+bounds.y<k-2 or pt.y-bounds.y>k-1:continue
				left=maxf(left,m.edge(m.month,k))
				right=minf(right,m.edge(m.month,k+4))
			var nearest=clampf(pt.x,left+bounds.x,right-bounds.x)
			if absf(pt.x-nearest)<.085:pt.x=nearest
	m.move_stack(sel,pt,spin,parent,under)
	sync()
func rotate_held(angle):
	spin=wrapf(spin+angle,-PI,PI)
	update_move(cursor)
func stop_move(accept):
	if sel<0:return
	if accept and layer_mode==1 and not m.below(sel):
		say("Здесь нет подходящего места снизу.","F — сменить уровень.")
		accept=false
	if accept:
		var low=m.covered_low_item(sel)
		if low!="":
			accept=false
			say("Здесь уже стоит «"+low+"».", "Можно перешагнуть, но нельзя поставить сверху.")
	if not accept:m.restore(before)
	else:
		past.append(before)
		audio.cue("place")
	sel=-1
	pressed=false
	dragging=false
	sync()
	store_progress()
func undo():
	if not past.is_empty():
		m.restore(past.pop_back())
		sync()
		store_progress()
func _process(dt):
	if m.base[15]==3 and music.state==music.State.PLAYING:
		deck.position.y=.015+.0013*sin(Time.get_ticks_msec()*.075)
	else:deck.position.y=.015
	if transitioning:
		clock+=dt
		animation=smoothstep(.22,1.92,clock)
		view()
		if clock>=2.1:next_month()
	elif first and not records.active:
		var dir=Vector2(int(key(KEY_D))-int(key(KEY_A)),int(key(KEY_S))-int(key(KEY_W))).normalized().rotated(-yaw)
		if dir!=Vector2.ZERO:visitor=m.walk_from(visitor,dir*minf(dt,.05)*1.58)
		view()
	elif sel>=0:
		var direction=int(key(KEY_Q))-int(key(KEY_E))
		if direction:rotate_held(direction*dt*1.6)
	if cat_view:
		cat_hint=maxf(0,cat_hint-dt)
		refresh()
		flat.pet.get_node("Sleeping").rotation.x=-.18-.08*minf(audio.stroke,1)
	if until and until<Time.get_ticks_msec():until=0
	if page=="home":
		clock+=dt
		if clock>17:
			audio.cue("drill")
			clock=0
	if first or records.active or transitioning or page!="" or until or ui.notice!="":refresh()
func act(id):
	orbiting=false
	match id:
		"continue":begin(true)
		"new":begin(false)
		"games":
			list_page=0
			page="games"
		"older":list_page+=1
		"newer":list_page=maxi(0,list_page-1)
		"legacy":get_tree().change_scene_to_file("res://flat.tscn")
		"options":page="options"
		"back":page="home"
		"home":home()
		"quit":get_tree().quit()
		"mute":toggle_sound()
		"plus","minus":
			music.set_volume(music.volume+(.1 if id=="plus" else -.1))
			store_progress()
		"work":shrink()
		"play":page=""
		"help":page="help"
		"hints":hints=not hints
		"list":inventory=not inventory
		"done":inspect_flat()
		"flip":
			for j in m.plan.size():
				if m.base[j]==4 and m.below(j):
					say("Сначала достань вещи из-под тумбы.")
					return
			var prev=m.surface(4)
			m.roll[4]=(m.roll[4]+1)%4
			for j in m.plan.size():
				if j!=4 and m.follows(j,4):m.level[j]+=m.surface(4)-prev
			update_move(cursor)
		"cat":
			cat_view=not cat_view
			cat_hint=2.3
			audio.close=cat_view
			if not cat_view:flat.pet.get_node("Sleeping").rotation.x=-.18
			orbiting=false
			travel()
		"undo":undo()
		"sample","lamp","pet","chair","restart":
			past.append(m.snapshot())
			match id:
				"sample":m.example()
				"lamp":m.lamp=not m.lamp
				"pet":m.cat=(m.cat+1)%4
				"chair":m.tucked=not m.tucked
				"restart":
					m.restore(opening)
					page=""
					used.fill(false)
					restore_actions()
			sync()
			store_progress()
		_:
			if id is int:
				if page=="games" and games.has(id):
					active_slot=id
					saved_data=games[id]
					begin(true)
				elif page=="":start_move(id,ui.pointer,true)
	refresh()
func enter():
	if not first:
		var door=m.entrance_test()
		if door[0]<90:
			say("Входная дверь упирается в предмет «"+door[1]+"»")
			return
	super.enter()

func open_wardrobe():
	if Time.get_ticks_msec()<busy_until:return
	var blocker=""
	for side in [-1,1]:
		var limit=m.wardrobe_test(side)
		var leaf=flat.leaves[side]
		var motion=create_tween()
		motion.tween_property(leaf,"rotation:y",side*deg_to_rad(limit[0]),.35)
		motion.tween_interval(.68)
		motion.tween_property(leaf,"rotation:y",0.0,.35)
		if limit[1]!="":blocker=limit[1]
	audio.cue("latch")
	busy_until=Time.get_ticks_msec()+1400
	if blocker!="":say("Шкаф упирается в предмет «"+blocker+"»")

func interact(i):
	if i<0:return
	if i==15:show_records(true)
	elif i==13:open_wardrobe()
	elif i==11:
		tv=not tv
		flat.television.material_override=flat.mats["yard" if tv else "glass"]
		say("По всем каналам показывают ваш двор." if tv else "Телевизор выключен.")
	elif i<4 or i==7:
		if i==7 and first and m.clearance(visitor,m.plan[7],m.footprint_size(7))<1.1:
			if not used[3]:say("Сначала достань еду из холодильника.");return
			if issue!="":say(issue);return
			used[2]=true
			flat.plate.show()
			audio.cue("microwave")
			say("Борщ разогрет.")
			store_progress()
			return
		if i==7:i=2
		if i==3 and m.reason(3)!="":
			flash_door()
			say(m.reason(3))
		elif issue!="":say(issue)
		else:use_item(i)
	else:say(m.NAMES[i],ui.tips[i])
func _input(e):
	if records.active:
		records.input(self,e)
		if not records.active:store_progress()
		return
	if transitioning:return
	var k=e.physical_keycode if e is InputEventKey and e.pressed and not e.echo else 0
	var mouse=e is InputEventMouseButton
	var click=mouse and e.pressed and e.button_index==1
	var right=mouse and e.pressed and e.button_index==2
	if e is InputEventMouse:ui.pointer=e.position
	if tween and tween.is_running() and page=="" and not cat_view and not test_mode:return
	if k==KEY_M:act("mute");return
	if cat_view:
		if e is InputEventMouseMotion and e.button_mask & 1:
			var p=cam.unproject_position(flat.pet.global_position+Vector3.UP*.09)
			if p.distance_to(e.position)<310:audio.stroke=1.5
		if k in [KEY_B,KEY_ESCAPE] or right:act("cat")
		return
	if first:
		if k in [KEY_TAB,KEY_ESCAPE]:enter()
		elif e is InputEventMouseMotion:
			yaw-=e.relative.x*.0027
			pitch=clampf(pitch-e.relative.y*.0027,-1.43,1.43)
			view()
		elif (click or k==KEY_F) and Time.get_ticks_msec()>=busy_until:interact(pick(get_viewport().get_visible_rect().size/2))
		return
	if click and ui.screen.visible:
		for b in ui.buttons:
			if b[1].has_point(e.position):
				act(b[0])
				return
	if page!="":
		ui.screen.show()
		if k==KEY_ESCAPE or right:
			if page in ["games","options"]:act("back")
			elif page in ["help","bill"]:act("play")
			elif page=="end":home()
		elif k in [KEY_ENTER,KEY_SPACE]:
			if page=="home":begin(exists)
			elif page=="letter":shrink()
			elif page in ["help","bill"]:act("play")
		return
	if k==KEY_F2:ui.screen.visible=not ui.screen.visible
	if k in [KEY_ESCAPE,KEY_B,KEY_F1,KEY_TAB]:ui.screen.show()
	if sel<0:
		match k:
			KEY_ESCAPE:
				if inventory:inventory=false
				elif postcard:postcard=false;view()
				else:home()
			KEY_TAB:enter()
			KEY_B:act("cat")
			KEY_F1:act("help")
			KEY_H:act("hints")
			KEY_L:act("lamp")
			KEY_C:act("pet")
			KEY_Z:undo()
			KEY_V:postcard=not postcard;view()
			KEY_SPACE:inspect_flat()
			KEY_I:act("list")
			KEY_F:interact(pick(ui.pointer))
	elif k:
		match k:
			KEY_ESCAPE:stop_move(false)
			KEY_F:
				if m.modern and sel>=4 and sel not in [12,13]:
					layer_mode=(layer_mode+1)%3
					update_move(cursor)
			KEY_R:rotate_held(PI/2)
			KEY_T:rotate_held(PI)
			KEY_X:
				if sel==4:act("flip")
			KEY_ENTER:stop_move(true)
	if e is InputEventMouseMotion:
		if orbiting:
			azimuth-=e.relative.x*.007
			elevation=clampf(elevation+e.relative.y*.005,.44,1.53)
			view()
		elif sel>=0:
			if cursor.distance_to(screen_start)>4 or e.position.distance_to(screen_start)>4:dragging=true
			if (dragging or not pressed) and not ui.over_flip(e.position):update_move(e.position)
		else:hot=pick(e.position)
	if mouse:
		if right and sel>=0:stop_move(false)
		elif e.button_index==2:orbiting=e.pressed
		elif click:
			if sel>=0:stop_move(true)
			else:
				var id=pick(e.position)
				if id==15:moving_deck=true;screen_start=e.position
				elif id>=0:start_move(id,e.position)
		elif e.button_index==1 and not e.pressed:
			if moving_deck:
				moving_deck=false
				show_records(true)
			elif pressed:
				pressed=false
				if dragging:stop_move(true)
		elif e.pressed and e.button_index in [4,5]:
			var signum=1 if e.button_index==4 else -1
			if sel>=0:rotate_held(signum*(.025 if e.shift_pressed else .14))
			else:radius=clampf(radius-signum*.45,3.8,13);view()
	if moving_deck and e is InputEventMouseMotion and screen_start.distance_to(e.position)>5:
		moving_deck=false
		start_move(15,screen_start)
		dragging=true
		update_move(e.position)
	refresh()
