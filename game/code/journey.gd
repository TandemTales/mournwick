extends RefCounted

# Gameplay has no rendering or audio dependencies. Every clock is counted in seconds.
const Book = preload("res://code/chronicle.gd")
const Wardens = preload("res://code/wardens.gd")
const Bestiary = preload("res://code/bestiary.gd")
const Hollows = preload("res://code/hollows.gd")
var magic = preload("res://code/grimoire.gd").new()
var hidden_room = false
var secret_id = -1
var rune = Vector2.INF
var revealed = false
var entrance
var exits = []

const RUN = 397.0
const GRAVITY = 1950.0
const LEAP = 854.0
const CAST = 0.322
const REACH = 260.0
# Outline of the 104 px hanging bell, in local coordinates. The gold
# loop below the clapper stays upright as the bell rocks.
const BELL = [Vector2(0,-50),Vector2(17,-33),Vector2(7,-22),
	Vector2(7,-12),Vector2(17,-2),Vector2(20,18),Vector2(32,39),
	Vector2(0,48),Vector2(-32,39),Vector2(-20,18),Vector2(-17,-2),
	Vector2(-7,-12),Vector2(-7,-22),Vector2(-17,-33)]
const LOOP = Vector2(0,56)
const LOOP_RADIUS = 19.0
const DASH = 0.172
const GOLD = Color("ffd98b")
const MINT = Color("9ff9ee")
const RED = Color("ff6846")
const BONE = Color("fff1d4")
const CREATURES = {
	"hound":[3,36,22], "sailor":[5,35,67], "crow":[2,38,28], "moth":[3,37,28],
	"cantor":[5,38,63], "knight":[8,44,80], "spider":[4,30,20], "wraith":[5,33,63],
	"folio":[3,32,42], "gill":[2,40,32], "scarab":[5,52,42], "gargoyle":[6,55,57]
}
var index = 0
var chapter = 0
var arena = false
var difficulty = 1
var time = 0.0
var width = 1600.0
var road_count = 0
var pads = []
var actors = []
var items = []
var rings = []
var effects = []
var shots = []
var hazards = []
var locks = []
var lights = []
var cues = []
var messages = []
var boss = {}
var seed_value = 0
var random = RandomNumberGenerator.new()
var checkpoint = Vector2.ZERO
var respawn = Vector2.ZERO
var respawn_pad = 0
var rest_pad = 0
var result = ""
var deaths = 0
var fall_advice=""
var fall_clock=0.
var kills = 0
var letters = 0
var ashes = 0
var chain = 0
var combo = 0.0
var top_chain = 0

var p = Vector2.ZERO
var v = Vector2.ZERO
var face = 1.0
var foot = -1
var hp = 7
var max_hp = 7
var hurt_count = 0
var charge = 0
var inv = 0.0
var flinch = 0.0
var coyote = 0.0
var buffer = 0.0
var drop = 0.0
var strike = 0.0
var strike_id = 0
var aim = Vector2.RIGHT
var aim_face = 1.0
var dash = 0.0
var dash_cd = 0.0
var air_dash = true
var dash_face = 1.0
var after = []
var ringing = 0.0
var duck = false
var run_clock = 0.0
var touch_time = 0.0
var airborne = 0.0
var landing = 0.0
var hook = -1
var hooked = -1
var length = 0.0
var angle = 0.0
var angular = 0.0
var swing = 0.0
var hook_dir = 1.0
var hurt = 0.0
var flash = 0.0
var shake = 0.0
var stop = 0.0
var previous = {}
var queued = {}
var wind = 0.0
var chase = -1000.0

func start(room: int, mode: int, found: int = 0, resume_at: int = 0, salt: int = 0, hollow: bool = false) -> void:
	index = room
	difficulty = mode
	letters = found
	ashes = salt
	chapter = index / 4
	arena = index % 4 == 3
	seed_value = 29381 + room * 9191
	random.seed = seed_value
	hidden_room = hollow
	secret_id = chapter + 8 * (index % 4) if not arena else -1
	var layout = {"road":Hollows.PATHS[secret_id], "side":[], "cues":[]} if hollow else Book.score(room)
	cues = layout.cues
	var end = 0.0
	for span in layout.road:
		if span[2] >= 480:
			# Keep uphill bells within a diagonal lash from the takeoff edge.
			var high = clampf(span[1],pads[-1].y-60,pads[-1].y)
			rings.append(Vector2(end + span[2] * 0.5, high - 395))
		end += span[2]
		var kind = span[4] if span.size() >= 5 else ("stone" if span[0] >= 505 else "ledge")
		_append_pad(end, span[1], span[0], span[3], kind)
		end += span[0]
	road_count = pads.size()
	width = end
	for span in layout.side:
		_append_pad(span[0],span[1],span[2],span[3],span[4] if span.size() > 4 else "ledge")
	if hollow:
		exits = Hollows.exits(self)
	elif not arena:
		rune = Hollows.rune(self)
		revealed = has_secret()
		entrance = Hollows.new()
	_checkpoint(Vector2(216,pads[0].y),0)
	for item in items:
		if item.kind == "rest" and item.pad <= resume_at:
			item.used = true
			_checkpoint(item.p, item.pad)
	max_hp = [11,7,5][mode] + int(count_letters() / 2.0)
	hp = max_hp
	charge = 3 if arena else 2
	p = respawn
	foot = respawn_pad
	coyote = 0.113
	if arena:
		boss = Wardens.create(chapter, difficulty)
	if not hidden_room and index in [6,10,26,30]:
		chase = maxf(-640, p.x - 1190)

