extends "res://interior.gd"
var lintel
var leaves={}
var console_old
var console_open
var divider
var wing
var side_light
var models=[]
var contract
var television


func furnish(m,deck,music):
	extended=true
	build(m.DIM)
	build_strips()
	deck.build(self,music)
	divider=group(self)
	for pair in [[-.95,2.1],[1.6,.8]]:
		b(divider,"paper",0,1.35,pair[0],.1,2.7,pair[1])
		b(divider,"wood",0,.05,pair[0],.13,.1,pair[1])
	lintel=group(divider)
	b(lintel,"paper",0,2.4,.65,.1,.6,1.1)
	for z in [.10,1.2]:b(divider,"oak",0,1.05,z,.13,2.1,.035)
	b(lintel,"oak",0,2.1,.65,.14,.05,1.12)
	wing=group(walls[0])
	b(wing,"yard",0,1.5,-1.98,1.18,1.48,.018)
	for x in [-.60,0,.60]:b(wing,"enamel",x,1.5,-1.956,.04,1.55,.05)
	for y in [.77,1.98,2.24]:b(wing,"enamel",0,y,-1.94,1.24,.05,.07)
	side_light=light(self,Vector3(3.35,2.28,-.48),"ffce93",.52,4.2,true)
	for j in 3:
		b(walls[1],"ivory",.86+j*.085,.81,-1.967,.076,.08,.04)
		cyl(walls[1],"night",.86+j*.085,.81,-1.94,.022,.012).rotation.x=PI/2
	contract=group(groups[1],Vector3(.326,.783,-.281))
	b(contract,"ivory",0,0,0,.239,.004,.293)
	for j in 14:
		b(contract,"dark",-.01,.003,-.1+j*.014,.165 if j else .097,.001,.002 if j else .006)
	cyl(contract,"blue",.055,.004,.09,.028,.002)
	for j in 2:
		var key=group(contract,Vector3(-.065+j*.047,.009,.08))
		key.rotation.y=.6-j*.9
		cyl(key,"brass",0,0,0,.014,.003)
		b(key,"brass",0,0,.028,.009,.003,.054)
		b(key,"brass",.006,0,.047,.015,.003,.009)
	for i in range(4,m.plan.size()):
		var g=group(self)
		groups.append(g)
		var d=m.SIZES[i]
		var halo=group(g)
		highlights.append(halo)
		tinted.append(false)
		for s in [-1,1]:
			b(halo,"gold",s*d.x/2,.006,0,.012,.008,d.z)
			b(halo,"gold",0,.006,s*d.z/2,d.x,.008,.012)
		contact(g,d.x,d.z,.004,.42)
		var model=group(g)
		models.append(model)
		match i:
			4,13:
				if i==4:
					console_open=group(model)
					for x in [-.232,.232]:
						for z in [-.222,.222]:b(console_open,"oak",x,.143,z,.022,.286,.022)
					b(console_open,"wood",0,.358,0,.485,.164,.46)
					b(console_open,"oak",0,.45,0,.49,.02,.47)
					b(console_open,"oak",0,.361,.229,.466,.131,.012)
					cyl(console_open,"brass",0,.36,.239,.014,.025).rotation.x=PI/2
					console_old=group(model)
					model=console_old
				b(model,"wood",0,d.y/2,-.015,d.x-.01,d.y-.02,d.z-.03)
				for s in [-1,1]:
					b(model,"oak",0,d.y/2+s*(d.y/2-.012),0,d.x,.024,d.z)
					var x=.35*s if i==13 else 0.0
					var door=group(model,Vector3(x,0,d.z/2-.017))
					if i==13:leaves[s]=door
					b(door,"wood",s*(d.x/4-.002)-x,d.y/2,0,d.x/2-.008,d.y-.055,.027)
					cyl(door,"brass",s*.038-x,d.y*.53,.017,.013,.022).rotation.x=PI/2
			5,6:
				b(model,"packing",0,d.y/2,0,d.x,d.y,d.z)
				b(model,"tape",0,d.y,0,.055,.003,d.z)
				b(model,"tape",0,d.y*.84,d.z/2,.055,d.y*.32,.003)
				b(model,"oldwhite",.04,.095,d.z/2,.15,.062,.004)
				for k in 9:b(model,"night",.009+k*.008,.095,d.z/2+.003,.004,.037,.002)
			7,8:
				var obj=oven if i==7 else kettle
				obj.reparent(model,false)
				obj.position=Vector3.ZERO
			9:
				for j in 2:
					b(model,["red","book"][j],0,.013+j*.027,0,.26,.027,.17)
					b(model,"ivory",.004,.013+j*.027,.003,.25,.019,.168)
			10:
				cyl(model,"gzhel",0,.061,0,.055,.12,.08)
				for j in 16:
					var leaf=group(model)
					leaf.rotation.y=j*2.4
					sphere(leaf,"olive" if j%2 else "green",.035,.152+j*.007,0,.13,.04,.055).rotation.z=.3+j*.063
			11:
				soft(model,"night",0,.202,0,.525,.308,.085,.014)
				television=b(model,"glass",0,.206,.044,.488,.268,.01)
				b(model,"steel",0,.032,0,.26,.052,.145)
				sphere(model,"red",.224,.064,.045,.009,.009,.006)
			12:
				soft(model,"plaid2",0,.235,0,.6,.31,.59,.056)
				soft(model,"plaid2",0,.514,-.229,.59,.49,.14,.054)
				for s in [-1,1]:
					soft(model,"plaid2",.267*s,.42,0,.075,.27,.603,.029)
					for z in [-.23,.23]:cyl(model,"oak",s*.255,.05,z,.028,.1)
			14:
				soft(model,"linen",0,.032,0,.444,.062,.35,.028)
				for s in [-1,1]:
					soft(model,"sage",.2*s,.053,0,.05,.073,.36,.021)
					soft(model,"sage",0,.053,.155*s,.39,.073,.046,.021)
			15:
				deck.reparent(model,false)
				deck.position=Vector3(0,.015,0)
				deck.scale=Vector3.ONE*.70
				for node in deck.get_children():
					if node is MeshInstance3D and node.position.y<-.05:node.hide()
	conflict_parts.clear()
	cache_conflict_materials()
