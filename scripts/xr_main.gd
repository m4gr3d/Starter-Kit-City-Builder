extends Node3D

@onready var xr_origin: XROrigin3D = $XROrigin3D
@onready var xr_camera_3d: XRCamera3D = $XROrigin3D/XRCamera3D
@onready var debug_volume: MeshInstance3D = $XROrigin3D/DebugVolume
@onready var game_parent: Node3D = $GameParent

var max_volume_dimension = 0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var xr_interface = XRServer.find_interface('OpenXR')
	if xr_interface == null or not xr_interface.is_initialized():
		printerr("Unable to access xr interface...")
		return
	
	var debug_volume_mesh = debug_volume.mesh as BoxMesh
	var debug_volume_size = debug_volume_mesh.size
	max_volume_dimension = debug_volume_size[debug_volume_size.max_axis_index()]
	
	var spatial_container_ext = OpenXRSpatialContainerExtension
	if spatial_container_ext:
		spatial_container_ext.spatial_container_bounds_changed.connect(_on_spatial_container_bounds_changed)

		var bounds_mode = spatial_container_ext.get_spatial_container_state().get_bounds_mode()
		var spatial_container_bounds = spatial_container_ext.get_spatial_container_bounds()
		_update_scale(bounds_mode, spatial_container_bounds)
	else:
		printerr("Unable to access spatial container extension")


# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _physics_process(_delta: float) -> void:
#	_update_xr_camera_far()


func _on_spatial_container_bounds_changed(_spatial_container_rid: RID, _infinite_bounds: bool, bounds_mode: OpenXRSpatialContainerState.BoundsMode, updated_bounds: Vector3):
	_update_scale(bounds_mode, updated_bounds)


func _update_scale(bounds_mode: OpenXRSpatialContainerState.BoundsMode, updated_bounds: Vector3):
	var updated_scale = _get_spatial_container_scale(bounds_mode, updated_bounds)
	_update_xr_origin_world_scale(updated_scale)


func _get_spatial_container_scale(bounds_mode: OpenXRSpatialContainerState.BoundsMode, spatial_container_bounds: Vector3) -> Vector3:
	if bounds_mode == OpenXRSpatialContainerState.BOUNDS_MODE_IMMERSIVE:
		return Vector3.ONE

	var debug_volume_mesh = debug_volume.mesh as BoxMesh
	var ratio_vector = spatial_container_bounds / debug_volume_mesh.size
	var min_ratio = ratio_vector[ratio_vector.min_axis_index()]
	var game_parent_scale = Vector3(min_ratio, min_ratio, min_ratio)
	return game_parent_scale


func _update_xr_origin_world_scale(new_scale: Vector3) -> void:
	var inverse_scale = new_scale.inverse()
	xr_origin.world_scale = inverse_scale.x


func _update_xr_camera_far() -> void:
	if not xr_camera_3d:
		return
	
	var camera_game_distance = xr_camera_3d.position.distance_to(game_parent.position)
	xr_camera_3d.far = max_volume_dimension + camera_game_distance
