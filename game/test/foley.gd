extends SceneTree

const Sound=preload("res://code/sound.gd")
var errors=[]
func _initialize():
	call_deferred("run")

func run():
	var s=Sound.new()
	root.add_child(s)
	s.set_process(false)
	s.set_mix({"fx":100,"music":80})
	for i in 8:
		s.keepsake(i)
		var a=s.interlude
		if not a.playing or not a.stream.resource_path.ends_with("/memory%d.wav"%i):
			errors.append("Music "+str(i))
		s._process(.05)
		var start=a.volume_db
		s.fade_keepsake()
		s._process(.16)
		if not a.playing or a.volume_db>=start:errors.append("Fade start")
		for j in 5:s._process(.11)
		if a.playing:errors.append("Fade end")
	s.levels.music=0
	s.keepsake(4)
	if s.interlude.playing:errors.append("silent music")
	for i in 5:
		s.play("lash")
		var file=s.effects[i].stream.resource_path
		var name="lash" if i==0 else "ribbon"+str(i-1)
		if not file.ends_with("/"+name+".wav"):errors.append("Stroke "+str(i))
		if i and s.effects[i].volume_db>=s.effects[0].volume_db:errors.append("Stroke volume")
		s._process(.322)
	s._process(.7)
	s.play("lash")
	if not s.effects[5].stream.resource_path.ends_with("/lash.wav"):errors.append("First stroke")
	s.play("sen")
	s.play("ebb")
	for j in [6,7]:
		if not s.effects[j].playing or s.effects[j].pitch_scale!=1.:errors.append("Story playback")
	s.silence()
	await create_timer(.26).timeout
	print("Interlude and foley failures ",errors)
	quit(0 if errors.is_empty() else 1)

