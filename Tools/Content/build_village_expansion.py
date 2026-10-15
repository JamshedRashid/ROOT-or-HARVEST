from pathlib import Path
import json, re
P=Path(__file__).resolve().parents[2]
def put(path,text):
 f=P/path; f.parent.mkdir(parents=True,exist_ok=True); f.write_text(text)
# Screenshot prices and timers take priority over mode-dependent online rules.
CROPS=[
 ('cotton_field','Cotton Field','cotton','Cotton',720,250,0,'field'),
 ('pumpkin_patch','Pumpkin Patch','pumpkins','Pumpkins',5400,250,3,'field'),
 ('banana_tree','Banana Tree','bananas','Bananas',1440,750,1,'tree'),
 ('blueberry_field','Blueberry Field','blueberries','Blueberries',2160,900,0,'field'),
 ('mushroom_farm','Mushroom Farm','mushrooms','Mushrooms',1080,1000,0,'field'),
 ('strawberry_field','Strawberry Field','strawberries','Strawberries',1080,1000,3,'field'),
 ('garlic_farm','Garlic Farm','garlic','Garlic',1440,1200,0,'field'),
 ('soybeans_farm','Soybeans Farm','soybeans','Soybeans',1440,1200,0,'field'),
 ('vanilla_field','Vanilla Bean Field','vanilla_beans','Vanilla Beans',1080,1250,0,'vine'),
 ('apple_tree','Apple Tree','apples','Apples',12960,1500,0,'tree'),
 ('lettuce_field','Lettuce Field','lettuce','Lettuce',15120,1500,0,'field'),
 ('chardonnay_vines','Chardonnay Vines','chardonnay_grapes','Chardonnay Grapes',12960,1500,0,'vine'),
 ('cabernet_vines','Cabernet Vines','cabernet_grapes','Cabernet Grapes',15120,3500,0,'vine'),
 ('pinot_noir_vines','Pinot Noir Vines','pinot_noir_grapes','Pinot Noir Grapes',16200,5000,0,'vine'),
 ('meadow','Meadow','animal_feed','Animal Feed',1620,500,0,'field'),
 ('clover_field','Clover Field','nectar','Nectar',1800,3500,0,'field'),
 ('clay_field','Clay Field','clay_lump','Clay Lump',720,10000,0,'field'),
 ('bamboo_shoot_patch','Bamboo Shoot Patch','bamboo_shoots','Bamboo Shoots',8640,1500,0,'field')]
# New support recipes are explicit AGRI-ROOTS adaptations of the reference chains.
RECIPES={
 'turkey_meat':({'animal_feed':8,'wood':1,'well_water':1},{'turkey_meat':1},3240),
 'wool':({'animal_feed':8,'wood':1,'well_water':1},{'wool':1},2160),
 'honey':({'nectar':3,'ceramic_bowl':1,'lumber':1},{'honey':1},2160),
 'honeycomb':({'nectar':3,'ceramic_bowl':1,'lumber':1},{'honeycomb':1},4320),
 'wax':({'nectar':3,'ceramic_bowl':1,'lumber':1},{'wax':1},2160),
 'baguette':({'dough':2,'butter':2,'wood':2},{'baguette':1},2160),
 'lumber':({'wood':5},{'lumber':1},10),
 'ceramic_bowl':({'clay_lump':2,'well_water':1,'wood':1},{'ceramic_bowl':1},60),
 'irrigation_water':({},{'irrigation_water':1},540),
 'cowpost':({'animal_feed':4,'irrigation_water':1},{'cowpost':1},4320)}
