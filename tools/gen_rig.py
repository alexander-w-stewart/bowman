"""Regenerates the stick-man rig and its animation library:
    stickkit/rig/stick_figure.tscn and stickkit/rig/stick_animations.tres
Run from the project folder:  python tools/gen_rig.py .
Edits made to those two files in the editor are overwritten, so change poses here.
"""
import math, sys
root = sys.argv[1] if len(sys.argv) > 1 else "."
D = math.radians
# name, parent path (relative to Skeleton2D), pos, rotation(rad), length
bones = [
 ("Pelvis", "", (0,-70), D(-90), 1.0),
 ("ThighBack", "Pelvis", (0,0), D(195), 36.0),
 ("ShinBack", "Pelvis/ThighBack", (36,0), 0.0, 37.0),
 ("Spine", "Pelvis", (0,0), 0.0, 48.0),
 ("UpperArmBack", "Pelvis/Spine", (42,0), D(160), 27.0),
 ("ForearmBack", "Pelvis/Spine/UpperArmBack", (27,0), D(-20), 25.0),
 ("Neck", "Pelvis/Spine", (48,0), 0.0, 8.0),
 ("Head", "Pelvis/Spine/Neck", (8,0), 0.0, 28.0),
 ("UpperArmFront", "Pelvis/Spine", (42,0), D(200), 27.0),
 ("ForearmFront", "Pelvis/Spine/UpperArmFront", (27,0), D(20), 25.0),
 ("ThighFront", "Pelvis", (0,0), D(165), 36.0),
 ("ShinFront", "Pelvis/ThighFront", (36,0), 0.0, 37.0),
]
def f(x): 
    s = ("%.4f" % x).rstrip('0').rstrip('.')
    return "0" if s in ("-0","") else s
out = ['[gd_scene format=3]','',
'[ext_resource type="Script" path="res://stickkit/rig/stick_figure.gd" id="1_fig"]',
'[ext_resource type="AnimationLibrary" path="res://stickkit/rig/stick_animations.tres" id="2_anims"]',
'[ext_resource type="Script" path="res://stickkit/components/hurtbox.gd" id="3_hurt"]','',
'[sub_resource type="CircleShape2D" id="CircleShape2D_head"]','radius = 15.0','',
'[sub_resource type="CapsuleShape2D" id="CapsuleShape2D_body"]','radius = 11.0','height = 62.0','',
'[sub_resource type="RectangleShape2D" id="RectangleShape2D_legs"]','size = Vector2(72, 40)','',
'[node name="StickFigure" type="Node2D"]','script = ExtResource("1_fig")','',
'[node name="Skeleton2D" type="Skeleton2D" parent="."]','']
paths = {}
for name, parent, pos, rot, length in bones:
    par = "Skeleton2D" + ("/" + parent if parent else "")
    c, s = math.cos(rot), math.sin(rot)
    out += [f'[node name="{name}" type="Bone2D" parent="{par}"]',
            f'position = Vector2({f(pos[0])}, {f(pos[1])})']
    if rot: out.append(f'rotation = {f(rot)}')
    out += [f'rest = Transform2D({f(c)}, {f(s)}, {f(-s)}, {f(c)}, {f(pos[0])}, {f(pos[1])})',
            'auto_calculate_length_and_angle = false', f'length = {f(length)}', 'bone_angle = 0.0', '']
def hurt(name, parent, mult, part, shape, pos, rot=None):
    global out
    out += [f'[node name="{name}" type="Area2D" parent="Skeleton2D/{parent}"]',
            'collision_layer = 2','collision_mask = 0','monitoring = false','script = ExtResource("3_hurt")',
            f'damage_multiplier = {mult}', f'part = &"{part}"','',
            f'[node name="Shape" type="CollisionShape2D" parent="Skeleton2D/{parent}/{name}"]',
            f'position = Vector2({pos[0]}, {pos[1]})'] + ([f'rotation = {rot}'] if rot else []) + [f'shape = SubResource("{shape}")','']
hurt("HeadHurtbox","Pelvis/Spine/Neck/Head",2.0,"head","CircleShape2D_head",(14,0))
hurt("BodyHurtbox","Pelvis/Spine",1.0,"body","CapsuleShape2D_body",(26,0),"1.5708")
hurt("LegsHurtbox","Pelvis",0.6,"legs","RectangleShape2D_legs",(-36,0))
out += ['[node name="AnimationPlayer" type="AnimationPlayer" parent="."]','libraries = {','&"": ExtResource("2_anims")','}','']
open(root+'/stickkit/rig/stick_figure.tscn','w',newline='\n').write("\n".join(out))

# ---------- animations ----------
P="Skeleton2D/Pelvis"
paths = {"Pelvis":P,"Spine":P+"/Spine","Neck":P+"/Spine/Neck","UpperArmBack":P+"/Spine/UpperArmBack",
 "ForearmBack":P+"/Spine/UpperArmBack/ForearmBack","UpperArmFront":P+"/Spine/UpperArmFront",
 "ForearmFront":P+"/Spine/UpperArmFront/ForearmFront","ThighBack":P+"/ThighBack","ShinBack":P+"/ThighBack/ShinBack",
 "ThighFront":P+"/ThighFront","ShinFront":P+"/ThighFront/ShinFront"}
