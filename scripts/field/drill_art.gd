class_name DrillArt
extends FieldArt
## The routes of a drill painted on the grass, as a game's are, for as long as
## the button is held before the snap. On defense too: seeing what is coming
## is the way to learn what it looks like.


func _process(_dt: float) -> void:
	var g := game as DrillMatch
	var show := g != null and g.showing_routes()
	if show and _built_for != g.play:
		_rebuild()
		_built_for = g.play
	_mesh.visible = show
