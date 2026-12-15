extends RefCounted

# X,Z coordinates in metres. The positive local Z axis is the front.
const ITEMS = ["Кровать", "Стол и стул", "Мини-кухня", "Холодильник"]
const DIM = [Vector2(0.99,2.01),Vector2(1.16,0.91),Vector2(1.38,0.63),Vector2(0.64,0.69)]
const HEIGHT = [0.61,0.85,2.23,1.71]
const START = [Vector3(-1.43,0.70,0),Vector3(-1.25,-1.30,0),Vector3(1.61,-1.03,-PI/2),Vector3(1.54,0.35,PI)]
const ENTRANCE = Vector2(-0.15,1.73)
# Effective width when squeezing past furniture. Walking and the checklist
# must use the same clearance, including when a gap is an exact fit.
const PASSAGE_CM = 32
const BODY = PASSAGE_CM/200.0
const SKIN = 0.00001
const PATH_STEP = 0.05
const MONTHS=["Ноябрь","Декабрь","Январь","Февраль","Март","Апрель","Май","Июнь","Июль","Август","Сентябрь","Октябрь"]
const AREA=[16,12,12,11,11,11,10,10,10,9,9,9]
const LEGACY=[Vector3(-1.43,0.70,0),Vector3(-1.41,-1.05,PI/2),Vector3(0.64,-1.03,-PI/2),Vector3(0.58,0.43,0)]
const NOTES=[
	"«Всё как на фотографиях. Просто снимал на широкий угол».",
	"«Справа будет ещё одна студия. Сосед тоже тихий».",
	"«Из окна дует? Зато за вентиляцию не берём».",
	"«Промерили по новой. Метр оказался соседский».",
	"«Снизу капает. Подвиньте мойку поближе ко входу».",
	"«Коробки до пятницы. Год не уточнял».",
	"«У соседа родился ребёнок. Добавил им метр за ваш счёт».",
	"«Интернет теперь от соседа с лестничной клетки».",
	"«Шторы в стирке. За белые ночи доплаты нет».",
	"«БТИ округлило площадь. В нашу пользу, конечно».",
	"«Удлинитель забрал. Розетка осталась у окна».",
	"«Вещи в коробках? Отлично. У меня завтра показ»."
]
const CARTON=Vector2(0.52,0.56)
var plan=START.duplicate()
var month=0
var cat=0
var lamp=true

func right()->float:
	return AREA[month]*0.25-2.0

func boxes()->bool:
	return month in [5,11]

func parcel()->Vector3:
	return Vector3(-1.51,1.66,0) if month==11 else Vector3(right()-0.30,1.56,0)

const THEMES=["Не открыть холодильник","Новая перегородка","Из окна дует","Снова теснее","Протечка на кухне","Хозяйские коробки","Ещё один метр","Wi-Fi у двери","Белые ночи","Последние 9 м²","Одна розетка","Показ квартиры"]
const VARIABLES=["Рассудок","Кайф","Сон"]
const ACTIONS=["кровать","стол","кухню","холодильник"]
const ZONES={
	2:[0,0.92,1,"Подушка у входа"],
	4:[2,0.18,1,"Кухня ближе ко входу"],
	5:[2,-0.75,-1,"Кухня у окна"],
	7:[1,0.83,1,"Стол ближе ко входу"],
	8:[0,-0.26,1,"Подушка вдали от окна"],
	10:[1,-0.97,-1,"Стол у окна"]
}
var cached_pose=[]
var cached_month=-1
var cached_paths=[]

func focus_point(i:int)->Vector2:
	return to_room(plan[i],Vector2(0,-0.65) if i==0 else Vector2.ZERO)

func remaining(p:Vector2)->float:
	var z=ZONES[month]
	return (z[1]-p.y)*z[2]

func turn_helps()->bool:
	return month in [2,8] and remaining(to_room(plan[0],Vector2(0,0.65)))<=0

func rule(id:String,title:String,ok:bool,problem:String="",action:String="",target:int=-1,key:int=0):
	return {"id":id,"title":title,"ok":ok,"problem":problem,"action":action,"target":target,"key":key}

