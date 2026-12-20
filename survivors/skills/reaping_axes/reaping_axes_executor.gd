extends Node

const AXE := preload("res://skills/reaping_axes/reaping_axe.tscn")


func execute(attack_parent: Node3D, origin: Vector3, direction: Vector3,
		stats: Dictionary[SkillDefinition.Stat, float], _resonances: SkillResonances,
		empowered: bool = false, echoed: bool = false) -> Node3D:
	var player := get_parent().get_parent() as PlayerController
	var count := int(stats[SkillDefinition.Stat.PROJECTILE_COUNT])
	var spread := deg_to_rad(stats[SkillDefinition.Stat.SPREAD])
	var first: ReapingAxe
	for index in range(count):
		var angle := 0.0 if count == 1 else lerpf(-spread * 0.5, spread * 0.5, float(index) / (count - 1))
		var axe := AXE.instantiate() as ReapingAxe
		axe.player = player
		axe.position = attack_parent.to_local(origin + Vector3.UP * 0.85)
		axe.heading = direction.rotated(Vector3.UP, angle)
		axe.configure(stats, empowered, echoed)
		attack_parent.add_child(axe)
		if first == null:
			first = axe
	return first
