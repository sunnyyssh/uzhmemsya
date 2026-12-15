extends "res://layout.gd"
const SPACE=[28,26,24,22,20,18,16,14,13,12,10,9]
const SPLIT=[2.0,1.8,1.6,1.4,1.15,0.9]
const NAMES=["Кровать","Стол со стулом","Кухня","Холодильник","Тумбочка","Коробка с посудой","Коробка с фото","Микроволновка","Чайник","Книги","Фикус","Телевизор","Кресло","Шкаф","Лежанка","Проигрыватель"]
const SIZES=[Vector3(.99,.61,2.01),Vector3(1.16,1.24,.91),Vector3(1.38,2.23,.63),Vector3(.64,1.71,.69),Vector3(.49,.46,.47),Vector3(.44,.25,.42),Vector3(.39,.21,.38),Vector3(.49,.32,.42),Vector3(.2,.23,.2),Vector3(.26,.055,.17),Vector3(.18,.31,.18),Vector3(.53,.36,.15),Vector3(.61,.76,.61),Vector3(.71,1.85,.49),Vector3(.45,.09,.36),Vector3(.63,.29,.33)]
const LETTERS=["Ключи под ковриком. Дверца холодильника заедает, разберётесь.","Мы отгородим немного места под кладовку.","Сыну нужен угол под маркетплейс.","За стенкой теперь тоже живут. Постарайтесь потише.","Кухню перемерили. Оказалось, она у вас слишком большая.","Немного подвинем обе стены. Даже не заметите.","Кухню сдали отдельно. Гарнитур можете забрать.","Решили выделить место под общий коридор.","Соседу тесно. Вы же один, а он с женой.","Метр уйдёт под вентиляцию. Дышать станет легче.","Ещё две площади по метру выкупил сосед.","Последний метр забираем под показ квартиры."]
var base=[]
var roll=[]
var level=[]
var tucked=true
# Four continuous one-metre bands, ordered from the window to the front door.
# Each row stores the west and east boundary of each band in centimetres.
const LIMITS=[
	[-250,-250,-250,-250,175,175,175,175],
	[-200,-200,-250,-250,175,175,125,125],
	[-200,-200,-200,-250,100,175,125,100],
	[-200,-200,-200,-250,100,100,125,100],
	[-200,-200,-200,-200,100,100,100,100],
	[-200,-200,-200,-200,100,100,50,100],
	[-200,-200,-200,-200,100,50,50,100],
	[-200,-200,-200,-200,100,50,50,50],
	[-200,-200,-200,-200,50,50,50,50],
	[-200,-200,-200,-200,50,50,50,25],
	[-200,-200,-200,-200,50,25,25,25],
	[-200,-200,-200,-200,25,25,25,25]]
const MAIL=["Ключи под ковриком.","Забрали у окна метр под шахту, а у входа — под коляски.","Кухню присоединили к комнате. Кусок у окна — к соседям.","Проём справа заложили. Вход теперь слева, напротив шкафа.","На площадке поставили счётчики. Им тоже нужна жилплощадь.","Соседу нужна ниша для холодильника. С вашей стороны.","Лестницу развернули. Вернули вам старую дверь.","У двери теперь общий шкаф. Ключ только у меня.","Вход снова слева. Справа у окна будет стояк.","Добавили тамбур. Обувь всё равно храните дома.","Проход слева стал платным. Входим через старую дверь.","Последнюю нишу забираем. Зато теперь все углы прямые."]
var modern=false
func edge(n,k):
	if modern:return LIMITS[n][k]*.01
	return -2.0 if k<4 else SPACE[n]*.25-2
func area(n,new_plan):
	if not new_plan:return float(SPACE[n])
	var total=0
	for k in 4:total+=LIMITS[n][k+4]-LIMITS[n][k]
	return total*.01
func metres(n,new_plan):
	return str(snappedf(area(n,new_plan),.01)).trim_suffix(".0").replace(".",",")+" м²"
