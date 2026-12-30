extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_file("res://scenes/studio_intro.tscn")
	await process_frame
	await process_frame
	assert(current_scene.name=="StudioIntro")
	assert(current_scene.video.stream != null)
	assert(current_scene.video.is_playing())
	print("PASS studio video started")
	await create_timer(5.5).timeout
	assert(current_scene.name=="DreamIntro")
	var book=current_scene
	assert(book.continue_to_game)
	book.set_process(false)
	book._process(1.3)
	book._start(book.Stage.OPENING)
	book._process(2.1)
	book.narration.stop()
	book.narration.finished.emit()
	book._process(.02)
	assert(book.ready_for_input)
	book._start(book.Stage.TURNING)
	book._process(1.3)
	book._start(book.Stage.DIVING)
	book._process(2.0)
	book.set_process(true)
	for i in range(600):
		await process_frame
		if is_instance_valid(current_scene) and current_scene.name != "DreamIntro": break
	assert(current_scene.name=="BridgeOfDreams")
	assert(current_scene.hero.visible)
	print("PASS studio -> book -> Chapter I")
	assert(current_scene.has_node("IntroGestureGuide"))
	await create_timer(4.3).timeout
	assert(not current_scene.has_node("IntroGestureGuide"))
	print("PASS guides fade without changing input")
	quit()
