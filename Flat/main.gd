extends Node3D
const Plan=preload("res://layout.gd")
const Interior=preload("res://interior.gd")
const HUD=preload("res://hud.gd")
const Sounds=preload("res://acoustics.gd")
var audio=Sounds.new()
var music=preload("res://vinyl.gd").new()
var deck=preload("res://turntable.gd").new()
var records=preload("res://vinyl_menu.gd").new()
var m=Plan.new()
var flat=Interior.new()
var ui=HUD.new()
var cam=Camera3D.new()
var sel=-1
var old_pose:Vector3
var grabbed:Vector2
var grab_height=0.0
var screen_start:Vector2
var dragging=false
var pressed=false
var orbiting=false
var first=false
var azimuth=0.15
var elevation=0.855
var radius=7.15
var visitor=Plan.ENTRANCE
var yaw=0.0
var pitch=-0.2
var past=[]
var message=""
var sub=""
var until=0
var busy_until=0
var used=[false,false,false,false]
var finished=false
var diary=preload("res://diary.gd").new()
var opening=[]
var test_mode=false
var postcard=false
var cat_view=false
var confirm_key=0
var confirm_until=0
var transitioning=false
var saved=true
var conflicts={}
var rows=[]
var current={}
var swallow_release=false
var move_step=""
var hints=false
var advice={}


func _ready():
	if DisplayServer.get_name()!="headless":
		DisplayServer.set_icon(flat.png("res://art/window.png"))
	var loaded=[] if test_mode else diary.read_into(m)
	if loaded.is_empty():
		if not test_mode:
			m.month=2
			m.plan=Plan.LEGACY.duplicate()
			m.cat=1
		opening=m.snapshot()
	else:
		opening=loaded[0]
		finished=loaded[1]
		used=loaded[2]
		audio.silent=loaded[3]
	postcard=not test_mode and not blocked()
	add_child(audio)
	add_child(flat)
	flat.build(Plan.DIM)
	music.online=not test_mode
	add_child(music)
	music.speaker.bus=audio.bus
	music.set_muted(audio.silent)
	deck.build(flat,music)
	add_child(cam)
	cam.current=true
	cam.near=0.031
	cam.far=56
	add_child(ui)
	music.changed.connect(ui.screen.queue_redraw)
	restore_actions()
	sync()
	if test_mode:announce()

func blocked():
	for i in 4:
		if m.fits(i,m.plan[i])!="":return true
	return false

func obstructs_wall():
	for i in 4:
		if m.plan[i].x+m.extent(Plan.DIM[i],m.plan[i].z).x*0.5>m.right():return true
	return false

func announce():
	until=0
	refresh()

func store_progress():
	if test_mode or sel>=0 or transitioning:return
	saved=diary.write(m,opening,finished,used,audio.silent)
	refresh()

func restore_actions():
	flat.led.light_energy=0.0
	flat.plate.visible=used[2]
	flat.broth.visible=not used[3]
	flat.laptop_screen.rotation.x=PI/2 if used[1] and m.cat!=2 else -0.16
	flat.chair.position.z=0.244
	flat.fridge_door.rotation.y=0.0
	flat.inside.light_energy=0.0

func reset(restart_year):
	hints=false
	if first:enter()
	postcard=false
	if restart_year:
		m.month=0
		m.plan=Plan.START.duplicate()
		m.cat=0
		m.lamp=true
		opening=m.snapshot()
	else:
		m.restore(opening)
	finished=false
	past.clear()
	used.fill(false)
	restore_actions()
	sync()
	store_progress()
	announce()

func stash_move():
	var snapshot=m.snapshot()
	snapshot[0][sel]=old_pose
	past.append(snapshot)

func postcard_mode(on):
	postcard=on
	orbiting=false
	until=0
	sync()
	if not on and not finished:announce()


