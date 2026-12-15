extends Node
# A low compressor note, the courtyard, and short household sounds.
# No recording or external audio files.
const RATE=16000
var purr=AudioStreamPlayer.new()
var close=false
var mix=0.0
var stroke=0.0
var bus="FlatRoom"
var hum=AudioStreamPlayer.new()
var room=AudioStreamPlayer.new()
var cues={}
var silent=false
var started=false
var rng=RandomNumberGenerator.new()

func make_sound(id:String,duration:float,loop=false):
	var frames=roundi(duration*RATE)
	var data=PackedByteArray()
	data.resize(frames*2)
	var dark=0.0
	for i in frames:
		var t=float(i)/RATE
		var noise=rng.randf_range(-1,1)
		dark=lerpf(dark,noise,0.07)
		var x=0.0
		match id:
			"purr":
				var breath=sin(TAU*t/3)
				var phase=TAU*25*t+3.1*breath+0.12*sin(TAU*4*t)
				var pulse=pow(0.5+0.5*cos(phase),4)
				x=(0.24+0.73*absf(breath))*(0.14*sin(phase*2)+pulse*(0.29*sin(phase*5)+0.23*sin(phase*7)+dark*1.35)+dark*0.17)
			"drill":
				x=(0.25*noise+0.2*sin(900*t+sin(62*t)*4))*smoothstep(0,0.12,t)*smoothstep(0,0.2,duration-t)
			"compressor":
				x=(sin(TAU*100*t+0.07*sin(TAU*1.5*t))*0.33+sin(TAU*50*t)*0.37+sin(TAU*151*t)*0.075+dark*0.18)*(0.84+0.16*cos(TAU*t/2))
			"courtyard":
				x=dark*(0.68+0.22*sin(TAU*t/4))+0.035*noise+0.017*sin(TAU*71*t)
			"place":
				x=exp(-19*t)*(sin(TAU*(134-180*t)*t)*0.53+dark*0.62+0.10*noise)
			"latch":
				x=exp(-34*t)*(0.6*sin(TAU*211*t)+0.28*noise)
				if t>0.065:x+=exp(-37*(t-0.065))*sin(TAU*131*t)*0.37
			"microwave":
				x=0.21*sin(TAU*1120*t)*minf(1,100*t)*exp(-6*t)
			"typing":
				var tick=fmod(t,0.113)
				x=0.36*exp(-75*tick)*(sin(TAU*(285+53*sin(13*t))*tick)+0.45*noise)
		data.encode_s16(i*2,roundi(clampf(x,-1,1)*31000))
	var sound=AudioStreamWAV.new()
	sound.mix_rate=RATE
	sound.format=AudioStreamWAV.FORMAT_16_BITS
	sound.data=data
	if loop:
		sound.loop_mode=AudioStreamWAV.LOOP_FORWARD
		sound.loop_end=frames
	return sound

func _ready():
	rng.seed=341
	if AudioServer.get_bus_index(bus)<0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count-1,bus)
	hum.bus=bus
	room.bus=bus
	add_child(purr)
	purr.stream=make_sound("purr",6,true)
	purr.volume_db=-65
	cues["drill"]=make_sound("drill",1.58)
	add_child(hum)
	add_child(room)
	hum.stream=make_sound("compressor",2.0,true)
	room.stream=make_sound("courtyard",4.0,true)
	room.volume_db=-28
	hum.volume_db=-39
	for key in ["place","latch","microwave","typing"]:
		cues[key]=make_sound(key,0.58 if key=="typing" else 0.39)

func start():
	if started or silent:return
	started=true
	hum.play()
	room.play()

func toggle():
	silent=not silent
	if silent:
		hum.stop()
		room.stop()
		started=false
	else:start()

func position_in_room(point:Vector2,m):
	var distance=m.clearance(point,m.plan[3],m.DIM[3])
	hum.volume_db=-42.0+15.0*clampf(1.0-distance/2.1,0,1)

func cue(id:String):
	if silent:return
	start()
	var player=AudioStreamPlayer.new()
	add_child(player)
	player.bus=bus
	player.stream=cues[id]
	player.volume_db=-18.0
	player.finished.connect(player.queue_free)
	player.play()

func _process(dt):
	stroke=maxf(0,stroke-dt)
	mix=move_toward(mix,float(close),dt*2.15)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus),-80 if silent else -17*mix)
	if silent or mix==0:
		if purr.playing:purr.stop()
	else:
		purr.volume_db=linear_to_db(mix)-15+minf(stroke,1)*1.5
		if not purr.playing:purr.play()