func has_secret() -> bool:
	return secret_id >= 0 and (magic.secrets & (1 << secret_id)) != 0

func near_arch() -> bool:
	if foot < 0 or dash > 0 or flinch > 0:
		return false
	if hidden_room:
		return p.distance_to(exits[0]) < 100 or p.distance_to(exits[1]) < 100
	return revealed and p.distance_to(rune) < 105

func _reveal():
	revealed = true
	sound("unseal", rune.x)
	wave(rune - Vector2(0, 89), MINT, 178, 0.66)
	spray(rune, MINT, 41, 177, Vector2.UP * 260, 0.82)

func count_letters() -> int:
	var n = 0
	for i in 8:
		if letters & (1<<i):
			n += 1
	return n

func _append_pad(x: float, y: float, w: float, contents: String, kind: String) -> void:
	var id = pads.size()
	var base = Vector2(x,y)
	var note_index=0
	pads.append({"x":x, "y":y, "w":w, "kind":kind, "origin":base, "delta":Vector2.ZERO,
		"wait":0.0, "gone":0.0, "id":id, "touched":false})
	for token in contents.split(" ",false):
		var fields = token.split(":")
		var name = fields[0]
		var u = float(fields[1]) / 100.0
		var extra = float(fields[2]) if fields.size()>2 else 0.0
		var point = Vector2(x+w*u,y)
		if name in CREATURES:
			var info = CREATURES[name]
			if name in ["crow","moth","wraith","folio"]:
				point.y -= extra if extra else 145
			elif name=="gill":
				point.y=918
			elif name=="gargoyle":
				point.y-=61
			var health = info[0] + (1 if difficulty == 2 else 0)
			actors.append({"kind":name,"p":point, "home":point,"pad":id, "v":Vector2.ZERO,
				"face":-1.0, "hp":health, "max":health,"rx":info[1],"ry":info[2],
				"hit":0.0,"clock":x*0.013+u,"turn":0,"state":"wait","cool":0.0,
				"last":-1,"timer":0.0,"angry":false,"stun":0.0,"knock":0.0,
				"flying":name in ["crow","moth","wraith","gill","gargoyle","folio"]})
		elif name in ["vow","seal"]:
			locks.append({"pad":id, "kind":name, "p":point, "left":x, "open":false, "count":3})
		elif name == "light":
			lights.append(point)
		elif name in ["thorns","jet","saw","bolt","weight","ray","tide"]:
			hazards.append({"kind":name,"p":point,"pad":id, "size":extra if extra else 110.0,
				"clock":u*2.0, "at":point, "live":false, "warn":0.0, "last":false, "high":0.0})
		elif name == "letter" and letters & (1<<chapter):
			continue
		elif name in ["font","echo"] and has_secret():
			continue
		else:
			var h = {"lamp":120,"rest":0,"letter":81}.get(name,80)
			point.y -= extra if extra > 0.0 else h
			# Keep bobbing and lantern flicker independent of platform travel.
			items.append({"kind":name,"p":point,"pad":id,"phase":point.x,
				"used":false,"last":-1,"timer":0.0,"pitch":note_index})
			if name=="bell":
				note_index+=1

func _checkpoint(point: Vector2, id: int) -> void:
	respawn = point
	checkpoint = point
	respawn_pad = id
	rest_pad = id

func center() -> Vector2:
	return p - Vector2(0,36 if duck else 57)

func sound(name: String, where: float = -10000.0, volume: float = 0.0) -> void:
	var distance = 0.0 if where == -10000.0 else (where - p.x)
	if absf(distance) < 1160:
		messages.append(["sfx",name,clampf(distance/1050.0,-0.78,0.78),volume-absf(distance)*0.007])

func note(name: String) -> void:
	messages.append(["note",name])

func spray(point: Vector2, color: Color, count: int, speed: float = 220, bias: Vector2 = Vector2.ZERO, life: float = 0.44) -> void:
	for i in count:
		if effects.size() > 345:
			return
		var velo = Vector2.RIGHT.rotated(random.randf_range(-PI,PI)) * speed * random.randf_range(0.12,1.0)
		var duration = life * random.randf_range(0.4,1.4)
		effects.append({"p":point, "v":velo+bias, "color":color, "size":random.randf_range(1.0,3.7),
			"age":0.0,"duration":duration, "kind":"spark"})

func wave(point: Vector2, color: Color, size: float, duration: float = 0.35, kind: String = "wave") -> void:
	effects.append({"p":point, "v":Vector2.ZERO, "color":color,"size":size,"age":0.0,"duration":duration,"kind":kind})

func impact(where: Vector2, major: bool) -> void:
	sound("break" if major else "cut", where.x)
	shake = maxf(shake,6.0 if major else 3.2)
	stop = maxf(stop,0.056 if major else 0.032)
	spray(where,GOLD,17 if major else 10,445,aim*100)
	spray(where,RED,18 if major else 6,310,Vector2(0,-80))
	wave(where,BONE,108 if major else 74,0.18,"slash")
	if major:
		wave(where,GOLD,134,0.32)

