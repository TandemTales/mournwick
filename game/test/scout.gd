extends SceneTree

# Spot sound, movement and attack cues in the live clips for the gameplay reel.
const Guide=preload("res://code/guide.gd")
func _initialize():
	for i in 32:
		var g=Guide.new()
		g.choices(i,1)
		g.load_clip(0)
		var w=g.reset_world()
		var events=[]
		var hook=-1
		var state=""
		var charge=w.charge
		var hp=w.hp
		for j in g.clip.size():
			g.advance(w)
			var stamp="%.1f"%[j/90.]
			if w.hook!=hook and w.hook!=-1:events.append(stamp+" swing")
			hook=w.hook
			if hp>w.hp:events.append(stamp+" hurt")
			hp=w.hp
			if w.charge<charge:events.append(stamp+" peal")
			charge=w.charge
			if w.arena:
				if w.boss.state!=state and w.boss.state=="act":events.append(stamp+" "+w.boss.move)
				state=w.boss.state
			else:
				for e in w.messages:
					if e[0]=="sfx" and e[1] in ["rest","break","link","blaze","prism","votive0","splash","scream","roar","thunder"]:
						events.append(stamp+" "+e[1])
			w.messages.clear()
		print("%02d %2d  "%[i,g.clip.size()/90],", ".join(events))
	quit()
