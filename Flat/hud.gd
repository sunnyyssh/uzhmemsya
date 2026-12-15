extends CanvasLayer

const APPLY_EXAMPLE=210
const CHOOSE=300
const SKY=Color("9dd5fa")
const PAPER=Color("f7f0e2")
const MUTED=Color("c2c7c7")
const AMBER=Color("ffcc83")
const MINT=Color("96dfba")
const BAD=Color("ff9580")
const INK=Color("142026")
const PANEL=Color("10181ff2")
const LINE=Color("ffffff24")
const STATS=[Color("afd2ed"),Color("e9b582"),Color("a7c7b2")]
const NAMES=["Кровать","Стол","Кухня","Холодильник","Барсик"]
const DAY=["Лечь спать","Поработать","Разогреть ужин","Достать еду"]
const GUIDE=[
	["Каждый месяц","Расставь мебель, выполни пункты слева и нажми пробел."],
	["Левая кнопка","Клик — взять. Веди мышь без зажатия. Ещё клик — поставить."],
	["Q / E  ·  колесо","Плавный поворот. R — на 90°, T — на 180°. Shift — точнее."],
	["ПКМ  ·  Z","Отменить перенос или вернуть последний ход."],
	["Пересечение","Вещи можно ставить друг на друга. Наведи на красные и выбери по названию."],
	["C  ·  L","Переселить кота или переключить лампу."],
	["H","Показать или скрыть подсказку. Пример включается отдельно."],
	["Tab","По желанию пройди день сам. WASD — ходить, F — действие."],
	["Винил","Щёлкни по проигрывателю или конверту у ковра. Esc — закрыть."],
	["V  ·  F2  ·  M","Вид из комнаты, скрыть интерфейс, переключить звук."],
	["R × 2  ·  N × 2","Сбросить месяц или начать год с ноября."]
]
var screen:Control
var font:Font
var game
var help=false
var buttons=[]
var title=""
var detail=""
var context=""
var target=-1
var highlight_zone=false
var marker=Rect2()
var marker_text=""
var point=Vector2.ZERO
var list_rect=Rect2()
var top_bar=Rect2()
var dock=Rect2()
var notice=""
var positive=false
var first_step=-1
var pointer=Vector2(-1,-1)
var ghost=-1
var hint_box=Rect2()
var hint_heading=""
var hint_body=""
var choice_rows={}
var chooser=Rect2()

func _ready():
	game=get_parent()
	screen=Control.new()
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	font=ThemeDB.fallback_font
	var strip=ColorRect.new()
	strip.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var vignette=ShaderMaterial.new()
	vignette.shader=preload("res://shade.gdshader")
	strip.material=vignette
	strip.color=Color.WHITE
	screen.add_child(strip)
	strip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Keep the vignette behind the drawing, including on high-DPI displays.
	strip.show_behind_parent=true
	screen.draw.connect(paint)
	get_viewport().size_changed.connect(refresh)

func rect(r:Rect2,c:Color,radius:int=10):
	var style=StyleBoxFlat.new()
	style.bg_color=c
	style.set_corner_radius_all(radius)
	screen.draw_style_box(style,r)

func width(s:String,pts:int)->float:
	return font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pts).x

func text(s:String,x:float,y:float,pts:int,color=PAPER,limit:float=-1,align=HORIZONTAL_ALIGNMENT_LEFT):
	if s.is_empty():return
	while limit>0 and pts>12 and width(s,pts)>limit:pts-=1
	screen.draw_string(font,Vector2(x,y+font.get_ascent(pts)),s,align,limit,pts,color)

func button(id:int,r:Rect2,label:String,hot=false):
	buttons.append([id,r,label,hot])

