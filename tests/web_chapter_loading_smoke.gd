extends SceneTree
func _initialize() -> void:
	call_deferred("run")

func wait_loaded(game: Node) -> bool:
	var deadline:=Time.get_ticks_msec()+30000
	while game.gravity_loading and Time.get_ticks_msec()<deadline:
		await process_frame
	return not game.gravity_loading

func run() -> void:
	var game=load("res://scenes/bridge.tscn").instantiate()
	game.force_web_loading=true
	root.add_child(game)
	current_scene=game
	await process_frame
	var old_gate: WeakRef=weakref(game.time_gate)
	game.finished=true
	game.enter_gravity_chapter()
	assert(game.gravity_loading and game.chapter_one_released)
	assert(await wait_loaded(game))
	assert(old_gate.get_ref()==null)
	assert(game.gravity.load_complete and game.hero.visible)
	assert(game.gravity.web_garden_step==0)
	assert(game.gravity.prepare_light_preview())
	assert(game.gravity.web_garden_step==3 and game.gravity.flipped)
	game.reset_current_chapter()
	assert(await wait_loaded(game))
	assert(game.gravity.load_complete and game.hero.visible and game.gravity.stage==0)
	game.reset_level()
	assert(await wait_loaded(game))
	assert(not is_instance_valid(game.gravity) and is_instance_valid(game.time_gate))
	assert(game.hero.visible and not game.chapter_one_released)
	print("WEB CHAPTER LOAD SMOKE PASSED")
	quit()
