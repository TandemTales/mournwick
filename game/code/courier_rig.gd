extends RefCounted

# Local coordinates are relative to the soles and face right. The gait uses
# actual distance travelled, so attacks can slow the stride without foot slip.
const PARTS=[
	Rect2(24,266,302,294), Rect2(328,91,307,653),
	Rect2(687,185,158,362), Rect2(900,266,142,426),
	Rect2(1099,130,215,554), Rect2(1397,200,182,486),
	Rect2(1667,489,291,200)
]
const CLOTH_SEGMENTS=15
const STRIDE=204.0
const THIGH=33.0
const CALF=32.0
const HUMERUS=20.0
const ULNA=23.0

var base=Vector2.ZERO
var facing=1.0
var cape=PackedVector2Array()
var velocity=PackedVector2Array()
var previous_time=-1.0
var last_pos=Vector2.ZERO
var last_face=1.0
var sprint=0.0
var airborne=0.0
var last_source=0

func _space(local: Vector2) -> Vector2:
	return base+Vector2(local.x*facing,local.y)

func _part(c,id:int,at:Vector2,size:Vector2,pivot:Vector2,angle:float,light:Color):
	c.piece("iria_rig",PARTS[id],_space(at),size,pivot,light,facing,angle*facing)

# Analytical two-bone inverse kinematics with an explicit hinge side.
func _joint(a:Vector2,b:Vector2,proximal:float,distal:float,side:float) -> Vector2:
	var span=b-a
	var d=clampf(span.length(),absf(proximal-distal)+0.01,proximal+distal-0.04)
	var along=(proximal*proximal-distal*distal+d*d)/(2*d)
	var n=span.normalized()
	return a+n*along+n.orthogonal()*side*sqrt(maxf(0,proximal*proximal-along*along))

func _leg(c,hip:Vector2,ankle:Vector2,pitch:float,col:Color):
	ankle=hip+(ankle-hip).limit_length(THIGH+CALF-0.02)
	var knee=_joint(hip,ankle,THIGH,CALF,1)
	var top=(knee-hip).angle()-PI/2
	var low=(ankle-knee).angle()-PI/2
	_part(c,4,hip,Vector2(15.6,42),Vector2(0.50,0.15),top,col)
	_part(c,5,knee,Vector2(13.7,37),Vector2(0.524,0.061),low,col)
	_part(c,6,ankle,Vector2(20.2,13.9),Vector2(0.266,0.432),pitch,col)

func _arm(c,shoulder:Vector2,wrist:Vector2,col:Color) -> Vector2:
	wrist=shoulder+(wrist-shoulder).limit_length(HUMERUS+ULNA-0.01)
	var elbow=_joint(shoulder,wrist,HUMERUS,ULNA,-1)
	var top=(elbow-shoulder).angle()-PI/2-0.067
	var low=(wrist-elbow).angle()-PI/2+0.065
	_part(c,2,shoulder,Vector2(12.3,27.6),Vector2(0.50,0.203),top,col)
	_part(c,3,elbow,Vector2(10.1,29.3),Vector2(0.44,0.087),low,col)
	return _space(wrist)

func _ankle(phase:float) -> Vector3:
	var u=fposmod(phase,1.0)
	if u<0.30:
		var pitch=0.58*smoothstep(0.20,0.30,u)-0.18*(1-smoothstep(0,0.07,u))
		return Vector3(STRIDE*(0.15-u),-7.2-12*maxf(0,pitch),pitch)
	var keys=[
		Vector4(0.30,-30.6,-14.2,0.58),Vector4(0.42,-42,-35,1.14),
		Vector4(0.55,-27,-51,1.26),Vector4(0.72,8,-46,0.68),
		Vector4(0.86,36,-27,0.12),Vector4(0.94,40,-13,-0.19),
		Vector4(1.0,30.6,-7.2,-0.18)
	]
	for i in range(1,keys.size()):
		if u<=keys[i].x:
			var a=keys[i-1]
			var b=keys[i]
			var z=a.lerp(b,(u-a.x)/(b.x-a.x))
			return Vector3(z.y,z.z,z.w)
	return Vector3.ZERO

