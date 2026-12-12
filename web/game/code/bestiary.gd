extends RefCounted

# The wake is visible through the water before the fish breaks the surface.
# Other creatures use their own closing distance and recovery rhythms.
const KINDS=["gill","folio","scarab","gargoyle"]

static func step(w,a,dt,d):
	match a.kind:
		"gill":_fish(w,a,dt)
		"folio":_book(w,a,dt,d)
		"scarab":_wheel(w,a,dt,d)
		"gargoyle":_stone(w,a,dt,d)

static func _fish(w,a,dt):
	if a.state=="wait":
		a.p=Vector2(a.home.x,911)
		if absf(w.p.x-a.p.x)<601 and a.cool<=0:
			a.state="tell"
			a.face=signf(w.p.x-a.p.x)
			if a.face==0:
				a.face=-1
			a.timer=.77 if w.difficulty==0 else .64
			w.sound("splash",a.p.x,-7)
			w.spray(Vector2(a.p.x,790),w.MINT,21,121,Vector2(0,-94))
	elif a.state=="tell":
		if a.timer<=0:
			a.state="leap"
			a.p.y=838
			a.v=Vector2(a.face*146,-1060)
			w.spray(a.p,w.MINT,39,368,Vector2(0,-248))
			w.sound("splash",a.p.x)
	elif a.state=="leap":
		a.v.y+=dt*1324
		a.p+=a.v*dt
		if a.p.y>805 and a.v.y>0:
			a.state="wait"
			a.cool=2.52
			w.spray(Vector2(a.p.x,787),w.MINT,23,270,Vector2(a.face*104,-154))
			w.sound("splash",a.p.x,-3)

static func _book(w,a,dt,d):
	if a.state=="tell":
		if a.timer<=0:
			a.state="scatter"
			a.timer=.74
			a.turn=0
			a.v=d.normalized()
		return
	if a.state=="scatter":
		if a.turn<3 and a.timer<.74-.231*a.turn:
			var angle=[-.25,.25,0.][a.turn]
			w.missile(a.p,a.v.rotated(angle)*(291+31*a.turn),15,"shard")
			w.sound("paper",a.p.x,-5)
			w.spray(a.p,w.GOLD,7,133,Vector2(0,-50))
			a.turn+=1
		if a.timer<=0:
			a.state="wait"
			a.cool=1.97
		return
	a.face=-1 if d.x<0 else 1
	var goal=w.center()-Vector2(a.face*(256+sin(a.clock*1.3)*86),135+sin(a.clock*2.7)*74)
	a.p=a.p.move_toward(goal,dt*161)
	if a.cool<=0 and d.length()<538:
		a.timer=.72 if w.difficulty!=0 else .96
		a.state="tell"
		w.sound("paper",a.p.x,-2)
		w.wave(a.p,w.GOLD,74,.44)

static func _wheel(w,a,dt,d):
	var f=w.pads[a.pad]
	if a.state=="roll":
		a.p.x+=a.face*dt*(457 if w.difficulty!=2 else 537)
		if a.p.x<=f.x+48 or a.p.x>=f.x+f.w-48 or a.timer<=0:
			a.p.x=clampf(a.p.x,f.x+51,f.x+f.w-51)
			if a.turn==0:
				a.face*=-1
				a.turn=1
				a.timer=.89
				w.spray(a.p,w.GOLD,17,223,Vector2(0,-136))
				w.sound("ratchet",a.p.x,-4)
			else:
				a.state="recover"
				a.timer=1.28
		elif fmod(a.clock,.071)<dt:
			w.spray(a.p,w.GOLD,2,123,Vector2(-a.face*94,-61))
		return
	if a.state=="tell":
		if a.timer<=0:
			a.state="roll"
			a.turn=0
			a.timer=1.24
			w.sound("ratchet",a.p.x,-1)
		return
	if a.state=="recover" and a.timer>0:
		return
	a.face=-1 if d.x<0 else 1
	a.p.x+=dt*a.face*83
	a.state="walk"
	if absf(d.x)<426 and absf(d.y)<206:
		a.state="tell"
		a.timer=.76 if w.difficulty==0 else .61
		w.wave(w.point_of(a),w.RED,87,.52)
		w.sound("iron0",a.p.x,-1)

static func _stone(w,a,dt,d):
	var f=w.pads[a.pad]
	if a.state=="swoop":
		var u=clampf(1.-a.timer/1.12,0.,1.)
		a.p=a.from.lerp(a.to,smoothstep(.0,1.,u))
		a.p.y-=sin(PI*u)*212
		if a.timer<=0:
			a.p=a.to
			a.timer=1.19
			a.state="recover"
			w.sound("slam",a.p.x,-4)
			w.shake=maxf(w.shake,5.)
			w.wave(a.p+Vector2(0,61),w.BONE,137)
			w.spray(a.p+Vector2(0,61),w.BONE,21,183,Vector2(0,-157))
		return
	if a.state=="recover" and a.timer>0:
		return
	if a.state=="tell":
		if a.timer<=0:
			a.state="swoop"
			a.timer=1.12
			a.from=a.p
			w.sound("rush",a.p.x,-6)
		return
	a.state="wait"
	a.face=-1 if d.x<0 else 1
	if absf(d.x)<519:
		a.timer=.83 if w.difficulty==0 else .67
		a.state="tell"
		a.to=Vector2(clampf(w.p.x+a.face*112,f.x+53,f.x+f.w-53),f.y-61)
		w.sound("crack",a.p.x,-1)
		w.spray(a.p,w.BONE,11,123,Vector2(0,-37))


