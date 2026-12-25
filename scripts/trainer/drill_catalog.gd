class_name DrillCatalog
extends RefCounted
## Every drill there is, in the order the menu lists them.

## A fresh one of each.
static func all() -> Array[Drill]:
	var out: Array[Drill] = [
		OklahomaDrill.new(), PursuitDrill.new(),
		PassDefenseDrill.new(), DefendingSeamsDrill.new(),
		DbBreakDrill.new(), DogfightDrill.new(),
		PassProtectionDrill.new(), PocketDrill.new(),
		QbPassingDrill.new(), FieldGoalDrill.new(),
		CoffinCornerDrill.new(), WackyKicksDrill.new(),
	]
	return out


## The drill called `id`, set to a side and a level; the first one if there is
## none of that name.
static func make(id: String, variant: int = 0, level: int = 0, sizes: Array = []) -> Drill:
	var list := all()
	var d := list[0]
	for x: Drill in list:
		if x.id == id:
			d = x
	d.variant = clampi(variant, 0, d.variants.size() - 1)
	d.set_sizes(sizes)
	d.level = clampi(level, 0, Drill.LEVELS.size() - 1)
	return d


## Which of a drill's sides goes by this id; the first if none does.
static func side_index(id: String, side: String) -> int:
	var d := make(id)
	for i in d.variants.size():
		if d.variants[i]["id"] == side:
			return i
	return 0
