extends Node
## In-scene test runner wrapper when launching tests/TestSuite.tscn inside Godot Editor.


func _ready() -> void:
	print("=== Runway City In-Editor Test Suite ===")
	var checks: Array = [
		DataManager.industries.size() == 13,
		DataManager.goods.size() >= 15,
		DataManager.districts.size() == 10,
		DataManager.chapters.size() == 10,
		DataManager.business_rules.size() >= 10,
	]
	var ok: bool = true
	for c in checks:
		if not c:
			ok = false
	print("Data Integrity Check: ", "PASS" if ok else "FAIL")