static func paint(s,a,at,tint):
	var frame=int(a.clock*11.)%4
	match a.kind:
		"gill":
			if a.state=="tell":
				var ripple=Vector2(at.x,792.-s.cam.y)
				var f=clampf(1.-a.timer/.75,0.,1.)
				s.glow(ripple,191,s.AQUA,.54*f,.24)
				s.glow(ripple,115,s.RED,.95*f,.16)
				s.jewel(ripple-Vector2(0,36),7.+3.*f,s.AMBER)
				for j in 9:
					var frac=fposmod(j*.1865+a.clock*2.,1.)
					var pos=ripple+Vector2((j-4.)*12-19*frac,-sin(frac*PI)*(13.+(j%3)*15.)*f)
					s.line(pos,pos-Vector2(6.,9.),Color(s.WHITE,1.-frac),2.)
			if a.state!="leap":
				return
			var i=2 if a.v.y< -280 else (3 if a.v.y<197 else frame%2)
			var r=[Rect2(0,448,443,435),Rect2(450,448,427,435),Rect2(884,448,415,435),Rect2(1304,448,469,435)][i]
			var pivot=[Vector2(.56,.49),Vector2(.55,.52),Vector2(.53,.34),Vector2(.53,.47)][i]
			var angle=atan2(a.v.y,absf(a.v.x))+(0.52 if i==2 else .12)
			s.piece("folio",r,at,r.size*.39,pivot,tint,a.face,angle*a.face)
			for j in 7:
				var f=fposmod(a.clock*2.3+j/7.,1.)
				var pos=at-.16*a.v*f+Vector2(sin(j*23)*26.,55*f*f)
				s.line(pos,pos+Vector2(1.,6.),Color(s.AQUA,.84*(1.-f)),2.2)
		"folio":
			var i=[0,1,2,3,2,1][int(a.clock*13.)%6]
			var r=[Rect2(0,0,419,443),Rect2(431,0,432,443),Rect2(866,0,468,443),Rect2(1343,0,431,443)][i]
			var pivot=[Vector2(.57,.66),Vector2(.61,.63),Vector2(.54,.63),Vector2(.565,.626)][i]
			for j in 5:
				var f=fposmod(j*.59+a.clock*.92,1.)
				var p=at+Vector2(-a.face*f*(115+27*cos(8*f+j)),f*65+sin(j+f*6.3)*24)
				var d=Vector2.RIGHT.rotated(j*14.1+f*8.)*6
				s.line(p-d,p+d,Color(s.WHITE,(1.-f)*.91),3.8)
			s.piece("folio",r,at,r.size*.303,pivot,tint,a.face,sin(a.clock*4.)*.13)
			s.glow(at+Vector2(14*a.face,-2),32,s.RED,.57)
		"scarab":
			if a.state=="roll":
				s.piece("gargoyles",Rect2(1360,21,407,407),at-Vector2(0,49),Vector2(131,131),Vector2(.54,.50),tint,a.face,a.clock*9.4*a.face)
				s.glow(at-Vector2(0,49),59,s.RED,.64)
			else:
				var i=2 if a.state=="tell" else (0 if a.state=="recover" else frame%2)
				var r=[Rect2(0,0,438,421),Rect2(447,0,443,421),Rect2(900,0,444,421)][i]
				s.piece("gargoyles",r,at,r.size*.325,Vector2(.5,.9),tint,a.face)
				s.glow(at-Vector2(0,52),41,s.RED,.46)
		"gargoyle":
			var i=0
			if a.state=="tell":
				i=1
				var dest=a.to+Vector2(0,61)-s.cam
				s.glow(dest,118,s.RED,.67,.18)
				for side in [-1,1]:
					s.jewel(dest+Vector2(side*(36.+a.timer*91.),-12),7,s.AMBER)
			elif a.state=="swoop":
				i=2 if a.timer>.86 or a.timer<.16 else 3
			elif a.state=="recover" and a.timer>.76:
				i=1
			var r=[Rect2(0,438,388,427),Rect2(389,438,480,427),Rect2(877,438,429,427),Rect2(1306,438,468,427)][i]
			var pivot=[Vector2(.52,.54),Vector2(.53,.53),Vector2(.51,.55),Vector2(.54,.47)][i]
			var tilt=sin((a.timer-.54)*PI)*a.face*-.24 if i>=2 else .0
			s.piece("gargoyles",r,at,r.size*.39,pivot,tint,a.face,tilt)
			if i<=1:
				s.glow(at+Vector2(0,62),114,s.INK,.76,.12)

