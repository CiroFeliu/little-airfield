class_name WorktreeModel
extends RefCounted

const UNKNOWN_CHANGES := -1
const NOT_WAITING := -1
const NO_UPSTREAM := -1

var path: String = ""
var branch: String = ""
var is_main: bool = false
var folder_missing: bool = false
var problem: String = ""
var uncommitted_changes: int = UNKNOWN_CHANGES
var merged: bool = false
var head: String = ""
var commits_to_push: int = NO_UPSTREAM
var build_running: int = 0
var build_waiting: int = NOT_WAITING
var agents: Array[AgentModel] = []
