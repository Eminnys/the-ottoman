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
from mathutils import Matrix, Vector


def align_main_axis(obj: bpy.types.Object) -> None:
    """Köşelerin ana eksenini +Z'ye, ikinci eksenini +X'e döndürür (alt uç altta kalır)."""
    pts = [v.co.copy() for v in obj.data.vertices]
    mean = sum(pts, Vector()) / len(pts)
    cov = Matrix([[sum((p[i] - mean[i]) * (p[j] - mean[j]) for p in pts) for j in range(3)] for i in range(3)])

    def principal(m: Matrix, start: Vector) -> Vector:
        d = start.normalized()
        for _ in range(100):
            d = (m @ d).normalized()
        return d

    a1 = principal(cov, Vector((0, 0, 1)))
    if a1.z < 0:  # orijinalde aşağıda olan uç aşağıda kalsın
        a1 = -a1
    # İkinci eksen: a1 bileşeni çıkarılmış kovaryans
    lam = a1.dot(cov @ a1)
    deflated = cov - Matrix([[a1[i] * a1[j] * lam for j in range(3)] for i in range(3)])
    a2 = principal(deflated, Vector((1, 0, 0)))
    a2 = (a2 - a1 * a2.dot(a1)).normalized()
    a3 = a2.cross(a1)
    rot = Matrix((a2, a3, a1))  # satırlar: yeni X, Y, Z eksenleri
    for v in obj.data.vertices:
        v.co = rot @ (v.co - mean)
    print(f"Eksen hizalandı: ana eksen {tuple(round(c, 2) for c in a1)}")


def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("src")
    p.add_argument("out")
    p.add_argument("--length", type=float, required=True, help="En uzun boyut (m)")
    p.add_argument("--grip", type=float, default=0.5, help="Tutma noktası: alttan yükseklik oranı")
    p.add_argument("--align", action="store_true",
                   help="Eşyanın ana eksenini (PCA) dikey yap: eğik üretilmiş silahlar için")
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

    if args.align:
        align_main_axis(obj)

    pts = [v.co for v in obj.data.vertices]
    mn = Vector([min(p[i] for p in pts) for i in range(3)])
    mx = Vector([max(p[i] for p in pts) for i in range(3)])
    s = args.length / max(mx - mn)
    gz = mn.z + (mx.z - mn.z) * args.grip
    # Tutma noktası: o yükseklikteki kesitin ortası (sınır kutusunun ortası değil)
    slab = [p for p in pts if abs(p.z - gz) < (mx.z - mn.z) * 0.02] or pts
    grip = Vector((sum(p.x for p in slab) / len(slab), sum(p.y for p in slab) / len(slab), gz))
    for v in obj.data.vertices:
        v.co = (v.co - grip) * s
    obj.name = obj.data.name = "Prop"

    bpy.ops.export_scene.gltf(filepath=args.out, export_format="GLB", export_animations=False)
    print(f"Hazır: {args.out}  ölçek={s:.3f}")


if __name__ == "__main__":
    main()
