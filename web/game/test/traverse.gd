extends SceneTree

const Run = preload("res://code/journey.gd")
var failed = 0
var success = 0

# One live tick with the bell placed relative to the lash origin.
func check_grab(label: String, target: Vector2, aim: Vector2, elapsed: float, expected: bool, held=true, grounded=false):
	var w = Run.new()
	w.start(0,1)
	w.actors.clear()
	w.p = Vector2(450,w.pads[0].y)
	if not grounded:
		w.p.y -= 165
		w.foot = -1
		w.airborne = .3
		w.v.y = -w.GRAVITY/90
	w.rings = [w.whip_origin()+target]
	w.aim = aim.normalized()
	w.aim_face = -1 if aim.x<0 else 1
	w.strike = w.CAST-elapsed+1./90 if elapsed>0 else 0
	w.previous = {"jump":held}
	w.step(1./90,{"x":signf(target.x),"jump":held})
	if (w.hook==0)!=expected or (expected and w.strike>0):
		failed+=1
		print("FAIL bell contact ",label)

func _initialize():
	var diagonal = Vector2(1,-1)
	var bell = Vector2(150,-150)
	check_grab("jump alone",bell,diagonal,0,false)
	check_grab("windup",bell,diagonal,.04,false)
	check_grab("extending short",bell,diagonal,.08,false)
	check_grab("recovery",bell,diagonal,.26,false)
	check_grab("wrong direction",bell,Vector2.RIGHT,.15,false)
	check_grab("beyond tip",Vector2(222,-222),diagonal,.15,false)
	check_grab("loop glow only",Vector2(150,-243),diagonal,.15,false)
	check_grab("grounded",bell,diagonal,.15,false,true,true)
	check_grab("body",bell,diagonal,.15,true)
	check_grab("loop",Vector2(150,-206),diagonal,.15,true)
	check_grab("left",Vector2(-150,-150),Vector2(-1,-1),.15,true)
	check_grab("overhead",Vector2(0,-200),Vector2.UP,.15,true,false)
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
		var swings = {}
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
				var has_bell = next.origin.x-(pad.origin.x+pad.w)>=480
				if left<49:
					action.jump=true
				if w.hook!=-1:
					swings[w.hook]=true
					latched=true
				if has_bell and w.foot<0 and not latched and w.airborne>=0.26:
					action.y=-1
					action.attack=true
				if w.foot<0 and not latched and not has_bell and not pushed and gap>240 and w.airborne>=0.29:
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
		if w.result=="clear" and not fell and swings.size()==w.rings.size():
			success+=1
			print("Route ",stage," clear ",snapped(ticks/90.0,0.01)," s")
		else:
			failed+=1
			print("FAIL ",stage," ",why," pos ",w.p," span ",covered," ",w.pads[covered])
	print("Traversal passes ",success," failures ",failed)
	quit(1 if failed else 0)

