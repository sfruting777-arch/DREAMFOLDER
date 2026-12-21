extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func verify(ok: bool, label: String) -> bool:
	if not ok:
		push_error("FAIL: "+label)
		quit(1)
		return false
	print("PASS: "+label)
	return true

func run() -> void:
	var game=load("res://scenes/bridge.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	var chapter=game.gravity
	if not verify(is_instance_valid(chapter) and chapter.stage==0,"main scene starts Chapter II"): return
	# Make the existing chapter clock deterministic; explicit calls below
	# exercise the same fold state machine used by the player's actions.
	game.set_physics_process(false)
	var art: Node3D=chapter.abyss_dressing
	var dust_count:=0
	var skyline_count:=0
	for group in art.get_children():
		if not verify(group is MultiMeshInstance3D and group.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"decorative batch has no collision or shadows"): return
		if group.multimesh.use_custom_data:
			dust_count+=group.multimesh.instance_count
		else:
			skyline_count+=group.multimesh.instance_count
	if not verify(art.get_parent()==chapter.lower and art.visible and art.get_child_count()==5 and dust_count==96 and skyline_count>100,"dark-only skyline and bounded dust batches"): return
	if not verify(chapter.shared_rock.surface_get_array_len(0)==108,"chipped mesh uses 36 triangles"): return
	var first_lip: Vector3=chapter.to_global(Vector3(0,0.87,-8.0))
	if not verify(chapter.begin(first_lip),"first gap allows folding from its lip"): return
	chapter.advance(3.7)
	await process_frame
	if not verify(chapter.stage==1 and not chapter.block_colliders[0].disabled and chapter.gap_barriers[0].disabled,"first gap seats and enables its floor"): return
	var ring_control: Vector3=chapter.to_global(Vector3(0,0.87,-24.0))
	for i in range(3):
		for _step in range(chapter.PUZZLE_TARGETS[i]):
			if not verify(chapter.begin(ring_control),"ring interaction available"): return
			chapter.advance(1.0)
	if not verify(chapter.awakening(),"three solved rings trigger the awakening"): return
	chapter.advance(9.1)
	await process_frame
	if not verify(chapter.stage==2 and chapter.engine_awake and not chapter.block_colliders[1].disabled,"awakening unlocks second crossing"): return
	var seal: Vector3=chapter.to_global(Vector3(0,0.87,chapter.PLAZA_Z))
	if not verify(chapter.begin(seal),"sanctuary seal starts the flip"): return
	chapter.advance(4.0)
	if not verify(chapter.world_pivot.rotation.z>0.0 and chapter.world_pivot.rotation.z<PI,"worlds rotate in the existing cinematic"): return
	chapter.advance(4.1)
	await process_frame
	if not verify(chapter.flipped and not art.visible and chapter.lower_colliders[0].disabled and not chapter.upper_colliders[0].disabled,"light world has no new decor and correct floor"): return
	if not verify(chapter.begin(seal),"seal permits returning to dark world"): return
	chapter.advance(8.1)
	await process_frame
	if not verify(not chapter.flipped and art.visible and not chapter.block_colliders[1].disabled and chapter.upper_colliders[0].disabled,"dark world returns with solved gaps preserved"): return
	game.queue_free()
	await process_frame
	await process_frame
	quit()