func door_x(n):return -1.60 if modern and n in [3,4,5,8,9] else -.15
func entrance():return Vector2(door_x(month),1.73)
func west():return edge(month,3)
func right_at(n):
	if not modern:return edge(n,4)
	return maxi(maxi(LIMITS[n][4],LIMITS[n][5]),maxi(LIMITS[n][6],LIMITS[n][7]))*.01
func right()->float:return right_at(month)
func split_x(n):
	if modern:return .33 if n<2 else right_at(n)
	return SPLIT[n] if n<SPLIT.size() else right_at(n)
func cut_hit(p,d):
	if not modern:return false
	var half=extent(d,p.z)*.5
	for k in 4:
		if p.y+half.y<=k-2 or p.y-half.y>=k-1:continue
		for side in [0,1]:
			var x=edge(month,k+4*side)
			if (p.x+half.x>x if side else p.x-half.x<x) and intersect(p,d,Vector3(x+(2 if side else -2),k-1.5,0),Vector2(4,1)):return true
	return false
func boxes()->bool:return false
func size3(i):
	var d=SIZES[i]
	if i==4 and roll[i]%2:return Vector3(d.y,d.x,d.z)
	return d
const STEP_HEIGHT=0.4
func low_floor(i):
	if base[i]!=-1 or top(i)>=STEP_HEIGHT:return false
	# Old saves may already have a stack on a low box.
	for j in plan.size():
		if base[j]>=0 and top(j)>=STEP_HEIGHT and follows(j,i):return false
	return true

func at_floor(i):
	return level[i]<1.3 and top(i)>=STEP_HEIGHT or (base[i]==-1 and not low_floor(i))

# Physical contact at the bottom, independent of the silhouette above it.
func bearing(i):
	match i:
		11:return Vector2(.26,.145) # TV pedestal
		10:return Vector2(.11,.11)
		8:return Vector2(.184,.184)
		7:return Vector2(.43,.34)
		5,6,9:return footprint_size(i)*.85
	return footprint_size(i)

func supports_load(i):
	return not below(i) and (not low_floor(i) or i in [5,6])

# Returns the possible centre positions. The same test drives drag and validation.
func support_ranges(i,host,angle):
	var spans=[]
	if not supports_load(host):return spans
	var relative=angle-plan[host].z
	var full=extent(footprint_size(i),relative)
	var foot=extent(bearing(i),relative)
	for zone in platforms(host):
		# Recesses have vertical obstructions along their edges.
		var needed=full if host in [0,1,2,12] or (full.x<=zone.size.x and full.y<=zone.size.y) else foot
		var room=zone.size-needed
		if room.x<-.0001 or room.y<-.0001:continue
		spans.append([zone,Rect2(zone.position+needed*.5,room.max(Vector2.ZERO))])
	return spans

func stable(i):
	var host=base[i]
	var p=to_local(plan[host],Vector2(plan[i].x,plan[i].y))
	for pair in support_ranges(i,host,plan[i].z):
		if pair[1].grow(.001).has_point(p):return true
	return false

func covered_low_item(held):
	for i in plan.size():
		if follows(i,held) or not low_floor(i):continue
		if base[held]==i and stable(held):continue
		if follows(held,i):return NAMES[i]
		if level[held]<top(i) and intersect(plan[held],footprint_size(held),plan[i],footprint_size(i)):
			return NAMES[i]
	return ""

func footprint_size(i):
	var d=size3(i)
	return Vector2(d.x,d.z)
func top(i):return level[i]+size3(i).y
func put(i,x,z,a=0,parent=-1):
	plan[i]=Vector3(x,z,a)
	base[i]=parent
	level[i]=surface(parent) if parent>=0 else (1.38 if parent==-2 else 0.0)
func surface(i):
	match i:
		0:return .57
		1:return .779
		2:return .907
		12:return .39
	return top(i)
func _init():
	plan=[]
	for i in NAMES.size():
		plan.append(Vector3.ZERO)
		base.append(-1)
		level.append(0.0)
		roll.append(0)
	start_year()
