#!/usr/bin/env python3
"""
DARK DESIRE — Enhanced Sculpted Rigged GLTF 2.0 (.glb) Generator
Upgrades anime heroine silhouettes, layered faces/hair/couture outfits,
distinctive sculpted boss/enemy forms, ornate weapons, and architectural props.
"""

import json
import math
import os
import struct

OUT_ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets")


def v_sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def v_norm(a):
    l = math.sqrt(a[0] * a[0] + a[1] * a[1] + a[2] * a[2])
    if l < 1e-8:
        return (0.0, 1.0, 0.0)
    return (a[0] / l, a[1] / l, a[2] / l)


def v_cross(a, b):
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def quat_from_euler(rx, ry, rz):
    cx, sx = math.cos(rx * 0.5), math.sin(rx * 0.5)
    cy, sy = math.cos(ry * 0.5), math.sin(ry * 0.5)
    cz, sz = math.cos(rz * 0.5), math.sin(rz * 0.5)
    w = cx * cy * cz + sx * sy * sz
    x = sx * cy * cz - cx * sy * sz
    y = cx * sy * cz + sx * cy * sz
    z = cx * cy * sz - sx * sy * cz
    return [x, y, z, w]


def mat4_translate(x, y, z):
    return [
        1.0, 0.0, 0.0, 0.0,
        0.0, 1.0, 0.0, 0.0,
        0.0, 0.0, 1.0, 0.0,
        float(x), float(y), float(z), 1.0,
    ]


class MeshBuilder:
    def __init__(self):
        self.primitives = []

    def add_prim(self, mat_idx, pos, nrm, idx, joints, weights):
        self.primitives.append({
            "mat": mat_idx,
            "pos": pos,
            "nrm": nrm,
            "idx": idx,
            "joints": joints,
            "weights": weights,
        })

    def add_tapered_limb(self, mat_idx, p0, p1, r0x, r0z, r1x, r1z, segs=14, rings=6, j0=0, j1=0, bulge=0.0):
        pos, nrm, idx, jnt, wgt = [], [], [], [], []
        axis = v_sub(p1, p0)
        length = math.sqrt(axis[0] ** 2 + axis[1] ** 2 + axis[2] ** 2)
        up = v_norm(axis) if length > 1e-6 else (0.0, 1.0, 0.0)
        ref = (1.0, 0.0, 0.0) if abs(up[0]) < 0.85 else (0.0, 0.0, 1.0)
        tan_x = v_norm(v_cross(up, ref))
        tan_z = v_norm(v_cross(tan_x, up))

        for r in range(rings + 1):
            t = r / float(rings)
            cx = p0[0] + axis[0] * t
            cy = p0[1] + axis[1] * t
            cz = p0[2] + axis[2] * t
            rx = (r0x + (r1x - r0x) * t) * (1.0 + bulge * math.sin(t * math.pi))
            rz = (r0z + (r1z - r0z) * t) * (1.0 + bulge * math.sin(t * math.pi))
            w1 = t
            w0 = 1.0 - t
            for s in range(segs):
                ang = (2.0 * math.pi * s) / segs
                ca, sa = math.cos(ang), math.sin(ang)
                ox = tan_x[0] * (ca * rx) + tan_z[0] * (sa * rz)
                oy = tan_x[1] * (ca * rx) + tan_z[1] * (sa * rz)
                oz = tan_x[2] * (ca * rx) + tan_z[2] * (sa * rz)
                pos.append((cx + ox, cy + oy, cz + oz))
                nrm.append(v_norm((ox / max(rx, 1e-4), oy * 0.25, oz / max(rz, 1e-4))))
                jnt.append((j0, j1, 0, 0))
                wgt.append((w0, w1, 0.0, 0.0))

        for r in range(rings):
            for s in range(segs):
                sn = (s + 1) % segs
                a = r * segs + s
                b = r * segs + sn
                c = (r + 1) * segs + s
                d = (r + 1) * segs + sn
                idx.extend([a, c, b, b, c, d])

        c_bot = len(pos)
        pos.append(p0)
        nrm.append((-up[0], -up[1], -up[2]))
        jnt.append((j0, 0, 0, 0))
        wgt.append((1.0, 0.0, 0.0, 0.0))
        for s in range(segs):
            sn = (s + 1) % segs
            idx.extend([c_bot, s, sn])

        c_top = len(pos)
        pos.append(p1)
        nrm.append(up)
        jnt.append((j1, 0, 0, 0))
        wgt.append((1.0, 0.0, 0.0, 0.0))
        top_start = rings * segs
        for s in range(segs):
            sn = (s + 1) % segs
            idx.extend([c_top, top_start + sn, top_start + s])

        self.add_prim(mat_idx, pos, nrm, idx, jnt, wgt)

    def add_ellipsoid(self, mat_idx, center, radii, segs=16, rings=10, j=0, rot=(0.0, 0.0, 0.0)):
        pos, nrm, idx, jnt, wgt = [], [], [], [], []
        rx, ry, rz = radii
        cx_r, sx_r = math.cos(rot[0]), math.sin(rot[0])
        cy_r, sy_r = math.cos(rot[1]), math.sin(rot[1])
        for r in range(rings + 1):
            phi = math.pi * r / float(rings)
            sp, cp = math.sin(phi), math.cos(phi)
            for s in range(segs):
                theta = 2.0 * math.pi * s / float(segs)
                ct, st = math.cos(theta), math.sin(theta)
                lx, ly, lz = rx * sp * ct, ry * cp, rz * sp * st
                # Rotate X then Y
                ly1 = ly * cx_r - lz * sx_r
                lz1 = ly * sx_r + lz * cx_r
                lx2 = lx * cy_r + lz1 * sy_r
                lz2 = -lx * sy_r + lz1 * cy_r
                pos.append((center[0] + lx2, center[1] + ly1, center[2] + lz2))
                nx, ny, nz = sp * ct / max(rx, 1e-4), cp / max(ry, 1e-4), sp * st / max(rz, 1e-4)
                ny1 = ny * cx_r - nz * sx_r
                nz1 = ny * sx_r + nz * cx_r
                nx2 = nx * cy_r + nz1 * sy_r
                nz2 = -nx * sy_r + nz1 * cy_r
                nrm.append(v_norm((nx2, ny1, nz2)))
                jnt.append((j, 0, 0, 0))
                wgt.append((1.0, 0.0, 0.0, 0.0))
        for r in range(rings):
            for s in range(segs):
                sn = (s + 1) % segs
                a = r * segs + s
                b = r * segs + sn
                c = (r + 1) * segs + s
                d = (r + 1) * segs + sn
                idx.extend([a, b, c, b, d, c])
        self.add_prim(mat_idx, pos, nrm, idx, jnt, wgt)

    def add_box(self, mat_idx, center, size, j=0):
        hx, hy, hz = size[0] * 0.5, size[1] * 0.5, size[2] * 0.5
        cx, cy, cz = center
        faces = [
            ((0, 0, 1), [(-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz)]),
            ((0, 0, -1), [(hx, -hy, -hz), (-hx, -hy, -hz), (-hx, hy, -hz), (hx, hy, -hz)]),
            ((1, 0, 0), [(hx, -hy, hz), (hx, -hy, -hz), (hx, hy, -hz), (hx, hy, hz)]),
            ((-1, 0, 0), [(-hx, -hy, -hz), (-hx, -hy, hz), (-hx, hy, hz), (-hx, hy, -hz)]),
            ((0, 1, 0), [(-hx, hy, hz), (hx, hy, hz), (hx, hy, -hz), (-hx, hy, -hz)]),
            ((0, -1, 0), [(-hx, -hy, -hz), (hx, -hy, -hz), (hx, -hy, hz), (-hx, -hy, hz)]),
        ]
        pos, nrm, idx, jnt, wgt = [], [], [], [], []
        for fn, verts in faces:
            base = len(pos)
            for vx, vy, vz in verts:
                pos.append((cx + vx, cy + vy, cz + vz))
                nrm.append(fn)
                jnt.append((j, 0, 0, 0))
                wgt.append((1.0, 0.0, 0.0, 0.0))
            idx.extend([base, base + 1, base + 2, base, base + 2, base + 3])
        self.add_prim(mat_idx, pos, nrm, idx, jnt, wgt)

    def add_cone_blade(self, mat_idx, p0, p1, w0, d0, w1, d1, j=0):
        pos, nrm, idx, jnt, wgt = [], [], [], [], []
        for pt, rw, rd in [(p0, w0, d0), (p1, w1, d1)]:
            pts = [
                (pt[0] + rw, pt[1], pt[2]),
                (pt[0], pt[1], pt[2] + rd),
                (pt[0] - rw, pt[1], pt[2]),
                (pt[0], pt[1], pt[2] - rd),
            ]
            ns = [(1, 0, 0), (0, 0, 1), (-1, 0, 0), (0, 0, -1)]
            for p, n in zip(pts, ns):
                pos.append(p)
                nrm.append(n)
                jnt.append((j, 0, 0, 0))
                wgt.append((1.0, 0.0, 0.0, 0.0))
        for s in range(4):
            sn = (s + 1) % 4
            idx.extend([s, s + 4, sn, sn, s + 4, sn + 4])
        self.add_prim(mat_idx, pos, nrm, idx, jnt, wgt)

    def add_torus(self, mat_idx, center, major_r, minor_r, segs=18, rings=8, j=0, tilt_x=0.0):
        pos, nrm, idx, jnt, wgt = [], [], [], [], []
        cx_t, sx_t = math.cos(tilt_x), math.sin(tilt_x)
        for i in range(segs):
            u = 2.0 * math.pi * i / segs
            cu, su = math.cos(u), math.sin(u)
            for k in range(rings):
                v = 2.0 * math.pi * k / rings
                cv, sv = math.cos(v), math.sin(v)
                lx = (major_r + minor_r * cv) * cu
                ly = minor_r * sv
                lz = (major_r + minor_r * cv) * su
                ly1 = ly * cx_t - lz * sx_t
                lz1 = ly * sx_t + lz * cx_t
                pos.append((center[0] + lx, center[1] + ly1, center[2] + lz1))
                nx, ny, nz = cv * cu, sv, cv * su
                ny1 = ny * cx_t - nz * sx_t
                nz1 = ny * sx_t + nz * cx_t
                nrm.append(v_norm((nx, ny1, nz1)))
                jnt.append((j, 0, 0, 0))
                wgt.append((1.0, 0.0, 0.0, 0.0))
        for i in range(segs):
            inext = (i + 1) % segs
            for k in range(rings):
                knext = (k + 1) % rings
                a = i * rings + k
                b = inext * rings + k
                c = i * rings + knext
                d = inext * rings + knext
                idx.extend([a, b, c, b, d, c])
        self.add_prim(mat_idx, pos, nrm, idx, jnt, wgt)


