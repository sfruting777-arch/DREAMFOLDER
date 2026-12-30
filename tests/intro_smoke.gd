extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func wait_frames(n:int) -> void:
	for i in range(n): await process_frame

func snap(n:String) -> void:
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://"+n+".png")

func tap(room:Node) -> void:
	var e:=InputEventScreenTouch.new()
	e.pressed=true
	e.position=room.get("seal").get_global_rect().get_center()
	room.call("_input",e)

func run() -> void:
	var portrait:bool="--portrait" in OS.get_cmdline_user_args()
	root.size=Vector2i(706,1160) if portrait else Vector2i(1280,720)
	var room:Node=load("res://scenes/dream_intro_test.tscn").instantiate()
	root.add_child(room)
	await process_frame
	room.set_process(false)
	room.call("_process",1.3)
	await wait_frames(2)
	assert(room.get("stage")==0 and room.get("ready_for_input"))
	assert(is_equal_approx(room.get("cover_hinge").rotation.z,0))
	var suffix: String = "_portrait" if portrait else "_landscape"
	await snap("closed"+suffix)
	tap(room)
	assert(room.get("stage")==1)
	room.call("_process",.65)
	await wait_frames(2)
	await snap("opening"+suffix)
	room.call("_process",1.5)
	room.call("_process",.02)
	await wait_frames(2)
	assert(room.get("stage")==2 and not room.get("ready_for_input"))
	assert(room.get("narration_started"))
	assert(room.get("narration").stream.get_length()>6.0)
	# Simulate narration completion without waiting for real-time audio in smoke test.
	room.get("narration").stop()
	room.get("narration").finished.emit()
	room.call("_process",.02)
	assert(room.get("ready_for_input"))
	assert(is_equal_approx(room.get("cover_hinge").rotation.z,PI))
	await snap("title"+suffix)
	tap(room)
	assert(room.get("stage")==3)
	room.call("_process",.55)
	await wait_frames(2)
	await snap("turning"+suffix)
	room.call("_process",.7)
	room.call("_process",.02)
	assert(room.get("stage")==4)
	await wait_frames(2)
	await snap("chapter"+suffix)
	tap(room)
	assert(room.get("stage")==5)
	room.call("_process",1.1)
	await wait_frames(2)
	await snap("diving"+suffix)
	room.call("_process",.8)
	room.call("_process",.01)
	assert(room.get("stage")==6)
	tap(room)
	assert(room.get("stage")==0)
	assert(not room.get("narration_started") and not room.get("narration_complete"))
	print("INTRO SMOKE PASSED: ",suffix)
	room.get("sound").stop()
	room.queue_free()
	await wait_frames(2)
	quit()
