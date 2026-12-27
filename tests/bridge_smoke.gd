extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func steps(n: int) -> void:
	for i in range(n):
		await physics_frame

func verify(condition: bool, description: String) -> bool:
	if not condition:
		push_error("FAIL: "+description)
		quit(1)
		return false
	print("PASS: "+description)
	return true

func run() -> void:
	var game = load("res://scenes/bridge.tscn").instantiate()
	game.force_web_profile=OS.get_cmdline_user_args().has("--web-profile")
	if not verify(not game.start_in_gravity and not game.start_in_light_preview,"production scene starts in Chapter I without a preview skip"): return
	root.add_child(game)
	await steps(30)
	if not verify(game.player.is_on_floor(), "spawn on deck"): return
	if not verify(absf(game.hinge.rotation.x-PI*0.5)<0.01 and game.hinge.position.y+4.0<=-2.29 and game.panel_collider.disabled, "detached slab hangs vertically below bridge"): return
	if not verify(game.hero_animation.get_animation_list().size() == 14 and game.hero_state == game.IDLE_CLIP, "nomad imported with fourteen animations and idle"): return
	if not verify(game.camera.global_position.distance_to(game.player.global_position)>2.5, "third-person camera offset"): return
	# Deliberately walk against each exposed side, entrance, and both gap lips.
	for sample in [
		[Vector3(3.7,0.87,-7), Vector2(1,0)],
		[Vector3(-3.7,0.87,-7), Vector2(-1,0)],
		[Vector3(0,0.87,3.4), Vector2(0,1)],
		[Vector3(0,0.87,-31.4), Vector2(0,-1)],
		[Vector3(0,0.87,-40.6), Vector2(0,1)],
		[Vector3(3.7,0.87,-50), Vector2(1,0)],
		[Vector3(3.5,0.87,-85.4), Vector2(0,-1)],
	]:
		game.reset_player()
		game.player.position = sample[0]
		game.yaw = 0.0
		game.move_vector = sample[1]
		await steps(80)
		if not verify(game.player.is_on_floor() and game.player.position.distance_to(sample[0]) < 1.0 and game.player.position.y > 0.7, "invisible safety rail prevents falling"): return
	game.reset_player()
	await steps(30)
	game.request_fold()
	if not verify(not game.opened, "cannot fold from spawn"): return
	game.yaw=0.0
	game.move_vector=Vector2(0,-1)
	await steps(100)
	if not verify(game.hero_state == game.WALK_CLIP, "walk animation plays during motion"): return
	await steps(int(ceil(29.0 / game.WALK_SPEED * 60.0)) - 100)
	game.move_vector=Vector2.ZERO
	await steps(20)
	print("Approach: ",game.player.position)
	if not verify(game.can_fold(), "player can approach fold"): return
	game.request_fold()
	if not verify(game.hero_state == game.CAST_CLIP, "fold triggers magic cast animation"): return
	if not verify(game.fold_magic.active and game.fold_magic.particles.visible_instance_count == 160, "golden spell starts with original cast"): return
	await steps(45)
	if not verify(game.hinge.position.y > -6.3 and absf(game.hinge.rotation.x-PI*0.5)<0.01 and game.panel_collider.disabled, "panel rises vertically without collision"): return
	if not verify(game.fold_magic.deck_materials[2].get_shader_parameter("spell_charge") > 0.1, "golden inlay charges during lift"): return
	await steps(70)
	if not verify(game.hinge.position.y > 0.9 and game.hinge.rotation.x > 0.01 and game.hinge.rotation.x < PI*0.5 and game.panel_collider.disabled, "panel rotates around its center above the gap"): return
	await steps(100)
	if not verify(game.opened and game.bridge_ready and absf(game.hinge.rotation.x)<0.01 and absf(game.hinge.position.y+0.4)<0.01 and not game.panel_collider.disabled and game.gap_rails[0].disabled and game.gap_rails[1].disabled, "panel settles flush and becomes walkable"): return
	if not verify(game.fold_magic.wave_age >= 0.0 and game.fold_magic.deck_materials[2].get_shader_parameter("spell_wave") > 0.0, "golden wave follows bridge connection"): return
	game.move_vector=Vector2(0,-1)
	await steps(int(ceil(17.0 / game.WALK_SPEED * 60.0)))
	if not verify(game.player.position.z < -43 and game.player.is_on_floor(), "cross folded bridge"): return
	if not verify(not game.fold_magic.active and game.fold_magic.particles.visible_instance_count == 0, "spell completes and particles are hidden"): return
	await steps(int(ceil(20.0 / game.WALK_SPEED * 60.0)))
	game.move_vector=Vector2.ZERO
	await steps(20)
	if not verify(game.can_open_gate() and game.fold_label.available and not game.time_gate.opened and absf(game.player.position.z+65.1)<2.1, "portal action available on the last floor medallion"): return
	game.request_action()
	if not verify(game.time_gate.opening and game.hero_state==game.CAST_CLIP, "gate reuses original cast animation"): return
	await steps(int(ceil(game.time_gate.DURATION*60.0))+24)
	if not verify(game.time_gate.opened and game.time_gate.blocker.disabled, "gate opens and releases passage"): return
	game.move_vector=Vector2(0,-1)
	await steps(int(ceil(22.0 / game.WALK_SPEED * 60.0)))
	if not verify(game.finished, "cross opened time gate to finish chapter"): return
	# The real gate, not the debug launch, transfers the same hero to II.
	game.move_vector=Vector2.ZERO
	await steps(120)
	if not verify(is_instance_valid(game.gravity) and game.gravity.stage==0 and not game.gravity.flipped and not game.gravity.engine_awake,"Chapter I gate transitions to the unsolved dark world of Chapter II"): return
	if not verify(game.player.is_on_floor() and game.player.global_position.distance_to(game.gravity.checkpoint())<0.15,"same player safely arrives at the dark-world entrance"): return

	# Continue from the actual gate-created chapter, using the same hero
	# action handler at every puzzle site. Travel positions are sampled.
	game.set_physics_process(false)
	var chapter=game.gravity
	game.player.global_position=chapter.to_global(Vector3(0,0.87,-8.0))
	game.request_action()
	chapter.advance(chapter.BLOCK_TIME+0.05)
	if not verify(chapter.stage==1,"continuous run: first dark-world crossing opens"): return
	game.player.global_position=chapter.to_global(Vector3(0,0.87,-24.0))
	for i in range(3):
		game.request_action()
		chapter.advance(chapter.RING_TIME+0.05)
	chapter.advance(chapter.AWAKEN_TIME+0.05)
	if not verify(chapter.stage==2 and chapter.engine_awake,"continuous run: three rings awaken the solar heart"): return
	game.player.global_position=chapter.to_global(Vector3(0,0.87,chapter.PLAZA_Z))
	game.request_action()
	chapter.advance(chapter.FLIP_TIME+0.05)
	if not verify(chapter.flipped and chapter.stage==3,"continuous run: dark world becomes daylight"): return
	game.player.global_position=chapter.to_global(Vector3(0,chapter.FINALE_HEIGHT+0.87,chapter.FINALE_LANDING_Z))
	game.request_action()
	if not verify(chapter.active==5,"continuous run: finale starts after the real Chapter I portal"): return
	chapter.advance(chapter.HOURGLASS.DURATION+0.1)
	chapter.advance(chapter.RITUAL_END-chapter.HOURGLASS.DURATION+0.1)
	if not verify(chapter.hourglass.finished and chapter.chronos_finale.portal_ready and not chapter.is_busy(),"continuous run: Chapter II final book portal opens"): return
	game.set_physics_process(true)
	game.reset_level()
	await steps(30)
	if not verify(not game.finished and not game.opened and not game.bridge_ready and not game.time_gate.opened and game.panel_collider.disabled and not game.gap_rails[0].disabled and not game.gap_rails[1].disabled and absf(game.hinge.position.y+6.3)<0.01 and game.player.is_on_floor(), "reset works"): return
	game.player.position=Vector3(30,-25,0)
	await steps(4)
	if not verify(game.player.position.x<3 and game.player.position.z>0, "fall respawn"): return
	quit()