func view():
	audio.position_in_room(visitor if first else m.to_room(m.plan[0],Vector2(0,-0.65)),m)
	if cat_view:
		var cat=flat.pet
		cam.fov=39
		cam.position=cat.global_transform*Vector3(-0.02,0.295,0.551)
		cam.look_at(cat.global_position+Vector3.UP*0.053)
	elif postcard:
		cam.fov=61
		var center=(m.right()-2.0)*0.5
		cam.position=Vector3(center-0.31,2.09,2.73)
		cam.look_at(Vector3(center+0.07,0.81,-0.12))
	elif first:
		cam.fov=73
		cam.position=Vector3(visitor.x,1.51,visitor.y)
		cam.rotation=Vector3(pitch,yaw,0)
	else:
		cam.fov=51
		var focus=Vector3((m.right()-2.0)*0.5,0.73,0)
		var d=radius*(0.94 if m.month else 1.0)
		cam.position=focus+d*Vector3(sin(azimuth)*cos(elevation),sin(elevation),cos(azimuth)*cos(elevation))
		cam.look_at(focus)
	flat.cutaway(cam.position,m.right(),first or postcard or cat_view)
	if not first and m.month and obstructs_wall():
		flat.partition.hide()

func sync():
	var contacts=m.conflicts()
	if conflicts!=contacts:ui.close_choices()
	conflicts=contacts
	rows=m.checklist(sel>=0,conflicts)
	current=m.next_rule(rows)
	advice=m.swap_hint(current) if hints and sel<0 else current
	if sel<0:deck.place(m)
	flat.sync(m,sel,sel<0 or m.fits(sel,m.plan[sel])=="",conflicts)
	if hints and sel<0 and not first and not postcard and not cat_view and not transitioning:
		flat.guide(advice,m)
	view()
	refresh()

func say(line,detail="",seconds=3.0):
	message=line
	sub=detail
	until=Time.get_ticks_msec()+int(seconds*1000)
	refresh()

func item_hit(i:int,origin:Vector3,ray:Vector3):
	var frame=flat.groups[i].global_transform
	var inv=frame.affine_inverse()
	var dim=Plan.DIM[i]
	var bb=AABB(Vector3(-dim.x/2,0,-dim.y/2),Vector3(dim.x,Plan.HEIGHT[i],dim.y))
	var p=bb.intersects_ray(inv*origin,inv.basis*ray)
	return frame*p if p!=null else null

func pick(pos:Vector2)->int:
	var origin=cam.project_ray_origin(pos)
	var ray=cam.project_ray_normal(pos)
	var best=100.0
	var result=-1
	for i in 4:
		if not flat.groups[i].visible:continue
		var p=item_hit(i,origin,ray)
		if p!=null and p.distance_to(origin)<best:
			result=i
			best=p.distance_to(origin)
	return result

func over_deck(pos:Vector2)->bool:
	if sel>=0 or orbiting or cat_view or transitioning or confirm_key or ui.help:return false
	var eye=cam.project_ray_origin(pos)
	var ray=cam.project_ray_normal(pos)
	var p=deck.hit_at(eye,ray)
	if p==null:return false
	for i in 4:
		var item=item_hit(i,eye,ray)
		if item!=null and item.distance_squared_to(eye)<p.distance_squared_to(eye):return false
	return true

func show_records(on:bool):
	records.active=on
	records.drag=""
	records.pointer=Vector2(-1,-1)
	orbiting=false
	swallow_release=false
	ui.close_choices()
	ui.screen.show()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if first and not on else Input.MOUSE_MODE_VISIBLE
	if on:audio.start()
	refresh()

func toggle_sound():
	audio.toggle()
	music.set_muted(audio.silent)
	store_progress()

func refresh():
	ui.refresh()