func _cloth(c,w,anchor:Vector2,dt:float,col:Color):
	# An anchored chain pulled by the air and by the courier's acceleration.
	# Simulate in the shoulder's frame, then use cross sections for the hem.
	var n=CLOTH_SEGMENTS
	var pitch=clampf(w.v.y/900.0,-0.84,0.83)
	var draft=w.wind*facing/56.0
	var moving=clampf(absf(w.v.x)/w.RUN,0,1.32)
	var spacing=lerpf(4.8,6.9,moving)
	if cape.is_empty() or previous_time<0 or w.p.distance_squared_to(last_pos)>192*192:
		cape.resize(n+1)
		velocity.resize(n+1)
		for i in n+1:
			var f=float(i)/n
			cape[i]=Vector2(-spacing*i,f*(24-15*moving-37*pitch))
			velocity[i]=Vector2.ZERO
	var count=clampi(ceili(dt*120.0),1,12)
	var step=dt/count
	var direction=clampf(w.v.x*facing/460,-1.1,1.3)
	var sag=0.54-0.52*moving-0.92*pitch+draft*0.18
	if last_face!=facing:
		for i in range(1,n+1):
			velocity[i].y-=i*8.0
	for j in count:
		for i in range(1,n+1):
			var f=float(i)/n
			var wave1=sin(w.time*7.5-5.2*f+w.p.x*0.007)
			var wave2=sin(w.time*13.4-9.2*f)
			var axis=Vector2(-1.0-direction*0.22,sag+0.18*wave1+0.092*wave2)
			var to=axis.normalized()*spacing*i
			velocity[i]+=((to-cape[i])*(113+80*(1.0-f))+Vector2(0,(wave1+wave2)*91))*step
			velocity[i]*=exp(-10.3*step)
			cape[i]+=velocity[i]*step
		# Neighbour constraints prevent the fabric stretching in a dash.
		for i in range(1,n+1):
			var d=cape[i]-cape[i-1]
			d.x=minf(-2.5,d.x)
			d.y=clampf(d.y,-spacing*0.94,spacing*0.94)
			cape[i]=cape[i-1]+d.normalized()*spacing
	var previous_top=Vector2.ZERO
	var previous_bottom=Vector2.ZERO
	var silk=c.tex("iria_silk")
	var tint=PackedColorArray([Color(1.32,1.10,1.02,col.a)])
	for i in n+1:
		var f=float(i)/n
		var tangent=(cape[mini(n,i+1)]-cape[maxi(0,i-1)]).normalized()
		var down=tangent.orthogonal().lerp(Vector2.DOWN,0.68).normalized()
		var height=46.0+4*sin(w.time*4-f*5)
		var center=0.246+0.26*smoothstep(0,0.45,f)
		var a=_space(anchor+cape[i]-down*center*height)
		var b=_space(anchor+cape[i]+down*(1-center)*height)
		if i>0:
			var u=1.0-f
			var last=u+1.0/n
			c.draw_primitive(PackedVector2Array([previous_top,a,b,previous_bottom]),tint,
				PackedVector2Array([Vector2(last,0),Vector2(u,0),Vector2(u,1),Vector2(last,1)]),silk)
		previous_top=a
		previous_bottom=b