func hit(p:Vector2,include_choices:bool=true)->int:
	if not screen.visible or game.first:return 0
	if include_choices and chooser.has_point(p):
		for i in choice_rows:
			if choice_rows[i].has_point(p):return CHOOSE+i
		return -1
	for b in buttons:
		if b[1].has_point(p):return b[0]
	if help:return -1
	if marker.has_point(p) and target>=0 and game.sel<0:
		return KEY_C if target==4 else 200+target
	if dock.has_point(p) or list_rect.has_point(p) or top_bar.has_point(p) or hint_box.has_point(p):return -1
	return 0

func close_choices():
	choice_rows.clear()
	chooser=Rect2()

# Include hidden neighbours, even if they do not have a visible surface to pick.
func track_pointer():
	if game.records.active or game.conflicts.is_empty() or game.sel>=0 or game.orbiting or help or game.confirm_key or game.cat_view or game.first or game.finished or game.postcard or game.transitioning or not screen.visible:
		close_choices()
		return
	# Keep a short bridge to the list so the cursor can leave the mesh.
	if chooser.has_area() and chooser.grow(16).has_point(pointer):return
	if hit(pointer,false)!=0 or game.over_deck(pointer):
		close_choices()
		return
	var first=game.pick(pointer)
	if not game.conflicts.has(first):
		close_choices()
		return
	if choice_rows.has(first):return
	close_choices()
	var ids=[first]
	var index=0
	while index<ids.size():
		for other in game.conflicts[ids[index]]:
			if other not in ids:ids.append(other)
		index+=1
	ids.sort()
	var size=Vector2(166,37+ids.size()*36)
	var right=dock.end.x
	var y=clampf(pointer.y-size.y*0.5,12,dock.position.y-size.y-8)
	if hint_box.has_area() and y<hint_box.end.y and y+size.y>hint_box.position.y:
		right=hint_box.position.x-8
	if y<108:right=minf(right,dock.end.x-172)
	var x=pointer.x+12
	if x+size.x>right:x=pointer.x-12-size.x
	chooser=Rect2(Vector2(maxf(8,x),y),size)
	for k in ids.size():
		choice_rows[ids[k]]=Rect2(chooser.position+Vector2(7,30+k*36),Vector2(size.x-14,32))

func draw_choices():
	if not chooser.has_area():return
	rect(chooser,PANEL,10)
	text("Что взять?",chooser.position.x+14,chooser.position.y+7,14,BAD)
	for i in choice_rows:
		var row=choice_rows[i]
		var hover=row.has_point(pointer)
		rect(row,BAD if hover else Color("3c3033"),6)
		text(NAMES[i],row.position.x+10,row.position.y+5,15,INK if hover else PAPER,row.size.x-20)

