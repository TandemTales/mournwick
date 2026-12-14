extends SceneTree

# Sample the actual rendered output of all stages, including patrols,
# camera motion, pickups and boss phases. Timing excludes texture loading.
const Main=preload("res://code/main.gd")
var app
var errors=[]
var step=1./90.

func _initialize():
	call_deferred("run")

func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("/qa/profile/"):
		printerr("FAIL Use isolated profile")
		quit(2)
		return
	app=Main.new()
	app.save.writable=false
	root.add_child(app)
	app.set_physics_process(false)
	app.is_capture=true
	app.sound.levels.fx=0.
	var g=app.guide
	var averages=[]
	for i in 32:
		app._enter(i)
		g.choices(i,1)
		g.load_clip(0)
		g.entry_wait=0.
		var samples=[]
		for fraction in [.085,.45,.747]:
			app.game=g.seek(app.game,roundi(g.clip.size()*fraction))
			app.stage.current=null
			var before=Time.get_ticks_usec()
			for frame in 22:
				for j in (2 if frame%2==0 else 1):
					g.step(app.game,app.sound,step)
					app.age+=step
					app.elapsed+=step
				await RenderingServer.frame_post_draw
				if app.stage.figures.w!=app.game or app.stage.weather.w!=app.game or app.stage.figures.cam!=app.stage.cam:
					errors.append([i,fraction,frame])
				var after=Time.get_ticks_usec()
				if frame>4:
					samples.append((after-before)/1000.)
				before=after
		samples.sort()
		var average=samples.reduce(func(x,y):return x+y)/samples.size()
		averages.append(average)
		print("Stage %02d mean %.2f  p50 %.2f  p95 %.2f"%[i+1,average,samples[25],samples[48]])
	averages.sort()
	# Test both ends of each optional room, including the live return to
	# the suspended road. These transitions do not load another stage.
	for id in 24:
		app._enter((id%8)*4 + id/8)
		app.game.revealed=true
		app.game.p=app.game.rune
		for view in 4:
			if view in [1,3]:
				app._cross_arch()
			if view==2:
				app.game.p=app.game.exits[1]
				app.stage.current=null
			for frame in 5:
				await RenderingServer.frame_post_draw
			if app.stage.current!=app.game or app.stage.figures.w!=app.game or app.stage.weather.w!=app.game or absf(app.game.p.x-app.stage.origin-800)>800:
				errors.append([id,"arch",view])
	print("Rendered 24 hidden rooms and returns")
	print("Render check median stage %.2f ms  slowest mean %.2f ms  failures %d"%[averages[16],averages[31],errors.size()])
	if not errors.is_empty():printerr("FAIL ",errors.slice(0,4))
	app.sound.silence()
	await create_timer(.25).timeout
	quit(0 if errors.is_empty() else 1)

