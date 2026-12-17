class_name AgentModel
extends RefCounted

enum State { WORKING, BLOCKED, DONE, IDLE, UNKNOWN }

var name: String = ""
var state: State = State.UNKNOWN


static func state_from(value: Variant) -> State:
	match value:
		"working":
			return State.WORKING
		"blocked":
			return State.BLOCKED
		"done":
			return State.DONE
		"idle":
			return State.IDLE
	return State.UNKNOWN