func step(dt: float, input: Dictionary) -> void:
	if result != "":
		return
	# Keep input edges during hit-stop. Releasing jump always has an effect.
	if input.get("jump",false) and not previous.get("jump",false):
		buffer = 0.135
	if stop > 0.0:
		# Short button taps during a hit still take effect on the next live tick.
		for action in ["dash","pulse","attack","cast","cycle","enter"]:
			if input.get(action,false) and not previous.get(action,false):
				queued[action]=true
		stop -= dt
		return
	if not queued.is_empty():
		input=input.merged(queued,true)
		queued.clear()
	time += dt
	magic.tick(dt)
	if input.get("cycle",false) and not previous.get("cycle",false):
		magic.cycle(self)
	if near_arch() and input.get("enter",false) and not previous.get("enter",false):
		previous = input.duplicate()
		messages.append(["arch"])
		return
	if index==2 and fmod(time+2.4,8.3)<dt:
		sound("thunder",p.x+424,-5.5)
	_step_fx(dt)
	_step_surfaces(dt)
	var was_ringing = ringing > 0
	_move(dt,input)
	var cast = false
	if hp > 0 and flinch <= 0 and input.get("cast",false) and not previous.get("cast",false):
		var ready = magic.cooldown <= 0
		magic.cast(self)
		cast = ready and magic.cooldown > 0
	previous = input.duplicate()
	if hp <= 0 or result != "":
		return
	if entrance and not revealed and entrance.opens(self,dt,cast,not was_ringing and ringing > 0):
		_reveal()
	_collect()
	_step_hazards(dt)
	if not boss.is_empty():
		Wardens.step(self,dt)
	for a in actors:
		if a.hp > 0 and absf(a.p.x-p.x)<1210:
			_think(a,dt)
	if striking():
		_hit_test()
	if ringing > 0.16:
		_pulse()
	_step_shots(dt)
	actors = actors.filter(func(a): return a.hp > 0)
	_resolve_locks()
	if p.x >= width-152 and not arena and not hidden_room and hp > 0 and p.y<=pads[road_count-1].y+25:
		# The exit overlaps some final platforms' seals. Touching the gate
		# while it is closed must not satisfy the route completion condition.
		for g in locks:
			if not g.open and g.p.x>=checkpoint.x:
				return
		result = "clear"

func _resolve_locks():
	for gate in locks:
		if gate.open or gate.p.x<checkpoint.x:
			continue
		var remaining=0
		if gate.kind=="seal":
			for a in actors:
				if a.pad!=gate.pad:
					continue
				remaining+=1
				if p.x>gate.left:
					a.angry=true
					# Keep airborne guards in reach. Their home platform can
					# be wider than the AI activation radius.
					a.p.x=clampf(a.p.x,p.x-978,p.x+978)
					if a.flying:
						a.p.y=clampf(a.p.y,164,gate.p.y-65)
		else:
			for i in items:
				if i.pad==gate.pad and i.kind=="bell" and not i.used:
					remaining+=1
		gate.count=remaining
		if remaining==0:
			gate.open=true
			sound("rest",gate.p.x)
			sound("unseal",gate.p.x,-2)
			spray(gate.p-Vector2(0,192),MINT,66,494,Vector2(0,-56),0.89)
			wave(gate.p-Vector2(0,214),GOLD,242,0.67)
			charge=mini(6,charge+1)
			if difficulty == 0:
				hp=mini(max_hp,hp+1)
		elif p.x>=gate.p.x-41:
			p.x=gate.p.x-41
			v.x=minf(v.x,0)
			dash=0
			for a in actors:
				if a.pad==gate.pad and not a.flying and a.p.x>gate.p.x-44:
					a.p.x=gate.p.x-76

func _step_fx(dt: float) -> void:
	fall_clock=maxf(0.,fall_clock-dt)
	shake = move_toward(shake,0.0,dt*41)
	flash = move_toward(flash,0.0,dt*1.9)
	hurt = move_toward(hurt,0.0,dt*1.55)
	combo = maxf(combo-dt,0)
	if combo == 0:
		chain = 0
	for i in range(effects.size()-1,-1,-1):
		var q = effects[i]
		q.age += dt
		if q.age >= q.duration:
			effects.remove_at(i)
		elif q.kind == "spark":
			q.p += q.v * dt
			q.v *= exp(-dt * 2.3)
			q.v.y += dt*390
	for i in range(after.size()-1,-1,-1):
		after[i].age += dt
		if after[i].age>0.24:
			after.remove_at(i)

func _step_surfaces(dt: float) -> void:
	for f in pads:
		var old = Vector2(f.x,f.y)
		match f.kind:
			"lift":
				f.y = f.origin.y + sin(time*2.0+f.id*2.3)*77
			"rail":
				f.x = f.origin.x + sin(time*1.72+f.id*2.3)*89
			"fall":
				if f.gone > 0:
					f.gone -= dt
					if f.gone <= 0:
						f.wait = 0
						f.y = f.origin.y
				elif f.wait > 0:
					f.wait += dt
					if f.wait >= 1.18:
						f.y += dt*1200*(f.wait-1.18)*3.0
						if foot == f.id:
							foot = -1
					if f.wait>=1.81:
						f.gone = 2.15
		f.delta = Vector2(f.x,f.y) - old
		if f.id == foot:
			p += f.delta
	for item in items:
		item.p += pads[item.pad].delta
	for a in actors:
		if not a.flying:
			a.p += pads[a.pad].delta
	if not hidden_room and index in [6,10,26,30]:
		chase = minf(width-1100, maxf(p.x-1340, chase+dt*[185,235,271][difficulty]))
		if p.x<chase+47 and inv <= 0:
			_damage(chase,1)
			chase = p.x - 380
	wind = 0.0
	if index in [24,25,26]:
		wind = sin(time*1.3) * 56.0

