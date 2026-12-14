extends Node

const Journey = preload("res://code/journey.gd")
const Stage = preload("res://code/stage.gd")
const Hud = preload("res://code/hud.gd")
const Book = preload("res://code/chronicle.gd")
const Sound = preload("res://code/sound.gd")
const Profile = preload("res://code/profile.gd")
const LIMIT = 32
const BUILD = "014"
const SETTINGS = ["music","fx","ambience","motion","hints","fullscreen","auto_pause"]
const FOCUS_GRACE=0.55
var focus_wait=-1.0
var focus_pause=false
const DIFFICULTIES = ["Pilgrim","Courier","Penitent"]
var save = Profile.new()
var game
var road
var stage
var hud
var sound
var album
var guide=preload("res://code/guide.gd").new()
var motion = 1.0
var state = "title"
var age = 0.0
var elapsed = 0.0
var toast = ""
var toast_time = 0.0
var pad = -1
var pad_mode = false
var last_axis = Vector2i.ZERO
var capture = ""
var ticks = 0
var panel = "title"
var parent_panel = "title"
var focus = 0
var page = 0
var menu = []
var chosen = 1
var letter_from = ""
var is_capture = false
var targets = []
var last_mouse=Vector2.ZERO
var checkpoint_flash = 0.0
var pending = {}
var last_active = ""
var hidden_hud=false
var chapter_choice=0
var tales=[]
var vigil=false
var vigil_seconds=0.0
var vigil_hp=0
var vigil_kills=0
var vigil_best=false
var profile_before_practice
var practice_midpoint=-1
var binding_col=0
var binding_from="options"
var listening=false
var binding_prompt=""

func practice() -> bool:
	return profile_before_practice!=null

func _practice_select():
	if practice() or state!="title" or panel!="title":
		return
	profile_before_practice=save
	save=Profile.new()
	save.writable=false
	save.options=profile_before_practice.options.duplicate()
	save.bindings.codes=profile_before_practice.bindings.codes.duplicate(true)
	save.bindings.reindex()
	save.data.unlocked=LIMIT-1
	save.data.difficulty=profile_before_practice.data.difficulty
	_open("chapters")
	sound.play("select")

func _ready():
	get_tree().auto_accept_quit=false
	var room=-1
	var preview=""
	for arg in OS.get_cmdline_user_args():
		if arg=="--verify" and DisplayServer.get_name()=="headless":
			capture="@verify"
		if arg.begins_with("--capture="):
			capture = arg.get_slice("=",1)
		if arg.begins_with("--room="):
			room=int(arg.get_slice("=",1))
		if arg.begins_with("--preview="):
			preview=arg.get_slice("=",1)
	is_capture=capture!=""
	if is_capture:
		save.writable=false
	else:
		save.read_from_disk()
		# The previous test build ended immediately after this guardian.
		var d=save.data
		if d.room%4==3 and d.room+1<LIMIT and d.room==d.unlocked and d["clear"] & (1<<(d.room/4)):
			d.room+=1
			d.unlocked=d.room
			d.rest=0
	stage = Stage.new()
	hud = Hud.new()
	sound = Sound.new()
	add_child(stage)
	add_child(hud)
	add_child(sound)
	album=preload("res://code/album.gd").new()
	add_child(album)
	_apply_settings()
	_refresh_pad()
	Input.joy_connection_changed.connect(func(_d,_c):_refresh_pad())
	_title()
	if is_capture:
		if room>=0:
			_enter(mini(LIMIT-1,room))
		if preview!="":
			_preview(preview)
		checkpoint_flash=0
		age=1.75

