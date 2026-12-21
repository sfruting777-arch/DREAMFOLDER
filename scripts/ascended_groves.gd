extends Node3D
# Lightweight copies of the approved garden trees, one shared geometry set
# for the entire skyline. Two trees per temple share each of five draw calls.
const GARDEN=preload("res://scripts/ascended_garden.gd")
var groups: Array[Dictionary]=[]
var clock:=0.0
var tree_count:=0
var pivot_offset: Vector3
var branch_offset: Vector3
var leaf_offset: Vector3

func batch(parent: Node3D,label: String,source: MeshInstance3D,positions: Array[Vector3]) -> MultiMeshInstance3D:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=source.mesh
	mm.instance_count=positions.size()
	for i in range(positions.size()):
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,positions[i]+source.position))
	var obj:=MultiMeshInstance3D.new()
	obj.name=label
	obj.multimesh=mm
	obj.material_override=source.material_override
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(obj)
	return obj

func setup(garden: Node3D,sites: Array[Dictionary]) -> void:
	# Reuse the exact bark, leaves, living gap, energy spirals and motes.
	# Simplify only leaf tessellation at the distance of surrounding islands.
	var prototype=GARDEN.new()
	prototype.bark=garden.bark
	prototype.leaves=garden.leaves
	prototype.link_material=garden.link_material
	prototype.link_halo_material=garden.link_halo_material
	prototype.tree(Vector3.ZERO,2.5,1827,80,false,false)
	var lower: MeshInstance3D=prototype.tree_lower_trunks[0]
	var rotor: Node3D=prototype.tree_rotors[0]
	var branch: MeshInstance3D=prototype.tree_upper_trunks[0]
	var crown: MeshInstance3D=rotor.get_node("LivingCrown")
	var aura: MeshInstance3D=prototype.tree_auras[0]
	var halo: MeshInstance3D=prototype.get_node("LifeLinkHalo")
	pivot_offset=rotor.position
	branch_offset=branch.position
	leaf_offset=crown.position
	for site in sites:
		# Island node follows exactly the old temple's lateral fold motion;
		# it is not a collider or an independent scene.
		var island:=Node3D.new()
		island.name="LivingIslandGrove"
		site.parent.add_child(island)
		var positions: Array[Vector3]=site.positions
		batch(island,"RootedTrunks",lower,positions)
		var branches:=batch(island,"FloatingBranchwork",branch,positions)
		var crowns:=batch(island,"LivingCrowns",crown,positions)
		batch(island,"LifeLinks",aura,positions)
		batch(island,"LifeMotes",halo,positions)
		groups.append({"root":island,"positions":positions,"branches":branches,"crowns":crowns})
		tree_count+=positions.size()
	prototype.free()
	advance(0.0)

func set_day(t: float) -> void:
	for group in groups:
		group.root.visible=t>0.56

func advance(delta: float) -> void:
	clock+=delta
	for group in groups:
		if not group.root.visible: continue
		var positions: Array[Vector3]=group.positions
		for i in range(positions.size()):
			var spin:=Basis(Vector3.UP,fposmod(clock*GARDEN.TREE_TURN_SPEED+float(i)*0.72,TAU))
			var pivot:=positions[i]+pivot_offset
			group.branches.multimesh.set_instance_transform(i,Transform3D(spin,pivot+spin*branch_offset))
			group.crowns.multimesh.set_instance_transform(i,Transform3D(spin,pivot+spin*leaf_offset))
