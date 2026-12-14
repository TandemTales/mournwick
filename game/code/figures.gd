extends "res://code/magic.gd"

# This layer alone receives the lights at actor height. Keeping weather
# separate lets particles cross in front of the characters without relighting.
var stage
var mist
var heroine
var lighting=ShaderMaterial.new()

func _ready():
	super()
	stage=get_parent()
	root=stage.root
	lighting.shader=preload("res://shaders/figures.gdshader")
	material=lighting

func _draw():
	w=root.game
	if w==null:
		return
	t=w.time
	cam=stage.cam
	chapter=w.chapter
	mist=stage.mist
	heroine=stage.heroine
	_lights()
	if not w.boss.is_empty():
		_warden()
	for a in w.actors:
		if absf(a.p.x-cam.x-800)<1010:
			_enemy(a)
	_courier()

const WRAITH_EDGES=[0,443.5,850,1268,1774]

func _sprite(key: String, n: int, at: Vector2, size: float, pivot: Vector2, dir: float, tint: Color=Color.WHITE, rot: float=0):
	var r=Rect2((n%4)*443.5,(n/4)*443.5,443.5,443.5)
	if key=="creatures":
		r.position.y=0 if n<4 else 371
		r.size.y=360 if n<4 else 510
		pivot.y=0.95
	if key=="wings" and n==2:
		r.size.y+=46
	if key=="wings" and n==6:
		r.position.y+=55
		pivot.y-=55.0/443.5
		r.size.y-=55
	if key=="wings" and n==4:
		r.position.y-=17
		pivot.y+=17.0/443.5
	if key=="wings":
		pivot.y*=443.5/r.size.y
	if key=="guard" and n>=4:
		# The wraith poses aren't evenly spaced. Keep the original anchor
		# in sheet pixels when trimming each pose to the transparent gaps.
		var pose=n-4
		var anchor=r.position.x+pivot.x*r.size.x
		r.position.x=WRAITH_EDGES[pose]
		r.size.x=WRAITH_EDGES[pose+1]-r.position.x
		pivot.x=(anchor-r.position.x)/r.size.x
	piece(key,r,at,r.size*(size/443.5),pivot,tint,dir,rot)

func _enemy(a):
	var at=a.p-cam
	var c=w.point_of(a)-cam
	if not a.flying and a.kind!="gill" and absf(a.p.y-w.pads[a.pad].y)<18.:
		glow(at,1.94*a.rx,Color.BLACK,.86,.162)
	var col=Color(2.9,1.8,1.5) if a.hit>0.07 else Color("dddde9")
	if a.stun > 0.18:
		col=Color("82d9ff")
		glow(c,a.rx*2.8,AQUA,0.39)
		for j in 5:
			jewel(c+Vector2(sin(j*4.2)*a.rx,cos(j*2.8+t)*a.ry),9,AQUA,0.31)
	if a.kind in w.Bestiary.KINDS:
		w.Bestiary.paint(self,a,at,col)
		if a.kind=="gill" and a.state!="leap":
			return
	if a.state=="tell":
		glow(c,119,RED,0.5)
	var frame=int(a.clock*8.3)%4
	if a.state=="rush":
		frame=3
	if a.state=="tell":
		frame=2
	if a.kind in w.Bestiary.KINDS:
		pass
	elif a.kind=="spider":
		_sprite("creatures",[0,1,3,1][frame] if a.state!="rush" else 2,at,76,Vector2(0.49,0.8),a.face,col)
	elif a.kind=="cantor":
		_sprite("creatures",6 if a.state=="tell" else (7 if a.state=="rush" else 4+int(a.state=="recover")),at,151,Vector2(0.51,0.93),a.face,col)
	elif a.kind=="knight":
		_sprite("guard",frame if a.state in ["tell","rush"] else (frame%2),at,186,Vector2(0.49,0.97),a.face,col)
	elif a.kind=="wraith":
		glow(at,122,AQUA,0.22)
		_sprite("guard",6 if a.state=="tell" else 4+(frame%2),at,144,Vector2(0.55,0.48),a.face,col)
	elif a.flying:
		var moth=a.kind=="moth"
		_sprite("wings",frame+(4 if moth else 0),at,116 if moth else 129,Vector2(0.64,0.57),a.face,col)
	elif a.kind=="hound":
		var anchor=[Vector2(0.55,0.688),Vector2(0.51,0.801),Vector2(0.54,0.802),Vector2(0.54,0.797)][frame]
		_sprite("hunger",frame,at,96,anchor,a.face,col)
	else:
		_sprite("hunger",4+frame,at,157,Vector2(0.50,0.923),a.face,col)
	if a.state=="tell":
		var warn=c+Vector2(a.rx*a.face,-14)
		glow(warn,56,RED,0.8)
		jewel(warn,11,WHITE,0.5)
		line(warn-Vector2(27,0),warn+Vector2(27,0),Color(RED,0.87),2)
	if a.hp<a.max:
		var point=c-Vector2(0,a.ry+25)
		line(point-Vector2(25,0),point+Vector2(25,0),INK,6)
		line(point-Vector2(24,0),point+Vector2(-24+48.0*a.hp/a.max,0),RED,2.4)
	for lock in w.locks:
		if not lock.open and lock.kind=="seal" and lock.pad==a.pad and lock.p.x>w.checkpoint.x:
			var mark=c-Vector2(0,a.ry+47)
			glow(mark,47,RED,0.58)
			jewel(mark,10,RED)
			jewel(mark,6,WHITE)
			break