func _preview(which):
	if which in ["guides","watch"]:
		_practice_select()
		chapter_choice=3
		_open("routes")
		_watch_list()
		if which=="watch":
			focus=1
			_activate()
			game=guide.seek(game,guide.clip.size()-61)
			guide.paused=true
	elif which in ["options","controls","difficulty","letters","chapters","bindings"]:
		_open(which)
	elif which=="music":
		album.begin()
		album.select_track(12)
		album.age=2.
	elif which in ["map","routes","practice","midpoint"]:
		if which in ["practice","midpoint"]:
			_practice_select()
		else:
			save.data.started=true
			save.data.unlocked=31
			save.data.letters=21
			save.data["clear"]=31
		chapter_choice=4
		if which in ["map","practice"]:
			_open("chapters",4)
		else:
			_open("routes",3)
	elif which=="postgame":
		save.data.finished=true
		save.data.at_ending=true
		save.data.started=true
		save.data.unlocked=31
		save.data.room=31
		_open("title")
	elif which.begins_with("intro"):
		page=clampi(int(which.trim_prefix("intro")),0,3)
		_set_state("intro")
	elif which.begins_with("ending") or which.begins_with("ferry") or which in ["end","credits","vigil_done"]:
		save.data.letters=3 if which.begins_with("ferry") else 255
		save.data.seconds=3314.1
		save.data.kills=123
		_epilogue()
		if which.begins_with("ending") or which.begins_with("ferry"):
			page=clampi(int(which.right(1)),0,3)
		else:
			_set_state(which)
	elif game!=null:
		match which:
			"spellbook","font","crypt","arch","ward","wisp","stars","winter","mend","rose":
				var m = game.magic
				if which == "arch":
					game.revealed = true
					game.p = game.rune - Vector2(91,0)
				elif which in ["crypt","font"]:
					_cross_arch()
					if which == "font":
						game.p = Vector2(game.pads[-1].x+34,game.pads[-1].y)
						game.foot = game.pads[-1].id
				elif which == "spellbook":
					m.xp = 180
					m.secrets = 1
					_pause()
					_open("spellbook",2)
				else:
					m.xp = 655
					m.secrets = 15
					m.mana = m.capacity()
					m.selected = ["wisp","mend","ward","stars","winter","rose"].find(which)
					game.p.x = 729
					game.hp -= 2
					for i in 20:
						game.step(1./90,{"cast":true})
			"peal":
				game.p=Vector2(788,game.pads[0].y)
				game.charge=5
				for i in 21:
					game.step(1./90,{"pulse":true})
			"gill","folio","scarab","gargoyle":
				for creature in game.actors:
					if creature.kind!=which:
						continue
					var f=game.pads[creature.pad]
					game.foot=f.id
					game.p=Vector2(maxf(f.x+28,creature.p.x-421),f.y)
					for i in {"gill":105,"folio":91,"scarab":64,"gargoyle":81}[which]:
						game.step(1./90,{})
					print(which," ",creature.state," ",creature.p)
					break
			"surge":
				game.p.x=game.pads[0].w-96
				game.chase=game.p.x-185
				game.time=21.8
				game._step_hazards(0)
			"passage":
				_set_state("passage")
			"hazard":
				var h=game.hazards[0]
				game.time=2.52-h.clock
				game.p=Vector2(h.p.x-275,h.p.y)
				game._step_hazards(0.0)
			"gate":
				var gate=game.locks[0]
				game.p=Vector2(gate.p.x-763,gate.p.y)
				game._resolve_locks()
			"pause":
				_pause()
			"lessons","trial","trial_return":
				_pause()
				_watch_list()
				if which!="lessons":
					focus=1 if game.index==12 else 0
					_activate()
					game=guide.seek(game,mini(guide.clip.size()-61,guide.clip.size()*3/4))
					var press=InputEventKey.new()
					press.keycode=KEY_ENTER
					press.pressed=true
					_watch_input(press)
					if which=="trial_return":
						guide.restore(self,false)
			"unfocused":
				_pause(true)
			"letter":
				page=game.chapter
				_set_state("letter")
			"second","sigil","alert","return":
				if game.arena:
					game.p.x=510.0
					var b=game.boss
					b.hp=int(b.max/2)
					for i in {"alert":202,"sigil":255,"second":327,"return":370}[which]:
						game.step(1.0/90,{})
			"fight","hook","running","air","boss","exit":
				var destiny={"fight":823,"hook":1180,"running":554,"air":1445,"boss":365,"exit":game.width-294}
				game.p.x=destiny[which]
				if which=="fight":
					game.strike=0.15
					game.aim=Vector2.RIGHT
				if which=="running":
					game.v.x=397
					game.run_clock=3.3
				if which=="hook" or which=="air":
					game.foot=-1
					game.p.y-=166
					if which=="hook":
						game.hook=0
				if which=="boss" and game.arena:
					for i in 248:
						game.step(1.0/90,{})
			_:
				if which.is_valid_int():
					var f=game.pads[clampi(int(which),0,game.pads.size()-1)]
					game.p=Vector2(f.x+f.w/2,f.y)
					game.foot=f.id

func _refresh_pad():
	var pads=Input.get_connected_joypads()
	pad=-1 if pads.is_empty() else pads[0]

