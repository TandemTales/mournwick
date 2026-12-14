extends SceneTree

# Reach each entrance with normal controls from the beginning of its stage.
const Driver = preload("res://test/journey_bot.gd")
const Guide = preload("res://code/guide.gd")
const Profile = preload("res://code/profile.gd")
const TICK = 1./90.
class Player extends "res://code/main.gd":
	var action = {}
	func controls():
		return action

var app
var failures = []
var tape = Guide.new()

func _initialize():
	call_deferred("run")

func tick(action):
	app.action = action
	app._physics_process(TICK)

func approach(w):
	var driver = Driver.new()
	var high = w.secret_id in [3,6] or w.index%4 == 1
	var climbing = false
	var started = false
	if high:
		var slot = tape.choices(w.index,w.difficulty).find("Recover the letter" if w.index%4 == 1 else "Reach the heart")
		tape.load_clip(slot)
	for frame in 5700:
		if app.state!="play":
			break
		if w.near_arch():
			if w.stop > 0:
				tick({})
				continue
			if w.previous.get("enter",false):
				tick({})
			tick({"enter":true})
			return app.game.hidden_room
		var goal = w.rune
		if not w.revealed and w.index%4==0:
			if w.chapter == 6:
				goal.y = w.pads[-1].y
			if w.chapter == 7:
				goal.x += 217
		var offset = goal-w.p
		if w.index%4 == 1 and w.foot == w.road_count:
			started = true
		elif w.index%4 == 2 and w.foot == w.Hollows.STONES[w.chapter][0]:
			started = true
		elif w.index%4 == 0 and absf(offset.x)<260 and absf(offset.y)<2 and w.foot>=0:
			started = true
		if started:
			if absf(offset.x)>15 and w.foot>=0:
				tick({"x":signf(offset.x)})
			elif w.revealed or w.strike>0 or w.dash>0:
				tick({})
			elif w.index%4 == 1:
				tick({"y":-1,"attack":true,"enter":true})
			elif w.index%4 == 2:
				tick({"jump":true} if w.foot>=0 else {"y":1,"attack":true})
			else:
				match w.chapter:
					0: tick({"y":1})
					1: tick({"jump":w.foot<0 or not w.previous.get("jump",false)})
					2: tick({"cast":true})
					3: tick({"jump":true} if w.foot>=0 else {"y":1,"attack":true})
					4: tick({"pulse":true})
					5: tick({})
					6: tick({"jump":true,"y":1})
					7: tick({"x":-1,"dash":true})
		elif w.secret_id==1 and (climbing or w.foot==2):
			# Turn back on the crumbling ledge. Steer by position so a
			# hit on the approach doesn't throw off a recorded jump.
			climbing = true
			var leap = w.foot<0 or (not w.previous.get("jump",false) and w.dash<=0)
			tick({"x":signf(offset.x) if absf(offset.x)>28 else 0,"jump":leap})
		elif high and frame<tape.clip.size():
			tick(Guide.decode(tape.clip[frame]))
		else:
			var action = driver.act(w)
			if w.secret_id==4:
				action.erase("pulse")
			tick(action)
		if w.revealed and not started:
			check(false,"opened in transit")
			return false
	return false

func explore(w):
	var bot = Driver.new()
	for frame in 3600:
		if app.state!="play":
			break
		var action = bot.act(w)
		if w.foot==w.road_count-1:
			if not w.has_secret():
				var goal = w.items.filter(func(i):return i.kind in ["font","echo"])[0]
				action = {"x":signf(goal.p.x-w.p.x)}
			elif w.near_arch():
				tick({"enter":true})
				return not app.game.hidden_room
			else:
				action = {"x":1}
		tick(action)
	return false

func check(condition, reason):
	if not condition:
		var w = app.game
		failures.append([w.index, w.difficulty, reason, app.state, w.p.round(), w.foot, w.rune])

func check_closed(w):
	# Test the old shortcuts in isolation, then discard this world.
	var probe = w.get_script().new()
	probe.start(w.index,w.difficulty)
	probe.p = probe.rune
	for pad in probe.pads:
		if pad.y == probe.rune.y and pad.x <= probe.rune.x and pad.x+pad.w >= probe.rune.x:
			probe.foot = pad.id
			break
	check(probe.pads[probe.foot].kind in ["wood","stone","ledge","grate"],"unstable perch")
	probe.actors.clear()
	probe.hazards.clear()
	for frame in 60:
		probe.step(TICK,{"attack":true,"enter":true})
	check(not probe.revealed and not probe.near_arch(),"ordinary strike opened arch")
	probe.charge = 2
	probe.step(TICK,{"pulse":true,"cast":true} if probe.chapter!=2 else {"pulse":true})
	check(not probe.revealed,"empty peal or unrelated spell opened arch")
	if probe.chapter!=4:
		probe.step(TICK,{})
		probe.charge = 3
		for frame in 50:
			probe.step(TICK,{"pulse":true})
		check(not probe.revealed,"unrelated peal opened arch")

func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("/qa/profile/"):
		quit(2)
		return
	app=Player.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.sound.levels.fx=0.
	for mode in 3:
		app.save.reset(mode)
		for id in 24:
			app._enter((id%8)*4 + id/8)
			var route = app.game
			check(not route.revealed,"already visible")
			check_closed(route)
			if not approach(route):
				check(false,"could not enter")
				continue
			var room = app.game
			var before = [route.p,route.time,route.rest_pad,route.magic.xp,route.magic.capacity()]
			tick({"enter":true})
			check(app.game==room,"held Up bounced back")
			if not explore(room):
				check(false, "reward or exit")
				continue
			check(app.game==route and before[0]==route.p and before[1]==route.time, "route changed")
			check(route.hp == room.hp and route.has_secret(), "return resources")
			if id < 8:
				check(route.magic.xp==before[3]+30 and route.magic.capacity()>=before[4]+3,"font reward")
			else:
				check(route.magic.xp==before[3] and route.magic.capacity()==before[4],"permanent bonus from echo")
				check(route.charge==6 and route.magic.mana==before[4],"echo refill")
			check(route.magic.fonts()==mini(id+1,8) and route.magic.echoes()==maxi(id-7,0),"secret count")
			var disk=Profile.new()
			disk.read_from_disk()
			check(disk.data.room==route.index and disk.data.rest==before[2],"route checkpoint")
			check(disk.data.secrets==route.magic.secrets and disk.data.xp==route.magic.xp,"reward on disk")
			app._retry()
			check(app.game.revealed and app.game.has_secret(),"remember entrance")
			app._cross_arch()
			check(not app.game.items.any(func(i):return i.kind in ["font","echo"]),"duplicate pickup")
			app._pause()
			app.focus=app.menu.find("Leave hidden room")
			app._activate()
			check(app.state=="play" and not app.game.hidden_room,"escape")
			print("Crossed ",room.Hollows.NAMES[id]," on ",app.DIFFICULTIES[mode]," with ",route.hp," hearts")
	print("Hidden room failures ",failures)
	app.sound.silence()
	await create_timer(.23).timeout
	quit(0 if failures.is_empty() else 1)