BUILDINGS=[
 # id,name,category,price,wood,recipes,storage,slots,worker role,vehicle
 ('turkey_ranch','Turkey Ranch','Livestock',15000,5,['turkey_meat'],'none',0,'dairy',''),
 ('sheep_pen','Sheep Pen','Livestock',20000,3,['wool'],'none',0,'dairy',''),
 ('beehive','Beehive','Livestock',25000,1,['honey','honeycomb','wax'],'none',0,'beekeeper',''),
 ('beekeeper_house','Beekeeper House','Workers',7500,5,[],'none',0,'',''),
 ('trough','Trough','Storage',5000,1,[],'dairy',5,'',''),
 ('wind_pump','Wind Pump','Production',12500,3,['irrigation_water'],'none',0,'',''),
 ('lumber_yard','Lumber Yard','Storage',20000,5,[],'wood',20,'',''),
 ('pantry','Pantry','Storage',20000,5,[],'dairy',20,'',''),
 ('farm_tractor','Farm Tractor','Workers',75000,5,[],'none',0,'farmer','tractor'),
 ('logger_house','Logger House','Workers',75000,5,[],'none',0,'woodcutter',''),
 ('atv','ATV','Workers',75000,5,[],'none',0,'dairy','atv'),
 ('artisan_bakery','Artisan Bakery','Production',10000,10,['baguette'],'none',0,'',''),
 ('lumber_mill','Lumber Mill','Production',5000,5,['lumber'],'none',0,'',''),
 ('pottery_shop','Pottery Shop','Production',5000,5,['ceramic_bowl'],'none',0,'',''),
 ('compost_yard','Cowpost Yard','Production',3000,3,['cowpost'],'none',0,'','')]
NAMES={x[2]:x[3] for x in CROPS}
NAMES.update({x:x.replace('_',' ').title() for x in ['turkey_meat','wool','honey','honeycomb','wax','lumber','ceramic_bowl','cowpost','baguette','irrigation_water']})
new_items=[]; new_buildings=[]
for id,name in NAMES.items():
 if id in ['animal_feed','pumpkins','strawberries','apples','baguette']: continue
 category='wood' if id=='lumber' else 'dairy' if id in ['turkey_meat','wool','honey','honeycomb','wax','ceramic_bowl','cowpost','baguette','clay_lump'] else 'crops'
 price=0 if id=='nectar' else 1 if id=='irrigation_water' else 30 if category=='dairy' else 8
 put('Content/Items/'+id+'_item.tres',f'''[gd_resource type="Resource" script_class="ItemData" format=3]
[ext_resource type="Script" path="res://Scripts/Data/item_data.gd" id="data"]
[ext_resource type="Texture2D" path="res://Assets/Previews/expansion_{id}.png" id="icon"]
[resource]
script = ExtResource("data")
item_id = "{id}"
display_name = "{name}"
sell_price = {price}
storage_category = "{category}"
icon = ExtResource("icon")
''')
 new_items.append(id)