func _title():
	road = null
	practice_midpoint=-1
	guide.active=false
	if practice():
		save=profile_before_practice
		profile_before_practice=null
		_apply_settings()
	game=null
	vigil=false
	stage.hide()
	_set_state("title")
	_open("title")
	sound.change("music","vespers")
	sound.change("ambience","rain")

func _enter(n: int, resume: int = 0):
	road = null
	n=clampi(n,0,LIMIT-1)
	if not vigil:
		save.data.at_ending=false
	var previous = game
	game=Journey.new()
	game.magic.restore(save.data)
	game.magic.earning = not vigil
	if previous and previous.result=="clear":
		if vigil and n>3:
			game.magic.selected = previous.magic.selected
		elif previous.magic.notice_time > 0 and not previous.arena:
			# A last-second kill can teach a spell on the way through the gate.
			game.magic.notice = previous.magic.notice
			game.magic.notice_time = previous.magic.notice_time
			game.magic.mana_bonus = previous.magic.mana_bonus
	if practice() and n==practice_midpoint and n%4!=3:
		resume=999
	game.start(n,save.data.difficulty,save.data.letters,resume,save.data.ashes)
	if practice() and n==practice_midpoint and game.arena:
		game.boss.hp=int(game.boss.max/2)
		game.boss.state="idle"
		game.boss.timer=0.0
		game.boss.clock=2.81
		game.time=2.81
	if vigil and vigil_hp>0:
		game.hp=mini(game.max_hp,vigil_hp)
	stage.prepare(game)
	stage.show()
	_set_state("play")
	toast_time=0.0
	sound.route(game)
	_store_game()

func _cross_arch():
	# Suspend the whole route. Gates, patrols, projectiles and moving floors
	# resume on the same tick. Only the courier's resources travel with her.
	if game.hidden_room:
		road.hp = game.hp
		road.charge = game.charge
		road.ashes = game.ashes
		road.inv = maxf(road.inv, 0.8)
		game = road
		road = null
	else:
		road = game
		game = Journey.new()
		game.magic = road.magic
		game.start(road.index, road.difficulty, road.letters, 0, road.ashes, true)
		game.charge = road.charge
		game.hp = road.hp
	game.previous = {"enter":true}
	game.v = Vector2.ZERO
	game.buffer = 0
	game.shake = 0
	game.wave(game.center(), game.MINT, 160, 0.55)
	toast_time = 0
	sound.play("link")

func _set_state(to: String):
	if state=="passage" and to!="passage":
		sound.fade_keepsake()
	state=to
	if to=="passage":
		sound.keepsake(game.chapter)
	focus_wait=-1.0
	if to=="play":
		focus_pause=false
	age=0
	targets=[]
	pending.clear()
	Input.mouse_mode=Input.MOUSE_MODE_HIDDEN if to in ["play","clear","trial"] else Input.MOUSE_MODE_VISIBLE
	sound.damped=to in ["pause","letter","dead"]

func _store_game():
	if game==null or vigil or not guide.suspended.is_empty():
		return
	save.data.room=game.index
	save.data.rest=road.rest_pad if game.hidden_room else game.rest_pad
	save.data.xp=game.magic.xp
	save.data.secrets=game.magic.secrets
	save.data.spell=game.magic.selected
	save.data.letters=game.letters
	save.data.ashes=game.ashes
	save.data.unlocked=maxi(save.data.unlocked,game.index)
	save.data.started=true
	save.data.best=maxi(save.data.best,game.top_chain)
	save.save()
	checkpoint_flash=1.37

func _apply_settings():
	motion=1.0 if save.options.motion else 0.0
	sound.set_mix(save.options)
	if not is_capture and DisplayServer.get_name()!="headless":
		var want=DisplayServer.WINDOW_MODE_FULLSCREEN if save.options.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode()!=want:
			DisplayServer.window_set_mode(want)

func _pause(from_focus=false):
	focus_pause=from_focus
	print("Pause ", "focus lost" if from_focus else "manual", "  stage ",game.index+1,"  ",formatted_time(game.time))
	_set_state("pause")
	_store_game()
	_open("pause")