func special_rules()->Array:
	var rows=[]
	if ZONES.has(month):
		var z=ZONES[month]
		var i=z[0]
		var delta=remaining(focus_point(i))
		var direction="ко входу" if z[2]>0 else "к окну"
		var action="Сдвинь %s на %d см %s." % [ACTIONS[i],maxi(1,ceili(100*delta)),direction]
		if i==0 and turn_helps():action="Разверни кровать на 180°, чтобы подушка попала в полосу."
		var point=["Подушка","Центр стола","Центр кухни"][i]
		rows.append(rule("zone",z[3],delta<=0.0,point+" вне зелёной полосы",action,i))
	if month==2:
		var where=["на кровати","на подоконнике","на ноутбуке"][cat]
		rows.append(rule("cat","Барсик на кровати",cat==0,"Барсик "+where,"Нажми C дважды, чтобы переселить кота на кровать." if cat==1 else "Ещё одно нажатие C, и Барсик на кровати.",4,KEY_C))
	if month in [8,10]:
		var on=month==10
		rows.append(rule("lamp","Лампа включена" if on else "Лампа выключена",lamp==on,"Включи лампу на столе" if on else "Выключи лампу на столе","Нажми L или воспользуйся кнопкой ниже.",1,KEY_L))
	return rows

func goal()->String:
	for row in special_rules():
		if not row.ok:return row.action
	return ""

func spill(i:int)->float:
	return plan[i].x+extent(DIM[i],plan[i].z).x*0.5-(right()-0.005)

# Live contacts are symmetric, including chains of three or four objects.
func conflicts()->Dictionary:
	var result={}
	for i in plan.size():
		for j in range(i+1,plan.size()):
			if not intersect(plan[i],DIM[i],plan[j],DIM[j]):continue
			if not result.has(i):result[i]=[]
			if not result.has(j):result[j]=[]
			result[i].append(j)
			result[j].append(i)
	return result

func placement_rule(contacts:Dictionary)->Dictionary:
	var title="Мебель в границах комнаты"
	if boxes():title="Место для коробок"
	var count=0
	var first_issue={}
	for i in [3,2,1,0]:
		var why=fixed_hit(i,plan[i])
		if why=="":continue
		count+=1
		if not first_issue.is_empty():continue
		var issue=ITEMS[i]+" мешает поставить стену"
		var action="Сдвинь %s на %d см от перегородки вглубь комнаты." % [ACTIONS[i],ceili(100*spill(i))]
		if spill(i)<=0:
			issue=ITEMS[i]+" · мешает "+why.to_lower()
			action="Передвинь %s на свободное место." % ACTIONS[i]
			if why=="Коробки":action="Отодвинь %s от коробок. Сами коробки остаются на месте." % ACTIONS[i]
			if why=="Входная дверь":action="Сдвинь %s с порога. Вход должен остаться свободным." % ACTIONS[i]
		first_issue=rule("fit",title,false,issue,action,i)
	if count>0:
		first_issue.title=title+"  ·  %d/4" % (4-count)
		return first_issue
	if not contacts.is_empty():
		return rule("overlap","Раздвинуть мебель",false,"Мебель пересекается","Наведи курсор на красные вещи. Выбери одну по названию и перенеси на свободное место.",contacts.keys()[0])
	return rule("fit",title,true)

func use_rule(defer_paths:bool)->Dictionary:
	var title="Дверца, стул и проходы"
	var hinge=hinge_test()
	if hinge[0]<76:
		return rule("hinge",title,false,"Дверца открывается на %d° из 76°" % hinge[0],"Мешает "+hinge[1].to_lower()+". Поверни холодильник дверцей к свободному месту.",3)
	var back=chair_test()
	if back!="":
		return rule("chair",title,false,"Стул упирается в препятствие","Мешает "+back.to_lower()+". Освободи отмеченное место за стулом.",1)
	if defer_paths:
		return rule("wait",title,false,"Проверим проходы после установки")
	if cached_month!=month or cached_pose!=plan:
		cached_pose=plan.duplicate()
		cached_month=month
		cached_paths=access()
	for i in 4:
		if not cached_paths[i]:
			var side=["сбоку от кровати","у стула","перед мойкой","у ручки холодильника"][i]
			var message="К "+["кровати","столу","кухне","холодильнику"][i]+" нужен проход от %d см" % PASSAGE_CM
			return rule("path",title,false,message,"Оставь проход от входа до места "+side+". В самом узком месте нужно хотя бы %d см." % PASSAGE_CM,i)
	return rule("use",title,true)

