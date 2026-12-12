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

