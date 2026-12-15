extends "res://hud.gd"
var tips=[
	"На кровати должно остаться место для сна.",
	"Перед столом нужно место, чтобы отодвинуть стул.",
	"Слева от мойки есть место для техники.",
	"Дверца должна открываться хотя бы на 50°.",
	"Можно положить набок или перевернуть вверх дном.",
	"На крышку можно поставить коробку поменьше.",
	"На крышке поместятся книги.",
	"Рабочая высота от 35 до 155 см.",
	"Чай у розетки добавляет 5 к кайфу.",
	"Книги в пределах досягаемости дают 4 к кайфу.",
	"Рядом с окном прибавит 6 к кайфу.",
	"Поднеси к боковой стене. F — включить.",
	"Если занять кресло лежанкой, кайф снизится на 8.",
	"F — открыть шкаф. Оставь место перед створками.",
	"Пересели Барсика на лежанку клавишей C.",
	"Клик — музыка. Потяни, чтобы перенести. На холодильнике дребезжит."
]
var center
var w
var h
var shade:GradientTexture2D
var flip_area=Rect2()
func refresh():screen.queue_redraw()
func over_flip(pos):return flip_area.has_point(pos)
func btn(id,r,label,bright=false):
	buttons.append([id,r])
	var hover=r.has_point(pointer)
	rect(r,(Color("ffdc9c") if hover else AMBER) if bright else (Color("394953") if hover else Color("223039f5")),8)
	text(label,r.position.x+12,r.get_center().y-12,17,INK if bright else PAPER,r.size.x-24,HORIZONTAL_ALIGNMENT_CENTER)
func paint():
	buttons.clear()
	flip_area=Rect2()
	var s=get_viewport().get_visible_rect().size
	w=s.x
	h=s.y
	center=s/2
	var g=game
	if g.records.active:g.records.paint(self);return
	if g.cat_view:
		if g.cat_hint>0:label_at("Погладить — веди с зажатой ЛКМ     ·     B или ПКМ — вернуться",Vector2(w/2,h-48))
		return
	if g.page in ["home","options","games"]:menu();return
	if g.page in ["letter","bill","work"]:construction();return
	if g.page=="end":finale();return
	if g.page=="help":instructions();return
	if g.first:
		screen.draw_circle(center,3,PAPER)
		var i=g.pick(center)
		var line="WASD   идти      ·      Tab   к плану"
		if i>=0:line=g.m.NAMES[i]+"     ·     F   "+(DAY[i] if i<4 else "взаимодействовать")
		label_at(line,Vector2(w/2,h-72))
	else:play()
	notice=g.message if g.until else ""
	if notice!="":label_at(notice+"  "+g.sub,Vector2(w/2,36))
	if not g.saved:label_at("Не удалось сохранить игру",Vector2(w/2,84))
func label_at(line,p):
	var length=minf(w-40,width(line,16)+32)
	var x=clampf(p.x-length/2,8,w-length-8)
	var y=clampf(p.y-19,4,h-45)
	rect(Rect2(x,y,length,40),PANEL)
	text(line,x+12,y+8,16,AMBER,length-24,HORIZONTAL_ALIGNMENT_CENTER)
