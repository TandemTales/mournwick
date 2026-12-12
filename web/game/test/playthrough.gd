extends SceneTree

# Play through the same front end, physics, pickups, transition code and
# autosaves as the executable. Supply simulated controller commands only.
const Bot=preload("res://test/journey_bot.gd")
const Save=preload("res://code/profile.gd")
const STEP=1.0/90
class PlayerApp extends "res://code/main.gd":
	var robot
	func controls():
		return robot.act(game)

func _initialize():
	call_deferred("run")

func failed(msg):
	printerr("FAIL ",msg)
	quit(1)

func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("/qa/profile/"):
		failed("Use the QA profile to test autosaves.")
		return
	var args=OS.get_cmdline_user_args()
	var mode=1 if args.is_empty() else int(args[0])
	var app=PlayerApp.new()
	app.robot=Bot.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.sound.levels.fx=0
	app.save.data=Save.DEFAULT.duplicate()
	app._title()
	app._activate()
	app.focus=mode
	app._activate()
	for i in 4:
		app._activate()
	var count=0
	var previous=-1
	var bells=0
	var vigil=false
	var health=0
	for frame in 270000:
		if app.state=="play":
			if previous!=app.game.index:
				previous=app.game.index
				count+=1
				app.robot=Bot.new()
				if not vigil:
					var index=Save.new()
					index.read_from_disk()
					if index.data.room!=previous or index.data.unlocked<previous:
						failed("Road %s was not saved"%previous)
						return
				elif health!=0 and app.game.hp!=mini(app.game.max_hp,health+2):
					failed("Carried health")
					return
				await process_frame
			var rest=app.game.rest_pad
			app._physics_process(STEP)
			if app.game.rest_pad!=rest:
				bells+=1
				var index=Save.new()
				index.read_from_disk()
				if index.data.room!=previous or index.data.rest!=app.game.rest_pad:
					failed("Rest %s:%s"%( [previous,app.game.rest_pad] ))
					return
		elif app.state=="clear":
			health=app.game.hp
			app._physics_process(STEP)
		elif app.state in ["passage","letter"]:
			app._activate()
		elif app.state=="epilogue":
			if count!=32 or bells!=24 or not app.save.data.finished or app.save.data["clear"]!=255:
				failed("Completion data")
				return
			print("All ",count," stages clear. Saved ",bells," shrine checkpoints. Time ",app.formatted_time(app.save.data.seconds))
			for i in 6:
				app._activate()
			if app.state!="title" or not app.menu.has("The Vigil"):
				failed("Vigil not unlocked")
				return
			vigil=true
			health=0
			app.focus=app.menu.find("The Vigil")
			app._activate()
			app._activate()
		elif app.state=="vigil_done":
			var finished=Save.new()
			finished.read_from_disk()
			if count!=40 or not finished.data.at_ending or finished.data.vigil_time<=0:
				failed("Vigil completion")
				return
			print("Vigil clear. Time ",app.formatted_time(app.vigil_seconds),"  HP left ",app.game.hp)
			app.sound.silence()
			await create_timer(0.41).timeout
			quit()
			return
		else:
			failed("Unexpected %s at %s in %s"%( [app.state,previous,"Vigil" if vigil else "campaign"] ))
			return
	failed("Timeout at %s"%previous)