func refresh():
	if not is_node_ready() or game.rows.is_empty():return
	var m=game.m
	var task=game.current
	var sz=get_viewport().get_visible_rect().size
	var w=sz.x
	var h=sz.y
	buttons.clear()
	notice=""
	context=""
	positive=false
	marker=Rect2()
	target=-1
	highlight_zone=false
	ghost=-1
	hint_box=Rect2()
	hint_heading=""
	hint_body=""
	first_step=-1
	dock=Rect2(18,h-137,w-36,119)
	top_bar=Rect2(18,18,313,52)
	list_rect=Rect2()
	if help:
		close_choices()
		button(KEY_F1,Rect2(w*0.5-116,h*0.5+230,232,42),"Вернуться в игру    Esc",true)
		screen.queue_redraw()
		return
	if not game.first and not game.transitioning:
		button(KEY_F1,Rect2(w-183,18,165,40),"Как играть    F1")
		if not game.cat_view and game.sel<0 and not game.confirm_key and game.flat.pet.visible:
			button(KEY_B,Rect2(w-183,66,165,38),"Барсик вблизи    B")
	var primary=Rect2(w-305,h-113,265,50)
	var feedback=game.until>Time.get_ticks_msec()
	if game.cat_view:
		title="Барсик спит "+["на кровати","на подоконнике","на ноутбуке"][m.cat]
		detail="Нажми F2, чтобы скрыть интерфейс."
		context="Нажми B или Esc, чтобы вернуться."
		button(KEY_B,primary,"Вернуться    B",true)
	elif game.confirm_key:
		title="Начать год заново?" if game.confirm_key==KEY_N else "Сбросить этот месяц?"
		detail="Нажми ту же клавишу ещё раз. Esc — оставить всё как есть."
		context="Новая расстановка заменит текущую."
		button(game.confirm_key,primary,"Подтвердить",true)
	elif game.transitioning:
		title=m.MONTHS[m.month]+" пережит!"
		detail="Дверца открывается, проходы свободны, можно выспаться."
		context="Дальше — "+m.MONTHS[m.month+1].to_lower() if m.month<11 else "Пора подводить итоги."
		positive=true
	elif game.finished:
		title="Ты прожил целый год"
		detail="540 000 ₽ за год. Было 16 м², осталось 9. Барсик с тобой."
		context="Палыч    «Продлевать будем? Есть вариант поменьше»."
		button(KEY_N,primary,"Снова с ноября    N",true)
	elif game.postcard:
		title="Проживи год в съёмной квартире"
		detail="Задание на "+m.MONTHS[m.month].to_lower()+"   ·   "+m.assignment()[0]
		context="Палыч    "+m.NOTES[m.month]
		button(KEY_ENTER,primary,"К перестановке    Enter",true)
		button(KEY_N,Rect2(w-305,h-55,265,28),"Начать с ноября    N")
	elif game.first:
		first_person()
	else:
		list_rect=Rect2(18,78,313,72+game.rows.size()*34)
		plan(primary)
	if not game.cat_view and not game.confirm_key and not game.transitioning and not game.postcard and not game.finished and feedback:
		if game.message!=title and game.message!=detail:
			notice=game.message
	if not game.saved:notice="Не удалось сохранить игру. Проверь свободное место."
	project()
	if chooser.has_area() and (chooser.end.y>dock.position.y or chooser.intersects(hint_box) or chooser.end.x>dock.end.x):close_choices()
	track_pointer()
	screen.queue_redraw()

func plan(primary:Rect2):
	var m=game.m
	var task=game.current
	var i=game.sel
	var w=get_viewport().get_visible_rect().size.x
	if task.ok and i<0:
		positive=true
		title="Всё готово. Заверши месяц"
		detail="Пробел выполнит все дела. По желанию можешь войти в комнату и сделать их сам."
		context="Результат сохранится автоматически."
		button(KEY_SPACE,primary,"Прожить месяц    Пробел",true)
		button(KEY_TAB,Rect2(primary.position.x,primary.end.y+8,265,28),"Пройти день самому    Tab")
		return
	if game.hints:
		hint_box=Rect2(w-315,120,297,252)
		strategy(Rect2(w-299,268,265,48))
		hint_heading=title
		hint_body=detail
		positive=false
	var objective=m.assignment()
	title="Задание   ·   "+objective[0]
	detail=objective[1]
	context="Клик — взять. Веди мышь без зажатия. Ещё клик — поставить. ПКМ — отмена."
	if i>=0:
		context="ЛКМ — поставить. ПКМ — отмена. R — 90°. T — 180°. Колесо — вращать."
		if game.conflicts.has(i) and m.fixed_hit(i,m.plan[i])=="":
			context="Можно поставить временно. До конца месяца раздвинь красную мебель."
	elif not game.conflicts.is_empty():
		context="Наведи на красную мебель и выбери вещь по названию."
	elif game.until>Time.get_ticks_msec() and game.message.begins_with("Пример"):
		context="Z — вернуть свою расстановку."
	button(KEY_H,primary,"Скрыть подсказку    H" if game.hints else "Показать подсказку    H")
	var small=Rect2(primary.position.x,primary.end.y+8,primary.size.x,28)
	if i>=0:
		button(KEY_ESCAPE,small,"Отменить перенос    Esc")
	else:button(KEY_SPACE,small,"Проверить    Пробел")

