extends "res://code/brush.gd"

const Passions = preload("res://code/passions.gd")
var w
var cam=Vector2.ZERO
var chapter=0
var beams=[]
var current_beam=0

func prepare_beams(cloud):
	for i in 8:
		var a=ColorRect.new()
		a.material=ShaderMaterial.new()
		a.material.shader=preload("res://shaders/lance.gdshader")
		a.material.set_shader_parameter("cloud",cloud)
		a.mouse_filter=Control.MOUSE_FILTER_IGNORE
		add_child(a)
		a.hide()
		beams.append(a)

func _column(s,at):
	var live=s.delay<=.0
	var f=1.0 if live else clampf(1.-s.delay/s.initial,0,1)
	var ground=Vector2(at.x,707-cam.y)
	var tip=Vector2(at.x,0)
	var rad=s.r
	if current_beam<beams.size():
		var a=beams[current_beam]
		current_beam+=1
		a.show()
		a.size=Vector2(4.8*rad,ground.y+12)
		a.position=Vector2(at.x-rad*2.4,0)
		a.material.set_shader_parameter("live",live)
		a.material.set_shader_parameter("clock",t)
		a.material.set_shader_parameter("force",f*(minf(1.,s.life*14.) if live else .77))
		a.material.set_shader_parameter("offset",at.x*.013)
	if not live:
		glow(ground,164,RED,f*.71,.29)
		line(ground,tip,Color(RED,f*.165),s.r*2.)
		line(ground,tip,Color(RED,.36+f*.4),2.)
		for dir in [-1,1]:
			var start=ground+Vector2.RIGHT*dir*rad
			line(start,start-Vector2(0,129+f*320),Color(RED,f*.68),1.4)
			jewel(start-Vector2(0,9),7.,AMBER)
		for k in 4:
			var phase=fposmod(1.52*t+k*.25,1.)
			var pt=ground-Vector2(0,(1.-phase)*275+34)
			draw_polyline(PackedVector2Array([pt+Vector2(-14,-13),pt,pt+Vector2(14,-13)]),Color(AMBER,sin(PI*phase)*.71),2.3,true)
	else:
		glow(ground,224,AMBER,.84,.21)
		glow(ground,130,WHITE,.79,.15)
		glow(at,s.r*3.,RED,.59,5.3)

func _omen(at: Vector2, radius: float, rotation: float, light: float=1.0):
	glow(at,radius*3.8,RED,.78*light)
	var region=Rect2(Vector2(chapter%4,chapter/4)*Vector2(443.5,443.5),Vector2(443,443))
	var rot=.18*sin(rotation) if chapter==0 else rotation
	piece("omens",region,at,Vector2.ONE*(radius*2.24),Vector2(.5,.5),Color(1.27,1.1,.95,light),1,rot)

func _danger_trail(a: Vector2, s, col):
	var axis=s.v.normalized()
	var tail=clampf(s.v.length()*.178,32.,158.)
	var n=axis.orthogonal()
	var tangent=Vector2.DOWN*s.gravity*.013
	for j in range(3):
		var side=j-1
		var pts=PackedVector2Array()
		for i in range(9):
			var f=i/8.
			var swing=sin(f*5+t*13.+j*2.094)*(.18+f*.57)
			pts.append(a-axis*f*tail*(1.-.25*absf(side))+n*s.r*(side*.61+swing)+tangent*f*f)
		draw_polyline(pts,Color(col,.22 if side else .5),s.r*(.19 if side else .48),true)
	for j in range(6):
		var f=fmod(j/6.+t*2.,1.)
		var p=a-axis*f*tail+n*s.r*sin(j*2.65+t*3.1)+tangent*f*f
		line(p,p+axis*(1.-f)*s.r*.82,Color(WHITE,.86*(1.-f)),2.)

func _cast_light():
	current_beam=0
	for s in w.shots:
		var a=s.p-cam
		if s.kind=="pillar":
			_column(s,a)
			continue
		if s.delay>0:
			if s.initial>.23:
				var k=clampf(1.-s.delay/s.initial,.0,1.)
				ring(a,s.r+(1.-k)*29.,Color(RED,.68),1.7)
				_omen(a,s.r*(.36+k*.64),t*2.,.38+.62*k)
				if s.v.length()>1.0:
					var dir=s.v.normalized()
					line(a+dir*s.r,a+dir*(s.r+27+k*25),Color(AMBER,.58),2.)
			continue
		if s.friendly:
			if s.kind=="wisp":
				var tint=Color("8bbfff")
				_danger_trail(a,s,tint)
				glow(a,108,tint,0.94)
				for i in 3:
					var angle=i*TAU/3+t*7
					var p=a+Vector2.RIGHT.rotated(angle)*25
					draw_arc(a,25,angle-1.35,angle,16,tint,1.8,true)
					jewel(p,5,WHITE)
				jewel(a,19,WHITE,0.48)
				continue
			_danger_trail(a,s,AQUA)
			glow(a,s.r*5,AQUA,.87)
			jewel(a,s.r*1.3,WHITE)
			ring(a,s.r+5,AQUA,2.4)
		else:
			_danger_trail(a,s,RED)
			_omen(a,s.r*1.13,t*3.84)
			if s.kind in ["orb","shard"]:
				# The thin gold circle marks motes the cord can return.
				ring(a,s.r*1.2+5,Color(WHITE,.86),1.65)
				for side in [-1,1]:
					jewel(a+Vector2.UP.rotated(.9*sin(t*3))*side*(s.r*1.2+5),4.,WHITE)
			elif s.kind=="wave":
				var heel=a+Vector2(0,s.r)
				glow(heel,s.r*3,RED,.86,.4)
				for j in 8:
					var scale=fmod(j/8.+t*3.,1.)
					var trail=heel+Vector2(-signf(s.v.x)*s.r*3*scale,-13*scale)
					line(trail,trail+Vector2(-signf(s.v.x)*13,-s.r*(1.-scale)*1.5),Color(AMBER,1.-scale),1.+3.*(1.-scale))
	for j in range(current_beam,beams.size()):
		beams[j].hide()