func menu():
	var g=game
	if shade==null:
		shade=GradientTexture2D.new()
		shade.width=1024
		shade.height=4
		shade.fill_to=Vector2(1,0)
		shade.gradient=Gradient.new()
		shade.gradient.offsets=PackedFloat32Array([0,.17,.48,.85])
		shade.gradient.colors=PackedColorArray([Color("070b0dfb"),Color("070b0def"),Color("070b0d7e"),Color("070b0d00")])
	screen.draw_texture_rect(shade,Rect2(0,0,w,h),false)
	var x=w*.072
	var y=center.y-269
	text("Д О Г О В О Р    Н А Й М А      /      0 1",x,y,14,AMBER)
	text("УЖМЁМСЯ",x-3,y+22,72)
	text("Двенадцать месяцев в съёмной квартире",x,y+118,18,MUTED)
	var a=y+188
	if g.page=="home":
		if g.exists:
			btn("continue",Rect2(x,a,329,48),"Продолжить   ·   № %d   ·   "%g.active_slot+g.m.MONTHS[g.saved_data[0]],true)
			a+=55
		btn("new",Rect2(x,a,329,48),"Новая игра",not g.exists)
		a+=55
		if g.exists:
			btn("games",Rect2(x,a,329,48),"Мои партии    ·    %d"%g.games.size())
			a+=55
		btn("options",Rect2(x,a,329,48),"Настройки")
		btn("quit",Rect2(x,a+55,329,48),"Выйти")
		if FileAccess.file_exists("user://lease-v3.json"):btn("legacy",Rect2(x,a+110,329,39),"Старая партия   ·   0.7")
	elif g.page=="games":
		var ids=g.games.keys()
		ids.sort()
		ids.reverse()
		var start=g.list_page*5
		text("Мои партии",x,a-32,19,AMBER)
		for j in mini(5,ids.size()-start):
			var id=ids[start+j]
			var data=g.games[id]
			var month=data[0]
			var line="№ %d    ·    %s    ·    %s"%[id,g.m.MONTHS[month],g.m.metres(month,data.size()>7 and data[7])]
			if data[3]:line+="    ·    Финал"
			btn(id,Rect2(x,a+j*51,355,45),line,id==g.active_slot)
		btn("back",Rect2(x,a+264,119,42),"Назад")
		if start>0:btn("newer",Rect2(x+127,a+264,110,42),"Новее")
		if start+5<ids.size():btn("older",Rect2(x+245,a+264,110,42),"Старее")
	else:
		btn("mute",Rect2(x,a,320,49),"Звук   ·   "+("выкл" if g.audio.silent else "вкл"))
		text("Музыка     %d %%"%roundi(g.music.volume*100),x,a+80,19)
		btn("minus",Rect2(x+194,a+68,57,47),"−")
		btn("plus",Rect2(x+261,a+68,57,47),"+")
		btn("back",Rect2(x,a+143,320,49),"Назад",true)
	screen.draw_line(Vector2(x,h-96),Vector2(x+325,h-96),LINE)
	text("45 000 ₽ в месяц  ·  коммуналка отдельно",x,h-73,16,MUTED)
func construction():
	var g=game
	var m=g.m
	var n=m.month if g.page=="bill" else m.month+1
	var old=m.area(n-1,m.modern)
	var now=m.area(n,m.modern)
	var prev=m.metres(n-1,m.modern)
	var after=m.metres(n,m.modern)
	if g.page!="bill":
		for k in 8:
			var x=m.edge(n-1,k)
			var edge=m.edge(n,k)
			if is_equal_approx(x,edge):continue
			var z=k%4-2
			screen.draw_colored_polygon(PackedVector2Array([floor_pt(edge,z),floor_pt(x,z),floor_pt(x,z+1),floor_pt(edge,z+1)]),Color("e8594966"))
			for j in 6:
				screen.draw_line(floor_pt(edge,z+j*.166),floor_pt(edge,z+j*.166+.105),BAD,3,true)
		if m.door_x(n)!=m.door_x(n-1):
			label_at("Новый вход",floor_pt(m.door_x(n),1.85))
		elif m.split_x(n)<m.right_at(n):
			for i in 21:
				var z=i*.19-2
				screen.draw_line(floor_pt(m.split_x(n),z),floor_pt(m.split_x(n),z+.117),AMBER,2,true)
		rect(Rect2(24,22,374,102),PANEL)
		text("Уведомление собственника",45,39,16,AMBER)
		text(prev+"   →   "+after,45,64,31)
		if g.page=="letter":
			rect(Rect2(24,h-116,w-48,92),PANEL)
			text("«"+(m.MAIL[n] if m.modern else m.LETTERS[n])+"»",48,h-87,22,PAPER,w-360)
			btn("work",Rect2(w-284,h-96,237,53),"Впустить рабочих",true)
	else:
		screen.draw_rect(Rect2(0,0,w,h),Color("060a1066"))
		var x=center.x-250
		var y=center.y-220
		rect(Rect2(x,y,500,440),Color("e9dfcc"),4)
		text("ПЕРЕРАСЧЁТ   /   "+m.MONTHS[n].to_upper(),x+34,y+32,21,INK)
		for j in 3:
			var a=y+104+j*57
			screen.draw_line(Vector2(x+34,a-10),Vector2(x+466,a-10),Color("18242938"))
			text(["Площадь","Аренда","Цена за м²"][j],x+34,a,18,INK)
			text([prev,"45 000 ₽","%d ₽"%roundi(45000.0/old)][j],x+205,a,18,Color("69635a"))
			text([after,"45 000 ₽","%d ₽"%roundi(45000.0/now)][j],x+348,a,19,INK)
		text("Минус "+str(snappedf(old-now,.01)).replace(".",",")+" м². Скидка ноль рублей.",x+34,y+288,19,Color("92462f"))
		btn("play",Rect2(x+34,y+352,432,55),"Принять квартиру",true)
