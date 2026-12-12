extends SceneTree

const Run = preload("res://code/journey.gd")
var failed = 0
var success = 0

func _initialize():
	var args = OS.get_cmdline_user_args()
	var end = 32 if args.is_empty() else int(args[0])
	for stage in end:
		if stage%4==3:
			continue
		var w = Run.new()
		w.start(stage,1)
		var covered = 0
		var pushed = false
		var fell = 0
		var latched = false
		var why = ""
		var ticks = 0
		w.actors.clear()
		w.locks.clear()
		w.hazards.clear()
		w.inv = 500
		for tick in range(9000):
			ticks=tick
			if w.foot>=0:
				covered = maxi(covered,w.foot) if w.foot<w.road_count else covered
				pushed=false
				latched=false
			var pad = w.pads[covered]
			var left = pad.x+pad.w-w.p.x
			var action={"x":1}
			if covered<w.road_count-1:
				var next = w.pads[covered+1]
				var gap = next.x-(pad.x+pad.w)
				if left<49:
					action.jump=true
				if w.hook!=-1:
					latched=true
				if w.foot<0 and not latched and gap<480 and not pushed and gap>240 and w.airborne>=0.29:
					pushed=true
					action.dash=true
			w.step(1.0/90,action)
			for m in w.messages:
				if m[0]=="sfx" and m[1]=="sink":
					fell+=1
					why="fell at span %s" % covered
			w.messages.clear()
			if w.result!="" or fell>0:
				break
		if w.result=="clear" and not fell:
			success+=1
			print("Route ",stage," clear ",snapped(ticks/90.0,0.01)," s")
		else:
			failed+=1
			print("FAIL ",stage," ",why," pos ",w.p," span ",covered," ",w.pads[covered])
	print("Traversal passes ",success," failures ",failed)
	quit(1 if failed else 0)

