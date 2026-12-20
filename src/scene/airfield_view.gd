class_name AirfieldView
extends RefCounted

enum PlaneState { PARKED, PANELS_OPEN, ON_RUNWAY, HOLDING, TAKING_OFF, DEPARTED }
enum Look { WORKING, WAITING, RESTING }


class StandView:
	extends RefCounted
	var key: String = ""
	var label: String = ""
	var is_main: bool = false
	var plane: PlaneState = PlaneState.PARKED
	var holding_position: int = -1
	var mechanics: Array[Look] = []
	var warning: bool = false
	var first_seen: bool = false
	var was_parked: bool = false
	var pushed_head: String = ""


class HangarView:
	extends RefCounted
	var project: String = ""
	var name: String = ""
	var closed: bool = false
	var stale: bool = false
	var reason: String = ""
	var stands: Array[StandView] = []
	var parked: Array[StandView] = []
	var pushed: Array[StandView] = []
	var stored: int = 0


class ShedView:
	extends RefCounted
	var name: String = ""
	var parked: int = 0


var tower_sign: String = ""
var hangars: Array[HangarView] = []
var sheds: Array[ShedView] = []
var holding: Array[StandView] = []
var runway: Array[StandView] = []


func all_stands() -> Array[StandView]:
	var stands: Array[StandView] = []
	for hangar in hangars:
		stands.append_array(hangar.stands)
		stands.append_array(hangar.parked)
	return stands
