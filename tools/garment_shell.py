"""Temel vücuttan kesin oturan giysi şekli üretir ve dokulandıktan sonra ortak iskelete bağlar.

Neden: Tripo'nun sıfırdan ürettiği giysilerin oranları vücuttan farklı çıkıyor ve sağlam
oturtulamıyor. Bunun yerine giysinin şeklini vücudun kendisinden çıkarıyoruz (kesin oturur),
görünümünü ise Tripo'nun "texture_model" özelliğiyle bu şeklin üzerine boyatıyoruz.

Adım 1 - şekil (dokusuz, UV açılmış statik model; Tripo'ya yüklenir):
  python tools/garment_shell.py -- shape <temel.glb> <cikis.glb> \
      --regions Torso,Hips,UpperArms,Forearms [--thickness 0.02] [--skirt knee|thigh|none] \
      [--sleeve-end wrist|elbow|mid] [--leg-end ankle|midcalf|knee] [--leg-top knee|midcalf]

Adım 2 - iskelete bağlama (Tripo'dan dokulu dönen model):
  python tools/garment_shell.py -- skin <temel.glb> <dokulu.glb> <cikis.glb> \
      --reference <adim1_cikisi.glb> [--skirt-blend 0.75]
"""
import argparse
import math
import os
import sys

import bpy  # bmesh, bpy yüklendikten sonra içe aktarılabilir
import bmesh  # noqa: E402
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import garment_common as gc  # noqa: E402


def parse_args() -> argparse.Namespace:
    p = argparse.ArgumentParser()
    sub = p.add_subparsers(dest="cmd", required=True)

    s = sub.add_parser("shape")
    s.add_argument("base")
    s.add_argument("out")
    s.add_argument("--regions", required=True, help="Örn. Torso,Hips,UpperArms,Forearms")
    s.add_argument("--thickness", type=float, default=0.02, help="Deriden uzaklık (m)")
    s.add_argument("--skirt", choices=["knee", "thigh", "none"], default="none")
    s.add_argument("--skirt-flare", type=float, default=1.3, help="Etek alt/üst genişlik oranı")
    s.add_argument("--slit", type=float, default=0.0,
                   help="Önde ve arkada yırtmaç: eteğin alttan bu oranı açık (0 = yırtmaçsız)")
    s.add_argument("--sleeve-end", choices=["wrist", "elbow", "mid", "none"], default="none",
                   help="Kolluğun düz kesileceği yer")
    s.add_argument("--waist-top", action="store_true",
                   help="Üst kenarı bel hizasından düz kes (şalvar gibi alt giysiler; Torso bölgesini de seç)")
    s.add_argument("--hull-feet", action="store_true",
                   help="Ayak kısmını dış zarfla (convex hull) kapla: parmaksız, çizme burnu gibi")
    s.add_argument("--smooth", type=int, default=30, help="Yumuşatma adımı (kas/parmak izlerini siler)")
    s.add_argument("--leg-end", choices=["ankle", "midcalf", "knee", "none"], default="none",
                   help="Paçanın / konçun düz kesileceği yer")
    s.add_argument("--leg-top", choices=["knee", "midcalf", "none"], default="none",
                   help="Çizme gibi giysilerde üst kenarın kesileceği yer")

    k = sub.add_parser("skin")
    k.add_argument("base")
    k.add_argument("textured")
    k.add_argument("out")
    k.add_argument("--reference", required=True, help="shape adımının çıktısı (hizalama için)")
    k.add_argument("--skirt-blend", type=float, default=0.45)
    return p.parse_args(sys.argv[sys.argv.index("--") + 1:])


def select_only(obj: bpy.types.Object) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


def inflate(obj: bpy.types.Object, thickness: float) -> None:
    """Bölge sınırlarındaki çift köşeleri birleştirip yüzeyi normaller boyunca dışarı iter."""
    select_only(obj)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.002)
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    for v in obj.data.vertices:
        v.co += v.normal * thickness


def soften(obj: bpy.types.Object, proxy: bpy.types.Object, thickness: float, iterations: int) -> None:
    """Kas hatlarını yumuşatır (kumaş gibi dursun), sonra vücudun dışında kalmasını garanti eder."""
    mod = obj.modifiers.new("Soft", "SMOOTH")
    mod.factor = 1.0
    mod.iterations = iterations
    gc.apply_modifier(obj, mod.name)
    gc.push_outside_body(obj, proxy, thickness * 0.7)


