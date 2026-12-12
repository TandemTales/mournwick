extends SceneTree

# Walk all main routes with live enemies. For every skipped object, run a
# targeted second attempt from the entrance. Side branches use ledges.gd.
const Journey=preload("res://code/journey.gd")
const Driver=preload("res://test/journey_bot.gd")
var failed=[]
var stats={}
var other=0
var targeted=0

func _initialize():
	for level in 32:
		if level%4==3:
			continue
		var w=play(level,-1)
		for i in w.items.size():
			var goal=w.items[i]
			if goal.pad>=w.road_count:
				other+=1
				continue
			stats[goal.kind]=stats.get(goal.kind,0)+1
			if not goal.used:
				targeted+=1
				var again=play(level,i)
				if not again.items[i].used:
					failed.append([level,i,goal.kind,goal.pad])
	print("Main path interactions ",stats,"  side routes ",other,"  targeted ",targeted,"  failures ",failed)
	quit(0 if failed.is_empty() else 1)

func play(level,id):
	var w=Journey.new()
	w.start(level,1)
	var bot=Driver.new()
	for j in 7200:
		var action=bot.act(w)
		if id>=0:
			var goal=w.items[id]
			if goal.used:
				break
			if w.foot==goal.pad or (bot.covered==goal.pad and w.foot<0):
				var d=goal.p-w.center()
				if goal.kind in ["heart","ember","rest","ash"]:
					action={"x":signf(d.x),"attack":true}
				elif goal.kind=="lamp":
					action={"x":signf(d.x),"attack":true,"pulse":w.charge>=3 and absf(d.x)<365}
					if absf(d.x)<105:
						action.x=0
						action.y=-1
		w.step(1./90,action)
		w.messages.clear()
		if w.result!="":
			break
	return w