func _move(dt: float, input: Dictionary) -> void:
	var x = float(input.get("x",0))
	var y = float(input.get("y",0))
	var pressed = input.get("jump",false)
	inv = maxf(inv-dt,0)
	flinch = maxf(flinch-dt,0)
	landing = maxf(landing-dt,0)
	dash = maxf(dash-dt,0)
	dash_cd = maxf(dash_cd-dt,0)
	strike = maxf(strike-dt,0)
	ringing = maxf(ringing-dt,0)
	drop = maxf(drop-dt,0)
	buffer = maxf(buffer-dt,0)
	coyote = 0.114 if foot >= 0 else maxf(coyote-dt,0)
	if foot >= 0:
		air_dash = true
		airborne = 0
		hooked = -1
	else:
		airborne += dt
	if hook != -1:
		_swing(dt,pressed,x)
		return
	var can_move = flinch<=0 and dash<=0
	# Commit to the starting stance through windup, impact and recovery.
	if strike<=0:
		duck = y>0.5 and x==0 and foot>=0 and can_move
	if x!=0 and can_move and strike <= 0.22:
		face = signf(x)
	if can_move and input.get("dash",false) and not previous.get("dash",false) and dash_cd<=0 and (foot>=0 or air_dash):
		dash = DASH
		dash_face = face
		dash_cd = 0.56
		air_dash = foot>=0
		inv = maxf(inv,0.235)
		strike = 0
		duck = false
		shake = maxf(shake,2.6)
		sound("rush")
		wave(center(),MINT,90,0.26)
		can_move = false
	if can_move and buffer > 0 and coyote > 0:
		if y>0.5 and foot >= 0 and foot>=road_count:
			drop = 0.18
			v.y = 94
			p.y += 8
		else:
			v.y = -LEAP
			spray(p,Color("c4e0d9"),8,130,Vector2(0,-50))
			sound("jump")
		duck = false
		foot = -1
		buffer = 0
		coyote = 0
	if can_move and input.get("pulse",false) and not previous.get("pulse",false) and ringing<=0:
		if charge >= 3:
			charge -= 3
			ringing = 0.61
			strike = 0
			strike_id += 1
			inv = maxf(inv,0.51)
			flash = 0.29
			shake = 9
			sound("peal")
			wave(center(),MINT,515,0.49)
			wave(center(),BONE,470,0.56)
			spray(center(),MINT,58,800,Vector2.ZERO,0.55)
		else:
			sound("empty")
			note("empty")
	if can_move and input.get("attack",false) and strike<=0 and ringing<=0.13:
		if y>0 and foot>=0:
			y=0
		aim = input.get("direction",Vector2(face if x!=0 or y==0 else 0.0,y))
		aim_face = signf(aim.x) if aim.x!=0 else face
		if aim.y>0 and foot>=0:
			duck = x==0
			aim=Vector2(aim_face,0)
		aim=aim.normalized()
		strike = CAST
		strike_id += 1
		sound("lash")
	if dash>0:
		v = Vector2(dash_face*1110,0)
		if after.is_empty() or after[-1].age>0.025:
			after.append({"p":p,"face":dash_face,"age":0.0})
			spray(center(),MINT,3,165,Vector2(-170*dash_face,0),0.29)
	elif can_move:
		var speed = 0.0 if duck else x * RUN + (wind if foot<0 else 0.0)
		if foot>=0 and strike>0.12:
			speed *= 0.71
		if foot>=0 and ringing>=0.32:
			speed *= 0.4
		if absf(v.x)>RUN+100 and v.x*speed>=0 and foot<0:
			v.x = move_toward(v.x,speed,dt*4200)
		else:
			v.x = move_toward(v.x,speed,dt*(3950.0 if foot>=0 else 2680.0))
	if dash<=0:
		if not pressed and v.y < -325 and swing<=0:
			v.y = maxf(v.y+dt*4600,-525.0)
		v.y = minf(v.y + GRAVITY * dt,1160)
	swing = maxf(swing-dt,0)
	var old_y = p.y
	p += v * dt
	p.x = clampf(p.x,41.0,width-41.0)
	var old_foot = foot
	foot = -1
	if v.y >= 0:
		var best = INF
		for f in pads:
			if f.gone > 0 or (f.kind=="fall" and f.wait>=1.18) or (drop>0 and f.id>=road_count):
				continue
			if p.x < f.x-13 or p.x>f.x+f.w+13 or old_y>f.y+1.1-minf(0.0, f.delta.y) or p.y<f.y-0.01:
				continue
			if f.y < best:
				best = f.y
				foot = f.id
		if foot>=0:
			var floor_pad = pads[foot]
			p.y = floor_pad.y
			if old_foot<0 and v.y>165:
				landing = 0.086
				sound("land")
				spray(p,BONE,8,137,Vector2(0,-42),0.28)
			v.y = 0
			touch_time += dt
			if floor_pad.kind=="fall" and floor_pad.wait<=0:
				floor_pad.wait = 0.001
				sound("crack")
			if foot < road_count and floor_pad.kind in ["stone","wood","ledge","grate"] and p.x-floor_pad.x>91 and floor_pad.x+floor_pad.w-p.x>145 and _safe(floor_pad,p.x):
				respawn = p
				respawn_pad = foot
			if absf(v.x)>48 and dash<=0:
				var before = int(run_clock/4.0)
				run_clock += dt*absf(v.x)/25.5
				if int(run_clock/4.0)>before:
					_footfall(floor_pad,before)
					spray(p,Color("b8cbbd"),2,80,Vector2(-48*face,-37),0.22)
	if foot<0:
		duck = false
		touch_time = 0.0
	if p.y > 1010:
		_fall()

