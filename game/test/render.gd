extends SceneTree

# For a rendered regression pass, not the headless tests. This intentionally
# works with the dummy output device and reads the mixed stereo master bus.
const Bot=preload("res://test/journey_bot.gd")
class PlayerApp extends "res://code/main.gd":
	var robot
	func controls():
		return robot.act(game)

var app
var capture
var energy=0.0
var peak=0.0
var frames=0
var over=0
var times=[]

func _initialize():
	call_deferred("run")

func sample():
	var n=capture.get_frames_available()
	if not n:
		return
	var mix=capture.get_buffer(n)
	for lr in mix:
		energy+=lr.length_squared()
		var m=maxf(absf(lr.x),absf(lr.y))
		peak=maxf(peak,m)
		if m>=0.99999:
			over+=1
	frames+=mix.size()

func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("/qa/profile/"):
		printerr("FAIL Use isolated profile")
		quit(2)
		return
	var args=OS.get_cmdline_user_args()
	var route=int(args[0])
	var n=int(args[1])
	var path=args[2].replace("\\","/")
	app=PlayerApp.new()
	app.robot=Bot.new()
	app.save.writable=false
	root.add_child(app)
	app.set_physics_process(false)
	app.save.data=preload("res://code/profile.gd").DEFAULT.duplicate()
	app.sound.set_mix({"music":80,"fx":90,"ambience":70})
	app._enter(route)
	app.set_physics_process(false)
	capture=AudioEffectCapture.new()
	capture.buffer_length=1.5
	AudioServer.add_bus_effect(0,capture)
	var previous=Time.get_ticks_usec()
	for i in n:
		if app.state=="pause":
			app._set_state("play")
		app._physics_process(1.0/90)
		if i%2==0:
			app._physics_process(1.0/90)
		await RenderingServer.frame_post_draw
		var current=Time.get_ticks_usec()
		if i>=30:
			times.append(float(current-previous)/1000.0)
		previous=current
		if i%15==0:
			sample()
		if i in [32,93,126,155,196,226,277,325,421,535] or i+1==n:
			var dest=path+"/run-"+str(route)+"-"+str(i)+".png"
			var status=root.get_texture().get_image().save_png(dest)
			print("Scene ",i," ",app.state," ",app.game.p.round()," image ",status)
			previous=Time.get_ticks_usec()
	sample()
	times.sort()
	if times.size()>20:
		var avg=times.reduce(func(x,y):return x+y)/times.size()
		print("Frame time ms  avg ",snapped(avg,.01),"  p50 ",snapped(times[times.size()/2],.01),"  p95 ",snapped(times[floori(times.size()*.95)],.01)," max ",snapped(times[-1],.01))
	var db=linear_to_db(sqrt(energy/maxf(1,frames*2)))
	print("Mix  ",frames," samples  peak ",snapped(peak,.001),"  RMS dB ",snapped(db,.1),"  over ",over)
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	app.sound.silence()
	app.set_process(false)
	await create_timer(.4).timeout
	quit(0 if peak>.02 and over==0 else 1)