def build_glb(filepath, materials, joints, mesh_builder, animations=None):
    bin_buf = bytearray()
    buffer_views = []
    accessors = []

    def push_bytes(raw: bytes, target=None):
        while len(bin_buf) % 4 != 0:
            bin_buf.append(0)
        offset = len(bin_buf)
        bin_buf.extend(raw)
        bv = {"buffer": 0, "byteOffset": offset, "byteLength": len(raw)}
        if target is not None:
            bv["target"] = target
        bv_idx = len(buffer_views)
        buffer_views.append(bv)
        return bv_idx

    def add_accessor(bv_idx, comp_type, count, acc_type, min_v=None, max_v=None):
        acc = {"bufferView": bv_idx, "componentType": comp_type, "count": count, "type": acc_type}
        if min_v is not None:
            acc["min"] = min_v
        if max_v is not None:
            acc["max"] = max_v
        idx = len(accessors)
        accessors.append(acc)
        return idx

    gltf_mats = []
    for m in materials:
        mat = {
            "name": m["name"],
            "pbrMetallicRoughness": {
                "baseColorFactor": m["color"],
                "metallicFactor": m.get("metallic", 0.15),
                "roughnessFactor": m.get("roughness", 0.55),
            },
            "doubleSided": m.get("doubleSided", True),
        }
        if "emissive" in m:
            mat["emissiveFactor"] = m["emissive"]
        gltf_mats.append(mat)

    gltf_prims = []
    has_skin = len(joints) > 0
    for prim in mesh_builder.primitives:
        pos_list = prim["pos"]
        nrm_list = prim["nrm"]
        idx_list = prim["idx"]
        jnt_list = prim["joints"]
        wgt_list = prim["weights"]

        min_p = [min(p[i] for p in pos_list) for i in range(3)]
        max_p = [max(p[i] for p in pos_list) for i in range(3)]

        pos_bytes = b"".join(struct.pack("<3f", *p) for p in pos_list)
        nrm_bytes = b"".join(struct.pack("<3f", *n) for n in nrm_list)
        idx_bytes = b"".join(struct.pack("<I", i) for i in idx_list)

        acc_pos = add_accessor(push_bytes(pos_bytes, 34962), 5126, len(pos_list), "VEC3", min_p, max_p)
        acc_nrm = add_accessor(push_bytes(nrm_bytes, 34962), 5126, len(nrm_list), "VEC3")
        acc_idx = add_accessor(push_bytes(idx_bytes, 34963), 5125, len(idx_list), "SCALAR")

        attrs = {"POSITION": acc_pos, "NORMAL": acc_nrm}
        if has_skin:
            jnt_bytes = b"".join(struct.pack("<4H", *j) for j in jnt_list)
            wgt_bytes = b"".join(struct.pack("<4f", *w) for w in wgt_list)
            attrs["JOINTS_0"] = add_accessor(push_bytes(jnt_bytes, 34962), 5123, len(jnt_list), "VEC4")
            attrs["WEIGHTS_0"] = add_accessor(push_bytes(wgt_bytes, 34962), 5126, len(wgt_list), "VEC4")

        gltf_prims.append({"attributes": attrs, "indices": acc_idx, "material": prim["mat"]})

    nodes = []
    root_children = []
    joint_node_indices = []
    if has_skin:
        for i, j in enumerate(joints):
            parent = j["parent"]
            if parent == -1:
                local_t = j["pos"]
                root_children.append(1 + i)
            else:
                p_pos = joints[parent]["pos"]
                local_t = (j["pos"][0] - p_pos[0], j["pos"][1] - p_pos[1], j["pos"][2] - p_pos[2])
            nodes.append({
                "name": j["name"],
                "translation": [float(local_t[0]), float(local_t[1]), float(local_t[2])],
                "rotation": [0.0, 0.0, 0.0, 1.0],
                "children": [],
            })
            joint_node_indices.append(1 + i)

        for i, j in enumerate(joints):
            if j["parent"] != -1:
                nodes[j["parent"]]["children"].append(1 + i)
        for n in nodes:
            if not n["children"]:
                del n["children"]

        mesh_node_idx = 1 + len(joints)
        root_children.append(mesh_node_idx)
        nodes.insert(0, {"name": "Root", "children": root_children})
        nodes.append({"name": "CharacterMesh", "mesh": 0, "skin": 0})

        ibm_bytes = b""
        for j in joints:
            ibm_bytes += struct.pack("<16f", *mat4_translate(-j["pos"][0], -j["pos"][1], -j["pos"][2]))
        acc_ibm = add_accessor(push_bytes(ibm_bytes), 5126, len(joints), "MAT4")
        skins = [{"inverseBindMatrices": acc_ibm, "joints": joint_node_indices, "skeleton": joint_node_indices[0]}]
    else:
        nodes = [{"name": "MeshNode", "mesh": 0}]
        skins = []

    gltf_anims = []
    if animations and has_skin:
        name_to_node = {j["name"]: 1 + i for i, j in enumerate(joints)}
        for anim in animations:
            samplers, channels = [], []
            for track in anim["tracks"]:
                target_node = name_to_node.get(track["joint"])
                if target_node is None:
                    continue
                times = track["times"]
                acc_t = add_accessor(push_bytes(b"".join(struct.pack("<f", t) for t in times)), 5126, len(times), "SCALAR", [min(times)], [max(times)])
                v_bytes = b"".join(struct.pack("<4f", *v) for v in track["values"])
                acc_v = add_accessor(push_bytes(v_bytes), 5126, len(times), "VEC4")
                s_idx = len(samplers)
                samplers.append({"input": acc_t, "interpolation": "LINEAR", "output": acc_v})
                channels.append({"sampler": s_idx, "target": {"node": target_node, "path": "rotation"}})
            if channels:
                gltf_anims.append({"name": anim["name"], "samplers": samplers, "channels": channels})

    gltf = {
        "asset": {"version": "2.0", "generator": "DARK_DESIRE_AssetGen_2.0"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": nodes,
        "meshes": [{"name": "Mesh", "primitives": gltf_prims}],
        "materials": gltf_mats,
        "buffers": [{"byteLength": len(bin_buf)}],
        "bufferViews": buffer_views,
        "accessors": accessors,
    }
    if skins:
        gltf["skins"] = skins
    if gltf_anims:
        gltf["animations"] = gltf_anims

    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4 != 0:
        json_bytes += b" "
    while len(bin_buf) % 4 != 0:
        bin_buf.append(0)

    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_buf)
    header = struct.pack("<3I", 0x46546C67, 2, total_len)
    json_chunk = struct.pack("<2I", len(json_bytes), 0x4E4F534A) + json_bytes
    bin_chunk = struct.pack("<2I", len(bin_buf), 0x004E4942) + bytes(bin_buf)

    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    with open(filepath, "wb") as f:
        f.write(header + json_chunk + bin_chunk)


HUMANOID_JOINTS = [
    {"name": "Hips", "parent": -1, "pos": (0.0, 0.96, 0.0)},          # 0
    {"name": "Spine", "parent": 0, "pos": (0.0, 1.12, 0.0)},          # 1
    {"name": "Chest", "parent": 1, "pos": (0.0, 1.32, 0.0)},          # 2
    {"name": "Neck", "parent": 2, "pos": (0.0, 1.48, 0.0)},           # 3
    {"name": "Head", "parent": 3, "pos": (0.0, 1.60, 0.0)},           # 4
    {"name": "UpperArm_L", "parent": 2, "pos": (0.17, 1.41, 0.0)},    # 5
    {"name": "Forearm_L", "parent": 5, "pos": (0.32, 1.24, 0.0)},     # 6
    {"name": "Hand_L", "parent": 6, "pos": (0.42, 1.06, 0.04)},       # 7
    {"name": "UpperArm_R", "parent": 2, "pos": (-0.17, 1.41, 0.0)},   # 8
    {"name": "Forearm_R", "parent": 8, "pos": (-0.32, 1.24, 0.0)},    # 9
    {"name": "Hand_R", "parent": 9, "pos": (-0.42, 1.06, 0.04)},      # 10
    {"name": "Thigh_L", "parent": 0, "pos": (0.095, 0.92, 0.0)},      # 11
    {"name": "Calf_L", "parent": 11, "pos": (0.095, 0.50, 0.0)},      # 12
    {"name": "Thigh_R", "parent": 0, "pos": (-0.095, 0.92, 0.0)},     # 13
    {"name": "Calf_R", "parent": 13, "pos": (-0.095, 0.50, 0.0)},     # 14
    {"name": "HairTail", "parent": 4, "pos": (0.0, 1.64, -0.10)},     # 15
]


