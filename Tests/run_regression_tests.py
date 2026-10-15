from pathlib import Path
import subprocess
project = Path(__file__).resolve().parents[1]
out = Path("/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs")
godot = "/Users/jamshedrashid/Downloads/Godot.app/Contents/MacOS/Godot"
names = ["delivery", "boat_shop", "inspector", "map_camera", "desktop_controls", "selection", "continuous_world", "production_roads", "tree_placement", "full_plan", "recipe_safety", "condiments", "solo_player", "six_role", "world_isolation", "valley_economy", "valley_solo_test", "storage", "removal", "content_extension", "effects_ui", "shade_height", "road_connections", "livestock_water", "settings"]
failed = []
names.append("starter_village")
names.append("selection_cards")
names.append("main_menu")
names.append("construction")
names.append("opening_guide")
names.append("road_construction")
names.append("dairy_logistics")
names.append("continuous_jobs")
names.append("day_night")
names.append("new_plants")
names.append("tea_dairy")
names.append("performance_motion")
names.append("bakery_menu")
names.append("cafe")
names.append("specialty_plants")
names.append("candy_shop")
names.append("cake_shop")
names.append("chocolate_shop")
names.append("active_removal")
names.append("village_expansion")
names.append("universal_proximity")
names.extend(["production_supply", "building_transform", "building_actions", "windmill", "storage_routes"])
for name in names:
 log = out / ("regression-" + name + ".log")
 timeout = 120 if name == "full_plan" else 60
 with log.open("w") as stream:
  try:
   result = subprocess.run([godot, "--headless", "--path", str(project), "--script", "res://Tests/" + name + "_integration.gd"], stdout=stream, stderr=subprocess.STDOUT, timeout=timeout)
  except subprocess.TimeoutExpired:
   result = None
   stream.write("\nTIMEOUT: suite exceeded " + str(timeout) + " seconds\n")
 text = log.read_text()
 good = result is not None and result.returncode == 0 and "RESULT:" in text and "0 failures" in text and "SCRIPT ERROR" not in text and "FAIL:" not in text
 print(name + ": " + ("PASS" if good else "FAIL"), flush=True)
 if not good: failed.append(name)
print("REGRESSION RESULT: " + str(len(failed)) + " failures", flush=True)
raise SystemExit(1 if failed else 0)
