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
	assert(current_scene.prepared_book.textures.size()==4)
	assert(not current_scene.prepared_book.is_processing())
	var studio=current_scene
	var initial_book=studio.prepared_book
	var started_usec: int=studio.clip_started_usec
	if "--no-finished" in OS.get_cmdline_user_args():
		studio.video.finished.disconnect(studio._go_book)
	print("PASS studio video started with book already prepared")
	while current_scene==studio and Time.get_ticks_usec()-started_usec<5000000:
		await process_frame
	assert(current_scene.name=="DreamIntro")
	assert(current_scene==initial_book)
	print("PASS warm book revealed within 5 s even without relying on video finished: ", (Time.get_ticks_usec()-started_usec)/1000000.0)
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
	var deadline:=Time.get_ticks_msec()+15000
	while Time.get_ticks_msec()<deadline:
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
