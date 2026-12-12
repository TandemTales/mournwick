extends RefCounted


const Passions=preload("res://code/passions.gd")

# Movement and attack scores. A second score takes over at half health.
const SCORE = [
	[["wake","sweep","lantern","drift"],["toll","sweep","wake","lantern","sweep"]],
	[["bound","roots","charge","briar"],["roots","charge","briar","bound","charge"]],
	[["ebb","rain","dive","spout"],["rain","ebb","dive","tide","spout"]],
	[["hammer","cinders","march","hammer"],["kiln","march","cinders","hammer","charge"]],
	[["prism","choir","dive","veil"],["glass","prism","veil","choir","dive"]],
	[["orbit","pendulum","chime","turn"],["turn","orbit","chime","pendulum","orbit"]],
	[["flock","dive","veil","feather"],["flock","feather","dive","dive","storm"]],
	[["reap","toll","crown","veil","lantern"],["eclipse","reap","glass","crown","toll","veil","reap"]]
]
const HPS = [61,73,84,94,107,119,130,155]
const BASE_Y = [553,563,550,531,516,521,534,523]
const RX = [66,110,84,98,82,112,83,87]
const RY = [142,125,146,170,135,126,147,169]

static func create(ch: int, difficulty: int) -> Dictionary:
	var health = int(HPS[ch] * [0.76,1.0,1.22][difficulty])
	return {"p":Vector2(1210,BASE_Y[ch]),"face":-1,"max":health,"hp":health,
		"rx":RX[ch],"ry":RY[ch],"state":"enter","clock":0.0,"timer":1.76,"duration":1.76,
		"hit":0.0,"move":"","phase":0,"bar":0,"last":-1,"hits":0,"aim":Vector2.ZERO,
		"from":Vector2.ZERO,"to":Vector2.ZERO,"pulse":0,"cue":0.0,"age":0.0,"pose":0,
		"shadows":[],"rate":[1.18,1.0,0.89][difficulty],"lift":0.0,"fade":1.0}

static func change(b: Dictionary, state: String, t: float) -> void:
	b.state = state
	b.timer = t
	b.duration = t
	b.age = 0.0
	b.pulse = 0
	b.cue = 0.0

static func step(w,dt: float) -> void:
	var b = w.boss
	b.clock += dt
	b.hit = maxf(0,b.hit-dt)
	b.timer -= dt
	b.age += dt
	var ch = w.chapter
	var base = BASE_Y[ch]
	var form = b.state
	for shadow in b.shadows:
		shadow.age+=dt
	if b.shadows.size()>0 and b.shadows.front().age>.28:
		b.shadows.pop_front()
	if b.hp<=0:
		b.pose = 1
		b.fade = clampf(b.timer/2.16,0.0,1.0)
		b.p.y -= 20*dt
		if b.cue <= b.age and b.timer>0.4:
			b.cue += 0.132
			var at = b.p+Vector2(w.random.randf_range(-100,100),w.random.randf_range(-165,165))
			w.spray(at,w.GOLD,19,325,Vector2(0,-150))
			w.wave(at,w.MINT,154,0.59)
		if b.timer<=0:
			w.result = "clear"
		return
	if b.hp*2<=b.max and not b.phase and form!="act":
		b.phase=1
		b.bar=0
		b.pose=1
		b.from=b.p
		w.shots.clear()
		w.wave(b.p,w.RED,505,0.87)
		w.spray(b.p,w.RED,90,420)
		w.shake=13
		w.sound("voice"+str(ch),b.p.x,-2.0)
		change(b,"change",1.34)
		return
	var bob = sin(b.clock*2.65)*12.0 if not ch in [1,3] else 0.0
	match form:
		"enter","change":
			if form=="enter":
				b.fade=clampf(b.age*1.87,0,1)
			b.p.y = base + bob
			b.face = -1 if b.p.x>w.p.x else 1
			if b.timer<=0:
				change(b,"idle",0.49)
			return
		"idle":
			b.pose = 0
			b.face = -1 if b.p.x>w.p.x else 1
			b.p.y = lerpf(b.p.y,base+bob,dt*6.5)
			if absf(w.p.x-b.p.x)>308:
				b.p.x += b.face*dt*(122.0+35*b.phase)
			if b.timer<=0:
				var score = SCORE[ch][b.phase]
				b.move = Passions.NAMES[ch] if b.phase and b.bar%(score.size()+1)==0 else score[(b.bar-b.phase)%score.size()]
				b.bar += 1
				b.aim = w.center()
				b.from = b.p
				b.to = Vector2(192 if b.p.x>800 else 1408,base)
				b.pose = 1
				var prep = 0.71 if b.move in ["reap","dive","charge","sweep","hammer","bound","march"] else 0.59
				if b.move in Passions.NAMES:
					prep=0.91
				change(b,"warn",prep*b.rate)
				w.sound("draw",b.p.x)
				w.wave(b.p,w.RED,167,0.52)
		"warn":
			b.p.y = base + bob - (1.0 - b.timer/b.duration)*19
			if b.timer<=0:
				_start(w,b)
		"act","veil":
			_act(w,b)
	if b.state in ["warn","idle","act"] and b.fade>0.6:
		var d = (w.center()-b.p).abs()
		var factor = 1.02 if b.state=="act" else 0.76
		if d.x<b.rx*factor+12 and d.y<b.ry*0.84+37:
			w._damage(b.p.x)