func comfort_rule()->Dictionary:
	var title="Все шкалы от %d" % minimum(0)
	if month==8:title="Сон от 50, остальные от 30"
	var values=scores()
	for i in 3:
		if values[i]>=minimum(i):continue
		var why="%s   %d из %d" % [VARIABLES[i],values[i],minimum(i)]
		if (i==0 and cat==2) or (i==2 and cat==0 and month!=2):
			return rule("comfort",title,false,why,"Пересели Барсика на подоконник. Нажимай C, чтобы сменить место.",4,KEY_C)
		if i==1 and not lamp and month!=8:
			return rule("comfort",title,false,why,"Включи настольную лампу, чтобы стало уютнее.",1,KEY_L)
		var hint=["Отодвинь стол от подушки.","Перенеси стол ближе к окну.","Отодвинь холодильник от подушки."][i]
		return rule("comfort",title,false,why,hint,3 if i==2 else 1)
	return rule("comfort",title,true)

# The HUD and the month transition use the same rules. No path search on cursor motion.
func checklist(held:bool=false,contacts:Dictionary=conflicts())->Array:
	var place=placement_rule(contacts)
	var rows=special_rules()
	if not place.ok or rows.is_empty() or boxes():rows.push_front(place)
	if place.ok:
		rows.append(use_rule(held))
		rows.append(comfort_rule())
	else:
		rows.append(rule("wait","Дверца, стул и проходы",false))
		rows.append(rule("wait","Шкалы состояния",false))
	return rows

# Suggested swap for the tight June layout. Only hints use these coordinates.
const DESK_SPOT=Vector3(-1.41,1.16,PI/2)
const BED_SPOT=Vector3(-1.44,-0.5,0)

func swap_hint(row:Dictionary)->Dictionary:
	if month!=7 or row.id not in ["zone","overlap"]:return row
	var tip=row.duplicate()
	var desk_hit=fits(1,DESK_SPOT)
	var together=intersect(plan[0],DIM[0],plan[1],DIM[1])
	if row.id=="overlap" and not together:return row
	if together and fits(0,BED_SPOT)=="":
		tip.merge({"step":"bed","target":0,"problem":"Освободи место для стола","action":"Выбери кровать и перенеси её в пунктирный контур у окна."},true)
	elif plan[1].y<0.83 and desk_hit in ["",ITEMS[0]]:
		var action="Перенеси стол в контур у входа и поверни стулом в комнату."
		if desk_hit!="":action="Временно поставь стол на место кровати у входа. Потом переставь кровать к окну."
		tip.merge({"step":"desk","target":1,"problem":"Перенеси стол к двери","action":action},true)
	return tip

func next_rule(rows:Array)->Dictionary:
	for row in rows:
		if not row.ok:return row
	return rule("ready","Всё готово",true,"Можно прожить месяц","Нажми пробел. Все бытовые дела выполнятся автоматически.",-1,KEY_SPACE)

# Only the rule for passing the month belongs here. Strategies live in swap_hint.
func assignment()->Array:
	if ZONES.has(month):
		var z=ZONES[month]
		var side="от стены с дверью" if z[2]>0 else "от стены с окном"
		var point=["Подушка","Центр стола","Центр кухни"][z[0]]
		var limit=roundi((2.0-z[1]*z[2])*100)
		var dist=(2.0-focus_point(z[0]).y*z[2])*100
		var real="Сейчас %d см." % ceili(dist-0.0001)
		var text="%s не дальше %d см %s. %s" % [point,limit,side,real]
		if month==8:text="От подушки до окна — от 174 см. Свет выключен, сон от 50."
		var title=z[3]
		if month==2:title+=" и Барсик на кровати"
		if month==10:title+=" и включённая лампа"
		if month==5:title+=" и место для коробок"
		return [title,text]
	if month==0:return ["Открыть холодильник","Дверца должна открываться хотя бы на 76°. Сейчас %d°." % hinge_test()[0]]
	if month==11:return ["Освободить место для коробок","Вся мебель в комнате, все три шкалы от 50."]
	return ["Уместить мебель на %d м²" % AREA[month],"Вся мебель должна поместиться в комнате без пересечений."]

func minimum(i:int)->int:
	return 50 if month==11 or (month==8 and i==2) else 30

func to_room(p:Vector3,offset:Vector2)->Vector2:
	return Vector2(p.x,p.y)+offset.rotated(-p.z)

func to_local(p:Vector3,point:Vector2)->Vector2:
	return (point-Vector2(p.x,p.y)).rotated(p.z)

func extent(v:Vector2,a:float)->Vector2:
	var s=absf(sin(a))
	var c=absf(cos(a))
	return Vector2(v.x*c+v.y*s,v.y*c+v.x*s)

# 2D oriented rectangles, separating axis test in each local basis.
func intersect(p:Vector3,d:Vector2,q:Vector3,e:Vector2)->bool:
	for a in [p.z,q.z]:
		var delta=Vector2(p.x-q.x,p.y-q.y).rotated(a).abs()
		var radii=(extent(d,p.z-a)+extent(e,q.z-a))*0.5
		if delta.x>=radii.x or delta.y>=radii.y:
			return false
	return true

