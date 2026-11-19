extends RefCounted
## Isola os autoloads antes de _ready, inclusive ao executar um teste diretamente.
static func is_test_run() -> bool:
	if OS.get_environment("ECOCITY_TEST_MODE") == "1":
		return true
	var args := OS.get_cmdline_args()
	for i in range(args.size() - 1):
		if args[i] in ["-s", "--script"]:
			var path := args[i + 1].replace("\\", "/")
			return path.begins_with("tests/") or "/tests/" in path
	return false

static func unique_path(kind: String, extension: String) -> String:
	return "user://test_%s_%d_%d%s" % [kind, OS.get_process_id(), Time.get_ticks_usec(), extension]
