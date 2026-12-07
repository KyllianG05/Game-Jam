extends SceneTree
# Vérifie que les touches Z Q S D, les flèches et Espace déclenchent les bonnes actions.

func _initialize() -> void:
	var ok := 0
	var cas := [
		[KEY_Z, "jump"],
		[KEY_Q, "move_left"],
		[KEY_S, "move_down"],
		[KEY_D, "move_right"],
		[KEY_SPACE, "jump"],
		[KEY_UP, "jump"],
		[KEY_DOWN, "move_down"],
		[KEY_LEFT, "move_left"],
		[KEY_RIGHT, "move_right"],
	]
	for c in cas:
		var ev := InputEventKey.new()
		ev.keycode = c[0]
		ev.pressed = true
		var marche := ev.is_action(c[1])
		print("%s  %s -> %s" % ["OK   " if marche else "ECHEC", OS.get_keycode_string(c[0]), c[1]])
		if marche:
			ok += 1
	print("=== %d / %d touches OK ===" % [ok, cas.size()])
	quit()