def clean_cuts(obj: bpy.types.Object, arm: bpy.types.Object, args: argparse.Namespace) -> None:
    """Bölge sınırları yüz yüz seçildiği için tırtıklıdır; uçları düzlemlerle temiz keser."""
    planes: list[tuple[Vector, Vector]] = []  # (nokta, dışarıyı gösteren normal) -> dış taraf silinir
    if args.sleeve_end != "none":
        sh = abs(gc.bone_head(arm, "upperarm_l").x)
        el = abs(gc.bone_head(arm, "lowerarm_l").x)
        wr = abs(gc.bone_head(arm, "hand_l").x)
        x = {"wrist": wr - 0.02, "elbow": el + 0.03, "mid": (sh + el) / 2}[args.sleeve_end]
        planes += [(Vector((x, 0, 0)), Vector((1, 0, 0))), (Vector((-x, 0, 0)), Vector((-1, 0, 0)))]
    if args.waist_top:
        z = gc.bone_head(arm, "spine_01").z + 0.03
        planes.append((Vector((0, 0, z)), Vector((0, 0, 1))))
    knee = gc.bone_head(arm, "calf_l").z
    ankle = gc.bone_head(arm, "foot_l").z
    level = {"ankle": ankle + 0.03, "midcalf": (knee + ankle) / 2, "knee": knee - 0.05}
    if args.leg_end != "none":
        planes.append((Vector((0, 0, level[args.leg_end])), Vector((0, 0, -1))))
    if args.leg_top != "none":
        planes.append((Vector((0, 0, level[args.leg_top])), Vector((0, 0, 1))))

    bm = bmesh.new()
    bm.from_mesh(obj.data)
    for co, no in planes:
        geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
        bmesh.ops.bisect_plane(bm, geom=geom, dist=0.0001, plane_co=co, plane_no=no, clear_outer=True)
    bm.to_mesh(obj.data)
    bm.free()


def hull_feet(obj: bpy.types.Object, arm: bpy.types.Object) -> None:
    """Ayak bileğinin altındaki her ayağı dış zarfıyla değiştirir (parmak izleri kaybolur)."""
    ankle_z = gc.bone_head(arm, "foot_l").z + 0.05  # konçla üst üste binsin, arada boşluk kalmasın
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    for sign in (1, -1):
        verts = [v for v in bm.verts if v.co.z < ankle_z and v.co.x * sign > 0]
        coords = [v.co.copy() for v in verts]
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if all(v.co.z < ankle_z and v.co.x * sign > 0 for v in f.verts)],
                         context="FACES")
        new = [bm.verts.new(c) for c in coords]
        res = bmesh.ops.convex_hull(bm, input=new)
        drop = {g for g in res["geom_interior"] + res["geom_unused"] if isinstance(g, bmesh.types.BMVert)}
        bmesh.ops.delete(bm, geom=list(drop), context="VERTS")
        # Bilekteki üst kapak yüzlerini sil ki konçla birleşebilsin
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.z > 0.9 and f.calc_center_median().z > ankle_z - 0.03
                                   and all(v.co.x * sign > 0 for v in f.verts)], context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()