func render(c,w,at:Vector2,col:Color) -> Vector2:
	base=at
	facing=w.aim_face if w.strike>0 else w.face
	var changing=last_source!=w.get_instance_id()
	if changing:
		last_source=w.get_instance_id()
		previous_time=-1
	var dt=clampf(w.time-previous_time,0,0.085) if previous_time>=0 else 0.0
	var target=clampf(absf(w.v.x)/w.RUN,0.0,1.0)
	if w.foot<0:
		target=0.0
	if changing:
		sprint=target
		airborne=float(w.foot<0)
	sprint=lerpf(sprint,target,1.0-exp(-dt*23))
	airborne=move_toward(airborne,float(w.foot<0),dt*(14.0 if w.foot>=0 else 10.0))
	var beat=w.run_clock/8.0
	var phase=beat if w.v.x*facing>=0 else -beat
	var breath=sin(w.time*2.6)
	var swing=cos(TAU*phase-0.16)
	var hip=Vector2(-1,-69.9+breath*0.97)
	var lean=0.016+0.013*breath
	var tilt=0.0
	var first=Vector3(-9,-7.3,0)
	var second=Vector3(11,-7.3,0)
	if w.touch_time<1.22:
		hip.y+=2.75
		lean+=0.064
		first.x=-17
		second.x=19
	if w.strike>0:
		first.x=-24
		second.x=26
		hip.y+=5
		lean+=0.082
	first=first.lerp(_ankle(phase),sprint)
	second=second.lerp(_ankle(phase+0.5),sprint)
	hip=hip.lerp(Vector2(-2,-64+3.6*cos(phase*TAU*2-1.87)),sprint)
	lean=lerpf(lean,0.31+0.038*sin(phase*TAU*2),sprint)
	var near=Vector2(-6-2*breath,41.7).lerp(Vector2(-30*swing+2,20-swing*5),sprint)
	var far=Vector2(9,39.8).lerp(Vector2(30*swing+2,20+swing*5),sprint)
	if airborne>0:
		var fall=smoothstep(-530,656,w.v.y)
		lean=lerpf(lean,lerpf(0.18,-0.17,fall),airborne)
		hip=hip.lerp(Vector2(-2,-62+7*sin(fall*PI)),airborne)
		first=first.lerp(Vector3(-32,-27,0.99).lerp(Vector3(-15,-9,0.59),fall),airborne)
		second=second.lerp(Vector3(18,-34,0.57).lerp(Vector3(35,-20,0.03),fall),airborne)
		near=near.lerp(Vector2(-34,15).lerp(Vector2(-26,-26),fall),airborne)
		far=far.lerp(Vector2(33,1).lerp(Vector2(31,-21),fall),airborne)
		tilt=0.28*fall-0.1
	if w.duck or w.landing>0:
		var crouch=1.0 if w.duck else w.landing*5.7
		hip=hip.lerp(Vector2(-11,-34),crouch)
		lean=lerpf(lean,0.78,crouch)
		first=first.lerp(Vector3(-33,-11,0.68),crouch)
		second=second.lerp(Vector3(22,-7,0.0),crouch)
		near=near.lerp(Vector2(12,39),crouch)
		far=far.lerp(Vector2(25,22),crouch)
	if w.hook!=-1:
		var axis=w.rings[w.hook]-w.p
		axis.x*=facing
		near=axis.normalized()*42.5
		far=axis.rotated(0.12).normalized()*42.1
		lean=0.05-w.angle*facing*0.51
		tilt=-0.34
		first=Vector3(-18,-13,0.46)
		second=Vector3(24,-21,0.52)
	elif w.ringing>0.25:
		near=Vector2(-24,-35)
		far=Vector2(25,-34)
		tilt=-0.49
		lean=-0.17
	elif w.strike>0:
		var elapsed=w.CAST-w.strike
		var pull=smoothstep(0.0,0.046,elapsed)
		var extend=smoothstep(0.045,0.104,elapsed)
		var release=smoothstep(0.212,0.32,elapsed)
		var aim=Vector2(w.aim.x*facing,w.aim.y).angle()
		var angle=lerpf(-2.52,aim,extend)
		if aim>0.33:
			angle=lerpf(3.07,aim,extend)
		var thrust=Vector2.RIGHT.rotated(angle)*42.9
		near=near.lerp(thrust,minf(pull,1.0-release))
		far=far.lerp(Vector2(-7,25),1.0-release)
		lean+=(-0.24*pull+extend*(0.46+0.45*w.aim.y))*(1.0-release)
		tilt=w.aim.y*0.48*extend*(1.0-release)
	elif w.flinch>0:
		lean=-0.53
		tilt=-0.54
		near=Vector2(-32,25)
		far=Vector2(25,27)
	var shoulder=hip+Vector2(-4.2,-23.2).rotated(lean)
	var neck=hip+Vector2(-1.6,-31.5).rotated(lean)
	var dim=col*Color("9aa0b1")
	_arm(c,shoulder+Vector2(5,0),shoulder+Vector2(5,0)+far,dim)
	_leg(c,hip+Vector2(3,0),Vector2(second.x,second.y),second.z,dim)
	_leg(c,hip+Vector2(-2,0),Vector2(first.x,first.y),first.z,col)
	_part(c,1,hip,Vector2(30,60),Vector2(0.567,0.57),lean,col)
	_cloth(c,w,neck+Vector2(-2,0.9),dt,col)
	var hand=_arm(c,shoulder,shoulder+near,col)
	var head=neck+Vector2(0.4,-0.6)
	_part(c,0,head,Vector2(28.1,26.5),Vector2(0.53,0.814),tilt+lean*0.42,col)
	var eye=head+Vector2(6.8,-9.6).rotated(tilt+lean*0.42)
	c.glow(_space(eye),6.5,c.GOLD,0.57*col.a)
	c.draw_circle(_space(eye),0.96,c.WHITE)
	previous_time=w.time
	last_pos=w.p
	last_face=facing
	return hand


