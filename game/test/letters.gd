extends SceneTree

const Journey=preload("res://code/journey.gd")

# Each backtrack is launched from a reachable span that was already crossed in
# the traversal test. No teleport, damage overrides or fake pickup after launch.
func _initialize():
	var args=OS.get_cmdline_user_args()
	var count=int(args[0]) if not args.is_empty() else 8
	var fails=[]
	for j in count:
		var w=Journey.new()
		w.start(j*4+1,1)
		var bridges=w.pads.slice(w.road_count)
		var start=[3,2,2,2,2,2,2,2][j]
		var from=w.pads[start]
		w.foot=start
		w.p=Vector2(from.x+147,from.y)
		w.respawn=w.p
		w.respawn_pad=start
		var phase=0
		var tapped=false
		var dashed=false
		var landed=0.0
		for tick in 1020:
			if w.result!="" or w.letters:
				break
			var target=bridges[phase]
			var a={"x":-1}
			if w.foot>=0:
				var f=w.pads[w.foot]
				if w.foot==target.id and phase==0:
					phase=1
				tapped=false
				dashed=false
				if w.p.x<f.x+62:
					a.jump=true
					tapped=true
			else:
				a.jump=tapped
				if not dashed and w.v.y>=-240 and w.p.x-target.x-target.w>107:
					a.dash=true
					dashed=true
				if w.p.x<target.x+target.w*.54:
					a.x=0
			w.step(1.0/90,a)
			w.messages.clear()
		print("Letter ",j," found ",w.letters!=0," pos ",w.p," hp ",w.hp)
		if not w.letters:
			fails.append(j)
	print("Letter failures ",fails)
	quit(0 if fails.is_empty() else 1)

