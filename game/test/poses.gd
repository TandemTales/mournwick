extends SceneTree

class Study extends "res://code/brush.gd":
	var Rig=preload("res://code/courier_rig.gd")
	var Journey=preload("res://code/journey.gd")
	func _draw():
		draw_rect(FULL,Color("516073"))
		for j in 4:
			for i in 8:
				var w=Journey.new()
				w.start(2,1)
				w.time=2.19+i/15.0
				var at=Vector2(123+i*197,174+j*218)
				var rig=Rig.new()
				var u=i/8.0
				var col=Color(1.17,1.11,1.07)
				if j==0:
					w.run_clock=i
					w.v.x=w.RUN
				if j==1:
					w.aim=Vector2.RIGHT.rotated((i%5-2)*PI/4)
					w.strike=0.16 if i<5 else [0.301,0.262,0.049][i-5]
					if w.aim.y>0.35:
						w.foot=-1
				if j==2:
					w.foot=-1
					w.v=Vector2(372,i*236-831)
				if j==3:
					match i:
						0:w.touch_time=3
						1:w.duck=true
						2:w.landing=.085
						3:w.ringing=.49
						4:w.flinch=.14
						5,6,7:
							w.foot=-1
							w.hook=0
							w.angle=float(i-6)*.7
							w.p=w.rings[0]+Vector2(sin(w.angle),cos(w.angle))*288
				line(at-Vector2(102,0),at+Vector2(78,0),Color("bac5c2"))
				rig.render(self,w,at,col)

func _initialize():
	call_deferred("test")

func test():
	root.add_child(Study.new())
	for i in 5:
		await RenderingServer.frame_post_draw
	var path=OS.get_cmdline_user_args()[0]
	print("Pose sheet ",root.get_texture().get_image().save_png(path))
	quit()