func _footfall(floor_pad,phase: int):
	var name="stone"
	if chapter==6:
		name="snow"
	elif floor_pad.kind=="wood":
		name="board"
	elif chapter in [3,5] or floor_pad.kind in ["grate","rail","lift"]:
		name="iron"
	sound(name+str(phase%2),p.x,-12)

func _safe(f, x: float) -> bool:
	for h in hazards:
		if h.pad==f.id and absf(h.p.x-x)<h.size*0.5+83:
			return false
	return true

func bell_angle(i: int) -> float:
	return -angle*.53 if hook==i else 0.1*sin(time*2)

func _whip_hits_bell(i: int) -> bool:
	var cord = whip_points()
	var loop = rings[i]+LOOP
	for k in range(1,cord.size()):
		var closest = Geometry2D.get_closest_point_to_segment(loop,cord[k-1],cord[k])
		if closest.distance_to(loop)<=LOOP_RADIUS+2.5:
			return true
	var pose = Transform2D(bell_angle(i),rings[i])
	return not Geometry2D.intersect_polyline_with_polygon(cord,pose*PackedVector2Array(BELL)).is_empty()

func _try_ring() -> void:
	for i in rings.size():
		if i==hooked:
			continue
		var offset = p-rings[i]
		if offset.y<=0 or absf(offset.x)>REACH+40 or not _whip_hits_bell(i):
			continue
		hook = i
		hooked = i
		hook_dir = -signf(offset.x) if absf(offset.x)>LOOP_RADIUS else face
		length = offset.length()
		angle = atan2(offset.x,offset.y)
		angular = hook_dir*maxf(485.0,absf(v.x))/length
		strike = 0
		swing = 0
		air_dash = true
		sound("link")
		wave(rings[i],GOLD,98)
		spray(rings[i],GOLD,15,220)
		break

func _swing(dt: float, held: bool, x: float) -> void:
	swing += dt
	angular += dt*(-GRAVITY*sin(angle) + x*320.0)/length
	angle += angular*dt
	var next = rings[hook]+Vector2(sin(angle),cos(angle))*length
	v = (next-p)/dt
	p = next
	face = hook_dir
	if angle*hook_dir>0.73 or (not held and swing>0.19) or swing>0.93:
		sound("jump")
		spray(p,MINT,16,160)
		v.x = hook_dir*maxf(460,minf(absf(v.x),630))
		v.y = -704.0
		hook = -1
		swing = 0.31
		inv = maxf(inv,0.18)
		buffer = 0

func _fall() -> void:
	if hp<=0:
		return
	hp -= 1
	hurt_count += 1
	sound("sink")
	shake = 8
	hurt = 0.65
	if hp<=0:
		result = "dead"
		return
	fall_clock=3.15
	fall_advice="leap"
	for i in range(road_count-1):
		var here=pads[i]
		var next=pads[i+1]
		if p.x>next.origin.x+next.w*.34:
			continue
		var distance=next.origin.x-(here.origin.x+here.w)
		if distance>=480:
			fall_advice="swing_help"
		elif here.kind=="fall":
			fall_advice="fall"
		elif here.kind=="lift" or next.kind=="lift":
			fall_advice="lift"
		elif here.kind=="rail" or next.kind=="rail":
			fall_advice="rail"
		elif distance<164:
			fall_advice="high_jump"
		break
	p = respawn
	foot = respawn_pad
	hook = -1
	hooked = -1
	buffer = 0
	v = Vector2.ZERO
	flinch = 0
	dash = 0
	strike = 0
	inv = 1.45
	if chase>-990:
		chase = minf(chase,p.x-580)
	wave(center(),MINT,145,0.6)
	spray(center(),MINT,24,250)


func _damage(source_x: float, amount: int = 1) -> void:
	if inv>0 or hp<=0 or dash>0 or result!="" or (not boss.is_empty() and boss.hp<=0):
		return
	if magic.block(self):
		return
	hp -= amount
	hurt_count += 1
	hurt = 0.53
	inv = [1.84,1.21,0.94][difficulty]
	chain = 0
	flinch = 0.168
	strike = 0
	duck = false
	hook = -1
	v = Vector2(205 if source_x < p.x else -205,-254)
	foot = -1
	shake = 10
	stop = 0.071
	sound("hurt")
	spray(center(), RED,22,330,Vector2(0,-90))
	wave(center(),RED,80,0.24,"slash")
	if hp<=0:
		result = "dead"