func invoke(keycode,marker_pos=null):
	if keycode==HUD.APPLY_EXAMPLE:
		if hints and not first and not postcard and not cat_view and not transitioning and sel<0:
			example()
		return
	if keycode>=200 and keycode<204:
		var id=keycode-200
		if sel<0 and not first and not postcard:
			var pos=cam.unproject_position(flat.groups[id].position+Vector3.UP*0.51)
			start_move(id,pos)
			if marker_pos!=null:
				# A marker above an item is also a drag handle.
				grabbed=pointer_at(marker_pos)-Vector2(old_pose.x,old_pose.y)
				screen_start=marker_pos
				pressed=true
			else:
				pressed=false
		return
	var ev=InputEventKey.new()
	ev.physical_keycode=keycode
	ev.pressed=true
	_input(ev)

# Track the point the player picked, even on the top of a tall appliance.
func pointer_at(pos:Vector2)->Vector2:
	var a=cam.project_ray_origin(pos)
	var d=cam.project_ray_normal(pos)
	if d.y>=-0.01:return Vector2.INF
	var p=a+d*((grab_height-a.y)/d.y)
	return Vector2(p.x,p.z)

func start_move(i,pos,from_choice=false):
	if i<0:return
	move_step=advice.get("step","") if hints and advice.target==i else ""
	sel=i
	old_pose=m.plan[i]
	if from_choice:
		grab_height=minf(0.68,Plan.HEIGHT[i]*0.75)
		grabbed=Vector2.ZERO
	else:
		var hit=item_hit(i,cam.project_ray_origin(pos),cam.project_ray_normal(pos))
		grab_height=hit.y if hit!=null else 0.0
		grabbed=pointer_at(pos)-Vector2(old_pose.x,old_pose.y)
	screen_start=pos
	dragging=false
	pressed=true
	orbiting=false
	until=0
	if from_choice and pointer_at(pos).is_finite():update_move(pos)
	else:sync()

func update_move(pos):
	if sel<0:return
	var center=pointer_at(pos)-grabbed
	if not center.is_finite():return
	m.plan[sel]=Vector3(center.x,center.y,m.plan[sel].z)
	until=0
	sync()

func rotate_held(angle):
	if sel<0:return
	m.plan[sel].z=wrapf(m.plan[sel].z+angle,-PI,PI)
	until=0
	sync()

func stop_move(accept):
	if sel<0:return
	var hit=m.fixed_hit(sel,m.plan[sel])
	if accept and hit!="":
		dragging=false
		pressed=false
		say("Сюда не влезает","Мешает: "+hit.to_lower()+". Передвинь предмет или нажми ПКМ.",1.8)
		return
	if accept:
		stash_move()
		audio.cue("place")
	else:m.plan[sel]=old_pose
	sel=-1
	pressed=false
	dragging=false
	until=0
	sync()
	store_progress()

func undo():
	if sel>=0:stop_move(false)
	elif past.size()>0:
		m.restore(past.pop_back())
		restore_actions()
		until=0
		sync()
		store_progress()

func enter():
	if not first:
		if not conflicts.is_empty():
			say("Сначала раздвинь красную мебель.")
			return
		if not m.can_walk(m.entrance()):
			say("Вход перекрыт.","Освободи место за дверью.")
			return
		for i in 4:
			if m.fits(i,m.plan[i])!="":
				say("Нужно подвинуть предмет «"+Plan.ITEMS[i]+"»",m.fits(i,m.plan[i]))
				return
		visitor=m.entrance()
		yaw=-0.19
		pitch=-0.21
	first=not first
	orbiting=false
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if first else Input.MOUSE_MODE_VISIBLE
	until=0
	sync()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		audio.hum.stream_paused=true
		audio.room.stream_paused=true
		orbiting=false
		swallow_release=false
		if first and not records.active:enter()
		if sel>=0:stop_move(false)
	if what==NOTIFICATION_APPLICATION_FOCUS_IN and is_node_ready():
		audio.hum.stream_paused=false
		audio.room.stream_paused=false

func key(k):
	return Input.is_physical_key_pressed(k)