func instructions():
	screen.draw_rect(Rect2(0,0,w,h),Color("040608ac"))
	var x=center.x-396
	var y=center.y-312
	rect(Rect2(x,y,792,624),PANEL)
	text("Как прожить год",x+36,y+25,32)
	var lines=[
		"Каждый месяц стены сдвигаются. Красные вещи нужно вернуть внутрь.",
		"Кликни по вещи, веди мышью, кликни снова. Можно и просто тянуть.",
		"При переносе F меняет уровень — авто, под мебелью, пол. Смотри внизу.",
		"Мелкие вещи едут вместе с опорой. Через «Все вещи» достанешь любую.",
		"Колесо или Q / E — вращать. R — 90°. T — 180°. X — перевернуть тумбу.",
		"ПКМ — отменить перенос или вращать камеру. Z — отменить ход.",
		"Лампа — L. Переселить кота — C. Барсик вблизи — B, гладить мышью.",
		"Клик по винилу — музыка. Чтобы перенести проигрыватель, потяни его.",
		"Tab — войти. WASD — идти. F — действие. V — вид из комнаты.",
		"Пробел — прожить месяц. H — подсказка. Esc — меню. M — звук."
	]
	for j in lines.size():text(lines[j],x+36,y+92+j*42,17,PAPER,716)
	btn("restart",Rect2(x+36,y+543,312,51),"Вернуть начало месяца")
	btn("play",Rect2(x+437,y+543,315,51),"Понятно",true)
func entrance_sweep():
	var g=game
	var m=g.m
	var blocked=g.entry_swing[1]!=""
	var pivot=m.entry_hinge()
	var origin=floor_pt(pivot.x,pivot.y)
	var tip=m.entry_tip(90)
	var faint=Color("f9dcaa88" if g.sel>=0 or blocked else "f9dcaa51")
	var red=Color("ff856bc9")
	screen.draw_line(origin,floor_pt(tip.x,tip.y),faint,1.4,true)
	screen.draw_circle(origin,2.7,faint)
	for j in range(0,90,6):
		var a=m.entry_tip(j)
		var b=m.entry_tip(j+3.8)
		screen.draw_line(floor_pt(a.x,a.y),floor_pt(b.x,b.y),red if blocked and j+4>g.entry_swing[0] else faint,1.7,true)
	if blocked:
		var limit=m.entry_tip(g.entry_swing[0])
		var p=floor_pt(limit.x,limit.y)
		screen.draw_line(origin,p,red,2,true)
		screen.draw_circle(p,3.3,red)

