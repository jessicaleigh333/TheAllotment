extends SceneTree
# Synthetic known bounds, not a test of the upstream sign certificate.
const Conditioning = preload("res://assets/garden_art/procedural_blossom_petal_morph_conditioning.gd")

func _initialize() -> void:
    var q := PackedVector3Array([Vector3.BACK,Vector3.BACK,Vector3.BACK])
    var u := PackedVector3Array([Vector3.RIGHT,Vector3.RIGHT])
    var v := PackedVector3Array([Vector3.UP,Vector3.UP])
    var good := Conditioning.condition(q,u,v,{"ok":true,"lower_m4":1.0},1e-8,1e-6,0.5,0.5,0.9)
    var mirrored := PackedVector3Array([Vector3.DOWN,Vector3.DOWN])
    var mirror := Conditioning.condition(q,u,mirrored,{"ok":true,"lower_m4":1.0},1e-8,1e-6,0.5,0.5,0.9)
    var nearly_parallel := PackedVector3Array([Vector3(1,0.001,0),Vector3(1,0.001,0)])
    var skew := Conditioning.condition(q,u,nearly_parallel,{"ok":true,"lower_m4":0.00099},1e-8,1e-6,0.0001,0.0001,0.1)
    var tiny := PackedVector3Array([Vector3(0.001,0,0),Vector3(0.001,0,0)])
    var short := Conditioning.condition(q,tiny,v,{"ok":true,"lower_m4":0.00099},1e-8,1e-6,0.1,0.01,0.1)
    var bad := Conditioning.condition(q,u,v,{"ok":false},1e-8,1e-6,0.5,0.5,0.9)
    var error_pad := Conditioning.condition(q,u,v,{"ok":true,"lower_m4":1.0},1.0,1e-6,0.5,0.5,0.9)
    var invalid := Conditioning.condition(q,u,v,{"ok":true,"lower_m4":NAN},1e-8,1e-6,0.5,0.5,0.9)
    if not good.ok or not mirror.ok or good.signed_cosine_lower < 0.99 or skew.ok or skew.reason != "conditioning_unresolved" or short.ok or short.reason != "conditioning_unresolved" or bad.ok or error_pad.ok or invalid.ok:
        push_error("Petal conditioning regression failed")
        quit(1)
        return
    print("Petal conditioning synthetic fixture passed")
    quit(0)
