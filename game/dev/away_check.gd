extends Node
## Development only: a phone looks at another app for 35 seconds and comes back to the same party.
## Run twice at once, headless, with the same --port: once with --role=host, once with --role=guest.
## With --rude the guest says nothing first; then the party must lose it.

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	await get_tree().process_frame
	get_tree().current_scene = null
	if "--role=host" in args:
		Net.host()
		await wait(46.0)
		print("HOST players=%d" % Net.players.size())
	else:
		await wait(3.0)
		Net.join("127.0.0.1")
		await wait(2.0)
		if not "--rude" in args:
			Net.notification(NOTIFICATION_APPLICATION_PAUSED)
		OS.delay_msec(35000)
		Net.notification(NOTIFICATION_APPLICATION_RESUMED)
		await wait(2.0)
		print("GUEST still connected=%s players=%d" % [Net.active, Net.players.size()])
		await wait(8.0)
	get_tree().quit()

func wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout
