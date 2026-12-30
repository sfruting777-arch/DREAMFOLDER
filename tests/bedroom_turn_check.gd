extends SceneTree
func _initialize() -> void:
	call_deferred("run_test")
func run_test() -> void:
	root.size=Vector2i(1280,720) if "--landscape" in OS.get_cmdline_user_args() else Vector2i(706,1160)
	var room: Node3D = load("res://scenes/dream_bedroom_test.tscn").instantiate()
	root.add_child(room)
	await process_frame
	var cam := room.get_node("FirstPerson") as Camera3D
	assert(cam.current)
	assert(not room.get("interact").visible)
	assert(room.get("interact").text.is_empty())
	assert(room.find_child("DreamfolderTitle",true,false).text == "DREAMFOLDER")
	var easter_egg:=room.find_child("ReadingBookInscription",true,false) as Label3D
	assert(easter_egg.text=="Some dreams\nremember us.")
	assert(easter_egg.get_parent().name=="ReadingBook")
	assert(easter_egg.position.y>0.045)
	assert(room.find_child("SleepingHero",true,false)!=null)
	assert(room.has_node("NightSky"))
	assert(room.has_node("LivingPineForest"))
	var glass:=room.find_child("WaterGlass",true,false) as MeshInstance3D
	var fill:=room.find_child("WaterFill",true,false) as MeshInstance3D
	assert(glass!=null and fill!=null)
	assert(glass.mesh.get_aabb().end.y>fill.mesh.get_aabb().end.y+0.03)
	assert(glass.mesh.get_aabb().end.y<0.142)
	assert(glass.material_override is ShaderMaterial and fill.material_override is ShaderMaterial)
	var lip: Vector3=room.call("_duvet_point",1.61,Vector2(0.5+0.24/2.13,0))
	assert(lip.y>1.19 and lip.y<1.25 and lip.z<-1.33)
	assert(room.get_node("LivingPineForest").cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	assert(room.find_child("FinalWords",true,false).outline_size==2)
	assert(room.find_child("FinalEnd",true,false).outline_size==3)
	assert(room.get("curtains").size() == 2)
	var right_curtain:=room.get("curtains")[1] as MeshInstance3D
	var curtain_v: PackedVector3Array=right_curtain.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for point in curtain_v:
		# Shade extends to x=.772; the table ends at .89, bed starts at 1.105.
		if point.y<=1.42: assert(point.x>0.92 and point.x<1.10)
		if point.y<=0.83: assert(point.x>0.92)
	assert(room.call("_free",cam.position))
	assert(not room.call("_free",Vector3(2.12,1.64,-2.11)))
	assert(room.call("_free",Vector3(0.0,1.64,0.90)))
	var start := cam.position
	var touch := InputEventScreenTouch.new()
	touch.index=0
	touch.pressed=true
	touch.position=Vector2(root.get_visible_rect().size.x*0.25,400)
	room.call("_input",touch)
	var drag := InputEventScreenDrag.new()
	drag.index=0
	drag.position=touch.position-Vector2(0,60)
	room.call("_input",drag)
	room.call("_process",0.20)
	assert(cam.position.distance_to(start)>0.15)
	var touch_look := InputEventScreenTouch.new()
	touch_look.index=1
	touch_look.pressed=true
	touch_look.position=Vector2(root.get_visible_rect().size.x*0.75,300)
	room.call("_input",touch_look)
	var drag_look := InputEventScreenDrag.new()
	drag_look.index=1
	drag_look.relative=Vector2(65,40)
	var before:=cam.rotation
	room.call("_input",drag_look)
	assert(cam.rotation.distance_to(before)>0.1)
	var book: Node3D = room.get("book_root")
	cam.position=Vector3(0.78,1.64,book.global_position.z)
	assert(room.call("_free",cam.position))
	cam.look_at(book.global_position)
	room.set("move_vector",Vector2.ZERO)
	room.call("_process",0.01)
	assert(room.call("_can_read"))
	var button: Button = room.get("interact")
	assert(button.visible)
	var book_screen:=cam.unproject_position(book.to_global(Vector3(0.14,0.10,0.0)))
	assert(button.get_global_rect().get_center().y<book_screen.y)
	var seal_before:=button.position
	cam.rotation.y+=0.13
	room.call("_process",0.01)
	assert(button.visible and button.position.distance_to(seal_before)>5)
	cam.look_at(book.global_position)
	room.call("_process",0.01)
	var press := InputEventScreenTouch.new()
	press.index=2
	press.pressed=true
	press.position=button.get_global_rect().get_center()
	room.call("_input",press)
	assert(room.get("ending_active"))
	assert(not button.visible)
	var printed:=room.find_child("PrintedPortalIllustration",true,false) as MeshInstance3D
	var print_root:=room.get("left_print") as Node3D
	var cover:=room.get("opening_cover") as Node3D
	assert(print_root.get_parent()==cover and printed.is_visible_in_tree())
	assert(printed.material_override.albedo_texture!=null)
	assert(printed.material_override.albedo_texture.get_width()==640)
	var print_before:=printed.global_position
	for i in range(135): room.call("_process",1.0/60.0)
	assert(cover.rotation.z>0.4 and cover.rotation.z<3.10)
	assert(printed.is_visible_in_tree())
	assert(printed.global_position.distance_to(print_before)>0.10)
	for i in range(175):
		room.call("_process",1.0/60.0)
	assert(room.get("turn_waiting"))
	assert(is_equal_approx(room.get("opening_cover").rotation.z,PI))
	assert(book.to_local(printed.global_position).distance_to(Vector3(-0.14,0.065,0.005))<0.0001)
	assert(printed.global_basis.y.normalized().dot(book.global_basis.y.normalized())>0.999)
	assert(room.get("turn_button").visible)
	var turn_seal:Button=room.get("turn_button")
	var leaf:Node3D=room.get("turning_leaf")
	var pulse_before:float=turn_seal.get("age")
	turn_seal.call("_process",0.35)
	assert(turn_seal.get("age")>pulse_before)
	assert(turn_seal.text.is_empty())
	assert(turn_seal.get_global_rect().get_center().distance_to(cam.unproject_position(leaf.to_global(Vector3(0.232,0.006,0))))<1.0)
	assert(turn_seal.size.x>=68.0)
	assert(turn_seal.get_global_rect().get_center().x>cam.unproject_position(leaf.to_global(Vector3(0.14,0.006,0))).x)
	assert(is_zero_approx(room.get("turning_leaf").rotation.z))
	var turn: Button=room.get("turn_button")
	var press2 := InputEventScreenTouch.new()
	press2.index=3
	press2.pressed=true
	press2.position=turn.get_global_rect().get_center()
	room.call("_input",press2)
	assert(room.get("turn_started"))
	assert(not turn_seal.visible)
	for i in range(200): room.call("_process",1.0/60.0)
	assert(is_equal_approx(room.get("turning_leaf").rotation.z,PI))
	assert(cam.global_position.distance_to(book.global_position)<0.8)
	var mi := room.find_child("SleepingHero",true,false).find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	assert(mi.mesh.surface_get_material(0) is ShaderMaterial)
	var arrays:=mi.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	assert(indices.size()>0)
	for i in range(0,indices.size(),3):
		var center: Vector3=(vertices[indices[i]]+vertices[indices[i+1]]+vertices[indices[i+2]])/3.0
		assert(center.y>=1.4699 and absf(center.x)<0.1031)
	print("Head triangles ",arrays[Mesh.ARRAY_INDEX].size()/3)
	var source:=load("res://assets/hero/nomad.gltf").instantiate() as Node3D
	var orig_mesh:=source.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var original_vertices: PackedVector3Array=orig_mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var altered:=0
	for i in range(vertices.size()):
		if vertices[i].distance_to(original_vertices[i])>0.0001: altered+=1
	assert(altered>20)
	print("Sculpted eyelid vertices ",altered)
	source.free()
	var face:=mi.mesh.surface_get_material(0) as ShaderMaterial
	assert(face.get_shader_parameter("skin_tex")!=null)
	assert(room.find_child("WhiteCottonTshirt",true,false)!=null)
	assert(room.find_child("SleepingNeck",true,false)==null)
	assert(room.find_child("CottonCrewNeck",true,false)==null)
	assert(room.find_child("PrintedPortalIllustration",true,false)!=null)
	assert(room.find_children("DreamWorldPainting*","MeshInstance3D",true,false).size()==2)
	print("BEDROOM_SMOKE_OK: collision, walking, camera, touch interaction, page turn, ending")
	quit()