func _open(name,index=0):
	if name=="bindings":
		binding_from=panel if panel in ["options","controls"] else "options"
		listening=false
		binding_prompt=""
		binding_col=0
	panel=name
	targets=[]
	match name:
		"title":
			menu=["Begin","How to play","Music room","Options","Quit"]
			if save.data.started:
				menu=["Continue","New journey","Chapter select","Letters","How to play","Music room","Options","Quit"]
				if save.data.finished:
					menu=["Continue","Chapter select","The Vigil","Letters","New journey","How to play","Music room","Options","Credits","Quit"]
					if save.data.at_ending:
						menu[0]="The ending"
		"pause":
			menu=["Resume","Return to bell","Walkthroughs","Spellbook","Letters","How to play","Options","Main menu"]
			if vigil:
				menu[1]="Restart the Vigil"
			if practice():
				menu.insert(2,"Choose practice stage")
			if game.hidden_room:
				menu[menu.find("Walkthroughs")] = "Leave hidden room"
		"spellbook":
			menu = game.magic.SPELLS.map(func(s): return s.title)
			menu.append("Back")
		"options":
			menu=["Music","Effects","Ambience","Camera shake & flashes","Guidance","Fullscreen","Pause on focus loss","Custom controls","Back"]
		"controls":
			menu=["Custom controls","Back"]
		"bindings":
			menu=save.bindings.LABELS.duplicate()
			menu.append_array(["Restore defaults","Back"])
		"difficulty":
			menu=["Pilgrim","Courier","Penitent","Back"]
		"confirm":
			menu=["Keep current journey","Start over"]
		"chapters":
			menu=[]
			for j in mini(8,save.data.unlocked/4+1):
				if j*4<LIMIT:
					menu.append(Book.NUMERALS[j]+"    "+Book.REGIONS[j][0])
			menu.append("Back")
		"routes":
			menu=[]
			for j in 4:
				var route=chapter_choice*4+j
				if route<=save.data.unlocked:
					menu.append(Book.title(route))
			menu.append("Back")
		"guides":
			menu=guide.choices(guide.room,save.data.difficulty)
			menu.append("Back")
		"vigil":
			menu=["Begin the Vigil","Back"]
		"letters":
			menu=[]
			for j in 8:
				menu.append(Book.LETTER_TITLES[j] if save.data.letters & (1<<j) else "—")
			menu.append("Back")
	focus=clampi(index,0,menu.size()-1)

func _back():
	if state=="epilogue":
		_set_state("end")
		return
	if state=="passage":
		_advance()
		return
	if state=="letter":
		_set_state(letter_from if letter_from!="" else "play")
		if state in ["title","pause"]:
			_open("letters",page)
		letter_from=""
		return
	if state=="intro":
		_begin()
		return
	if state in ["dead","end","credits","vigil_done"]:
		_title()
		return
	if state=="play":
		_pause()
		return
	if state not in ["title","pause"]:
		return
	match panel:
		"title": _open("title",menu.size()-1)
		"pause": _set_state("play")
		"bindings":
			_open(binding_from)
			focus=maxi(0,menu.find("Custom controls"))
		"chapters":
			if practice():
				_title()
			else:
				_open("title")
				focus=maxi(0,menu.find("Chapter select"))
		"confirm": _open("difficulty",chosen)
		"routes": _open("chapters",chapter_choice)
		"guides":
			if state=="pause":
				_open("pause")
				focus=menu.find("Walkthroughs")
			else:
				_open("routes",guide.room%4)
		_:
			var old = panel
			_open(state)
			var key={"controls":"How to play","options":"Options","chapters":"Chapter select","letters":"Letters","vigil":"The Vigil","spellbook":"Spellbook"}.get(old,"")
			focus=maxi(0,menu.find(key))

func _begin():
	save.reset(chosen)
	_enter(0)

func _new_story():
	page=0
	_set_state("intro")
	sound.play("tower")