func _collect() -> void:
	for i in items:
		if i.used:
			continue
		var d = center().distance_to(i.p)
		# A high jump or a long swing can carry the courier over the shrine.
		# Ring as its threshold is crossed. Falling below the bridge is unsafe.
		if i.kind == "rest" and p.x>=i.p.x-58 and p.y<=i.p.y+32:
			i.used = true
			hp = max_hp
			magic.mana = magic.capacity()
			charge = maxi(charge,3)
			_checkpoint(i.p,i.pad)
			note("rested")
			sound("rest")
			wave(i.p-Vector2(0,91),MINT,220,0.7)
			spray(i.p-Vector2(0,91),MINT,38,267,Vector2(0,-120),0.68)
			messages.append(["save"])
		elif i.kind in ["letter","heart","ember","ash","font","echo"] and d<68:
			i.used = true
			match i.kind:
				"echo":
					magic.secrets |= 1 << secret_id
					magic.mana = magic.capacity()
					charge = 6
					magic.feedback = "Echo recovered   ·   Mana and sparks full"
					magic.feedback_time = 3.0
					sound("letter")
					wave(i.p, GOLD, 224, 0.84)
					messages.append(["save"])
				"font":
					magic.award(self, 30, true)
					wave(i.p, MINT, 224, 0.84)
				"letter":
					letters |= (1<<chapter)
					if count_letters()%2==0:
						max_hp+=1
					hp = max_hp
					sound("letter")
					messages.append(["letter",chapter])
				"heart":
					if hp == max_hp:
						charge = mini(6,charge+2)
					hp = mini(hp + (3 if difficulty == 0 else 2), max_hp)
					sound("heal")
				_:
					charge = mini(6,charge+1)
					ashes += 1
					sound("pick")
			wave(i.p,GOLD,109,0.42)
			spray(i.p,GOLD,24,180,Vector2(0,-90))
	if not boss.is_empty() and boss.hp<=0:
		return

func point_of(a) -> Vector2:
	return a.p if a.flying else a.p - Vector2(0,a.ry)

func striking() -> bool:
	return strike <= CAST-0.064 and strike >= 0.092

func reach() -> float:
	var t = CAST-strike
	return REACH*clampf((t-0.05)/0.062,0.0,1.0)*clampf((0.29-t)/0.082,0,1)

# The active airborne lash has the same curve in physics and on screen.
# The renderer connects its base to the animated wrist.
func whip_points(hand: Vector2 = Vector2.ZERO) -> PackedVector2Array:
	var u = CAST-strike
	var extent = reach()
	var origin = whip_origin()
	var end = origin+aim*maxf(80,extent)
	if foot<0 and striking():
		hand = origin+aim*38
		end = origin+aim*extent
	elif u<0.055:
		end = hand+Vector2(-83*aim_face,76)
	var n = aim.orthogonal()*aim_face
	var points = PackedVector2Array()
	for k in 31:
		var f = k/30.0
		var bend = sin(f*PI)*sin(f*5.2-u*30.0)*(5+54*(1.0-extent/REACH))
		points.append(hand.lerp(end,f)+n*bend)
	return points

func whip_origin() -> Vector2:
	return p - Vector2(0,34 if duck else 70)

func _in_line(where: Vector2, rx: float, ry: float) -> bool:
	var from = whip_origin()
	# Test both box axes and the normal to the cord segment.
	var half = aim*reach()*0.5
	var d = where-from-half
	var extents = Vector2(rx+16,ry+22)
	var normal = aim.orthogonal()
	return absf(d.x)<=extents.x+absf(half.x) and absf(d.y)<=extents.y+absf(half.y) and absf(d.dot(normal))<=extents.dot(normal.abs())

func _reward() -> void:
	chain += 1
	combo = 2.45
	top_chain = maxi(chain,top_chain)
	if chain%5==0:
		charge = mini(charge+1,6)

func _smite(a, amount: int, peal: bool, reflected: bool = false) -> void:
	if (not reflected and a.last == strike_id) or a.hp<=0:
		return
	if a.kind=="gill" and a.state!="leap":
		return
	if not reflected:
		a.last = strike_id
	a.hp -= amount
	a.hit = 0.15
	a.stun = maxf(a.stun, 0.165 if a.kind!="knight" else 0.067)
	a.knock = aim.x * (195.0 if not peal else 320.0)
	var point = point_of(a)
	impact(point,a.hp<=0)
	_reward()
	if not peal and aim.y>0.6 and foot<0:
		v.y = -588
		air_dash = true
		swing = 0.17
	if a.hp<=0:
		kills += 1
		magic.award(self, 10)
		ashes += 1
		if not peal:
			charge = mini(charge+1,6)
		if kills%5 == 0 and hp < max_hp and difficulty == 0:
			hp += 1
			sound("heal")
		spray(point,Color("28324b"),24,250,Vector2(0,-120),0.55)

func _boss_hit(amount: int, peal: bool, reflected: bool = false) -> void:
	var b = boss
	if (not reflected and b.last == strike_id) or b.hp<=0 or b.state in ["enter","change","veil"]:
		return
	if not reflected:
		b.last = strike_id
	b.hp = maxi(0,b.hp-amount)
	b.hit = 0.115
	var at = b.p + (center()-b.p).limit_length(b.rx)
	impact(at,peal or b.hp==0)
	_reward()
	if not peal:
		b.hits += 1
		if b.hits%2==0:
			charge = mini(charge+1,6)
		if aim.y>0.6 and foot<0:
			v.y = -596
			air_dash = true
			swing = 0.19
	if b.hp<=0:
		shots.clear()
		b.state = "fallen"
		b.timer = 2.65
		shake = 19
		flash = 0.48
		stop = 0.107
		kills += 1
		ashes += 7
		magic.award(self, 50)
		sound("vanish")
		spray(at,GOLD,104,640,Vector2(0,-205),1.42)
		wave(at,MINT,590,1.27)