func _warden():
	var b=w.boss
	var at=b.p-cam
	var col=Color(3.0,1.7,1.5,b.fade) if b.hit>0.041 else Color(1,1,1,b.fade)
	glow(at,279,AMBER if b.phase else mist,0.35*b.fade,1.24)
	for trail in b.shadows:
		var echo=b.duplicate()
		echo.face=trail.face
		echo.pose=trail.pose
		echo.fade=b.fade*(1.-trail.age/.28)*.31
		_body(echo,trail.p-cam,Color(1.0,.48,.29,echo.fade),true)
	if b.phase and b.hp:
		var where=at+Vector2(0,-27)
		var pulse=.5+.5*sin(t*4.37)
		ring(where,184+13*pulse,Color(RED,b.fade*.36),1.7)
		for j in range(15):
			var f=fposmod(t*.33+j/15.,1.)
			var angle=t*1.3+j*TAU/15.
			var axis=Vector2.RIGHT.rotated(angle)
			var p=where+axis*(193+sin(f*PI)*26)
			var alpha=sin(f*PI)*b.fade
			glow(p,35,AMBER,alpha*.47)
			line(p,p+axis.orthogonal()*19,Color(GOLD,.72*alpha),1.35)
	_body(b,at,col)
	_portent(b,at)

func _body(b,at,col,echo=false):
	var tilt=sin(b.clock*2.65)*.028 if chapter not in [1,3] else 0.0
	if b.state=="warn":
		tilt-=b.face*smoothstep(.0,1.,b.age/b.duration)*.049
	elif b.state=="act":
		tilt+=b.face*exp(-b.age*6.2)*.089
	elif b.hp==0:
		tilt-=b.face*.21*(1.-b.fade)
	var r=[Rect2(0,0,406,887),Rect2(414,0,573,883),Rect2(999,0,775,887)][b.pose]
	if chapter==1:
		r=[Rect2(0,0,670,719),Rect2(684,0,644,719),Rect2(1332,0,766,719)][b.pose]
		piece("hart",r,at+Vector2(0,b.ry+23),r.size*0.51,Vector2(0.54,0.967),col,b.face,tilt)
		glow(at+Vector2(b.face*34,-1),80,RED,0.42*b.fade)
	elif chapter==2:
		r=[Rect2(0,0,573,724),Rect2(583,0,626,724),Rect2(1246,0,926,724)][b.pose]
		piece("siren",r,at,r.size*0.474,Vector2(0.54,0.54),col,b.face,tilt)
		glow(at+Vector2(0,120),136,AQUA,0.26*b.fade)
	elif chapter==3:
		r=[Rect2(0,0,634,771),Rect2(648,0,630,771),Rect2(1316,0,725,771)][b.pose]
		var heel=Vector2(at.x,712-cam.y)
		glow(heel,185,Color.BLACK,0.89*b.fade,0.14)
		piece("giant",r,heel,r.size*0.526,Vector2(0.5,0.966),col,b.face,tilt)
		glow(at+Vector2(49*b.face,28),169,AMBER,(0.42+sin(t*15)*0.07)*b.fade)
	elif chapter==4:
		r=[Rect2(58,0,440,740),Rect2(621,0,721,740),Rect2(1360,0,766,740)][b.pose]
		piece("seraph",r,at,r.size*0.534,Vector2(0.61,0.526),col,b.face,tilt)
		glow(at+Vector2(0,-96),134,GOLD,0.26*b.fade)
	elif chapter==5:
		r=[Rect2(0,0,580,749),Rect2(599,0,728,749),Rect2(1330,0,768,749)][b.pose]
		var center=at-Vector2(0,27)
		for i in (0 if echo else 3):
			var alpha=b.clock*(0.51+i*0.12)*(-1 if i==1 else 1)
			var radius=176+i*24
			ring(center,radius,Color(GOLD,0.34*b.fade),1.2)
			for k in 4:
				var satellite=center+Vector2.RIGHT.rotated(alpha+k*PI/2)*radius
				jewel(satellite,7,Color(GOLD,0.72*b.fade))
				glow(satellite,46,GOLD,0.29*b.fade)
		piece("orrery",r,at,r.size*0.503,Vector2([0.63,0.60,0.51][b.pose],0.53),col,b.face,tilt)
		glow(center,104,GOLD,(0.31+0.1*sin(t*9))*b.fade)
	elif chapter==6:
		r=[Rect2(0,0,575,763),Rect2(596,0,685,763),Rect2(1300,0,761,763)][b.pose]
		piece("queen",r,at,r.size*0.554,Vector2([0.63,0.571,0.633][b.pose],0.54),col,b.face,tilt)
		glow(at+Vector2(0,137),149,AQUA,0.26*b.fade,0.48)
	elif chapter==7:
		r=[Rect2(0,0,482,724),Rect2(533,0,717,724),Rect2(1258,0,914,724)][b.pose]
		var sun=at+Vector2(-9*b.face,-145)
		glow(sun,207,RED,(0.37+0.24*b.phase)*b.fade)
		if b.phase:
			for i in 32:
				var axis=Vector2.RIGHT.rotated(t*0.62+i*TAU/32)
				line(sun+axis*81,sun+axis*(106 if i%2 else 135),Color(GOLD,0.48*b.fade),1.4)
		piece("regent",r,at,r.size*0.562,Vector2([0.626,0.623,0.597][b.pose],0.552),col,b.face,tilt)
		var core=at+Vector2([32,24,29][b.pose]*b.face,[-76,-93,-49][b.pose])
		glow(core,76,AMBER,(0.56+0.19*sin(t*7))*b.fade)
	else:
		piece("ferryman",r,at,r.size*0.443,[Vector2(0.55,0.52),Vector2(0.51,0.52),Vector2(0.48,0.52)][b.pose],col,b.face,tilt)

