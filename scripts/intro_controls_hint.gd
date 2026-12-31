extends CanvasLayer

class GestureGuide extends Control:
	var age := 0.0
	func _process(delta: float) -> void:
		age += delta
		queue_redraw()
		if age >= 4.0: get_parent().queue_free()
	func _draw() -> void:
		var alpha := smoothstep(0.3,0.9,age)*(1.0-smoothstep(3.15,4.0,age))
		var r := clampf(minf(size.x,size.y)*0.075,35.0,66.0)
		var left := Vector2(size.x*.22,size.y*.78)
		var right := Vector2(size.x*.78,size.y*.78)
		var ink := Color(1,.91,.71,.65*alpha)
		var faint := Color(1,.91,.71,.22*alpha)
		var dirs := [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]
		var t := clampf((age-.5)/2.7,0.0,.999)*4.0
		var knob: Vector2=dirs[int(t)]*sin(fmod(t,1.0)*PI)*r*.72
		draw_circle(left,r,Color(0.04,.06,.09,.21*alpha))
		draw_arc(left,r,0,TAU,64,faint,2,true)
		for d:Vector2 in dirs:
			draw_line(left+d*r*.38,left+d*r*.85,faint,2,true)
		draw_circle(left+knob,r*.22,ink)
		var path:=PackedVector2Array()
		for i in range(65):
			var angle:=float(i)*TAU/64.0
			path.append(right+Vector2(sin(angle),sin(angle*2.0)*.48)*r)
		draw_polyline(path,faint,2,true)
		var a := (age-.5)*TAU/1.45
		draw_circle(right+Vector2(sin(a),sin(a*2.0)*.48)*r,r*.21,ink)

func _ready() -> void:
	layer=20
	var guide:=GestureGuide.new()
	guide.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(guide)
	guide.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