func _activate(direction=0):
	if state=="passage":
		_advance()
		return
	if state=="intro":
		page+=1
		age=0
		if page>=Book.OPENING.size():
			_begin()
		else:
			sound.play("hover")
		return
	if state=="epilogue":
		page+=1
		age=0
		if page>=tales.size():
			_set_state("end")
		elif page==2:
			sound.play("sen",.34,-3.)
		else:
			sound.play("hover")
		return
	if state=="letter":
		_back()
		return
	if state=="dead":
		if age>0.42:
			_retry()
		return
	if state=="end":
		_set_state("credits")
		return
	if state in ["credits","vigil_done"]:
		_title()
		return
	if state not in ["title","pause"] or menu.is_empty():
		return
	var item=menu[focus]
	if panel=="bindings" and focus<save.bindings.ACTIONS.size():
		if direction:
			binding_col=posmod(binding_col+direction,save.bindings.COLUMNS.size())
		else:
			listening=true
		binding_prompt=""
		sound.play("hover")
		return
	if practice() and panel in ["routes","chapters"] and direction!=0:
		save.data.difficulty=posmod(save.data.difficulty+direction,DIFFICULTIES.size())
		sound.play("hover")
		return
	if panel=="options" and focus<SETTINGS.size():
		var k=SETTINGS[focus]
		if focus<=2:
			save.options[k]=clampi(save.options[k]+(direction if direction else 1)*10,0,100)
		else:
			save.options[k]=not save.options[k]
		_apply_settings()
		save.save()
		sound.play("hover")
		return
	if direction!=0:
		return
	sound.play("select")
	if item=="Back":
		_back()
		return
	match panel:
		"spellbook":
			if game.magic.learned(focus):
				game.magic.selected = focus
				game.magic.feedback_time = 0
				_store_game()
				_set_state("play")
			else:
				sound.play("empty")
		"bindings":
			if item=="Restore defaults":
				save.bindings.defaults()
				save.save()
				binding_prompt="Default controls restored."
		"chapters":
			chapter_choice=focus
			_open("routes")
		"routes":
			practice_midpoint=-1
			_enter(chapter_choice*4+focus)
		"guides":
			if state=="pause":
				guide.suspend(self)
			else:
				practice_midpoint=-1
			guide.load_clip(focus)
			game=guide.reset_world()
			stage.prepare(game)
			stage.show()
			_set_state("watch")
			toast_time=0.
			sound.route(game)
		"vigil":
			_begin_vigil()
		"letters":
			if item!="—":
				letter_from=state
				page=focus
				_set_state("letter")
			else:
				sound.play("empty")
		"difficulty":
			chosen=focus
			if save.data.started:
				_open("confirm")
			else:
				_new_story()
		"confirm":
			if focus==0:
				_open("title")
			else:
				_new_story()
		_:
			match item:
				"Continue": _enter(save.data.room,save.data.rest)
				"The ending": _epilogue()
				"The Vigil": _open("vigil")
				"Credits":
					_set_state("credits")
					sound.change("music","shore")
				"New journey","Begin": _open("difficulty",1)
				"Chapter select": _open("chapters")
				"How to play": _open("controls")
				"Walkthroughs": _watch_list()
				"Spellbook": _open("spellbook",game.magic.selected)
				"Leave hidden room":
					_cross_arch()
					_set_state("play")
				"Letters": _open("letters")
				"Options": _open("options")
				"Music room": album.begin()
				"Custom controls": _open("bindings")
				"Choose practice stage":
					var where=game.index
					road=null
					game=null
					stage.hide()
					_set_state("title")
					sound.change("music","vespers")
					sound.change("ambience","rain")
					chapter_choice=where/4
					_open("routes",where%4)
				"Quit": _close()
				"Resume": _set_state("play")
				"Return to bell","Restart the Vigil": _retry()
				"Main menu": _title()

func _navigate(d):
	if state not in ["title","pause"]:
		return
	focus=posmod(focus+d,menu.size())
	binding_prompt=""
	sound.play("hover")

func _bind_event(e):
	if not ((e is InputEventKey or e is InputEventJoypadButton) and e.is_pressed() and not e.is_echo()):
		return
	var keyboard=e is InputEventKey
	if keyboard and e.keycode==KEY_ESCAPE:
		listening=false
		binding_prompt=""
		sound.play("hover")
		return
	var keycode=(e.physical_keycode if e.physical_keycode else e.keycode) if keyboard else e.button_index
	if keyboard and e.keycode in [KEY_DELETE,KEY_BACKSPACE] and binding_col not in [0,3]:
		keycode=-1
	elif keyboard!=(binding_col<3):
		binding_prompt="Use a keyboard key." if binding_col<3 else "Press a controller button."
		return
	binding_prompt=save.bindings.assign(focus,binding_col,keycode)
	if binding_prompt=="":
		listening=false
		save.save()
		sound.play("select")
	else:
		sound.play("empty")

func _can_adjust():
	return panel in ["options","bindings"] or (practice() and panel in ["chapters","routes"])

func _practice_from_half():
	if not practice() or panel!="routes" or focus>=4 or state!="title":
		return
	practice_midpoint=chapter_choice*4+focus
	sound.play("select")
	_enter(practice_midpoint)

