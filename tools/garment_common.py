"""Giysi araçlarının ortak Blender yardımcıları (vücut kopyası, ağırlık aktarımı, etek karışımı)."""
import bpy
from mathutils import Vector

BODY_PREFIX = "Body_"


def import_gltf(path: str) -> list[bpy.types.Object]:
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    return [o for o in bpy.data.objects if o not in before]


def bone_head(arm: bpy.types.Object, name: str) -> Vector:
    return arm.matrix_world @ arm.data.bones[name].head_local


def world_bbox(obj: bpy.types.Object) -> tuple[Vector, Vector]:
    pts = [obj.matrix_world @ v.co for v in obj.data.vertices]
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return mn, mx


def join_body_copy(body_parts: list[bpy.types.Object]) -> bpy.types.Object:
    """Ağırlık kaynağı ve çarpışma hedefi olarak vücut parçalarının birleşik bir kopyasını yapar."""
    bpy.ops.object.select_all(action="DESELECT")
    copies = []
    for part in body_parts:
        c = part.copy()
        c.data = part.data.copy()
        bpy.context.collection.objects.link(c)
        c.modifiers.clear()
        copies.append(c)
        c.select_set(True)
    bpy.context.view_layer.objects.active = copies[0]
    bpy.ops.object.join()
    joined = bpy.context.view_layer.objects.active
    joined.name = "BodyProxy"
    return joined


def apply_modifier(obj: bpy.types.Object, mod_name: str) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod_name)


def band_width_x(points: list[Vector], z0: float, z1: float) -> float:
    xs = [p.x for p in points if z0 <= p.z <= z1]
    return (max(xs) - min(xs)) if xs else 0.0


def push_outside_body(garment: bpy.types.Object, proxy: bpy.types.Object, offset: float) -> None:
    mod = garment.modifiers.new("PushOut", "SHRINKWRAP")
    mod.target = proxy
    mod.wrap_method = "NEAREST_SURFACEPOINT"
    mod.wrap_mode = "OUTSIDE"
    mod.offset = offset
    apply_modifier(garment, mod.name)


def transfer_weights(garment: bpy.types.Object, proxy: bpy.types.Object) -> None:
    mod = garment.modifiers.new("Weights", "DATA_TRANSFER")
    mod.object = proxy
    mod.use_vert_data = True
    mod.data_types_verts = {"VGROUP_WEIGHTS"}
    mod.vert_mapping = "POLYINTERP_NEAREST"
    mod.layers_vgroup_select_src = "ALL"
    mod.layers_vgroup_select_dst = "NAME"
    bpy.ops.object.select_all(action="DESELECT")
    garment.select_set(True)
    bpy.context.view_layer.objects.active = garment
    bpy.ops.object.datalayout_transfer(modifier=mod.name)
    apply_modifier(garment, mod.name)
    print("Aktarılan grup:", len(garment.vertex_groups),
          "ağırlıklı köşe:", sum(1 for v in garment.data.vertices if v.groups))


def blend_skirt(garment: bpy.types.Object, arm: bpy.types.Object, blend: float) -> None:
    """Kalçanın altındaki köşelerde bacak ağırlıklarını ortaya yakınlıkla orantılı pelvis'e kaydırır."""
    if blend <= 0:  # etek yok (şalvar, çizme...): bacak ağırlıkları olduğu gibi kalır
        return
    hip_z = bone_head(arm, "thigh_l").z
    leg_x = abs(bone_head(arm, "thigh_l").x)
    pelvis = garment.vertex_groups.get("pelvis") or garment.vertex_groups.new(name="pelvis")
    # Etek ucu dizin altına sarkmasın: baldır ağırlıklarını aynı taraftaki uyluğa taşı.
    for side in ("l", "r"):
        calf = garment.vertex_groups.get(f"calf_{side}")
        if calf is None:
            continue
        thigh = garment.vertex_groups.get(f"thigh_{side}") or garment.vertex_groups.new(name=f"thigh_{side}")
        for v in garment.data.vertices:
            for g in v.groups:
                if g.group == calf.index and g.weight > 0:
                    thigh.add([v.index], g.weight, "ADD")
                    g.weight = 0.0
    leg_groups = {g.index for g in garment.vertex_groups if g.name.startswith(("thigh_", "calf_"))}
    for v in garment.data.vertices:
        if v.co.z >= hip_z:
            continue
        depth = min((hip_z - v.co.z) / 0.25, 1.0)  # kalçadan uzaklaştıkça etki artar
        center = max(0.0, 1.0 - abs(v.co.x) / (leg_x * 2.2))
        s = blend * depth * (0.35 + 0.65 * center)
        moved = 0.0
        for g in v.groups:
            if g.group in leg_groups:
                moved += g.weight * s
                g.weight *= 1.0 - s
        if moved > 0:
            pelvis.add([v.index], moved, "ADD")


def finalize_weights(garment: bpy.types.Object) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    garment.select_set(True)
    bpy.context.view_layer.objects.active = garment
    bpy.ops.object.mode_set(mode="WEIGHT_PAINT")
    bpy.ops.object.vertex_group_smooth(group_select_mode="ALL", factor=0.5, repeat=3)
    bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4)
    bpy.ops.object.vertex_group_normalize_all(lock_active=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    # Boş grupları temizle
    used = {garment.vertex_groups[g.group].name for v in garment.data.vertices
            for g in v.groups if g.weight > 0}
    for name in [vg.name for vg in garment.vertex_groups if vg.name not in used]:
        garment.vertex_groups.remove(garment.vertex_groups[name])


