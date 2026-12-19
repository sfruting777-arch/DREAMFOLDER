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
	game.request_fold()
	if not verify(not game.opened, "cannot fold from spawn"): return
	game.yaw=0.0
	game.move_vector=Vector2(0,-1)
	await steps(335)
	game.move_vector=Vector2.ZERO
	await steps(20)
	print("Approach: ",game.player.position)
	if not verify(game.can_fold(), "player can approach fold"): return
	game.request_fold()
	await steps(110)
	if not verify(game.opened and absf(game.hinge.rotation.x)<0.01, "bridge fully lowered"): return
	game.move_vector=Vector2(0,-1)
	await steps(180)
	if not verify(game.player.position.z < -43 and game.player.is_on_floor(), "cross folded bridge"): return
	await steps(460)
	if not verify(game.finished, "reach chapter exit"): return
	game.reset_level()
	await steps(30)
	if not verify(not game.finished and not game.opened and game.player.is_on_floor(), "reset works"): return
	game.player.position=Vector3(30,-25,0)
	await steps(4)
	if not verify(game.player.position.x<3 and game.player.position.z>0, "fall respawn"): return
	quit()
