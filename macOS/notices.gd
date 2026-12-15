extends SceneTree
func _init():
	var f=FileAccess.open("res://Godot-Licenses.txt",FileAccess.WRITE)
	f.store_line(Engine.get_license_text())
	for c in Engine.get_copyright_info():
		f.store_line(c.name)
		for p in c.parts:
			f.store_line("\n".join(p.copyright))
			f.store_line(p.license)
	var licenses=Engine.get_license_info()
	for key in licenses:
		f.store_line(key+"\n"+licenses[key])
	f.close()
	quit()