func _process(delta):
	audio.close=cat_view
	if records.active:
		ui.screen.queue_redraw()
		return
	if confirm_key and Time.get_ticks_msec()>=confirm_until:
		confirm_key=0
		refresh()
	if postcard:return
	if ui.help:return
	if first and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		var dir=Vector2(int(key(KEY_D))-int(key(KEY_A)),int(key(KEY_S))-int(key(KEY_W))).normalized().rotated(-yaw)
		var step=dir*minf(delta,0.05)*1.58
		if not step.is_zero_approx():visitor=m.walk_from(visitor,step)
		view()
	elif sel>=0:
		var direction=int(key(KEY_Q))-int(key(KEY_E))
		if direction!=0:rotate_held(direction*delta*(0.24 if key(KEY_SHIFT) else 1.65))
	if until and until<=Time.get_ticks_msec():
		until=0
		refresh()
	if first:refresh()

func _input(e):
	if cat_view and e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:audio.stroke=1.5
	if records.active:
		records.input(self,e)
		return
	var clicked=e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed
	var use_key=e is InputEventKey and e.pressed and not e.echo and e.physical_keycode==KEY_F
	if (clicked or use_key) and Time.get_ticks_msec()>=busy_until:
		var aim=get_viewport().get_visible_rect().size*0.5 if first else (e.position if clicked else get_viewport().get_mouse_position())
		if (first or ui.hit(aim)==0) and over_deck(aim):
			show_records(true)
			return
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not first:
		ui.pointer=e.position
		if not e.pressed and swallow_release:
			swallow_release=false
			return
		if e.pressed:
			swallow_release=false
			var action=ui.hit(e.position)
			if action!=0:
				swallow_release=true
				if action>0 and (action==KEY_F1 or Time.get_ticks_msec()>=busy_until):
					if action>=HUD.CHOOSE and action<HUD.CHOOSE+4:
						swallow_release=false
						# The menu may be far from the chosen object.
						# Use its centre as the handle, even when it was hidden.
						start_move(action-HUD.CHOOSE,e.position,true)
					elif action>=200 and action<204 and ui.marker.has_point(e.position):
						swallow_release=false
						invoke(action,e.position)
					else:invoke(action)
				return
	if e is InputEventMouseMotion and ui.screen.visible:
		ui.pointer=e.position
		ui.track_pointer()
		ui.screen.queue_redraw()
	if ui.help:
		if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_ESCAPE,KEY_F1,KEY_ENTER]:
			ui.help=false
			refresh()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		var k=e.physical_keycode
		if k==KEY_F1 and not first and not transitioning:
			ui.help=true
			ui.screen.show()
			orbiting=false
			if sel>=0:
				pressed=false
				dragging=false
			refresh()
			return
		if k==KEY_F2:
			ui.screen.visible=not ui.screen.visible
			refresh()
			return
		ui.screen.show()
		if k==KEY_B and sel<0 and not transitioning and not first and flat.pet.visible and not confirm_key:
			cat_view=not cat_view
			orbiting=false
			until=0
			sync()
			return
		if cat_view:
			if k in [KEY_ESCAPE,KEY_ENTER,KEY_V,KEY_SPACE]:
				cat_view=false
				sync()
			return
		if confirm_key and k!=confirm_key:
			confirm_key=0
			refresh()
			if k==KEY_ESCAPE:return
		if k in [KEY_R,KEY_N] and sel<0 and not first and not transitioning and Time.get_ticks_msec()>=busy_until:
			if confirm_key==k and Time.get_ticks_msec()<confirm_until:
				confirm_key=0
				reset(k==KEY_N)
			else:
				confirm_key=k
				confirm_until=Time.get_ticks_msec()+4000
				refresh()
			return
		if k==KEY_V and sel<0 and not first and not transitioning:
			if not conflicts.is_empty():say("Сначала раздвинь красную мебель.")
			elif blocked():say("Сначала расставь всю мебель внутри комнаты.")
			else:postcard_mode(not postcard)
			return
		if k==KEY_M:
			toggle_sound()
			say("Звук выключен" if audio.silent else "Звук включён","M — переключить звук",1.3)
			return
		audio.start()
		if k==KEY_L and sel<0 and not finished and not transitioning and Time.get_ticks_msec()>=busy_until:
			past.append(m.snapshot())
			m.lamp=not m.lamp
			sync()
			store_progress()
			say("Настольная лампа включена" if m.lamp else "Настольная лампа выключена","С лампой уютнее, но рядом с подушкой она мешает уснуть.",2.2)
			return
		if postcard:
			if k in [KEY_ENTER,KEY_SPACE,KEY_ESCAPE,KEY_TAB,KEY_KP_ENTER]:
				postcard_mode(false)
				if k==KEY_TAB:enter()
			return
		if k==KEY_ESCAPE:
			if sel>=0:stop_move(false)
			elif first:enter()
			return
		if Time.get_ticks_msec()<busy_until:return
		if k==KEY_H and not first and not finished and not transitioning:
			hints=not hints
			until=0
			sync()
			return
		if k==KEY_TAB and sel<0:
			enter()
			return
		if finished or transitioning:return
		if k in [KEY_ENTER,KEY_KP_ENTER] and sel>=0:
			stop_move(true)
			return
		if k==KEY_R and sel>=0:
			rotate_held(PI/2)
			return
		if k==KEY_T and sel>=0:
			rotate_held(PI)
			return
		if k==KEY_C and sel<0:
			past.append(m.snapshot())
			m.cat=(m.cat+1)%3
			restore_actions()
			store_progress()
			sync()
			say(["Барсик завёл будильник на четыре утра.","Барсика продуло у окна." if m.month==2 else "Барсик греется над батареей.","Барсик ответил в рабочий чат."][m.cat],"Изменились условия сна и отдыха.")
		if k==KEY_F and sel<0:
			var id=pick(get_viewport().get_visible_rect().size*0.5 if first else get_viewport().get_mouse_position())
			if id>=0:use_item(id)
		if not first:
			if k==KEY_Z:undo()
			if k==KEY_SPACE and sel<0:inspect_flat()
		return
	if cat_view:return
	if e is InputEventMouseButton and e.pressed and confirm_key:
		confirm_key=0
		refresh()
		return
	if postcard:
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
			audio.start()
			ui.screen.show()
			postcard_mode(false)
		return
	if e is InputEventMouseMotion:
		if first and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
			yaw-=e.relative.x*0.003
			pitch=clampf(pitch-e.relative.y*0.003,-1.47,1.36)
			view()
		elif orbiting:
			azimuth-=e.relative.x*0.006
			elevation=clampf(elevation+e.relative.y*0.005,0.33,1.48)
			view()
			refresh()
		elif sel>=0 and ui.hit(e.position)==0:
			# The threshold only distinguishes a held drag from a short click.
			if pressed and screen_start.distance_to(e.position)>4:dragging=true
			if not pressed or dragging:update_move(e.position)
	if e is InputEventMouseButton and not first:
		if Time.get_ticks_msec()<busy_until:return
		if e.button_index==MOUSE_BUTTON_RIGHT:
			if sel>=0 and e.pressed:stop_move(false)
			else:
				orbiting=e.pressed
				refresh()
		if e.button_index==MOUSE_BUTTON_LEFT and not finished and not transitioning:
			if e.pressed:
				if sel<0:start_move(pick(e.position),e.position)
				else:
					update_move(e.position)
					stop_move(true)
			elif pressed:
				pressed=false
				if dragging:
					dragging=false
					if ui.hit(e.position)==0:
						update_move(e.position)
						stop_move(true)
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var v=(1.0 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1.0)*clampf(e.factor,0.2,3.0)
			if sel>=0:rotate_held(v*deg_to_rad(1.0 if key(KEY_SHIFT) else 6.0))
			else:
				radius=clampf(radius-v*0.25,4.0,9.0)
				view()
				refresh()

