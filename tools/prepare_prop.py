"""Tripo'dan gelen sert bir eşyayı (silah, kalkan, başlık) oyuna hazırlar.

  * Gerçek boyuta ölçekler (en uzun ekseni --length metre olur).
  * Orijini tutma noktasına taşır: dikey eşyada alttan --grip oranında (0 = alt uç, 0.5 = orta).
    Oyunda eşya bu noktadan el/kafa kemiğine takılır.
  * Tek mesh olarak, dokusuyla .glb'ye yazar.

Kullanım:
  python tools/prepare_prop.py -- <girdi.glb> <cikis.glb> --length 0.95 --grip 0.1
"""
import argparse
import sys

import bpy
from mathutils import Vector


def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("src")
    p.add_argument("out")
    p.add_argument("--length", type=float, required=True, help="En uzun boyut (m)")
    p.add_argument("--grip", type=float, default=0.5, help="Tutma noktası: alttan yükseklik oranı")
    args = p.parse_args(sys.argv[sys.argv.index("--") + 1:])

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.src)
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    mw = obj.matrix_world.copy()
    obj.parent = None
    obj.matrix_world = mw
    for o in list(bpy.data.objects):
        if o is not obj:
            bpy.data.objects.remove(o)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    pts = [v.co for v in obj.data.vertices]
    mn = Vector([min(p[i] for p in pts) for i in range(3)])
    mx = Vector([max(p[i] for p in pts) for i in range(3)])
    s = args.length / max(mx - mn)
    grip = Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z + (mx.z - mn.z) * args.grip))
    for v in obj.data.vertices:
        v.co = (v.co - grip) * s
    obj.name = obj.data.name = "Prop"

    bpy.ops.export_scene.gltf(filepath=args.out, export_format="GLB", export_animations=False)
    print(f"Hazır: {args.out}  ölçek={s:.3f}")


if __name__ == "__main__":
    main()
