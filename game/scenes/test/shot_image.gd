extends RefCounted
## The picture on the screen, or a blank one when there is no screen: a probe run headless to be measured
## (tools/stage_watch.py) must not stop at the first picture it cannot take.


static func of(vp: Viewport) -> Image:
	var img := vp.get_texture().get_image() if DisplayServer.get_name() != "headless" else null
	return img if img != null else Image.create_empty(16, 9, false, Image.FORMAT_RGB8)


## When the picture is on the screen; with no screen it never is, so the next frame.
static func drawn() -> Signal:
	return RenderingServer.frame_post_draw if DisplayServer.get_name() != "headless" else (Engine.get_main_loop() as SceneTree).process_frame