def add_skirt(obj: bpy.types.Object, proxy: bpy.types.Object, arm: bpy.types.Object,
              to: str, flare: float, thickness: float, slit: float = 0.0) -> None:
    """Kalçadan dize (ya da uyluk ortasına) inen, hafif genişleyen eliptik bir etek ekler."""
    top_z = gc.bone_head(arm, "thigh_l").z + 0.10
    knee_z = gc.bone_head(arm, "calf_l").z
    bot_z = knee_z - 0.10 if to == "knee" else (top_z + knee_z) / 2
    pts = [proxy.matrix_world @ v.co for v in proxy.data.vertices if abs((proxy.matrix_world @ v.co).z - top_z) < 0.02]
    xs, ys = [p.x for p in pts], [p.y for p in pts]
    cx, cy = (max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2
    a0, b0 = (max(xs) - min(xs)) / 2 + thickness * 1.5, (max(ys) - min(ys)) / 2 + thickness * 1.5

    rings, segs = 8, 32
    bm = bmesh.new()
    grid = []
    for r in range(rings + 1):
        t = r / rings
        z = top_z + (bot_z - top_z) * t
        k = 1.0 + (flare - 1.0) * (t ** 1.3)
        row = []
        for s in range(segs):
            ang = 2 * math.pi * s / segs
            row.append(bm.verts.new((cx + a0 * k * math.cos(ang), cy + b0 * k * 0.92 * math.sin(ang), z)))
        grid.append(row)
    # Yırtmaç: ön (-Y) ve arka (+Y) ortadaki dilim, alttan slit oranı kadar açık bırakılır.
    front, back = segs * 3 // 4, segs // 4
    slit_from = rings - int(round(rings * slit))
    for r in range(rings):
        for s in range(segs):
            if r >= slit_from and s in (front, back, front - 1, back - 1):
                continue
            s2 = (s + 1) % segs
            bm.faces.new((grid[r][s], grid[r + 1][s], grid[r + 1][s2], grid[r][s2]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    skirt_mesh = bpy.data.meshes.new("Skirt")
    bm.to_mesh(skirt_mesh)
    bm.free()
    skirt = bpy.data.objects.new("Skirt", skirt_mesh)
    bpy.context.collection.objects.link(skirt)

    bpy.ops.object.select_all(action="DESELECT")
    skirt.select_set(True)
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.join()


def solidify_and_uv(obj: bpy.types.Object) -> None:
    select_only(obj)
    mod = obj.modifiers.new("Thick", "SOLIDIFY")
    mod.thickness = 0.006
    mod.offset = -1.0
    bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.shade_smooth()
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")


def cmd_shape(args: argparse.Namespace) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = gc.import_gltf(args.base)
    arm = next(o for o in objs if o.type == "ARMATURE")
    body = [o for o in objs if o.type == "MESH" and o.name.startswith(gc.BODY_PREFIX)]
    regions = {f"{gc.BODY_PREFIX}{r}" for r in args.regions.split(",")}
    proxy = gc.join_body_copy(body)
    shell = gc.join_body_copy([o for o in body if o.name in regions])
    shell.name = shell.data.name = "Garment"
    shell.vertex_groups.clear()

    inflate(shell, args.thickness)
    soften(shell, proxy, args.thickness, args.smooth)
    if args.hull_feet:
        hull_feet(shell, arm)
    clean_cuts(shell, arm, args)
    if args.skirt != "none":
        add_skirt(shell, proxy, arm, args.skirt, args.skirt_flare, args.thickness, args.slit)
    solidify_and_uv(shell)

    shell.data.materials.clear()
    shell.data.materials.append(bpy.data.materials.new("Garment"))
    select_only(shell)
    bpy.ops.export_scene.gltf(filepath=args.out, export_format="GLB", use_selection=True,
                              export_animations=False, export_skins=False)
    print(f"Şekil hazır: {args.out}  yüz={len(shell.data.polygons)}")


def match_reference(garment: bpy.types.Object, reference: bpy.types.Object) -> None:
    """Tripo'dan dönen modelin ölçek/konumunu shape çıktısına eşitler (sınır kutusuyla)."""
    g_min, g_max = gc.world_bbox(garment)
    r_min, r_max = gc.world_bbox(reference)
    s = Vector((r_max - r_min)).length / Vector((g_max - g_min)).length
    garment.scale *= s
    bpy.context.view_layer.update()
    g_min, g_max = gc.world_bbox(garment)
    garment.location += (r_min + r_max) / 2 - (g_min + g_max) / 2
    select_only(garment)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


def single_mesh(objs: list[bpy.types.Object], name: str) -> bpy.types.Object:
    meshes = [o for o in objs if o.type == "MESH"]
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
    obj.name = obj.data.name = name
    return obj


def cmd_skin(args: argparse.Namespace) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = gc.import_gltf(args.base)
    arm = next(o for o in objs if o.type == "ARMATURE")
    proxy = gc.join_body_copy([o for o in objs if o.type == "MESH" and o.name.startswith(gc.BODY_PREFIX)])

    reference = single_mesh(gc.import_gltf(args.reference), "Reference")
    garment = single_mesh(gc.import_gltf(args.textured), "Garment")
    match_reference(garment, reference)
    # UV kesimlerinde bölünmüş köşeleri birleştir: aksi halde ağırlık yumuşatma iki yanı farklı
    # etkiler ve animasyonda çatlaklar açılır. UV'ler yüz köşesinde tutulduğu için korunur.
    select_only(garment)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.0003)
    bpy.ops.object.mode_set(mode="OBJECT")

    gc.transfer_weights(garment, proxy)
    gc.blend_skirt(garment, arm, args.skirt_blend)
    gc.finalize_weights(garment)
    garment.parent = arm
    garment.modifiers.new("Armature", "ARMATURE").object = arm

    for o in list(bpy.data.objects):
        if o not in (arm, garment):
            bpy.data.objects.remove(o)
    bpy.ops.export_scene.gltf(filepath=args.out, export_format="GLB", export_animations=False)
    print(f"Bağlandı: {args.out}  köşe={len(garment.data.vertices)} grup={len(garment.vertex_groups)}")


if __name__ == "__main__":
    a = parse_args()
    {"shape": cmd_shape, "skin": cmd_skin}[a.cmd](a)
