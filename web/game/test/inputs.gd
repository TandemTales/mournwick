extends SceneTree

const Main=preload("res://code/main.gd")
const Profile=preload("res://code/profile.gd")
var app
var failures=0

func expect(flag,reason):
	if not flag:
		printerr("FAIL ",reason)
		failures+=1

func _initialize():
	call_deferred("run")

func key(code,pressed=true):
	var event=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=pressed
	app._input(event)

func button(code):
	var event=InputEventJoypadButton.new()
	event.button_index=code
	event.pressed=true
	app._input(event)

func down(code,pressed=true):
	var event=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("/qa/profile/"):
		printerr("Use the isolated QA profile.")
		quit(1)
		return
	app=Main.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.save.data=Profile.DEFAULT.duplicate()
	app.save.bindings.defaults()
	app._title()
	app.save.save()
	var map=app.save.bindings
	expect(map.keyboard.size()==20 and map.buttons.size()==13,"all standard mappings")
	expect(map.list(5,false)=="J" and not map.keyboard.has(KEY_X),"J is the only default strike key")
	var legacy=ConfigFile.new()
	legacy.set_value("bindings","attack",[KEY_X,KEY_J,-1,JOY_BUTTON_X,-1])
	map.read(legacy)
	expect(map.codes==map.DEFAULT,"replace legacy strike keys")
	expect(map.assign(5,1,KEY_X)!="","keyboard X cannot strike")
	map.assign(4,1,KEY_X)
	expect(map.assign(4,1,KEY_J)!="","swap cannot assign keyboard X to strike")
	map.defaults()
	key(KEY_DOWN)
	key(KEY_ENTER)
	expect(app.panel=="controls","open control guide")
	key(KEY_ENTER)
	expect(app.panel=="bindings","enter custom controls")
	app.focus=5
	key(KEY_ENTER)
	key(KEY_H)
	expect(map.keyboard.has(KEY_H) and not map.keyboard.has(KEY_J),"primary reassigned")
	key(KEY_ENTER)
	key(KEY_SPACE)
	expect(map.keyboard.get(KEY_H)=="jump" and map.keyboard.get(KEY_SPACE)=="attack","swap primaries")
	key(KEY_RIGHT)
	key(KEY_ENTER)
	key(KEY_J)
	expect(map.keyboard.get(KEY_J)=="attack","add alternate")
	key(KEY_ENTER)
	key(KEY_BACKSPACE)
	expect(not map.keyboard.has(KEY_J),"remove alternate")
	key(KEY_ENTER)
	key(KEY_H)
	expect(app.listening and app.binding_prompt!="","cannot unbind only primary")
	key(KEY_ESCAPE)
	expect(not app.listening and app.panel=="bindings","abort remap")
	key(KEY_RIGHT)
	key(KEY_RIGHT)
	key(KEY_ENTER)
	button(JOY_BUTTON_LEFT_SHOULDER)
	var check=Profile.new()
	check.read_from_disk()
	expect(check.bindings.codes==map.codes,"custom buttons persisted")
	expect(map.buttons.get(JOY_BUTTON_LEFT_SHOULDER)=="attack","remapped pad")
	key(KEY_ESCAPE)
	expect(app.panel=="controls","return to invoking menu")
	key(KEY_ESCAPE)
	app._enter(0)
	down(KEY_H)
	down(KEY_D)
	app._physics_process(1./90)
	for i in 15:
		app._physics_process(1./90)
	expect(app.game.p.x>231. and app.game.p.y<609.,"physical movement and rebind")
	down(KEY_D,false)
	down(KEY_H,false)
	button(JOY_BUTTON_LEFT_SHOULDER)
	app._physics_process(1./90)
	expect(app.game.strike>0,"controller edge")
	for j in 38:
		app._physics_process(1./90)
	key(KEY_SPACE)
	app._physics_process(1./90)
	expect(app.game.strike>0,"remapped keyboard edge")
	key(KEY_ESCAPE)
	key(KEY_ENTER)
	expect(app.state=="play","escape still pauses")
	key(KEY_P)
	key(KEY_P)
	expect(app.state=="play","P toggle")
	app._title()
	app._open("bindings")
	app.focus=map.ACTIONS.size()
	key(KEY_ENTER)
	expect(map.codes==map.DEFAULT,"restore defaults")
	key(KEY_ESCAPE)
	expect(app.panel=="options","return to options")
	key(KEY_ESCAPE)
	var backup=app.save.data.duplicate(true)
	key(KEY_F2)
	key(KEY_LEFT)
	expect(app.practice() and app.save.data.difficulty==0,"practice difficulty")
	key(KEY_RIGHT)
	key(KEY_ENTER)
	key(KEY_F3)
	expect(app.game.index==0 and app.game.rest_pad!=0 and app.game.p.x>2500,"shrine start")
	down(KEY_X)
	app._physics_process(1./90)
	expect(app.game.strike==0,"keyboard X ignored")
	down(KEY_X,false)
	down(KEY_J)
	app._physics_process(1./90)
	expect(app.game.strike>0,"keyboard J strikes")
	down(KEY_J,false)
	key(KEY_ESCAPE)
	app.focus=app.menu.find("Choose practice stage")
	key(KEY_ENTER)
	expect(app.panel=="routes" and app.state=="title","return to route")
	app.focus=3
	key(KEY_F3)
	app._physics_process(1./90)
	expect(app.game.index==3 and app.game.boss.phase==1,"boss second phase shortcut")
	key(KEY_R)
	app._physics_process(1./90)
	expect(app.game.boss.phase==1,"practice retry remembers phase")
	app._title()
	expect(app.save.data==backup,"practice untouched")
	check=Profile.new()
	check.read_from_disk()
	expect(check.data==backup,"practice did not write")
	app.focus=app.menu.find("Music room")
	key(KEY_ENTER)
	var room=app.album
	expect(app.state=="music" and room.visible,"enter listening room")
	for j in room.SIDES.size():
		expect(room.slot==j and room.player.playing,"playing track "+str(j))
		expect(room.player.stream.get_length()>45,"track duration "+str(j))
		key(KEY_RIGHT)
		await process_frame
	key(KEY_LEFT)
	expect(room.slot==17,"album wraps")
	key(KEY_SPACE)
	expect(room.paused and room.player.stream_paused,"pause album")
	key(KEY_F3)
	expect(room.view_only,"clean artwork")
	key(KEY_ESCAPE)
	key(KEY_SPACE)
	room.seek_to(.49)
	expect(room.last_time>10,"seek track")
	key(KEY_ESCAPE)
	expect(app.state=="title" and room.meter==-1 and not app.sound.layers.music[app.sound.active.music.voice].stream_paused,"return from music")
	var hero=preload("res://code/journey.gd").new()
	hero.start(0,1)
	hero.step(1./90,{"x":1,"attack":true,"direction":Vector2(-1,-1)})
	expect(hero.v.x>0 and hero.aim.x<0 and hero.aim.y<0 and hero.aim_face==-1,"independent strike direction")
	app.sound.silence()
	await create_timer(.3).timeout
	print("Input and practice failures ",failures)
	quit(1 if failures else 0)

