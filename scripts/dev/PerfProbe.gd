extends Node

# Teljesítménymérés (fejlesztői):  godot --path . -- --skip-menu --perf
# Másodpercenként kiírja a képkockaidő összetevőit és a rajzolás terhét,
# hogy látsszon, a processzor (szkriptek) vagy a videókártya (rajz) a szűk keresztmetszet.

var _t := 0.0
var _n := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# -- --perfki=Wildlife,Scars : ezeket a csomópontokat (név szerint)
	# 4 mp után leállítja és elrejti, hogy látsszon, mennyibe kerülnek.
	for a in OS.get_cmdline_user_args():
		# -- --perfnovsync : függőleges szinkron nélkül (a valódi képkockaidőhöz;
		# szinkronnal a 60 Hz-es képernyőn 16,7 ms fölött rögtön 30 FPS lesz).
		if a == "--perfnovsync":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		# -- --perfkep=C:/ut/kep.png : 8 mp után képernyőkép (a látvány ellenőrzéséhez).
		if a.begins_with("--perfkep="):
			var ut := a.substr(10)
			get_tree().create_timer(8.0).timeout.connect(func() -> void:
				get_viewport().get_texture().get_image().save_png(ut)
				print("PERF kép: ", ut))
		if a.begins_with("--perfki="):
			var nevek := a.substr(9).split(",")
			get_tree().create_timer(4.0).timeout.connect(func() -> void:
				for nev in nevek:
					var n := get_tree().root.find_child(nev, true, false)
					if n == null:
						# Név nélküli csomópont: a szkriptje fájlneve alapján.
						for c in get_tree().root.find_children("*", "", true, false):
							var s: Script = c.get_script()
							if s != null and s.resource_path.get_file().get_basename() == nev:
								n = c
								break
					if n == null:
						print("PERF nincs ilyen: ", nev); continue
					n.set_process(false)
					n.set_physics_process(false)
					if n is CanvasItem: (n as CanvasItem).visible = false
					print("PERF leállítva: ", n.get_path()))
		if a == "--perffa":
			get_tree().create_timer(4.0).timeout.connect(func() -> void:
				var db := 0
				for r in get_tree().get_nodes_in_group("resources"):
					r.set_process(false); (r as CanvasItem).visible = false; db += 1
				print("PERF lelőhelyek elrejtve: ", db))
		if a == "--perfegyseg":
			get_tree().create_timer(4.0).timeout.connect(func() -> void:
				var db := 0
				for r in get_tree().get_nodes_in_group("units"):
					(r as CanvasItem).visible = false; db += 1
				print("PERF egységek elrejtve: ", db))
		if a == "--perfepulet":
			get_tree().create_timer(4.0).timeout.connect(func() -> void:
				var db := 0
				for r in get_tree().get_nodes_in_group("buildings"):
					r.set_process(false); (r as CanvasItem).visible = false; db += 1
				print("PERF épületek elrejtve: ", db))
	# Csomópontok listája (melyik mennyit rajzol): -- --perffa stb. mellé
	get_tree().create_timer(3.0).timeout.connect(func() -> void:
		var m := get_tree().get_first_node_in_group("main")
		if m == null: return
		for c in m.get_children():
			print("PERF gyerek: ", c.name, " (", c.get_class(), ") gyerekek=", c.get_child_count()))

func _process(delta: float) -> void:
	_t += delta
	_n += 1
	if _t < 1.0: return
	var P := Performance
	print("PERF fps=%d proc=%.1fms phys=%.1fms nav=%.1f draw=%d obj=%d prim=%d nodes=%d orphan=%d vmem=%dMB tex=%dMB" % [
		_n,
		P.get_monitor(P.TIME_PROCESS) * 1000.0,
		P.get_monitor(P.TIME_PHYSICS_PROCESS) * 1000.0,
		P.get_monitor(P.TIME_NAVIGATION_PROCESS) * 1000.0,
		int(P.get_monitor(P.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(P.get_monitor(P.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		int(P.get_monitor(P.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		int(P.get_monitor(P.OBJECT_NODE_COUNT)),
		int(P.get_monitor(P.OBJECT_ORPHAN_NODE_COUNT)),
		int(P.get_monitor(P.RENDER_VIDEO_MEM_USED) / 1048576.0),
		int(P.get_monitor(P.RENDER_TEXTURE_MEM_USED) / 1048576.0),
	])
	_t = 0.0
	_n = 0