func start_year():
	month=0
	cat=1
	lamp=true
	tucked=true
	roll.fill(0)
	put(0,-1.43,.68)
	put(1,-1.23,-1.31)
	put(2,4.65,-1.04,-PI/2)
	put(3,4.61,.39,PI)
	put(4,-.54,.02)
	put(5,2.48,-1.4)
	put(6,2.5,-.87)
	put(7,4.65,-1.45,-PI/2,2)
	put(8,4.65,-1.07,-PI/2,2)
	put(9,-.54,.02,0,4)
	put(10,-.87,-1.61,0,1)
	put(11,1.87,-.55,-PI/2,-2)
	put(12,.65,-1.28,-.48)
	put(13,1.38,1.7,PI)
	put(14,.8,.2)
	put(15,1.38,1.7,PI,13)
	if modern:
		put(0,-1.96,.68)
		put(1,-1.82,-1.29)
		put(10,-1.46,-1.59,0,1)
		put(2,1.4,-1.04,-PI/2)
		put(3,1.36,.39,PI)
		put(7,1.4,-1.45,-PI/2,2)
		put(8,1.4,-1.07,-PI/2,2)
		put(4,-1.16,.11)
		put(9,-1.16,.11,0,4)
		put(5,-.33,1.32)
		put(6,-.87,-.61)
		put(11,.20,-.55,-PI/2,-2)
		put(12,-.45,-1.46)
		put(13,-1.05,1.71,PI)
		put(14,.72,1.51)
		put(15,-1.05,1.71,PI,13)
func example():
	roll.fill(0)
	tucked=true
	cat=1
	lamp=true
	put(0,-1.44,.25,PI)
	put(1,-1.535,-1.36,PI/2)
	var r=right() if not modern else (edge(month,6) if month<2 else .25)
	put(2,r-.35,-1.03,-PI/2)
	put(3,r-.37,.22)
	put(4,r-.37,.22,0,3)
	put(5,r-.37,.22,0,4)
	put(6,r-.37,.22,0,5)
	put(7,r-.35,-1.44,-PI/2,2)
	put(8,r-.35,-1.06,-PI/2,2)
	put(9,r-.37,.22,0,6)
	put(10,-1.835,-1.72,PI/2,1)
	put(11,-1.91,.54,PI/2,-2)
	put(12,-1.65,1.66,PI)
	put(13,-.83,1.616,PI/2)
	put(14,-1.65,1.615,PI,12)
	put(15,-.83,1.616,PI/2,13)
	if modern:
		put(11,edge(month,2)+.09,.54,PI/2,-2)
	if modern and door_x(month)<-1:
		put(0,-.255,.25,PI)
		put(2,-1.65,.03,PI/2)
		put(7,-1.65,.44,PI/2,2)
		put(8,-1.65,.06,PI/2,2)
		move_stack(3,Vector2(-.12,-1.33),-PI/2,-1)
		put(11,edge(month,6)-.09,.54,-PI/2,-2)
		put(12,-.14,1.66,PI)
		put(14,-.14,1.615,PI,12)
		put(13,-.92,1.616,-PI/2)
		put(15,-.92,1.616,-PI/2,13)
func snapshot()->Array:return [plan.duplicate(),cat,lamp,base.duplicate(),level.duplicate(),roll.duplicate(),tucked]
func restore(data:Array):
	plan=data[0].duplicate()
	cat=data[1]
	lamp=data[2]
	base=data[3].duplicate()
	level=data[4].duplicate()
	roll=data[5].duplicate()
	tucked=data[6]
func follows(i,j):
	while i>=0:
		if i==j:return true
		i=base[i]
	return false
func below(i):
	return base[i]>=0 and is_equal_approx(float(level[i]),float(level[base[i]]))
func pockets(i):
	if not modern:return []
	match i:
		0:return [[Rect2(-.37,-.88,.74,1.76),.264]]
		1:return [[Rect2(-.49,-.37,.98,.40),.705]]
		4:
			if roll[4]==0:return [[Rect2(-.222,-.212,.444,.424),.275]]
	return []
func fits_in(i,host):
	var center=to_local(plan[host],Vector2(plan[i].x,plan[i].y))
	var span=extent(footprint_size(i),plan[i].z-plan[host].z)
	for pocket in pockets(host):
		if not pocket[0].grow(.0001).encloses(Rect2(center-span/2,span)):continue
		for j in plan.size():
			if follows(j,i) and top(j)>level[host]+pocket[1]+.0001:return false
		return true
	return false
