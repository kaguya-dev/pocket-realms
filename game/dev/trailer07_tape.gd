extends Node
## Development only: films what the game itself shows, as it is, for the trailer. Needs --fixed-fps 60.
var folder := ""
var busy := false
var to := "1920:1080"

func roll(shot: String, seconds: float) -> void:
	busy = true
	var size := get_window().size
	var pipe := OS.execute_with_pipe("ffmpeg", ["-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % [size.x, size.y], "-r", "60", "-i", "-",
		"-vf", "scale=%s:flags=lanczos" % to, "-c:v", "libx264", "-threads", "3", "-preset", "ultrafast", "-qp", "8", "-g", "1", "-pix_fmt", "yuv444p", folder.path_join(shot + ".mkv")])
	var tape: FileAccess = pipe.stdio
	for i in roundi(seconds * 60.0):
		await RenderingServer.frame_post_draw
		var picture := get_viewport().get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		tape.store_buffer(picture.get_data())
	tape.close()
	while OS.is_process_running(pipe.pid): OS.delay_msec(5)
	print("SHOT %s %d frames" % [shot, roundi(seconds * 60.0)])
	busy = false