rest = {n: r for n,_,_,r,_ in bones}
def val(v):
    if isinstance(v, tuple): return f"Vector2({f(v[0])}, {f(v[1])})"
    return f(v) if '.' in f(v) else f(v)+".0"
def anim(aid, name, length, loop, tracks):
    lines=[f'[sub_resource type="Animation" id="{aid}"]', f'resource_name = "{name}"', f'length = {length}']
    if loop: lines.append('loop_mode = 1')
    for i,(bone,prop,keys) in enumerate(tracks):
        times=", ".join(f(t) for t,_ in keys); vals=", ".join(val(v) for _,v in keys)
        tr=", ".join("1" for _ in keys)
        lines += [f'tracks/{i}/type = "value"', f'tracks/{i}/imported = false', f'tracks/{i}/enabled = true',
          f'tracks/{i}/path = NodePath("{paths[bone]}:{prop}")', f'tracks/{i}/interp = 2' if prop!="position" else f'tracks/{i}/interp = 1',
          f'tracks/{i}/loop_wrap = true', f'tracks/{i}/keys = {{', f'"times": PackedFloat32Array({times}),',
          f'"transitions": PackedFloat32Array({tr}),', '"update": 0,', f'"values": [{vals}]', '}']
    return "\n".join(lines)+"\n"