func _courier():
	var at=w.p-cam
	var col=Color(1.17,1.11,1.07)
	if w.inv>0 and w.dash<=0:
		col=Color(1.4,1.6,1.75,0.71+sin(t*42)*0.23)
	if w.foot>=0:
		glow(at,78,Color.BLACK,0.97,0.14)
	else:
		var floor_y=1100.
		for pad in w.pads:
			if pad.gone<=0 and pad.y>=w.p.y and w.p.x>=pad.x and w.p.x<=pad.x+pad.w:
				floor_y=minf(floor_y,pad.y)
		var lift=floor_y-w.p.y
		if lift<335. and floor_y<890.:
			var point=Vector2(at.x,floor_y-cam.y)
			glow(point,72.+lift*.058,Color.BLACK,.91*(1.-smoothstep(.0,339.,lift)),.13)
	glow(at-Vector2(0,65),138,Color("080b1b"),0.69,1.07)
	glow(at-Vector2(0,79),89,Color("d3f7fa"),0.17)
	for q in w.after:
		_sprite("courier",6,q.p-cam,174,Vector2(0.58,0.79),q.face,Color(0.94,1.62,2.4,(1-q.age/0.24)*0.40))
	if w.dash<=0:
		var hand=heroine.render(self,w,at,col)
		if w.strike>0:
			_cord(hand)
		elif w.hook!=-1:
			var knot=w.rings[w.hook]-cam+w.LOOP
			line(knot,hand,INK,7)
			line(knot,hand,GOLD,4.1)
			for j in 15:
				var a=j/15.
				line(knot.lerp(hand,a),knot.lerp(hand,a+.038),WHITE,2.3)
			glow(knot.lerp(hand,fposmod(w.swing*3.1,1.)),81,AQUA,.49)
			glow(hand,25,GOLD,0.43)
		return
	_sprite("courier",6,at,184,Vector2(0.57,0.81),w.dash_face,col)

