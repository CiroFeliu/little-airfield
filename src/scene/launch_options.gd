class_name LaunchOptions
extends RefCounted

const DEFAULT_CAPTURE_AFTER := 3.0

var demo: bool = false
var capture_path: String = ""
var capture_after: float = DEFAULT_CAPTURE_AFTER
var error: String = ""


static func parse(arguments: PackedStringArray, working_dir: String = OS.get_environment("PWD")) -> LaunchOptions:
	var options := LaunchOptions.new()
	var index := 0
	while index < arguments.size():
		var argument := arguments[index]
		match argument:
			"--demo":
				options.demo = true
			"--capture", "--capture-after":
				if index + 1 >= arguments.size():
					options.error = "%s needs a value" % argument
					return options
				index += 1
				if argument == "--capture":
					options.capture_path = _absolute(arguments[index], working_dir)
				elif arguments[index].is_valid_float() and arguments[index].to_float() >= 0.0:
					options.capture_after = arguments[index].to_float()
				else:
					options.error = "--capture-after needs a number of seconds"
					return options
			_:
				options.error = "Unknown option: %s" % argument
				return options
		index += 1
	if options.capture_path != "" and not options.demo:
		options.error = "Captures need --demo, so live data never ends up in an image"
	return options


static func _absolute(path: String, working_dir: String) -> String:
	if path.is_absolute_path() or working_dir == "":
		return path
	return working_dir.path_join(path)
