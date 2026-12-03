extends Node2D

@onready var viewRaycast = $viewRaycast
@onready var SubviewRaycast1 = $viewRaycast/SubviewRaycast
@onready var SubviewRaycast2 = $viewRaycast/SubviewRaycast2
@onready var scopeRaycast = $scopeRaycast
@onready var scopeLine = $scopeRaycast/RedScope
@onready var bullet_trail = load("res://characters/player/misc/shot_trail.tscn")
var aim_speed: float = 4.0
var current_dir: Vector2 = Vector2.RIGHT
var cover_dir: Vector2 = Vector2.RIGHT
var has_cover_dir: bool = false
var max_range: float = 3500.0
var shoot_timer: Timer
var shoot_interval: float = 3.0
var player_radius = 40.0
var player_seen = false
var player_went_after_cover = true

func _ready():
	scopeLine.default_color = Color.RED
	scopeLine.width = 2.0
	scopeLine.points = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
	
	shoot_timer = Timer.new()
	shoot_timer.wait_time = shoot_interval
	shoot_timer.autostart = true #shouldn't be autostarted, but called in proces if seen, timer should be only for cooldown
	shoot_timer.timeout.connect(shoot)
	add_child(shoot_timer)

func _process(delta):
	var player: CharacterBody2D = get_tree().get_first_node_in_group("player") # niech ma prio na enemies
	if player:
		var to_player_global: Vector2 = player.global_position - viewRaycast.global_position
		var weight: float = clampf(aim_speed * delta, 0.0, 1.0)
		if to_player_global.length_squared() > 0.0001:#ustawienie sub Raycastow na boki gracza
			var dir: Vector2 = to_player_global.normalized()
			var perp: Vector2 = Vector2(-dir.y, dir.x) #prostopadla do celownika celujacego w gracza
			var edge1_global: Vector2 = player.global_position + perp * player_radius
			var edge2_global: Vector2 = player.global_position - perp * player_radius
			
			viewRaycast.target_position = viewRaycast.to_local(player.global_position)
			SubviewRaycast1.target_position = SubviewRaycast1.to_local(edge1_global)
			SubviewRaycast2.target_position = SubviewRaycast2.to_local(edge2_global)
		
		viewRaycast.force_raycast_update()
		SubviewRaycast1.force_raycast_update()
		SubviewRaycast2.force_raycast_update()
		
		var colliding_view_ray_cast = return_colliding_view_ray_cast()
		
		if colliding_view_ray_cast:
			has_cover_dir = false
			var to_aim: Vector2 = scopeRaycast.to_local(colliding_view_ray_cast.get_collision_point())
			var desired_dir: Vector2 = to_aim.normalized()
			current_dir = current_dir.lerp(desired_dir, weight).normalized()
			#call shoot but with 3s cooldown after shot
		else:
			if !player_went_after_cover:
				var run_dir: Vector2 = (player.velocity.normalized() if player.velocity.length_squared() > 0.0001 else Vector2.ZERO)
				var cover_target_global: Vector2 = player.global_position + run_dir * 200.0#200 for look ahead when player duck under cover
				var desired_local: Vector2 = scopeRaycast.to_local(cover_target_global)
				cover_dir = desired_local.normalized()
				has_cover_dir = true
				player_went_after_cover = true
			
			if has_cover_dir:
				current_dir = current_dir.lerp(cover_dir, weight).normalized()
			
		scopeRaycast.target_position = current_dir * max_range
		scopeRaycast.force_raycast_update()
		var end_global: Vector2 = (
			scopeRaycast.get_collision_point()
			if scopeRaycast.is_colliding()
			else scopeRaycast.to_global(scopeRaycast.target_position)
		)
		
		scopeLine.set_point_position(0, Vector2.ZERO)
		scopeLine.set_point_position(1, scopeLine.to_local(end_global))


func shoot(): #probuje strzelic co 3 sekundy zamiast, gdy ma go w linii wzroku i miec 3s cooldown'u na kolejny strzal
	if return_colliding_view_ray_cast() == null:
		return
	#later deal damage 
	var camera = get_parent().get_parent().get_node("PlayerCamera")
	camera.start_shake(10, 0.2) 
	
	var start_global: Vector2 = scopeLine.to_global(scopeLine.get_point_position(0))
	var end_global: Vector2 = scopeLine.to_global(scopeLine.get_point_position(1))
	bullet_trail_write(start_global, end_global)


func return_colliding_view_ray_cast():
	var col1 = viewRaycast.get_collider()
	var col2 = SubviewRaycast1.get_collider()
	var col3 = SubviewRaycast2.get_collider()
	player_seen = true
	if col1 and col1.is_in_group("player"):
		player_went_after_cover = false
		return viewRaycast
	elif col2 and col2.is_in_group("player"):
		player_went_after_cover = false
		return SubviewRaycast1
	elif col3 and col3.is_in_group("player"):
		player_went_after_cover = false
		return SubviewRaycast2
	player_seen = false
	return null


func bullet_trail_write(start_point, end_point):
	var shot_trail = bullet_trail.instantiate()
	
	var level = get_parent()
	shot_trail.add_point(shot_trail.to_local(start_point))
	shot_trail.add_point(shot_trail.to_local(end_point))
	level.add_child(shot_trail)