static func _start(w,b) -> void:
	var t = 0.82
	b.pose=2
	b.from = b.p
	w.sound("cast",b.p.x)
	if b.move in Passions.NAMES:
		t=Passions.start(w,b)
		change(b,"act",t)
		return
	match b.move:
		"charge","sweep","reap","march","dive","bound":
			t = {"sweep":1.48,"charge":1.05,"reap":0.94,"march":2.38,"dive":1.09,"bound":1.47}[b.move]
			b.face = signf(b.to.x-b.from.x)
			w.sound("rush",b.p.x)
			if b.move=="reap":
				w.missile(b.p+Vector2(b.face*135,-125),Vector2(b.face*671,0),27,"shard")
		"toll","roots","spout","glass","chime","storm","kiln","eclipse":
			var spacing = 288 if b.phase else 353
			var n = 2 if b.phase else 1
			for j in range(-n,n+1):
				var x = b.aim.x + j*spacing
				if x>=0 and x<=1600:
					w.missile(Vector2(x,489),Vector2.ZERO,46,"pillar",0,0.91+abs(j)*0.12,0.31)
			if b.move in ["storm","eclipse","kiln"]:
				w.missile(Vector2(b.p.x,674),Vector2(b.face*405,0),33,"wave")
			t = 1.13
		"wake","hammer","tide":
			var speed = 403 if b.move=="wake" else 522
			for side in [-1,1]:
				w.missile(Vector2(b.p.x,678),Vector2(side*speed,0),31,"wave")
				if b.phase or b.move=="hammer":
					w.missile(Vector2(b.p.x,678),Vector2(side*speed,0),31,"wave",0,0.94)
			w.wave(Vector2(b.p.x,700),w.RED,179)
			w.shake = 11
			w.sound("slam")
		"lantern","briar","crown","choir":
			var count = 5 if b.phase else 3
			var aim = (b.aim-b.p).normalized()
			for j in count:
				var a = (j-(count-1)*0.5)*0.31
				w.missile(b.p,aim.rotated(a)*(302+w.chapter*13),19)
			t=0.94
		"cinders","pendulum","ebb":
			for j in (4 if b.phase else 3):
				w.missile(b.p,Vector2(b.face*(274+j*84),-408+j*50),22,"bounce",788,0.17*j)
			t=1.05
		"prism","turn","orbit":
			t=1.84
		"rain","feather","flock":
			for i in (9 if b.phase else 6):
				w.missile(Vector2(fposmod(b.aim.x+i*425,1550)+25,40),Vector2(-100+25*i,503),15,"shard",0,i*0.117)
			t=1.20
		"veil","drift":
			b.to = Vector2(clampf(w.p.x+(-332.0 if w.p.x>800 else 332.0),170,1430),BASE_Y[w.chapter])
			t=0.85
	change(b,"veil" if b.move in ["veil","drift"] else "act",t)

static func _act(w,b) -> void:
	var f = clampf(b.age/b.duration,0,1)
	var old=b.p
	if b.move in Passions.NAMES:
		Passions.advance(w,b)
	elif b.state=="veil":
		b.fade=absf(f-0.5)*2
		b.p=b.from.lerp(b.to,smoothstep(0.25,0.75,f))
		b.pose=0
		if b.cue<=b.age:
			b.cue+=0.06
			w.spray(b.p,w.MINT,5,160)
	elif b.move in ["charge","sweep","reap","dive","march","bound"]:
		b.p = b.from.lerp(b.to,smoothstep(0.0,1.0,f))
		if b.move in ["dive","bound"]:
			b.p.y -= sin(f*PI)*(305 if b.move=="bound" else 410)
		if b.move=="march" and b.cue<=b.age:
			b.cue+=0.62
			w.shake=6
			w.sound("slam",b.p.x)
			w.wave(Vector2(b.p.x,696),w.GOLD,152)
			w.missile(Vector2(b.p.x,667),Vector2(b.face*394,-210),23,"bounce",1300)
		if b.timer<=0 and b.move in ["bound","dive"]:
			w.shake=10
			w.sound("slam")
			w.wave(Vector2(b.p.x,696),w.GOLD,204)
			if b.phase:
				w.missile(Vector2(b.p.x,680),Vector2(-b.face*437,0),28,"wave")
	elif b.move in ["prism","turn","orbit"] and b.cue<=b.age:
		b.cue+=0.205
		var trajectory = Vector2(b.face,0).rotated(sin(b.age*4.0)*0.8)
		if b.move=="orbit":
			trajectory = Vector2.RIGHT.rotated(b.pulse*0.73)
		b.pulse+=1
		w.missile(b.p,trajectory*324,17,"shard")
		if b.move=="orbit":
			w.missile(b.p,-trajectory*324,17)
		w.sound("cast",b.p.x,-6)
	if old.distance_to(b.p)>6.7 and (b.shadows.size()==0 or b.shadows.back().age>0.047):
		b.shadows.append({"p":old,"age":0.0,"face":b.face,"pose":b.pose})
	if b.timer<=0:
		b.fade=1.0
		b.pose=0
		change(b,"idle",(0.86-0.21*b.phase)*b.rate)


