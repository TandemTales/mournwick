extends SceneTree

# Play the campaign, collecting every letter using ordinary inputs. At
# each letter, check the on-disk progress and use Return to bell to rejoin
# the main route. This also verifies that returning keeps the extra hearts.
const Guide=preload("res://code/guide.gd")
const Save=preload("res://code/profile.gd")
const TICK=1./90.
class Player extends "res://code/main.gd":
	var tape=Guide.new()
	var bot
	var from_room=-1
	func prepare_letter():
		bot=null
		from_room=game.index
		var slot=tape.choices(game.index,game.difficulty).find("Recover the letter")
		tape.load_clip(slot)
	func controls():
		# The physics tick that enters a route already asks for input.
		if game.index%4==1 and game.index!=from_room:
			prepare_letter()
		if bot:
			return bot.act(game)
		for item in game.items:
			if item.kind=="letter" and game.foot==item.pad:
				return {"x":signf(item.p.x-game.p.x)}
		if tape.position>=tape.clip.size():
			return {}
		var bits=tape.clip[tape.position]
		tape.position+=1
		return Guide.decode(bits)

var app
func _initialize():
	call_deferred("run")

func fail(what):
	printerr("FAIL ",what," ",app.state," room ",app.game.index," at ",app.game.p," time ",app.game.time)
	quit(1)

func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("/qa/profile/"):
		quit(2)
		return
	var args=OS.get_cmdline_user_args()
	var mode=int(args[0]) if args.size() else 1
	app=Player.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.sound.levels.fx=0.
	app.save.data=Save.DEFAULT.duplicate()
	app._title()
	app._activate()
	app.focus=mode
	app._activate()
	for i in 4:app._activate()
	var found=0
	for i in 32:
		if app.state!="play" or app.game.index!=i:
			fail("entry")
			return
		app.bot=null
		if i%4==1:
			if app.from_room!=i:app.prepare_letter()
			for tick in (app.tape.clip.size()+85):
				app._physics_process(TICK)
				if app.state!="play":break
			if app.state!="letter" or app.page!=i/4:
				fail("letter")
				return
			found+=1
			var saved=Save.new()
			saved.read_from_disk()
			if saved.data.letters!=(1<<found)-1 or saved.data.room!=i:
				fail("progress")
				return
			app._activate()
			app._retry()
			print("Letters ",found," HP ",app.game.max_hp)
			if app.game.max_hp!=[11,7,5][mode]+found/2:
				fail("bonus")
				return
		# Fight from the current campaign state, including any extra hearts.
		app.bot=preload("res://test/journey_bot.gd").new()
		for tick in 12500:
			app._physics_process(TICK)
			if app.state!="play":break
		if app.state!="clear":
			fail("clear")
			return
		for tick in 75:
			app._physics_process(TICK)
			if app.state!="clear":break
		if app.state=="passage":app._activate()
		await process_frame
	var last=Save.new()
	last.read_from_disk()
	if app.state!="epilogue" or not app.tales[2].begins_with("Eight letters") or last.data.letters!=255 or last.data["clear"]!=255 or not last.data.finished:
		fail("ending")
		return
	print("Full post mode ",mode,"  32/32  letters ",found,"  alternate ending ",last.data.at_ending)
	app.sound.silence()
	await create_timer(.25).timeout
	quit()