for id,(inputs,outputs,timer) in RECIPES.items():
 put('Content/Recipes/expansion_'+id+'.tres',f'''[gd_resource type="Resource" script_class="RecipeData" format=3]
[ext_resource type="Script" path="res://Scripts/Data/recipe_data.gd" id="data"]
[resource]
script = ExtResource("data")
recipe_id = "{id}"
display_name = "{NAMES[id]}"
inputs = {json.dumps(inputs)}
outputs = {json.dumps(outputs)}
duration = {timer}.0
''')
for id,name,item,item_name,timer,price,wood,archetype in CROPS:
 ext=''
 for stage in range(4):
  scene='Scenes/Crops/Expansion/'+id+'_'+str(stage)+'.tscn'
  put(scene,f'''[gd_scene format=3]
[ext_resource type="Script" path="res://Scripts/Crops/village_crop_visual.gd" id="script"]
[node name="Plant" type="Node3D"]
script = ExtResource("script")
kind = "{id}"
stage = {stage}
''')
  ext+=f'[ext_resource type="PackedScene" path="res://{scene}" id="s{stage}"]\n'
 put('Content/Visuals/Crops/'+id+'.tres','[gd_resource type="Resource" script_class="CropVisualProfile" format=3]\n[ext_resource type="Script" path="res://Scripts/Data/crop_visual_profile.gd" id="data"]\n'+ext+'[resource]\nscript = ExtResource("data")\nstage_offset = Vector3(0,-0.1,0)\nstage_scenes = Array[PackedScene]([ExtResource("s0"),ExtResource("s1"),ExtResource("s2"),ExtResource("s3")])\n')
 itemfile=next(f for f in (P/'Content/Items').glob('*.tres') if ('item_id = "'+item+'"') in f.read_text())
 put('Content/Crops/'+id+'_data.tres',f'''[gd_resource type="Resource" script_class="CropData" format=3]
[ext_resource type="Script" path="res://Scripts/Data/crop_data.gd" id="data"]
[ext_resource type="PackedScene" path="res://Scenes/Crops/Crop.tscn" id="scene"]
[ext_resource type="Texture2D" path="res://Assets/Previews/{id}.png" id="icon"]
[ext_resource type="Resource" path="res://{itemfile.relative_to(P)}" id="item"]
[ext_resource type="Resource" path="res://Content/Visuals/Crops/{id}.tres" id="visual"]
[resource]
script = ExtResource("data")
building_type = "{id}"
display_name = "{name}"
description = "One {item_name} per harvest, followed by automatic regrowth. {'Bees collect nectar directly for the Beehive; no Silo stock.' if id=='clover_field' else 'Uses existing farmer harvesting and item-category storage.'}"
menu_category = "{'Trees' if archetype=='tree' else 'Fields'}"
build_cost = {price}
resource_costs = {json.dumps({'wood':wood} if wood else {})}
road_required = false
building_scene = ExtResource("scene")
icon = ExtResource("icon")
produced_item = ExtResource("item")
visual_profile = ExtResource("visual")
growth_time = {timer}.0
harvest_amount = 1
harvest_by_farmer = {'false' if id=='clover_field' else 'true'}
preview_size = Vector3(3.6,0.2,3.6)
height_class = "{'medium' if archetype=='tree' else 'low' if archetype=='vine' or id=='mushroom_farm' else 'very_low'}"
''')
 new_buildings.append((id,'Content/Crops/'+id+'_data.tres'))
