class_name DemoTimeline
extends RefCounted

const PATH := "res://fixtures/demo/timeline.json"
const TAXILANE := "taxilane-demo"

var rounds: Array[Dictionary] = []
var _runner := DemoRunner.new()
var _memory := ReadingMemory.new()


static func load_default() -> DemoTimeline:
	var timeline := DemoTimeline.new()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if parsed is Dictionary and parsed.get("rounds") is Array:
		for entry in parsed["rounds"]:
			if entry is Dictionary:
				timeline.rounds.append({"seconds": float(entry.get("seconds", 10)), "folder": str(entry.get("folder", ""))})
	return timeline


func model_at(index: int) -> AirfieldModel:
	_runner.folder = rounds[index % rounds.size()]["folder"]
	return _memory.remember(FeedRound.run_round(_runner, TAXILANE))


func seconds_at(index: int) -> float:
	return rounds[index % rounds.size()]["seconds"]
