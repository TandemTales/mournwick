extends SceneTree

const Run = preload("res://code/journey.gd")
const Bot=preload("res://test/journey_bot.gd")
var failures=0

func expect(value,what):
	if not value:
		failures+=1
		printerr("FAIL ",what)

func low_encounter(room,side=1):
	var w=Run.new()
	w.start(room,1)
	w.face=side
	w.p.x=w.actors[0].p.x-side*190
	return w

func test_low_strikes(room,kind):
	var tick=1.0/90
	for side in [-1,1]:
		var w=low_encounter(room,side)
		var foe=w.actors[0]
		for frame in 30:
			w.step(tick,{"attack":frame==0})
		expect(foe.kind==kind and foe.hp==foe.max,"standing whip clears "+kind)

		w=low_encounter(room,side)
		foe=w.actors[0]
		w.step(tick,{"y":1})
		w.step(tick,{"y":1,"attack":true})
		# Release both buttons before the active frames.
		for frame in 35:
			w.step(tick,{})
			expect(w.duck==(w.strike>0),"crouch lasts for the whole swing")
		expect(foe.hp==foe.max-2 and w.aim==Vector2(side,0),"low horizontal strike hits "+kind)

	var repeat=low_encounter(room)
	for frame in 56:
		repeat.step(tick,{"y":1,"attack":true})
		expect(repeat.duck,"stay low through repeated strikes")
	expect(repeat.kills==1,"two low strikes defeat a "+kind)
	repeat.step(tick,{"jump":true})
	expect(not repeat.duck and repeat.foot<0,"jump releases crouch")

	var air=low_encounter(room)
	var target=air.actors[0]
	air.p=target.p-Vector2(0,180)
	air.foot=-1
	air.coyote=0
	for frame in 18:
		air.step(tick,{"attack":true,"y":1})
	expect(not air.duck and target.hp==target.max-3 and air.v.y<0,"downward strike bounces off "+kind)

func test_standing_strike():
	var standing=Run.new()
	standing.start(0,1)
	var sailor=standing.actors[1]
	standing.foot=sailor.pad
	standing.p=sailor.p-Vector2(190,0)
	for frame in 16:
		standing.step(1.0/90,{"attack":true})
	expect(sailor.kind=="sailor" and sailor.hp==sailor.max-2,"standing whip hits sailors")

func _initialize():
	test_low_strikes(0,"hound")
	test_low_strikes(4,"spider")
	test_standing_strike()
	var args=OS.get_cmdline_user_args()
	var n=8 if args.is_empty() else int(args[0])
	var mode=int(args[1]) if args.size()>=2 else 1
	var g=Run.new()
	g.start(0,1)
	g.actors.clear()
	g.missile(g.center()+Vector2(242,-5),Vector2(-215,0))
	for i in 18:
		g.step(1.0/90,{"attack":true})
	expect(g.shots[0].friendly,"return projectile")
	g.stop=0.025
	g.step(1.0/90,{"dash":true})
	for i in 4:
		g.step(1.0/90,{})
	expect(g.dash>0,"buffer dash through impact")
	g=Run.new()
	g.start(3,1)
	g.boss.state="idle"
	g.p.x=g.boss.p.x-205
	var before=g.boss.hp
	g.strike_id+=1
	g._boss_hit(2,false)
	g.missile(g.boss.p,Vector2.RIGHT)
	g.shots[0].friendly=true
	g._step_shots(1.0/90)
	g._boss_hit(2,false)
	expect(g.boss.hp==before-6,"returned spark deals separate damage")
	g=Run.new()
	g.start(0,1)
	g.p=Vector2(608,490)
	g.foot=-1
	g.coyote=0
	var a=g.actors[0]
	a.p=Vector2(608,692)
	for i in 23:
		g.step(1.0/90,{"attack":true,"y":1,"jump":true})
	expect(g.kills==1 and g.v.y<0,"downward bounce")
	for j in n:
		var w=Run.new()
		w.start(j*4+3,mode)
		var player=Bot.new()
		var seen=[]
		for i in 16200:
			w.step(1.0/90,player.act(w))
			if w.boss.state=="act" and w.boss.move not in seen:
				seen.append(w.boss.move)
			w.messages.clear()
			if w.result!="":
				break
		print("Guardian ",j," ",w.result," at ",snapped(w.time,0.01),"s, player ",w.hp," boss ",w.boss.hp," ",seen)
		expect(w.result=="clear","guardian "+str(j))
	print("Combat failures ",failures)
	quit(1 if failures else 0)



