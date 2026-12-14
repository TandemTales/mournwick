extends SceneTree

# Record the same font advances used by CanvasItem. Ignore decoration and
# shadows, but flag text that crosses another label or the viewport.
class Reader extends "res://code/hud.gd":
	var words=[]
	var problems={}
	var reads=0
	var armed=false
	func label(message: String, point: Vector2, size: int=28, color: Color=WHITE, font: Font=BIG, alignment: float=.5, shadow: bool=true):
		if not armed or color.a<=.1:
			return
		reads+=1
		var width=font.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		var region=Rect2(point-Vector2(width*alignment,.8*size),Vector2(width,size*.98))
		if not FULL.encloses(region):
			problems[message+" outside "+str(region)]=true
		for item in words:
			if item[0].intersects(region):
				problems[message+" overlaps "+item[1]]=true
		words.append([region,message])
	func _draw():
		words.clear()
		super()

var app
var reader=Reader.new()
func _initialize():
	call_deferred("run")
func next_frame():
	reader.queue_redraw()
	await process_frame
	await process_frame
func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("/qa/profile/"):
		quit(2)
		return
	app=preload("res://code/main.gd").new()
	root.add_child(app)
	app.set_physics_process(false)
	app.save.writable=false
	app.remove_child(app.hud)
	app.hud.free()
	app.hud=reader
	app.add_child(reader)
	reader.armed=true
	app.save.data=preload("res://code/profile.gd").DEFAULT.duplicate()
	app.save.bindings.defaults()
	app.save.options.hints=true
	app.pad_mode=false
	app._enter(0)
	# The combat lesson overlaps the old entrance prompt's range.
	app.game.p.x=600
	await next_frame()
	if not reader.words.any(func(item): return item[1]=="Stop and hold S + J to whip the hound"):
		reader.problems["Missing J strike lesson"]=true
	app.game.p=app.game.rune
	await next_frame()
	if not reader.words.any(func(item): return item[1]=="A  D     Move"):
		reader.problems["Undiscovered room replaced the movement lesson"]=true
	app._title()
	await next_frame()
	app.save.data.started=true
	app.save.data.unlocked=31
	app.save.data.finished=true
	app.save.data.letters=255
	app._title()
	await next_frame()
	for screen in ["options","controls","bindings","letters","chapters","difficulty","vigil","confirm"]:
		app._open(screen)
		await next_frame()
	app._title()
	app._practice_select()
	await next_frame()
	for i in 8:
		app.chapter_choice=i
		for j in 4:
			app._open("routes",j)
			await next_frame()
			app._watch_list()
			await next_frame()
			if i==3 and j in [0,3]:
				app._activate()
				app.game=app.guide.seek(app.game,app.guide.clip.size()-9)
				await next_frame()
				app.guide.seek(app.game,app.guide.clip.size())
				await next_frame()
				var back=InputEventKey.new()
				back.keycode=KEY_ESCAPE
				back.pressed=true
				app._input(back)
	app._enter(3)
	app._pause(true)
	await next_frame()
	for id in 24:
		app._enter((id%8)*4 + id/8)
		app._pause()
		for i in app.game.magic.SPELLS.size()+1:
			app._open("spellbook",i)
			await next_frame()
		app._set_state("play")
		if id < 8:
			app.game.magic.award(app.game,30,true)
		else:
			app.game.magic.secrets |= 1 << id
		app.game.chain=5
		app.game.combo=1
		app.game.magic.feedback="Need 30 mana"
		app.game.magic.feedback_time=1
		await next_frame()
		app._cross_arch()
		app.game.p = app.game.pads[1].origin
		await next_frame()
		app._pause()
		await next_frame()
		app._open("spellbook")
		await next_frame()
	for i in 32:
		app._enter(i)
		app._pause()
		app._watch_list()
		await next_frame()
		if i in [12,19]:
			app._activate()
			var watch=InputEventKey.new()
			watch.keycode=KEY_ENTER
			watch.pressed=true
			app._input(watch)
			await next_frame()
			app.guide.restore(app,false)
		if i%4==3:
			app.game.letters=255
			app._set_state("passage")
			app.age=1.1
			await next_frame()
	app._title()
	app._set_state("epilogue")
	app.tales=app.Book.ending(false)
	app.age=1.1
	for i in 4:
		app.page=i
		await next_frame()
	app.save.data.letters=255
	for scene in ["intro","epilogue","credits","end","letter"]:
		app._set_state(scene)
		app.tales=app.Book.ending(true)
		app.age=1
		for i in (8 if scene=="letter" else 4 if scene in ["intro","epilogue"] else 1):
			app.page=i
			await next_frame()
	print("Layout labels checked ",reader.reads)
	for issue in reader.problems:
		printerr("FAIL ",issue)
	var failed=not reader.problems.is_empty() or reader.reads<60
	app.sound.silence()
	await create_timer(.22).timeout
	quit(1 if failed else 0)