func strategy(primary:Rect2):
	var m=game.m
	var task=game.advice
	var i=game.sel
	var small=Rect2(primary.position.x,primary.end.y+8,primary.size.x,28)
	target=task.target
	title=task.problem
	detail=task.action
	var step=game.move_step if i>=0 else task.get("step","")
	if step=="desk":ghost=1
	if step=="bed":ghost=0
	if i>=0:
		target=i
		var why=m.fits(i,m.plan[i])
		title=NAMES[i]+"    "+str(roundi(rad_to_deg(m.plan[i].z)))+"°"
		detail="Веди мышь. ЛКМ — поставить, ПКМ — отменить."
		if why!="":
			title=NAMES[i]+"   ·   мешает "+why.to_lower()
			detail="Сдвинь вещь на свободное место внутри комнаты."
			if m.spill(i)>0:detail="Выйди из красной зоны. Сдвинь вещь внутрь ещё на %d см." % ceili(m.spill(i)*100)
			elif why=="Коробки":detail="Оставь коробки на месте и передвинь мебель дальше от них."
			elif why in m.ITEMS:
				title="Можно поставить временно"
				detail="Подтверди перенос. Потом наведи на красную мебель и выбери, что переставить."
		elif not m.reason(i).is_empty():
			title=m.reason(i)
			detail="Разверни дверцу к проходу. Нужен угол от 76°." if i==3 else "Освободи отмеченное место за стулом."
		elif m.ZONES.has(m.month) and m.ZONES[m.month][0]==i:
			var distance=m.remaining(m.focus_point(i))
			if distance>0:
				title="Разверни кровать подушкой к двери" if i==0 and m.turn_helps() else "До зелёной полосы ещё %d см" % ceili(distance*100)
				detail="Нажми T для поворота на 180°." if i==0 and m.turn_helps() else "Перенеси отмеченную точку в зелёную полосу."
			else:
				title="На месте! Подтверди расстановку"
				detail="Отпусти кнопку мыши." if game.dragging else "Щёлкни ещё раз, чтобы поставить вещь."
				positive=true
		var turn=i==0 and m.turn_helps() and m.remaining(m.focus_point(0))>0
		if step=="desk" and (why=="" or why in m.ITEMS):
			if absf(angle_difference(m.plan[1].z,PI/2))>0.14:
				title="Разверни стол стулом в комнату"
				detail="R — повернуть на 90°. Колесом можно точнее настроить угол."
				button(KEY_R,primary,"Повернуть стол    R",true)
				button(KEY_ESCAPE,small,"Отменить    Esc")
				return
			elif why=="":
				title="Веди стол к пунктирному контуру"
				detail="Веди курсор к кружку у контура. Щёлкни, чтобы поставить стол."
		if step=="bed" and why=="":
			title="Кровать у окна"
			detail="Веди кровать к контуру и щёлкни. Совпадение может быть приблизительным."
		if why in m.ITEMS:button(KEY_ENTER,primary,"Поставить временно    Enter",true)
		elif turn:button(KEY_T,primary,"Развернуть кровать    T",true)
		elif why.is_empty():button(KEY_ENTER,primary,"Поставить здесь    Enter",true)
		else:button(KEY_ESCAPE,primary,"Отменить перенос    Esc")
		if turn or why.is_empty() or why in m.ITEMS:button(KEY_ESCAPE,small,"Отменить    Esc")
	else:
		match task.key:
			KEY_C:button(KEY_C,primary,"Переселить кота    C",true)
			KEY_L:button(KEY_L,primary,"Выключить лампу    L" if m.lamp else "Включить лампу    L",true)
			_:
				if target in [0,1,2,3]:
					button(200+target,primary,"Взять "+m.ACTIONS[target],true)
					if step!="":title=task.problem
					elif task.id=="zone" and target==0 and m.turn_helps():
						title="Подушка должна быть у двери"
						detail="Щёлкни по кровати, затем разверни её клавишей T."
					elif task.id=="zone":
						title=task.title
					elif task.id=="fit" and m.spill(target)>0:
						title="Убери "+m.ACTIONS[target]+" из красной зоны"
		button(APPLY_EXAMPLE,small,"Применить готовый вариант")
	highlight_zone=ghost==1 or (m.ZONES.has(m.month) and target==m.ZONES[m.month][0] and (task.id=="zone" or i==target))

