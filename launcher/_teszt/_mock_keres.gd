extends "res://scripts/launcher.gd"

# Mint a _mock.gd, de csak a legalsó HTTP-réteget (_acc_keres) cseréli le: így a valódi _acc_call fut,
# a token megújításával együtt (lejárat előtti megújítás, 401 után egy megújítás és újrapróbálás).

var valaszok: Array = []
var hivasok: Array = []
var varatlan: Array[String] = []

func _acc_keres(method: int, path: String, body: Variant = null, token: String = "") -> Array:
	hivasok.append({"method": method, "path": path, "body": body, "token": token})
	await get_tree().process_frame
	for i in valaszok.size():
		var v: Array = valaszok[i]
		if path.contains(str(v[0])):
			valaszok.remove_at(i)
			return [int(v[1]), v[2]]
	varatlan.append(path)
	return [0, {}]

func check_latest() -> void:
	pass

func _sweep_versions() -> void:
	pass

func _fetch_news() -> void:
	pass

func hivott(resz: String) -> int:
	var n := 0
	for h: Dictionary in hivasok:
		if str(h["path"]).contains(resz): n += 1
	return n
