extends "res://code/brush.gd"

# A continuous listening room, one piece for each district and its warden.
const SIDES = [
	["vespers","Vespers","cover","Main theme"],
	["mere","Road of Salt","mere","Widow’s Reach"],
	["undertow","Undertow","quay","The Ferryman"],
	["orchard","Pear Blossom","orchard","The Briar Court"],
	["antler","The Wild Hunt","heartwood","The Last Hart"],
	["archive","Names in the Water","archive","The Sunken Archive"],
	["sounding","Soundings","pool","Mother of Eels"],
	["forge","Cast in Bronze","forge","The Saintworks"],
	["fire","Nine Fires","wax","The Wax Giant"],
	["nave","Canticle","nave","The Painted Nave"],
	["rosette","Rosette","halo","Seraph of Glass"],
	["clock","The Maker of Hours","clock","The Clock Garden"],
	["escapement","Escapement","orrery_hall","The Astronomer"],
	["winter","Snow Falls Upward","winter","The Pale Ascent"],
	["pinion","Pinions","roost","Queen of Crows"],
	["eclipse","A Rope of Gold","rope","Crown of the Lake"],
	["regent","The Last Minute","eclipse","The Regent"],
	["shore","Another Summer","shore","Epilogue"]
]
var slot=-1
var player
var paused=false
var view_only=false
var last_time=0.
var age=0.
var previous=""
var current=""
var heights=PackedFloat32Array()
var analyzer
var meter=-1
var scrub=Rect2(115,711,1368,48)
const PREV=Rect2(1094,586,94,105)
const NEXT=Rect2(1394,586,94,105)
const SWITCH=Rect2(1206,577,165,123)
const LEAVE=Rect2(57,41,206,88)
const FULL_ART=Rect2(1238,37,286,92)

func _ready():
	super()
	hide()
	heights.resize(62)
	heights.fill(0.)

func begin():
	root.sound.listening_room=true
	meter=AudioServer.get_bus_effect_count(0)
	var effect=AudioEffectSpectrumAnalyzer.new()
	effect.fft_size=AudioEffectSpectrumAnalyzer.FFT_SIZE_1024
	AudioServer.add_bus_effect(0,effect)
	analyzer=AudioServer.get_bus_effect_instance(0,meter)
	view_only=false
	root._set_state("music")
	root.sound.change("ambience","")
	show()
	select_track(0)

func select_track(index: int):
	if root.has_method("wait_track") and root.wait_track(index):
		return
	if player:
		player.stream_paused=false
	slot=posmod(index,SIDES.size())
	var entry=SIDES[slot]
	if previous and previous!="cover" and previous!=current:
		textures.erase(previous)
	previous=current
	current=entry[2]
	tex(current)
	age=0.
	paused=false
	root.sound.change("music",entry[0])
	player=root.sound.layers.music[root.sound.active.music.voice]
	last_time=player.get_playback_position()
	queue_redraw()

func leave():
	root.sound.listening_room=false
	if player:
		player.stream_paused=false
	paused=false
	player=null
	analyzer=null
	if meter>=0:
		AudioServer.remove_bus_effect(0,meter)
		meter=-1
	for k in [previous,current]:
		if k!="" and k!="cover":
			textures.erase(k)
	previous=""
	current=""
	hide()
	root._title()
	root.focus=maxi(0,root.menu.find("Music room"))

func toggle():
	paused=not paused
	player.stream_paused=paused

func seek_to(fraction):
	var seconds=clampf(fraction,0,.999)*player.stream.get_length()
	player.seek(seconds)
	last_time=seconds

func handle(e):
	if e is InputEventMouseButton and e.pressed:
		var p=e.position
		if e.button_index==MOUSE_BUTTON_RIGHT:
			leave()
		elif e.button_index==MOUSE_BUTTON_LEFT:
			if view_only or FULL_ART.has_point(p):
				view_only=not view_only
				Input.mouse_mode=Input.MOUSE_MODE_HIDDEN if view_only else Input.MOUSE_MODE_VISIBLE
			elif LEAVE.has_point(p):
				leave()
			elif PREV.has_point(p):
				select_track(slot-1)
			elif NEXT.has_point(p):
				select_track(slot+1)
			elif SWITCH.has_point(p):
				toggle()
			elif scrub.has_point(p):
				seek_to((p.x-scrub.position.x)/scrub.size.x)
		return
	if not (e is InputEventKey or e is InputEventJoypadButton) or not e.is_pressed() or e.is_echo():
		return
	var k=e.keycode if e is InputEventKey else -1
	var b=e.button_index if e is InputEventJoypadButton else -1
	root.pad_mode=(b!=-1)
	if k==KEY_ESCAPE or b==JOY_BUTTON_B:
		if view_only:
			view_only=false
		else:
			leave()
	elif k in [KEY_LEFT,KEY_A] or b in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_LEFT_SHOULDER]:
		select_track(slot-1)
	elif k in [KEY_RIGHT,KEY_D] or b in [JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_RIGHT_SHOULDER]:
		select_track(slot+1)
	elif k in [KEY_ENTER,KEY_SPACE] or b==JOY_BUTTON_A:
		toggle()
	elif k in [KEY_F3,KEY_TAB] or b==JOY_BUTTON_Y:
		view_only=not view_only
	Input.mouse_mode=Input.MOUSE_MODE_HIDDEN if view_only else Input.MOUSE_MODE_VISIBLE