func first_person():
	var task=game.current
	var m=game.m
	context="WASD — идти. Мышь — осмотр. F — действие. Tab — к перестановке."
	if not task.ok:
		title="Задание   ·   "+task.title
		detail="Tab — вернуться к расстановке."
		return
	for i in [3,2,1,0]:
		if not game.used[i]:
			target=i
			break
	if target<0:return
	first_step=target
	title=DAY[target]+"   ·   "+NAMES[target].to_lower()
	var aim=game.pick(get_viewport().get_visible_rect().size*0.5)
	if not m.in_reach(game.visitor,target):
		detail=["Подойди сбоку к кровати.","Встань возле стула.","Подойди к мойке спереди.","Подойди со стороны ручки."][target]
	elif aim!=target:detail="Наведи точку в центре экрана на предмет."
	else:
		detail="Нажми F, чтобы "+DAY[target].to_lower()+"."
		positive=true
	if game.until>Time.get_ticks_msec() and not game.sub.is_empty():context=game.sub

func project():
	marker=Rect2()
	if not game.hints or target<0 or game.sel>=0 or game.postcard or game.transitioning or game.finished or help:return
	var m=game.m
	if game.conflicts.has(target):return
	var cam=game.cam
	var p:Vector3
	marker_text=NAMES[target]
	if target==4:
		if not game.flat.pet.visible:return
		p=game.flat.pet.position+Vector3.UP*0.125
	else:
		var local=Vector2.ZERO
		if highlight_zone and target==0:
			local=Vector2(0,-0.65)
			marker_text="Подушка"
		var pos=m.to_room(m.plan[target],local)
		p=Vector3(pos.x,[0.61,0.82,1.10,1.5][target],pos.y)
	var sz=get_viewport().get_visible_rect().size
	if game.first:
		var local=cam.to_local(p)
		if local.z> -0.02 or not cam.is_position_in_frustum(p):
			detail="Повернись "+("влево" if local.x<0 else "вправо")+" к "+["кровати","столу","кухне","холодильнику"][target]+"."
			return
	var projected=cam.unproject_position(p)
	if cam.is_position_behind(p) or projected.y<0 or projected.y>sz.y or projected.x<0 or projected.x>sz.x:return
	point=projected
	if not game.first and target<4 and marker_text!="Подушка":marker_text="Взять "+m.ACTIONS[target]
	var w=width(marker_text,15)+36
	var y=clampf(point.y-60,82,sz.y-184)
	var x=clampf(point.x-w/2,24,sz.x-w-24)
	if list_rect.has_point(Vector2(x,y)):x=list_rect.end.x+10
	marker=Rect2(x,y,w,31)

func floor_pt(x:float,z:float)->Vector2:
	return game.cam.unproject_position(Vector3(x,0.018,z))

func patch(l,r,a,b,c:Color,label:String):
	var poly=PackedVector2Array([floor_pt(l,a),floor_pt(r,a),floor_pt(r,b),floor_pt(l,b)])
	var tint=c
	tint.a=0.16
	screen.draw_colored_polygon(poly,tint)
	poly.append(poly[0])
	screen.draw_polyline(poly,c,1.9,true)
	var center=floor_pt((l+r)*0.5,(a+b)*0.5)
	var n=width(label,13)+24
	if center.y<dock.position.y-18 and center.y>85:
		rect(Rect2(center.x-n/2,center.y-13,n,26),INK,6)
		text(label,center.x-n/2,center.y-9,13,c,n,HORIZONTAL_ALIGNMENT_CENTER)

