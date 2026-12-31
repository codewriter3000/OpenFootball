extends SceneTree
## Makes assets/boot_splash.png, the still picture Godot shows while it starts,
## from the first frame of the splash screen. Needs a window to draw in.
##     godot --path . -s tools/art/boot_splash.gd

const OUT := "res://assets/boot_splash.png"


func _initialize() -> void:
	Look.apply()
	var view := SubViewport.new()
	view.size = Vector2i(2560, 1440)
	view.size_2d_override = Vector2i(1280, 720)
	view.size_2d_override_stretch = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var splash := SplashScreen.new()
	view.add_child(splash)
	splash.build()
	splash.process_mode = Node.PROCESS_MODE_DISABLED     # it stays on the first frame
	for i: int in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := view.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var err := img.save_png(OUT)
	print("saved " if err == OK else "could not save ", OUT)
	quit(err)
