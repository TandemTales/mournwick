extends "res://code/browser.gd"
# This script is used only in a throwaway QA export, never in the shipped site.
const Robot=preload("res://code/robot.gd")
const Tape=preload("res://code/guide.gd")
const DT=1./90.
var bot=Robot.new()
var tape=Tape.new()
var whole=false
var touched=-1
var steps=0
var shrines=0
var route_count=0
var active=false
var done=false
var epilogue_ok=false
var trying_letter=false

func _ready():
	super()
	set_physics_process(false)
	whole=JavaScriptBridge.get_interface("window").tourLetters==true
	sound.levels.fx=0.0
	print("TOUR Ready ",whole)

func controls():
	if game.index!=touched:
		touched=game.index
		route_count+=1
		steps=0
		bot=Robot.new()
		trying_letter=whole and game.index%4==1
		if trying_letter:
			var n=tape.choices(game.index,game.difficulty).find("Recover the letter")
			tape.load_clip(n)
		print("TOUR Stage ",route_count,"  ",touched+1,"  letters ",game.letters)
	if trying_letter:
		for item in game.items:
			if item.kind=="letter" and game.foot==item.pad:
				return {"x":signf(item.p.x-game.p.x)}
		if tape.position>=tape.clip.size():
			return {}
		var bits=tape.clip[tape.position]
		tape.position+=1
		return Tape.decode(bits)
	return bot.act(game)

func fail(reason):
	done=true
	printerr("TEST FAILED ",reason," in ",state," stage ",touched,"  step ",steps)
	
func _process(delta):
	super(delta)
	if done or busy:
		return
	if not active:
		if state!="title" or panel!="difficulty":
			return
		active=true
	if state in ["play","clear"]:
		for step in 52:
			var before=state
			var bell=game.rest_pad
			super._physics_process(DT)
			steps+=1
			if steps>16000:
				fail("Timeout")
				return
			if before=="play" and game.rest_pad!=bell:
				shrines+=1
				var copy=Profile.new()
				copy.read_from_disk()
				if copy.data.rest!=game.rest_pad or copy.data.room!=game.index:
					fail("Checkpoint")
					return
			if busy or before!=state:
				break
	elif state=="letter":
		_activate()
		if trying_letter:
			trying_letter=false
			_retry()
	elif state in ["passage","intro","end","credits"]:
		_activate()
	elif state=="epilogue":
		if page==0:
			var check=Profile.new()
			check.read_from_disk()
			if route_count!=32 or shrines!=24 or not check.data.finished or check.data["clear"]!=255 or whole!=tales[2].begins_with("Eight letters") or whole and check.data.letters!=255:
				fail("Completion "+str(check.data)+" "+str(shrines))
				return
			print("TOUR Ending ",whole,"  stages ",route_count,"  shrines ",shrines)
			epilogue_ok=true
		_activate()
	elif state=="title":
		if panel=="title":
			focus=menu.find("The Vigil")
			if not epilogue_ok or focus<0:
				fail("No Vigil")
				return
		_activate()
	elif state=="vigil_done":
		if age<0.62:
			for i in 8:
				super._physics_process(DT)
			return
		var check=Profile.new()
		check.read_from_disk()
		if route_count!=40 or check.data.vigil_time<=0.0:
			fail("Vigil")
			return
		print("TOUR SUCCESS ending ",whole,"  stages ",route_count,"  time ",check.data.vigil_time)
		done=true
	else:
		fail("Invalid state")

