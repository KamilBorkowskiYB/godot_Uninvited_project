extends Node2D

@onready var scopeRaycast = $scopeRaycast
@onready var scopeLine = $scopeRaycast/RedScope
@onready var bullet_trail = load("res://characters/player/misc/shot_trail.tscn")
var aim_speed: float = 4.0
var current_dir: Vector2 = Vector2.RIGHT
var max_range: float = 3500.0
var shoot_timer: Timer
var shoot_interval: float = 3.0


func _ready():
	scopeLine.default_color = Color.RED
	scopeLine.width = 2.0
	scopeLine.points = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
	
	var player: CharacterBody2D = get_tree().get_first_node_in_group("player")
	if player:
		var to_player: Vector2 = scopeRaycast.to_local(player.global_position)
		if to_player.length_squared() > 0.0001:
			current_dir = to_player.normalized()
	
	
	shoot_timer = Timer.new()
	shoot_timer.wait_time = shoot_interval
	shoot_timer.autostart = true
	shoot_timer.timeout.connect(shoot)
	add_child(shoot_timer)


func _process(delta):
	var player: CharacterBody2D = get_tree().get_first_node_in_group("player") # niech ma prio na enemies
	if player:
		var to_player: Vector2 = scopeRaycast.to_local(player.global_position)
		if to_player.length_squared() > 0.0001:
			var desired_dir: Vector2 = to_player.normalized()
			var weight: float = clampf(aim_speed * delta, 0.0, 1.0)
			current_dir = current_dir.lerp(desired_dir, weight).normalized()
		
		#if seen (check with viewRaycast)
		scopeRaycast.target_position = current_dir * max_range
		#else
		#	zapisz ostatnie widziane scopeRaycast.target_position i ustaw na losowe w okolicy co kilka sekund
		scopeRaycast.force_raycast_update()
		
		var end_global: Vector2 = (
			scopeRaycast.get_collision_point()
			if scopeRaycast.is_colliding()
			else scopeRaycast.to_global(scopeRaycast.target_position)
		)
		
		scopeLine.set_point_position(0, Vector2.ZERO)
		scopeLine.set_point_position(1, scopeLine.to_local(end_global))


func shoot():
	#later deal damage 
	
	var camera = get_parent().get_parent().get_node("PlayerCamera")
	camera.start_shake(10, 0.2) 
	
	var start_global: Vector2 = scopeLine.to_global(scopeLine.get_point_position(0))
	var end_global: Vector2 = scopeLine.to_global(scopeLine.get_point_position(1))
	bullet_trail_write(start_global, end_global)


func bullet_trail_write(start_point, end_point):
	var shot_trail = bullet_trail.instantiate()
	
	var level = get_parent()
	shot_trail.add_point(shot_trail.to_local(start_point))
	shot_trail.add_point(shot_trail.to_local(end_point))
	level.add_child(shot_trail)
