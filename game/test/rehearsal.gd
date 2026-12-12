extends SceneTree

const Main=preload("res://code/main.gd")
const Guide=preload("res://code/guide.gd")
const Save=preload("res://code/profile.gd")
var app
var failures=[]
func _initialize():
	call_deferred("run")

func press(k,joy=false):
	var e
	if joy:
		e=InputEventJoypadButton.new()
		e.button_index=k
	else:
		e=InputEventKey.new()
		e.keycode=k
	e.pressed=true
	app._input(e)

func state_of(w):
	return hash([w.p,w.v,w.time,w.hp,w.charge,w.actors,w.pads,w.shots,w.items,w.hazards,w.boss,
		w.kills,w.rest_pad,w.letters,w.random.state,w.chain,w.previous,w.result])

func check(ok,what):
	if not ok:
		failures.append(what)

func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("/qa/profile/"):
		quit(2)
		return
	app=Main.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.save.data=Save.DEFAULT.duplicate()
	app.save.options.auto_pause=true
	app.save.bindings.defaults()
	app.sound.levels.fx=0
	for i in [12,19,21,27,6,31]:
		app._title()
		var practice=i==6
		var vigil=i==27
		if practice:
			app._practice_select()
			app.practice_midpoint=i
		if vigil:
			app.vigil=true
			app.vigil_seconds=41.
		app._enter(i)
		for frame in 76:
			app.game.step(Guide.TICK,{"x":1,"jump":frame>50,"attack":frame>60})
			app.game.messages.clear()
		app.toast_time=1.9
		app.stage.origin=17.
		app._pause()
		var w=app.game
		var code=state_of(w)
		var health=w.hp
		var saved=FileAccess.get_sha256(Save.PATH)
		var stats=app.save.data.duplicate()
		var rig=app.stage.heroine
		var start_timer=app.vigil_seconds
		var slot=1 if i==12 else 0
		app.focus=app.menu.find("Walkthroughs")
		check(app.focus>=0,"pause menu "+str(i))
		press(KEY_ENTER)
		check(app.panel=="guides" and app.guide.room==i,"guide selection")
		press(KEY_ESCAPE)
		check(app.panel=="pause" and app.menu[app.focus]=="Walkthroughs","back")
		press(JOY_BUTTON_X,true)
		app.focus=slot
		press(JOY_BUTTON_A,true)
		check(app.state=="watch" and app.game!=w,"pad start")
		for j in 83:app._physics_process(Guide.TICK)
		press(JOY_BUTTON_B,true)
		check(app.state=="pause" and app.panel=="guides" and app.focus==slot and app.game==w,"back to selector")
		press(KEY_ENTER)
		press(KEY_RIGHT)
		var point=state_of(app.game)
		press(KEY_ENTER)
		check(app.state=="trial" and app.guide.trial_start==270 and app.game!=w,"take over")
		press(KEY_SPACE)
		for j in 124:app._physics_process(Guide.TICK)
		check(state_of(app.game)!=point,"movement")
		press(KEY_R)
		check(state_of(app.game)==point,"exact retry "+str(i))
		app.game.result="dead"
		app._physics_process(Guide.TICK)
		press(JOY_BUTTON_BACK,true)
		check(state_of(app.game)==point,"pad retry")
		app.game.result="clear"
		for j in 100:app._physics_process(Guide.TICK)
		check(app.state=="trial" and app.game.index==i,"no advance")
		if i==21:
			app._notification(Main.NOTIFICATION_APPLICATION_FOCUS_OUT)
			for j in 55:app._physics_process(Guide.TICK)
			app._notification(Main.NOTIFICATION_APPLICATION_FOCUS_IN)
			check(app.focus_pause,"focus")
		elif vigil:
			press(JOY_BUTTON_START,true)
		else:
			press(KEY_ESCAPE)
		check(app.state=="pause" and app.panel=="pause" and app.menu[app.focus]=="Resume","resume menu")
		check(app.guide.suspended.is_empty() and app.game==w and state_of(w)==code and app.game.hp==health,"live state")
		check(app.stage.origin==17. and app.stage.heroine==rig and app.toast_time==1.9,"camera and timing")
		check(app.save.data==stats and FileAccess.get_sha256(Save.PATH)==saved,"save stays identical")
		check(app.vigil_seconds==start_timer and app.vigil==vigil and app.practice()==practice,"mode")
		if practice:check(app.practice_midpoint==i,"practice midpoint")
		press(KEY_ENTER)
		app._physics_process(Guide.TICK)
		check(app.state=="play" and state_of(w)!=code,"live play")
		print("Returned to ",i," failures ",failures)
	app.sound.silence()
	await create_timer(.23).timeout
	quit(0 if failures.is_empty() else 1)