# Fixed obstacles always block dropping. Furniture only blocks the final check.
func fixed_hit(i:int,p:Vector3)->String:
	return fixed_overlap(p,DIM[i],right())

func entrance():return ENTRANCE
func west():return -2.0
func fixed_overlap(p:Vector3,d:Vector2,bound:float,door:bool=true)->String:
	var half=extent(d,p.z)*0.5
	if p.x-half.x < west()+.005 or p.x+half.x>bound-0.005 or absf(p.y)+half.y>1.995:
		return "Стена"
	if door and intersect(p,d,Vector3(entrance().x,1.78,0),Vector2(0.81,0.45)):
		return "Входная дверь"
	if intersect(p,d,Vector3(-0.35,-1.9,0),Vector2(1.45,0.2)):
		return "Батарея"
	if boxes() and intersect(p,d,parcel(),CARTON):return "Коробки"
	return ""

func overlap(p:Vector3,d:Vector2,skip:int,bound:float=2.0,door:bool=true)->String:
	var fixed=fixed_overlap(p,d,bound,door)
	if fixed!="":return fixed
	for i in 4:
		if i!=skip and intersect(p,d,plan[i],DIM[i]):
			return ITEMS[i]
	return ""

func fits(i:int,p:Vector3)->String:
	return overlap(p,DIM[i],i,right())

func clearance(pt:Vector2,p:Vector3,d:Vector2)->float:
	var offset=to_local(p,pt).abs()-d*0.5
	return Vector2(maxf(offset.x,0),maxf(offset.y,0)).length()

func can_walk(pt:Vector2,rad:float=BODY)->bool:
	rad-=SKIN
	if pt.x<west()+rad or pt.x>right()-rad or absf(pt.y)>2-rad:
		return false
	if pt.y < -1.8+rad and pt.x> -1.08-rad and pt.x<0.38+rad:
		return false
	if boxes() and clearance(pt,parcel(),CARTON)<rad:return false
	for i in 4:
		if clearance(pt,plan[i],DIM[i])<rad:
			return false
	return true

# Slide along a rotated edge instead of losing a whole frame of movement.
# The same centre limits are used by walk_axis and can_walk.
func slide_out(pt:Vector2,pose:Vector3,size:Vector2)->Vector2:
	var v=to_local(pose,pt)
	var half=size*0.5
	var normal=v-v.clamp(-half,half)
	var distance=normal.length()
	if distance>=BODY or distance<=SKIN:return pt
	return pt+normal.rotated(-pose.z)*((BODY-distance)/distance)

func footprint_size(i):return DIM[i]
func at_floor(_i):return true

func walk_from(origin:Vector2,delta:Vector2)->Vector2:
	var steps=maxi(1,ceili(delta.length()/0.01))
	var step=delta/steps
	var pt=origin
	for j in steps:
		var goal=pt+step
		goal=goal.clamp(Vector2(west()+BODY,-2+BODY),Vector2(right()-BODY,2-BODY))
		for i in plan.size():
			if at_floor(i):goal=slide_out(goal,plan[i],footprint_size(i))
		if boxes():goal=slide_out(goal,parcel(),CARTON)
		if can_walk(goal):pt=goal
		elif can_walk(Vector2(goal.x,pt.y)):pt.x=goal.x
		elif can_walk(Vector2(pt.x,goal.y)):pt.y=goal.y
	return pt

func hinge_test()->Array:
	var p=plan[3]
	for degree in range(2,93,2):
		var angle=deg_to_rad(degree)
		var center=to_room(p,Vector2(0.303,0.306)+Vector2(-0.302,0).rotated(-angle))
		var hit=overlap(Vector3(center.x,center.y,p.z+angle),Vector2(0.604,0.062),3,right(),false)
		if hit!="":
			return [degree-2,hit]
	return [92,""]

func chair_test()->String:
	var p=plan[1]
	var t=to_room(p,Vector2(0,0.59))
	return overlap(Vector3(t.x,t.y,p.z),Vector2(0.48,0.38),1,right(),false)

# A spot must be on the usable side of the object.
func in_reach(pt:Vector2,i:int)->bool:
	var v=to_local(plan[i],pt)
	match i:
		0: return absf(v.x)>=0.49 and absf(v.x)<=1.24 and absf(v.y)<0.95
		1: return absf(v.x)<0.74 and v.y>=0.45 and v.y<1.17
		2: return absf(v.x)<0.62 and v.y>0.31 and v.y<1.08
		3: return v.x> -0.65 and v.x<0.23 and v.y>0.345 and v.y<1.2
	return false