def make_anim(name, dur, joint_keyframes):
    tracks = []
    for jname, kfs in joint_keyframes.items():
        times = [kf[0] * dur for kf in kfs]
        vals = [quat_from_euler(*kf[1]) for kf in kfs]
        tracks.append({"joint": jname, "path": "rotation", "times": times, "values": vals})
    return {"name": name, "tracks": tracks}


def build_humanoid_animations():
    return [
        make_anim("Idle", 1.8, {
            "Chest": [(0.0, (0.03, 0, 0)), (0.5, (0.07, 0, 0)), (1.0, (0.03, 0, 0))],
            "UpperArm_R": [(0.0, (0.08, 0, -0.16)), (0.5, (0.14, 0, -0.20)), (1.0, (0.08, 0, -0.16))],
            "UpperArm_L": [(0.0, (0.08, 0, 0.16)), (0.5, (0.14, 0, 0.20)), (1.0, (0.08, 0, 0.16))],
            "HairTail": [(0.0, (0.08, 0, -0.04)), (0.5, (0.16, 0, 0.04)), (1.0, (0.08, 0, -0.04))],
        }),
        make_anim("Walk", 0.85, {
            "Hips": [(0.0, (0, 0.06, 0)), (0.5, (0, -0.06, 0)), (1.0, (0, 0.06, 0))],
            "Thigh_L": [(0.0, (-0.45, 0, 0)), (0.5, (0.45, 0, 0)), (1.0, (-0.45, 0, 0))],
            "Thigh_R": [(0.0, (0.45, 0, 0)), (0.5, (-0.45, 0, 0)), (1.0, (0.45, 0, 0))],
            "Calf_L": [(0.0, (0.12, 0, 0)), (0.25, (0.55, 0, 0)), (0.5, (0.1, 0, 0)), (1.0, (0.12, 0, 0))],
            "Calf_R": [(0.0, (0.1, 0, 0)), (0.5, (0.12, 0, 0)), (0.75, (0.55, 0, 0)), (1.0, (0.1, 0, 0))],
            "UpperArm_L": [(0.0, (0.35, 0, 0.14)), (0.5, (-0.35, 0, 0.14)), (1.0, (0.35, 0, 0.14))],
            "UpperArm_R": [(0.0, (-0.35, 0, -0.14)), (0.5, (0.35, 0, -0.14)), (1.0, (-0.35, 0, -0.14))],
        }),
        make_anim("Run", 0.54, {
            "Spine": [(0.0, (0.25, 0, 0)), (1.0, (0.25, 0, 0))],
            "Thigh_L": [(0.0, (-0.85, 0, 0)), (0.5, (0.75, 0, 0)), (1.0, (-0.85, 0, 0))],
            "Thigh_R": [(0.0, (0.75, 0, 0)), (0.5, (-0.85, 0, 0)), (1.0, (0.75, 0, 0))],
            "Calf_L": [(0.0, (0.2, 0, 0)), (0.25, (0.95, 0, 0)), (0.5, (0.2, 0, 0)), (1.0, (0.2, 0, 0))],
            "Calf_R": [(0.0, (0.2, 0, 0)), (0.5, (0.2, 0, 0)), (0.75, (0.95, 0, 0)), (1.0, (0.2, 0, 0))],
            "UpperArm_L": [(0.0, (0.75, 0, 0.18)), (0.5, (-0.75, 0, 0.18)), (1.0, (0.75, 0, 0.18))],
            "UpperArm_R": [(0.0, (-0.75, 0, -0.18)), (0.5, (0.75, 0, -0.18)), (1.0, (-0.75, 0, -0.18))],
        }),
        make_anim("Jump", 0.45, {
            "Spine": [(0.0, (-0.1, 0, 0)), (1.0, (0.08, 0, 0))],
            "Thigh_L": [(0.0, (-0.6, 0, 0)), (1.0, (-0.35, 0, 0))],
            "Calf_L": [(0.0, (0.9, 0, 0)), (1.0, (0.5, 0, 0))],
            "UpperArm_L": [(0.0, (-1.1, 0, 0.4)), (1.0, (-0.8, 0, 0.35))],
            "UpperArm_R": [(0.0, (-1.1, 0, -0.4)), (1.0, (-0.8, 0, -0.35))],
        }),
        make_anim("Fall", 0.5, {
            "Thigh_L": [(0.0, (-0.3, 0, 0.1)), (0.5, (-0.4, 0, 0.1)), (1.0, (-0.3, 0, 0.1))],
            "UpperArm_L": [(0.0, (-0.5, 0, 0.7)), (0.5, (-0.6, 0, 0.8)), (1.0, (-0.5, 0, 0.7))],
            "UpperArm_R": [(0.0, (-0.5, 0, -0.7)), (0.5, (-0.6, 0, -0.8)), (1.0, (-0.5, 0, -0.7))],
        }),
        make_anim("Dodge", 0.34, {
            "Spine": [(0.0, (0.55, 0, 0)), (0.5, (0.78, 0, 0)), (1.0, (0.1, 0, 0))],
            "UpperArm_L": [(0.0, (0.6, 0, 0.3)), (1.0, (0.1, 0, 0.2))],
            "UpperArm_R": [(0.0, (0.6, 0, -0.3)), (1.0, (0.1, 0, -0.2))],
            "Thigh_L": [(0.0, (-0.75, 0, 0)), (1.0, (0.0, 0, 0))],
        }),
        make_anim("Attack1", 0.36, {
            "Spine": [(0.0, (0.1, -0.5, 0)), (0.45, (0.28, 0.70, 0)), (1.0, (0.05, 0, 0))],
            "UpperArm_R": [(0.0, (-1.2, -0.6, -0.9)), (0.45, (-0.6, 0.9, 0.4)), (1.0, (0.08, 0, -0.16))],
            "Forearm_R": [(0.0, (-0.8, 0, 0)), (0.45, (-0.2, 0, 0)), (1.0, (-0.25, 0, 0))],
            "UpperArm_L": [(0.0, (0.3, 0, 0.4)), (0.45, (0.5, 0, 0.6)), (1.0, (0.08, 0, 0.16))],
        }),
        make_anim("Attack2", 0.38, {
            "Spine": [(0.0, (0.15, 0.65, 0)), (0.45, (0.24, -0.80, 0)), (1.0, (0.05, 0, 0))],
            "UpperArm_R": [(0.0, (-0.4, 1.0, 0.4)), (0.45, (-0.9, -0.9, -0.9)), (1.0, (0.08, 0, -0.16))],
            "UpperArm_L": [(0.0, (-0.6, 0.5, 0.4)), (0.45, (-0.4, -0.5, 0.6)), (1.0, (0.08, 0, 0.16))],
        }),
        make_anim("Attack3", 0.46, {
            "Hips": [(0.0, (0, 0, 0)), (0.5, (0, 3.14, 0)), (1.0, (0, 6.28, 0))],
            "Spine": [(0.0, (0.2, 0, 0)), (0.5, (0.32, 0, 0)), (1.0, (0.05, 0, 0))],
            "UpperArm_R": [(0.0, (-0.9, 0, -1.2)), (0.5, (-0.9, 0, -1.3)), (1.0, (0.08, 0, -0.16))],
            "UpperArm_L": [(0.0, (-0.9, 0, 1.2)), (0.5, (-0.9, 0, 1.3)), (1.0, (0.08, 0, 0.16))],
        }),
        make_anim("HeavyAttack", 0.58, {
            "Spine": [(0.0, (-0.38, 0, 0)), (0.4, (-0.42, 0, 0)), (0.7, (0.58, 0, 0)), (1.0, (0.05, 0, 0))],
            "UpperArm_R": [(0.0, (-2.5, 0, -0.2)), (0.4, (-2.6, 0, -0.2)), (0.7, (0.2, 0, -0.2)), (1.0, (0.08, 0, -0.16))],
            "UpperArm_L": [(0.0, (-2.3, 0, 0.2)), (0.4, (-2.4, 0, 0.2)), (0.7, (0.2, 0, 0.2)), (1.0, (0.08, 0, 0.16))],
        }),
        make_anim("Special", 0.52, {
            "Spine": [(0.0, (-0.25, 0, 0)), (0.45, (0.38, 0, 0)), (1.0, (0.05, 0, 0))],
            "UpperArm_R": [(0.0, (-1.2, 0, -0.8)), (0.45, (-1.4, 0, 0.1)), (1.0, (0.08, 0, -0.16))],
            "UpperArm_L": [(0.0, (-1.2, 0, 0.8)), (0.45, (-1.4, 0, -0.1)), (1.0, (0.08, 0, 0.16))],
        }),
        make_anim("Ultimate", 1.05, {
            "Hips": [(0.0, (0, 0, 0)), (0.4, (0, 3.14, 0)), (0.8, (0, 6.28, 0)), (1.0, (0, 6.28, 0))],
            "Spine": [(0.0, (-0.35, 0, 0)), (0.45, (-0.4, 0, 0)), (0.75, (0.6, 0, 0)), (1.0, (0.05, 0, 0))],
            "UpperArm_R": [(0.0, (-2.4, 0, -0.8)), (0.5, (-2.6, 0, -0.3)), (0.75, (0.2, 0, -0.4)), (1.0, (0.08, 0, -0.16))],
            "UpperArm_L": [(0.0, (-2.4, 0, 0.8)), (0.5, (-2.6, 0, 0.3)), (0.75, (0.2, 0, 0.4)), (1.0, (0.08, 0, 0.16))],
        }),
        make_anim("Hit", 0.30, {
            "Spine": [(0.0, (-0.38, 0, 0)), (0.5, (-0.46, 0, 0.12)), (1.0, (0.0, 0, 0))],
            "Head": [(0.0, (-0.3, 0, 0)), (1.0, (0.0, 0, 0))],
        }),
        make_anim("Telegraph", 0.65, {
            "Spine": [(0.0, (-0.35, -0.4, 0)), (0.7, (-0.45, -0.5, 0)), (1.0, (-0.35, -0.4, 0))],
            "UpperArm_R": [(0.0, (-2.2, 0, -0.6)), (0.7, (-2.5, 0, -0.7)), (1.0, (-2.2, 0, -0.6))],
        }),
        make_anim("Death", 0.9, {
            "Hips": [(0.0, (0, 0, 0)), (0.6, (-1.2, 0, 0)), (1.0, (-1.52, 0, 0))],
            "UpperArm_L": [(0.0, (0, 0, 0.3)), (1.0, (-0.4, 0, 1.1))],
            "UpperArm_R": [(0.0, (0, 0, -0.3)), (1.0, (-0.4, 0, -1.1))],
        }),
        make_anim("Victory", 1.2, {
            "Spine": [(0.0, (0, 0, 0)), (0.5, (-0.12, 0.15, 0)), (1.0, (-0.08, 0.1, 0))],
            "UpperArm_R": [(0.0, (0, 0, -0.2)), (0.5, (-2.3, 0, -0.35)), (1.0, (-2.1, 0, -0.3))],
        }),
    ]


