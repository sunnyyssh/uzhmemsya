extends RefCounted

const SIZE=Vector2(936,604)
const X_BUTTON=Rect2(873,16,42,42)
const BACK=Vector2(145,500)
const PLAY=Vector2(218,500)
const NEXT=Vector2(291,500)
const SEEK=Rect2(38,399,360,26)
const LEVEL=Rect2(723,542,174,28)
const MUTE=Rect2(605,537,112,38)
const FG=Color("f7f0e2")
const DIM=Color("adb6b5")
const GOLD=Color("ffcc83")
const LINE=Color("ffffff19")
var active=false
var drag=""
var pointer=Vector2(-1,-1)

func origin(ui)->Vector2:
	return ((ui.get_viewport().get_visible_rect().size-SIZE)*0.5).floor()

func row(i:int)->Rect2:
	return Rect2(456,79+63*i,457,60)

func clock(seconds:float)->String:
	var t=maxi(0,floori(seconds))
	return "%d:%02d" % [floori(t/60.0),t%60]

func adjust(g):
	var m=g.music
	if drag=="volume":
		m.set_volume((pointer.x-LEVEL.position.x)/LEVEL.size.x)
		if m.muted and m.volume>0:g.toggle_sound()
	elif drag=="seek" and m.speaker.stream:
		var ratio=clampf((pointer.x-SEEK.position.x)/SEEK.size.x,0,1)
		m.speaker.seek(ratio*maxf(0,m.duration()-0.15))

func input(g,e):
	var m=g.music
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE:g.show_records(false)
			KEY_SPACE,KEY_ENTER,KEY_KP_ENTER:m.toggle()
			KEY_LEFT:m.play_index(m.current-1)
			KEY_RIGHT:m.advance()
			KEY_M:g.toggle_sound()
		return
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		pointer=e.position-origin(g.ui)
	if e is InputEventMouseMotion and drag!="":adjust(g)
	if not e is InputEventMouseButton:return
	if not e.pressed:
		if e.button_index==MOUSE_BUTTON_LEFT:drag=""
		return
	if e.button_index==MOUSE_BUTTON_RIGHT:
		g.show_records(false)
		return
	if e.button_index!=MOUSE_BUTTON_LEFT:return
	if X_BUTTON.has_point(pointer) or not Rect2(Vector2.ZERO,SIZE).has_point(pointer):
		g.show_records(false)
		return
	for i in m.SONGS.size():
		if row(i).has_point(pointer):
			if i==m.current:m.toggle()
			else:m.play_index(i)
			return
	if pointer.distance_to(PLAY)<32:m.toggle()
	elif pointer.distance_to(BACK)<25:m.play_index(m.current-1)
	elif pointer.distance_to(NEXT)<25:m.advance()
	elif MUTE.has_point(pointer):g.toggle_sound()
	elif LEVEL.has_point(pointer) or SEEK.has_point(pointer):
		drag="volume" if LEVEL.has_point(pointer) else "seek"
		adjust(g)

func triangle(s,p:Vector2,d:float,r:float,c:Color):
	var points=PackedVector2Array([p+Vector2(-d*r*0.68,-r),p+Vector2(d*r*0.91,0),p+Vector2(-d*r*0.68,r)])
	s.draw_colored_polygon(points,c)

func transport(s,p:Vector2,dir:int):
	var c=GOLD if p.distance_to(pointer)<25 else FG
	triangle(s,p,dir,8,c)
	s.draw_line(p+Vector2(dir*8,-8),p+Vector2(dir*8,8),c,3,true)

func disc(s,tex:Texture2D,angle:float):
	var center=Vector2(301,214)
	s.draw_circle(center+Vector2(2,7),115,Color("00000070"),true,-1,true)
	s.draw_circle(center,114,Color("090a0d"),true,-1,true)
	s.draw_arc(center,113,0,TAU,128,Color("595557"),1.1,true)
	for j in 28:
		var radius=49+j*2.15
		s.draw_arc(center,radius,0,TAU,110,Color("38383c") if j%5==1 else Color("202124"),1,true)
		for a in [0.42,3.55]:
			s.draw_arc(center,radius,a,a+0.36,20,Color("ffffff1c"),1.35,true)
			s.draw_arc(center,radius,a+0.12,a+0.24,10,Color("f4d5b31f"),1.4,true)
	s.draw_circle(center,42,Color("a49880"),true,-1,true)
	var corners=PackedVector2Array()
	var uvs=PackedVector2Array()
	for i in 64:
		var v=Vector2.from_angle(i*TAU/64)
		corners.append(center+v*40.5)
		uvs.append(Vector2(0.5,0.5)+v.rotated(-angle)*0.5)
	s.draw_polygon(corners,PackedColorArray([Color.WHITE]),uvs,tex)
	s.draw_circle(center,3.6,Color("25292d"),true,-1,true)
	s.draw_circle(center,1.8,FG,true,-1,true)
	s.draw_rect(Rect2(40,104,222,230),Color("00000090"))
	s.draw_texture_rect(tex,Rect2(38,103,222,222),false)
	s.draw_rect(Rect2(38,103,222,222),Color("ffffff30"),false,1.0)

