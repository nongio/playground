extends ToonScene
## Dev scene (open dev_lineup.tscn): characters side by side for close-up checks.
func _build() -> void:
	zoom = 3.6
	cam_offset = Vector3(1.0, 0.2, 0)
	make_environment(Color("334455"), Vector3(-50, 30, 0))
	Mat.box(self, Vector3(14, 0.2, 10), Vector3(0, -0.1, 0), Color("667788"))
	var specs := [
		{"hair_style": Character.Hair.WILD, "idle": Character.Idle.RELAXED},
		{"hair_style": Character.Hair.LONG, "female": true, "hair": Color("f2c85a"), "eye_color": Color("2a6aa8"),
			"suit": Color("c8283c"), "vest": Color("f2eee6"), "vest_pad": Color("c8283c"), "gloves": Color("f2eee6"), "boots": Color("f2eee6"), "height": 2.95},
	]
	var x := -0.9
	for sp in specs:
		var c := Character.new()
		for k in sp:
			c.set(k, sp[k])
		c.position = Vector3(x, 0, 0)
		c.rotation.y = deg_to_rad(40)
		add_child(c)
		x += 1.8
	var v := VrmCharacter.new()
	x = 0.0
	v.vrm_path = "res://characters/test/Godette_vrm_v4.vrm"
	v.height = 2.9
	v.position = Vector3(x, 0, 0)
	v.rotation.y = deg_to_rad(40)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vrm-idle="):
			v.idle = int(a.trim_prefix("--vrm-idle="))
	add_child(v)
	add_child(player)
	player.visible = false
	player.position = Vector3(0, 0, 0)

