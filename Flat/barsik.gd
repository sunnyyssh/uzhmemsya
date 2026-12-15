extends Node3D
# Surfaces are in metres, with +Z toward the muzzle.
var home
var ribs:Node3D
var ears=[]
var time=0.0

func make(room):
	home=room
	var source=room.png("res://art/barsik.png")
	var w=source.get_width()>>1
	var h=source.get_height()>>1
	var rects=[Rect2i(5,5,w-10,h-10),Rect2i(w+5,5,w-10,h-10),Rect2i(6,h+5,w*2-12,h-10)]
	for i in 3:
		var fur=room.paint(["muzzle","fur","mackerel"][i],["fcead9","e9d4c1","f8e6d4"][i],0.97)
		room.bind_surface(fur,source.get_region(rects[i]),0.48)
		fur.rim_enabled=true
		fur.rim=0.25
		fur.rim_tint=0.76
		fur.cull_mode=BaseMaterial3D.CULL_DISABLED
	room.paint("pinna","b17763",0.86).cull_mode=BaseMaterial3D.CULL_DISABLED
	room.paint("whisker","e3d4b8",0.75).cull_mode=BaseMaterial3D.CULL_DISABLED
	room.paint("paw","eed2ad",0.93)
	room.paint("tip","a05229",0.94)
	ribs=room.group(self)
	ribs.name="Breathing"
	surface(ribs,"mackerel",56,52,flank)
	var head=room.group(self,Vector3(-0.108,0.097,0.064))
	head.name="Sleeping"
	head.rotation=Vector3(-0.18,0.16,-0.105)
	surface(head,"muzzle",56,42,func(u,v):return skull(u,v,1.0))
	surface(head,"fur",36,28,func(u,v):return skull(u,v,-1.0))
	for side in [-1,1]:
		ear(head,side)
		whiskers(head,side)
		paw(side)
	var tail=[Vector3(0.138,0.079,-0.051),Vector3(0.174,0.061,-0.016),Vector3(0.180,0.048,0.034),Vector3(0.148,0.035,0.089),Vector3(0.087,0.023,0.094),Vector3(0.015,0.019,0.117),Vector3(-0.025,0.021,0.127),Vector3(-0.049,0.029,0.117)]
	strand(self,tail,0.032,0.013,"mackerel",54,16)
	room.sphere(self,"fur",-0.048,0.029,0.117,0.028,0.027,0.027)
	room.contact(self,0.345,0.212,0.001,0.57)

func _process(dt):
	if not ribs or not visible:return
	time+=dt
	ribs.scale.y=1.0+0.013*sin(time*2.15)+0.002*sin(time*4.3)
	var pulse=fmod(time,11.3)
	ears[0].rotation.z=-0.13*sin(19*pulse)*exp(-3.9*pulse)

func flank(u,v):
	var a=v*TAU
	var t=cos(PI*u)
	var envelope=pow(maxf(0.0,sin(u*PI)),0.76)
	var rump=1.0+0.09*exp(-pow((u-0.69)/0.18,2))
	var x=0.003-0.184*t
	var z=-0.048+0.057*t*t-sin(a)*0.110*envelope*rump
	var y=0.079-0.009*t-cos(a)*0.095*envelope*rump
	y=maxf(0.004,y)
	return Vector3(x,y,z)

func skull(u,v,side):
	var yaw=(u-0.5)*PI
	var latitude=(0.5-v)*PI
	var x=sin(yaw)*cos(latitude)
	var y=sin(latitude)
	var z=cos(yaw)*cos(latitude)
	var chin=1.0-0.21*smoothstep(0.26,1,-y)
	var cheeks=exp(-pow((absf(x)-0.345)/0.31,2)-pow((y+0.34)/0.29,2))
	var bridge=exp(-pow(x/0.20,2)-pow((y+0.22)/0.41,2))
	var muzzle=exp(-pow(x/0.47,2)-pow((y+0.43)/0.35,2))
	var pad=0.010*cheeks+0.013*bridge+0.013*muzzle if side>0 else 0.0
	return Vector3(x*0.082*chin,0.07*y,(0.067+pad)*side*z)

