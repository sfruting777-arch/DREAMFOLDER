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
	game.start_in_gravity=true
	game.start_in_light_preview=false
	root.add_child(game)
	await physics_frame
	await physics_frame
	var chapter=game.gravity
	if not verify(is_instance_valid(chapter) and chapter.stage==0,"main scene starts Chapter II"): return
	# Make the existing chapter clock deterministic; explicit calls below
	# exercise the same fold state machine used by the player's actions.
	game.set_physics_process(false)
	var audio=game.scene_audio
	var base_db: float=audio.FOOTSTEP_BASE_DB
	var dark_db: float=base_db+linear_to_db(0.8)
	if not verify(is_equal_approx(audio.foot.volume_db,dark_db),"dark world alone starts 20 percent quieter"): return
	audio.reset_audio()
	audio.update_steps(true,0.0)
	audio.update_steps(true,0.05)
	var dark_sample: AudioStream=audio.foot.stream
	var dark_pitch: float=audio.foot.pitch_scale
	if not verify(dark_sample==audio.STEPS[0],"dark world uses original stone footstep recording"): return
	audio.reset_audio()
	audio.update_gravity_ambience(1.5,chapter.night_amount,chapter.wake_serial,false)
	if not verify(audio.abyss_air.playing and chapter.night_amount==1.0,"dark world activates its own quiet ambient layer"): return
	var music=game.get_node("BackgroundMusic")
	music._process(0.01)
	if not verify(music.chapter_mix==1.0 and music.dark_mix==1.0 and music.volume_db<=-79.9 and (not music.playing or music.stream_paused) and music.dark_player.playing,"Chapter II starts exclusively with its own soundtrack"): return
	if not verify(chapter.fragment_batches.size()>12 and "shadows_disabled" in chapter.fragment_mat.shader.code,"detached stone uses stable shading"): return
	for batch in chapter.fragment_batches:
		if not verify(batch.material_override==chapter.fragment_mat and batch.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"fragment avoids moving shadow maps"): return
	# Each repeated column has a single visible top face: the hidden shaft
	# is buried 2 cm in the cap/plinth, never coplanar with their outer faces.
	for h: float in [3.91,4.83,5.5,6.9,7.0,8.5,10.5,12.0]:
		var span: Vector2=chapter.pillar_shaft_span(h)
		if not verify(span.x>0.85 and span.x<0.9 and span.y>h-0.8 and span.y<h-0.75 and span.y>span.x,"column shaft joins both stone caps without coplanar top or bottom surfaces"): return
	# Check all four recurring arches, not just the first screenshot.
	var arch_blocks:=0
	var arch_insets:=0
	var arch_gold:=0
	for i in range(4):
		for layer in chapter.side_arch_layers(-1.25-float(i)*9.5,-1.0 if i%2==0 else 1.0,i):
			var size: Vector3=layer[1]
			var x:=absf(layer[0].x)
			if size.is_equal_approx(chapter.SIDE_ARCH_BODY):
				arch_blocks+=1
				if not verify(is_equal_approx(x,chapter.SIDE_ARCH_X) and size.z<0.54,"arch voussoir has non-overlapping width and new depth"): return
			elif size.is_equal_approx(chapter.SIDE_ARCH_INSET):
				arch_insets+=1
				if not verify(is_equal_approx(x,chapter.SIDE_ARCH_X-0.40) and x+size.x*0.5<6.2,"arch inset no longer intersects the column face"): return
			elif size.is_equal_approx(chapter.SIDE_ARCH_GOLD):
				arch_gold+=1
				if not verify(is_equal_approx(x,chapter.SIDE_ARCH_X-0.49) and x+size.x*0.5<6.2,"gold strip lies in front of the column"): return
	if not verify(arch_blocks==40 and arch_insets==40 and arch_gold==22,"all four shattered gallery arches use the corrected mesh layers"): return
	var clearance: Array[AABB]=chapter.loose_clearance_bounds
	if not verify(clearance.size()>=50,"corridor loose prop envelopes computed before batching"): return
	for i in range(clearance.size()):
		var b:=clearance[i]
		var min_x:=minf(absf(b.position.x),absf(b.end.x))
		var max_x:=maxf(absf(b.position.x),absf(b.end.x))
		if not verify(min_x>=2.64 and max_x<=5.49,"fragment stays between walkway and wall throughout drift"): return
		for j in range(i):
			if b.intersects(clearance[j]):
				if not verify(false,"loose props have intersecting swept envelopes"): return
	print("PASS: all loose prop envelopes are separate")
	var art: Node3D=chapter.abyss_dressing
	var dust_count:=0
	var skyline_count:=0
	var vista: Node3D=art.get_node("AncientAbyssCity")
	if not verify(vista.vista_mat!=chapter.ruin_mat and "shadows_disabled" in vista.vista_mat.shader.code and "vec2 aa=footprint;" in vista.vista_mat.shader.code and "length(fwidth(p))" in vista.vista_mat.shader.code,"distant island masonry filters fine seams, cracks and moving shadows independently"): return
	for thickness in [1.2,2.1,2.3,2.8,3.3,5.0]:
		var h: Vector3=vista.slab_heights(6.5,thickness)
		if not verify(is_equal_approx(h.z-h.y,0.16) and is_equal_approx(h.z,maxf(6.5+thickness*0.5,6.5+thickness*0.43+0.16)) and h.y>h.x,"vista slab cap buries its foundation top without changing silhouette"): return
	var groups:=vista.get_children()
	for group in art.get_children():
		if group!=vista: groups.append(group)
	for group in groups:
		if not verify(group is MultiMeshInstance3D and group.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"decorative batch has no collision or shadows"): return
		if group.get_parent()==vista:
			skyline_count+=group.multimesh.instance_count
		else:
			dust_count+=group.multimesh.instance_count
	if not verify(art.get_parent()==chapter.lower and art.visible and dust_count==96 and skyline_count>500 and vista.sector==4 and vista.get_child_count()<=24,"Chapter I architecture reused in bounded batches"): return
	if not verify(chapter.cosmos_dome.visible and not chapter.chapter_clouds[0].visible and chapter.cosmos_mat.get_shader_parameter("daylight")==0.0,"dark world has a full star dome instead of daylight clouds"): return
	if not verify(chapter.cosmos_mat.get_shader_parameter("star_map").get_width()==3072 and chapter.cosmos_mat.get_shader_parameter("haze_map").get_width()==256,"higher resolution stars and baked flowing haze"): return
	if not verify(chapter.entrance_floaters.size()>=2,"entrance masonry uses floating pivots"): return
	var fragment: Node3D=chapter.entrance_floaters[0]
	var origin:=fragment.position
	chapter.advance(2.0)
	if not verify(fragment.position.distance_to(origin)>0.1,"entrance relief actually moves"): return
	if not verify(chapter.shared_rock.surface_get_array_len(0)==108,"chipped mesh uses 36 triangles"): return
	var first_lip: Vector3=chapter.to_global(Vector3(0,0.87,-8.0))
	if not verify(chapter.begin(first_lip),"first gap allows folding from its lip"): return
	chapter.advance(3.7)
	await process_frame
	if not verify(chapter.stage==1 and not chapter.block_colliders[0].disabled and chapter.gap_barriers[0].disabled,"first gap seats and enables its floor"): return
	chapter.advance(1.5)
	if not verify(chapter.charge_front< -10.0 and chapter.wake_serial>=1,"first crossing releases gold energy toward the rings"): return
	audio.update_gravity_ambience(0.1,chapter.night_amount,chapter.wake_serial,false)
	if not verify(audio.gravity_resonance.playing,"stone resonance accompanies the wake wave"): return
	var ring_control: Vector3=chapter.to_global(Vector3(0,0.87,-24.0))
	var expected_turns: Array[float]=[PI*0.5,-PI*0.5,PI]
	for i in range(3):
		var wheel: Node3D=chapter.puzzle_rings[i]
		var origin_angle:=wheel.rotation.z
		if not verify(chapter.begin(ring_control),"ring interaction available"): return
		chapter.advance(chapter.RING_TIME*0.5)
		var travel:=wheel.rotation.z-origin_angle
		if not verify(signf(travel)==signf(expected_turns[i]) and absf(travel)<absf(expected_turns[i]),"ring uses requested direction during animation"): return
		chapter.advance(chapter.RING_TIME*0.5+0.05)
		if not verify(is_equal_approx(wheel.rotation.z-origin_angle,expected_turns[i]) and chapter.puzzle_steps[i]==chapter.PUZZLE_TARGETS[i] and chapter.puzzle_index==i+1,"one action aligns ring with its original socket"): return
	if not verify(chapter.awakening(),"three solved rings trigger the awakening"): return
	chapter.advance(9.1)
	await process_frame
	if not verify(chapter.stage==2 and chapter.engine_awake and not chapter.block_colliders[1].disabled,"awakening unlocks second crossing"): return
	chapter.advance(3.0)
	if not verify(chapter.engine_halo.visible and chapter.engine_core_mat.get_shader_parameter("charge")>0.7 and chapter.charge_front<chapter.PLAZA_Z,"awakened heart radiates and whole route stays charged"): return
	var original_heart: Node3D=chapter.engine_root
	var seal: Vector3=chapter.to_global(Vector3(0,0.87,chapter.PLAZA_Z))
	if not verify(chapter.begin(seal),"sanctuary seal starts the flip"): return
	chapter.advance(4.0)
	if not verify(chapter.world_pivot.rotation.z>0.0 and chapter.world_pivot.rotation.z<PI,"worlds rotate in the existing cinematic"): return
	chapter.advance(4.1)
	await process_frame
	if not verify(chapter.flipped and not art.visible and not chapter.cosmos_dome.visible and chapter.chapter_clouds[0].visible and chapter.lower_colliders[0].disabled and not chapter.upper_colliders[0].disabled,"light world has no new decor and correct floor"): return
	game.gravity_step(0.0)
	audio.update_gravity_ambience(2.0,chapter.night_amount,chapter.wake_serial,chapter.engine_awake)
	if not verify(chapter.night_amount==0.0 and not audio.abyss_air.playing,"sunny world fades out the night atmosphere"): return
	if not verify(chapter.engine_root==original_heart and chapter.engine_halo.visible and chapter.engine_core_mat.get_shader_parameter("daylight")==1.0 and chapter.engine_core_mat.get_shader_parameter("charge")>=0.79,"same lit heart becomes the sun without fading or duplicating"): return
	if not verify(chapter.to_local(chapter.engine_root.global_position).distance_to(chapter.SOLAR_REST)<0.1 and chapter.engine_root.scale.x>1.4 and chapter.engine_core.scale.x>1.3,"sun rises above the inverted ruins and expands"): return
	var light_direction: Vector3=-chapter.sun.global_basis.z.normalized()
	var expected_direction: Vector3=(chapter.SOLAR_TARGET-chapter.SOLAR_REST).normalized()
	if not verify(chapter.sun.sky_mode==DirectionalLight3D.SKY_MODE_LIGHT_ONLY and light_direction.dot(expected_direction)>0.999,"old sky disc suppressed and daylight points from the heart"): return
	if not verify(is_equal_approx(audio.foot.volume_db,base_db),"sunny world restores normal footsteps"): return
	music._process(2.0)
	if not verify(music.dark_mix==0.0 and music.light_player.playing and music.volume_db<=-79.9,"light soundtrack preserved; chapter I stays silent"): return
	if not verify(chapter.begin(seal),"seal permits returning to dark world"): return
	chapter.advance(8.1)
	await process_frame
	if not verify(not chapter.flipped and art.visible and chapter.cosmos_dome.visible and not chapter.chapter_clouds[0].visible and not chapter.block_colliders[1].disabled and chapter.upper_colliders[0].disabled,"dark world returns with solved gaps preserved"): return
	if not verify(chapter.engine_root==original_heart and chapter.engine_halo.visible and chapter.engine_core_mat.get_shader_parameter("daylight")==0.0 and chapter.to_local(chapter.engine_root.global_position).distance_to(chapter.ENGINE_REST)<0.5 and is_equal_approx(chapter.engine_root.scale.x,1.0),"returning to darkness restores the original lit heart and size"): return
	# A cold launch has not played Chapter I at all. Returning to I must
	# nevertheless start its track, and re-entering II must cut it immediately.
	game.gravity_step(0.0)
	if not verify(is_equal_approx(audio.foot.volume_db,dark_db),"returning to night restores lower gain"): return
	game.leave_gravity_chapter()
	if not verify(not audio.abyss_air.playing and not audio.gravity_resonance.playing,"Chapter I is not affected by the new ambience"): return
	if not verify(is_equal_approx(audio.foot.volume_db,base_db),"Chapter I original gain restored"): return
	audio.update_steps(true,0.0)
	audio.update_steps(true,0.05)
	if not verify(audio.foot.stream==dark_sample and is_equal_approx(audio.foot.pitch_scale,dark_pitch),"both chapters use identical stone sample and pitch"): return
	music._process(2.0)
	if not verify(music.chapter_mix==0.0 and music.playing and not music.stream_paused,"return to Chapter I restores its soundtrack"): return
	await process_frame
	game.start_gravity_test()
	music._process(0.01)
	if not verify(music.chapter_mix==1.0 and music.volume_db<=-79.9 and (not music.playing or music.stream_paused),"entering Chapter II from Chapter I cuts the previous cue immediately"): return
	game.queue_free()
	await process_frame
	await process_frame
	# Explicit dev entry starts in the actual solved light world.
	var preview=load("res://scenes/bridge.tscn").instantiate()
	preview.start_in_gravity=true
	preview.start_in_light_preview=true
	root.add_child(preview)
	await physics_frame
	await physics_frame
	await process_frame
	preview.set_physics_process(false)
	var sunny=preview.gravity
	if not verify(is_instance_valid(sunny) and sunny.flipped and sunny.stage==3 and sunny.engine_awake and sunny.puzzle_index==3 and sunny.puzzle_steps==sunny.PUZZLE_TARGETS and not sunny.is_busy(),"direct launch solves the real Chapter II state"): return
	if not verify(sunny.can_act(preview.player.global_position) and sunny.upper_colliders[0].disabled==false and sunny.lower_colliders[0].disabled and sunny.block_colliders[0].disabled and sunny.block_colliders[1].disabled,"spawn stands on the functional daylight seal"): return
	var preview_music=preview.get_node("BackgroundMusic")
	preview_music._process(0.01)
	if not verify(preview_music.light_player.playing and not preview_music.dark_player.playing and not preview_music.playing and not preview.scene_audio.abyss_air.playing and is_equal_approx(preview.scene_audio.foot.volume_db,base_db),"direct daylight launch uses only the correct music and steps"): return
	# Inspect actual physics, not just visual geometry. Four entrances,
	# two terrace floors, clear approaches, protective edges and slope heights.
	if not verify(sunny.light_terraces.visible and not sunny.night_rail_caps.visible and sunny.terrace_colliders.size()>=20,"daylight exposes only the new walkable terraces"): return
	for mesh in sunny.light_terraces.get_children():
		if not verify(mesh.material_override==sunny.ascended_stone_mat,"all terrace batches use the new matte daylight stone"): return
	var arch_count:=0
	for detail in sunny.day_detail_roots:
		if detail.has_node("ContinuousEnamelAndGold"):
			arch_count+=1
			var strip: MeshInstance3D=detail.get_node("ContinuousEnamelAndGold")
			if not verify(detail.visible and strip.mesh.surface_get_array_len(0)==48*3*2*6 and strip.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"arch has continuous teal and gold bands on both sides, no extra shadows"): return
	if not verify(arch_count==2,"both promenade arches decorated"): return
	var space: PhysicsDirectSpaceState3D=preview.get_world_3d().direct_space_state
	if not verify(sunny.finale_root.visible and not sunny.finale_old_columns.visible and sunny.finale_colliders.size()>=9,"daylight opens the finale ascent and replaces the dangling end columns"): return
	for c in sunny.finale_colliders:
		if not verify(not (absf(absf(c.global_position.x)-6.8)<0.05 and absf(sunny.to_local(c.global_position).z-(sunny.FINALE_LANDING_Z-1.8))<0.05),"removed summit columns have no invisible collision"): return
		if not verify(not c.disabled and sunny.upper_colliders.has(c),"finale uses the existing light-world collision switching"): return
	for i in range(sunny.living_rings.size()):
		var pivot: Node3D=sunny.living_rings[i]
		var band: MeshInstance3D=pivot.get_child(0)
		if not verify(not pivot.visible and not sunny.SHOW_FREE_ORBITS,"thin decorative orbits are disabled for the FPS comparison"): return
		var r: float=band.mesh.outer_radius
		if not verify(band.mesh is TorusMesh and pivot.position.y-r>10.5,"entire rotating ring envelope is safely above the arch"): return
		for j in range(i):
			var other: Node3D=sunny.living_rings[j]
			var other_band: MeshInstance3D=other.get_child(0)
			if not verify(band.mesh.inner_radius-other_band.mesh.outer_radius>pivot.position.distance_to(other.position),"nested free orbits cannot intersect while rotating"): return
	for f: float in [0.02,0.15,0.35,0.55,0.75,0.95,0.99]:
		var z: float=lerpf(sunny.FINALE_START_Z,sunny.FINALE_LANDING_Z,f)
		var p:=Vector3(0,sunny.FINALE_HEIGHT*f,z)
		var ray:=PhysicsRayQueryParameters3D.create(sunny.to_global(p+Vector3.UP*2.0),sunny.to_global(p-Vector3.UP*2.0),1)
		var hit:=space.intersect_ray(ray)
		if not verify(not hit.is_empty() and absf(sunny.to_local(hit.position).y-p.y)<0.025 and hit.normal.y>0.95,"finale steps have a continuous traversable uphill collision surface"): return
	for z: float in [-85.95,-86.0,-100.4,-100.45,sunny.FINALE_CENTER_Z,-120.2]:
		var expected: float=clampf((sunny.FINALE_START_Z-z)/(sunny.FINALE_START_Z-sunny.FINALE_LANDING_Z),0.0,1.0)*sunny.FINALE_HEIGHT
		var ray:=PhysicsRayQueryParameters3D.create(sunny.to_global(Vector3(0,expected+1.0,z)),sunny.to_global(Vector3(0,expected-1.0,z)),1)
		var hit:=space.intersect_ray(ray)
		if not verify(not hit.is_empty() and absf(sunny.to_local(hit.position).y-expected)<0.04,"promenade, staircase and summit join without a floor gap"): return
	var entry:=PhysicsRayQueryParameters3D.create(sunny.to_global(Vector3(0,0.8,-85.5)),sunny.to_global(Vector3(0,0.8,-86.5)),2)
	if not verify(space.intersect_ray(entry).is_empty(),"the former promenade end barrier no longer blocks entry"): return
	for side: float in [-1.0,1.0]:
		for sample in [Vector3(0,2.85,-93.2),Vector3(0,sunny.FINALE_HEIGHT+0.8,sunny.FINALE_CENTER_Z)]:
			var edge: float=4.5 if sample.z>-100.4 else 11.0
			var ray:=PhysicsRayQueryParameters3D.create(sunny.to_global(sample),sunny.to_global(sample+Vector3(side*edge,0,0)),2)
			if not verify(not space.intersect_ray(ray).is_empty(),"side guards prevent falls from the grand stairs and stage"): return
	var last_edge:=PhysicsRayQueryParameters3D.create(sunny.to_global(Vector3(0,sunny.FINALE_HEIGHT+0.8,-119.5)),sunny.to_global(Vector3(0,sunny.FINALE_HEIGHT+0.8,-121.0)),2)
	if not verify(not space.intersect_ray(last_edge).is_empty(),"rear summit edge remains closed until the future portal"): return
	# Drive the actual player with normal touch movement over both joins.
	var original_position: Vector3=preview.player.global_position
	var original_yaw: float=preview.yaw
	var original_move: Vector2=preview.move_vector
	preview.player.global_position=sunny.to_global(Vector3(0,0.87,-85.4))
	preview.player.velocity=Vector3.ZERO
	preview.yaw=0.0
	preview.move_vector=Vector2(0,-1)
	for i in range(750):
		await physics_frame
		preview.gravity_step(1.0/60.0)
	var arrival: Vector3=sunny.to_local(preview.player.global_position)
	if not verify(arrival.z<sunny.FINALE_LANDING_Z-0.5 and absf(arrival.y-(sunny.FINALE_HEIGHT+0.87))<0.12 and preview.player.is_on_floor(),"actual hero walks from the promenade onto the summit without jumping"): return
	preview.move_vector=Vector2(0,1)
	for i in range(750):
		await physics_frame
		preview.gravity_step(1.0/60.0)
	var returned: Vector3=sunny.to_local(preview.player.global_position)
	if not verify(returned.z>sunny.FINALE_START_Z+0.1 and absf(returned.y-0.87)<0.12 and preview.player.is_on_floor(),"actual hero can safely return downhill to the promenade"): return
	preview.player.global_position=original_position
	preview.player.velocity=Vector3.ZERO
	preview.yaw=original_yaw
	preview.move_vector=original_move
	await physics_frame


	for side: float in [-1.0,1.0]:
		for i in range(sunny.TERRACE_OPENINGS.size()):
			var z: float=sunny.TERRACE_OPENINGS[i]
			var edge: float=4.0 if i==0 else 3.6
			var ray:=PhysicsRayQueryParameters3D.create(sunny.to_global(Vector3(side*(edge-0.8),0.7,z)),sunny.to_global(Vector3(side*10.0,0.7,z)),2)
			if not verify(space.intersect_ray(ray).is_empty(),"side entrance is free of safety barriers"): return
			for fraction: float in [0.10,0.35,0.65,0.90]:
				var x: float=side*lerpf(edge,sunny.TERRACE_INNER,fraction)
				var floor_ray:=PhysicsRayQueryParameters3D.create(sunny.to_global(Vector3(x,2.0,z)),sunny.to_global(Vector3(x,-3.0,z)),1)
				var hit:=space.intersect_ray(floor_ray)
				if not verify(not hit.is_empty() and absf(sunny.to_local(hit.position).y-sunny.TERRACE_Y*fraction)<0.065 and hit.normal.y>0.92,"stairs have a continuous gentle walkable slope"): return
		var at:=Vector3(side*12.0,2.0,-60.0)
		var floor_ray:=PhysicsRayQueryParameters3D.create(sunny.to_global(at),sunny.to_global(at-Vector3.UP*5.0),1)
		var hit:=space.intersect_ray(floor_ray)
		if not verify(not hit.is_empty() and absf(sunny.to_local(hit.position).y-sunny.TERRACE_Y)<0.025,"terrace has a solid level floor"): return
		var rail:=PhysicsRayQueryParameters3D.create(sunny.to_global(Vector3(side*16.0,0.1,-60.0)),sunny.to_global(Vector3(side*19.0,0.1,-60.0)),2)
		if not verify(not space.intersect_ray(rail).is_empty(),"outer terrace guard prevents a fall"): return
		var inner_rail:=PhysicsRayQueryParameters3D.create(sunny.to_global(Vector3(side*9.0,0.1,-60.0)),sunny.to_global(Vector3(side*7.0,0.1,-60.0)),2)
		if not verify(not space.intersect_ray(inner_rail).is_empty(),"inner terrace edge is safe away from stairs"): return
	# The garden is in the actual gravity world, not a detached screen.
	if not verify(sunny.sky_garden.visible and sunny.cloud_sea.visible and sunny.distant_day_city.visible,"sunlit garden and distant cloud city are active"): return
	if not verify(sunny.sky_garden.water_audio.playing and sunny.sky_garden.bird_audio.playing and sunny.sky_garden.water_audio.max_distance<12.0,"garden ambience plays only locally"): return
	if not verify(sunny.sky_garden.get_node("Water").mesh!=null and sunny.sky_garden.get_node("FlowingJets").mesh!=null,"fountain has water and ten modeled jets"): return
	# Actual finale spell uses the existing character casting animation and
	# does not flip gravity or disturb the original puzzle/bridge state.
	var hourglass=sunny.hourglass
	var tread: float=(sunny.FINALE_START_Z-sunny.FINALE_LANDING_Z)/float(sunny.FINALE_STAIRS)
	var last_step_y: float=sunny.FINALE_HEIGHT-sunny.FINALE_HEIGHT/float(sunny.FINALE_STAIRS)*0.5
	var ritual_pos: Vector3=sunny.to_global(Vector3(0,last_step_y+0.87,sunny.FINALE_LANDING_Z+tread*0.5))
	var previous_step: Vector3=sunny.to_global(Vector3(0,last_step_y+0.87-sunny.FINALE_HEIGHT/float(sunny.FINALE_STAIRS),sunny.FINALE_LANDING_Z+tread*1.5))
	if not verify(sunny.can_act(ritual_pos) and not sunny.can_act(previous_step),"hourglass action appears on the last stair, not the preceding stair"): return
	for z: float in [sunny.FINALE_LANDING_Z,-102.0,-104.0,sunny.FINALE_CENTER_Z+4.1]:
		for x: float in [-2.9,0.0,2.9]:
			if not verify(sunny.can_act(sunny.to_global(Vector3(x,sunny.FINALE_HEIGHT+0.87,z))),"hourglass button remains available across the central approach"): return
	if not verify(hourglass.halves.size()==2 and hourglass.grains.size()==2 and hourglass.halves[0].position.distance_to(hourglass.halves[1].position)>4.5 and not hourglass.connector.visible,"two sculpted crystal vessels float separately with moving golden grains"): return
	var idle_position: Vector3=hourglass.halves[0].position
	sunny.advance(0.5)
	if not verify(hourglass.halves[0].position.distance_to(idle_position)>0.01,"unassembled hourglass halves gently levitate"): return
	if not verify(not sunny.can_awaken_time(sunny.to_global(Vector3(0,sunny.FINALE_HEIGHT+0.87,sunny.FINALE_CENTER_Z))) and not sunny.can_awaken_time(preview.player.global_position),"ritual cannot be triggered underneath the mechanism or from another terrace"): return
	preview.player.global_position=ritual_pos
	preview.player.velocity=Vector3.ZERO
	preview.update_fold_seal(sunny.can_act(ritual_pos))
	if not verify(preview.fold_label.available and not preview.fold_label.gravity_mode,"normal magic button appears on the last stair"): return
	preview.request_action()
	if not verify(sunny.active==5 and sunny.is_busy() and hourglass.running and preview.hero_state==preview.CAST_CLIP and preview.fold_magic.active and sunny.flipped,"actual magic action starts hourglass ritual without a gravity flip"): return
	preview.fold_label.reveal=1.0
	preview.update_fold_seal(false)
	if not verify(not preview.fold_label.available and not preview.fold_label.gravity_mode,"casting retains the normal magic glyph throughout its fade"): return
	var locked_yaw: float=preview.yaw
	var locked_pitch: float=preview.pitch
	preview.look(Vector2(200,100),0.02)
	if not verify(preview.yaw==locked_yaw and preview.pitch==locked_pitch,"ritual rejects camera drag input"): return
	sunny.advance(2.4)
	preview.update_gravity_camera(0.016)
	if not verify(preview.chronos_camera.current and not preview.camera.current,"cinematic camera takes over during vessel assembly"): return
	for ring_root in sunny.living_rings:
		var band: MeshInstance3D=ring_root.get_child(0)
		if not verify((band.layers & preview.chronos_camera.cull_mask)==0 and (band.layers & preview.camera.cull_mask)!=0,"orbit bands excluded only from cinematic camera"): return
	for half in hourglass.halves:
		if not verify(not preview.chronos_camera.is_position_behind(half.global_position) and root.get_visible_rect().has_point(preview.chronos_camera.unproject_position(half.global_position)),"both vessels are on screen during assembly"): return
	if not verify(hourglass.halves[0].position.distance_to(hourglass.halves[1].position)<4.5 and not hourglass.joined and hourglass.corona.visible_instance_count==64,"vessels approach with a bounded gold particle orbit"): return
	sunny.advance(2.4)
	if not verify(hourglass.joined and hourglass.connector.visible and hourglass.halves[0].position.is_equal_approx(Vector3.ZERO) and hourglass.halves[1].position.is_equal_approx(Vector3.ZERO),"both necks meet exactly before rapid rotation"): return
	sunny.advance(2.0)
	if not verify(absf(hourglass.rotor.rotation.z)>1.0 and sunny.is_busy() and sunny.flipped,"assembled clock rotates while the hero remains safely on the light platform"): return
	sunny.advance(6.0)
	if not verify(hourglass.finished and sunny.is_busy() and hourglass.rotor.position.y>=hourglass.REST_HEIGHT-0.01 and hourglass.corona.visible_instance_count==0,"clock parks above the ritual circle before guardian arrival"): return
	# Reduced distant lighting is reversible and never affects the source meshes.
	if not verify(sunny.lower_skyline_mode and sunny.lower_skyline_batches.size()>10,"inactive overhead city uses the light skyline budget"): return
	for record in sunny.lower_skyline_batches:
		if not verify(record[0].material_override==sunny.lower_skyline_mat and record[0].cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"distant masonry preserves its mesh but skips shadow rendering"): return
	sunny.update_light_seal(sunny.to_global(Vector3(0,sunny.FINALE_HEIGHT+0.87,sunny.FINALE_CENTER_Z)),0.0)
	if not verify(sunny.summit_budget and sunny.sun.directional_shadow_max_distance==55.0 and not sunny.summit_distant_batches.is_empty(),"summit reduces distant shadow and shader cost"): return
	sunny.update_light_seal(sunny.to_global(Vector3(0,0.87,-65)),0.0)
	if not verify(not sunny.summit_budget and sunny.sun.directional_shadow_max_distance==85.0 and sunny.summit_distant_batches.is_empty(),"leaving summit restores full daylight detail"): return
	var guardians: Array=sunny.chronos_guardians
	var ritual=sunny.chronos_finale
	if not verify(guardians.size()==2 and not ritual.book.visible and not ritual.portal_ready,"two guardians and a hidden book wait for the assembled clock"): return
	if not verify(sunny.GUARDIAN_LEFT.x==-sunny.GUARDIAN_RIGHT.x and sunny.GUARDIAN_LEFT.z==sunny.GUARDIAN_RIGHT.z and sunny.BOOK_LANDING.x==0.0 and sunny.BOOK_LANDING.z<sunny.GUARDIAN_LEFT.z,"two marked side sites leave an unobstructed center aisle to the book"): return
	for guardian in guardians:
		if not verify(not guardian.model.visible and not guardian.landed and not guardian.sculpture_key.visible and not guardian.sculpture_key.shadow_enabled,"each guardian begins hidden with isolated lighting"): return
		if not verify((guardian.model.basis.z.normalized()).is_equal_approx(Vector3.RIGHT if guardian.target.x<0.0 else Vector3.LEFT),"guardian faces directly into the center aisle"): return
		var meshes: Array[Node]=guardian.model.find_children("*","MeshInstance3D",true,false)
		if guardian.model is MeshInstance3D: meshes.push_front(guardian.model)
		if not verify(not meshes.is_empty(),"new oracle imported original geometry"): return
		for part in meshes:
			var mesh:=part as MeshInstance3D
			for surface in range(mesh.mesh.get_surface_count()):
				var mat:=mesh.get_active_material(surface) as BaseMaterial3D
				if not verify(mat!=null and mat.albedo_texture!=null and mat.normal_texture!=null and mat.roughness_texture!=null and mat.emission_texture==guardian.SIGIL_MASK and mat.emission_energy_multiplier==0.0,"source PBR maps are unchanged and only the original sigil can emit"): return
				for tex: Texture2D in [mat.albedo_texture,mat.normal_texture,mat.roughness_texture]:
					if not verify(tex.get_width()==2048 and tex.get_height()==2048,"full original 2048 textures"): return
	if not verify(guardians[0].sigil_materials[0]!=guardians[1].sigil_materials[0] and guardians[0].sigil_materials[0].albedo_texture==guardians[1].sigil_materials[0].albedo_texture,"separate charge state shares source textures"): return
	sunny.advance(3.0)
	preview.update_gravity_camera(0.016)
	for guardian in guardians:
		if not verify(guardian.model.visible and not guardian.landed and is_equal_approx(guardian.model.position.z,guardian.target.z) and absf(guardian.model.position.x)>sunny.FINALE_WIDTH*0.5+2.5,"each guardian rises outside the lateral rail"): return
		for i in range(101):
			var foot: Vector3=guardian.foot_at(guardian.IMPACT_AT*float(i)/100.0)
			if not verify(absf(foot.x)>sunny.FINALE_WIDTH*0.5+2.4 or foot.y>=sunny.FINALE_HEIGHT-0.001,"statue never enters platform from beneath"): return
			if absf(absf(foot.x)-sunny.FINALE_WIDTH*0.5)<2.5:
				if not verify(foot.y>=sunny.FINALE_HEIGHT+1.0,"statue base clears lateral railing"): return
		# Camera bounds use the true two-guardian wide shot in portrait.
		preview.update_chronos_camera(0.46)
		var local: Vector3=preview.chronos_camera.global_transform.affine_inverse()*guardian.model.global_position
		var ht:=tan(deg_to_rad(preview.chronos_camera.fov*0.5))
		if not verify(local.z<0 and absf(local.x)<-local.z*ht*0.46,"portrait shot contains both guardian centers"): return
	sunny.advance(4.2)
	sunny.advance(1.25)
	for guardian in guardians:
		if not verify(guardian.landed and guardian.model.position.is_equal_approx(guardian.target+Vector3.UP*guardian.HEIGHT*0.5) and guardian.sound.playing,"both statues land at their marked points with dust and sound"): return
	await physics_frame
	if not verify(sunny.guardian_colliders.size()==2 and not sunny.guardian_colliders[0].disabled and not sunny.guardian_colliders[1].disabled,"both statues have safe collisions"): return
	sunny.advance(3.9)
	if not verify(ritual.beams[0].visible and ritual.beams[1].visible and not ritual.beams[2].visible and not ritual.book.visible,"real sun fires the first two beams before the book or clock rays"): return
	sunny.advance(2.0)
	if not verify(ritual.beams[2].visible and ritual.beams[3].visible and guardians[0].sigil_charge>0.95 and guardians[1].sigil_charge>0.95 and hourglass.glow.emission_energy_multiplier>1.35,"both signs illuminate and transmit energy to the clock simultaneously"): return
	# The ends are the actual transformed forehead positions, not arbitrary
	# scene coordinates. Fully extended beams end at their target.
	for i in range(2):
		var ray: Node3D=ritual.beams[i]
		var beam_end: Vector3=ray.global_position+ray.global_basis.y*ritual.beam_cores[i].scale.y*0.5
		if not verify(beam_end.distance_to(guardians[i].forehead_world())<0.04,"sun ray terminates exactly on the modeled forehead sign"): return
	sunny.advance(2.7)
	if not verify(ritual.book.visible and not ritual.portal.visible and ritual.closed_pages.visible and is_equal_approx(ritual.book.rotation.y,PI*0.5) and is_equal_approx(ritual.covers[0].rotation.y,PI*0.5) and is_equal_approx(ritual.covers[1].rotation.y,-PI*0.5),"book arrives completely closed"): return
	for i in range(101):
		var foot: Vector3=ritual.book_foot_at(lerpf(ritual.BOOK_RISE,ritual.BOOK_SEAT,float(i)/100.0))
		if not verify(foot.z<sunny.FINALE_BACK_Z-0.6 or foot.y>=sunny.FINALE_HEIGHT-0.001,"closed book never passes through platform"): return
		if absf(foot.z-sunny.FINALE_BACK_Z)<0.6:
			if not verify(foot.y>=sunny.FINALE_HEIGHT+1.0,"closed book clears rear railing"): return
	sunny.advance(4.0)
	if not verify(ritual.portal.visible and not ritual.portal_ready,"book covers unfold into the luminous portal"): return
	sunny.advance(3.0)
	preview.update_gravity_camera(0.016)
	if not verify(ritual.portal_ready and ritual.book.position.is_equal_approx(sunny.BOOK_LANDING) and not sunny.is_busy() and preview.camera.current and not preview.chronos_camera.current,"portal opens on the marked centerline and movement returns"): return
	var gold_before: float=guardians[0].sigil_materials[0].emission_energy_multiplier
	sunny.advance(0.8)
	var gold_after: float=guardians[0].sigil_materials[0].emission_energy_multiplier
	if not verify(gold_after>=0.16 and gold_after<=0.56 and not is_equal_approx(gold_before,gold_after) and guardians[0].sigil_materials[0].emission.b<0.2,"after ritual, original forehead sigil remains warm gold and pulses"): return
	if not verify(not sunny.can_awaken_time(ritual_pos) and not sunny.begin(ritual_pos),"completed ritual cannot restart accidentally"): return
	preview.player.global_position=original_position
	preview.player.velocity=Vector3.ZERO
	preview.fold_magic.reset_spell()
	var library=sunny.consciousness_sanctuary
	if not verify(is_instance_valid(library) and library.is_visible_in_tree() and library.arch_count==4 and library.shelf_count==2 and library.shelf_book_count>40 and library.shelf_book_count<66,"right terrace keeps only two open-backed end bookcases"): return
	if not verify(library.page_roots.size()==2 and library.has_node("StoneChronicle/ChapterOneRelief") and library.has_node("StoneChronicle/ChapterTwoRelief"),"stone chronicle visibly represents both chapters on separate pages"): return
	if not verify(library.floating_books.size()==4 and library.mechanisms.size()==2 and library.folding_frames.size()==3,"sanctuary has four floating folios, a gyroscope and a three-frame fold engine"): return
	if not verify(library.monument_count==2 and library.folio_wings.size()==4 and not library.rounded_spines.is_empty(),"two central monuments and rounded inset shelf spines keep the panorama open"): return
	if not verify(library.turning_leaves.size()==4 and library.halo_nodes.size()==2 and library.chronicle_art.size()==2 and library.rune_materials.size()==7,"archive has separate turning manuscript leaves, two levitation seals and two illustrated Chronicle plates"): return
	if not verify(library.glyph_motes.multimesh.instance_count==18,"archive levitation particles use one shared multimesh"): return
	if not verify(library.chronicle_art[0].material_override.albedo_texture!=null and library.chronicle_art[1].material_override.albedo_texture!=null,"both illustrated world textures load"): return
	if not verify(not library.has_node("LivingShelfVolume0") and not library.has_node("LivingShelfVolume3"),"no protruding floating shelf volumes"): return
	if not verify(library.engraving_bands.size()==2 and library.chronicle_frames.size()==2 and library.machinery_audio.size()==2 and library.page_audio.size()==4,"archive has engraved pedestals, two responsive Chronicle frames and local sound emitters"): return
	for a in library.machinery_audio:
		if not verify(a.stream!=null and a.stream.loop and a.max_distance==6.0,"relief mechanism hum is looped and spatially limited"): return
	for a in library.page_audio:
		if not verify(a.stream!=null and not a.stream.loop and a.max_distance==5.0,"page turning has a spatial single-shot sound"): return
	sunny.update_light_seal(library.to_global(library.CENTER+Vector3(-1.7,0.9,0)),1.0)
	if not verify(library.chronicle_presence>0.95 and float(library.chronicle_frames[0].get_shader_parameter("presence"))>0.95,"approaching Chronicle activates its perimeter light"): return
	sunny.update_light_seal(library.to_global(library.mechanisms[0].position),1.0)
	if not verify(library.machinery_audio[0].playing and not library.machinery_audio[1].playing,"only a nearby mechanism emits the local resonance"): return
	sunny.update_light_seal(library.to_global(Vector3(0,0,-60)),1.0)
	if not verify(library.chronicle_presence<0.01 and not library.machinery_audio[0].playing,"departing archive fades Chronicle and stops distant audio"): return
	# Read the actual ink in row-major order without altering the original
	# 4.1667-second cycle or the last 28 percent reserved for the turn.
	if not verify(library.reading_materials.size()==8 and library.FOLIO_TURN_RATE==0.24 and library.FOLIO_TURN_START==0.72 and library.FOLIO_PHASE_OFFSET==0.31,"all four books have two independently timed pages and unchanged turn timing"): return
	var saved_clock: float=library.clock
	for i in range(4):
		var left: ShaderMaterial=library.reading_materials[i*2]
		var right: ShaderMaterial=library.reading_materials[i*2+1]
		if not verify(left!=right and left.shader==right.shader and float(left.get_shader_parameter("reading_page_offset"))==0.0 and float(right.get_shader_parameter("reading_page_offset"))==119.0,"left page reads first, then right, sharing a single ink shader"): return
		if not verify("cell.y*17.0+cell.x" in left.shader.code and "script*sweep" in left.shader.code,"gold emission follows individual visible glyphs in row order"): return
		for phase: float in [0.18,0.50,0.719,0.85]:
			library.clock=(phase+2.0-float(i)*0.31)/0.24
			library.advance(0.0)
			var cursor: float=left.get_shader_parameter("reading_cursor")
			if not verify(absf(cursor-float(right.get_shader_parameter("reading_cursor")))<0.001 and absf(cursor-library.reading_cursor_for_phase(phase))<0.001,"both physical pages track their own book reading clock"): return
			if not verify(library.turning_leaves[i].visible==(phase>0.72) and absf(library.turning_leaves[i].rotation.z-lerpf(0.25,PI-0.25,smoothstep(0.72,1.0,phase)))<0.001,"reading preserves original leaf visibility and rotation timing"): return
			if phase==0.18:
				if not verify(cursor>0.0 and cursor<119.0,"reading sweep starts on the left page"): return
			elif phase==0.50:
				if not verify(cursor>119.0 and cursor<238.0,"reading sweep proceeds onto the right page"): return
			elif phase==0.719:
				if not verify(cursor>244.5,"last glyph fades just before page turn"): return
			else:
				if not verify(cursor==-10.0,"ink glow is off during page turn"): return
	library.clock=saved_clock
	library.advance(0.0)
	var before_breath: float=library.folio_gold.emission_energy_multiplier
	library.advance(0.016)
	if not verify(absf(library.folio_gold.emission_energy_multiplier-before_breath)<0.04,"folio gilding fades smoothly frame to frame without flashing"): return
	var old_phase: float=library.rune_materials[0].get_shader_parameter("time_phase")
	if not verify(library.vault_bands.size()==16 and library.energy_cores.size()==2 and library.orbital_gimbals.size()==3,"all four arches and both upgraded relic mechanisms are present"): return
	for band in library.vault_bands:
		var bounds: AABB=band.mesh.get_aabb()
		if not verify(bounds.position.z>=-2.450 and bounds.end.z<=2.450,"arch stone and ornament stop short of the neighbouring arch plane"): return
	var old_gimbal: Vector3=library.orbital_gimbals[1].rotation
	var old_core_age: float=library.energy_materials[0].get_shader_parameter("age")
	var old_wing: float=library.folio_wings[1][0].rotation.z
	var old_book_pos: Vector3=library.floating_books[0].position
	var old_engine: Vector3=library.mechanisms[1].rotation
	library.advance(1.0)
	if not verify(old_gimbal.distance_to(library.orbital_gimbals[1].rotation)>0.03 and absf(float(library.energy_materials[0].get_shader_parameter("age"))-old_core_age)>0.9,"independent gimbals and core surface energy are animated"): return
	if not verify(absf(float(library.rune_materials[0].get_shader_parameter("time_phase"))-old_phase)>1.0,"archive golden currents animate independently of camera"): return
	if not verify(old_book_pos.distance_to(library.floating_books[0].position)>0.005 and old_engine.distance_to(library.mechanisms[1].rotation)>0.1,"folios levitate and mechanisms rotate on the shared clock"): return
	if not verify(absf(library.folio_wings[1][0].rotation.z-old_wing)>0.01,"levitating folio pages gently flutter on their own hinges"): return
	for monument in library.monument_positions:
		var sight:=PhysicsRayQueryParameters3D.create(sunny.to_global(monument+Vector3(-1.4,1.38,0)),sunny.to_global(monument+Vector3(0.95,1.38,0)),2)
		if not verify(space.intersect_ray(sight).is_empty(),"central alcove is physically open above the low monument"): return
	var right_aisle:=PhysicsRayQueryParameters3D.create(sunny.to_global(Vector3(9.55,-0.10,-51.0)),sunny.to_global(Vector3(9.55,-0.10,-72.0)),2)
	if not verify(space.intersect_ray(right_aisle).is_empty(),"right library retains an uninterrupted promenade between stair entrances"): return
	var exhibit_ray:=PhysicsRayQueryParameters3D.create(sunny.to_global(Vector3(10.0,-0.10,-60.0)),sunny.to_global(Vector3(14.4,-0.10,-60.0)),2)
	if not verify(not space.intersect_ray(exhibit_ray).is_empty(),"stone chronicle pedestal has a physical barrier"): return
	# Every tread has a single top surface. No former cap instances are
	# allowed at the identical height; the collision slopes remain intact.
	var tread_count:=0
	var cap_count:=0
	# Headless RenderingServer does not reliably read back GPU MultiMesh
	# data. Inspect the same actual records consumed by flush_batches.
	for item in sunny.terrace_visual_records:
		var transform: Transform3D=item[0]
		var finish: float=item[2]
		if absf(finish-0.68)<0.005:
			tread_count+=1
			if not verify(absf(transform.basis.y.length()-0.62)<0.005,"each stair tread is a single solid stone block"): return
		if absf(transform.origin.x)>4.0 and absf(transform.origin.x)<8.0 and absf(transform.basis.y.length()-0.06)<0.005:
			cap_count+=1
	if not verify(tread_count==24 and cap_count==0,"all four staircases have six treads with no coplanar overlay caps"): return
	var garden=sunny.sky_garden
	var orb: Node3D=garden.solar_orb
	var pool: MeshInstance3D=garden.get_node("Water")
	var upper_water: MeshInstance3D=garden.get_node("WaterSource")
	if not verify(pool.material_override.get_shader_parameter("jet_impacts") and not upper_water.material_override.get_shader_parameter("jet_impacts"),"basin has localized ten-jet ripples while upper cup has independent ripples"): return
	if not verify("caustics" in pool.material_override.shader.code and "NORMAL_MAP" in pool.material_override.shader.code,"water has animated caustics and wave normals without a screen capture"): return
	var lip: MeshInstance3D=garden.get_node("CarvedBasinLip")
	if not verify(lip.material_override==garden.get_node("BronzeInlay").material_override and "TIME" in lip.material_override.shader.code and "EMISSION" in lip.material_override.shader.code,"existing golden lip carries moving emissive highlights"): return
	var floor_light: MeshInstance3D=garden.get_node("FountainGroundLight")
	if not verify(floor_light.mesh is TorusMesh and floor_light.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and is_equal_approx(floor_light.position.y,garden.FLOOR+0.024),"floor ring is a non-colliding gold inlay close to the original height"): return
	if not verify(is_equal_approx(pool.material_override.get_shader_parameter("pattern_strength"),0.80) and is_equal_approx(upper_water.material_override.get_shader_parameter("pattern_strength"),0.80),"both pools keep their water pattern at 80 percent intensity"): return
	var inner_light: MeshInstance3D=garden.get_node("FountainInnerLight")
	if not verify(inner_light.mesh is TorusMesh and is_equal_approx((inner_light.mesh.inner_radius+inner_light.mesh.outer_radius)*0.5,2.42) and is_equal_approx((floor_light.mesh.inner_radius+floor_light.mesh.outer_radius)*0.5,2.70),"animated strips follow the two existing gold rings"): return
	if not verify(floor_light.material_override.get_shader_parameter("flow_direction")==1.0 and inner_light.material_override.get_shader_parameter("flow_direction")==-1.0,"ring light streams circulate in opposite directions"): return
	if not verify(floor_light.mesh.outer_radius-floor_light.mesh.inner_radius>=0.10 and inner_light.mesh.outer_radius-inner_light.mesh.inner_radius>=0.075,"both lower circles have wider full-band light surfaces"): return
	if not verify(floor_light.material_override.get_shader_parameter("pulse_energy")>=3.0 and inner_light.material_override.get_shader_parameter("pulse_energy")>=3.0 and "EMISSION" in floor_light.material_override.shader.code,"ring pulses use high emissive energy like the chapter I runes"): return
	for label in ["FountainOuterRuneHalo","FountainInnerRuneHalo"]:
		var rune_halo: MeshInstance3D=garden.get_node(label)
		if not verify(rune_halo.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and "blend_add" in rune_halo.material_override.shader.code,"each travelling pulse has a local soft halo with no shadow cost"): return
	var motes: MeshInstance3D=garden.get_node("FountainSolarMotes")
	if not verify(motes.mesh.surface_get_array_len(0)==18*6 and motes.extra_cull_margin>=3.0 and motes.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"18 gentle rising sparks share one billboard mesh with safe animated bounds"): return
	var splashes: MeshInstance3D=garden.get_node("FountainSplashDroplets")
	if not verify(splashes.mesh.surface_get_array_len(0)==60*24 and "TIME" in splashes.material_override.shader.code and splashes.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"60 ballistic droplets use a single batched mesh with no shadows"): return
	var cup: Node3D=garden.get_node("WaterSource")
	if not verify(is_instance_valid(orb) and absf(orb.position.y-cup.position.y-1.03)<0.07,"solar heart levitates about one meter above the upper bowl"): return
	var prev_angle: Vector3=garden.solar_outer.rotation
	garden.advance(1.0)
	if not verify(garden.solar_outer.rotation.distance_to(prev_angle)>0.25 and garden.solar_inner.rotation.length()>0.5 and garden.solar_cross.rotation.length()>0.5,"solar heart rings rotate independently"): return
	if not verify(garden.solar_outer.get_node("OrbitSegments").multimesh.instance_count==12,"solar ornament is batched for mobile rendering"): return
	if not verify(garden.tree_rotors.size()==4 and garden.tree_auras.size()==4,"all four garden trees have floating crowns and visible life links"): return
	var initial_rotations: Array[float]=[]
	var initial_roots: Array[Vector3]=[]
	for i in range(4):
		var rotor: Node3D=garden.tree_rotors[i]
		var lower_trunk: MeshInstance3D=garden.tree_lower_trunks[i]
		var upper_trunk: MeshInstance3D=garden.tree_upper_trunks[i]
		var aura: MeshInstance3D=garden.tree_auras[i]
		var lower_top:=lower_trunk.position.y+lower_trunk.mesh.get_aabb().end.y
		var upper_bottom:=rotor.position.y+upper_trunk.position.y+upper_trunk.mesh.get_aabb().position.y
		if not verify(absf(upper_bottom-lower_top-0.20)<0.004,"actual wood meshes have a 20 cm vertical separation"): return
		if not verify(absf(aura.position.y-(lower_top+0.10))<0.004 and aura.mesh is ArrayMesh and absf(aura.mesh.get_aabb().size.y-0.20)<0.004,"open energy filaments span the actual trunk gap without a cylindrical shell"): return
		if not verify(upper_trunk.get_parent()==rotor and rotor.has_node("LivingCrown") and rotor.has_node("CrownShadow"),"branches, leaves and their shadow share one rotor"): return
		initial_rotations.append(rotor.rotation.y)
		initial_roots.append(lower_trunk.position)
	garden.advance(1.0)
	for i in range(4):
		if not verify(absf(wrapf(garden.tree_rotors[i].rotation.y-initial_rotations[i],-PI,PI)+TAU/60.0)<0.001 and garden.tree_lower_trunks[i].position==initial_roots[i],"crown turns clockwise at one revolution per minute while its rooted trunk stays still"): return
	var garden_ray:=PhysicsRayQueryParameters3D.create(sunny.to_global(Vector3(-10.0,-0.34,-60.0)),sunny.to_global(Vector3(-15.0,-0.34,-60.0)),2)
	if not verify(not space.intersect_ray(garden_ray).is_empty(),"fountain blocks movement through the basin"): return
	for x: float in [-9.8,-15.9]:
		var bypass:=PhysicsRayQueryParameters3D.create(sunny.to_global(Vector3(x,-0.35,-58.5)),sunny.to_global(Vector3(x,-0.35,-62.0)),2)
		if not verify(space.intersect_ray(bypass).is_empty(),"two walkable passages bypass the fountain"): return
	var preview_seal: Vector3=sunny.to_global(Vector3(0,0.87,sunny.PLAZA_Z))
	if not verify(sunny.light_seal.visible and not sunny.night_seal.visible and sunny.light_seal.has_node("SolarMosaic"),"daylight has its own decorated solar portal"): return
	var cascade_roots: Array=sunny.day_detail_roots.filter(func(detail): return detail.has_node("EdgeCascade"))
	if not verify(cascade_roots.size()==20,"all sixteen temples and both terrace sides have daylight-only cascades"): return
	for detail in cascade_roots:
		var cascade: MeshInstance3D=detail.get_node("EdgeCascade")
		if not verify(detail.visible and cascade.mesh is ArrayMesh and cascade.material_override==sunny.cascade_material and cascade.mesh.get_aabb().size.y>=6.3-0.01,"each lower edge has a shared animated water curtain"): return
	if not verify(sunny.temple_crystals.size()==16,"all sixteen nearby temple crowns have floating sun crystals"): return
	for crystal in sunny.temple_crystals:
		if not verify(crystal.is_visible_in_tree() and crystal.mesh==sunny.temple_crystal_mesh and crystal.material_override==sunny.temple_crystal_material and crystal.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"each sun crystal shares the animated mesh and remains day-only"): return
	var lanterns: MultiMeshInstance3D=garden.get_node("GardenLanternOrbs")
	if not verify(sunny.garden_lantern_sites.size()>=6 and sunny.garden_lantern_sites.size()<=15 and lanterns.multimesh.instance_count==sunny.garden_lantern_sites.size(),"lanterns occupy sparse existing cap positions on the left terrace"): return
	for site in sunny.garden_lantern_sites:
		if not verify(site.x<0 and is_equal_approx(site.y,sunny.TERRACE_Y+0.8175),"lamp is anchored precisely atop left balustrade rather than a walking lane"): return
	if not verify(garden.butterflies.multimesh.instance_count==4 and garden.butterflies.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"four butterflies use a single animated batch without shadows"): return
	for i in range(4):
		var a: Vector3=garden.butterfly_position(i,0.0)
		var b: Vector3=garden.butterfly_position(i,1.0)
		if not verify(a.distance_to(b)>0.10 and absf(a.x+15.55)<1.0 and absf(b.x+15.55)<1.0,"butterflies fly around their flower beds"): return
	var groves=sunny.island_groves
	if not verify(groves.tree_count==32 and groves.groups.size()==16,"32 old island trees are replaced by shared living trees across 16 temples"): return
	for group in groves.groups:
		if not verify(group.root.visible and group.branches.multimesh.instance_count==2 and group.crowns.multimesh.instance_count==2 and group.root.get_child_count()==5,"each island uses only five batched shared tree surfaces"): return
	for legacy in sunny.legacy_island_trees:
		if not verify(not legacy.visible,"old decorative island trees are hidden in daylight"): return
	if not verify(absf(groves.pivot_offset.y+groves.branch_offset.y-0.20)<0.004,"island tree uses the same 20 cm split"): return
	var grove_time: float=groves.clock
	groves.advance(1.0)
	if not verify(is_equal_approx(groves.clock-grove_time,1.0),"surrounding tree crowns use the shared animation clock"): return
	if not verify("solar" in garden.get_node("BenchSeat").material_override.shader.code,"bench seat contains the engraved solar emblem"): return
	sunny.update_light_seal(preview_seal,1.0)
	if not verify(sunny.light_seal.charge==1.0 and sunny.light_seal.rotor.visible and sunny.can_act(preview_seal) and sunny.flipped,"standing on the portal awakens it without teleporting"): return
	sunny.update_light_seal(preview_seal+Vector3(0,0,-5.0),2.0)
	if not verify(sunny.light_seal.charge==0.0 and not sunny.light_seal.rotor.visible,"portal settles after the player leaves"): return
	if not verify(sunny.begin(preview_seal),"preview seal teleports to the dark world"): return
	sunny.advance(sunny.FLIP_TIME+0.05)
	await process_frame
	if not verify(not sunny.light_terraces.visible and sunny.night_rail_caps.visible and sunny.terrace_colliders[0].disabled,"night restores the original overhead skyline and disables terrace collisions"): return
	if not verify(not library.is_visible_in_tree(),"the entire consciousness sanctuary hides in the dark world"): return
	if not verify(not hourglass.is_visible_in_tree() and hourglass.finished,"completed clock stays hidden and retains its state in the dark world"): return
	if not verify(not sunny.finale_root.visible and sunny.finale_old_columns.visible,"finale stage vanishes and original skyline returns in darkness"): return
	for c in sunny.finale_colliders:
		if not verify(c.disabled,"finale colliders deactivate on return to darkness"): return
	for a in library.machinery_audio+library.page_audio:
		if not verify(not a.playing,"archive sound is silenced in the dark world"): return
	if not verify(not sunny.light_seal.visible and sunny.night_seal.visible,"night restores the original portal ornament"): return
	for detail in sunny.day_detail_roots:
		if not verify(not detail.visible,"new architecture and waterfalls remain exclusive to the Light world"): return
	for crystal in sunny.temple_crystals:
		if not verify(not crystal.is_visible_in_tree(),"temple crystals hide in darkness"): return
	if not verify(not garden.butterflies.is_visible_in_tree() and not lanterns.is_visible_in_tree(),"butterflies and garden lanterns are daylight-only"): return
	for group in groves.groups:
		if not verify(not group.root.visible,"floating island tree crowns hide when returning to darkness"): return
	for legacy in sunny.legacy_island_trees:
		if not verify(legacy.visible,"original inverted city tree silhouette returns"): return
	if not verify(not sunny.sky_garden.visible and not sunny.cloud_sea.visible and not sunny.distant_day_city.visible and not sunny.sky_garden.water_audio.playing and not sunny.sky_garden.bird_audio.playing,"returning to darkness hides the entire new day vista and silences garden sounds"): return
	if not verify(not sunny.flipped and not sunny.block_colliders[0].disabled and not sunny.block_colliders[1].disabled and sunny.gap_barriers[0].disabled and sunny.gap_barriers[1].disabled,"dark world retains both solved bridges"): return
	if not verify(sunny.begin(preview_seal),"preview seal also teleports back to daylight"): return
	sunny.advance(sunny.FLIP_TIME+0.05)
	await process_frame
	if not verify(sunny.flipped and sunny.stage==3 and sunny.engine_awake,"preview round trip works"): return
	preview.reset_current_chapter()
	await process_frame
	await physics_frame
	await process_frame
	if not verify(is_instance_valid(preview.gravity) and preview.gravity.flipped and preview.gravity.can_act(preview.player.global_position),"RESET restores the light preview"): return
	preview.queue_free()
	await process_frame
	await process_frame
	quit()
