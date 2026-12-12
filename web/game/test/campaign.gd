extends SceneTree

const Run = preload("res://code/journey.gd")
const Bot = preload("res://test/journey_bot.gd")

func _initialize():
	var args=OS.get_cmdline_user_args()
	var end=int(args[0]) if not args.is_empty() else 32
	var mode=int(args[1]) if args.size()>1 else 1
	var start=int(args[2]) if args.size()>2 else 0
	var successes=0
	var fail=[]
	var time=0.0
	for j in range(start,end):
		var w=Run.new()
		w.start(j,mode)
		var bot=Bot.new()
		var falls=0
		var missed=0
		var last_x=0.0
		for tick in 14500:
			var actions=bot.act(w)
			w.step(1.0/90,actions)
			if args.size()>3 and tick%10==0 and w.p.x>=float(args[3]):
				print("%04d" % tick,"  ",w.foot,"    ",w.p.round()," ",w.v.round()," hp ",w.hp," hook ",w.hook," ",actions)
			for m in w.messages:
				if m[0]=="sfx" and m[1]=="sink":
					falls+=1
			w.messages.clear()
			if w.result!="":
				break
			if absf(w.p.x-last_x)<1.0:
				missed+=1
			else:
				missed=0
			if not w.arena and missed>590:
				break
			last_x=w.p.x
		if w.result=="clear":
			successes+=1
		else:
			fail.append(j)
			print("  failure at ",w.p," span ",bot.covered," locks ",w.locks)
		print(j," ",w.result," in ",snapped(w.time,0.01)," s, ",w.hp," hp, ",w.kills," kills, ",falls," falls")
		time+=w.time
	print("Success ",successes,"/",end," failed ",fail,". Time ",snapped(time,0.1))
	quit(1 if fail.size() else 0)