func _watch_list():
	if state=="pause" and panel=="pause":
		if game.hidden_room:
			return
		guide.room=game.index
	elif practice() and state=="title" and panel=="routes" and focus<4:
		guide.room=chapter_choice*4+focus
	else:
		return
	_open("guides")
	sound.play("select")

func _watch_input(e):
	if not (e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton) or not e.is_pressed() or e.is_echo():
		return
	var code=e.keycode if e is InputEventKey else -1
	var b=e.button_index if e is InputEventJoypadButton else -1
	pad_mode=b>=0
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_RIGHT:
			code=KEY_ESCAPE
		elif e.button_index==MOUSE_BUTTON_LEFT:
			if Rect2(216,guide.baseline()-57,1168,38).has_point(e.position):
				game=guide.seek(game,roundi(guide.clip.size()*(e.position.x-231)/1138.))
				stage.current=null
			else:
				for i in guide.ACTIONS.size():
					if guide.button_box(i).has_point(e.position):
						code=guide.ACTIONS[i]
	if code==KEY_ESCAPE or b==JOY_BUTTON_B:
		if not guide.suspended.is_empty():
			guide.restore(self,true)
			return
		guide.active=false
		stage.hide()
		game=null
		_set_state("title")
		_open("guides",guide.selected)
		sound.change("music","vespers")
		sound.change("ambience","rain")
		return
	if code in [KEY_ENTER,KEY_KP_ENTER] or b==JOY_BUTTON_A:
		if guide.finished or game.result!="" or (game.arena and game.boss.hp<=0):
			game=guide.seek(game,maxi(0,guide.position-405))
		guide.active=false
		if not guide.suspended.is_empty():
			guide.trial_start=guide.position
			_set_state("trial")
			sound.play("select")
			return
		_set_state("play")
		_store_game()
		sound.play("select")
		return
	if code in [KEY_SPACE,KEY_P] or b in [JOY_BUTTON_X,JOY_BUTTON_START]:
		if guide.finished:
			game=guide.seek(game,0)
		guide.paused=not guide.paused
	if code in [KEY_LEFT,KEY_RIGHT] or b in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
		var step=-270 if code==KEY_LEFT or b in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_DPAD_LEFT] else 270
		game=guide.seek(game,guide.position+step)
		stage.current=null
	if code==KEY_R or b==JOY_BUTTON_BACK:
		game=guide.seek(game,0)
		guide.paused=false
	if code in [KEY_COMMA,KEY_PERIOD]:
		guide.paused=true
		game=guide.seek(game,guide.position+(-1 if code==KEY_COMMA else 1))
	if code in [KEY_S,KEY_DOWN] or b==JOY_BUTTON_Y:
		guide.half=not guide.half
	sound.damped=guide.paused