def create_female_heroine(cfg, filepath):
    """
    Sculpted adult (21+) anime heroine with distinct couture silhouette,
    expressive layered anime eyes/brows/lips, multi-strand hair, heeled boots, and signature weapons.
    """
    # 0:Skin, 1:OutfitMain, 2:TrimGold/Silver, 3:Hair, 4:IrisGlow, 5:Boots/DarkLeather, 6:Weapon, 7:EyeDark/Lashes, 8:LipRose
    mats = [
        {"name": "Skin", "color": cfg["skin"], "metallic": 0.02, "roughness": 0.48},
        {"name": "OutfitMain", "color": cfg["outfit_main"], "metallic": 0.22, "roughness": 0.38},
        {"name": "OutfitTrim", "color": cfg["outfit_trim"], "metallic": 0.72, "roughness": 0.24},
        {"name": "Hair", "color": cfg["hair"], "metallic": 0.15, "roughness": 0.34},
        {"name": "GlowEyes", "color": cfg["glow"], "emissive": cfg["glow"][:3], "metallic": 0.1, "roughness": 0.15},
        {"name": "BootsLeather", "color": cfg["boots"], "metallic": 0.35, "roughness": 0.28},
        {"name": "WeaponMat", "color": cfg["weapon_col"], "emissive": cfg["weapon_emissive"], "metallic": 0.80, "roughness": 0.18},
        {"name": "Lashes", "color": [0.06, 0.04, 0.08, 1.0], "metallic": 0.05, "roughness": 0.4},
        {"name": "Lips", "color": [0.78, 0.24, 0.34, 1.0], "metallic": 0.15, "roughness": 0.25},
    ]

    mb = MeshBuilder()
    # Sculpted Pelvis, Hourglass Waist, Chest, and Collarbone
    mb.add_ellipsoid(1, (0, 0.94, 0), (0.145, 0.085, 0.115), segs=16, rings=8, j=0)
    mb.add_tapered_limb(1, (0, 0.94, 0), (0, 1.12, 0), 0.135, 0.105, 0.088, 0.072, segs=16, rings=5, j0=0, j1=1, bulge=-0.04)
    mb.add_tapered_limb(1, (0, 1.12, 0), (0, 1.38, 0), 0.088, 0.072, 0.142, 0.098, segs=16, rings=5, j0=1, j1=2, bulge=0.08)
    # Upper decolletage skin window
    mb.add_ellipsoid(0, (0, 1.39, 0.045), (0.095, 0.055, 0.065), segs=14, rings=8, j=2)
    # Adult bust contour + metallic underbust corset clasp
    mb.add_ellipsoid(1, (0.058, 1.29, 0.088), (0.066, 0.064, 0.074), segs=14, rings=8, j=2)
    mb.add_ellipsoid(1, (-0.058, 1.29, 0.088), (0.066, 0.064, 0.074), segs=14, rings=8, j=2)
    mb.add_torus(2, (0, 1.09, 0), 0.095, 0.015, segs=16, rings=6, j=1)
    # Choker on neck
    mb.add_torus(2, (0, 1.46, 0), 0.045, 0.009, segs=12, rings=6, j=3)

    # Distinct Couture Silhouette per Heroine
    ss = cfg["skirt_style"]
    if ss == "asym_coat":
        # Open-front gothic crimson coat tails + thigh garter belt
        mb.add_tapered_limb(1, (0, 0.56, -0.04), (0, 0.96, -0.02), 0.24, 0.14, 0.145, 0.11, segs=16, rings=5, j0=0, j1=0)
        mb.add_cone_blade(2, (0.14, 0.95, 0.02), (0.28, 0.38, -0.14), 0.07, 0.025, 0.015, 0.008, j=0)
        mb.add_cone_blade(2, (-0.14, 0.95, 0.02), (-0.28, 0.38, -0.14), 0.07, 0.025, 0.015, 0.008, j=0)
    elif ss == "reaper_bodysuit":
        # Sleek open-hip assassin tunic + flowing back shadow scarf
        mb.add_tapered_limb(1, (0, 0.78, 0.0), (0, 0.96, 0.0), 0.165, 0.125, 0.14, 0.11, segs=14, rings=4, j0=0, j1=0)
        mb.add_cone_blade(2, (0.0, 1.42, -0.11), (0.12, 0.42, -0.34), 0.11, 0.02, 0.03, 0.01, j=2)
        mb.add_torus(2, (0.095, 0.74, 0), 0.068, 0.010, segs=12, rings=6, j=11)
    elif ss == "slit_gown":
        # Royal high-slit arcane gown + gold mantle collar
        mb.add_tapered_limb(1, (0, 0.36, -0.05), (0, 0.96, -0.01), 0.28, 0.18, 0.148, 0.115, segs=18, rings=5, j0=0, j1=0)
        mb.add_torus(2, (0, 1.41, 0), 0.16, 0.018, segs=18, rings=6, j=2, tilt_x=0.18)
        mb.add_cone_blade(2, (0, 0.95, 0.11), (0, 0.62, 0.16), 0.05, 0.015, 0.01, 0.008, j=0)
    elif ss == "valkyrie_tassets":
        # Armored Valkyrie corset + winged hip tassets + sweeping cape
        mb.add_cone_blade(2, (0.16, 0.98, 0.02), (0.28, 0.56, 0.0), 0.08, 0.09, 0.03, 0.04, j=0)
        mb.add_cone_blade(2, (-0.16, 0.98, 0.02), (-0.28, 0.56, 0.0), 0.08, 0.09, 0.03, 0.04, j=0)
        mb.add_cone_blade(1, (0, 1.44, -0.10), (0, 0.34, -0.38), 0.26, 0.025, 0.36, 0.015, j=2)
    elif ss == "dancer_ribbons":
        # Flowing sheer energy ribbons + scalloped dancer hip sash
        mb.add_tapered_limb(4, (0, 0.72, 0), (0, 0.95, 0), 0.19, 0.15, 0.14, 0.11, segs=14, rings=3, j0=0, j1=0)
        mb.add_cone_blade(4, (0.17, 1.32, -0.08), (0.44, 0.44, -0.26), 0.05, 0.015, 0.01, 0.008, j=2)
        mb.add_cone_blade(4, (-0.17, 1.32, -0.08), (-0.44, 0.44, -0.26), 0.05, 0.015, 0.01, 0.008, j=2)

    # Neck & Sculpted Anime Head (heart-shaped jaw + cheek contour)
    mb.add_tapered_limb(0, (0, 1.38, 0), (0, 1.52, 0), 0.040, 0.040, 0.036, 0.036, segs=12, rings=3, j0=2, j1=3)
    mb.add_ellipsoid(0, (0, 1.635, 0.01), (0.098, 0.118, 0.104), segs=18, rings=12, j=4)
    mb.add_ellipsoid(0, (0, 1.565, 0.032), (0.062, 0.060, 0.075), segs=14, rings=8, j=4) # Chin/jawline
    # Expressive Anime Eyes (upper lash arc, glowing iris, dark pupil, rose lips)
    for side in [1, -1]:
        mb.add_ellipsoid(7, (side * 0.041, 1.648, 0.098), (0.024, 0.007, 0.012), segs=10, rings=5, j=4)
        mb.add_ellipsoid(4, (side * 0.041, 1.628, 0.099), (0.020, 0.023, 0.012), segs=10, rings=6, j=4)
        mb.add_ellipsoid(7, (side * 0.041, 1.628, 0.108), (0.010, 0.012, 0.006), segs=8, rings=4, j=4)
    mb.add_ellipsoid(8, (0, 1.565, 0.103), (0.018, 0.006, 0.008), segs=8, rings=4, j=4)

    # Rich Multi-Layer Hair Crown + Swept Bangs + Side Framing Locks
    mb.add_ellipsoid(3, (0, 1.67, -0.018), (0.114, 0.122, 0.122), segs=16, rings=10, j=4)
    for bx, tipx, tipz in [(0.0, 0.02, 0.125), (0.045, 0.075, 0.115), (-0.045, -0.075, 0.115)]:
        mb.add_cone_blade(3, (bx, 1.75, 0.09), (tipx, 1.62, tipz), 0.030, 0.018, 0.005, 0.005, j=4)
    # Face-framing side locks
    mb.add_tapered_limb(3, (0.095, 1.66, 0.04), (0.098, 1.44, 0.06), 0.026, 0.018, 0.008, 0.008, segs=8, rings=3, j0=4, j1=4)
    mb.add_tapered_limb(3, (-0.095, 1.66, 0.04), (-0.098, 1.44, 0.06), 0.026, 0.018, 0.008, 0.008, segs=8, rings=3, j0=4, j1=4)

    hs = cfg["hair_style"]
    if hs == "twin_tails":
        mb.add_torus(2, (0.11, 1.68, -0.05), 0.028, 0.010, segs=10, rings=5, j=4)
        mb.add_torus(2, (-0.11, 1.68, -0.05), 0.028, 0.010, segs=10, rings=5, j=4)
        mb.add_tapered_limb(3, (0.11, 1.68, -0.05), (0.26, 1.05, -0.20), 0.044, 0.044, 0.012, 0.012, segs=10, rings=5, j0=4, j1=15, bulge=0.18)
        mb.add_tapered_limb(3, (-0.11, 1.68, -0.05), (-0.26, 1.05, -0.20), 0.044, 0.044, 0.012, 0.012, segs=10, rings=5, j0=4, j1=15, bulge=0.18)
    elif hs == "sleek_bob":
        mb.add_tapered_limb(3, (0, 1.48, -0.04), (0, 1.69, -0.04), 0.125, 0.115, 0.115, 0.115, segs=14, rings=4, j0=15, j1=4, bulge=0.06)
    elif hs == "empress_long":
        mb.add_tapered_limb(3, (0, 0.94, -0.14), (0, 1.68, -0.05), 0.17, 0.065, 0.115, 0.10, segs=14, rings=5, j0=15, j1=4, bulge=0.08)
        mb.add_torus(2, (0, 1.75, 0.0), 0.105, 0.012, segs=16, rings=6, j=4)
        mb.add_cone_blade(2, (0.06, 1.76, 0.03), (0.15, 1.94, 0.0), 0.02, 0.02, 0.004, 0.004, j=4)
        mb.add_cone_blade(2, (-0.06, 1.76, 0.03), (-0.15, 1.94, 0.0), 0.02, 0.02, 0.004, 0.004, j=4)
    elif hs == "valkyrie_braid":
        mb.add_tapered_limb(3, (0, 1.06, -0.15), (0, 1.66, -0.08), 0.028, 0.028, 0.062, 0.058, segs=10, rings=6, j0=15, j1=4, bulge=0.12)
        mb.add_cone_blade(2, (0.10, 1.70, 0.0), (0.24, 1.88, -0.08), 0.015, 0.038, 0.004, 0.01, j=4)
        mb.add_cone_blade(2, (-0.10, 1.70, 0.0), (-0.24, 1.88, -0.08), 0.015, 0.038, 0.004, 0.01, j=4)
    elif hs == "twin_buns":
        mb.add_ellipsoid(3, (0.11, 1.77, -0.04), (0.056, 0.056, 0.056), segs=12, rings=8, j=4)
        mb.add_ellipsoid(3, (-0.11, 1.77, -0.04), (0.056, 0.056, 0.056), segs=12, rings=8, j=4)
        mb.add_torus(2, (0.11, 1.77, -0.04), 0.058, 0.009, segs=12, rings=5, j=4)
        mb.add_torus(2, (-0.11, 1.77, -0.04), 0.058, 0.009, segs=12, rings=5, j=4)
        mb.add_tapered_limb(3, (0, 1.24, -0.12), (0, 1.64, -0.06), 0.038, 0.025, 0.08, 0.05, segs=10, rings=4, j0=15, j1=4)

    if cfg.get("pauldrons"):
        mb.add_ellipsoid(2, (0.18, 1.43, 0.0), (0.088, 0.048, 0.082), segs=12, rings=6, j=2)
        mb.add_ellipsoid(2, (-0.18, 1.43, 0.0), (0.088, 0.048, 0.082), segs=12, rings=6, j=2)

    # Slender Sculpted Arms & Opera Gloves (Left 5->6->7, Right 8->9->10)
    mb.add_tapered_limb(0, (0.16, 1.40, 0), (0.31, 1.24, 0), 0.040, 0.040, 0.034, 0.034, segs=10, rings=4, j0=5, j1=6)
    mb.add_tapered_limb(5, (0.31, 1.24, 0), (0.42, 1.06, 0.04), 0.036, 0.036, 0.027, 0.027, segs=10, rings=4, j0=6, j1=7)
    mb.add_ellipsoid(0, (0.44, 1.03, 0.05), (0.028, 0.036, 0.026), segs=10, rings=6, j=7)

    mb.add_tapered_limb(0, (-0.16, 1.40, 0), (-0.31, 1.24, 0), 0.040, 0.040, 0.034, 0.034, segs=10, rings=4, j0=8, j1=9)
    mb.add_tapered_limb(5, (-0.31, 1.24, 0), (-0.42, 1.06, 0.04), 0.036, 0.036, 0.027, 0.027, segs=10, rings=4, j0=9, j1=10)
    mb.add_ellipsoid(0, (-0.44, 1.03, 0.05), (0.028, 0.036, 0.026), segs=10, rings=6, j=10)

    # Sculpted Legs + Pointed High-Heeled Thigh-High Boots
    for side, j_th, j_ca in [(1, 11, 12), (-1, 13, 14)]:
        x = side * 0.092
        mb.add_tapered_limb(0, (x, 0.92, 0), (x, 0.56, 0), 0.074, 0.074, 0.050, 0.050, segs=12, rings=5, j0=j_th, j1=j_ca, bulge=0.06)
        mb.add_torus(2, (x, 0.56, 0), 0.052, 0.008, segs=12, rings=5, j=j_ca)
        mb.add_tapered_limb(5, (x, 0.56, 0), (x, 0.08, 0), 0.052, 0.052, 0.036, 0.038, segs=12, rings=5, j0=j_ca, j1=j_ca, bulge=0.08)
        mb.add_ellipsoid(5, (x, 0.045, 0.055), (0.038, 0.032, 0.095), segs=12, rings=6, j=j_ca)
        mb.add_tapered_limb(2, (x, 0.0, -0.03), (x, 0.06, -0.02), 0.012, 0.012, 0.016, 0.016, segs=8, rings=2, j0=j_ca, j1=j_ca)

    # Detailed Signature Weapons
    wt = cfg["weapon_type"]
    if wt == "katana":
        mb.add_tapered_limb(2, (-0.44, 1.00, 0.0), (-0.44, 1.04, 0.24), 0.016, 0.016, 0.016, 0.016, segs=8, rings=2, j0=10, j1=10)
        mb.add_torus(2, (-0.44, 1.04, 0.24), 0.048, 0.010, segs=12, rings=5, j=10, tilt_x=1.57)
        mb.add_cone_blade(6, (-0.44, 1.04, 0.24), (-0.44, 1.16, 1.28), 0.016, 0.030, 0.003, 0.005, j=10)
    elif wt == "dual_daggers":
        for sx, jh in [(-0.44, 10), (0.44, 7)]:
            mb.add_torus(2, (sx, 1.03, 0.10), 0.036, 0.008, segs=10, rings=5, j=jh, tilt_x=1.57)
            mb.add_cone_blade(6, (sx, 1.03, 0.10), (sx * 1.05, 0.94, 0.64), 0.020, 0.032, 0.002, 0.004, j=jh)
    elif wt == "staff":
        mb.add_tapered_limb(2, (-0.44, 0.28, 0.10), (-0.44, 1.82, 0.10), 0.016, 0.016, 0.022, 0.022, segs=10, rings=4, j0=10, j1=10)
        mb.add_torus(2, (-0.44, 1.94, 0.10), 0.11, 0.015, segs=14, rings=6, j=10, tilt_x=0.4)
        mb.add_ellipsoid(6, (-0.44, 1.94, 0.10), (0.065, 0.075, 0.065), segs=12, rings=8, j=10)
    elif wt == "greatsword":
        mb.add_box(2, (-0.44, 1.04, 0.16), (0.28, 0.045, 0.07), j=10)
        mb.add_cone_blade(6, (-0.44, 1.04, 0.20), (-0.44, 1.18, 1.58), 0.078, 0.024, 0.010, 0.006, j=10)
    elif wt == "chakrams":
        for sx, jh in [(-0.48, 10), (0.48, 7)]:
            mb.add_torus(6, (sx, 1.02, 0.14), 0.20, 0.022, segs=18, rings=6, j=jh, tilt_x=1.57)
            mb.add_torus(2, (sx, 1.02, 0.14), 0.15, 0.012, segs=14, rings=5, j=jh, tilt_x=1.57)

    build_glb(filepath, mats, HUMANOID_JOINTS, mb, build_humanoid_animations())


