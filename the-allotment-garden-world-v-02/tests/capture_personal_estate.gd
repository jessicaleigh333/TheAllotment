extends SceneTree
## Reproducible rendered evidence. Run with an isolated XDG_DATA_HOME.
func _initialize() -> void: call_deferred("capture")
func capture() -> void:
 root.size = Vector2i(1280,720)
 var world = load("res://estate.tscn").instantiate()
 root.add_child(world)
 await process_frame
 assert(world.estate.readable,world.estate.last_error)
 world.estate_panel.close()
 world.set_walking_mode(false)
 world.garden_lighting.set_night_amount(0)
 world.focus = Vector3.ZERO
 world.distance = 390
 world.pitch = 1.05
 world._update_camera()
 await create_timer(2).timeout
 await RenderingServer.frame_post_draw
 _save("estate-preserved-world.png")
 assert(world.estate.select_starting("Garden_05"))
 assert(world.estate.grant_test_runes(100))
 assert(world.estate.acquire("Garden_06"))
 assert(world.set_estate_boundary(5,true))
 world.estate_panel.open()
 await create_timer(.5).timeout
 await RenderingServer.frame_post_draw
 _save("estate-land-and-boundaries.png")
 world.estate_panel.close()
 var placement = world.market_garden
 for scope in ["garden_05","garden_06"]:
  assert(placement.begin("basil",scope))
  assert(placement.place_at(Vector2(0,60)))
  placement.finish()
  assert(placement.begin("roman_plinth",scope))
  assert(placement.place_at(Vector2(4,65)))
  placement.finish()
 world.explore_estate_garden(5)
 world.focus = world.get_node("Garden_05").to_global(Vector3(15,.1,65))
 world.distance = 160
 world._update_camera()
 await create_timer(1).timeout
 await RenderingServer.frame_post_draw
 _save("estate-two-owned-gardens.png")
 world.free()
 quit()
func _save(name: String) -> void:
 var path := ProjectSettings.globalize_path("res://../docs/screenshots/personal-estate/"+name)
 DirAccess.make_dir_recursive_absolute(path.get_base_dir())
 assert(root.get_texture().get_image().save_png(path) == OK)
 print("CAPTURE "+name)