func flash_door():
	audio.cue("latch")
	flat.animate_hinge(m.hinge_test()[0])
	busy_until=Time.get_ticks_msec()+1750

func use_item(i):
	if not conflicts.is_empty():
		say("Сначала раздвинь красную мебель.")
		return
	if first and not m.in_reach(visitor,i):
		say("Отсюда не достать",["Подойди сбоку к кровати.","Встань у спинки стула.","Подойди к раковине спереди.","Подойди со стороны ручки."][i],1.7)
		return
	var why=m.reason(i)
	if not why.is_empty():
		if i==3:flash_door()
		say(Plan.ITEMS[i],why)
		return
	if not first and not m.access()[i]:
		say("Нужен проход от %d см" % Plan.PASSAGE_CM,Plan.ITEMS[i]+" — освободи место перед ним.")
		return
	if i!=0 and used[i]:
		say(["","Смена закончена.","Ужин на столе.","Кастрюлю уже достали."][i],"Можно ложиться спать." if used[1] and used[2] else ("Осталось поработать." if used[2] else "Разогрей борщ на кухне."))
		return
	match i:
		3:
			flash_door()
			create_tween().tween_interval(0.55).finished.connect(func():flat.broth.hide())
			say("В холодильнике вчерашний борщ.","Теперь его можно разогреть на кухне.")
		2:
			if not used[3]:
				say("Разогревать пока нечего.","Сначала достань еду из холодильника.")
				return
			flat.led.light_energy=0.5
			var cooking=create_tween()
			cooking.tween_property(flat.led,"light_energy",0.0,1.2)
			cooking.tween_callback(flat.plate.show)
			cooking.tween_callback(func():audio.cue("microwave"))
			busy_until=Time.get_ticks_msec()+1240
			say("Борщ разогрет.","Барсик считает, что это его порция.")
		1:
			audio.cue("typing")
			var t=create_tween()
			t.tween_property(flat.chair,"position:z",0.552,0.42)
			t.tween_interval(0.55)
			t.tween_property(flat.chair,"position:z",0.244,0.39)
			if m.cat!=2:
				t.tween_property(flat.laptop_screen,"rotation:x",PI/2,0.32)
			busy_until=Time.get_ticks_msec()+1780
			say("Стул выдвинулся. Можно работать.","Барсик уже созвонился с командой." if m.cat==2 else "Рабочий день закрыт. Аренда оплачена.")
		0:
			if not (used[1] and used[2]):
				say("Ещё рано ложиться.","За день нужно поработать и приготовить ужин.")
				return
			if first:enter()
			inspect_flat()
			return
	used[i]=true
	refresh()
	store_progress()

