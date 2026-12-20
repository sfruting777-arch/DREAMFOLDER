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
	root.add_child(game)
	await steps(30)
	if not verify(game.player.is_on_floor(), "spawn on deck"): return
	if not verify(absf(game.hinge.rotation.x-PI*0.5)<0.01 and game.hinge.position.y+4.0<=-2.29 and game.panel_collider.disabled, "detached slab hangs vertically below bridge"): return
	if not verify(game.hero_animation.get_animation_list().size() == 14 and game.hero_state == game.IDLE_CLIP, "nomad imported with fourteen animations and idle"): return
	if not verify(game.camera.global_position.distance_to(game.player.global_position)>2.5, "third-person camera offset"): return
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
	if not verify(game.opened and game.bridge_ready and absf(game.hinge.rotation.x)<0.01 and absf(game.hinge.position.y+0.4)<0.01 and not game.panel_collider.disabled, "panel settles flush and becomes walkable"): return
	if not verify(game.fold_magic.wave_age >= 0.0 and game.fold_magic.deck_materials[2].get_shader_parameter("spell_wave") > 0.0, "golden wave follows bridge connection"): return
	game.move_vector=Vector2(0,-1)
	await steps(int(ceil(17.0 / game.WALK_SPEED * 60.0)))
	if not verify(game.player.position.z < -43 and game.player.is_on_floor(), "cross folded bridge"): return
	if not verify(not game.fold_magic.active and game.fold_magic.particles.visible_instance_count == 0, "spell completes and particles are hidden"): return
	await steps(int(ceil(42.0 / game.WALK_SPEED * 60.0)))
	if not verify(game.finished, "reach chapter exit"): return
	game.reset_level()
	await steps(30)
	if not verify(not game.finished and not game.opened and not game.bridge_ready and game.panel_collider.disabled and absf(game.hinge.position.y+6.3)<0.01 and game.player.is_on_floor(), "reset works"): return
	game.player.position=Vector3(30,-25,0)
	await steps(4)
	if not verify(game.player.position.x<3 and game.player.position.z>0, "fall respawn"): return
	quit()
