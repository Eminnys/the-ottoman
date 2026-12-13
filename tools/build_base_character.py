"""Quaternius Universal Base Character'dan oyunun temel erkek vücudunu üretir.

Yapılanlar:
  * Vücut + göz + kaş + seçilen saç/sakal tek iskelette birleştirilir.
  * Vücut, baskın kemiğe göre bölgelere ayrılır (Body_Torso, Body_UpperArms ...); bilek ayrı bölgedir.
    Oyunda bir giysi bir bölgeyi örttüğünde o bölge gizlenir; böylece vücut giysiden taşmaz.
  * Dokular 1024 px'e indirilir (glTF-Transform gerekir) ve tek bir .glb dosyasına gömülür.

Kullanım (Blender'ın Python modülü `bpy` ile):
  GLTF_TRANSFORM=/yol/gltf-transform python tools/build_base_character.py -- <UBC_klasoru> <cikis.glb>
"""
import os
import subprocess
import sys
from collections import Counter

import bpy

# Vücut bölgeleri: bölge adı -> o bölgeye ait kemik ön ekleri
REGIONS: dict[str, tuple[str, ...]] = {
    "Head": ("Head", "neck_01"),
    "Torso": ("spine_01", "spine_02", "spine_03", "clavicle_"),
    "Hips": ("pelvis",),
    "UpperArms": ("upperarm_",),
    "Forearms": ("lowerarm_",),
    "Wrists": (),  # ön kolun bileğe yakın son kısmı (aşağıda konuma göre atanır)
    "Hands": ("hand_", "index_", "middle_", "ring_", "pinky_", "thumb_"),
    "Thighs": ("thigh_",),
    "Calves": ("calf_",),
    "Feet": ("foot_", "ball_"),
}

HAIR_PIECES = ["Hair_Beard", "Hair_SimpleParted"]
TEXTURE_SIZE = 1024


def region_of_bone(bone: str) -> str:
    for region, prefixes in REGIONS.items():
        if any(bone.startswith(p) for p in prefixes):
            return region
    return "Torso"


def import_gltf(path: str) -> list[bpy.types.Object]:
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    return [o for o in bpy.data.objects if o not in before]


def rebind_to(obj: bpy.types.Object, armature: bpy.types.Object) -> None:
    """Başka bir iskelete bağlı mesh'i ana iskelete taşır (kemik adları aynı)."""
    mw = obj.matrix_world.copy()
    obj.parent = armature
    obj.matrix_world = mw
    for mod in obj.modifiers:
        if mod.type == "ARMATURE":
            mod.object = armature


def split_body_by_region(body: bpy.types.Object) -> None:
    """Her yüzü, köşelerindeki en baskın kemiğin bölgesine atayıp ayrı mesh'lere böler."""
    groups = {g.index: g.name for g in body.vertex_groups}
    mesh = body.data
    vert_region: list[str] = []
    for v in mesh.vertices:
        best = max(v.groups, key=lambda g: g.weight, default=None)
        vert_region.append(region_of_bone(groups[best.group]) if best else "Torso")

    # Bilek: ön kol köşelerinden ele 6 cm'den yakın olanlar ayrı bölge. Giysiler ön kolu
    # gizlese bile bilek görünür kalır; kolluk ile el arasında boşluk oluşmaz.
    arm = body.parent
    hand_x = abs((arm.matrix_world @ arm.data.bones["hand_l"].head_local).x)
    for i, v in enumerate(mesh.vertices):
        if vert_region[i] == "Forearms" and abs((body.matrix_world @ v.co).x) > hand_x - 0.06:
            vert_region[i] = "Wrists"

    region_names = list(REGIONS.keys())
    # Her bölgeye geçici bir materyal verip "materyale göre ayır" ile bölüyoruz.
    base_mat = body.material_slots[0].material
    body.data.materials.clear()
    for name in region_names:
        body.data.materials.append(bpy.data.materials.new(f"REGION_{name}"))
    for poly in mesh.polygons:
        votes = Counter(vert_region[i] for i in poly.vertices)
        poly.material_index = region_names.index(votes.most_common(1)[0][0])

    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.separate(type="MATERIAL")
    bpy.ops.object.mode_set(mode="OBJECT")

    parts = [o for o in bpy.data.objects if o.type == "MESH" and o.name.startswith(body.name)]
    for part in parts:
        used = {part.data.materials[p.material_index].name for p in part.data.polygons}
        region = used.pop().removeprefix("REGION_")
        part.name = part.data.name = f"Body_{region}"
        part.data.materials.clear()
        part.data.materials.append(base_mat)


def fix_missing_textures() -> None:
    """Pakette bazı dokular "X_png.png" adıyla referanslanmış ama dosya "X.png" olarak duruyor."""
    for img in bpy.data.images:
        if not img.has_data and img.filepath.endswith("_png.png"):
            img.filepath = img.filepath.replace("_png.png", ".png")
            img.reload()


def resize_textures(glb_path: str) -> None:
    """Dokuları glTF-Transform ile küçültür (Blender içinden güvenilir şekilde yapılamıyor)."""
    tool = os.environ.get("GLTF_TRANSFORM", "gltf-transform")
    tmp = glb_path + ".tmp.glb"
    subprocess.run([tool, "resize", glb_path, tmp, "--width", str(TEXTURE_SIZE),
                    "--height", str(TEXTURE_SIZE)], check=True)
    os.replace(tmp, glb_path)


def main() -> None:
    args = sys.argv[sys.argv.index("--") + 1:]
    ubc_dir, out_path = args[0], args[1]
    bpy.ops.wm.read_factory_settings(use_empty=True)

    body_objs = import_gltf(f"{ubc_dir}/Base Characters/Godot - UE/Superhero_Male_FullBody.gltf")
    armature = next(o for o in body_objs if o.type == "ARMATURE")
    armature.name = "Armature"
    for o in body_objs:
        if o.type == "MESH" and o.name.startswith("Icosphere"):
            bpy.data.objects.remove(o)

    hair_dir = f"{ubc_dir}/Hairstyles/Rigged to Head Bone/glTF (Godot -Unreal)"
    for piece in HAIR_PIECES:
        objs = import_gltf(f"{hair_dir}/{piece}.gltf")
        for o in objs:
            if o.type == "MESH" and not o.name.startswith("Icosphere"):
                rebind_to(o, armature)
                o.name = piece
        for o in objs:
            if o.type != "MESH" or o.name.startswith("Icosphere"):
                bpy.data.objects.remove(o)

    body = next(o for o in bpy.data.objects if o.type == "MESH" and o.name.startswith("SuperHero_Male"))
    body.name = "Body"
    split_body_by_region(body)
    fix_missing_textures()

    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        export_animations=False,
        export_yup=True,
    )
    resize_textures(out_path)
    print("Bölgeler:", sorted(o.name for o in bpy.data.objects if o.type == "MESH"))


if __name__ == "__main__":
    main()