func zones():
	var m=game.m
	if game.first or game.cat_view or game.postcard or game.transitioning or game.finished or game.confirm_key:return
	# All four floor corners must project in front of the camera.
	for x in [-2,2]:
		for z in [-2,2]:
			if game.cam.is_position_behind(Vector3(x,0,z)):return
	if game.obstructs_wall() and m.month:
		patch(m.right(),minf(2,m.right()+1),-2,2,BAD,"Освободить")
	if highlight_zone and ghost<0:
		var z=m.ZONES[m.month]
		var what="Подушка" if z[0]==0 else "Центр "+("стола" if z[0]==1 else "кухни")
		patch(-2,m.right(),z[1] if z[2]>0 else -2,2 if z[2]>0 else z[1],MINT,what+" сюда")
	if ghost>=0:
		footprint(ghost,m.DESK_SPOT if ghost==1 else m.BED_SPOT,MINT,true)
	# The front wall is cut away, so keep its doorway identifiable.
	if m.ZONES.has(m.month) or game.hints or game.sel>=0:
		var door=floor_pt(-0.15,1.93)
		if door.y<=dock.position.y+50.0:door.y=minf(door.y,dock.position.y-18.0)
		if door.y<dock.position.y-13 and door.y>75:
			rect(Rect2(door.x-33,door.y-12,66,24),PANEL,5)
			text("ВХОД",door.x-33,door.y-8,12,PAPER,66,HORIZONTAL_ALIGNMENT_CENTER)