func _input(e):
	if is_capture:
		return
	if listening:
		_bind_event(e)
		return
	if state=="music" and not (e is InputEventKey and (e.keycode==KEY_F11 or (e.keycode==KEY_ENTER and e.alt_pressed))):
		album.handle(e)
		return
	if state=="watch" and not (e is InputEventKey and (e.keycode==KEY_F11 or (e.keycode==KEY_ENTER and e.alt_pressed))):
		_watch_input(e)
		return
	if e is InputEventMouse:
		if state in ["title","pause"]:
			for target in targets:
				if target[0].has_point(e.position):
					if focus!=target[1]:
						focus=target[1]
						binding_prompt=""
						sound.play("hover")
					if panel=="bindings" and target[2]>=0:
						binding_col=target[2]
					if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
						if panel=="routes" and target[2]==2:
							_practice_from_half()
						elif panel=="routes" and target[2]==3:
							_watch_list()
						else:
							_activate(0 if panel=="bindings" else target[2])
					break
		elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and state in ["dead","intro","epilogue","end","credits","vigil_done","letter","passage"]:
			_activate()
		return
	if e is InputEventJoypadButton:
		pad_mode=true
		pad=e.device
	elif e is InputEventKey:
		pad_mode=false
	else:
		return
	if not e.is_pressed() or e.is_echo():
		return
	var code=e.keycode if e is InputEventKey else -1
	var button=e.button_index if e is InputEventJoypadButton else -1
	if (state=="title" or (state=="pause" and panel=="pause")) and (code==KEY_F4 or button==JOY_BUTTON_X):
		_watch_list()
		return
	if state=="title" and (code==KEY_F2 or button==JOY_BUTTON_BACK):
		_practice_select()
		return
	if code==KEY_F3 or (button==JOY_BUTTON_Y and state=="title"):
		_practice_from_half()
		return
	if code==KEY_F11 or (code==KEY_ENTER and e.alt_pressed):
		save.options.fullscreen=not save.options.fullscreen
		_apply_settings()
		save.save()
		return
	if state in ["play","trial","dead"]:
		var action=""
		if code!=-1:
			action=save.bindings.keyboard.get(e.physical_keycode if e.physical_keycode else code,"")
		elif button!=-1:
			action=save.bindings.buttons.get(button,"")
		if state=="trial":
			if code==KEY_ESCAPE or action=="pause":
				guide.restore(self,false)
			elif action=="retry":
				guide.retry_trial(self)
			elif action in ["jump","attack","dash","pulse","cast","cycle"]:
				pending[action]=true
			return
		if action=="retry" and (state=="play" or age>.42):
			_retry()
			return
		if state=="play":
			if code==KEY_ESCAPE or action=="pause":
				_pause()
			elif action in ["jump","attack","dash","pulse","cast","cycle"]:
				pending[action]=true
			elif action=="up":
				pending.enter=true
			return
	if code==KEY_ESCAPE or button==JOY_BUTTON_START or button==JOY_BUTTON_B or (code==KEY_P and panel=="pause"):
		_back()
		return
	if code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_Z] or button==JOY_BUTTON_A:
		_activate()
	elif code in [KEY_UP,KEY_W] or button==JOY_BUTTON_DPAD_UP:
		_navigate(-1)
	elif code in [KEY_DOWN,KEY_S] or button==JOY_BUTTON_DPAD_DOWN:
		_navigate(1)
	elif _can_adjust():
		if code in [KEY_LEFT,KEY_A] or button==JOY_BUTTON_DPAD_LEFT:
			_activate(-1)
		elif code in [KEY_RIGHT,KEY_D] or button==JOY_BUTTON_DPAD_RIGHT:
			_activate(1)

func controls():
	var ax=Input.get_joy_axis(pad,JOY_AXIS_LEFT_X) if pad>=0 else 0.0
	var ay=Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y) if pad>=0 else 0.0
	var keys=save.bindings
	var input={
		"x":int(keys.active(1,pad) or ax>.38) - int(keys.active(0,pad) or ax< -.38),
		"y":int(keys.active(3,pad) or ay>.38) - int(keys.active(2,pad) or ay< -.38),
		"jump":keys.active(4,pad),
		"attack":keys.active(5,pad),
		"dash":keys.active(6,pad),
		"pulse":keys.active(7,pad),
		"cast":keys.active(10,pad),
		"cycle":keys.active(11,pad),
		"enter":keys.active(2,pad) or ay < -0.55
	}
	if pad>=0:
		var aim=Vector2(Input.get_joy_axis(pad,JOY_AXIS_RIGHT_X),Input.get_joy_axis(pad,JOY_AXIS_RIGHT_Y))
		if aim.length_squared()>.38:
			input.direction=Vector2.RIGHT.rotated(snappedf(aim.angle(),PI/4.)).round()
			input.attack=true
			pad_mode=true
		elif absf(ax)>.38 or absf(ay)>.38:
			pad_mode=true
	input.merge(pending,true)
	pending.clear()
	return input

func _advance():
	if game.index+1>=LIMIT:
		_epilogue()
	else:
		_enter(game.index+1)

func _epilogue():
	stage.hide()
	tales=Book.ending(save.data.letters==255)
	page=0
	_set_state("epilogue")
	sound.change("music","shore")
	sound.change("ambience","air")
	sound.play("ebb",0.,-1.)

func _retry():
	if vigil:
		_begin_vigil()
	else:
		_store_game()
		_enter(game.index,save.data.rest)

func _begin_vigil():
	vigil=true
	vigil_seconds=0
	vigil_hp=0
	vigil_kills=0
	vigil_best=false
	checkpoint_flash=0
	_enter(3)

func _next_vigil():
	vigil_kills+=1
	if game.index<LIMIT-1:
		vigil_hp=game.hp+2
		_enter(game.index+4)
		return
	vigil_best=save.data.vigil_time<=0 or save.data.vigil_time>vigil_seconds
	if vigil_best:
		save.data.vigil_time=vigil_seconds
		save.save()
	stage.hide()
	_set_state("vigil_done")
	sound.change("music","shore")
	sound.change("ambience","air")

