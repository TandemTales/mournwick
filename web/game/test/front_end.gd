extends SceneTree

# Use tools/check.ps1 to run this in a disposable roaming profile.
const Main = preload("res://code/main.gd")
const Save = preload("res://code/profile.gd")
var failures=0

func expect(ok: bool, detail: String):
	if not ok:
		printerr("FAIL ",detail)
		failures+=1

func _initialize():
	call_deferred("run")

func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("/qa/profile/"):
		printerr("Refusing to alter a real user profile")
		quit(2)
		return
	var old=Save.new()
	old.data.started=true
	old.data.room=7
	old.data.unlocked=7
	old.data.letters=3
	old.data["clear"]=3
	old.save()
	var app=Main.new()
	root.add_child(app)
	await process_frame
	expect(app.save.data.room==8 and app.save.data.unlocked==8 and app.save.data.letters==3,"002 profile migration")
	app.save.data=Save.DEFAULT.duplicate()
	app._title()
	expect(app.state=="title" and app.menu[0]=="Begin","new player")
	app._activate()
	expect(app.panel=="difficulty" and app.focus==1,"default mode")
	app._activate()
	expect(app.state=="intro","story")
	app._back()
	expect(app.state=="play" and app.game.index==0,"story skip")
	for j in 10:
		await physics_frame
	app._pause()
	expect(app.state=="pause","pause")
	app.focus=app.menu.find("Options")
	expect(app.focus>=0,"pause includes options")
	app._activate()
	expect(app.panel=="options" and app.menu[app.focus]=="Music","open settings")
	var initial=app.save.options.music
	app._activate(-1)
	expect(app.save.options.music==maxi(initial-10,0),"settings")
	app._activate(1)
	app._back()
	app._back()
	expect(app.state=="play","resume")
	var g=app.game
	var start_time=g.time
	app._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	for i in 12:
		app._physics_process(1.0/90)
	expect(app.state=="play" and g.time==start_time,"focus grace freezes simulation")
	app._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	app._physics_process(1.0/90)
	expect(app.state=="play" and g.time>start_time,"brief focus change resumes")
	app._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	for i in 52:
		app._physics_process(1.0/90)
	app._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	expect(app.state=="pause" and app.focus_pause,"sustained focus loss identified")
	app.focus=app.menu.find("Options")
	app._activate()
	app.focus=app.menu.find("Pause on focus loss")
	app._activate()
	var reloaded=Save.new()
	reloaded.read_from_disk()
	expect(not reloaded.options.auto_pause,"opt out persists")
	app._back()
	app._back()
	app._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	for i in 75:
		app._physics_process(1.0/90)
	app._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	expect(app.state=="play" and not app.focus_pause,"honour focus opt out")
	app.save.options.auto_pause=true
	var bell=g.items.filter(func(i):return i.kind=="rest")[0]
	g.p=bell.p
	g.foot=bell.pad
	app._physics_process(1.0/90.0)
	expect(app.save.data.rest==bell.pad,"bell reached")
	var saved=Save.new()
	saved.read_from_disk()
	expect(saved.data.rest==bell.pad and saved.data.started,"saved checkpoint")
	app._title()
	app._activate()
	expect(app.game.p==bell.p,"reload checkpoint")
	app._title()
	app.focus=1
	app._activate()
	app._activate()
	expect(app.panel=="confirm" and app.focus==0,"new journey protected")
	app._activate()
	expect(app.save.data.rest==bell.pad and app.state=="title","cancel reset")
	app._enter(1)
	var letter=app.game.items.filter(func(i):return i.kind=="letter")[0]
	app.game.p=letter.p+Vector2(0,58)
	app._physics_process(1.0/90.0)
	expect(app.state=="letter","picked up letter")
	app._activate()
	expect(app.state=="play" and app.save.data.letters==1,"letter saved")
	app._enter(3)
	expect(app.sound.active.music.id=="undertow","boss music")
	expect(app.sound.layers.music[app.sound.active.music.voice].stream.loop,"looping")
	app.game.result="clear"
	app._physics_process(1.0/90.0)
	expect(app.save.data["clear"]==1 and app.save.data.room==4 and app.save.data.unlocked==4,"guardian completion stored")
	app._physics_process(0.85)
	expect(app.state=="passage","chapter title card")
	app._activate()
	expect(app.state=="play" and app.game.index==4,"chapter transition")
	app._enter(31)
	app.game.result="clear"
	app._physics_process(1.0/90.0)
	app._physics_process(0.85)
	expect(app.state=="passage" and app.save.data.finished,"last boss win")
	app._activate()
	expect(app.state=="epilogue" and app.tales[2].begins_with("The last ferry"),"first ending")
	for i in 4:
		app._activate()
	expect(app.state=="end","results page")
	app._activate()
	expect(app.state=="credits","credits")
	app._activate()
	expect(app.state=="title" and app.menu[0]=="The ending","replay ending")
	app.focus=app.menu.find("Chapter select")
	app._activate()
	app.focus=7
	app._activate()
	expect(app.panel=="routes" and app.menu.size()==5,"all four routes")
	app.focus=3
	app._activate()
	expect(app.state=="play" and app.game.index==31 and not app.save.data.at_ending,"boss replay")
	app.game.letters=255
	app.game.result="clear"
	app._physics_process(1.0/90.0)
	app._physics_process(.9)
	app._activate()
	expect(app.state=="epilogue" and app.tales[2].begins_with("Eight letters"),"whole ending")
	app._back()
	app._back()
	expect(app.state=="title","leaving ending")
	var before=app.save.data.duplicate()
	app.focus=app.menu.find("The Vigil")
	app._activate()
	app._activate()
	expect(app.vigil and app.game.index==3,"vigil start")
	app.game.result="dead"
	app._physics_process(1.0/90.0)
	app._physics_process(0.5)
	app._activate()
	expect(app.vigil and app.game.index==3 and app.state=="play","vigil retry")
	for j in 8:
		expect(app.game.index==3+4*j,"vigil order "+str(j))
		app.game.hp=4
		app.game.result="clear"
		app._physics_process(1.0/90.0)
		app.age=1
		app._physics_process(1.0/90.0)
		if j<7:
			expect(app.game.hp==6,"vigil heal")
	expect(app.state=="vigil_done" and app.vigil_kills==8 and app.save.data.vigil_time>0,"best time saved")
	var record=Save.new()
	record.read_from_disk()
	for k in before:
		if k!="vigil_time":
			expect(is_equal_approx(before[k],record.data[k]) if k=="seconds" else before[k]==record.data[k],"vigil kept save "+k)
	app._activate()
	expect(app.state=="title" and not app.vigil,"vigil exit")
	var profile=app.save
	var backup=app.save.data.duplicate()
	var key=InputEventKey.new()
	key.keycode=KEY_F2
	key.pressed=true
	app._input(key)
	expect(app.practice() and app.panel=="chapters" and app.menu.size()==9 and not app.save.writable,"practice shortcut")
	app.focus=6
	app._activate()
	app.focus=3
	app._activate()
	expect(app.game.index==27 and app.state=="play","practice queen")
	app._pause()
	app.focus=app.menu.find("Main menu")
	app._activate()
	expect(app.state=="title" and app.save==profile and app.save.data==backup and app.save.writable,"practice left campaign intact")
	app._practice_select()
	app._back()
	expect(app.save==profile and not app.practice(),"cancel practice")
	app.sound.silence()
	app.set_physics_process(false)
	await create_timer(.28).timeout
	print("Profile and front end failures ",failures)
	quit(1 if failures else 0)