func _portent(b,at):
	var special=b.move in Passions.NAMES
	if b.state=="warn":
		var f=1.-b.timer/b.duration
		var a=at+Vector2(b.face*72,-96)
		if special:
			ring(at,229-66.*f,Color(RED,.43),1.5)
			for i in range(12):
				var dir=Vector2.RIGHT.rotated(TAU*i/12.+f*.72)
				var point=at+dir*(229-66.*f)
				line(point,point+dir*(19. if i%3 else 53.),Color(AMBER,.71),1.7)
				jewel(point,6.,WHITE)
		glow(a,144,RED,.74)
		ring(a,68.*(1.-f)+12,AMBER,2.)
		jewel(a,16,WHITE)
		if b.move in ["sweep","march","charge","reap"]:
			var edge=Vector2(b.to.x-cam.x,at.y)
			var dir=signf(edge.x-at.x)
			line(at,edge,Color(RED,.46),2)
			for i in 6:
				var frac=fposmod(i/6.+t*.57,1.)
				var pos=at.lerp(edge,frac)
				draw_polyline(PackedVector2Array([pos+Vector2(-dir*18,14),pos,pos+Vector2(-dir*18,-14)]),Color(AMBER,sin(frac*PI)*.72),2.2,true)
		elif b.move in ["dive","bound","stampede","murmuration"]:
			var end=Vector2(800+b.face*550,563) if special else b.to
			var lift=410 if b.move=="dive" else 313
			for i in 18:
				var q=fmod(i/18.+t*.56,1.)
				var pos=at.lerp(end-cam,q)-Vector2(0,sin(q*PI)*lift)
				jewel(pos,4.5,Color(AMBER,.68))
			glow(Vector2(end.x-cam.x,696),136,RED,.52,.16)
		elif b.move in ["hammer","wake","tide","foundry"]:
			for side in [-1,1]:
				var pos=Vector2(at.x+side*(48.+f*251.),686-cam.y)
				glow(pos,92.,RED,.66,.46)
				line(Vector2(at.x,pos.y),pos,Color(RED,.72),4)
		elif b.move in ["lantern","choir","briar","crown","prism","turn"]:
			for i in [-1,0,1]:
				var dir=(b.aim-b.p).normalized().rotated(i*.31)
				line(at+dir*79,at+dir*(144+f*136),Color(RED,.69),1.7)
				jewel(at+dir*(144+f*136),6,AMBER)
	if special and b.state=="act":
		if chapter in [2,5,7] and b.pulse==0:
			var f=smoothstep(.0,.35,b.age)
			for i in Passions.ORBITS[chapter]:
				var q=Passions.orbit(chapter,b,i)-cam
				if chapter==5:
					line(at,q,Color(GOLD,f*.6),1.4)
				_omen(q,22*f,t*2.+i,f)
				ring(q,29,Color(WHITE,.52*f),1.5)
		if chapter==7:
			var power=sin(b.age/b.duration*PI)
			for i in 24:
				var axis=Vector2.RIGHT.rotated(t*.62+TAU*i/24.)
				line(at+axis*233,at+axis*(327 if i%2 else 605),Color(RED,.21*power),3.3)
		if chapter==1 and b.pulse and b.pose==1:
			line(at,Vector2(800+b.face*585,at.y),Color(RED,.58),4.2)
			glow(at+Vector2(b.face*153,-83),101,RED,.86)


func _tree(at: Vector2, height: float, id: int, col: Color):
	var r = [Rect2(0,0,929,887),Rect2(939,0,835,887)][id%2]
	piece("trees",r,at,Vector2(height*r.size.x/887,height),Vector2(0.5,1.0),col,1 if id%3 else -1)

func _tomb(at: Vector2, height: float, id: int, col: Color, dir: float=1):
	var r = [Rect2(4,4,349,1010),Rect2(355,387,442,623),Rect2(798,0,460,1010),Rect2(1267,7,253,1007)][id]
	piece("tombs",r,at,Vector2(height*r.size.x/r.size.y,height),Vector2(0.5,1),col,dir)
	if id==3:
		var point = at-Vector2(0,height*0.803)
		glow(point,175+8*sin(t*7+at.x*0.01),AMBER,0.38)
		glow(point,49,Color("ffd28a"),0.74)
		glow(at,177,AMBER,0.29,0.16)


