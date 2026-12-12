extends SceneTree

# Decode the recorded controls and check the result independently of the
# controller that generated them. An edited route must still replay exactly.
const Guide=preload("res://code/guide.gd")
const Main=preload("res://code/main.gd")
var fails=[]
var n=0
func _initialize():
	call_deferred("run")

func run():
	for i in 16:
		for j in 9:
			var bits=i*16+j
			if Guide.encode(Guide.decode(bits))!=bits:
				fails.append(bits)
	var g=Guide.new()
	for k in 3:
		for room in 32:
			var names=g.choices(room,k)
			if names.is_empty():
				fails.append(room)
			for j in names.size():
				g.load_clip(j)
				var w=g.reset_world()
				g.seek(w,g.clip.size())
				var success=w.result=="clear" if j==0 else false
				if j:
					for item in w.items:
						if item.pad<w.road_count or not item.used:
							continue
						if names[j].contains("letter") and item.kind=="letter":success=true
						if names[j].contains("heart") and item.kind=="heart":success=true
						if names[j].contains("spark") and item.kind=="ember":success=true
						if names[j].contains("lantern") and item.kind=="lamp":success=true
				if not success or not g.finished:
					fails.append([room,k,names[j]])
				if j and (w.result!="" or w.fall_clock>0 or w.hp<=0):
					fails.append(["unsafe finish",room,k,names[j]])
				if room==12 and j==1 and w.foot!=w.road_count:
					fails.append(["Great Flue landing",k,w.foot])
				n+=1
		print("Walkthroughs played ",n," failures ",fails)
	if n!=195:
		fails.append("count")
	var app=Main.new()
	root.add_child(app)
	app.save.writable=false
	app.set_physics_process(false)
	app._practice_select()
	app.save.data.difficulty=1
	app.chapter_choice=3
	app._open("routes")
	push(app,KEY_F4)
	if app.panel!="guides" or app.menu.size()!=4:fails.append("Flue walkthrough list")
	app.focus=1
	push(app,KEY_ENTER)
	for i in 170:
		app._physics_process(Guide.TICK)
	push(app,KEY_SPACE)
	var p=app.game.p
	var count=app.guide.position
	for i in 9:
		app._physics_process(Guide.TICK)
	if app.game.p!=p or count!=app.guide.position:fails.append("pause")
	push(app,KEY_LEFT)
	if app.guide.position!=0:fails.append("rewind")
	push(app,KEY_RIGHT)
	if app.guide.position!=270:fails.append("seek")
	push(app,KEY_S)
	push(app,KEY_SPACE)
	for i in 20:
		app._physics_process(Guide.TICK)
	if app.guide.position!=280:fails.append("half speed")
	push(app,KEY_COMMA)
	if app.guide.position!=279 or not app.guide.paused:fails.append("step back")
	push(app,KEY_PERIOD)
	if app.guide.position!=280:fails.append("step forward")
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	click.position=Vector2(800,app.guide.baseline()-38)
	app._input(click)
	if app.guide.position!=roundi(app.guide.clip.size()*.5):fails.append("timeline")
	click.position=app.guide.button_box(0).get_center()
	app._input(click)
	if app.guide.paused:fails.append("mouse resume")
	var joy=InputEventJoypadButton.new()
	joy.pressed=true
	joy.button_index=JOY_BUTTON_LEFT_SHOULDER
	app._input(joy)
	if app.guide.position!=0 or not app.pad_mode:fails.append("pad rewind")
	push(app,KEY_ESCAPE)
	if app.panel!="guides" or app.state!="title":fails.append("exit")
	push(app,KEY_ENTER)
	app.game=app.guide.seek(app.game,app.guide.clip.size())
	push(app,KEY_ENTER)
	if app.state!="play" or app.guide.active or not app.practice():fails.append("take over")
	app.sound.silence()
	await create_timer(.27).timeout
	print("Walkthrough failures ",fails)
	quit(1 if not fails.is_empty() else 0)

func push(app,code):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	app._input(e)

