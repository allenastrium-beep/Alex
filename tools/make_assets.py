# -*- coding: utf-8 -*-
"""
Alex · 远古猎人 — Blender 程序化资产生成脚本
用法：
    blender --background --python tools/make_assets.py
输出：assets/models/<species>.glb（Godot 自动导入）

坐标约定：build_part() 接受 Godot 坐标 (x=右, y=上, z=前)，
内部转换为 Blender 坐标。模型正面朝 Godot +Z。
"""
import bpy
import math
import os
from mathutils import Vector

OUT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "models")

# ---------- 场景清理 ----------

def clean_scene():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    for block in (bpy.data.meshes, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
        pass  # 保留数据块无妨，导出只取场景对象


def mat(color):
    m = bpy.data.materials.new("m")
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.95
    bsdf.inputs["Metallic"].default_value = 0.0
    return m


def add_part(collection, kind, loc, scale, color, rot=(0, 0, 0)):
    """kind: 'box'|'cyl'|'sph'|'cone'；loc/rot 为 Godot 坐标。"""
    # Godot(x,y,z) -> Blender(x,-z,y)
    bl_loc = (loc[0], -loc[2], loc[1])
    # 旋转：Godot 欧拉转 Blender 欧拉（x->x, y->-y? 简化：仅支持绕各轴小角度，
    # 这里把 Godot 的 (rx,ry,rz) 映射为 Blender (rx, -rz, ry) 近似）
    bl_rot = (rot[0], -rot[2], rot[1])
    if kind == 'box':
        bpy.ops.mesh.primitive_cube_add(location=bl_loc, rotation=bl_rot)
    elif kind == 'cyl':
        bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=scale[0], depth=scale[1],
                                            location=bl_loc, rotation=bl_rot)
        ob = bpy.context.object
        # 顶部半径（圆锥）
        if len(scale) > 2 and scale[2] >= 0:
            for v in ob.data.vertices:
                if v.co.z > 0:
                    v.co.x *= scale[2] / scale[0] if scale[0] else 1
                    v.co.y *= scale[2] / scale[0] if scale[0] else 1
    elif kind == 'cone':
        bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=scale[0], radius2=scale[1] if len(scale) > 1 else 0.0,
                                        depth=scale[2] if len(scale) > 2 else scale[0] * 2,
                                        location=bl_loc, rotation=bl_rot)
    else:
        bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=6, radius=scale[0],
                                             location=bl_loc, rotation=bl_rot)
    ob = bpy.context.object
    # scale: box 用 (w,h,l) -> Blender scale (w/2,h/2,l/2) 因为 cube 边长2
    if kind == 'box':
        ob.scale = (scale[0] / 2, scale[2] / 2, scale[1] / 2)
    elif kind == 'sph':
        ob.scale = (scale[1] if len(scale) > 1 else 1, scale[2] if len(scale) > 2 else 1, 1)
    ob.data.materials.append(mat(color))
    # 平面着色（低多边形风）
    for p in ob.data.polygons:
        p.use_smooth = False
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    for c in ob.users_collection:
        c.objects.unlink(ob)
    collection.objects.link(ob)
    return ob


