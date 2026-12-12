extends SceneTree

const Save=preload("res://code/profile.gd")
var fails=[]
func replace_test_file(path,contents):
	var f=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(contents)
	f.close()

func _initialize():
	if not OS.get_user_data_dir().replace("\\","/").contains("/qa/profile/"):
		quit(2)
		return
	var a=Save.new()
	var main=Save.PATH
	replace_test_file(main,"[journey]\nstarted=true\nroom=12\nletters=7\n\n[options]\nauto_pause=false\n")
	a.read_from_disk()
	if a.data.room!=12 or a.data.letters!=7 or a.options.auto_pause:fails.append("older progress")
	for n in [13,14,15]:
		a.data.room=n
		a.save()
		if a.error:fails.append("write "+str(n))
	var hash14=FileAccess.get_sha256(main+".bak")
	replace_test_file(main,"")
	var b=Save.new()
	b.read_from_disk()
	if not b.recovered or b.data.room!=14 or b.options.auto_pause:fails.append("empty")
	b.save()
	if b.error or hash14!=FileAccess.get_sha256(main+".bak"):fails.append("preserve good copy")
	replace_test_file(main,"[snapshot]\nversion=1\n\n[journey]\nstarted=true\nroom=0\n")
	var c=Save.new()
	c.read_from_disk()
	if c.data.room!=14 or not c.recovered:fails.append("truncated")
	c.save()
	if c.error:fails.append("second recovery")
	c.data.room=21
	c.data.letters=63
	c.save()
	var dir=DirAccess.open("user://")
	if dir.rename(main,main+".new")!=OK:fails.append("test interrupted promotion")
	var d=Save.new()
	d.read_from_disk()
	if not d.recovered or d.data.room!=21 or d.data.letters!=63:fails.append("interrupted promotion")
	d.save()
	var e=Save.new()
	e.read_from_disk()
	if e.recovered or e.data!=d.data or e.options!=d.options:fails.append("restored")
	print("Recovery failures ",fails)
	quit(0 if fails.is_empty() else 1)

