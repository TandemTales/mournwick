extends SceneTree
func _initialize():
	for prop in ProjectSettings.get_property_list():
		if "audio/" in prop.name and ("playback" in prop.name or "web" in prop.name or "latency" in prop.name):
			print(prop.name," = ",ProjectSettings.get_setting(prop.name),"  ",prop.hint_string)
	for k in ClassDB.class_get_integer_constant_list("AudioServer"):
		if "PLAYBACK" in k:print(k," = ",ClassDB.class_get_integer_constant("AudioServer",k))
	quit()