func architecture(m,edge,split,physical):

	var center=(edge-2)*.5
	flooring.position.x=center
	flooring.scale.x=(edge+2.08)/4.08
	mats.floor.uv1_scale.x=2.72*flooring.scale.x
	ceiling.position.x=center
	ceiling.scale.x=(edge+2.12)/4.12
	front_wall.scale.x=(edge+2.03)/4.07
	front_wall.position.x=-center
	walls[1].position.x=edge-2
	for j in 2:
		for node in trim[j]:
			node.scale.x=(edge+2)/4
			node.position.x=center*(1 if j==0 else -1)
	var end=minf(.68,edge-.16)
	pane.scale.x=(end+1.38)/2.06
	pane.position.x=-1.38*(1-pane.scale.x)
	right_jamb.position.x=(end+edge)*.5
	right_jamb.scale.x=(edge-end)/1.32
	divider.visible=split<edge-.1
	divider.position.x=split
	lintel.visible=physical
	divider.scale.y=1.0 if physical else .22
	wing.visible=divider.visible and edge-split>1.3
	wing.scale.x=.62 if m.modern else 1.0
	wing.position.x=(edge+split)*.5+(.12 if m.modern else 0.0)
	side_light.visible=divider.visible
	side_light.position.x=wing.position.x
	cut.position.x=edge
func display(m,index,bad):
	console_old.visible=not m.modern
	console_open.visible=m.modern
	bed_frame.scale.y=.39 if m.modern else 1.0
	bed_frame.position.y=.304 if m.modern else .249
	for leg in bed_legs:
		leg.scale.y=1.36 if m.modern else 1.0
		leg.position.y=.15 if m.modern else .11
	if last_season!=m.month or last_lamp!=m.lamp:season(m)
	cartons.hide()
	partition.hide()
	swings.visible=index==3
	if swings.visible:
		var allowed=m.hinge_test()[0]
		for k in swings.get_child_count():
			var segment=swings.get_child(k)
			segment.visible=1+3*k<=m.OPEN_ANGLE
			segment.material_override=mats["gold" if 1+3*k<=allowed else "bad"]
	groups[1].get_node("SpaceForChair").visible=index==1
	for i in groups.size():
		var p=m.plan[i]
		groups[i].position=Vector3(p.x,m.level[i],p.y)
		groups[i].rotation.y=p.z
		tint_conflict(i,bad.has(i))
		highlights[i].visible=i==index or bad.has(i)
		for n in highlights[i].get_children():n.material_override=mats["bad" if bad.has(i) else "gold"]
	var box=models[0]
	box.rotation.z=m.roll[4]*PI/2
	box.position=Vector3.UP*m.size3(4).y*.5-box.basis*Vector3.UP*.23
	chair.position.z=.244 if m.tucked else .552
	if m.cat==3:pet.visible=true
	if m.cat==1:
		pet.position=pane.transform*Vector3(-.18,.846,-1.929)
		pet.rotation.y=-.04
	else:
		var seat=groups[[0,0,1,14][m.cat]]
		pet.position=seat.transform*[Vector3(.04,.568,.32),Vector3.ZERO,Vector3(0,.807,-.016),Vector3(0,.063,0)][m.cat]
		pet.rotation.y=seat.rotation.y