func ear(head,side):
	var base=home.group(head,Vector3(side*0.044,0.043,0.001))
	ears.append(base)
	var shell=func(u,v):
		var radius=pow(1.0-v,0.77)
		var theta=TAU*u
		return Vector3(side*0.024*v+cos(theta)*0.036*radius,v*0.058-0.011,-v*0.013+sin(theta)*0.023*radius)
	surface(base,"fur",26,12,shell)
	var inner=func(u,v):
		var vv=0.21+v*0.58
		var point=shell.call(0.097+u*0.306,vv)
		point.z+=0.0007
		return point
	surface(base,"pinna",14,9,inner)

func whiskers(head,side):
	for j in 5:
		var root=Vector3(side*(0.022+0.003*j),-0.019-0.002*j,0.073-0.002*j)
		strand(head,[root,root+Vector3(side*0.028,0.003,0.017),root+Vector3(side*0.059,0.011-0.005*j,0.017),root+Vector3(side*(0.075+0.003*j),0.009-0.008*j,0.009)],0.00053,0.00011,"whisker",10,4)

func paw(side):
	var p=home.group(self,Vector3(-0.116+side*0.029,0.022,0.105-0.009*side))
	p.rotation.y=-0.20
	home.sphere(p,"fur",0,0,-0.023,0.054,0.044,0.104)
	home.sphere(p,"paw",0,0,0.014,0.048,0.040,0.057)
	for t in 3:
		home.sphere(p,"paw",(t-1)*0.015,-0.002,0.029,0.018,0.028,0.023)

func catmull(points,t):
	var k=clampf(t,0.0,1.0)*(points.size()-1)
	var j=mini(floori(k),points.size()-2)
	return points[j].cubic_interpolate(points[j+1],points[maxi(0,j-1)],points[mini(points.size()-1,j+2)],k-j)

func strand(parent,points,r0,r1,mat,steps,sides):
	var tube=func(u,v):
		var mid=catmull(points,u)
		var tangent=(catmull(points,u+0.003)-catmull(points,u-0.003)).normalized()
		var lateral=tangent.cross(Vector3.UP).normalized()
		var vertical=lateral.cross(tangent)
		var radius=lerpf(r0,r1,smoothstep(0.3,1.0,u))
		return mid+(cos(v*TAU)*vertical+sin(v*TAU)*lateral)*radius
	surface(parent,mat,steps,sides,tube)

# Build a shared vertex grid. Derivatives follow the surface across the texture seam.
func surface(parent,mat,cols,rows,fn):
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	var points=PackedVector3Array()
	var uv=PackedVector2Array()
	var normals=PackedVector3Array()
	var tangents=PackedFloat32Array()
	var indices=PackedInt32Array()
	for j in rows+1:
		for i in cols+1:
			var u=float(i)/cols
			var v=float(j)/rows
			var p=fn.call(u,v)
			var du=fn.call(minf(u+0.001,1),v)-fn.call(maxf(0,u-0.001),v)
			var dv=fn.call(u,minf(v+0.001,1))-fn.call(u,maxf(0,v-0.001))
			if du.length()<0.0000001:du=fn.call(minf(u+0.001,1),clampf(v,0.01,0.99))-fn.call(maxf(u-0.001,0),clampf(v,0.01,0.99))
			if dv.length()<0.0000001:dv=fn.call(clampf(u,0.01,0.99),minf(v+0.001,1))-fn.call(clampf(u,0.01,0.99),maxf(v-0.001,0))
			var normal=dv.cross(du).normalized()
			if mat=="fur" and parent.name=="Sleeping":normal=-normal
			
			du=du.normalized()
			points.push_back(p)
			normals.push_back(normal)
			tangents.append_array(PackedFloat32Array([du.x,du.y,du.z,-1.0]))
			var tex=Vector2(u,v)
			if mat=="muzzle":tex+=Vector2(0.074*sin(TAU*(u-0.5)),0.129*sin(TAU*(v-0.5)))
			uv.push_back(tex)
			if j<rows and i<cols:
				var k=j*(cols+1)+i
				indices.append_array(PackedInt32Array([k,k+1,k+cols+1,k+1,k+cols+2,k+cols+1]))
	if mat=="fur" and parent.name=="Sleeping":
		for j in range(0,indices.size(),3):
			var tmp=indices[j+1]
			indices[j+1]=indices[j+2]
			indices[j+2]=tmp
	data[Mesh.ARRAY_VERTEX]=points
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_TANGENT]=tangents
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_INDEX]=indices
	var model=ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	home.mesh(parent,model,Vector3.ZERO,mat)
