extends Node

# The stage is a virtual proscenium. Use seven fixed pans so many short sounds
# can share effects without sharing pitch or stealing the music voices.
const Book = preload("res://code/chronicle.gd")
const LEVELS = {
	"step":-10,"land":-8,"jump":-8,"rush":-5,"lash":-5,"cut":-3,"break":0,
	"snarl":-5,"caw":-8,"glass":-4,"crack":-5,"hurt":-1,"rest":-3,"pick":-5,
	"select":-8,"hover":-11,"empty":-6,"slam":-4,"cast":-6,"draw":-6,
	"peal":1,"tower":-5,"roar":-4,"lost":-2,"letter":-4,"win":-3
}
var effects = []
var samples = {}
var layers = {}
var active = {}
var levels = {"music":0.77,"fx":0.88,"ambience":0.70}
var recent = {}
var damped = false
var age = 0.0
var saved_track = ""
var saved_at = 0.0
var cursor = 0
var interlude=AudioStreamPlayer.new()
var fading=false
var stroke=0
var listening_room=false

func _ready():
	if OS.has_feature("web"):
		interlude.playback_type=AudioServer.PLAYBACK_TYPE_SAMPLE
	add_child(interlude)
	for i in 7:
		var bus = AudioServer.bus_count
		AudioServer.add_bus(bus)
		AudioServer.set_bus_name(bus,"Scene"+str(i))
		var pan=AudioEffectPanner.new()
		pan.pan=(i-3)*0.22
		AudioServer.add_bus_effect(bus,pan)
	var limiter = AudioEffectLimiter.new()
	limiter.ceiling_db = -1.2
	limiter.threshold_db = -1.5
	AudioServer.add_bus_effect(0,limiter)
	for n in 24:
		var v=AudioStreamPlayer.new()
		effects.append(v)
		add_child(v)
	for layer in ["music","ambience"]:
		var pool=[]
		for i in 2:
			var v=AudioStreamPlayer.new()
			add_child(v)
			pool.append(v)
		layers[layer]=pool
		active[layer]={"id":"","voice":0}
	for name in ["stone0","stone1","land","jump","rush","lash","cut","break","hurt","glass","link","hover","select","peal","draw"]:
		_load_sample(name)
	for i in 4:
		_load_sample("ribbon"+str(i))

func _load_sample(name: String):
	if not samples.has(name):
		samples[name]=load("res://audio/"+name+".wav")
	return samples[name]

func set_mix(opt: Dictionary):
	for k in levels:
		levels[k] = float(opt.get(k,80))/100.0

func play(name: String,pan: float=0.0,delta_db: float=0.0):
	var interval=age-recent.get(name,-1.0)
	if interval<0.047 or levels.fx==0:
		return
	recent[name]=age
	var v=effects[cursor]
	cursor=(cursor+1)%effects.size()
	v.stop()
	v.bus="Scene"+str(clampi(roundi(3+pan*3.7),0,6))
	var sample_name=name
	if name=="lash":
		stroke=stroke+1 if interval<.56 else 0
		if stroke:
			sample_name="ribbon"+str((stroke-1)%4)
			delta_db-=3.8 if stroke%4 else 1.8
		else:
			delta_db-=1.1
	v.stream=_load_sample(sample_name)
	v.volume_db=-6.0+linear_to_db(levels.fx)+delta_db+float(LEVELS.get(name,0))
	v.pitch_scale=1.0 if name in ["peal","rest","tower","select","hover","lost","letter","win","heal","pick","votive0","votive1","votive2","sen","ebb"] else randf_range(0.925,1.077)
	v.play()

func keepsake(index):
	interlude.stop()
	if levels.music<=0.:
		return
	fading=false
	interlude.stream=_load_sample("memory"+str(index))
	interlude.volume_db=-6.+linear_to_db(levels.music)
	interlude.play()

func fade_keepsake():
	fading=true

func change(layer: String,name: String):
	var target=active[layer]
	var current=layers[layer][target.voice]
	# Browser-native looping voices continue on the audio thread during a
	# large texture upload. Keep the Music room in the Godot mixer so its
	# live spectrum and precise seeking use the same signal as desktop.
	var output=AudioServer.PLAYBACK_TYPE_DEFAULT
	if OS.has_feature("web") and not (layer=="music" and listening_room):
		output=AudioServer.PLAYBACK_TYPE_SAMPLE
	if target.id==name and (name=="" or current.playback_type==output):
		return
	if layer=="music" and current.playing:
		saved_track=target.id
		saved_at=current.get_playback_position()
	target.voice=1-target.voice
	target.id=name
	var next=layers[layer][target.voice]
	next.stop()
	if name=="":
		return
	next.playback_type=output
	var path="res://music/"+name+".ogg"
	var stream=load(path)
	if stream==null:
		return
	stream.loop=true
	next.stream=stream
	next.volume_db=-62
	next.play(saved_at if (name==saved_track and layer=="music") else 0.0)

func route(w):
	var zone=w.chapter
	for a in w.actors:
		if a.kind=="folio":
			_load_sample("paper")
		if a.kind=="gill":
			_load_sample("splash")
		if a.kind=="scarab":
			_load_sample("ratchet")
	if zone==6:
		_load_sample("snow0")
		_load_sample("snow1")
	elif zone in [3,5]:
		_load_sample("iron0")
		_load_sample("iron1")
	for h in w.hazards:
		var cue={"jet":"blaze","tide":"splash","ray":"prism","bolt":"thunder"}.get(h.kind)
		if cue!=null:
			_load_sample(cue)
	for gate in w.locks:
		if gate.kind=="vow":
			for j in 3:
				_load_sample("votive"+str(j))
	var name=Book.REGIONS[zone][5]
	if w.arena:
		_load_sample("voice"+str(zone))
		_load_sample(["tower","snarl","splash","blaze","prism","tower","caw","thunder"][zone])
		name=["undertow","antler","sounding","fire","rosette","escapement","pinion","regent"][zone]
	change("music",name)
	change("ambience",["rain","air","vault","furnace","vault","vault","air","air"][zone])

func _process(dt):
	age+=dt
	if fading and interlude.playing:
		interlude.volume_db=move_toward(interlude.volume_db,-68.,dt*99.)
		if interlude.volume_db<=-67.:
			interlude.stop()
	for layer in layers:
		for i in 2:
			var player=layers[layer][i]
			if not player.playing:
				continue
			var selected = i==active[layer].voice and active[layer].id!=""
			var target = -10.0 if layer=="music" else -20.0
			target += -7.0 if damped else 0.0
			target += linear_to_db(maxf(0.001,levels[layer]))
			player.volume_db=move_toward(player.volume_db, target if selected else -69.0, dt*(53 if selected else 39))
			if not selected and player.volume_db<=-68.5:
				player.stop()


func silence():
	interlude.stop()
	interlude.stream=null
	for layer in layers:
		for voice in layers[layer]:
			voice.stop()
			voice.stream=null
	for voice in effects:
		voice.stop()
		voice.stream=null

func _exit_tree():
	silence()


