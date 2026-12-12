extends RefCounted

# Draw architectural returns at real gaps, with different capitals in each
# district. The straight walkable surface stays visible through the foliage.
static func draw(s, f, x: float, y: float):
	var ch=s.chapter
	var ground=f.kind=="stone"
	if ground and not s.w.arena:
		for end in [0,1]:
			var pos=x+f.w*end
			if pos< -157 or pos>1757:
				continue
			var id=[0,0,1,2,1,2,3,1][ch]
			if ch==0 and (end+f.id)%4==2:
				id=1
			var tint=[Color("93a9ba"),Color("abb094"),Color("899eba"),Color("d69775"),Color("c8bbc3"),Color("cab9a7"),Color("bcd6fc"),Color("d6babb")][ch]
			var r=Rect2(324*id+4,0,313,1206)
			var wide=120+19*sin(f.id*17+end*2.1)
			var tall=maxf(930.-y,wide*3.85)
			var facing=-1. if end else 1.
			var at=Vector2(pos+facing*wide*.395,y+2.)
			s.glow(at+Vector2(facing*14.,149),wide*.81,s.INK,.78,2.9)
			s.piece("pilasters",r,at,Vector2(wide,tall),Vector2(.5,.016),tint,facing)
			s.glow(at+Vector2(facing*-18,0),142,s.lit,.12,.23)
			if ch==0:
				for j in 3:
					var u=fposmod(.74*s.t+f.id*.81+.377*j+end*.24,1.)
					var pt=at+Vector2(-facing*(40.+sin(j*23)*12),40+u*u*271)
					s.line(pt,pt+Vector2(0,2.+u*9.),Color(s.AQUA,.34*(1.-u)),1.1)
	elif f.kind=="fall":
		# Chips and cracks spread out from the point of contact.
		if f.wait>.03:
			for j in range(10):
				var u=fposmod(f.wait*1.9+j*.186,1.)
				var pos=Vector2(x+f.w*(.49+.43*sin(j*386)),y+33+255*u*u)
				var scale=2.7+sin(j*37)*1.5
				s.line(pos,pos+Vector2(scale,6*u),Color("29222b",1.-u),scale*1.67)
				s.line(pos,pos+Vector2(scale,0.),Color(s.WHITE,(1.-u)*.54),.83)
		if f.wait>0.2:
			var amount=clampf((f.wait-.2)/.76,0.,1.)
			for h in 4:
				var u=(h+.37)/4.
				var p=Vector2(x+u*f.w,y+1)
				var end=p+Vector2(8*cos(h*17.),.14*f.w*amount)
				var poly=PackedVector2Array([p,p.lerp(end,.38)+Vector2(7.,0.),p.lerp(end,.76)-Vector2(6.,0.),end])
				s.draw_polyline(poly,Color(s.INK,.82),4.8,true)
				s.draw_polyline(poly,Color(s.AMBER,amount*.92),1.46,true)
	if ch not in [0,1,2,4,7] or f.kind in ["lift","rail","fall","grate"]:
		return
	if ch not in [0,1] and ((f.id%3==0 and ch!=2) or not ground):
		return
	if ch==0 and not ground and f.id%2:
		return
	var blossom=ch in [1,4,7]
	var tone=[Color("8394a8"),Color("dfb8ab"),Color("829da3"),Color.WHITE,Color("ceadb6"),Color.WHITE,Color.WHITE,Color("a69394")][ch]
	var rows=ceili(f.w/686.)
	for j in rows:
		var span=f.w/rows
		var at=x+span*j
		if at>1610 or at+span< -10:
			continue
		var rect=Rect2(5,407 if blossom else 0,2160,311 if blossom else 397)
		var height=span*(.116 if blossom else .148)*(.86+.19*sin(f.id*7+j*31))
		if not ground:
			height*=.73
		var offset=Vector2(at+span*.5,y+7.+height*.21)
		s.piece("eaves",rect,offset,Vector2(span+7,height),Vector2(.5,.33),tone,1. if (f.id+j)%2 else -1.)

static func material(s,f,x,y):
	# Short warm and cool highlights interrupt the wet edge of the stone.
	var light=Color("c7dcf4")
	if s.chapter in [3,5,7]:
		light=Color("ffd39b")
	var wet=1.0 if s.chapter in [0,2] else .66
	var count=ceili(f.w/68.)
	for j in count:
		var u=(.5+j)/count
		var p=Vector2(x+u*f.w,y+2.5)
		var k=10+7*cos(f.id*173.+j*61.)
		var pulse=(.24+.16*sin(s.t*3.7+j*41.))*wet
		s.line(p-Vector2(k,0),p+Vector2(k,0),Color(light,pulse),1.2)
		if s.chapter==0:
			var a=fposmod(j*3.762+s.t*1.9+f.id*.7,1.)
			if a>.36:
				continue
			var drop=Vector2(x+u*f.w+sin(j*43.)*16.,y)
			var t=a/.36
			for d in [-1,1]:
				var q=drop+Vector2(d*7*t,-sin(t*PI)*4.5)
				s.line(q,q+Vector2(1.6,1.6),Color(s.WHITE,(1.-t)*.52),.9)