func move_stack(i,pos,a,parent,under=false):
	var old=plan[i]
	var y=level[i]
	put(i,pos.x,pos.y,a,parent)
	if under:level[i]=level[parent]
	for j in plan.size():
		if i==j or not follows(j,i):continue
		var point=to_room(plan[i],to_local(old,Vector2(plan[j].x,plan[j].y)))
		plan[j]=Vector3(point.x,point.y,plan[j].z+a-old.z)
		level[j]+=level[i]-y
func platforms(i):
	if modern:
		if i==7:return [Rect2(-.229,-.18,.458,.36)]
		if i==2:return [Rect2(-.68,-.236,.78,.54)]
		if i==1:return [Rect2(.205,-.437,.36,.30),Rect2(-.56,-.075,.345,.23)]
	# Usable rectangles in local coordinates. Leave the sink and laptop clear.
	match i:
		0:return [Rect2(-.46,-.44,.92,1.32)]
		1:return [Rect2(.205,-.437,.36,.30)]
		2:return [Rect2(-.68,-.236,.78,.54)]
		12:return [Rect2(-.24,-.155,.48,.41)]
		3,4,5,6,9,13:
			var d=footprint_size(i)
			return [Rect2(-d/2,d)]
	return []
func divided(p,d):
	if month>=(2 if modern else SPLIT.size()):return false
	var x=split_x(month)
	return intersect(p,d,Vector3(x,-.95,0),Vector2(.1,2.1)) or intersect(p,d,Vector3(x,1.6,0),Vector2(.1,.8))
func fixed_overlap(p:Vector3,d:Vector2,bound:float,door:bool=true)->String:
	if cut_hit(p,d):return "Новая стена"
	if divided(p,d):return "Перегородка"
	return super.fixed_overlap(p,d,bound,door)
func overlap(p:Vector3,d:Vector2,skip:int,bound:float=2.0,door:bool=true)->String:
	var obstacle=fixed_overlap(p,d,bound,door)
	if obstacle!="":return obstacle
	for i in plan.size():
		if i!=skip and level[i]<1.16 and not follows(i,skip) and intersect(p,d,plan[i],footprint_size(i)):return NAMES[i]
	return ""
func can_walk(pt:Vector2,rad:float=BODY)->bool:
	if not super.can_walk(pt,rad):return false
	if cut_hit(Vector3(pt.x,pt.y,0),Vector2.ONE*(2*rad-SKIN)):return false
	if divided(Vector3(pt.x,pt.y,0),Vector2.ONE*(2*rad-SKIN)):return false
	for i in range(4,plan.size()):
		if at_floor(i) and clearance(pt,plan[i],footprint_size(i))<rad-SKIN:return false
	return true
# Trace a leaf about its hinge. Ground clutter is solid even below step height.
func door_arc(owner,hinge,angle,side,length,height,limit=90):
	for degree in range(1,limit+1):
		var a=angle+side*deg_to_rad(degree)
		var center=hinge+Vector2(-side*length*.5,0).rotated(-a)
		var pose=Vector3(center.x,center.y,a)
		var span=Vector2(length,.035)
		var wall=fixed_overlap(pose,span,right(),false)
		if wall!="":return [degree-1,wall]
		for i in plan.size():
			if i==owner or level[i]>=height:continue
			if intersect(pose,span,plan[i],footprint_size(i)):return [degree-1,NAMES[i]]
	return [limit,""]

const ENTRY_WIDTH=.75
func entry_side():return 1 if door_x(month)<-1 else -1
func entry_hinge():return Vector2(door_x(month)-entry_side()*.36,1.91)
func entry_tip(degree):
	return entry_hinge()+Vector2(entry_side()*ENTRY_WIDTH,0).rotated(-entry_side()*deg_to_rad(degree))
func entrance_test():
	return door_arc(-1,entry_hinge(),PI,entry_side(),ENTRY_WIDTH,2.0)