for id,name,category,price,wood,recipes,storage,slots,role,vehicle in BUILDINGS:
 visual='Scenes/Buildings/Expansion/'+id+'_visual.tscn'
 put(visual,f'''[gd_scene format=3]
[ext_resource type="Script" path="res://Scripts/Buildings/village_expansion_visual.gd" id="data"]
[node name="Visual" type="Node3D"]
script = ExtResource("data")
kind = "{id}"
''')
 scene='Scenes/Buildings/Mill.tscn' if recipes else 'Scenes/Buildings/ExpansionService.tscn'
 if storage!='none': scene='Scenes/Buildings/ExpansionStorage.tscn'
 if role and not recipes: scene='Scenes/Buildings/FarmerHome.tscn'
 ext=''.join(f'[ext_resource type="Resource" path="res://Content/Recipes/expansion_{r}.tres" id="r{i}"]\n' for i,r in enumerate(recipes))
 extras='recipes = Array[ExtResource("recipe")](['+', '.join(f'ExtResource("r{i}")' for i in range(len(recipes)))+'])\n' if recipes else ''
 if id=='compost_yard': extras+='required_service = "cow_shed"\n'
 if id=='beehive': extras+='required_service = "beekeeper_house"\n'
 if id in ['turkey_ranch','sheep_pen']: extras+='required_worker_role = "dairy"\nharvest_worker_role = "dairy"\n'
 if id=='trough': extras+='storage_allowed_items = PackedStringArray("animal_feed")\n'
 if id=='wind_pump': extras+='renewable_output = true\nenvironment_profile = ExtResource("wind")\n'; ext+='[ext_resource type="Resource" path="res://Content/Environment/wind_pump_environment.tres" id="wind"]\n'; extras+='proximity_profile = ExtResource("water")\n'; ext+='[ext_resource type="Resource" path="res://Content/Environment/wind_pump_proximity.tres" id="water"]\n'
 if role: extras+=f'worker_role = "{role}"\n'
 if role and not recipes: extras+=f'worker_move_speed = {6.0 if vehicle else 4.5}\nworker_action_multiplier = {0.65 if vehicle else 0.5}\nworker_vehicle = "{vehicle}"\n'
 put('Content/Buildings/'+id+'_data.tres',f'''[gd_resource type="Resource" script_class="BuildingData" format=3]
[ext_resource type="Script" path="res://Scripts/Data/building_data.gd" id="data"]
[ext_resource type="Script" path="res://Scripts/Data/recipe_data.gd" id="recipe"]
[ext_resource type="PackedScene" path="res://{scene}" id="scene"]
[ext_resource type="PackedScene" path="res://{visual}" id="visual"]
[ext_resource type="Texture2D" path="res://Assets/Previews/{id}.png" id="icon"]
{ext}[resource]
script = ExtResource("data")
building_type = "{id}"
display_name = "{name}"
menu_category = "{category}"
description = "{name}: original Bangladeshi village design. {'Adds '+str(slots)+' slots using existing pooled storage.' if slots else 'Uses existing workers, road access and production systems.'}"
build_cost = {price}
resource_costs = {{"wood": {wood}}}
footprint = Vector2i({2 if (recipes and id!='wind_pump') or id in ['lumber_yard','farm_tractor','atv'] else 1},{2 if (recipes and id!='wind_pump') or id in ['lumber_yard','farm_tractor','atv'] else 1})
building_scene = ExtResource("scene")
visual_scene = ExtResource("visual")
icon = ExtResource("icon")
preview_size = Vector3(3.6,0.2,3.6)
storage_category = "{storage}"
storage_slots = {slots}
height_class = "{'tall' if id=='wind_pump' else 'medium' if id not in ['trough','beehive'] else 'low'}"
{extras}''')
 new_buildings.append((id,'Content/Buildings/'+id+'_data.tres'))
put('Content/Environment/wind_pump_proximity.tres','[gd_resource type="Resource" script_class="ProximityProfile" format=3]\n[ext_resource type="Script" path="res://Scripts/Data/proximity_profile.gd" id="data"]\n[resource]\nscript = ExtResource("data")\neffect_rings = {"water": [2.0,1.0]}\n')
f=P/'Content/game_catalog.tres'; s=f.read_text(); ext=''.join(f'[ext_resource type="Resource" path="res://{path}" id="exp_{id}"]\n' for id,path in new_buildings)
ext+=''.join(f'[ext_resource type="Resource" path="res://Content/Items/{id}_item.tres" id="exp_item_{id}"]\n' for id in new_items)
s='\n'.join(line for line in s.splitlines() if not (line.startswith('[ext_resource') and 'id="exp_' in line))+'\n'
s=re.sub(r'ExtResource\("exp_[^"]+"\),? ?', '', s)
s=s.replace('[resource]',ext+'\n[resource]',1)
s=s.replace('buildings = Array[ExtResource("1_f3qpl")]([','buildings = Array[ExtResource("1_f3qpl")](['+', '.join(f'ExtResource("exp_{id}")' for id,path in new_buildings)+', ',1)
s=s.replace('produce = Array[ExtResource("46_chuv6")]([','produce = Array[ExtResource("46_chuv6")](['+', '.join(f'ExtResource("exp_item_{id}")' for id in new_items)+', ',1)
f.write_text(s)
put('Content/village_expansion_manifest.json',json.dumps({'crops':CROPS,'buildings':BUILDINGS,'recipes':RECIPES,'items':new_items},indent=2))
print('Added',len(new_buildings),'buildings/crops and',len(new_items),'items')
