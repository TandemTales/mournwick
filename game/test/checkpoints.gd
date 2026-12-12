extends SceneTree

# The command used by F3 doubles as a test for loading from every bell.
const Main=preload("res://code/main.gd")
const Bot=preload("res://test/journey_bot.gd")
var failures=[]
func _initialize():
	call_deferred("test")
func test():
	var app=Main.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.sound.levels.fx=0.
	app.save.writable=false
	app.save.data=preload("res://code/profile.gd").DEFAULT.duplicate()
	app._title()
	app._practice_select()
	var args=OS.get_cmdline_user_args()
	var mode=int(args[0]) if args.size() else 1
	app.save.data.difficulty=mode
	for i in 32:
		app._set_state("title")
		app.chapter_choice=i/4
		app._open("routes",i%4)
		app._practice_from_half()
		var game=app.game
		var bot=Bot.new()
		if (game.arena and game.boss.hp>game.boss.max/2) or (not game.arena and game.rest_pad==0):
			failures.append(str(i)+": no half")
		var begin=game.p
		for j in 16000:
			game.step(1./90,bot.act(game))
			game.messages.clear()
			if game.result!="":
				break
		if game.result!="clear":
			failures.append(str(i)+": "+game.result+" at "+str(game.p.round()))
		print(i," from ",begin.round(),"  ",game.result,"  hp ",game.hp)
		await process_frame
	app.sound.silence()
	await create_timer(.3).timeout
	print("Checkpoint failures ",failures)
	quit(0 if failures.is_empty() else 1)

