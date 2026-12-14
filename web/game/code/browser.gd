extends "res://code/main.gd"

# Browser I/O stops at scene boundaries. The desktop controller still owns
# all input, simulation ticks, stage transitions, menus, and save rules.
const Record = preload("res://code/album.gd")
const PROLOGUE = ["art-tocsin","art-drowned","art-post"]
const CREDITS = ["art-shore","song-shore"]
const CORE = ["art-cover","art-relics","song-vespers","song-rain"]
var browser
var busy := false
var retry_action: Callable
var needed: Array = []
var mounted := {}
var stage_files := {}
var last_fullscreen := false
var was_away := false
var caption_state := ""

func _ready():
	if OS.has_feature("web"):
		browser=JavaScriptBridge.get_interface("Mournwick")
	super()
	if browser:
		browser.started()
		_warm(_room_files(save.data.room) if save.data.started else PROLOGUE)

func _room_files(n:int):
	if not stage_files.has(n):
		# Use the same asset choices as Stage.prepare. This temporary world
		# has its own seeded RNG. It is never rendered or committed as a save.
		var sample=Journey.new()
		sample.start(n,save.data.difficulty,save.data.letters,0,save.data.ashes)
		var keys=[]
		for art in Stage.assets_for(sample):
			if "art-"+art not in keys:
				keys.append("art-"+art)
		var ch=n/4
		var track=Book.REGIONS[ch][5]
		if sample.arena:
			track=["undertow","antler","sounding","fire","rosette","escapement","pinion","regent"][ch]
			keys.append("art-"+Book.KEEPSAKES[ch])
		keys.append("song-"+track)
		keys.append("song-"+["rain","air","vault","furnace","vault","vault","air","air"][ch])
		if n==LIMIT-1:
			keys.append_array(CREDITS)
		stage_files[n]=keys
	return stage_files[n]

func _warm(files):
	if browser:
		browser.warm(JSON.stringify(files))

func _mount(files):
	for name in files:
		if mounted.has(name):
			continue
		if not ProjectSettings.load_resource_pack("/packs/"+name+".pck",false):
			browser.failedPack(name)
			return false
		mounted[name]=true
	return true

# All callers resume at the boundary that requested the data. A failed
# download can be retried there without recreating a level or losing health.
func _wait_for(files, caption, resume:Callable) -> bool:
	if not browser:
		return false
	if busy:
		return true
	var missing=[]
	for key in files:
		if key not in CORE and not mounted.has(key) and key not in missing:
			missing.append(key)
	if missing.is_empty():
		return false
	var json=JSON.stringify(missing)
	if browser.available(json) and _mount(missing):
		return false
	retry_action=resume
	needed=missing
	busy=true
	browser.requireFiles(json,caption)
	return true

func _enter(n:int, resume:int=0):
	if browser and _wait_for(_room_files(n),Book.title(n),_enter.bind(n,resume)):
		return
	super(n,resume)
	if browser:
		var next=n+(4 if vigil else 1)
		if next<LIMIT and not practice():
			_warm(_room_files(next))
		elif n==LIMIT-1:
			_warm(_ending_files())

func _open(name,index=0):
	if browser and name=="chapters":
		if _wait_for(["art-atlas"],"Mournwick",_open.bind(name,index)):
			return
	if browser and name=="routes":
		var files=[]
		for i in 4:
			files.append("art-"+Book.backdrop(chapter_choice*4+i))
		if _wait_for(files,Book.REGIONS[chapter_choice][0],_open.bind(name,index)):
			return
	super(name,index)
	if browser and name=="routes":
		_warm(_room_files(chapter_choice*4+mini(focus,3)))

func _new_story():
	if _wait_for(PROLOGUE,"Mournwick",_new_story):
		return
	super()
	if browser:
		_warm(_room_files(0))

func _ending_files():
	var extra=["art-steps","art-summer"] if save.data.letters==255 else ["art-lastferry","art-whistle"]
	return CREDITS+["art-unbarred"]+extra

func _epilogue():
	if _wait_for(_ending_files(),"Mournwick",_epilogue):
		return
	super()

func _activate(direction=0):
	if browser:
		var again=_activate.bind(direction)
		if state=="intro" and page==Book.OPENING.size()-1:
			if _wait_for(_room_files(0),Book.title(0),again):
				return
		if state in ["title","pause"] and not menu.is_empty() and direction==0:
			if menu[focus]=="Credits" and _wait_for(CREDITS,"Mournwick",again):
				return
			if panel=="guides" and menu[focus]!="Back":
				if _wait_for(_room_files(guide.room),Book.title(guide.room),again):
					return
	super(direction)

func wait_track(index:int):
	if not browser:
		return false
	var entry=Record.SIDES[posmod(index,Record.SIDES.size())]
	return _wait_for(["art-"+entry[2],"song-"+entry[0]],entry[1],album.select_track.bind(index))

func _input(event):
	if not busy:
		super(event)

func _physics_process(dt):
	if busy:
		return
	if browser:
		var interruption=browser.focusState(FOCUS_GRACE*1000.)
		# Only one source of timing on the web. Feed the measured duration
		# into the normal focus handling in main.gd, including walkthroughs.
		focus_wait=-1.0
		if interruption and save.options.auto_pause and state in ["play","watch","trial"]:
			if not was_away:
				pending.clear()
			was_away=true
			if interruption==1:
				return
			focus_wait=FOCUS_GRACE
		else:
			was_away=false
	super(dt)

func _process(dt):
	if browser:
		if busy:
			if not browser.readyToMount:
				return
			if not _mount(needed):
				return
			busy=false
			needed=[]
			var resume=retry_action
			retry_action=Callable()
			browser.loaded()
			resume.call()
			if busy:
				return
		var fullscreen_now=browser.isFull
		if fullscreen_now!=last_fullscreen:
			last_fullscreen=fullscreen_now
			save.options.fullscreen=fullscreen_now
		var view=state
		if state in ["title","pause"]:
			view=panel
		var headline=""
		if state=="music" and album.slot>=0:
			headline=Record.SIDES[album.slot][1]
		elif state in ["play","pause","dead","watch","trial","passage","clear"] and game!=null:
			headline=game.Hollows.NAMES[game.secret_id] if game.hidden_room else Book.title(game.index)
		elif state=="title" and panel=="routes":
			headline=Book.REGIONS[chapter_choice][0]
		var signature=view+headline
		if caption_state!=signature:
			caption_state=signature
			browser.describe(view,headline)
	super(dt)

func _apply_settings():
	if not browser:
		super()
		return
	motion=1.0 if save.options.motion else 0.0
	sound.set_mix(save.options)
	# Web browsers require an explicit gesture to enter fullscreen.
	if ticks==0:
		save.options.fullscreen=browser.isFull
	elif save.options.fullscreen!=browser.isFull:
		browser.setFull(save.options.fullscreen)


