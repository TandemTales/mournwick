extends SceneTree

const Run = preload("res://code/journey.gd")
const Bot=preload("res://test/journey_bot.gd")
var failures=0

func expect(value,what):
	if not value:
		failures+=1
		printerr("FAIL ",what)

func _initialize():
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