func paint():
	if game.rows.is_empty():return
	if game.records.active:
		game.records.paint(self)
		return
	var m=game.m
	var sz=get_viewport().get_visible_rect().size
	var h=sz.y
	var w=sz.x
	zones()
	pointer_hint()
	if marker.size.x>0:
		var c=AMBER if not positive else MINT
		var anchor=Vector2(marker.get_center().x,marker.end.y)
		screen.draw_line(anchor,point,INK,4,true)
		screen.draw_line(anchor,point,c,1.7,true)
		screen.draw_circle(point,7,INK)
		screen.draw_circle(point,4.2,c)
		rect(marker,c,8)
		text(marker_text,marker.position.x,marker.position.y+5,15,INK,marker.size.x,HORIZONTAL_ALIGNMENT_CENTER)
	rect(top_bar,PANEL)
	text(m.MONTHS[m.month],35,29,21,PAPER,118)
	text("%02d / 12" % [m.month+1],158,35,13,MUTED)
	text("%d м²" % m.AREA[m.month],251,31,18,AMBER,68)
	if list_rect.size.x>0:
		rect(list_rect,PANEL)
		var total=game.rows.filter(func(row):return row.ok).size()
		text(m.THEMES[m.month],35,93,18,PAPER,225)
		text("%d/%d" % [total,game.rows.size()],270,95,16,MINT if total==game.rows.size() else AMBER)
		for j in game.rows.size():
			var row=game.rows[j]
			var y=133+j*34
			var focus=not row.ok and row.id==game.current.id
			var color=BAD if row.id=="overlap" else (MINT if row.ok else (AMBER if focus else MUTED))
			if focus:rect(Rect2(29,y-4,290,29),Color(color,0.10),5)
			var pos=Vector2(47,y+10)
			screen.draw_arc(pos,8,0,TAU,24,color,1.5,true)
			if row.ok:
				screen.draw_polyline(PackedVector2Array([pos+Vector2(-4,0),pos+Vector2(-1,3),pos+Vector2(5,-3)]),color,2,true)
			elif focus:screen.draw_circle(pos,3.8,color)
			text(row.title,65,y,15,color,247)
		text("45 000 ₽   ·   аренда за месяц",34,list_rect.end.y+10,14,MUTED)
		text("C   Барсик — "+["на кровати","на подоконнике","на ноутбуке"][m.cat],36,list_rect.end.y+38,14)
		text("L   Лампа "+("включена" if m.lamp else "выключена"),36,list_rect.end.y+61,14)
		if game.music.state!=game.music.State.IDLE:
			var track=game.music.current
			var y=list_rect.end.y+91
			screen.draw_texture_rect(game.music.cover(track),Rect2(36,y,28,28),false)
			var name=game.music.SONGS[track][0]
			if game.music.state==game.music.State.FAILED:name="Запись недоступна"
			if game.music.state==game.music.State.PAUSED:name="Пауза  ·  "+name
			if game.music.state==game.music.State.BUFFERING:name="Загрузка…"
			text(name,74,y+4,14,AMBER,236)
	if game.first:
		screen.draw_circle(sz/2,2.1,PAPER)
		if game.over_deck(sz/2):
			rect(Rect2(sz/2+Vector2(-120,23),Vector2(240,32)),PANEL,8)
			text("ЛКМ  ·  Проигрыватель",sz.x/2-120,sz.y/2+29,14,AMBER,240,HORIZONTAL_ALIGNMENT_CENTER)
	if not notice.is_empty():
		var length=minf(w-708,width(notice,15)+36)
		rect(Rect2((w-length)/2,21,length,36),PANEL)
		text(notice,(w-length)/2+12,29,15,AMBER,length-24,HORIZONTAL_ALIGNMENT_CENTER)
	rect(dock,PANEL,13)
	var scores=m.scores()
	for i in 3:
		var y=h-117+i*30
		var c=STATS[i] if scores[i]>=m.minimum(i) else BAD
		text(m.VARIABLES[i],36,y,14,PAPER)
		text(str(scores[i]),129,y,14,c)
		rect(Rect2(163,y+7,105,6),Color("475059"),3)
		rect(Rect2(163,y+7,maxf(0,1.05*scores[i]),6),c,3)
		var minimum=163+m.minimum(i)*1.05
		screen.draw_line(Vector2(minimum,y+4),Vector2(minimum,y+16),PAPER,1.3)
	screen.draw_line(Vector2(289,h-116),Vector2(289,h-39),LINE,1.4)
	var space=w-(350 if game.first or game.transitioning else 639)
	text(title,313,h-123,21,MINT if positive else PAPER,space)
	text(detail,313,h-87,16,AMBER,space)
	text(context,313,h-53,14,MUTED,space)
	if hint_box.has_area():
		rect(hint_box,Color("112637f7"),12)
		var x=hint_box.position.x+16
		text("ПОДСКАЗКА",x,134,14,SKY)
		text(hint_heading,x,160,17,PAPER,265)
		var sentence=""
		var y=191
		for word in hint_body.split(" "):
			var line=sentence+" "+word if not sentence.is_empty() else word
			if width(line,14)>264:
				text(sentence,x,y,14,SKY,265)
				y+=20
				sentence=word
			else:sentence=line
		text(sentence,x,y,14,SKY,265)
	if help:
		screen.draw_rect(Rect2(Vector2.ZERO,sz),Color("03070bad"))
		var pos=sz/2-Vector2(391,295)
		rect(Rect2(pos,Vector2(782,590)),PANEL,18)
		text("Как прожить год в съёмной квартире",pos.x+32,pos.y+24,25)
		for i in GUIDE.size():
			var y=pos.y+79+i*39
			text(GUIDE[i][0],pos.x+32,y,16,AMBER,171)
			text(GUIDE[i][1],pos.x+208,y,16,PAPER,542)
	for entry in buttons:
		var r=entry[1]
		var hover=r.has_point(get_viewport().get_mouse_position())
		var bg=(MINT if positive else AMBER) if entry[3] else Color("27343d")
		if entry[3] and hint_box.has_point(r.get_center()):bg=SKY
		rect(r,bg.lightened(0.13) if hover else bg,8)
		var pts=16 if entry[3] else 14
		text(entry[2],r.position.x+7,r.position.y+(r.size.y-font.get_height(pts))*0.5,pts,INK if entry[3] else PAPER,r.size.x-14,HORIZONTAL_ALIGNMENT_CENTER)
	draw_choices()

