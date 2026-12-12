extends RefCounted

# One byte is the complete control state at one fixed simulation tick.
# The shipped guides contain repeated inputs, never positions or health.
const Journey=preload("res://code/journey.gd")
const PATH="res://guides.json"
const TICK=1./90.
const KEYS=["jump","attack","dash","pulse"]
var library={}
var clip=PackedByteArray()
var room=0
var mode=1
var selected=0
var paused=false
var half=false
var odd=false
var active=false
var position=0
var current={}
var pressed=[0.,0.,0.,0.]
var entry_wait=0.
var caption=""
var finished=false
var jumps=[]
var suspended={}
var trial_start=0
const ACTIONS=[KEY_SPACE, KEY_LEFT, KEY_RIGHT, KEY_S, KEY_ENTER, KEY_ESCAPE]
const CENTERS=[300.,515.,706.,883.,1100.,1314.]
const WIDTHS=[185.,195.,165.,155.,241.,151.]

func baseline():
	return 764 if room%4==3 else 835

func button_box(i):
	return Rect2(CENTERS[i]-WIDTHS[i]*.5,baseline()-18,WIDTHS[i],39)

func clock(tick):
	var seconds=tick/90
	return "%02d:%02d.%d"%[seconds/60,seconds%60,tick%90/9]

# Keep the live run intact. Position and health alone would lose moving
# platforms, timers, enemy actions, queued jumps and the random seed.
func suspend(app):
	suspended={"world":app.game,"origin":app.stage.origin,"rig":app.stage.heroine,
		"toast":app.toast_time,"age":app.age,"focus":app.focus_pause}
	app.stage.heroine=preload("res://code/courier_rig.gd").new()

func restore(app,to_list):
	active=false
	app.game=suspended.world
	app.stage.current=app.game
	app.stage.origin=suspended.origin
	app.stage.heroine=suspended.rig
	app.stage.paint()
	app.toast_time=suspended.toast
	app._set_state("pause")
	app.age=suspended.age
	app.focus_pause=suspended.focus
	suspended.clear()
	if to_list:
		app._open("guides",selected)
	else:
		app._open("pause")

func retry_trial(app):
	position=0
	finished=false
	current={}
	pressed.fill(0.)
	app.game=seek(reset_world(),trial_start)
	app._set_state("trial")
	app.sound.play("select")

func trial_step(app,dt):
	if app.game.result!="":
		return
	app.game.step(dt,app.controls())
	for event in app.game.messages:
		if event[0]=="sfx":
			app.sound.play(event[1],event[2],event[3])
	app.game.messages.clear()

static func encode(action):
	var bits=int(action.get("x",0))+1+3*(int(action.get("y",0))+1)
	for i in 4:
		if action.get(KEYS[i],false):
			bits|=16<<i
	return bits

static func decode(bits:int):
	var action={"x":bits%16%3-1,"y":bits%16/3-1}
	for i in 4:
		if bits & (16<<i):
			action[KEYS[i]]=true
	return action

static func key(where,difficulty):
	return "%d.%d"%[where,difficulty]

func choices(where,difficulty):
	if library.is_empty():
		library=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	room=where
	mode=difficulty
	var names=[]
	for option in library.get(key(room,mode),[]):
		names.append(option.title)
	return names

func load_clip(index):
	var entry=library[key(room,mode)][index]
	selected=index
	caption=entry.title
	clip.clear()
	jumps.clear()
	for token in entry.tape:
		var bits=int(token)%256
		if bits&16 and (clip.is_empty() or not (clip[-1]&16)):
			jumps.append(clip.size())
		for j in int(token)/256:
			clip.append(bits)
	# A pickup can trigger just before the landing. Let the player see
	# the descent and the pickup burst before the walkthrough pauses.
	if index>0:
		for i in 40:
			clip.append(4)
	current={}
	position=0
	half=false
	paused=false
	odd=false
	active=true
	finished=false
	pressed.fill(0.)
	entry_wait=.52

func reset_world():
	var w=Journey.new()
	w.start(room,mode)
	return w

func advance(w):
	if position>=clip.size():
		return
	current=decode(clip[position])
	for j in KEYS.size():
		pressed[j]=.16 if current.get(KEYS[j],false) else maxf(0.,pressed[j]-TICK)
	w.step(TICK,current)
	position+=1
	if position>=clip.size():
		finished=true
		paused=true

func step(w,sound,dt):
	entry_wait-=dt
	if entry_wait>0 or paused:
		return
	odd=not odd
	if odd and half:
		return
	advance(w)
	for msg in w.messages:
		if msg[0]=="sfx":
			sound.play(msg[1],msg[2],msg[3])
	w.messages.clear()

func seek(w,tick):
	tick=clampi(tick,0,clip.size())
	entry_wait=0.
	if tick<position:
		w=reset_world()
		position=0
		pressed.fill(0.)
		finished=false
		current={}
	while position<tick:
		advance(w)
		w.messages.clear()
	return w

