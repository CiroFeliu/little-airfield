extends Suite


func _hits() -> Array[Dictionary]:
	return [
		{"rect": Rect2(0, 0, 48, 32), "key": "plane"},
		{"rect": Rect2(40, 20, 16, 32), "key": "mechanic"},
	]


func test_a_click_on_a_plane_picks_its_worktree() -> void:
	assert_eq(Airfield.pick(_hits(), Vector2(10, 10)), "plane")


func test_the_one_drawn_last_wins_where_they_overlap() -> void:
	assert_eq(Airfield.pick(_hits(), Vector2(44, 25)), "mechanic")


func test_a_click_on_empty_ground_picks_nothing() -> void:
	assert_eq(Airfield.pick(_hits(), Vector2(200, 200)), "")


func test_a_click_on_a_see_through_part_of_a_sprite_goes_to_what_is_behind() -> void:
	var hits: Array[Dictionary] = [
		{"rect": Rect2(0, 0, 48, 32), "key": "behind"},
		{"rect": Rect2(0, 0, 48, 32), "key": "front", "opaque": func(_point: Vector2) -> bool: return false},
	]
	assert_eq(Airfield.pick(hits, Vector2(10, 10)), "behind")