R=lambda n: rest[n]
reset = [("Pelvis","position",[(0,(0,-70))])] + [(n,"rotation",[(0,R(n))]) for n in paths]
anims = [
 ("Animation_RESET","RESET",0.001,False,reset),
 ("Animation_idle","idle",2.4,True,[("Spine","rotation",[(0,0.0),(1.2,0.035),(2.4,0.0)]),
                                    ("Neck","rotation",[(0,0.0),(1.2,-0.06),(2.4,0.0)]),
                                    ("Pelvis","position",[(0,(0,-70))]),
                                    ("ThighFront","rotation",[(0,R("ThighFront"))]),
                                    ("ThighBack","rotation",[(0,R("ThighBack"))]),
                                    ("ShinFront","rotation",[(0,0.0)]),
                                    ("ShinBack","rotation",[(0,0.0)])]),
 ("Animation_walk","walk",0.6,True,[
     ("Pelvis","position",[(0,(0,-65)),(0.15,(0,-70)),(0.3,(0,-65)),(0.45,(0,-70)),(0.6,(0,-65))]),
     ("Spine","rotation",[(0,0.05),(0.6,0.05)]),
     ("Neck","rotation",[(0,0.0)]),
     ("ThighFront","rotation",[(0,2.62),(0.3,3.67),(0.6,2.62)]),
     ("ThighBack","rotation",[(0,3.67),(0.3,2.62),(0.6,3.67)]),
     ("ShinFront","rotation",[(0,0.1),(0.3,0.2),(0.45,0.9),(0.6,0.1)]),
     ("ShinBack","rotation",[(0,0.2),(0.15,0.9),(0.3,0.1),(0.6,0.2)])]),
 ("Animation_jump","jump",0.2,False,[
     ("Pelvis","position",[(0,(0,-70))]),
     ("Spine","rotation",[(0,0.0),(0.2,0.08)]),
     ("Neck","rotation",[(0,0.0)]),
     ("ThighFront","rotation",[(0,R("ThighFront")),(0.2,2.3)]),
     ("ShinFront","rotation",[(0,0.0),(0.2,1.3)]),
     ("ThighBack","rotation",[(0,R("ThighBack")),(0.2,3.0)]),
     ("ShinBack","rotation",[(0,0.0),(0.2,1.0)])]),
 # Crouch: pelvis down to -34, hunched forward, front knee forward, back shin flat on the
 # ground like a half-kneel, feet on the ground (thigh 36 + shin 37).
 ("Animation_crouch","crouch",0.18,False,[
     ("Pelvis","position",[(0,(0,-70)),(0.18,(0,-34))]),
     ("Spine","rotation",[(0,0.0),(0.18,0.7)]),
     ("Neck","rotation",[(0,0.0),(0.18,-0.5)]),
     ("ThighFront","rotation",[(0,R("ThighFront")),(0.18,1.745)]),
     ("ShinFront","rotation",[(0,0.0),(0.18,2.12)]),
     ("ThighBack","rotation",[(0,R("ThighBack")),(0.18,2.62)]),
     ("ShinBack","rotation",[(0,0.0),(0.18,2.02)])]),
 ("Animation_crouch_walk","crouch_walk",0.8,True,[
     ("Pelvis","position",[(0,(0,-34)),(0.2,(0,-31)),(0.4,(0,-34)),(0.6,(0,-31)),(0.8,(0,-34))]),
     ("Spine","rotation",[(0,0.7),(0.8,0.7)]),
     ("Neck","rotation",[(0,-0.5)]),
     ("ThighFront","rotation",[(0,1.745),(0.4,1.9),(0.8,1.745)]),
     ("ShinFront","rotation",[(0,2.12),(0.2,2.3),(0.4,2.16),(0.8,2.12)]),
     ("ThighBack","rotation",[(0,2.62),(0.4,2.5),(0.8,2.62)]),
     ("ShinBack","rotation",[(0,2.02),(0.4,2.07),(0.6,2.2),(0.8,2.02)])]),
 # Slide: lower than the crouch, leaning back, front leg straight out along
 # the ground, back leg tucked under.
 ("Animation_slide","slide",0.1,False,[
     ("Pelvis","position",[(0,(0,-29))]),
     ("Spine","rotation",[(0,-0.45)]),
     ("Neck","rotation",[(0,0.3)]),
     ("ThighFront","rotation",[(0,1.96)]),
     ("ShinFront","rotation",[(0,0.05)]),
     ("ThighBack","rotation",[(0,3.93)]),
     ("ShinBack","rotation",[(0,3.85)])]),
 # Climb: knees lift in turn as if stepping up rungs, body upright.
 ("Animation_climb","climb",0.7,True,[
     ("Pelvis","position",[(0,(0,-70)),(0.175,(0,-74)),(0.35,(0,-70)),(0.525,(0,-74)),(0.7,(0,-70))]),
     ("Spine","rotation",[(0,0.0)]),
     ("Neck","rotation",[(0,-0.15)]),
     ("ThighFront","rotation",[(0,2.2),(0.35,3.1),(0.7,2.2)]),
     ("ShinFront","rotation",[(0,1.6),(0.35,0.1),(0.7,1.6)]),
     ("ThighBack","rotation",[(0,3.1),(0.35,2.2),(0.7,3.1)]),
     ("ShinBack","rotation",[(0,0.1),(0.35,1.6),(0.7,0.1)])]),
 ("Animation_hit","hit",0.45,False,[("Spine","rotation",[(0,0.0),(0.08,-0.32),(0.45,0.0)]),
                                   ("Neck","rotation",[(0,0.0),(0.08,-0.3),(0.45,0.0)])]),
 ("Animation_die","die",1.3,False,[
     ("Pelvis","position",[(0,(0,-70)),(0.35,(-14,-58)),(0.85,(-40,-9)),(1.0,(-42,-13)),(1.3,(-42,-9))]),
     ("Pelvis","rotation",[(0,R("Pelvis")),(0.35,-1.95),(0.85,-3.08),(1.0,-2.98),(1.3,-3.08)]),
     ("Spine","rotation",[(0,0.0),(0.3,-0.35),(0.85,0.0)]),
     ("Neck","rotation",[(0,0.0),(0.85,0.35)]),
     ("UpperArmFront","rotation",[(0.3,R("UpperArmFront")),(0.85,2.2)]),
     ("ForearmFront","rotation",[(0.3,R("ForearmFront")),(0.85,0.6)]),
     ("UpperArmBack","rotation",[(0.3,R("UpperArmBack")),(0.85,0.5)]),
     ("ForearmBack","rotation",[(0.3,R("ForearmBack")),(0.85,-0.7)]),
     ("ThighFront","rotation",[(0,R("ThighFront")),(0.85,2.7)]),
     ("ShinFront","rotation",[(0,0.0),(0.85,0.5)]),
     ("ThighBack","rotation",[(0,R("ThighBack")),(0.85,3.05)])]),
 ("Animation_celebrate","celebrate",0.8,True,[
     ("Pelvis","position",[(0,(0,-70)),(0.2,(0,-88)),(0.4,(0,-70)),(0.8,(0,-70))]),
     ("UpperArmFront","rotation",[(0,0.55),(0.2,0.25),(0.4,0.55),(0.8,0.55)]),
     ("ForearmFront","rotation",[(0,-0.2),(0.2,0.0),(0.4,-0.2),(0.8,-0.2)]),
     ("UpperArmBack","rotation",[(0,-0.55),(0.2,-0.25),(0.4,-0.55),(0.8,-0.55)]),
     ("ForearmBack","rotation",[(0,0.2),(0.2,0.0),(0.4,0.2),(0.8,0.2)]),
     ("ThighFront","rotation",[(0,R("ThighFront")),(0.2,2.6),(0.4,R("ThighFront"))]),
     ("ThighBack","rotation",[(0,R("ThighBack")),(0.2,3.7),(0.4,R("ThighBack"))]),
     ("ShinFront","rotation",[(0,0.0),(0.2,0.5),(0.4,0.0)]),
     ("ShinBack","rotation",[(0,0.0),(0.2,-0.5),(0.4,0.0)])]),
]
res=['[gd_resource type="AnimationLibrary" format=3]','']
for a in anims: res.append(anim(*a))
res += ['[resource]','_data = {'] + [",\n".join(f'&"{a[1]}": SubResource("{a[0]}")' for a in anims)] + ['}','']
open(root+'/stickkit/rig/stick_animations.tres','w',newline='\n').write("\n".join(res))
