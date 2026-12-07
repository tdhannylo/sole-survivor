extends RefCounted

const FILE_PATH: String = "user://sole_survivor_scores.cfg"
const SECTION: String = "scores"
const KEY: String = "centiseconds"
const MAX_SCORES: int = 5
const RESET_MARKER_PATH: String = "user://sole_survivor_scores_reset_v2.cfg"


static func record_score(centiseconds: int) -> void:
	var scores: Array[int] = _load_scores()
	scores.append(maxi(0, centiseconds))
	scores.sort()
	scores.reverse()
	if scores.size() > MAX_SCORES:
		scores.resize(MAX_SCORES)

	var config := ConfigFile.new()
	config.set_value(SECTION, KEY, scores)
	var error: Error = config.save(FILE_PATH)
	if error != OK:
		push_error("Could not save high scores: %s" % error_string(error))


static func get_top_scores() -> Array[int]:
	return _load_scores()


static func format_time(centiseconds: int) -> String:
	var total_seconds: int = int(centiseconds / 100.0)
	var minutes: int = total_seconds / 60
	var seconds: int = total_seconds % 60
	var hundredths: int = centiseconds % 100
	return "%02d:%02d:%02d" % [minutes, seconds, hundredths]


static func _load_scores() -> Array[int]:
	var config := ConfigFile.new()
	var error: Error = config.load(FILE_PATH)
	if error == ERR_FILE_NOT_FOUND:
		return []
	if error != OK:
		push_error("Could not load high scores: %s" % error_string(error))
		return []

	var stored_scores: Variant = config.get_value(SECTION, KEY, [])
	if typeof(stored_scores) != TYPE_ARRAY:
		push_error("High score data is invalid: expected an array.")
		return []

	var scores: Array[int] = []
	for score in stored_scores:
		if typeof(score) == TYPE_INT and score >= 0:
			scores.append(score)
		else:
			push_warning("Ignoring an invalid high score entry.")
	scores.sort()
	scores.reverse()
	if scores.size() > MAX_SCORES:
		scores.resize(MAX_SCORES)
	return scores


static func reset_scores_once() -> void:
	var marker := ConfigFile.new()
	if marker.load(RESET_MARKER_PATH) == OK:
		return

	var scores_config := ConfigFile.new()
	scores_config.erase_section(SECTION)
	var error: Error = scores_config.save(FILE_PATH)
	if error != OK:
		push_error("Could not reset high scores: %s" % error_string(error))
		return

	marker.set_value("reset", "completed", true)
	error = marker.save(RESET_MARKER_PATH)
	if error != OK:
		push_error("Could not save high score reset marker: %s" % error_string(error))