func footprint(i:int,pose:Vector3,c:Color,suggestion:bool):
	var m=game.m
	var poly=PackedVector2Array()
	for sign_pair in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		var corner=m.to_room(pose,sign_pair*m.DIM[i]*0.5)
		if game.cam.is_position_behind(Vector3(corner.x,0,corner.y)):return
		poly.append(floor_pt(corner.x,corner.y))
	var tint=c
	tint.a=0.16 if suggestion else 0.095
	screen.draw_colored_polygon(poly,tint)
	for j in 4:
		var a=poly[j]
		var b=poly[(j+1)%4]
		if suggestion:
			screen.draw_dashed_line(a,b,INK,4,8)
			screen.draw_dashed_line(a,b,c,2,8)
		else:screen.draw_line(a,b,c,2.1,true)
	var center=floor_pt(pose.x,pose.y)
	if suggestion:
		var caption="Стол сюда" if i==1 else "Кровать сюда"
		if game.sel==i:
			# The cursor is often higher than the floor, especially when using a label.
			var anchor=Vector3(pose.x+game.grabbed.x,game.grab_height,pose.y+game.grabbed.y)
			var aim=game.cam.unproject_position(anchor)
			if aim.distance_to(center)>25:
				screen.draw_line(center,aim,INK,4,true)
				screen.draw_line(center,aim,MINT,1.6,true)
				screen.draw_circle(aim,10,INK)
				screen.draw_arc(aim,7,0,TAU,24,MINT,2.4,true)
				screen.draw_circle(aim,2.3,MINT)
		var w=width(caption,14)+22
		rect(Rect2(center.x-w/2,center.y-14,w,28),INK,6)
		text(caption,center.x-w/2,center.y-10,14,c,w,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		screen.draw_circle(center,6,INK)
		screen.draw_circle(center,3.8,c)

func pointer_hint():
	if help or game.postcard or game.first or game.finished or game.cat_view or game.transitioning or game.confirm_key or not screen.visible:return
	var m=game.m
	var i=game.sel
	var focus=hit(pointer)-CHOOSE
	for id in game.conflicts:
		if id!=focus:footprint(id,m.plan[id],BAD,false)
	if game.conflicts.has(focus):footprint(focus,m.plan[focus],PAPER,false)
	var on_ui=hit(pointer)!=0
	var caption=""
	var color=AMBER
	if i>=0:
		var fixed=m.fixed_hit(i,m.plan[i])
		color=BAD if fixed!="" or game.conflicts.has(i) else MINT
		if fixed!="":caption="Мешает "+fixed.to_lower()
		elif game.conflicts.has(i):
			caption="Отпусти, чтобы поставить временно" if game.dragging else "ЛКМ  ·  поставить временно"
		elif game.dragging:caption="Отпусти, чтобы поставить"
		else:caption="ЛКМ  ·  поставить"
		if not game.conflicts.has(i):footprint(i,m.plan[i],color,false)
	elif not on_ui and not chooser.has_area() and game.over_deck(pointer):
		caption="ЛКМ  ·  Проигрыватель"
	elif not on_ui and not chooser.has_area():
		i=game.pick(pointer)
		if i>=0 and not game.conflicts.has(i):
			caption="ЛКМ  ·  взять "+m.ACTIONS[i]
			footprint(i,m.plan[i],color,false)
	if on_ui or caption=="" or pointer.x<0:return
	var w=width(caption,14)+24
	var sz=get_viewport().get_visible_rect().size
	var x=clampf(pointer.x+18,10,sz.x-w-10)
	var y=pointer.y+22
	if y>dock.position.y-36:y=pointer.y-48
	rect(Rect2(x,y,w,30),PANEL,8)
	text(caption,x+12,y+5,14,color,w-22)