func _shatter(i) -> void:
	i.used = true
	magic.recover(8)
	charge = mini(6,charge+1)
	ashes += 1
	sound("glass",i.p.x)
	spray(i.p,GOLD,26,314,Vector2(0,10),0.65)
	wave(i.p,GOLD,88,0.28)
	if difficulty == 0 and hp<max_hp and ashes%3==0:
		hp += 1
		sound("heal")

func _ring_votive(i):
	i.used=true
	i.timer=time
	sound("votive"+str(i.pitch%3),i.p.x)
	spray(i.p,GOLD,27,294,Vector2(0,-125))
	wave(i.p,MINT,155,0.61)
	charge=mini(6,charge+1)

func _hit_test() -> void:
	for a in actors:
		if a.last!=strike_id and a.hp>0 and _in_line(point_of(a),a.rx,a.ry):
			_smite(a,3 if aim.y>0.65 else 2,false)
	if not boss.is_empty() and _in_line(boss.p,boss.rx,boss.ry):
		_boss_hit(3 if aim.y>0.65 else 2,false)
	for i in items:
		if i.kind=="lamp" and not i.used and _in_line(i.p,20,36):
			_shatter(i)
		elif i.kind=="bell" and not i.used and _in_line(i.p,36,45):
			_ring_votive(i)
	for s in shots:
		if s.kind in ["orb","shard"] and s.delay<=0 and s.life>0 and not s.friendly and _in_line(s.p,s.r,s.r):
			s.friendly = true
			var direction=aim
			if arena and boss.hp>0:
				var toward=(boss.p-s.p).normalized()
				if toward.dot(aim)>0.39:
					direction=toward
			s.v = direction*885
			s.life=2.5
			s.gravity = 0.0
			spray(s.p,MINT,16,295)
			sound("link")
			charge = mini(charge+1,6)

	if foot<0 and flinch<=0 and dash<=0:
		_try_ring()

func _pulse() -> void:
	var radius = minf(515,(0.63-ringing)*1390)
	for a in actors:
		if point_of(a).distance_to(center())<radius+a.rx:
			_smite(a,6,true)
	if not boss.is_empty() and boss.p.distance_to(center())<radius+boss.rx:
		_boss_hit(6,true)
	for s in shots:
		if not s.friendly and s.p.distance_to(center()) < radius and s.kind!="pillar":
			s.life = 0
	for i in items:
		if not i.used and i.kind=="lamp" and i.p.distance_to(center())<radius:
			_shatter(i)
		elif not i.used and i.kind=="bell" and i.p.distance_to(center())<radius:
			_ring_votive(i)
		
func _think(a,dt: float) -> void:
	a.clock += dt
	a.cool -= dt
	a.hit = maxf(0,a.hit-dt)
	a.stun = maxf(0,a.stun-dt)
	a.timer -= dt
	var d = center()-point_of(a)
	var distance = d.length()
	var floor_pad = pads[a.pad]
	if distance<660 or a.hit>0:
		a.angry = true
	if not a.angry:
		if a.flying and a.kind not in ["gill","gargoyle"]:
			a.p.y = a.home.y + 24*sin(a.clock*2.7)
		return
	if a.stun<=0:
		if a.kind in Bestiary.KINDS:
			Bestiary.step(self,a,dt,d)
		elif a.flying:
			_aviary(a,dt,d)
		else:
			_stalker(a,dt,d)
	a.p.x += a.knock*dt
	a.knock *= exp(-dt*14)
	if not a.flying:
		a.p.x = clampf(a.p.x,floor_pad.x+31.0,floor_pad.x+floor_pad.w-31.0)
		a.p.y = floor_pad.y
	elif a.p.y>854 and a.kind!="gill":
		a.p.y = 854
	var reach_bonus = 44 if a.state=="rush" else 0
	if absf(d.x)<a.rx+17+reach_bonus and absf(d.y)<a.ry+(23 if duck else 41) and a.stun<=0:
		_damage(a.p.x)

func _stalker(a,dt,d) -> void:
	var far = a.kind=="cantor"
	var slow = a.kind in ["knight","sailor"]
	if a.state=="tell":
		if a.timer<=0:
			a.state = "rush"
			a.timer = 0.36 if not slow else 0.26
			if far:
				sound("cast",a.p.x)
				for j in [-1,0,1]:
					missile(point_of(a)-Vector2(0,24),d.normalized().rotated(j*0.28)*317,14)
			else:
				sound("snarl",a.p.x,-4)
		return
	if a.state=="rush":
		a.p.x += a.face*(0 if far else (462 if slow else 631))*dt
		if a.timer<0:
			a.state = "recover"
			a.timer = 0.56 if not far else 1.4
		return
	if a.state=="recover" and a.timer>0:
		return
	a.state = "walk"
	if absf(d.x)>4:
		a.face = signf(d.x)
	var trigger = 600 if far else (166 if slow else 288)
	if absf(d.x)<trigger and absf(d.y)<(310 if far else 120):
		a.state = "tell"
		a.timer = (0.72 if far else (0.50 if slow else 0.38)) * (1.18 if difficulty==0 else 1.0)
		wave(point_of(a)+Vector2(a.face*a.rx,-24),RED,53,0.35)
	else:
		a.p.x += a.face*(53 if slow or far else 137)*dt

