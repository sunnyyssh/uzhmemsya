extends Node
# One entry per song. Album art IDs correspond to the covers in kino.band's discography.
const ALBUMS={
	8:["Звезда по имени Солнце",3], 10:["Группа крови",2],
	7:["Чёрный альбом",5], 9:["Последний герой",10]
}
const SONGS=[
	["Пачка сигарет",8,755725324,273],
	["Звезда по имени Солнце",8,4139342631,230],
	["Спокойная ночь",10,1370581965,376],
	["Группа крови",10,2311949786,288],
	["Кукушка",7,3575739508,400],
	["Хочу перемен",9,862263304,334],
	["Кончится лето",7,2204722484,357]
]
const ALBUM_URL="https://kinogroup.bandcamp.com/album/--"
enum State { IDLE, BUFFERING, PLAYING, PAUSED, FAILED }
signal changed
var state=State.IDLE
var current=0
var covers={}
var speaker=AudioStreamPlayer.new()
var online=true
var local_dir="user://vinyl"
var volume=0.64
var muted=false
var error=""
var generation=0
var request:HTTPRequest
var pending=-1
var next_stream:AudioStreamMP3
var next_index=-1
var checked_next=false
var certs:X509Certificate
var page_cache={}
var retried=false

func _ready():
	for id in ALBUMS:
		var path="res://art/kino/%d.jpg" % id
		var art:Image
		if FileAccess.file_exists(path):
			art=Image.new()
			if art.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path))!=OK:continue
		else:
			art=load(path).get_image()
		art.generate_mipmaps()
		covers[id]=ImageTexture.create_from_image(art)
	add_child(speaker)
	speaker.finished.connect(advance)
	set_volume(volume)
	if OS.get_name()=="macOS" and FileAccess.file_exists("/etc/ssl/cert.pem"):
		var roots=X509Certificate.new()
		if roots.load("/etc/ssl/cert.pem")==OK:certs=roots

func cover(i:int)->Texture2D:
	return covers.get(SONGS[i][1])

func album(i:int)->String:
	return ALBUMS[SONGS[i][1]][0]

func set_volume(value:float):
	volume=clampf(value,0.0,1.0)
	speaker.volume_db=-80.0 if muted or volume==0 else linear_to_db(volume)-7.0

func set_muted(on:bool):
	muted=on
	set_volume(volume)

func at()->float:
	return speaker.get_playback_position() if speaker.stream else 0.0

func duration()->float:
	return speaker.stream.get_length() if speaker.stream else float(SONGS[current][3])

func advance():
	play_index(current+1)

func stop():
	_cancel()
	speaker.stop()
	speaker.stream=null
	state=State.IDLE
	next_stream=null
	next_index=-1
	error=""
	changed.emit()

func toggle():
	if state==State.BUFFERING:
		stop()
	elif state in [State.PLAYING,State.PAUSED]:
		speaker.stream_paused=state==State.PLAYING
		state=State.PAUSED if speaker.stream_paused else State.PLAYING
		changed.emit()
	else:play_index(current)

func play_index(index:int):
	var id=posmod(index,SONGS.size())
	speaker.stop()
	speaker.stream_paused=false
	speaker.stream=null
	current=id
	error=""
	state=State.BUFFERING
	checked_next=false
	changed.emit()
	# Reuse a pending handoff when a song ends before preloading completes.
	if pending==id:return
	_cancel()
	var ready_stream=next_stream if next_index==id else null
	next_index=-1
	next_stream=null
	if ready_stream:_accept(id,ready_stream)
	else:_fetch(id)

func _cancel():
	generation+=1
	if is_instance_valid(request):
		request.cancel_request()
		request.queue_free()
	request=null
	pending=-1

func _exit_tree():
	generation+=1
	if is_instance_valid(request):request.cancel_request()

func _process(_delta):
	if state==State.PLAYING and not checked_next and duration()-at()<18.0:
		checked_next=true
		_fetch((current+1)%SONGS.size())

func _fetch(id:int):
	pending=id
	retried=false
	var path=local_dir.path_join("%02d.mp3" % (id+1))
	if FileAccess.file_exists(path):
		var stream=AudioStreamMP3.load_from_file(path)
		if stream and stream.get_length()>0:
			_accept(id,stream)
			return
	if not online:
		_failed(id)
		return
	var album_id=ALBUMS[SONGS[id][1]][1]
	var page=page_cache.get(album_id)
	if page and Time.get_ticks_msec()-page[0]<180000:
		var url=audio_url(page[1],id)
		if not url.is_empty():
			_request_url(url,id,true)
			return
	_request_url(ALBUM_URL+str(album_id),id,false)

# Only read public playback metadata for the selected release. Temporary URLs
# and MP3 data stay in memory and are never written to a save or the project.
func _request_url(url:String,id:int,is_audio:bool):
	request=HTTPRequest.new()
	add_child(request)
	request.timeout=30.0 if is_audio else 15.0
	request.body_size_limit=12800000 if is_audio else 3000000
	request.max_redirects=3
	request.use_threads=true
	if certs:request.set_tls_options(TLSOptions.client(certs))
	request.request_completed.connect(_response.bind(id,is_audio,generation),CONNECT_ONE_SHOT)
	if request.request(url)!=OK:
		request.queue_free()
		request=null
		_failed(id)

func audio_url(page:String,id:int)->String:
	var key='data-tralbum="'
	var begin=page.find(key)
	if begin<0:return ""
	begin+=key.length()
	var end=page.find('"',begin)
	if end<=begin:return ""
	var data=JSON.parse_string(page.substr(begin,end-begin).xml_unescape())
	if not data is Dictionary or not data.get("trackinfo") is Array:return ""
	for item in data.trackinfo:
		if not item is Dictionary or item.get("track_id")!=SONGS[id][2]:continue
		if not item.get("file") is Dictionary:return ""
		var url=item.file.get("mp3-128","")
		if not url is String or not url.begins_with("https://"):return ""
		var host=url.get_slice("/",2)
		if host.ends_with(".bcbits.com") and host.trim_suffix(".bcbits.com").is_valid_ascii_identifier():
			return url
	return ""

func _response(result:int,status:int,_headers:PackedStringArray,body:PackedByteArray,id:int,is_audio:bool,token:int):
	if token!=generation or pending!=id:return
	request.queue_free()
	request=null
	var album_id=ALBUMS[SONGS[id][1]][1]
	if result!=HTTPRequest.RESULT_SUCCESS or status!=200:
		if not retried and (status==0 or status>=500):
			retried=true
			await get_tree().create_timer(0.65).timeout
			if token==generation and pending==id:_request_url(ALBUM_URL+str(album_id),id,false)
			return
		_failed(id)
		return
	if not is_audio:
		var page=body.get_string_from_utf8()
		page_cache[album_id]=[Time.get_ticks_msec(),page]
		var url=audio_url(page,id)
		if url.is_empty():_failed(id)
		else:_request_url(url,id,true)
		return
	var stream=AudioStreamMP3.load_from_buffer(body) if body.size()>4096 else null
	if not stream or stream.get_length()<float(SONGS[id][3])-8.0:
		_failed(id)
		return
	_accept(id,stream)

func _failed(id:int):
	pending=-1
	if id==current:
		state=State.FAILED
		error="Запись недоступна. Нажми ещё раз или выбери другую."
		changed.emit()

func _accept(id:int,stream:AudioStreamMP3):
	pending=-1
	stream.loop=false
	if id!=current:
		next_index=id
		next_stream=stream
		return
	speaker.stream=stream
	speaker.play()
	state=State.PLAYING
	changed.emit()