def build_species(species_id):
    """返回 (parts, size_scale)。parts = list of (kind, loc, scale, color, rot)"""
    P = []
    def box(loc, size, color, rot=(0, 0, 0)): P.append(('box', loc, size, color, rot))
    def cyl(loc, r, h, color, rot=(0, 0, 0), top=-1): P.append(('cyl', loc, (r, h, top), color, rot))
    def sph(loc, r, color, scale=(1, 1, 1)): P.append(('sph', loc, (r, *scale), color, (0, 0, 0)))

    if species_id == 'wolf':
        box((0, .55, 0), (.5, .5, 1.3), (.55, .5, .45))
        box((0, .62, .75), (.42, .4, .42), (.55, .5, .45))
        box((0, .58, 1.05), (.2, .18, .3), (.75, .7, .62))
        for sx in (-1, 1):
            for sz in (-1, 1):
                cyl((.16 * sx, .25, .45 * sz), .07, .5, (.55, .5, .45))
        box((0, .6, -.85), (.1, .1, .5), (.55, .5, .45), (-.5, 0, 0))
    elif species_id == 'mammoth':
        box((0, 1.9, 0), (1.6, 1.7, 3.0), (.62, .58, .52))
        box((0, 1.5, 1.9), (1.4, 1.0, 1.4), (.8, .76, .68))
        box((0, 1.9, 2.9), (.9, .9, 1.0), (.62, .58, .52))
        cyl((0, 1.5, 3.6), .28, .9, (.62, .58, .52), (.9, 0, 0))
        cyl((0, 1.0, 3.85), .22, .8, (.62, .58, .52), (.4, 0, 0))
        cyl((0, .7, 3.75), .18, .7, (.62, .58, .52), (1.2, 0, 0))
        for sx in (-1, 1):
            cyl((.55 * sx, 1.2, 3.3), .09, 1.4, (.9, .87, .78), (1.9, 0, .4 * sx))
            for sz in (-1, 1):
                cyl((.65 * sx, .8, 1.1 * sz), .38, 1.6, (.62, .58, .52))
    elif species_id == 'woolly_rhino':
        box((0, 1.5, 0), (1.3, 1.5, 2.6), (.7, .66, .58))
        box((0, 1.9, 1.6), (1.1, .9, .9), (.7, .66, .58))
        box((0, 1.2, 1.9), (.8, .7, .9), (.85, .8, .7))
        cyl((0, 1.75, 2.5), .05, .7, (.85, .82, .75), (-.6, 0, 0), top=0)
        for sx in (-1, 1):
            for sz in (-1, 1):
                cyl((.5 * sx, .65, .85 * sz), .3, 1.3, (.7, .66, .58))
    elif species_id == 'aurochs':
        box((0, 1.3, 0), (1.1, 1.3, 2.4), (.35, .28, .22))
        box((0, 1.1, 1.5), (.9, .7, .9), (.5, .42, .34))
        box((0, 1.6, 1.9), (.6, .6, .7), (.35, .28, .22))
        for sx in (-1, 1):
            cyl((.4 * sx, 2.0, 2.0), .05, .7, (.8, .75, .65), (0, 0, -1.2 * sx), top=0)
            for sz in (-1, 1):
                cyl((.4 * sx, .65, .8 * sz), .22, 1.3, (.35, .28, .22))
    elif species_id == 'short_face_bear':
        box((0, 1.4, 0), (1.4, 1.5, 2.2), (.45, .36, .28))
        box((0, 1.5, 1.4), (1.0, .8, .8), (.45, .36, .28))
        box((0, 1.3, 1.9), (.7, .6, .6), (.6, .5, .4))
        sph((-.3, 2.1, 1.75), .16, (.45, .36, .28))
        sph((.3, 2.1, 1.75), .16, (.45, .36, .28))
        for sx in (-1, 1):
            for sz in (-1, 1):
                cyl((.55 * sx, .55, .7 * sz), .32, 1.1, (.45, .36, .28))
    elif species_id == 'ground_sloth':
        box((0, 1.1, 0), (1.6, 1.4, 2.6), (.5, .42, .3))
        box((0, .7, 0), (1.3, .8, 2.0), (.65, .55, .4))
        box((0, 1.2, 1.7), (.6, .6, .7), (.5, .42, .3))
        for sx in (-1, 1):
            cyl((.8 * sx, .7, 1.0), .18, 1.6, (.5, .42, .3), (.9, 0, 0))
            for sz in (-1, 1):
                cyl((.6 * sx, .45, .8 * sz), .28, .9, (.5, .42, .3))
    elif species_id == 'saber_tooth':
        box((0, .6, 0), (.5, .55, 1.4), (.6, .45, .3))
        box((0, .68, .85), (.45, .4, .45), (.6, .45, .3))
        box((0, .55, 1.15), (.25, .2, .25), (.78, .65, .5))
        cyl((-.08, .42, 1.15), .02, .25, (.95, .93, .85), (.4, 0, 0), top=0)
        cyl((.08, .42, 1.15), .02, .25, (.95, .93, .85), (.4, 0, 0), top=0)
        sph((-.15, .95, .8), .07, (.6, .45, .3))
        sph((.15, .95, .8), .07, (.6, .45, .3))
        box((0, .55, -.9), (.08, .5, .08), (.6, .45, .3), (-.8, 0, 0))
        for sx in (-1, 1):
            for sz in (-1, 1):
                cyl((.18 * sx, .25, .45 * sz), .08, .5, (.6, .45, .3))
    elif species_id == 'megalania':
        box((0, .55, 0), (.7, .6, 2.2), (.4, .5, .25))
        box((0, .6, 1.4), (.55, .5, .8), (.4, .5, .25))
        cyl((0, .55, -2.2), .06, 1.8, (.4, .5, .25))
        for sx in (-1, 1):
            for sz in (-1, 1):
                cyl((.45 * sx, .3, .7 * sz), .09, .6, (.4, .5, .25), (.8, 0, .5 * sx))
    elif species_id == 'alex':
        cyl((0, 1.0, 0), .28, .7, (.45, .55, .4))          # 外套
        sph((0, 1.62, 0), .22, (.95, .78, .6))            # 头
        sph((0, 1.66, -.03), .23, (.25, .18, .12), (1, .7, 1))  # 头发
        cyl((-.13, .45, 0), .09, .55, (.4, .35, .3))
        cyl((.13, .45, 0), .09, .55, (.4, .35, .3))
        cyl((-.36, 1.05, 0), .07, .5, (.45, .55, .4), (0, 0, .25))
        cyl((.36, 1.05, 0), .07, .5, (.45, .55, .4), (0, 0, -.25))
        box((.42, .85, .15), (.05, .3, .05), (.85, .78, .6))   # 刀柄
        box((.42, 1.07, .19), (.02, .28, .1), (.55, .58, .6), (.3, 0, 0))  # 刀刃
    return P


def export_species(species_id):
    clean_scene()
    coll = bpy.data.collections.new(species_id)
    bpy.context.scene.collection.children.link(coll)
    parts = build_species(species_id)
    objs = []
    for kind, loc, scale, color, rot in parts:
        objs.append(add_part(coll, kind, loc, scale, color, rot))
    # 合并为单 mesh 对象，原点在脚底中心
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    root = bpy.context.object
    root.name = species_id
    root.location = (0, 0, 0)
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, species_id + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB',
                              use_selection=False, export_yup=True)
    print("exported", path)


if __name__ == '__main__':
    for sid in ['wolf', 'mammoth', 'woolly_rhino', 'aurochs', 'short_face_bear',
                'ground_sloth', 'saber_tooth', 'megalania', 'alex']:
        export_species(sid)
    print("DONE")
