extends SceneTree
## Bir sahneyi açıp ekran görüntüsü alır (doğrulama için; sanal ekranla çalışır).
##
##   SHOT_SCENE=res://... SHOT_OUT=/yol/cikis.png [SHOT_ANIM=Walk] [SHOT_VIEW=yaw,pitch,mesafe,yukseklik]
##   [SHOT_EQUIP=yay,bork] [SHOT_FRAMES=40]
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --script tools/screenshot.gd

func _initialize() -> void:
	var scene: Node = load(OS.get_environment("SHOT_SCENE")).instantiate()
	root.add_child(scene)
	await process_frame
	var humanoid := scene.get_node_or_null("Humanoid") as Humanoid
	if humanoid:
		for id in OS.get_environment("SHOT_EQUIP").split(",", false):
			humanoid.equip(load("res://assets/equipment/items/%s.tres" % id))
		var anim := OS.get_environment("SHOT_ANIM")
		if anim != "":
			humanoid.play(StringName(anim), 0.0)
	var view := OS.get_environment("SHOT_VIEW")
	if view != "" and scene.has_method("set_view"):
		var v := view.split_floats(",")
		scene.set_view(v[0], v[1], v[2], v[3])
	var frames := int(OS.get_environment("SHOT_FRAMES")) if OS.get_environment("SHOT_FRAMES") != "" else 40
	for i in frames:
		await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(OS.get_environment("SHOT_OUT"))
	print("Görüntü kaydedildi: ", OS.get_environment("SHOT_OUT"))
	quit()