def create_enemy_or_boss(cfg, filepath):
    scale = cfg.get("scale", 1.0)
    joints = [{"name": j["name"], "parent": j["parent"], "pos": (j["pos"][0] * scale, j["pos"][1] * scale, j["pos"][2] * scale)} for j in HUMANOID_JOINTS]

    mats = [
        {"name": "Body", "color": cfg["body"], "metallic": cfg.get("metallic", 0.25), "roughness": 0.48},
        {"name": "Armor", "color": cfg["armor"], "metallic": 0.70, "roughness": 0.26},
        {"name": "Glow", "color": cfg["glow"], "emissive": cfg["glow"][:3], "metallic": 0.1, "roughness": 0.18},
        {"name": "Weapon", "color": cfg["weapon"], "emissive": cfg.get("w_emissive", [0.15, 0.02, 0.02]), "metallic": 0.78, "roughness": 0.22},
    ]

    mb = MeshBuilder()
    s = scale
    w = cfg.get("bulk", 1.0)
    # Sculpted muscular/armored torso + glowing core rune
    mb.add_tapered_limb(0, (0, 0.90 * s, 0), (0, 1.44 * s, 0), 0.15 * s * w, 0.12 * s * w, 0.24 * s * w, 0.16 * s * w, segs=14, rings=5, j0=0, j1=2, bulge=0.06)
    mb.add_ellipsoid(1, (0, 1.30 * s, 0.02 * s), (0.24 * s * w, 0.17 * s, 0.16 * s * w), segs=14, rings=8, j=2)
    mb.add_ellipsoid(2, (0, 1.30 * s, 0.16 * s * w), (0.06 * s, 0.08 * s, 0.03 * s), segs=10, rings=6, j=2)
    mb.add_torus(1, (0, 1.02 * s, 0), 0.16 * s * w, 0.028 * s, segs=14, rings=6, j=1)

    # Helm / Head + visor eyes
    mb.add_ellipsoid(1, (0, 1.63 * s, 0.01 * s), (0.12 * s, 0.145 * s, 0.13 * s), segs=14, rings=10, j=4)
    mb.add_ellipsoid(2, (0.046 * s, 1.64 * s, 0.125 * s), (0.028 * s, 0.014 * s, 0.014 * s), segs=8, rings=5, j=4)
    mb.add_ellipsoid(2, (-0.046 * s, 1.64 * s, 0.125 * s), (0.028 * s, 0.014 * s, 0.014 * s), segs=8, rings=5, j=4)

    if cfg.get("horns"):
        for side in [1, -1]:
            mb.add_cone_blade(1, (side * 0.08 * s, 1.72 * s, 0), (side * 0.28 * s, 2.08 * s, -0.06 * s), 0.032 * s, 0.032 * s, 0.005 * s, 0.005 * s, j=4)
    if cfg.get("halo"):
        mb.add_torus(2, (0, 1.76 * s, -0.14 * s), 0.42 * s, 0.025 * s, segs=20, rings=6, j=2, tilt_x=1.45)
    if cfg.get("wings"):
        for side in [1, -1]:
            mb.add_cone_blade(2, (side * 0.14 * s, 1.40 * s, -0.14 * s), (side * 1.02 * s, 2.05 * s, -0.48 * s), 0.15 * s, 0.04 * s, 0.02 * s, 0.01 * s, j=2)
            mb.add_cone_blade(1, (side * 0.14 * s, 1.32 * s, -0.14 * s), (side * 0.85 * s, 1.45 * s, -0.44 * s), 0.12 * s, 0.03 * s, 0.02 * s, 0.01 * s, j=2)
    if cfg.get("pauldrons"):
        for side in [1, -1]:
            mb.add_ellipsoid(1, (side * 0.26 * s * w, 1.44 * s, 0), (0.13 * s, 0.095 * s, 0.13 * s), segs=12, rings=6, j=2)
            mb.add_cone_blade(2, (side * 0.28 * s * w, 1.50 * s, 0), (side * 0.42 * s * w, 1.72 * s, 0), 0.03 * s, 0.03 * s, 0.005 * s, 0.005 * s, j=2)

    # Sculpted armored arms & legs
    for side, j0, j1 in [(1, 5, 7), (-1, 8, 10)]:
        mb.add_tapered_limb(0, (side * 0.20 * s * w, 1.41 * s, 0), (side * 0.36 * s * w, 1.23 * s, 0), 0.068 * s * w, 0.068 * s * w, 0.054 * s, 0.054 * s, segs=10, rings=4, j0=j0, j1=j1)
        mb.add_tapered_limb(1, (side * 0.36 * s * w, 1.23 * s, 0), (side * 0.45 * s * w, 1.05 * s, 0.04 * s), 0.058 * s, 0.058 * s, 0.045 * s, 0.045 * s, segs=10, rings=4, j0=j1, j1=j1)
    for side, j0, j1 in [(1, 11, 12), (-1, 13, 14)]:
        mb.add_tapered_limb(0, (side * 0.12 * s * w, 0.92 * s, 0), (side * 0.12 * s * w, 0.50 * s, 0), 0.088 * s * w, 0.088 * s * w, 0.065 * s, 0.065 * s, segs=10, rings=4, j0=j0, j1=j1)
        mb.add_tapered_limb(1, (side * 0.12 * s * w, 0.50 * s, 0), (side * 0.12 * s * w, 0.04 * s, 0), 0.068 * s, 0.068 * s, 0.055 * s, 0.055 * s, segs=10, rings=4, j0=j1, j1=j1)

    # Heavy weapon
    mb.add_cone_blade(3, (-0.45 * s * w, 1.05 * s, 0.08 * s), (-0.45 * s * w, 1.24 * s, 1.35 * s), 0.085 * s, 0.032 * s, 0.012 * s, 0.008 * s, j=10)
    build_glb(filepath, mats, joints, mb, build_humanoid_animations())


