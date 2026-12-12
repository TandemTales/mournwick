extends RefCounted

# Each warden has a distinct phrase after the interlude. Positions here are in
# arena space so the preview, collision and telegraph follow the same path.
const NAMES=["procession","stampede","vortex","foundry","refraction","solstice","murmuration","totality"]
const DURATIONS=[2.38,2.91,2.96,3.31,2.86,3.51,3.41,4.15]
const ORBITS=[0,0,9,0,0,12,0,14]

static func raised(ch: int, b) -> Vector2:
	return Vector2(800.0, [363,298,276,371,247,294,234,276][ch])

static func procession(side: float, i: int) -> Vector2:
	return Vector2(800-side*351+side*i*179,301+sin(i*0.9)*79)

static func start(w,b) -> float:
	var index=w.chapter
	var dir=b.face
	b.to=raised(index,b)
	w.sound(["tower","snarl","splash","blaze","prism","tower","caw","thunder"][index],b.p.x,-2)
	match index:
		0:
			for i in 6:
				var origin=procession(dir,i)
				var aim=Vector2(clampf(b.aim.x+dir*(i-2)*86,70,1530),645)
				w.missile(origin,(aim-origin).normalized()*368,22,"orb",0,0.58+0.24*i)
		1:
			b.to=Vector2(800+dir*550,563)
			for i in 3:
				var x=clampf(800-dir*432+dir*i*432,96,1504)
				w.missile(Vector2(x,489),Vector2.ZERO,41,"pillar",0,0.91+i*0.31,0.26)
		3:
			for i in 5:
				w.missile(Vector2(800-dir*572+dir*i*286,92),Vector2(dir*55,111),30,"bounce",1125,0.33+i*0.24,2.39)
		4:
			# A nave of light, collapsing towards the middle. Both outer
			# corridors reopen before the penultimate pair hits the floor.
			for side in [-1,1]:
				for i in 4:
					var origin=Vector2(800+(672-i*192)*side,481)
					w.missile(origin,Vector2.ZERO,51,"pillar",0,.83+.33*i,.305)
		6:
			b.to=Vector2(800+dir*611,221)
		7:
			for i in 2:
				for side in [-1,1]:
					w.missile(Vector2(800+side*(348+i*314),489),Vector2.ZERO,53,"pillar",0,1.12+.79*i,.28)
			w.wave(Vector2(800,260),w.RED,944,1.12)
	return DURATIONS[index]

# The same orbits are used for the windup on screen and the release points.
static func orbit(ch: int, b, i: int) -> Vector2:
	var a=i*TAU/ORBITS[ch]
	match ch:
		2:
			a+=b.age*1.9
			return b.p+Vector2(cos(a)*303,sin(a)*153)
		5:
			a+=(1 if i%2 else -1)*minf(1.51,b.age)*2.09
			return b.p + Vector2.RIGHT.rotated(a)*(219 if i%2 else 146)
		_:
			return b.p + Vector2.RIGHT.rotated(a-b.age*.85)*(156+62*minf(b.age,1.26))

static func _lift(b, f: float) -> void:
	var fraction=smoothstep(0.0,0.28,f)*(1-smoothstep(0.73,1.0,f))
	b.p=b.from.lerp(b.to,fraction)
	b.p.y-=sin(f*PI)*14

static func advance(w,b) -> void:
	var index=w.chapter
	var f=clampf(b.age/b.duration,0,1)
	match index:
		0:
			_lift(b,f)
			if b.pulse==0 and f>.62:
				w.missile(Vector2(b.from.x,674),Vector2(383*b.face,0),32,"wave")
				w.wave(Vector2(b.from.x,701),w.GOLD,145)
				b.pulse=1
		1:
			if f<.56:
				var u=f/.56
				b.p=b.from.lerp(b.to,smoothstep(.0,1.,u))
				b.p.y-=sin(PI*u)*340
			elif b.pulse==0:
				b.p=b.to
				b.pulse=1
				b.face*=-1
				b.pose=1
				w.sound("slam",b.p.x)
				w.wave(Vector2(b.p.x,706),w.GOLD,245)
				w.shake=11
			elif f>.712:
				if b.pose==1:
					w.sound("rush",b.p.x)
				b.pose=2
				b.p.x=lerpf(b.to.x,800+b.face*585,smoothstep(.712,1.,f))
		2,5,7:
			_lift(b,f)
			var release=[0,0,1.26,0,0,1.91,0,1.69][index]
			if b.age>=release and b.pulse==0:
				for i in ORBITS[index]:
					var origin=orbit(index,b,i)
					var d=(origin-b.p).normalized()
					match index:
						2:
							w.missile(origin,Vector2(d.x*131,42+d.y*209),21,"orb",532)
						5:
							var aim=(w.center()-origin).normalized()
							if i%2==0:
								aim=Vector2(d.x,absf(d.y)+0.42).normalized()
							w.missile(origin,aim*346,19,"shard")
						7:
							w.missile(origin,d*311,22,"orb",273)
				w.shake=7
				w.sound("cast")
				w.wave(b.p,w.GOLD,403,.49)
				b.pulse=1
			if index==7 and b.pulse==1 and f>.72:
				b.pulse=2
				for dir in [-1,1]:
					w.missile(Vector2(800,679),Vector2(dir*466,0),29,"wave")
				w.wave(Vector2(800,700),w.RED,196)
				w.sound("slam")
		3:
			var step=mini(2,floori(f*3))
			var fraction=smoothstep(.0,.4,fmod(f*3,1))
			b.p.x=lerpf(b.from.x,800+b.face*533,(step+fraction)/3.)
			b.pose=1 if fraction<.9 else 2
			if b.pulse==step and fraction>.92:
				w.wave(Vector2(b.p.x,706),w.RED,198)
				w.sound("slam",b.p.x)
				w.shake=11
				w.spray(Vector2(b.p.x,706),w.GOLD,36,447,Vector2(0,-200))
				b.pulse+=1
		4:
			_lift(b,f)
			if b.pulse<2 and f>.35+.26*b.pulse:
				for i in 5:
					var d=Vector2.DOWN.rotated(-.93+i*.465+b.pulse*.23)
					w.missile(b.p,d*357,18,"shard")
				b.pulse+=1
				w.sound("prism",b.p.x,-2)
		6:
			var pass_no=int(f>.5)
			if pass_no==1 and b.pulse==0:
				b.pulse+=1
				b.face*=-1
				b.from=b.p
				b.to=Vector2(800+b.face*575,534)
				w.sound("caw")
			var u=f*2.-pass_no
			b.p=b.from.lerp(b.to,smoothstep(.0,1.,u))
			b.p.y-=sin(u*PI)*(183 if not pass_no else -210)
			if b.cue<=b.age:
				b.cue+=.301
				w.missile(b.p,Vector2(-b.face*42,363),17,"shard",0,.503)

