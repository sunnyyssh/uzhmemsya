extends RefCounted

var path="user://lease-v3.json"

func encode_state(state:Array)->Array:
	var rows=[]
	for p in state[0]:
		rows.append([p.x,p.y,p.z])
	return [rows,state[1],state[2]]

func decode_state(state)->Array:
	if not state is Array or state.size()!=3 or not state[0] is Array or state[0].size()!=4:return []
	if not (state[1] is float or state[1] is int) or not state[2] is bool:return []
	if state[1]!=0 and state[1]!=1 and state[1]!=2:return []
	var plan=[]
	var outside=0
	for row in state[0]:
		if not row is Array or row.size()!=3:return []
		for value in row:
			if not value is float and not value is int:return []
			if not is_finite(value) or absf(value)>20.01:return []
		if row[0]==-20.0:outside+=1
		elif absf(row[0])>2.0 or absf(row[1])>2.0:return []
		plan.append(Vector3(row[0],row[1],row[2]))
	if outside>1:return []
	return [plan,int(state[1]),state[2]]

func write(m,opening,done:bool,actions:Array,mute:bool)->bool:
	var data=[m.month,encode_state(m.snapshot()),encode_state(opening),done,actions,mute]
	var file=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file:return false
	file.store_string(JSON.stringify(data,"",true,true))
	file.flush()
	var ok=file.get_error()==OK
	file.close()
	return ok and DirAccess.rename_absolute(path+".tmp",path)==OK

func read_into(m)->Array:
	if not FileAccess.file_exists(path):return []
	var data=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Array or data.size()!=6:return []
	if not (data[0] is float or data[0] is int) or data[0]<0 or data[0]>=m.MONTHS.size():return []
	var current=decode_state(data[1])
	var initial=decode_state(data[2])
	if current.is_empty() or initial.is_empty():return []
	if not data[3] is bool or not data[4] is Array or data[4].size()!=4 or not data[5] is bool:return []
	for flag in data[4]:
		if not flag is bool:return []
	m.month=int(data[0])
	# In v0.5 one item could be parked on the landing. Restore just that
	# item at its opening pose, or safely inside if the room has shrunk.
	for state in [initial,current]:
		for i in state[0].size():
			if state[0][i].x!=-20.0:continue
			var pose=initial[0][i]
			if m.fixed_hit(i,pose)!="":
				pose=Vector3((m.right()-2)*0.5,0,state[0][i].z)
				if m.fixed_hit(i,pose)!="":pose.z=0.0
			state[0][i]=pose
	m.restore(current)
	return [initial,data[3],data[4],data[5]]
