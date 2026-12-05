extends SceneTree
## Renders student and team portraits to PNGs for the trailer. Run by scripts/assets.sh.

const W := 600
const H := 720

func _initialize() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	root.transparent_bg = true
	pass
	var jobs: Array = []
	for i in 10:
		jobs.append(["student_%d" % i, PortraitGen.roll(7000 + i * 37), ["neutral", "happy", "annoyed", "nervous", "surprised", "delighted"][i % 6]])
	for member: Dictionary in PortraitGen.data()["team"]:
		jobs.append(["team_" + String(member["name"]).to_lower(), member, "happy"])
	for job: Array in jobs:
		var p: Portrait = load("res://scenes/portrait/portrait.tscn").instantiate()
		p.set_anchors_preset(Control.PRESET_TOP_LEFT)
		root.add_child(p)
		p.position = Vector2.ZERO
		p.size = Vector2(W, H)
		p.apply(job[1])
		p.set_expression(job[2])
		for f in 4:
			await process_frame
		root.get_texture().get_image().get_region(Rect2i(0, 0, W, H)).save_png(out + "/" + job[0] + ".png")
		p.queue_free()
		await process_frame
	quit()
