extends RefCounted

# Controller for in-engine regression runs. Uses only the player controls.
var covered=0
var latched=false
var dashed=false
var last=-1
var jump_frames=0

func act(w):
	if w.arena:
		return fight(w)
	if w.foot>=0:
		if w.foot<w.road_count:
			covered=w.foot
		dashed=false
		latched=false
	if w.hook!=-1:
		latched=true
	if w.time>0 and w.inv>1.3 and w.p==w.respawn:
		covered=w.respawn_pad
	# Demonstrate low strikes before a hound or spider can rush past, including at seals.
	if w.foot>=0:
		for a in w.actors:
			if a.kind in ["hound","spider"] and a.pad==w.foot and absf(a.p.x-w.p.x)<300:
				var toward=signf(a.p.x-w.p.x)
				if toward!=0 and w.face!=toward:
					return {"x":toward}
				return {"y":1,"attack":true}
	var action={"x":1, "attack":true}
	var gate_target = null
	for g in w.locks:
		if g.open or g.left>w.p.x+48 or g.p.x<w.checkpoint.x:
			continue
		if g.kind=="seal":
			var best=INF
			for a in w.actors:
				if a.pad!=g.pad:
					continue
				var d=w.point_of(a)-w.center()
				if d.length()<best:
					best=d.length()
					gate_target=w.point_of(a)
		else:
			for item in w.items:
				if item.kind=="bell" and item.pad==g.pad and not item.used:
					gate_target=item.p
					break
		if gate_target!=null:
			var offset=gate_target-w.center()
			var go=signf(offset.x)
			action.x=go
			if absf(offset.x)<181 and go==w.face:
				action.x=0
			if offset.y< -73:
				if absf(offset.x)<61:
					action.x=0
					action.y=-1
				elif absf(offset.x)<270:
					action.y=-1
					action.x=go
			if w.charge>=3 and offset.length()<314 and w.ringing<=0:
				action.pulse=true
			if absf(offset.x)<110 and offset.y< -240:
				action.jump=true
			return action
	for h in w.hazards:
		var distance=h.p.x-w.p.x
		if distance>0 and distance<125 and w.foot>=0 and h.pad==w.foot and w.dash_cd<=0 and (h.live or h.warn>=0.58):
			action.dash=true
	# On Penitent, spend sparks defensively before flyers can interrupt a jump.
	if w.difficulty==2 and w.charge>=3 and w.ringing<=0:
		for a in w.actors:
			if a.flying and (a.p-w.p).length()<439 and a.state in ["tell","rush","wait"]:
				action.pulse=true
				break
	var pad = w.pads[covered]
	var left = pad.x+pad.w-w.p.x
	if covered<w.road_count-1:
		var next=w.pads[covered+1]
		var gap=next.x-(pad.x+pad.w)
		var bell=next.origin.x-(pad.origin.x+pad.w)>=480
		if left<45:
			action.jump=true
			action.attack=false
			if bell and w.foot<0 and not latched and w.airborne>=0.26:
				action.y=-1
				action.attack=true
		if left<209 and left>44 and w.foot>=0:
			action.attack=false
			action.dash=false
		if w.foot<0 and not latched and not bell and not dashed and gap>234 and w.airborne>=0.32:
			dashed=true
			action.dash=true
		if w.foot<0 and not latched and not bell and not dashed and w.v.y>61 and w.p.x<next.x-80:
			action.dash=true
			dashed=true
	return action

func fight(w):
	var b=w.boss
	var d=b.p.x-w.p.x
	var h=1 if d>0 else -1
	var go=h if (absf(d)>211 or w.face!=h) else (-h if absf(d)<127 and w.inv<=0 else 0)
	var dodge=false
	var leap=false
	var incoming=false
	for s in w.shots:
		if s.kind=="pillar" and s.delay<.15 and s.delay>0 and absf(s.p.x-w.p.x)<s.r+31:
			incoming=true
		if s.delay>0 or s.friendly:
			continue
		if (s.p+s.v*.13).distance_to(w.center())<s.r+70 and s.kind in ["bounce","wave"]:
			incoming=true
		if absf(s.p.x-w.p.x)<153 and s.p.y>555:
			leap=true
	if w.foot<0:
		leap=true
	if b.state=="act" and absf(d)<242 and b.move in ["charge","sweep","reap","march"]:
		dodge=true
		go=h
	var use_peal=b.state=="idle" and absf(d)<400
	if w.difficulty==2:
		if b.state=="act" and b.move in ["foundry","stampede","murmuration"] and absf(d)<217 and w.inv<.08:
			dodge=true
			go=h
		if incoming and w.inv<.11:
			if w.charge>=3 and w.ringing<=0:
				dodge=false
				use_peal=true
			elif w.dash_cd<=0:
				dodge=true
				go=h if absf(d)>351 else -h
	return {"x":go,"attack":true,"jump":leap,"dash":dodge,"pulse":use_peal and w.charge>=3}