# Include the actual limits for the centre of the avatar. Otherwise even a
# straight, wide-enough aisle can fall entirely between two sampling lines.
func walk_axis(axis:int)->PackedFloat32Array:
	var start=entrance()[axis]
	var low=(west() if axis==0 else -2.0)+BODY
	var high=(right() if axis==0 else 2.0)-BODY
	var values=PackedFloat32Array([low,high,start])
	for direction in [-1,1]:
		var v=start+PATH_STEP*direction
		while v>low and v<high:
			values.append(v)
			v+=PATH_STEP*direction
	for i in plan.size()+int(boxes()):
		var p=plan[i] if i<plan.size() else parcel()
		var size=footprint_size(i) if i<plan.size() else CARTON
		var edge=extent(size,p.z)[axis]*0.5+BODY
		for v in [p[axis]-edge,p[axis]+edge]:
			if v>low and v<high:values.append(v)
	for v in ([-1.08-BODY,0.38+BODY] if axis==0 else [-1.8+BODY]):
		if v>low and v<high:values.append(v)
	values.sort()
	return values

func access()->Array:
	var xs=walk_axis(0)
	var zs=walk_axis(1)
	var start=Vector2i(xs.find(entrance().x),zs.find(entrance().y))
	var seen={start:true}
	var todo=[start]
	var reached=[false,false,false,false]
	var index=0
	while index<todo.size():
		var cell:Vector2i=todo[index]
		index+=1
		var point=Vector2(xs[cell.x],zs[cell.y])
		if not can_walk(point):continue
		for i in 4:
			if not reached[i] and in_reach(point,i):reached[i]=true
		if not reached.has(false):break
		for step in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var n=cell+step
			if n.x<0 or n.y<0 or n.x>=xs.size() or n.y>=zs.size() or seen.has(n):continue
			seen[n]=true
			todo.append(n)
	return reached

func reason(i:int)->String:
	if i==3:
		var h=hinge_test()
		if h[0]<76:return "Дверца открывается на %d°. Мешает: %s." % [h[0],h[1].to_lower()]
	if i==1:
		var h=chair_test()
		if h!="":return "Стул не выдвигается. Мешает: "+h.to_lower()+"."
	return ""

func scores()->Array:
	var pillow=to_room(plan[0],Vector2(0,-0.65))
	var food=clearance(pillow,plan[3],DIM[3])
	var job=clearance(pillow,plan[1],DIM[1])
	var desk=to_room(plan[1],Vector2.ZERO)
	var noise=clampf(1.0-food/2.0,0,1)
	var daylight=clampf(1-desk.distance_to(Vector2(-0.36,-2.0))/2.4,0,1)
	var lamp_dist=to_room(plan[1],Vector2(-0.326,-0.146)).distance_to(pillow)
	var loss=2.0-right()
	var sanity=84-32*clampf(1-job/1.1,0,1)-loss*8-34*int(cat==2)
	var happiness=28+29*daylight+[20,8,12,14][cat]+15*int(lamp)-loss*5+6*int(month==8)
	var sleep=93-45*noise-loss*10-22*int(cat==0)-int(lamp)*18*clampf(1-lamp_dist/1.8,0,1)
	return [roundi(sanity),roundi(happiness),roundi(sleep)]

# Only the explicit hint uses presets. The solver accepts any arrangement.
func example():
	var r=right()
	plan=LEGACY.duplicate()
	if month==0:
		plan=START.duplicate()
		plan[3]=Vector3(1.49,0.78,-PI/2)
	elif month>=2:
		plan[0].z=PI
		plan[2].x=r-0.35
		plan[3]=Vector3(r-0.37,0.22,0)
	if month==4:
		plan[3]=Vector3(r-0.41,-1.22,-PI/2)
		plan[2]=Vector3(r-0.36,0.5,-PI/2)
	if month in [7,8,9]:
		plan[1]=DESK_SPOT
		plan[0]=BED_SPOT
		if month>=8:plan[0].z=PI
	if month==11:
		plan[0]=Vector3(-1.44,0.33,PI)
		plan[1]=Vector3(-1.535,-1.30,PI/2)
	cat=0 if month==2 else 1
	lamp=month!=8

func snapshot()->Array:
	return [plan.duplicate(),cat,lamp]

func restore(data:Array):
	plan=data[0].duplicate()
	cat=data[1]
	lamp=data[2]
