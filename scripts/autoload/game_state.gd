extends Node
## 全局游戏状态（轻量）：目标提示、标记、对话计数

signal objective_changed(text: String)

var flags: Dictionary = {}
var objective: String = ""
var talk_count: Dictionary = {}


func set_objective(text: String) -> void:
	objective = text
	objective_changed.emit(text)


func set_flag(key: String, value: Variant = true) -> void:
	flags[key] = value


func get_flag(key: String, default_value: Variant = false) -> Variant:
	return flags.get(key, default_value)


func add_talk(npc_id: String) -> int:
	talk_count[npc_id] = int(talk_count.get(npc_id, 0)) + 1
	return talk_count[npc_id]


func talked(npc_id: String) -> bool:
	return int(talk_count.get(npc_id, 0)) > 0


func reset() -> void:
	flags.clear()
	talk_count.clear()
	objective = ""