func _cord(from: Vector2):
	var points=Transform2D(0,-cam)*w.whip_points(from+cam)
	if w.foot<0 and w.striking():
		points.insert(0,from)
	var end=points[-1]
	draw_polyline(points,Color("501c11b4"),8,true)
	draw_polyline(points,Color("ff8936"),4,true)
	draw_polyline(points,WHITE,1.7,true)
	for k in range(0,points.size(),3):
		glow(points[k],25,AMBER,0.31)
		draw_circle(points[k],2.6,WHITE)
	glow(end,72,AMBER,0.78)
	jewel(end,14,WHITE,0.43)
	line(end-Vector2(21,0),end+Vector2(21,0),GOLD,1.5)



const LAMP_LIMIT=8
var lamps=PackedVector4Array()

func _lamp(at:Vector2,radius:float,gain:float):
	if lamps.size()>=LAMP_LIMIT or at.x< -radius or at.x>1600+radius or absf(gain)<.01:
		return
	lamps.append(Vector4(at.x,at.y,1./radius,gain))

func _lights():
	lamps.clear()
	# Signed intensity lets the shader distinguish brass and flame from
	# the blue light of the lake. Moving sources take precedence.
	if w.ringing>0:
		_lamp(w.center()-cam,544.,-sin(PI*w.ringing/.61)*1.8)
	if w.strike>0:
		_lamp(w.whip_origin()-cam+w.aim*w.reach(),240.,.85*sin(PI*w.strike/w.CAST))
	if w.dash>0:
		_lamp(w.center()-cam-Vector2(w.dash_face*45.,0),198.,-1.32)
	for h in w.hazards:
		if h.kind not in ["jet","tide","bolt","ray"] or h.warn<=0:
			continue
		var fire=h.kind=="jet"
		var amount=1.5 if h.live else .53*h.warn
		_lamp(h.at-cam-Vector2(0,140 if h.live else 16),375.,amount if fire else -amount)
	for s in w.shots:
		if s.delay<=.0:
			if s.kind=="pillar":
				_lamp(Vector2(s.p.x-cam.x,492),355.,1.15)
			elif absf(s.p.x-w.p.x)<530 or (w.arena and absf(s.p.x-w.boss.p.x)<355):
				_lamp(s.p-cam,184.,-.78 if s.friendly else .79)
	for point in w.lights:
		_lamp(point-cam-Vector2(0,220),310.,.73+.08*sin(t*9.+point.x))
	for i in w.items:
		if i.kind=="rest":
			_lamp(i.p-cam-Vector2(0,86),290.,-.95 if i.used else .88)
		elif not i.used and i.kind=="lamp":
			_lamp(i.p-cam,229.,.97+.12*sin(t*7.47+i.phase))
		elif not i.used and i.kind=="heart":
			_lamp(i.p-cam,159.,.64)
	lighting.set_shader_parameter("n_lights",lamps.size())
	lamps.resize(LAMP_LIMIT)
	lighting.set_shader_parameter("lamps",lamps)
	lighting.set_shader_parameter("sky",mist.lerp(WHITE,.5))
	lighting.set_shader_parameter("rain",.85 if chapter==0 else .34)

