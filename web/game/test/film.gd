extends SceneTree

# Godot movie writer at 60 frames per second. The inputs are the same tapes
# available for interactive play in Practice. The engine supplies the audio.
const Main=preload("res://code/main.gd")
const DT=1.0/90.0
var app
var fade=ColorRect.new()

func _initialize():
	call_deferred("start")

func start():
	if not OS.get_user_data_dir().replace("\\","/").contains("/qa/profile/"):
		printerr("FAIL Use isolated profile")
		quit(2)
		return
	app=Main.new()
	app.save.writable=false
	root.add_child(app)
	app.is_capture=true
	app.set_physics_process(false)
	app.set_process_input(false)
	app.save.options.motion=true
	app.motion=1.
	app.sound.set_mix({"music":87,"fx":86,"ambience":68})
	app.sound.silence()
	fade.size=Vector2(1600,900)
	fade.color=Color("040911")
	fade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)
	if OS.get_cmdline_user_args().size() and OS.get_cmdline_user_args()[0].begins_with("reel"):
		await reel()
	else:
		await flue()
	app.sound.silence()
	await create_timer(.12).timeout
	quit()

func open_clip(room,slot=0,offset=0):
	var g=app.guide
	g.choices(room,1)
	g.load_clip(slot)
	app.game=g.reset_world()
	if offset:
		app.game=g.seek(app.game,roundi(offset*90))
	app.stage.prepare(app.game)
	app.stage.show()
	app._set_state("watch")
	app.toast_time=0.
	print("Scene ",room," ",g.caption,"  seconds ",g.clip.size()/90.0)

func flue():
	open_clip(12,1)
	app.sound.route(app.game)
	var g=app.guide
	for take in 2:
		if take:
			open_clip(12,1)
			g.half=true
			app.game=g.seek(app.game,g.clip.size()-205)
			g.entry_wait=.34
		var frames=0
		while not g.finished and frames<450:
			fade.modulate.a=maxf(0,1.-frames/15.)
			for i in (2 if frames%2==0 else 1):
				g.step(app.game,app.sound,DT)
				app.age+=DT
				app.elapsed+=DT
			await RenderingServer.frame_post_draw
			frames+=1
		if not g.finished:
			printerr("FAIL Unfinished guide")
			quit(1)
			return
		for frame in 78:
			fade.modulate.a=clampf((frame-55)/22.,0.,1.)
			if take:
				AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.0001,1.-fade.modulate.a)))
			await RenderingServer.frame_post_draw
		print("Heart ",take," landing ",app.game.foot," at ",app.game.p)

# Each edit lasts a whole number of bars of The Wild Hunt. Camera, combat,
# effects, and movement are produced by the same code as the playable game.
const BAR=6.*60./294.
const SEQUENCE=[
	[0,0.,4],[2,1.35,3],[6,1.1,3],[7,2.8,3],[9,10.25,3],
	[11,9.8,3],[12,4.75,4],[15,3.,3],[17,11.5,3],[19,10.25,3],
	[21,10.6,2],[23,9.,2],[24,10.,2],[27,15.6,2],[28,10.35,2],
	[30,4.73,2]
]

class EndCard extends "res://code/hud.gd":
	func _draw():
		_backdrop()
		glow(Vector2(431,449),597,INK,.62,.96)
		var center=Vector2(428,316)
		for radius in [48,59,65]:
			ring(center,radius,Color(GOLD,.44),1.2)
		relic(0,center,79)
		glow(center+Vector2(0,21),75,AMBER,.5+.08*sin(t*5))
		label("MOURNWICK",Vector2(428,492),97,WHITE)
		_filigree(Vector2(428,539),264)

func reel():
	app.hidden_hud=true
	app.save.options.hints=false
	app.sound.set_mix({"music":100,"fx":64,"ambience":75})
	app.sound.change("music","antler")
	app.sound.layers.music[app.sound.active.music.voice].volume_db=-16.
	var bar=0
	var frame=0
	for cut in SEQUENCE:
		open_clip(cut[0],0,cut[1])
		var g=app.guide
		g.entry_wait=0.
		app.stage.current=null
		app.sound.change("ambience",["rain","air","vault","furnace","vault","vault","air","air"][app.game.chapter])
		var begin=frame
		var end=roundi((bar+cut[2])*BAR*60)
		while frame<end:
			fade.modulate.a=maxf(0,1.-frame/25.)
			if bar>=42:
				fade.modulate.a=clampf(1.-(end-frame)/14.,0.,1.)
			for i in (2 if (frame-begin)%2==0 else 1):
				g.step(app.game,app.sound,DT)
				app.age+=DT
				app.elapsed+=DT
			if g.finished:
				printerr("FAIL Recording ran out at ",cut)
				quit(1)
				return
			await RenderingServer.frame_post_draw
			frame+=1
		bar+=cut[2]
	app.stage.hide()
	app.hud.hide()
	var card=EndCard.new()
	app.add_child(card)
	app.sound.change("ambience","rain")
	app.sound.play("tower",0.,-3.)
	var last=roundi(48*BAR*60)
	var first=frame
	while frame<last:
		card.t=(frame-first)/60.
		card.queue_redraw()
		var tail=clampf(1.-(last-frame)/62.,0.,1.)
		fade.modulate.a=maxf(tail,1.-(frame-first)/14.)
		AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.0001,1.-tail)))
		await RenderingServer.frame_post_draw
		frame+=1
	print("Reel frames ",frame)

