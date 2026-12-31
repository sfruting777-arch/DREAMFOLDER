extends SceneTree
const Gate=preload("res://scripts/time_gate.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var g=Gate.new()
	g.force_static_preview=true
	root.add_child(g)
	assert(g.static_vista)
	assert(g.preview.render_target_update_mode==SubViewport.UPDATE_ONCE)
	# Mimic completion of the one render (headless uses dummy renderer).
	g.preview.render_target_update_mode=SubViewport.UPDATE_DISABLED
	await physics_frame
	g.begin()
	g.advance(g.OPEN_AT+0.8,1.5)
	assert(g.window.visible)
	assert(g.preview.render_target_update_mode==SubViewport.UPDATE_DISABLED)
	assert(g.preview_camera.position.x==0.0)
	g.advance(g.DURATION,1.8)
	await physics_frame
	await physics_frame
	assert(g.opened and g.blocker.disabled)
	assert(g.window_mat.get_shader_parameter("reveal")>0.99)
	assert(g.preview.render_target_update_mode==SubViewport.UPDATE_DISABLED)
	g.reset()
	await physics_frame
	assert(not g.opened and not g.window.visible)
	assert(g.preview.render_target_update_mode==SubViewport.UPDATE_DISABLED)
	g.begin()
	g.advance(g.DURATION,1.8)
	assert(g.opened and g.window.visible)
	assert(g.preview.render_target_update_mode==SubViewport.UPDATE_DISABLED)
	g.queue_free()
	await process_frame
	var native=Gate.new()
	root.add_child(native)
	assert(not native.static_vista)
	assert(native.preview.render_target_update_mode==SubViewport.UPDATE_DISABLED)
	native.begin()
	native.advance(native.DURATION,1.5)
	assert(native.opened and native.window.visible)
	assert(native.preview.render_target_update_mode==SubViewport.UPDATE_WHEN_VISIBLE)
	assert(native.preview_camera.position.x>0.0)
	print("GATE STATIC WEB: one render, reveal and collider unchanged; native live vista retained")
	native.queue_free()
	await process_frame
	quit()
