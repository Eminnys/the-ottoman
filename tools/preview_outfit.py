"""Temel vücut + oturtulmuş giysileri aynı iskelette birleştirip bir animasyon karesinde render alır.

Kullanım:
  python tools/preview_outfit.py -- <temel.glb> <animasyon.glb> <cikis.png> \
      [--anim Walk_Loop] [--frame 10] [--hide Torso,Hips] <giysi1.glb> [giysi2.glb ...]
"""
import argparse
import math
import sys

import bpy
from mathutils import Vector


def parse_args() -> argparse.Namespace:
    p = argparse.ArgumentParser()
    p.add_argument("base")
    p.add_argument("anims")
    p.add_argument("out")
    p.add_argument("garments", nargs="*")
    p.add_argument("--anim", default="")
    p.add_argument("--frame", type=float, default=0)
    p.add_argument("--hide", default="", help="Gizlenecek vücut bölgeleri (virgülle)")
    p.add_argument("--views", default="front,side,back")
    return p.parse_args(sys.argv[sys.argv.index("--") + 1:])


def import_gltf(path: str) -> list[bpy.types.Object]:
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    return [o for o in bpy.data.objects if o not in before]


def main() -> None:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    base = import_gltf(args.base)
    arm = next(o for o in base if o.type == "ARMATURE")
    hidden = {f"Body_{r}" for r in args.hide.split(",") if r}
    for o in base:
        if o.name in hidden:
            o.hide_render = True

    for path in args.garments:
        objs = import_gltf(path)
        for g_arm in [o for o in objs if o.type == "ARMATURE"]:
            # Giysi kendi iskeletiyle (kendi bağlanma pozuyla) gelir. Bu iskeletin her kemiğini
            # dünya uzayında ana iskelete kopyalayarak oyundaki "aynı iskelete bağlama"yı taklit ederiz.
            c = g_arm.constraints.new("COPY_TRANSFORMS")
            c.target = arm
            for pb in g_arm.pose.bones:
                c = pb.constraints.new("COPY_TRANSFORMS")
                c.target = arm
                c.subtarget = pb.name

    if args.anim:
        anim_objs = import_gltf(args.anims)
        action = bpy.data.actions.get(args.anim)
        if action is None:
            raise SystemExit(f"Animasyon yok: {args.anim}. Mevcut: {[a.name for a in bpy.data.actions][:50]}")
        arm.animation_data_create()
        arm.animation_data.action = action
        if hasattr(arm.animation_data, "action_slot") and action.slots:
            arm.animation_data.action_slot = action.slots[0]
        bpy.context.scene.frame_set(int(args.frame))
        for o in anim_objs:
            o.hide_render = True

    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 24
    sc.cycles.use_denoising = True
    views = [v for v in args.views.split(",") if v]
    sc.render.resolution_y = 800
    world = bpy.data.worlds.new("W")
    sc.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.72, 0.65, 1)
    bpy.ops.object.light_add(type="SUN", rotation=(math.radians(50), math.radians(10), math.radians(30)))
    bpy.context.object.data.energy = 3.5

    # Her açı için karakteri döndürüp ayrı render alır, sonra panelleri yan yana birleştiririz.
    import numpy as np  # bpy ile birlikte gelir

    yaw = {"front": 0, "side": 90, "back": 180, "three": 35}
    panels = []
    sc.render.resolution_x = 640
    bpy.ops.object.camera_add(rotation=(math.radians(88), 0, 0))
    cam = bpy.context.object
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 2.1
    cam.location = Vector((0, -10, 0.95))
    sc.camera = cam
    arm.rotation_mode = "XYZ"
    cam.data.ortho_scale = 2.3
    for v in views:
        arm.rotation_euler.z = math.radians(yaw[v])
        bpy.context.view_layer.update()
        sc.render.filepath = f"{args.out}.{v}.png"
        bpy.ops.render.render(write_still=True)
        img = bpy.data.images.load(sc.render.filepath)
        panels.append(np.array(img.pixels[:]).reshape(img.size[1], img.size[0], 4))
    joined = np.concatenate(panels, axis=1)
    out = bpy.data.images.new("out", joined.shape[1], joined.shape[0], alpha=True)
    out.pixels = joined.ravel()
    out.filepath_raw = args.out
    out.file_format = "PNG"
    out.save()
    print("Önizleme:", args.out)


if __name__ == "__main__":
    main()
