extends RefCounted
## A browser finger keeps its role until touch-up/cancel. Never claim a
## stray drag, never apply the browser's aggregate relative movement.
var active: Dictionary = {}
var move_id := -1
var look_id := -1
var action_id := -1
var move_origin := Vector2.ZERO
var look_last := Vector2.ZERO
var action_origin := Vector2.ZERO
var move_vector := Vector2.ZERO
var mouse_guard_until := 0
var mobile_browser := false

func configure() -> void:
	if OS.has_feature("web"):
		var mobile = JavaScriptBridge.eval("Boolean(navigator.maxTouchPoints > 0 && (matchMedia('(pointer: coarse)').matches || /iPad|iPhone|Android/i.test(navigator.userAgent) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1)))", true)
		mobile_browser = mobile == true or DisplayServer.is_touchscreen_available()

func suppress_mouse(event: InputEventMouse) -> bool:
	return mobile_browser or event.device == InputEvent.DEVICE_ID_EMULATION or not active.is_empty() or Time.get_ticks_msec() < mouse_guard_until

func _guard_mouse() -> void:
	mouse_guard_until=Time.get_ticks_msec()+650

func clear() -> void:
	active.clear()
	move_id=-1
	look_id=-1
	action_id=-1
	move_vector=Vector2.ZERO
	look_last=Vector2.ZERO
	_guard_mouse()

func release(id: int, canceled := false) -> bool:
	_guard_mouse()
	var activate := active.has(id) and id==action_id and not canceled
	active.erase(id)
	if id==move_id:
		move_id=-1
		move_vector=Vector2.ZERO
	if id==look_id: look_id=-1
	if id==action_id: action_id=-1
	return activate

func press(id: int, pos: Vector2, size: Vector2, action := false, split := 0.5) -> void:
	release(id,true)
	active[id]=true
	if action and action_id<0:
		action_id=id
		action_origin=pos
	elif not action and pos.x<size.x*split and move_id<0:
		move_id=id
		move_origin=pos
	elif not action and pos.x>=size.x*split and look_id<0:
		look_id=id
		look_last=pos

func drag(id: int, pos: Vector2, size: Vector2, move_radius := 75.0) -> Vector2:
	_guard_mouse()
	if not active.has(id): return Vector2.ZERO
	if id==move_id:
		move_vector=((pos-move_origin)/move_radius).limit_length(1.0)
	elif id==look_id:
		var displacement:=pos-look_last
		look_last=pos
		var short_side:=maxf(1.0,minf(size.x,size.y))
		# Reset the baseline rather than turning on pointer/viewport jumps.
		if displacement.length()>short_side*0.24: return Vector2.ZERO
		# Position and relative input share viewport coordinates. Keep native sensitivity
		# across expanded portrait/landscape viewports; do not scale a second time.
		return displacement
	return Vector2.ZERO

func action_drag(id: int, pos: Vector2) -> bool:
	if active.has(id) and id==action_id and absf(pos.y-action_origin.y)>30.0:
		action_id=-1
		return true
	return false