def create_prop(kind, filepath):
    mb = MeshBuilder()
    if kind == "arch_gothic":
        mats = [
            {"name": "Stone", "color": [0.16, 0.15, 0.20, 1.0], "metallic": 0.12, "roughness": 0.80},
            {"name": "Rune", "color": [0.92, 0.18, 0.42, 1.0], "emissive": [0.75, 0.12, 0.30], "metallic": 0.25, "roughness": 0.25},
        ]
        mb.add_box(0, (-2.3, 2.7, 0), (0.8, 5.4, 0.9))
        mb.add_box(0, (2.3, 2.7, 0), (0.8, 5.4, 0.9))
        mb.add_box(0, (0, 5.5, 0), (5.8, 0.85, 1.0))
        mb.add_cone_blade(1, (0, 5.9, 0), (0, 7.2, 0), 0.65, 0.35, 0.05, 0.05)
        mb.add_box(1, (0, 5.5, 0.52), (4.0, 0.18, 0.06))
    elif kind == "pillar_ruined":
        mats = [
            {"name": "Marble", "color": [0.24, 0.23, 0.29, 1.0], "metallic": 0.10, "roughness": 0.68},
            {"name": "GoldTrim", "color": [0.85, 0.68, 0.26, 1.0], "metallic": 0.78, "roughness": 0.28},
        ]
        mb.add_box(0, (0, 0.35, 0), (1.35, 0.7, 1.35))
        mb.add_tapered_limb(0, (0, 0.7, 0), (0, 4.4, 0), 0.44, 0.44, 0.36, 0.36, segs=14, rings=4)
        mb.add_torus(1, (0, 4.3, 0), 0.44, 0.06, segs=14, rings=6)
    elif kind == "obelisk_rune":
        mats = [
            {"name": "Obsidian", "color": [0.08, 0.07, 0.13, 1.0], "metallic": 0.45, "roughness": 0.32},
            {"name": "Glow", "color": [0.65, 0.22, 1.0, 1.0], "emissive": [0.52, 0.15, 0.90], "metallic": 0.1, "roughness": 0.2},
        ]
        mb.add_box(0, (0, 0.3, 0), (1.4, 0.6, 1.4))
        mb.add_cone_blade(0, (0, 0.6, 0), (0, 4.8, 0), 0.62, 0.62, 0.04, 0.04)
        mb.add_torus(1, (0, 2.2, 0), 0.52, 0.045, segs=16, rings=6, tilt_x=0.3)
    elif kind == "tree_haunted":
        mats = [
            {"name": "Bark", "color": [0.14, 0.10, 0.13, 1.0], "metallic": 0.05, "roughness": 0.90},
            {"name": "Foliage", "color": [0.22, 0.07, 0.20, 1.0], "emissive": [0.10, 0.02, 0.12], "metallic": 0.05, "roughness": 0.75},
        ]
        mb.add_tapered_limb(0, (0, 0, 0), (0.2, 3.8, 0.1), 0.42, 0.42, 0.16, 0.16, segs=10, rings=5)
        mb.add_tapered_limb(0, (0.1, 2.8, 0), (1.5, 4.4, 0.4), 0.15, 0.15, 0.04, 0.04, segs=8, rings=3)
        mb.add_tapered_limb(0, (0.1, 3.0, 0), (-1.4, 4.2, -0.5), 0.15, 0.15, 0.04, 0.04, segs=8, rings=3)
        mb.add_ellipsoid(1, (0.2, 4.4, 0.1), (1.8, 1.0, 1.7), segs=12, rings=8)
        mb.add_ellipsoid(1, (-1.1, 4.0, -0.4), (1.1, 0.7, 1.0), segs=10, rings=6)
    elif kind == "brazier_flame":
        mats = [
            {"name": "Iron", "color": [0.15, 0.14, 0.17, 1.0], "metallic": 0.82, "roughness": 0.38},
            {"name": "Ember", "color": [1.0, 0.38, 0.12, 1.0], "emissive": [1.0, 0.35, 0.08], "metallic": 0.0, "roughness": 0.18},
        ]
        mb.add_tapered_limb(0, (0, 0, 0), (0, 1.15, 0), 0.26, 0.26, 0.48, 0.48, segs=10, rings=3)
        mb.add_torus(0, (0, 1.15, 0), 0.48, 0.05, segs=12, rings=6)
        mb.add_cone_blade(1, (0, 1.15, 0), (0, 1.85, 0), 0.26, 0.26, 0.02, 0.02)
    elif kind == "crystal_void":
        mats = [{"name": "VoidCrystal", "color": [0.68, 0.18, 0.98, 1.0], "emissive": [0.58, 0.12, 0.88], "metallic": 0.3, "roughness": 0.15}]
        mb.add_cone_blade(0, (0, 0.6, 0), (0, 2.8, 0), 0.44, 0.44, 0.02, 0.02)
        mb.add_cone_blade(0, (0, 0.6, 0), (0, -0.2, 0), 0.44, 0.44, 0.02, 0.02)
        mb.add_torus(0, (0, 1.1, 0), 0.62, 0.035, segs=16, rings=6, tilt_x=0.45)
    elif kind == "chest_ornate":
        mats = [
            {"name": "Wood", "color": [0.20, 0.08, 0.12, 1.0], "metallic": 0.1, "roughness": 0.65},
            {"name": "Gold", "color": [0.95, 0.74, 0.26, 1.0], "emissive": [0.28, 0.18, 0.04], "metallic": 0.88, "roughness": 0.22},
        ]
        mb.add_box(0, (0, 0.36, 0), (1.15, 0.72, 0.72))
        mb.add_box(1, (0, 0.54, 0.37), (0.24, 0.26, 0.06))
        mb.add_box(1, (0, 0.72, 0), (1.20, 0.12, 0.76))
    elif kind == "shrine_healing":
        mats = [
            {"name": "Marble", "color": [0.24, 0.22, 0.30, 1.0], "metallic": 0.2, "roughness": 0.48},
            {"name": "Grace", "color": [1.0, 0.32, 0.58, 1.0], "emissive": [0.95, 0.25, 0.48], "metallic": 0.1, "roughness": 0.18},
        ]
        mb.add_box(0, (0, 0.3, 0), (1.5, 0.6, 1.5))
        mb.add_tapered_limb(0, (0, 0.6, 0), (0, 1.95, 0), 0.36, 0.36, 0.22, 0.22, segs=12, rings=3)
        mb.add_torus(1, (0, 2.35, 0), 0.42, 0.04, segs=16, rings=6, tilt_x=1.2)
        mb.add_ellipsoid(1, (0, 2.35, 0), (0.22, 0.32, 0.22), segs=12, rings=8)
    elif kind == "pedestal_stage":
        mats = [
            {"name": "Obsidian", "color": [0.10, 0.08, 0.14, 1.0], "metallic": 0.35, "roughness": 0.35},
            {"name": "CrimsonTrim", "color": [0.92, 0.20, 0.42, 1.0], "emissive": [0.65, 0.10, 0.28], "metallic": 0.5, "roughness": 0.25},
        ]
        mb.add_tapered_limb(0, (0, -0.25, 0), (0, 0.0, 0), 1.35, 1.35, 1.25, 1.25, segs=24, rings=2)
        mb.add_torus(1, (0, 0.0, 0), 1.25, 0.035, segs=24, rings=6)
    elif kind == "house_ruined":
        mats = [
            {"name": "GothicStone", "color": [0.15, 0.13, 0.17, 1.0], "metallic": 0.1, "roughness": 0.85},
            {"name": "WindowGlow", "color": [1.0, 0.32, 0.20, 1.0], "emissive": [0.85, 0.22, 0.12], "metallic": 0.1, "roughness": 0.25},
        ]
        mb.add_box(0, (0, 2.8, 0), (4.6, 5.6, 4.2))
        mb.add_cone_blade(0, (0, 5.6, 0), (0, 8.2, 0), 2.6, 2.4, 0.1, 0.1)
        mb.add_box(1, (0, 3.0, 2.12), (0.9, 1.8, 0.08))
    elif kind == "throne_obsidian":
        mats = [
            {"name": "Obsidian", "color": [0.09, 0.06, 0.12, 1.0], "metallic": 0.55, "roughness": 0.28},
            {"name": "EclipseGold", "color": [0.95, 0.24, 0.62, 1.0], "emissive": [0.75, 0.14, 0.45], "metallic": 0.6, "roughness": 0.2},
        ]
        mb.add_box(0, (0, 0.5, 0), (3.4, 1.0, 2.8))
        mb.add_box(0, (0, 2.8, -1.0), (2.2, 4.6, 0.6))
        mb.add_torus(1, (0, 4.4, -0.7), 1.2, 0.08, segs=20, rings=6, tilt_x=1.57)

    build_glb(filepath, mats, [], mb, None)


