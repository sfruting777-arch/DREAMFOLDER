extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func frames(n:int) -> void:
	for i in range(n): await physics_frame
func verify(ok:bool,msg:String) -> bool:
	if not ok:
		push_error("FAIL "+msg)
		quit(1)
		return false
	print("PASS "+msg)
	return true
func run() -> void:
	var game=load("res://scenes/bridge.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	await frames(5)
	game.set_physics_process(false)
	game.time_gate.begin()
	game.time_gate.advance(game.time_gate.DURATION+0.2,0.0)
	await frames(2)
	if not verify(game.time_gate.opened and game.time_gate.blocker.disabled,"gate releases collider"): return
	var window:MeshInstance3D=game.time_gate.window
	var z:float=window.global_position.z
	game.player.global_position=Vector3(0,0.87,z+0.50)
	if not verify(not game.try_portal_entry(window,1,2.62,4.65,Vector3.BACK),"no backward entry"): return
	game.player.global_position.x=3.0
	if not verify(not game.try_portal_entry(window,1,2.62,4.65,Vector3.FORWARD),"no side entry"): return
	game.player.global_position=Vector3(0,0.87,z+0.90)
	game.yaw=0.0
	game.move_vector=Vector2(0,-1)
	game.set_physics_process(true)
	for i in range(120):
		await physics_frame
		if game.portal_entry_kind==1: break
	game.set_physics_process(false)
	if not verify(game.portal_entry_kind==1,"walking forward triggers gate"): return
	game.step_portal_entry(0.30)
	if not verify(game.hero.visible and not game.portal_entry_done,"hero remains visible during crossing"): return
	game.step_portal_entry(1.0)
	if not verify(not game.hero.visible and game.player.global_position.z<z-0.8 and game.finished,"whole hero crosses before hide"): return
	game._process(1.0)
	await process_frame
	await process_frame
	if not verify(is_instance_valid(game.gravity) and game.portal_entry_kind==0 and game.hero.visible,"chapter II actual scene loaded, hero restored"): return
	var chapter=game.gravity
	if not verify(chapter.prepare_light_preview(),"chapter II native puzzle/flip state succeeds"): return
	game.player.global_position=chapter.to_global(Vector3(0,chapter.FINALE_HEIGHT+0.87,chapter.FINALE_LANDING_Z))
	game.request_action()
	if not verify(chapter.active==5,"final chapter ritual begins"): return
	chapter.advance(chapter.HOURGLASS.DURATION+0.1)
	chapter.advance(chapter.RITUAL_END-chapter.HOURGLASS.DURATION+0.1)
	await process_frame
	await process_frame
	if not verify(chapter.chronos_finale.portal_ready and chapter.chronos_finale.room_capture_ready,"book and bedroom preview ready"): return
	var book:MeshInstance3D=chapter.chronos_finale.portal
	var plane:float=book.global_position.z
	game.player.global_position=Vector3(book.global_position.x,chapter.FINALE_HEIGHT+0.87,plane+0.90)
	game.yaw=0.0
	game.move_vector=Vector2(0,-1)
	game.set_physics_process(true)
	for i in range(120):
		await physics_frame
		if game.portal_entry_kind==2: break
	game.set_physics_process(false)
	if not verify(game.portal_entry_kind==2,"walking forward triggers final book"): return
	game.step_portal_entry(0.30)
	if not verify(game.hero.visible and not game.portal_entry_done,"book crossing does not hide early"): return
	game.step_portal_entry(1.0)
	if not verify(not game.hero.visible and game.player.global_position.z<plane-0.8,"whole hero enters book"): return
	game._process(1.0)
	await process_frame
	await process_frame
	await process_frame
	if not verify(is_instance_valid(current_scene) and current_scene.name=="DreamBedroomTest","actual bedroom becomes current scene"): return
	if not verify(current_scene.get_node("FirstPerson").current and current_scene.find_child("SleepingHero",true,false)!=null,"first-person bedroom and sleeping hero active"): return
	if not verify(not has_meta("dreamfolder_room_arrival"),"arrival fade initialized"): return
	print("PORTALS_END_TO_END_OK")
	quit()
