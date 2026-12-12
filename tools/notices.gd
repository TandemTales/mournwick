extends SceneTree

# Generate the distribution notice from the engine used for this export.
# Run with the project root set to game/.
func _initialize():
	var f=FileAccess.open("res://../build/Notices.txt",FileAccess.WRITE)
	if f==null:
		printerr("Cannot write notices")
		quit(1)
		return
	f.store_line("MOURNWICK")
	f.store_line("Engine and typeface notices")
	f.store_line("")
	f.store_line("Godot Engine "+str(Engine.get_version_info().string))
	f.store_line(Engine.get_license_text())
	for key in ["Cinzel","Spectral"]:
		f.store_line("\n\n"+key+"\n")
		f.store_line(FileAccess.get_file_as_string("res://type/"+key+"-OFL.txt"))
	f.store_line("\nGodot Engine components\n")
	for entry in Engine.get_copyright_info():
		f.store_line("\n"+entry.name)
		for part in entry.parts:
			for holder in part.copyright:
				f.store_line("Copyright "+holder)
			f.store_line(part.license)
	f.store_line("\nThird-party license texts\n")
	var licenses=Engine.get_license_info()
	var names=licenses.keys()
	names.sort()
	for key in names:
		f.store_line("\n\n"+key+"\n")
		f.store_line(licenses[key])
	f.close()
	quit()
