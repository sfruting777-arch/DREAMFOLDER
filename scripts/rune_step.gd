extends RefCounted
# One entry pulse per floor medallion. Distances are in deck-space metres.
const CENTERS := [-5.1, -25.1, -45.1, -65.1, -36.0]
const APPROACH := 0.20
const EXIT_MARGIN := 0.44
const DURATION := 1.05

var latched := -1
# x/z of the first lit point, age (-1 is inactive), z of the selected seal.
var pulse := Vector4(0.0,0.0,-1.0,0.0)

func reset() -> void:
	latched = -1
	pulse = Vector4(0.0,0.0,-1.0,0.0)

func radius(index: int) -> float:
	return 0.90 if index == 4 else 1.29*1.5

func tick(feet: Vector2, grounded: bool, panel_ready: bool, delta: float) -> bool:
	var changed := false
	if pulse.z >= 0.0:
		pulse.z += delta
		if pulse.z >= DURATION:
			pulse.z = -1.0
		changed = true
	if latched >= 0:
		if (latched == 4 and not panel_ready) or feet.distance_to(Vector2(0.0,CENTERS[latched])) > radius(latched)+EXIT_MARGIN:
			latched = -1
	if not grounded or latched >= 0:
		return changed
	for i in range(CENTERS.size()):
		if i == 4 and not panel_ready:
			continue
		var center := Vector2(0.0,CENTERS[i])
		var offset := feet-center
		if offset.length() <= radius(i)+APPROACH:
			var outward := offset.normalized() if offset.length_squared() > 0.001 else Vector2(0.0,1.0)
			var contact := center+outward*radius(i)
			pulse = Vector4(contact.x,contact.y,0.0,center.y)
			latched = i
			return true
	return changed
