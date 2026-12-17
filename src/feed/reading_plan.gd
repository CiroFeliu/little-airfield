class_name ReadingPlan
extends RefCounted

enum WindowState { FRONT, BACKGROUND, MINIMISED }

const LIST := "list"
const STATUS := "status"
const NOTHING := "nothing"

var active_front_msec := 15000
var active_background_msec := 30000
var quiet_front_msec := 120000
var quiet_background_msec := 300000
var list_msec := 300000


static func scaled(factor: float) -> ReadingPlan:
	var plan := ReadingPlan.new()
	plan.active_front_msec = int(plan.active_front_msec * factor)
	plan.active_background_msec = int(plan.active_background_msec * factor)
	plan.quiet_front_msec = int(plan.quiet_front_msec * factor)
	plan.quiet_background_msec = int(plan.quiet_background_msec * factor)
	plan.list_msec = int(plan.list_msec * factor)
	return plan


func pace_msec(active: bool, window: WindowState) -> int:
	if active:
		return active_front_msec if window == WindowState.FRONT else active_background_msec
	return quiet_front_msec if window == WindowState.FRONT else quiet_background_msec


func next(list: Dictionary, projects: Array[Dictionary], window: WindowState, now_msec: int) -> Dictionary:
	if window == WindowState.MINIMISED:
		return {"command": NOTHING}
	var best := {"command": NOTHING}
	var best_overdue := -1
	var list_pace := pace_msec(true, window) if list["failed"] else list_msec
	var list_overdue := _overdue(list["checked_at"], list_pace, now_msec)
	if list_overdue >= 0:
		best = {"command": LIST}
		best_overdue = list_overdue
	if list["failed"]:
		return best
	for project in projects:
		var overdue := _overdue(project["checked_at"], pace_msec(project["active"], window), now_msec)
		if overdue > best_overdue:
			best = {"command": STATUS, "id": project["id"]}
			best_overdue = overdue
	return best


static func _overdue(checked_at: int, pace: int, now_msec: int) -> int:
	if checked_at < 0:
		return 1 << 40
	return now_msec - checked_at - pace
