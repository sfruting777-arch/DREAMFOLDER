extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func verify(condition: bool, description: String) -> bool:
	if not condition:
		push_error("FAIL: "+description)
		quit(1)
		return false
	print("PASS: "+description)
	return true

func touch(game, id: int, pos: Vector2, pressed: bool, canceled:=false) -> void:
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=pos
	e.pressed=pressed
	e.canceled=canceled
	game._input(e)

func drag(game, id: int, pos: Vector2, bogus_delta:=Vector2.ZERO) -> void:
	var e:=InputEventScreenDrag.new()
	e.index=id
	e.position=pos
	e.relative=bogus_delta
	game._input(e)

func run() -> void:
	var game=load("res://scenes/bridge.tscn").instantiate()
	game.force_web_profile=true
	root.add_child(game)
	await physics_frame
	game.set_physics_process(false)
	game.set_process(false)
	if not verify(game.web_day_warm_enabled and game.WEB_SCALES==[1.0,0.90,0.80,0.70],"WARM ON and higher adaptive resolution tiers enabled"): return
	if not verify(game.web_profile and Engine.max_fps==60 and root.msaa_3d==Viewport.MSAA_DISABLED and root.scaling_3d_scale<=1.001,"web graphics budget enabled"): return
	if not verify(game.cloud_bank.get_child_count()==58 and game.time_gate.preview.size==Vector2i(280,374),"web cloud overdraw and live portal pixels reduced"): return
	var soundtrack=game.get_node("BackgroundMusic")
	if not verify(soundtrack.web_audio_pending and not soundtrack.playing,"web soundtrack waits for real browser gesture"): return
	if not verify(soundtrack.playback_type==AudioServer.PLAYBACK_TYPE_STREAM and soundtrack.dark_player.playback_type==AudioServer.PLAYBACK_TYPE_STREAM and soundtrack.light_player.playback_type==AudioServer.PLAYBACK_TYPE_STREAM,"all browser music uses bounded streaming playback"): return
	var canceled:=InputEventScreenTouch.new()
	canceled.index=8
	canceled.pressed=false
	canceled.canceled=true
	soundtrack._input(canceled)
	if not verify(soundtrack.web_audio_pending,"canceled touch cannot start the soundtrack"): return
	var first_tap:=InputEventScreenTouch.new()
	first_tap.index=8
	first_tap.pressed=false
	soundtrack._input(first_tap)
	if not verify(not soundtrack.web_audio_pending and soundtrack.playing and not game.opened,"first ordinary touch starts music before any bridge action"): return
	var vs:=root.get_visible_rect().size
	var left:=vs*Vector2(0.35,0.65)
	var right:=vs*Vector2(0.65,0.65)
	var start_yaw:float=game.yaw
	touch(game,7,left,true)
	touch(game,11,right,true)
	drag(game,7,left+Vector2(0,-40))
	drag(game,11,right+Vector2(30,0),Vector2(5000,5000))
	if not verify(game.move_id==7 and game.look_id==11 and game.move_vector.y<0 and absf(game.yaw-start_yaw)<0.2 and game.yaw<start_yaw,"independent walk and look; bogus relative deltas ignored"): return
	var yaw:float=game.yaw
	drag(game,7,right)
	touch(game,15,right+Vector2(55,0),true)
	drag(game,15,right+Vector2(100,0))
	if not verify(game.move_id==7 and game.look_id==11 and is_equal_approx(yaw,game.yaw),"crossing center and a third finger cannot steal the camera"): return
	drag(game,11,vs*Vector2(0.60,0.65))
	drag(game,11,vs*Vector2(0.53,0.65))
	drag(game,11,vs*Vector2(0.49,0.65))
	if not verify(game.look_id==11 and not is_equal_approx(yaw,game.yaw),"look finger keeps control on left half"): return
	var mouse:=InputEventMouseMotion.new()
	mouse.device=InputEvent.DEVICE_ID_EMULATION
	mouse.relative=Vector2(500,500)
	yaw=game.yaw
	game._input(mouse)
	if not verify(is_equal_approx(yaw,game.yaw),"synthetic mouse ignored"): return
	touch(game,11,right,false,true)
	drag(game,11,right)
	if not verify(game.look_id==-1 and game.move_id==7 and is_equal_approx(yaw,game.yaw),"cancelled look touch cannot revive or stop walking"): return
	touch(game,15,right,false)
	touch(game,7,left,false)
	if not verify(game.move_vector==Vector2.ZERO and game.touch_down.is_empty(),"releasing movement stops motion"): return
	touch(game,11,right,true)
	drag(game,11,Vector2(0,0))
	if not verify(is_equal_approx(yaw,game.yaw),"abnormal position jump rejected"): return
	game.clear_touch_state()
	if not verify(game.look_id==-1 and game.move_id==-1 and game.touch_down.is_empty(),"focus/resize clears all touches"): return
	game.web_quality=2
	var old_scale:float=root.scaling_3d_scale
	game.update_web_resolution()
	if not verify(root.scaling_3d_scale<old_scale,"lower adaptive tier reduces render scale"): return
	# Cross the real gate trigger and check that every hero mesh disappears.
	var old_gate: WeakRef=weakref(game.time_gate)
	var old_clouds: WeakRef=weakref(game.cloud_bank)
	game.time_gate.opened=true
	game.player.global_position=Vector3(0,0.87,-81.7)
	game.set_physics_process(true)
	await physics_frame
	await physics_frame
	if not verify(game.finished and not game.hero.visible and game.fold_magic.particles.visible_instance_count==0,"portal hides entire hero and spell before fade"): return
	game.set_process(true)
	for i in range(240):
		await process_frame
		if is_instance_valid(game.gravity) and not game.gravity_loading: break
	if not verify(is_instance_valid(game.gravity) and not game.gravity_loading and game.gravity.load_complete,"web portal reaches Chapter II after staged loading"): return
	if not verify(old_gate.get_ref()==null and old_clouds.get_ref()==null and game.chapter_one_released and game.time_gate==null and game.magic_deck_materials.is_empty(),"first chapter freed, not merely hidden"): return
	if not verify(game.hero.visible and game.player.global_position.distance_to(game.gravity.checkpoint())<0.2,"whole hero reappears at Chapter II checkpoint"): return
	if not verify(game.gravity.web_profile and game.gravity.chapter_clouds.size()==26 and game.gravity.sun.directional_shadow_max_distance<=52.0 and game.gravity.sun.directional_shadow_mode==DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,"Chapter II inherits web budget"): return
	if not verify(game.gravity.sky_garden==null and game.gravity.consciousness_sanctuary==null and game.gravity.chronos_guardians.is_empty() and game.gravity.chronos_finale==null,"arrival does not allocate hidden gardens or finale statues"): return
	var chapter=game.gravity
	if not verify(chapter.web_day_warm_enabled and game.web_day_warm_enabled,"day shader warmup defaults to ON"): return
	chapter.web_day_warm_enabled=false
	chapter.web_warm_queue.append({})
	var warm_before: int=chapter.web_warm_count
	await chapter.warm_web_day_samples(1)
	if not verify(chapter.web_warm_count==warm_before and chapter.web_warm_queue.size()==1 and not chapter.web_warm_running,"OFF blocks even a previously deferred day warmup"): return
	chapter.web_warm_queue.clear()
	chapter.web_day_warm_enabled=true
	if not verify(chapter.web_cinematic_prepared and chapter.web_flip_mat.get_shader_parameter("mineral_map")!=null,"cinematic materials prepared and proxy retains mineral texture"): return
	# Simulate the real puzzle progression: prepare one garden section at
	# a time in the intervening walk, not at the inversion trigger.
	if not verify(chapter.begin(chapter.to_global(Vector3(0,0.87,chapter.GAP_Z[0]+chapter.GAP_LENGTH[0]*0.5+2.0))),"first crossing can begin"): return
	chapter.advance(chapter.BLOCK_TIME+0.05)
	chapter.web_prepare_day(0.81)
	if not verify(chapter.web_garden_step==1 and not chapter.sky_garden.visible and chapter.consciousness_sanctuary==null,"garden preparation is incremental and hidden"): return
	chapter.web_prepare_day(0.81)
	chapter.web_prepare_day(0.81)
	if not verify(chapter.web_garden_step==3 and is_instance_valid(chapter.island_groves),"all day detail is prepared before inversion"): return
	var ring_pos=chapter.to_global(Vector3(0,0.87,chapter.GAP_Z[1]+chapter.GAP_LENGTH[1]*0.5+2.0))
	for i in range(chapter.PUZZLE_TARGETS.size()):
		if not verify(chapter.begin(ring_pos),"ring activation succeeds"): return
		if i==chapter.PUZZLE_TARGETS.size()-1:
			game.update_web_budget(0.1)
			if not verify(not chapter.web_wide_shot and game.web_shot_budget,"ring puzzle keeps wide render allocation before solar awakening"): return
		chapter.advance(chapter.RING_TIME+0.05)
	chapter.advance(0.1)
	if not verify(chapter.awakening() and chapter.sun.shadow_enabled and not chapter.web_awakening_proxy and chapter.upper.visible and chapter.upper_distant_mode,"solar awakening retains the real dark overhead skyline"): return
	chapter.advance(chapter.AWAKEN_TIME+0.05)
	if not verify(chapter.sun.shadow_enabled and not chapter.web_awakening_proxy and chapter.upper.visible,"solar awakening restores full skyline"): return
	if not verify(chapter.begin(chapter.to_global(Vector3(0,0.87,chapter.PLAZA_Z))) and chapter.cinematic() and chapter.web_flip_active and chapter.world_pivot.visible and chapter.upper.visible and not chapter.lower.visible and not chapter.web_flip_upper.visible and chapter.web_flip_pivot.visible,"inversion keeps actual upper city with only the lower face proxied"): return
	if not verify(chapter.web_flip_piece_count>0 and chapter.web_flip_piece_count<chapter.web_real_piece_count and chapter.web_flip_lower.get_child_count()+chapter.web_flip_upper.get_child_count()<=10,"proxy batches retain fewer architectural pieces and only a handful of draw batches"): return
	print("WEB proxy pieces: ",chapter.web_flip_piece_count," / ",chapter.web_real_piece_count)
	var real_rotation: float=chapter.world_pivot.rotation.z
	var previous_age: float=chapter.age
	game.web_anim_frame=-1
	game.web_anim_usec=Time.get_ticks_usec()-250000
	game.gravity_step(1.0/60.0)
	if not verify(chapter.age-previous_age>0.20,"cinematic timing follows elapsed wall time instead of slow physics ticks"): return
	chapter.advance(3.5)
	if not verify(is_equal_approx(chapter.world_pivot.rotation.z,chapter.web_flip_pivot.rotation.z) and absf(chapter.world_pivot.rotation.z-real_rotation)>0.1,"actual upper city and lower proxy rotate together"): return
	game.update_web_budget(0.1)
	if not verify(game.web_shot_budget,"cinematic budget engaged before camera pullback"): return
	chapter.advance(chapter.FLIP_TIME+0.05)
	if not verify(not chapter.web_day_reveal_queue.is_empty() and not chapter.upper_distant_mode,"actual daylight materials arrive before deferred scenery"): return
	# The sanctuary must not submit all of its geometry on a single frame.
	for i in range(100):
		chapter.advance(1.0/60.0)
		if not chapter.consciousness_sanctuary.web_reveal_queue.is_empty(): break
	var pending_archive: int=chapter.consciousness_sanctuary.web_reveal_queue.size()
	if not verify(pending_archive>8,"archive geometry is staggered after daylight"): return
	chapter.advance(1.0/60.0)
	if not verify(chapter.consciousness_sanctuary.web_reveal_queue.size()==pending_archive-8,"archive reveals eight draw instances per frame"): return
	for i in range(180): chapter.advance(1.0/60.0)
	game.update_web_budget(0.1)
	if not verify(chapter.flipped and chapter.world_pivot.visible and not chapter.web_flip_pivot.visible and not chapter.web_flip_active and chapter.engine_root.get_parent()==chapter.lower and chapter.sun.shadow_enabled and not game.web_shot_budget and chapter.sky_garden.visible and chapter.consciousness_sanctuary.visible and chapter.web_day_reveal_queue.is_empty(),"daylight restores shadows and gradually reveals all prepared gardens"): return
	var saved_player_pos: Vector3=game.player.global_position
	game.player.global_position=chapter.consciousness_sanctuary.to_global(chapter.consciousness_sanctuary.CENTER)
	if not verify(game.web_book_region()==1,"archive book diagnostics detect the chronicle"): return
	game.player.global_position=saved_player_pos
	if not verify(chapter.begin(chapter.to_global(Vector3(0,0.87,chapter.PLAZA_Z))) and chapter.web_flip_active,"reverse inversion reuses cinematic proxy"): return
	chapter.advance(chapter.FLIP_TIME+0.05)
	if not verify(not chapter.flipped and not chapter.web_flip_active and chapter.lower.visible and chapter.world_pivot.visible,"reverse inversion restores real dark world"): return
	if not verify(chapter.begin(chapter.to_global(Vector3(0,0.87,chapter.PLAZA_Z))),"can invert again"): return
	chapter.advance(chapter.FLIP_TIME+0.05)
	if not verify(chapter.chronos_guardians.is_empty() and chapter.begin(chapter.to_global(Vector3(0,chapter.FINALE_HEIGHT+0.87,chapter.FINALE_LANDING_Z))) and chapter.chronos_guardians.size()==2,"finale lazily constructs both guardians when awakened"): return
	game.web_anim_frame=-1
	game.web_anim_usec=Time.get_ticks_usec()-250000
	game.gravity_step(1.0/60.0)
	if not verify(chapter.age>=0.20 and chapter.web_wide_shot and chapter.sun.shadow_enabled,"finale uses wall-clock timing and stable directional shadows"): return
	chapter.advance(chapter.HOURGLASS.DURATION+0.1)
	chapter.advance(chapter.RITUAL_END-chapter.HOURGLASS.DURATION+0.1)
	if not verify(chapter.chronos_finale.portal_ready and not chapter.is_busy(),"delayed finale still opens the portal"): return
	game.player.global_position=chapter.chronos_finale.book.global_position
	if not verify(game.web_book_region()==2,"final book diagnostics detect the portal book"): return
	game.player.global_position=saved_player_pos
	game.reset_current_chapter()
	for i in range(240):
		await process_frame
		if is_instance_valid(game.gravity) and not game.gravity_loading: break
	if not verify(is_instance_valid(game.gravity) and game.gravity.stage==0 and game.chapter_one_released and not game.gravity_loading,"web Chapter II reset does not reload Chapter I assets"): return
	game.reset_level()
	for i in range(240):
		await process_frame
		if not game.gravity_loading: break
	if not verify(not is_instance_valid(game.gravity) and is_instance_valid(game.time_gate) and game.hero.visible and not game.chapter_one_released,"Chapter I button rebuilds released world and restores hero"): return
	quit(0)