func _process(delta):
	if not visible:
		return
	t+=delta
	age+=delta
	var stamp=player.get_playback_position()
	if not paused:
		if last_time-stamp>1.0 and last_time>player.stream.get_length()-1.1:
			select_track(slot+1)
		else:
			last_time=stamp
	if analyzer and not view_only:
		for j in heights.size():
			var bottom=44.*pow(196.,float(j)/heights.size())
			var mag=analyzer.get_magnitude_for_frequency_range(bottom,bottom*1.096,AudioEffectSpectrumAnalyzerInstance.MAGNITUDE_AVERAGE).length()
			var power=clampf((linear_to_db(mag)+67.)/56.,0.,1.)
			heights[j]=maxf(power,heights[j]-delta*1.85)
	queue_redraw()

func _art(key,amount):
	var size=tex(key).get_size()
	size*=maxf(1600./size.x,900./size.y)
	image(key,Rect2((Vector2(1600,900)-size)*Vector2(.5+.41*sin(t*.078),.5+.25*sin(t*.114)),size),Color(1,1,1,amount))

func _draw():
	if not visible or not player:
		return
	var side=SIDES[slot]
	var fade=smoothstep(0.,.74,age)
	if previous and fade<1.:
		_art(previous,1.)
	else:
		draw_rect(FULL,INK)
	_art(current,fade)
	if view_only:
		return
	shade_edges(.88)
	glow(Vector2(330,841),1479,INK,1.,.39)
	glow(Vector2(1040,828),1422,INK,.97,.39)
	glow(Vector2(1436,31),496,INK,.72,.42)
	glow(Vector2(186,44),442,INK,.84,.5)
	glow(Vector2(803,79),483,INK,.77,.33)
	glow(Vector2(337,597),764,INK,.68,.31)
	label("‹    Return",Vector2(90,99),26,WHITE,TEXT,0)
	label("Music room",Vector2(800,95),28,WHITE,BIG)
	label("Y    View painting" if root.pad_mode else "F3    View painting",Vector2(1493,98),23,WHITE,TEXT,1.)
	label("%02d     /     %02d"%( [slot+1,SIDES.size()] )+"          "+side[3],Vector2(115,566),27,GOLD,BIG,0)
	label(side[1],Vector2(111,655),73,WHITE,BIG,0)
	var p=Vector2(1289,634)
	for i in heights.size():
		var a=-PI/2+TAU*i/heights.size()
		var axis=Vector2.RIGHT.rotated(a)
		line(p+axis*53,p+axis*(56.+pow(heights[i],1.7)*34.),Color(GOLD,.91),2.3)
	glow(p,109,INK,.83)
	ring(p,45,GOLD,1.5)
	if paused:
		draw_colored_polygon(PackedVector2Array([p+Vector2(-7,-15),p+Vector2(15,0),p+Vector2(-7,15)]),WHITE)
	else:
		for d in [-1,1]:
			line(p+Vector2(d*6,-13),p+Vector2(d*6,13),WHITE,4.)
	for d in [-1,1]:
		label("‹" if d<0 else "›",p+Vector2(d*147,16),67,GOLD,TEXT)
	var duration=maxf(.001,player.stream.get_length())
	var frac=clampf(last_time/duration,0,1)
	line(Vector2(115,735),Vector2(1483,735),Color(WHITE,.33),2)
	var head=Vector2(115+1368*frac,735)
	line(Vector2(115,735),head,GOLD,3)
	jewel(head,11,WHITE)
	glow(head,33,AMBER,.72)
	label(root.formatted_time(last_time).right(5),Vector2(116,781),24,WHITE,TEXT,0)
	label(root.formatted_time(duration).right(5),Vector2(1481,781),24,WHITE,TEXT,1.)
	var hint="Left  /  Right    Track          Space    " if not root.pad_mode else "LB  /  RB    Track          A    "
	label(hint+("Play" if paused else "Pause"),Vector2(800,830),24,GOLD,TEXT)

