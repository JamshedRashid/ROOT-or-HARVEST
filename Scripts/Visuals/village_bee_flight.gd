extends "res://Scripts/Visuals/village_model_tools.gd"
var wings: Array[MeshInstance3D] = []
var phase := 0.0
func _ready() -> void:
 set_process(false)
 for i in range(3):
  var at := Vector3(sin(i*2)*0.35,1.45+i*0.13,cos(i*2)*0.3)
  ball(at,0.12,"d2b355",Vector3(0.65,0.7,1.4))
  for stripe in range(3):
   var band := ring(at+Vector3(0,0,-0.08+stripe*0.07),0.078,0.015,"514f3c")
   band.rotation.x=PI/2
  for side in [-1,1]:
   var wing := ball(at+Vector3(side*0.12,0.06,0),0.11,"d4e0d5",Vector3(1.5,0.12,0.7))
   wings.append(wing)
 var retained: Array[Node]=[]
 retained.assign(wings)
 merge_static(retained)
func animate(delta: float) -> void:
 phase=fmod(phase+delta*15,TAU)
 for i in range(wings.size()): wings[i].rotation.z=sin(phase)*0.35*(-1 if i%2 else 1)