func closet_guides():
	var m=game.m
	for side in [-1,1]:
		var limit=game.closet_swing[side][0]
		if game.sel!=13 and limit>=m.OPEN_ANGLE:continue
		var h=m.wardrobe_hinge(side)
		var origin=floor_pt(h.x,h.y)
		var p=m.wardrobe_tip(side,limit)
		var ok=Color("f9dcaaae")
		screen.draw_line(origin,floor_pt(p.x,p.y),BAD if limit<m.OPEN_ANGLE else ok,2,true)
		for a in range(0,m.OPEN_ANGLE,5):
			var first=m.wardrobe_tip(side,a)
			var last=m.wardrobe_tip(side,a+3)
			screen.draw_line(floor_pt(first.x,first.y),floor_pt(last.x,last.y),BAD if a+3>limit else ok,2,true)

func play():
	var g=game
	var m=g.m
	var i=g.sel
	var s=m.scores()
	rect(Rect2(18,18,250,124),PANEL)
	text(m.MONTHS[m.month],35,31,23)
	text("%02d / 12"%(m.month+1),177,35,16,MUTED)
	text(m.metres(m.month,m.modern),35,70,22,AMBER,100)
	text("45 000 ₽",140,76,19)
	text("До октября ещё %d мес."%(11-m.month) if m.month<11 else "Последний месяц",36,110,15,MUTED)
	if not g.postcard:
		entrance_sweep()
		closet_guides()
	if i<0 and m.modern and not g.postcard:
		label_at("ВХОД",floor_pt(m.entrance().x,1.92)+Vector2(0,24))
	if i<0:
		btn("home",Rect2(w-183,18,165,42),"Меню    Esc")
		btn("cat",Rect2(w-213,69,195,43),"Барсик вблизи   B")
		btn("help",Rect2(w-213,121,195,43),"Как играть   F1")
		btn("list",Rect2(18,154,250,41),"Скрыть список" if g.inventory else "Все вещи    ·    16")
		if g.inventory:
			rect(Rect2(18,201,250,470),PANEL)
			for j in m.NAMES.size():
				var r=Rect2(23,206+j*28.7,240,28)
				buttons.append([j,r])
				if r.has_point(pointer):rect(r,INK)
				text(m.NAMES[j]+("    ↓ "+m.NAMES[m.base[j]] if m.below(j) else ""),35,r.position.y+2,16,BAD if g.conflicts.has(j) else PAPER,217)
		else:
			btn("lamp",Rect2(18,205,250,39),"Лампа    ·    "+("вкл" if m.lamp else "выкл")+"    L")
			btn("pet",Rect2(18,251,250,39),"Кот    ·    "+["кровать","окно","ноутбук","лежанка"][m.cat]+"    C")
			btn("chair",Rect2(18,297,250,39),"Выдвинуть стул" if m.tucked else "Задвинуть стул")
		if g.hot>=0 and not g.orbiting and not g.inventory and pointer.y<h-150 and pointer.x>269 and pointer.x<w-211:
			label_at(m.NAMES[g.hot]+("  ·  слушать" if g.hot==15 else ("  ·  F открыть" if g.hot==13 else "  ·  взять")),pointer+Vector2(0,-35))
		if g.hints:
			rect(Rect2(w-323,182,305,212),Color("122a3bf5"))
			text("ПОДСКАЗКА",w-301,199,15,SKY)
			var lines=["Собирай вещи в стопки.","На холодильник влезает тумба,","а на неё — обе коробки."]
			if g.issue.begins_with("Дверца"):lines=["Поверни холодильник.","На полу видна дуга дверцы.","Оставь перед ней 50°."]
			for j in 3:text(lines[j],w-301,232+j*26,16)
			btn("sample",Rect2(w-304,329,267,46),"Применить пример")
	elif i==4:
		flip_area=Rect2(w-258,22,234,50)
		btn("flip",flip_area,"↻   Перевернуть   X",true)
	rect(Rect2(16,h-121,w-32,105),PANEL)
	for j in 3:
		var y=h-107+j*26
		text(m.VARIABLES[j],32,y,15)
		text(str(s[j]),121,y,15,STATS[j] if s[j]>=30 else BAD)
		rect(Rect2(155,y+9,110,6),Color("394249"),3)
		rect(Rect2(155,y+9,1.1*s[j],6),STATS[j],3)
		screen.draw_line(Vector2(188,y+5),Vector2(188,y+19),PAPER)
	if i>=0:
		var support=m.base[i]
		var line=m.NAMES[i]+"    /    "+(m.NAMES[support] if support>=0 else ("Стена" if support==-2 else "Пол"))
		if support>=0 and not m.below(i):line=m.NAMES[i]+"    /    Опора — "+m.NAMES[support].to_lower()+"    ·    %d см"%roundi(m.level[i]*100)
		if m.below(i):
			line=m.NAMES[i]+"    /    "+{0:"Под кроватью",1:"Под столом",4:"Под тумбочкой"}.get(support,"Снизу")
			var points=PackedVector2Array()
			for sign_pair in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1),Vector2(-1,-1)]:
				var p=m.to_room(m.plan[i],sign_pair*m.footprint_size(i)/2)
				points.append(g.cam.unproject_position(Vector3(p.x,m.level[i]+.01,p.y)))
			screen.draw_colored_polygon(points,Color("79f6cf55"))
			screen.draw_polyline(points,MINT,2,true)
		elif g.layer_mode==1:line=m.NAMES[i]+"    /    Снизу не помещается"
		if g.conflicts.has(i):line+="    ·    Мешает "+g.conflicts[i].to_lower()
		text(line,295,h-108,21,BAD if g.conflicts.has(i) else MINT,w-335)
		text("ЛКМ  поставить      Колесо  вращать      R  на 90°      ПКМ  отменить",295,h-75,17,PAPER)
		if m.modern and i>=4 and i not in [12,13]:
			text("F   ·   "+["Авто   →   положить снизу","Снизу   →   поставить на пол","Пол   →   вернуть авто"][g.layer_mode]+"      Под кровать, стол или тумбу",295,h-49,16,SKY)
		else:text(tips[i] if g.hints else "Можно временно оставить в красной зоне.",295,h-49,15,MUTED)
	else:
		text(("Освободи дверцу холодильника" if g.issue.begins_with("Дверца") else "Умести вещи и сохрани проходы") if g.issue!="" else "Можно жить",295,h-109,21,PAPER,w-604)
		text(g.issue if g.issue!="" else "Проходы свободны, дверцы открываются. Шкалы от 30.",295,h-77,17,AMBER if g.issue!="" else MINT,w-604)
		text("Клик  взять / поставить     ПКМ  обзор     Tab  войти     Z  назад",295,h-49,15,MUTED,w-604)
		btn("done",Rect2(w-281,h-110,250,45),"Прожить месяц   ·   пробел",g.issue=="")
		btn("hints",Rect2(w-281,h-58,250,34),"Скрыть подсказку" if g.hints else "Подсказка    H")
func finale():
	var g=game
	rect(Rect2(22,22,440,h-44),PANEL)
	text("Договор истёк",49,58,35)
	text("Ноябрь    /    "+g.m.metres(0,g.m.modern),49,145,19,MUTED)
	if not g.test_mode and not g.photo and FileAccess.file_exists(g.arrival_file()):
		var img=Image.new()
		if img.load(g.arrival_file())==OK:g.photo=ImageTexture.create_from_image(img)
	if g.photo:screen.draw_texture_rect(g.photo,Rect2(49,184,385,240),false)
	text("Октябрь    /    9 м²",49,460,24,AMBER)
	text("За год вы заплатили 540 000 ₽.",49,515,20)
	text("Барсик остался с вами.",49,553,20)
	text("Залог обещали вернуть в пятницу.",49,587,19,MUTED)
	btn("home",Rect2(49,h-118,385,57),"В меню",true)