const OPEN_ANGLE=50
func hinge_test()->Array:
	var result=super.hinge_test()
	return [OPEN_ANGLE,""] if result[0]>=OPEN_ANGLE else result

func reason(i:int)->String:
	if i!=3:return super.reason(i)
	var h=hinge_test()
	if h[0]<OPEN_ANGLE:return "Дверца холодильника · %d° из %d° · мешает %s"%[h[0],OPEN_ANGLE,h[1].to_lower()]
	return ""

func wardrobe_hinge(side):
	return to_room(plan[13],Vector2(side*.35,.228))
func wardrobe_tip(side,angle):
	return wardrobe_hinge(side)+Vector2(-side*.349,0).rotated(-plan[13].z-side*deg_to_rad(angle))
func wardrobe_test(side):
	return door_arc(13,wardrobe_hinge(side),plan[13].z,side,.349,1.83,OPEN_ANGLE)

func conflicts()->Dictionary:
	var bad={}
	for i in plan.size():
		var d=footprint_size(i)
		var obstacle=fixed_overlap(plan[i],d,right())
		if obstacle!="":bad[i]=obstacle
		if i==11 and base[i]==-2:
			var row=clampi(floori(plan[i].y+2),0,3)
			var side=absf(plan[i].x-edge(month,row)-.09)<.02 or absf(plan[i].x-edge(month,row+4)+.09)<.02
			var internal=split_x(month)<right() and absf(plan[i].x-split_x(month)+.13)<.02
			if not side and not internal:bad[i]="Нужна стена"
		if below(i):
			if not fits_in(i,base[i]):bad[i]="Не помещается снизу"
		elif base[i]>=0 and not stable(i):bad[i]="Не хватает опоры"
		if top(i)>2.695:bad[i]="Выше потолка"
		for j in i:
			if follows(i,j) or follows(j,i) or level[i]>=top(j)-.001 or level[j]>=top(i)-.001:continue
			if intersect(plan[i],d,plan[j],footprint_size(j)):
				bad[i]=NAMES[j]
				bad[j]=NAMES[i]
	return bad
func scores()->Array:
	var s=super.scores()
	var light=plan[10].y< -1.0 and plan[10].x<.7
	var tea=level[8]>.3 and level[8]<1.6 and (base[8] in [1,2] or minf(plan[8].x+2,right()-plan[8].x)<.65)
	s[1]+=5*int(tea)+6*int(light)+4*int(level[9]<1.55)+4*int(cat==3)-9*int(base[15]==3)-8*int(base[14]==12)
	s[0]-=15*int(not tucked)
	for i in 3:s[i]=clampi(s[i],0,100)
	return s
func evaluate(bad):
	if not bad.is_empty():
		var i=bad.keys()[0]
		if bad[i] in ["Выше потолка","Нужна стена","Не хватает опоры","Не помещается снизу"]:
			return NAMES[i]+" · "+bad[i].to_lower()
		return NAMES[i]+" · мешает "+bad[i].to_lower()
	var door=entrance_test()
	if door[0]<90:return "Входная дверь упирается в предмет «"+door[1]+"»"
	for side in [-1,1]:
		var leaf=wardrobe_test(side)
		if leaf[0]<OPEN_ANGLE:
			return "Шкаф · %s створка на %d° из %d° · мешает %s"%["левая" if side<0 else "правая",leaf[0],OPEN_ANGLE,leaf[1].to_lower()]
	for i in [3,1]:
		if reason(i)!="":return reason(i)
	for i in plan.size():
		if base[i]==0 and not below(i):return "На кровати вещи. Негде спать."
	if below(7):return "Достань микроволновку, чтобы приготовить ужин."
	if level[7]>1.55 or level[7]<.35:return "СВЧ нужна опора на высоте от 35 до 155 см."
	if cat==2:return "Барсик занял ноутбук."
	var path=access()
	for i in 4:
		if not path[i]:return "Нет прохода к "+["кровати","стулу","мойке","холодильнику"][i]+" · нужно %d см"%PASSAGE_CM
	if scores().min()<30:return "Для жизни нужно по 30 на каждой шкале."
	return ""
