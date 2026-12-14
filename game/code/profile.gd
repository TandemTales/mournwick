extends RefCounted

var bindings=preload("res://code/bindings.gd").new()
const PATH = "user://mournwick.cfg"
const DEFAULT = {"started":false,"room":0,"rest":0,"unlocked":0,"letters":0,"difficulty":1,
	"ashes":0,"defeats":0,"kills":0,"seconds":0.0,"finished":false,"best":0,"clear":0,
	"vigil_time":0.0,"at_ending":false,"xp":0,"secrets":0,"spell":0}
var data = DEFAULT.duplicate()
var options = {"music":80,"fx":90,"ambience":70,"motion":true,"hints":true,"fullscreen":false,"auto_pause":true}
var writable=true
var error=false
var recovered=false

static func snapshot(path):
	if not FileAccess.file_exists(path):
		return null
	var cfg=ConfigFile.new()
	if cfg.load(path)!=OK:
		return null
	# An empty or truncated config can parse successfully. Older playtest
	# builds have no footer and still contain these two campaign fields.
	if not cfg.has_section_key("journey","started") or not cfg.has_section_key("journey","room"):
		return null
	if not cfg.get_value("journey","started") is bool or not cfg.get_value("journey","room") is int:
		return null
	if cfg.has_section("snapshot") and cfg.get_value("commit","complete",false)!=true:
		return null
	return cfg

func read_from_disk():
	var cfg=snapshot(PATH)
	recovered=false
	if cfg==null:
		cfg=snapshot(PATH+".new")
		if cfg==null:
			cfg=snapshot(PATH+".bak")
		recovered=cfg!=null
	if cfg==null:
		return
	bindings.read(cfg)
	for k in data:
		var v=cfg.get_value("journey",k,data[k])
		if typeof(v)==typeof(data[k]):
			data[k]=v
	for k in options:
		var v=cfg.get_value("options",k,options[k])
		if typeof(v)==typeof(options[k]):
			options[k]=v
	data.room=clampi(data.room,0,31)
	data.unlocked=clampi(data.unlocked,0,31)
	data.difficulty=clampi(data.difficulty,0,2)
	data.letters=clampi(data.letters,0,255)
	data["clear"]=clampi(data["clear"],0,255)
	# Earlier builds counted all kills together. Credit the first victory
	# over each warden at its higher rate without replaying any encounters.
	if not cfg.has_section_key("journey","xp"):
		data.xp = maxi(0, data.kills) * 10
		for chapter in 8:
			if data["clear"] & (1 << chapter):
				data.xp += 40
	data.xp = maxi(0, data.xp)
	data.secrets = clampi(data.secrets, 0, 0xffffff)
	var magic = preload("res://code/grimoire.gd").new()
	magic.restore(data)
	data.spell = magic.selected
	for k in ["music","fx","ambience"]:
		options[k]=clampi(options[k],0,100)

func save():
	if not writable:
		return
	var cfg=ConfigFile.new()
	cfg.set_value("snapshot","version",1)
	bindings.store(cfg)
	for k in data:
		cfg.set_value("journey",k,data[k])
	for k in options:
		cfg.set_value("options",k,options[k])
	cfg.set_value("commit","complete",true)
	var dir=DirAccess.open("user://")
	if dir==null or cfg.save(PATH+".new")!=OK or snapshot(PATH+".new")==null:
		error=true
		return
	if FileAccess.file_exists(PATH):
		# After recovery never replace the good backup with a damaged primary.
		var previous=PATH+(".bak" if snapshot(PATH)!=null else ".damaged")
		if dir.rename(PATH,previous)!=OK:
			error=true
			return
	error=dir.rename(PATH+".new",PATH)!=OK

func reset(mode):
	data=DEFAULT.duplicate()
	data.difficulty=mode
	data.started=true
	save()