var strips=[]
var door_parts=[]
var joints=[]
var west_extension
var step_light
var entry_marker
var wall_art
func build_strips():
	for node in walls[2].get_children():
		if node!=front_wall and not trim[1].has(node):door_parts.append([node,node.position.x])
	west_extension=b(walls[0],"paper",-2.25,1.35,-2.05,.5,2.7,.1)
	entry_marker=group(self)
	b(entry_marker,"wood",0,.008,1.945,.84,.016,.105)
	for dx in [-.19,0,.19]:b(entry_marker,"gold",dx,.019,1.918,.112,.006,.02)
	step_light=light(entry_marker,Vector3(0,.35,1.94),"ffc47c",.06,.85)
	wall_art=group(self)
	b(wall_art,"border",0,1.39,0,.018,1.54,1.85)
	b(wall_art,"rug",.014,1.39,0,.018,1.49,1.80)
	for k in 4:
		var g=group(self)
		var floor_piece=b(g,"floor",0,-.063,k-1.5,4,.125,1)
		floor_piece.material_override=mats.floor.duplicate()
		var sides=[]
		for side in 2:
			var wall=group(g,Vector3(0,0,k-1.5))
			b(wall,"paper",0,1.35,0,.1,2.7,1.002)
			b(wall,"wood",0,.05,0,.125,.1,1.002)
			b(wall,"plaster",0,2.645,0,.115,.08,1.002)
			var line=b(g,"gold",0,.005,k-1.5,.012,.008,1)
			sides.append([wall,line])
			if k>0:joints.append(b(g,"paper",0,1.35,k-2,1,2.7,.10))
		strips.append([g,floor_piece,sides])
func reshape(m,t,eye,physical):
	var n=m.month
	var nxt=mini(n+1,11)
	var dx=lerpf(m.door_x(n),m.door_x(nxt),t)
	for pair in door_parts:pair[0].position.x=pair[1]-dx-.15
	entry_marker.position.x=dx
	entry_marker.visible=m.modern
	hall_light.position.x=dx-.15
	west_extension.visible=m.modern and n==0
	flooring.visible=not m.modern
	wall_art.visible=false
	for row in strips:row[0].visible=m.modern
	if not m.modern:return
	walls[1].hide()
	walls[3].hide()
	var xs=[]
	for k in 8:xs.append(lerpf(m.edge(n,k),m.edge(nxt,k),t))
	var rear=xs[4]
	var opening_end=minf(.68,rear-.16)
	right_jamb.position.x=(opening_end+rear)*.5
	right_jamb.scale.x=(rear-opening_end)/1.32
	pane.scale.x=(opening_end+1.38)/2.06
	pane.position.x=-1.38*(1-pane.scale.x)
	west_extension.scale.x=maxf(.001,(-2-xs[0])*2)
	west_extension.position.x=(xs[0]-2)*.5
	ceiling.scale.x=(m.right()-m.west()+.12)/4.12
	ceiling.position.x=(m.right()+m.west())/2
	front_wall.scale.x=(xs[7]-xs[3]+.03)/4.07
	front_wall.position.x=-(xs[7]+xs[3])*.5
	for j in 2:
		var band=3*j
		for node in trim[j]:
			node.scale.x=(xs[band+4]-xs[band])/4
			node.position.x=(xs[band+4]+xs[band])*.5*(1 if j==0 else -1)
	wall_art.visible=eye.x>xs[1]
	wall_art.position=Vector3(xs[1]+.022,0,-1)
	if n==1 and t>0:
		divider.visible=true
		divider.position.x=.33
		divider.scale.y=(1.0-t)*.22
		wing.hide()
	for k in 4:
		var plank=strips[k][1]
		var span=xs[k+4]-xs[k]
		plank.scale.x=span/4
		plank.position.x=(xs[k+4]+xs[k])/2
		plank.material_override.uv1_scale=Vector3(span*.68,.68,1)
		plank.material_override.uv1_offset=Vector3(xs[k]*.68,k*.68,0)
		for side in 2:
			var idx=k+4*side
			var x=xs[idx]
			var dir=side*2-1
			var wall=strips[k][2][side][0]
			wall.position.x=x+dir*.051
			var exposed=false
			if not physical:
				for i in m.plan.size():
					var p=m.plan[i]
					var half=m.extent(m.footprint_size(i),p.z)*.5
					if absf(p.y-(k-1.5))<.5+half.y and (p.x-x)*dir+half.x>.001:exposed=true
			wall.visible=(eye.x-x)*dir<0 and (not exposed or t>0)
			var line=strips[k][2][side][1]
			line.visible=not physical and (exposed or t>0)
			line.position.x=x
			if k==0:continue
			var patch=joints[(k-1)*2+side]
			var delta=x-xs[idx-1]
			patch.visible=absf(delta)>.001
			patch.scale.x=absf(delta)+.1
			patch.position.x=x-delta*.5
			patch.position.z=k-2-.051*signf(delta*dir)
			patch.scale.y=1.0 if physical or (eye.z-patch.position.z)*signf(delta*dir)>0 else .22
			patch.position.y=1.35*patch.scale.y
	wall_art.visible=wall_art.visible and strips[0][2][0][0].visible and strips[1][2][0][0].visible