func slider(ui,area:Rect2,ratio:float):
	var y=area.get_center().y
	var x=area.position.x
	var progress=clampf(ratio,0,1)*area.size.x
	ui.rect(Rect2(x,y-2,area.size.x,4),Color("485055"),2)
	if progress>0:ui.rect(Rect2(x,y-2,progress,4),GOLD,2)
	ui.screen.draw_circle(Vector2(x+progress,y),6 if area.has_point(pointer) else 4,GOLD,true,-1,true)

func paint(ui):
	var g=ui.game
	var m=g.music
	var s=ui.screen
	var current=m.current
	var playing=m.state==m.State.PLAYING
	var loading=m.state==m.State.BUFFERING
	var now=Time.get_ticks_msec()*0.001
	s.draw_rect(Rect2(Vector2.ZERO,ui.get_viewport().get_visible_rect().size),Color("010509be"))
	s.draw_set_transform(origin(ui))
	ui.rect(Rect2(-1,-1,938,606),Color("5a554a"),19)
	ui.rect(Rect2(Vector2.ZERO,SIZE),Color("121b21"),18)
	ui.rect(Rect2(10,10,416,584),Color("20272a"),13)
	ui.text("КИНО",38,29,25,FG)
	ui.text("ВИНИЛ    /    33 ⅓",212,38,13,GOLD,186,HORIZONTAL_ALIGNMENT_RIGHT)
	s.draw_line(Vector2(38,76),Vector2(398,76),LINE)
	disc(s,m.cover(current),-g.deck.platter.rotation.y)
	ui.text(m.SONGS[current][0],38,342,22,FG,360)
	ui.text(m.album(current),38,374,14,DIM,360)
	slider(ui,SEEK,m.at()/maxf(1.0,m.duration()))
	ui.text(clock(m.at()),38,427,13,DIM)
	ui.text(clock(roundf(m.duration())),326,427,13,DIM,72,HORIZONTAL_ALIGNMENT_RIGHT)
	transport(s,BACK,-1)
	transport(s,NEXT,1)
	s.draw_circle(PLAY,30,GOLD.lightened(0.16) if PLAY.distance_to(pointer)<32 else GOLD,true,-1,true)
	var ink=Color("142026")
	if playing:
		for x in [-5,5]:s.draw_rect(Rect2(PLAY+Vector2(x-2.5,-10),Vector2(5,20)),ink)
	elif loading:
		s.draw_arc(PLAY,17,now*4,now*4+4.4,32,ink,2.4,true)
		s.draw_rect(Rect2(PLAY-Vector2(5,5),Vector2(10,10)),ink)
	else:triangle(s,PLAY+Vector2(1,0),1,11,ink)
	var status="Выбери песню в списке"
	if playing:status="Следующая   ·   "+m.SONGS[(current+1)%m.SONGS.size()][0]
	if m.state==m.State.PAUSED:status="Пауза"
	if loading:status="Загрузка записи…"
	if m.muted:status="Звук выключен   ·   M"
	if m.error!="":status=m.error
	ui.text(status,24,551,14,ui.BAD if m.error!="" else DIM,388,HORIZONTAL_ALIGNMENT_CENTER)
	ui.text("Проигрыватель",467,26,23,FG)
	ui.text("07  /  ПО КРУГУ",699,36,13,GOLD,154,HORIZONTAL_ALIGNMENT_RIGHT)
	if X_BUTTON.has_point(pointer):ui.rect(X_BUTTON,Color("ffffff13"),9)
	var center=X_BUTTON.get_center()
	for d in [Vector2(7,7),Vector2(-7,7)]:s.draw_line(center-d,center+d,FG,1.8,true)
	for i in m.SONGS.size():
		var r=row(i)
		var y=r.position.y
		var active_row=i==current
		if active_row or r.has_point(pointer):
			ui.rect(r,Color("423a31") if active_row else Color("23323a"),9)
		if active_row and playing:
			for k in 3:
				var h=5+11*absf(sin(now*5+k*1.1))
				ui.rect(Rect2(469+k*5,y+30-h/2,3,h),GOLD,1)
		else:ui.text("%02d"%(i+1),466,y+21,13,GOLD if active_row else DIM,24,HORIZONTAL_ALIGNMENT_CENTER)
		s.draw_texture_rect(m.cover(i),Rect2(501,y+8,44,44),false)
		s.draw_rect(Rect2(501,y+8,44,44),LINE,false,1)
		ui.text(m.SONGS[i][0],559,y+8,16,GOLD if active_row else FG,263)
		ui.text(m.album(i),559,y+32,13,DIM,268)
		ui.text(clock(roundf(m.duration()) if active_row else m.SONGS[i][3]),834,y+20,14,DIM,61,HORIZONTAL_ALIGNMENT_RIGHT)
	s.draw_line(Vector2(466,529),Vector2(898,529),LINE)
	ui.text("Esc   ·   Закрыть",467,546,14,DIM)
	ui.text("Без звука" if m.muted else "Громкость",610,546,14,GOLD if MUTE.has_point(pointer) or m.muted else DIM,100,HORIZONTAL_ALIGNMENT_RIGHT)
	slider(ui,LEVEL,0.0 if m.muted else m.volume)
	s.draw_set_transform(Vector2.ZERO)
