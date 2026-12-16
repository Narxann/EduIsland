class_name PortalSpot
extends Interactable
## Energiin "shiljih tseg": toglogch oirtohod prompt garch, E darahad callback duudagdana.

var action: Callable


static func make(text: String, radius: float, cb: Callable) -> PortalSpot:
	var p := PortalSpot.new()
	p.prompt = text
	p.action = cb
	p.pick_priority = 1
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = radius
	cs.shape = sh
	p.add_child(cs)
	return p


func interact(player: Node) -> void:
	super.interact(player)
	if action.is_valid():
		action.call()