func example():
	past.append(m.snapshot())
	m.example()
	restore_actions()
	sync()
	store_progress()
	say("Пример расстановки. Z — вернуть свой вариант.","Пробел — проверить месяц. Tab — пройтись самому.")

func inspect_flat():
	if finished or transitioning or sel>=0:return
	rows=m.checklist()
	current=m.next_rule(rows)
	if not current.ok:
		if current.id=="hinge":flash_door()
		if current.id=="zone" and not hints:say("Ещё не выполнено · "+current.title,"",3)
		else:say(current.problem,current.action if hints else "",4)
		return
	transitioning=true
	flash_door()
	busy_until=Time.get_ticks_msec()+2650
	flat.plate.show()
	flat.led.light_energy=0.4
	say("Проход свободен. Ужин, работа и сон доступны.","Дверца открывается на %d°. Стул выдвигается." % m.hinge_test()[0],2.65)
	var t=create_tween()
	t.tween_interval(1.14)
	t.tween_property(flat.chair,"position:z",0.552,0.37)
	t.tween_interval(0.40)
	t.tween_property(flat.chair,"position:z",0.244,0.42)
	t.tween_callback(next_month)

func next_month():
	hints=false
	transitioning=false
	past.clear()
	used.fill(false)
	restore_actions()
	if m.month==Plan.MONTHS.size()-1:
		finished=true
		postcard=true
		until=0
	else:
		m.month+=1
		opening=m.snapshot()
	sync()
	if not finished:announce()
	store_progress()