def main():
    heroines = {
        "kaelen_default": {
            "skin": [0.97, 0.83, 0.79, 1.0], "outfit_main": [0.64, 0.06, 0.16, 1.0],
            "outfit_trim": [0.86, 0.68, 0.28, 1.0], "hair": [0.80, 0.08, 0.18, 1.0],
            "glow": [1.0, 0.24, 0.36, 1.0], "boots": [0.10, 0.08, 0.11, 1.0],
            "weapon_col": [0.98, 0.25, 0.34, 1.0], "weapon_emissive": [0.60, 0.06, 0.12],
            "skirt_style": "asym_coat", "hair_style": "twin_tails", "weapon_type": "katana", "pauldrons": False,
        },
        "kaelen_alt": {
            "skin": [0.97, 0.83, 0.79, 1.0], "outfit_main": [0.09, 0.07, 0.12, 1.0],
            "outfit_trim": [0.92, 0.72, 0.28, 1.0], "hair": [0.94, 0.18, 0.30, 1.0],
            "glow": [1.0, 0.38, 0.48, 1.0], "boots": [0.42, 0.05, 0.12, 1.0],
            "weapon_col": [0.96, 0.78, 0.32, 1.0], "weapon_emissive": [0.58, 0.28, 0.08],
            "skirt_style": "asym_coat", "hair_style": "twin_tails", "weapon_type": "katana", "pauldrons": True,
        },
        "seraphina_default": {
            "skin": [0.93, 0.81, 0.84, 1.0], "outfit_main": [0.13, 0.09, 0.20, 1.0],
            "outfit_trim": [0.62, 0.22, 0.88, 1.0], "hair": [0.70, 0.64, 0.88, 1.0],
            "glow": [0.76, 0.32, 1.0, 1.0], "boots": [0.08, 0.07, 0.12, 1.0],
            "weapon_col": [0.52, 0.22, 0.84, 1.0], "weapon_emissive": [0.48, 0.14, 0.80],
            "skirt_style": "reaper_bodysuit", "hair_style": "sleek_bob", "weapon_type": "dual_daggers", "pauldrons": False,
        },
        "seraphina_alt": {
            "skin": [0.93, 0.81, 0.84, 1.0], "outfit_main": [0.48, 0.08, 0.34, 1.0],
            "outfit_trim": [0.90, 0.76, 0.96, 1.0], "hair": [0.90, 0.84, 0.98, 1.0],
            "glow": [1.0, 0.32, 0.78, 1.0], "boots": [0.14, 0.08, 0.18, 1.0],
            "weapon_col": [0.98, 0.34, 0.72, 1.0], "weapon_emissive": [0.64, 0.12, 0.48],
            "skirt_style": "dancer_ribbons", "hair_style": "sleek_bob", "weapon_type": "dual_daggers", "pauldrons": False,
        },
        "isolde_default": {
            "skin": [0.97, 0.86, 0.85, 1.0], "outfit_main": [0.26, 0.08, 0.46, 1.0],
            "outfit_trim": [0.94, 0.76, 0.30, 1.0], "hair": [0.95, 0.92, 0.84, 1.0],
            "glow": [0.35, 0.82, 1.0, 1.0], "boots": [0.18, 0.08, 0.30, 1.0],
            "weapon_col": [0.38, 0.88, 1.0, 1.0], "weapon_emissive": [0.22, 0.68, 0.98],
            "skirt_style": "slit_gown", "hair_style": "empress_long", "weapon_type": "staff", "pauldrons": True,
        },
        "isolde_alt": {
            "skin": [0.97, 0.86, 0.85, 1.0], "outfit_main": [0.68, 0.10, 0.24, 1.0],
            "outfit_trim": [0.96, 0.82, 0.40, 1.0], "hair": [0.98, 0.94, 0.90, 1.0],
            "glow": [1.0, 0.48, 0.26, 1.0], "boots": [0.30, 0.05, 0.14, 1.0],
            "weapon_col": [1.0, 0.48, 0.24, 1.0], "weapon_emissive": [0.78, 0.24, 0.08],
            "skirt_style": "slit_gown", "hair_style": "empress_long", "weapon_type": "staff", "pauldrons": True,
        },
        "freya_default": {
            "skin": [0.95, 0.81, 0.76, 1.0], "outfit_main": [0.74, 0.12, 0.16, 1.0],
            "outfit_trim": [0.84, 0.84, 0.90, 1.0], "hair": [0.88, 0.44, 0.16, 1.0],
            "glow": [1.0, 0.64, 0.20, 1.0], "boots": [0.36, 0.38, 0.44, 1.0],
            "weapon_col": [0.90, 0.88, 0.94, 1.0], "weapon_emissive": [0.50, 0.22, 0.08],
            "skirt_style": "valkyrie_tassets", "hair_style": "valkyrie_braid", "weapon_type": "greatsword", "pauldrons": True,
        },
        "freya_alt": {
            "skin": [0.95, 0.81, 0.76, 1.0], "outfit_main": [0.14, 0.14, 0.19, 1.0],
            "outfit_trim": [0.94, 0.70, 0.26, 1.0], "hair": [0.94, 0.58, 0.24, 1.0],
            "glow": [1.0, 0.32, 0.22, 1.0], "boots": [0.16, 0.12, 0.16, 1.0],
            "weapon_col": [0.96, 0.34, 0.20, 1.0], "weapon_emissive": [0.58, 0.14, 0.06],
            "skirt_style": "valkyrie_tassets", "hair_style": "valkyrie_braid", "weapon_type": "greatsword", "pauldrons": True,
        },
        "lilith_default": {
            "skin": [0.91, 0.79, 0.85, 1.0], "outfit_main": [0.15, 0.06, 0.26, 1.0],
            "outfit_trim": [0.24, 0.86, 0.96, 1.0], "hair": [0.09, 0.08, 0.15, 1.0],
            "glow": [0.26, 0.94, 1.0, 1.0], "boots": [0.10, 0.06, 0.20, 1.0],
            "weapon_col": [0.26, 0.90, 0.98, 1.0], "weapon_emissive": [0.16, 0.58, 0.80],
            "skirt_style": "dancer_ribbons", "hair_style": "twin_buns", "weapon_type": "chakrams", "pauldrons": False,
        },
        "lilith_alt": {
            "skin": [0.91, 0.79, 0.85, 1.0], "outfit_main": [0.70, 0.12, 0.44, 1.0],
            "outfit_trim": [0.96, 0.86, 0.94, 1.0], "hair": [0.18, 0.06, 0.24, 1.0],
            "glow": [1.0, 0.38, 0.78, 1.0], "boots": [0.24, 0.06, 0.20, 1.0],
            "weapon_col": [1.0, 0.44, 0.80, 1.0], "weapon_emissive": [0.68, 0.14, 0.48],
            "skirt_style": "dancer_ribbons", "hair_style": "twin_buns", "weapon_type": "chakrams", "pauldrons": False,
        },
    }
    for name, cfg in heroines.items():
        create_female_heroine(cfg, os.path.join(OUT_ROOT, "characters", f"{name}.glb"))

    enemies = {
        "ash_ghoul": {"scale": 0.96, "bulk": 0.90, "body": [0.34, 0.29, 0.31, 1.0], "armor": [0.18, 0.15, 0.18, 1.0], "glow": [0.95, 0.25, 0.2, 1.0], "weapon": [0.45, 0.38, 0.38, 1.0]},
        "blood_acolyte": {"scale": 1.0, "bulk": 0.88, "body": [0.24, 0.08, 0.15, 1.0], "armor": [0.58, 0.08, 0.18, 1.0], "glow": [1.0, 0.22, 0.38, 1.0], "weapon": [0.88, 0.16, 0.28, 1.0], "horns": True},
        "shadow_hound": {"scale": 0.84, "bulk": 1.15, "body": [0.10, 0.09, 0.15, 1.0], "armor": [0.24, 0.12, 0.35, 1.0], "glow": [0.68, 0.22, 1.0, 1.0], "weapon": [0.52, 0.22, 0.84, 1.0], "horns": True},
        "iron_sentinel": {"scale": 1.15, "bulk": 1.25, "body": [0.26, 0.28, 0.34, 1.0], "armor": [0.58, 0.62, 0.68, 1.0], "glow": [0.32, 0.86, 1.0, 1.0], "weapon": [0.74, 0.76, 0.82, 1.0], "pauldrons": True},
        "blight_archer": {"scale": 0.98, "bulk": 0.86, "body": [0.18, 0.28, 0.21, 1.0], "armor": [0.12, 0.20, 0.15, 1.0], "glow": [0.48, 0.96, 0.38, 1.0], "weapon": [0.38, 0.84, 0.32, 1.0]},
        "void_wisp": {"scale": 0.92, "bulk": 0.78, "body": [0.18, 0.10, 0.36, 1.0], "armor": [0.38, 0.18, 0.68, 1.0], "glow": [0.46, 0.78, 1.0, 1.0], "weapon": [0.58, 0.82, 1.0, 1.0], "wings": True, "halo": True},
        "crypt_brute": {"scale": 1.28, "bulk": 1.42, "body": [0.28, 0.22, 0.20, 1.0], "armor": [0.38, 0.30, 0.26, 1.0], "glow": [1.0, 0.45, 0.16, 1.0], "weapon": [0.54, 0.40, 0.34, 1.0], "pauldrons": True},
        "dusk_assassin": {"scale": 1.0, "bulk": 0.85, "body": [0.12, 0.10, 0.18, 1.0], "armor": [0.26, 0.14, 0.32, 1.0], "glow": [0.96, 0.26, 0.68, 1.0], "weapon": [0.88, 0.26, 0.64, 1.0]},
        "crimson_templar": {"scale": 1.32, "bulk": 1.28, "body": [0.22, 0.08, 0.10, 1.0], "armor": [0.78, 0.10, 0.18, 1.0], "glow": [1.0, 0.28, 0.22, 1.0], "weapon": [0.96, 0.26, 0.22, 1.0], "w_emissive": [0.5, 0.08, 0.08], "horns": True, "pauldrons": True},
        "abyssal_matron": {"scale": 1.24, "bulk": 1.02, "body": [0.20, 0.08, 0.30, 1.0], "armor": [0.50, 0.12, 0.60, 1.0], "glow": [0.94, 0.32, 1.0, 1.0], "weapon": [0.88, 0.26, 0.96, 1.0], "w_emissive": [0.45, 0.1, 0.6], "wings": True, "halo": True},
        "bone_executioner": {"scale": 1.35, "bulk": 1.32, "body": [0.76, 0.72, 0.66, 1.0], "armor": [0.18, 0.16, 0.22, 1.0], "glow": [0.36, 0.96, 0.76, 1.0], "weapon": [0.78, 0.78, 0.84, 1.0], "horns": True, "pauldrons": True},
        "obsidian_golem": {"scale": 1.45, "bulk": 1.50, "body": [0.10, 0.09, 0.15, 1.0], "armor": [0.22, 0.20, 0.28, 1.0], "glow": [1.0, 0.44, 0.14, 1.0], "weapon": [0.96, 0.40, 0.12, 1.0], "w_emissive": [0.6, 0.18, 0.04], "pauldrons": True},
    }
    for name, cfg in enemies.items():
        create_enemy_or_boss(cfg, os.path.join(OUT_ROOT, "enemies", f"{name}.glb"))

    bosses = {
        "boss_malakor": {"scale": 1.76, "bulk": 1.42, "body": [0.22, 0.08, 0.10, 1.0], "armor": [0.52, 0.10, 0.14, 1.0], "glow": [1.0, 0.20, 0.14, 1.0], "weapon": [0.96, 0.24, 0.16, 1.0], "w_emissive": [0.68, 0.10, 0.06], "horns": True, "pauldrons": True},
        "boss_vaelora": {"scale": 1.58, "bulk": 1.00, "body": [0.88, 0.82, 0.90, 1.0], "armor": [0.76, 0.60, 0.24, 1.0], "glow": [1.0, 0.78, 0.28, 1.0], "weapon": [1.0, 0.84, 0.36, 1.0], "w_emissive": [0.62, 0.46, 0.12], "wings": True, "pauldrons": True, "halo": True},
        "boss_morwen": {"scale": 1.62, "bulk": 1.08, "body": [0.14, 0.18, 0.22, 1.0], "armor": [0.28, 0.12, 0.38, 1.0], "glow": [0.46, 1.0, 0.56, 1.0], "weapon": [0.42, 0.96, 0.52, 1.0], "w_emissive": [0.18, 0.58, 0.22], "horns": True, "wings": True},
        "boss_kaelthar": {"scale": 1.82, "bulk": 1.48, "body": [0.16, 0.22, 0.32, 1.0], "armor": [0.38, 0.45, 0.60, 1.0], "glow": [0.32, 0.88, 1.0, 1.0], "weapon": [0.48, 0.90, 1.0, 1.0], "w_emissive": [0.16, 0.52, 0.78], "horns": True, "pauldrons": True},
        "boss_azrael": {"scale": 1.92, "bulk": 1.32, "body": [0.14, 0.06, 0.22, 1.0], "armor": [0.80, 0.12, 0.34, 1.0], "glow": [1.0, 0.24, 0.68, 1.0], "weapon": [1.0, 0.30, 0.74, 1.0], "w_emissive": [0.72, 0.12, 0.48], "horns": True, "wings": True, "pauldrons": True, "halo": True},
    }
    for name, cfg in bosses.items():
        create_enemy_or_boss(cfg, os.path.join(OUT_ROOT, "bosses", f"{name}.glb"))

    props = [
        "arch_gothic", "pillar_ruined", "obelisk_rune", "tree_haunted",
        "brazier_flame", "crystal_void", "chest_ornate", "shrine_healing",
        "pedestal_stage", "house_ruined", "throne_obsidian",
    ]
    for p in props:
        create_prop(p, os.path.join(OUT_ROOT, "environments", f"{p}.glb"))

    print(f"Generated upgraded {len(heroines)} heroine models, {len(enemies)} enemy models, {len(bosses)} boss models, and {len(props)} environment props.")


if __name__ == "__main__":
    main()