func formatted_time(seconds: float) -> String:
	var s=int(seconds)
	return "%02d:%02d:%02d"%[s/3600,(s/60)%60,s%60]

func _physics_process(dt):
	age+=dt
	elapsed+=dt
	if is_capture:
		return
	if pad>=0 and state in ["title","pause"] and not listening:
		var ax=Input.get_joy_axis(pad,JOY_AXIS_LEFT_X)
		var ay=Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y)
		var axes=Vector2i(signf(ax) if absf(ax)>0.58 else 0,signf(ay) if absf(ay)>0.58 else 0)
		if axes.y and not last_axis.y:
			_navigate(axes.y)
			pad_mode=true
		elif axes.x and not last_axis.x and _can_adjust():
			_activate(axes.x)
		last_axis=axes
	if state=="clear" and age>0.73:
		if vigil:
			_next_vigil()
		elif game.arena:
			_set_state("passage")
			sound.change("music","")
		else:
			_advance()
	if state=="trial":
		if focus_wait>=0.:
			focus_wait+=dt
			if focus_wait>=FOCUS_GRACE:
				guide.restore(self,false)
				focus_pause=true
			return
		guide.trial_step(self,dt)
		return
	if state=="watch":
		if focus_wait>=0:
			focus_wait+=dt
			if focus_wait>=FOCUS_GRACE:
				guide.paused=true
				sound.damped=true
			return
		guide.step(game,sound,dt)
		return
	if state!="play":
		return
	# Freeze the simulation immediately but only open the pause menu for a
	# sustained absence. Overlays and display-mode changes can steal a frame.
	if focus_wait>=0.0:
		focus_wait+=dt
		if focus_wait>=FOCUS_GRACE:
			_pause(true)
		return
	toast_time-=dt
	checkpoint_flash-=dt
	var before=game.kills
	if vigil:
		vigil_seconds+=dt
	else:
		save.data.seconds+=dt
	game.step(dt,controls())
	if not vigil:
		save.data.kills+=game.kills-before
	var events=game.messages
	for msg in events:
		match msg[0]:
			"sfx": sound.play(msg[1],msg[2],msg[3])
			"arch": _cross_arch()
			"save": _store_game()
			"letter":
				page=msg[1]
				letter_from="play"
				_store_game()
				_set_state("letter")
			"note":
				toast="Sanctuary  ·  health and mana restored" if msg[1]=="rested" else "The peal needs three sparks"
				toast_time=2.0
	events.clear()
	if game.result!="":
		if game.result=="dead":
			if not vigil:
				save.data.defeats+=1
			sound.play("lost")
		elif game.arena:
			sound.play("win")
			if not vigil:
				save.data["clear"] |= 1<<game.chapter
				if game.index==LIMIT-1:
					save.data.finished=true
					save.data.at_ending=true
		_store_game()
		if game.result=="clear" and game.index+1<LIMIT and not vigil:
			save.data.room=game.index+1
			save.data.rest=0
			save.data.unlocked=maxi(save.data.room,save.data.unlocked)
			save.save()
		_set_state(game.result)

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		_close()
	if what==NOTIFICATION_APPLICATION_FOCUS_IN:
		focus_wait=-1.0
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and state in ["play","watch","trial"] and not is_capture and is_node_ready():
		if save.options.auto_pause and focus_wait<0.0:
			focus_wait=0.0
			pending.clear()

func _close():
	if state=="play":
		_store_game()
	set_process(false)
	set_physics_process(false)
	sound.silence()
	await get_tree().create_timer(0.16).timeout
	get_tree().quit()

func _process(_dt):
	if state in ["play","watch","trial"] or ticks<3:
		stage.paint()
	hud.queue_redraw()
	ticks+=1
	if capture!="" and ticks==14:
		if capture=="@verify":
			var music=sound.layers.music[sound.active.music.voice]
			print("Verified ",BUILD,"  ",state," ",panel,"  ",sound.active.music.id,"  playing=",music.playing)
			_close()
			return
		await RenderingServer.frame_post_draw
		var img = get_viewport().get_texture().get_image()
		print("Capture ",img.get_size()," ",img.save_png(capture))
		print("Music active ",sound.active.music.id, "  ",sound.layers.music[sound.active.music.voice].playing)
		_close()




