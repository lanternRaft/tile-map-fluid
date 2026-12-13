@icon("res://addons/tile_map_fluid/assets/icons/spray.svg")
class_name TileFluidSpray2D
extends Node2D
## Continuous, additive soft splashes and shape-aware direct hits in floor space.

signal active_changed(active: bool)

## One validated emission, even if barriers or saturation prevent a field change.
signal emitted(dose: float)

## Explicit room-local destination; no overlapping-surface discovery.
@export var surface: TileFluidSurface2D
## Optional ancestor limiting queried receivers; discovery itself is owned by the addon.
@export var receiver_scope: Node
## Optional receivers when no scope is required; duplicates receive only one dose.
@export var receivers: Array[TileFluidWettable2D] = []
## Scene-local spray configuration; shared resources contain no runtime water.
@export var settings: TileFluidSpraySettings = TileFluidSpraySettings.new()
## Positive local X defines the spray direction; position is the floor-space outlet.
@export var active: bool = false:
	set(value):
		if value != active:
			active = value
			active_changed.emit(value)


func set_active(enabled: bool) -> void:
	active = enabled


func _physics_process(delta: float) -> void:
	advance(delta)


## Advance explicitly for controlled clocks/tests; disable physics processing in that case.
func advance(delta: float) -> void:
	if active and is_finite(delta) and delta > 0.0 and settings != null:
		emit_dose(settings.rate * delta)


## Each splash accumulates independently; receiver direct hits receive one dose per call.
func emit_dose(dose: float) -> bool:
	if not is_inside_tree() or not is_finite(dose) or dose <= 0.0 \
			or settings == null or not settings.validation_error().is_empty() or not global_position.is_finite() \
			or not global_transform.is_finite() or global_transform.x.is_zero_approx() \
			or not is_instance_valid(surface) or not surface.is_inside_tree() \
			or surface.get_world_2d() != get_world_2d() \
			or not surface.validation_error().is_empty():
		return false
	var direction: Vector2 = global_transform.x.normalized()
	_wet_receivers(direction, dose)
	_wet_floor(direction, dose)
	emitted.emit(dose)
	return true


func _wet_receivers(direction: Vector2, dose: float) -> void:
	var candidates: Array[TileFluidWettable2D] = receivers.duplicate()
	var end: Vector2 = global_position + direction * settings.reach
	# Include both outlet edges even for rotated streams. Radial reach limits the far width.
	var normal := direction.orthogonal()
	var outlet := normal * TileFluidSprayGeometry.MIN_HALF_WIDTH
	var width := maxf(TileFluidSprayGeometry.MIN_HALF_WIDTH, settings.reach * tan(deg_to_rad(settings.spread)))
	var side := normal * minf(settings.reach, width)
	var bounds := Rect2(global_position + outlet, Vector2.ZERO).expand(global_position - outlet)
	bounds = bounds.expand(end + side).expand(end - side)
	for receiver: TileFluidWettable2D in TileFluidReceiverQuery.in_bounds(self, bounds.grow(0.001)):
		if not is_instance_valid(receiver_scope) or receiver_scope.is_ancestor_of(receiver):
			candidates.append(receiver)
	var visited: Dictionary[TileFluidWettable2D, bool] = {}
	for receiver: TileFluidWettable2D in candidates:
		if not is_instance_valid(receiver) or visited.has(receiver) \
				or not receiver.is_inside_tree() or not receiver.is_visible_in_tree() \
				or receiver.get_world_2d() != get_world_2d():
			continue
		visited[receiver] = true
		receiver.refresh_contact()
		if receiver.surface != surface:
			continue
		var reached: bool
		if is_instance_valid(receiver.footprint) and receiver.contact_enabled:
			reached = TileFluidSprayGeometry.reaches_shape(get_world_2d(), receiver.footprint,
				global_position, direction, settings.reach, settings.spread,
				settings.obstacle_mask, receiver.obstacle_body)
		else:
			reached = TileFluidSprayGeometry.reaches(get_world_2d(), receiver.water_position(),
				global_position, direction, settings.reach, settings.spread,
				settings.obstacle_mask, receiver.obstacle_body)
		if reached:
			receiver.add_water(dose)


func _wet_floor(direction: Vector2, dose: float) -> void:
	if not is_instance_valid(surface) or settings == null:
		return
	var simulation: TileFluidGridSimulation = surface.simulation as TileFluidGridSimulation
	if simulation == null:
		return
	var steps: int = maxi(1, ceili(settings.reach / settings.sample_spacing))
	for step: int in range(1, steps + 1):
		var distance: float = minf(step * settings.sample_spacing, settings.reach)
		var width: float = distance * tan(deg_to_rad(settings.spread))
		# Keep a guard sample for float32 rotation and let reaches() decide edge hits.
		var radial := sqrt(maxf(0.0, settings.reach * settings.reach - distance * distance))
		var spacing := settings.sample_spacing
		var reach := settings.reach
		var sides := ceili(width / spacing)
		var limit := mini(sides, ceili(radial / spacing) + 1)
		var side := -limit
		while side <= limit:
			var point: Vector2 = global_position + direction * distance \
				+ direction.orthogonal() * side * settings.sample_spacing
			if TileFluidSprayGeometry.reaches(get_world_2d(), point, global_position, direction,
					settings.reach, settings.spread, settings.obstacle_mask):
				surface._spray_splash(simulation, point, dose, settings)
				# A synchronous listener may make previously unreachable sides eligible.
				if settings == null or not is_instance_valid(surface) or not is_instance_valid(simulation):
					return
				if settings.reach != reach or settings.sample_spacing != spacing:
					if not settings.is_valid():
						return
					limit = sides
			side += 1