func _aviary(a,dt,d) -> void:
	if a.state == "rush":
		a.p += a.v*dt
		if a.timer < 0:
			a.state = "rise"
			a.timer = 0.58
		return
	if a.state=="rise" and a.timer>0:
		a.p.y -= dt*260
		a.p.x += a.face*dt*121
		return
	a.face = 1.0 if d.x>0 else -1.0
	if a.state=="tell":
		if a.timer<0:
			if a.kind=="crow":
				a.v = d.normalized()*433
				a.state = "rush"
				a.timer = minf(1.21,d.length()/433+0.34)
				sound("caw",a.p.x)
			else:
				missile(a.p,d.normalized()*358,15,"shard")
				if a.kind=="wraith":
					missile(a.p,d.normalized().rotated(0.32)*339)
					missile(a.p,d.normalized().rotated(-0.32)*339)
				sound("cast",a.p.x)
				a.cool = 1.5
				a.state = "wait"
		return
	var target = center() - Vector2(a.face*(268 if a.kind=="crow" else 352),141+sin(a.clock*3.4)*50)
	a.p = a.p.move_toward(target,dt*163)
	if d.length()<494 and a.cool<=0:
		a.timer = 0.52 if a.kind=="crow" else 0.73
		a.state = "tell"
		wave(a.p,RED,69,0.48)


func missile(pos: Vector2, velocity: Vector2, radius: float = 16.0, kind: String = "orb", gravity: float = 0, delay: float = 0, life: float = 5.5) -> void:
	shots.append({"p":pos,"v":velocity,"kind":kind,"r":radius,"gravity":gravity,
		"delay":delay,"initial":delay,"life":life,"age":0.0,"friendly":false})

func _step_shots(dt: float) -> void:
	for i in range(shots.size()-1,-1,-1):
		if i>=shots.size():
			continue
		var s = shots[i]
		if s.life<=0:
			shots.remove_at(i)
			continue
		if s.delay>0:
			s.delay -= dt
			if s.delay<=0:
				wave(s.p,RED,104,0.3)
				if s.kind in ["pillar","wave"]:
					sound("slam",s.p.x,-5)
					shake = maxf(shake,3.5)
					if s.kind=="pillar":
						spray(Vector2(s.p.x,695),GOLD,24,392,Vector2(0,-300))
				else:
					sound("cast",s.p.x,-8)
			continue
		s.age += dt
		s.life -= dt
		if s.kind == "wisp":
			var goal = magic.target(self, s.p, 930)
			if goal != Vector2.INF:
				s.v = s.v.move_toward(s.p.direction_to(goal) * 810, 5900 * dt)
		s.v.y += s.gravity*dt
		s.p += s.v*dt
		if s.kind=="bounce" and s.p.y>692 and s.v.y>0:
			s.v.y = -absf(s.v.y)*0.91
			s.p.y = 692
		if s.p.y>1020 or s.p.x < -160 or s.p.x > width+160:
			s.life = 0
		if s.friendly:
			for a in actors:
				if magic.vulnerable(a) and s.p.distance_to(point_of(a))<a.rx+31:
					_smite(a,4,true,true)
					s.life = 0
					break
			if not boss.is_empty() and s.p.distance_to(boss.p)<boss.rx+42:
				_boss_hit(4,true,true)
				s.life = 0
		elif s.life>0:
			var d = (s.p-center()).abs()
			if s.kind == "pillar":
				if d.x < s.r+15 and d.y < 430:
					_damage(s.p.x)
			elif d.x < s.r+17 and d.y < s.r+(22 if duck else 39):
				_damage(s.p.x)
				if s.kind not in ["wave","bounce"]:
					s.life=0
					spray(s.p,RED,8,240)

func _step_hazards(dt: float) -> void:
	for h in hazards:
		h.p += pads[h.pad].delta
		var t = time+h.clock
		var rel = p-h.p
		h.warn = 0.0
		h.live = false
		h.at = h.p
		match h.kind:
			"thorns":
				h.high = 42
				h.live = true
			"saw":
				h.at.y -= 136+113*sin(t*2.25)
				h.live = true
				if (center()-h.at).length()<h.size+22:
					_damage(h.at.x)
				continue
			"weight":
				h.at.x += h.size*sin(t*1.85)
				h.at.y -= 61+178*pow(sin(t*1.85),2)
				h.live = true
				if (center()-h.at).length()<82:
					_damage(h.at.x)
				continue
			"jet","bolt","ray","tide":
				var cycle = fmod(t,3.35 if h.kind!="ray" else 2.81)
				h.warn = clampf((cycle-1.18)/0.93,0,1) if cycle<3.07 else 0.0
				h.live = cycle>=2.11 and cycle<3.07
				h.high = 127 if h.kind=="tide" else (208 if h.kind=="jet" else 800)
				if h.live and not h.last and absf(rel.x)<930:
					var cue={"jet":"blaze","tide":"splash","ray":"prism","bolt":"thunder"}[h.kind]
					sound(cue,h.p.x,-6)
					wave(h.p,RED,h.size,0.31)
					spray(h.p,RED,14,179,Vector2(0,-290))
				elif not h.live and cycle>=1.31 and cycle<1.31+dt and absf(rel.x)<856:
					sound("draft",h.p.x,-9)
		h.last = h.live
		if h.live and absf(rel.x)<h.size*0.5+10 and rel.y > -h.high+6 and rel.y<89:
			_damage(h.p.x)



