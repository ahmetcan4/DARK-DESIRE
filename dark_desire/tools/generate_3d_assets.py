#!/usr/bin/env python3
"""
DARK DESIRE — Procedural Rigged GLTF 2.0 (.glb) Generator
Generates distinct skinned skeletal 3D anime character models, enemies, bosses,
weapons, and environment props with embedded skeletal animations.
Original assets generated directly for DARK DESIRE.
"""

import json
import math
import os
import struct

OUT_ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets")


def v_add(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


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
    # Column-major 4x4 for glTF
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

    def add_tapered_limb(self, mat_idx, p0, p1, r0x, r0z, r1x, r1z, segs=10, rings=4, j0=0, j1=0, twist_bias=0.0):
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
            rx = r0x + (r1x - r0x) * t
            rz = r0z + (r1z - r0z) * t
            # Subtle organic contour bulge
            bulge = 1.0 + twist_bias * math.sin(t * math.pi)
            rx *= bulge
            rz *= bulge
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

        # Caps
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

    def add_ellipsoid(self, mat_idx, center, radii, segs=12, rings=8, j=0):
        pos, nrm, idx, jnt, wgt = [], [], [], [], []
        rx, ry, rz = radii
        for r in range(rings + 1):
            phi = math.pi * r / float(rings)
            sp, cp = math.sin(phi), math.cos(phi)
            for s in range(segs):
                theta = 2.0 * math.pi * s / float(segs)
                ct, st = math.cos(theta), math.sin(theta)
                nx, ny, nz = sp * ct, cp, sp * st
                pos.append((center[0] + rx * nx, center[1] + ry * ny, center[2] + rz * nz))
                nrm.append(v_norm((nx / max(rx, 1e-4), ny / max(ry, 1e-4), nz / max(rz, 1e-4))))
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
        # 4-sided diamond profile blade/horn/spike
        pos, nrm, idx, jnt, wgt = [], [], [], [], []
        rings = [(p0, w0, d0), (p1, w1, d1)]
        for pt, rw, rd in rings:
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


def build_glb(filepath, materials, joints, mesh_builder, animations=None):
    """
    Writes a valid GLTF 2.0 binary (.glb) file with optional skinning and skeletal animations.
    joints: list of dicts {name, parent, pos} in bind pose (world positions for IBM, local derived).
    """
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
        acc = {
            "bufferView": bv_idx,
            "componentType": comp_type,
            "count": count,
            "type": acc_type,
        }
        if min_v is not None:
            acc["min"] = min_v
        if max_v is not None:
            acc["max"] = max_v
        idx = len(accessors)
        accessors.append(acc)
        return idx

    # Build glTF materials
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

    # Build mesh primitives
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

        bv_pos = push_bytes(pos_bytes, 34962)
        bv_nrm = push_bytes(nrm_bytes, 34962)
        bv_idx = push_bytes(idx_bytes, 34963)

        acc_pos = add_accessor(bv_pos, 5126, len(pos_list), "VEC3", min_p, max_p)
        acc_nrm = add_accessor(bv_nrm, 5126, len(nrm_list), "VEC3")
        acc_idx = add_accessor(bv_idx, 5125, len(idx_list), "SCALAR")

        attrs = {"POSITION": acc_pos, "NORMAL": acc_nrm}
        if has_skin:
            jnt_bytes = b"".join(struct.pack("<4H", *j) for j in jnt_list)
            wgt_bytes = b"".join(struct.pack("<4f", *w) for w in wgt_list)
            bv_jnt = push_bytes(jnt_bytes, 34962)
            bv_wgt = push_bytes(wgt_bytes, 34962)
            attrs["JOINTS_0"] = add_accessor(bv_jnt, 5123, len(jnt_list), "VEC4")
            attrs["WEIGHTS_0"] = add_accessor(bv_wgt, 5126, len(wgt_list), "VEC4")

        gltf_prims.append({
            "attributes": attrs,
            "indices": acc_idx,
            "material": prim["mat"],
        })

    nodes = []
    # Node 0: Root armature/character container
    root_children = []
    joint_node_indices = []

    if has_skin:
        # Create joint nodes starting at index 1
        for i, j in enumerate(joints):
            parent = j["parent"]
            if parent == -1:
                local_t = j["pos"]
                root_children.append(1 + i)
            else:
                p_pos = joints[parent]["pos"]
                local_t = (
                    j["pos"][0] - p_pos[0],
                    j["pos"][1] - p_pos[1],
                    j["pos"][2] - p_pos[2],
                )
            node = {
                "name": j["name"],
                "translation": [float(local_t[0]), float(local_t[1]), float(local_t[2])],
                "rotation": [0.0, 0.0, 0.0, 1.0],
                "children": [],
            }
            nodes.append(node)
            joint_node_indices.append(1 + i)

        # Wire parent->children
        for i, j in enumerate(joints):
            if j["parent"] != -1:
                nodes[j["parent"]]["children"].append(1 + i)
        for n in nodes:
            if not n["children"]:
                del n["children"]

        mesh_node_idx = 1 + len(joints)
        root_children.append(mesh_node_idx)
        root_node = {"name": "Root", "children": root_children}
        nodes.insert(0, root_node)

        # Mesh node
        nodes.append({"name": "CharacterMesh", "mesh": 0, "skin": 0})

        # Inverse bind matrices
        ibm_bytes = b""
        for j in joints:
            m = mat4_translate(-j["pos"][0], -j["pos"][1], -j["pos"][2])
            ibm_bytes += struct.pack("<16f", *m)
        bv_ibm = push_bytes(ibm_bytes)
        acc_ibm = add_accessor(bv_ibm, 5126, len(joints), "MAT4")
        skins = [{
            "inverseBindMatrices": acc_ibm,
            "joints": joint_node_indices,
            "skeleton": joint_node_indices[0],
        }]
    else:
        nodes = [{"name": "MeshNode", "mesh": 0}]
        skins = []

    # Animations
    gltf_anims = []
    if animations and has_skin:
        name_to_node = {j["name"]: 1 + i for i, j in enumerate(joints)}
        for anim in animations:
            samplers = []
            channels = []
            for track in anim["tracks"]:
                target_node = name_to_node.get(track["joint"])
                if target_node is None:
                    continue
                times = track["times"]
                t_bytes = b"".join(struct.pack("<f", t) for t in times)
                bv_t = push_bytes(t_bytes)
                acc_t = add_accessor(bv_t, 5126, len(times), "SCALAR", [min(times)], [max(times)])

                path = track.get("path", "rotation")
                if path == "rotation":
                    v_bytes = b"".join(struct.pack("<4f", *v) for v in track["values"])
                    acc_v = add_accessor(push_bytes(v_bytes), 5126, len(times), "VEC4")
                else:
                    v_bytes = b"".join(struct.pack("<3f", *v) for v in track["values"])
                    acc_v = add_accessor(push_bytes(v_bytes), 5126, len(times), "VEC3")

                s_idx = len(samplers)
                samplers.append({"input": acc_t, "interpolation": "LINEAR", "output": acc_v})
                channels.append({"sampler": s_idx, "target": {"node": target_node, "path": path}})
            if channels:
                gltf_anims.append({"name": anim["name"], "samplers": samplers, "channels": channels})

    gltf = {
        "asset": {"version": "2.0", "generator": "DARK_DESIRE_AssetGen_1.0"},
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


# Standard 15-bone Anime Humanoid Skeleton
HUMANOID_JOINTS = [
    {"name": "Hips", "parent": -1, "pos": (0.0, 0.96, 0.0)},          # 0
    {"name": "Spine", "parent": 0, "pos": (0.0, 1.12, 0.0)},          # 1
    {"name": "Chest", "parent": 1, "pos": (0.0, 1.32, 0.0)},          # 2
    {"name": "Neck", "parent": 2, "pos": (0.0, 1.48, 0.0)},           # 3
    {"name": "Head", "parent": 3, "pos": (0.0, 1.60, 0.0)},           # 4
    {"name": "UpperArm_L", "parent": 2, "pos": (0.19, 1.41, 0.0)},    # 5
    {"name": "Forearm_L", "parent": 5, "pos": (0.36, 1.24, 0.0)},     # 6
    {"name": "Hand_L", "parent": 6, "pos": (0.48, 1.06, 0.04)},       # 7
    {"name": "UpperArm_R", "parent": 2, "pos": (-0.19, 1.41, 0.0)},   # 8
    {"name": "Forearm_R", "parent": 8, "pos": (-0.36, 1.24, 0.0)},    # 9
    {"name": "Hand_R", "parent": 9, "pos": (-0.48, 1.06, 0.04)},      # 10
    {"name": "Thigh_L", "parent": 0, "pos": (0.10, 0.92, 0.0)},       # 11
    {"name": "Calf_L", "parent": 11, "pos": (0.10, 0.50, 0.0)},       # 12
    {"name": "Thigh_R", "parent": 0, "pos": (-0.10, 0.92, 0.0)},      # 13
    {"name": "Calf_R", "parent": 13, "pos": (-0.10, 0.50, 0.0)},      # 14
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
    anims = []
    # Idle: breathing + subtle hair sway + ready stance
    anims.append(make_anim("Idle", 1.8, {
        "Chest": [(0.0, (0.03, 0, 0)), (0.5, (0.07, 0, 0)), (1.0, (0.03, 0, 0))],
        "UpperArm_R": [(0.0, (0.1, 0, -0.22)), (0.5, (0.15, 0, -0.25)), (1.0, (0.1, 0, -0.22))],
        "UpperArm_L": [(0.0, (0.1, 0, 0.22)), (0.5, (0.15, 0, 0.25)), (1.0, (0.1, 0, 0.22))],
        "HairTail": [(0.0, (0.1, 0, -0.05)), (0.5, (0.18, 0, 0.05)), (1.0, (0.1, 0, -0.05))],
    }))
    # Walk
    anims.append(make_anim("Walk", 0.9, {
        "Hips": [(0.0, (0, 0.06, 0)), (0.5, (0, -0.06, 0)), (1.0, (0, 0.06, 0))],
        "Thigh_L": [(0.0, (-0.45, 0, 0)), (0.5, (0.45, 0, 0)), (1.0, (-0.45, 0, 0))],
        "Thigh_R": [(0.0, (0.45, 0, 0)), (0.5, (-0.45, 0, 0)), (1.0, (0.45, 0, 0))],
        "Calf_L": [(0.0, (0.15, 0, 0)), (0.25, (0.55, 0, 0)), (0.5, (0.1, 0, 0)), (1.0, (0.15, 0, 0))],
        "Calf_R": [(0.0, (0.1, 0, 0)), (0.5, (0.15, 0, 0)), (0.75, (0.55, 0, 0)), (1.0, (0.1, 0, 0))],
        "UpperArm_L": [(0.0, (0.35, 0, 0.18)), (0.5, (-0.35, 0, 0.18)), (1.0, (0.35, 0, 0.18))],
        "UpperArm_R": [(0.0, (-0.35, 0, -0.18)), (0.5, (0.35, 0, -0.18)), (1.0, (-0.35, 0, -0.18))],
        "HairTail": [(0.0, (0.25, 0, -0.08)), (0.5, (0.35, 0, 0.08)), (1.0, (0.25, 0, -0.08))],
    }))
    # Run (lean forward, fast stride)
    anims.append(make_anim("Run", 0.56, {
        "Spine": [(0.0, (0.24, 0, 0)), (1.0, (0.24, 0, 0))],
        "Thigh_L": [(0.0, (-0.85, 0, 0)), (0.5, (0.75, 0, 0)), (1.0, (-0.85, 0, 0))],
        "Thigh_R": [(0.0, (0.75, 0, 0)), (0.5, (-0.85, 0, 0)), (1.0, (0.75, 0, 0))],
        "Calf_L": [(0.0, (0.2, 0, 0)), (0.25, (0.95, 0, 0)), (0.5, (0.2, 0, 0)), (1.0, (0.2, 0, 0))],
        "Calf_R": [(0.0, (0.2, 0, 0)), (0.5, (0.2, 0, 0)), (0.75, (0.95, 0, 0)), (1.0, (0.2, 0, 0))],
        "UpperArm_L": [(0.0, (0.7, 0, 0.2)), (0.5, (-0.7, 0, 0.2)), (1.0, (0.7, 0, 0.2))],
        "UpperArm_R": [(0.0, (-0.7, 0, -0.2)), (0.5, (0.7, 0, -0.2)), (1.0, (-0.7, 0, -0.2))],
        "HairTail": [(0.0, (0.6, 0, -0.12)), (0.5, (0.75, 0, 0.12)), (1.0, (0.6, 0, -0.12))],
    }))
    # Jump & Fall
    anims.append(make_anim("Jump", 0.45, {
        "Spine": [(0.0, (-0.1, 0, 0)), (0.5, (0.1, 0, 0)), (1.0, (0.05, 0, 0))],
        "Thigh_L": [(0.0, (-0.6, 0, 0)), (1.0, (-0.35, 0, 0))],
        "Calf_L": [(0.0, (0.9, 0, 0)), (1.0, (0.5, 0, 0))],
        "UpperArm_L": [(0.0, (-1.1, 0, 0.5)), (1.0, (-0.8, 0, 0.4))],
        "UpperArm_R": [(0.0, (-1.1, 0, -0.5)), (1.0, (-0.8, 0, -0.4))],
    }))
    anims.append(make_anim("Fall", 0.5, {
        "Thigh_L": [(0.0, (-0.3, 0, 0.1)), (0.5, (-0.4, 0, 0.1)), (1.0, (-0.3, 0, 0.1))],
        "UpperArm_L": [(0.0, (-0.5, 0, 0.8)), (0.5, (-0.6, 0, 0.9)), (1.0, (-0.5, 0, 0.8))],
        "UpperArm_R": [(0.0, (-0.5, 0, -0.8)), (0.5, (-0.6, 0, -0.9)), (1.0, (-0.5, 0, -0.8))],
        "HairTail": [(0.0, (0.95, 0, 0)), (0.5, (1.05, 0, 0.1)), (1.0, (0.95, 0, 0))],
    }))
    # Dodge
    anims.append(make_anim("Dodge", 0.36, {
        "Spine": [(0.0, (0.55, 0, 0)), (0.5, (0.75, 0, 0)), (1.0, (0.1, 0, 0))],
        "UpperArm_L": [(0.0, (0.6, 0, 0.3)), (1.0, (0.1, 0, 0.2))],
        "UpperArm_R": [(0.0, (0.6, 0, -0.3)), (1.0, (0.1, 0, -0.2))],
        "Thigh_L": [(0.0, (-0.7, 0, 0)), (1.0, (0.0, 0, 0))],
    }))
    # Attack1 (Diagonal Right-to-Left Slash)
    anims.append(make_anim("Attack1", 0.38, {
        "Spine": [(0.0, (0.1, -0.5, 0)), (0.45, (0.25, 0.65, 0)), (1.0, (0.05, 0, 0))],
        "UpperArm_R": [(0.0, (-1.2, -0.6, -0.9)), (0.45, (-0.6, 0.9, 0.4)), (1.0, (0.1, 0, -0.22))],
        "Forearm_R": [(0.0, (-0.8, 0, 0)), (0.45, (-0.2, 0, 0)), (1.0, (-0.3, 0, 0))],
        "UpperArm_L": [(0.0, (0.3, 0, 0.5)), (0.45, (0.5, 0, 0.7)), (1.0, (0.1, 0, 0.22))],
    }))
    # Attack2 (Reverse Sweep)
    anims.append(make_anim("Attack2", 0.40, {
        "Spine": [(0.0, (0.15, 0.6, 0)), (0.45, (0.22, -0.75, 0)), (1.0, (0.05, 0, 0))],
        "UpperArm_R": [(0.0, (-0.4, 1.0, 0.4)), (0.45, (-0.9, -0.9, -0.9)), (1.0, (0.1, 0, -0.22))],
        "UpperArm_L": [(0.0, (-0.6, 0.5, 0.4)), (0.45, (-0.4, -0.5, 0.6)), (1.0, (0.1, 0, 0.22))],
    }))
    # Attack3 (Spinning Crescent Finisher)
    anims.append(make_anim("Attack3", 0.48, {
        "Hips": [(0.0, (0, 0, 0)), (0.5, (0, 3.14, 0)), (1.0, (0, 6.28, 0))],
        "Spine": [(0.0, (0.2, 0, 0)), (0.5, (0.3, 0, 0)), (1.0, (0.05, 0, 0))],
        "UpperArm_R": [(0.0, (-0.9, 0, -1.2)), (0.5, (-0.9, 0, -1.3)), (1.0, (0.1, 0, -0.22))],
        "UpperArm_L": [(0.0, (-0.9, 0, 1.2)), (0.5, (-0.9, 0, 1.3)), (1.0, (0.1, 0, 0.22))],
    }))
    # HeavyAttack (Overhead Launcher / Cleave)
    anims.append(make_anim("HeavyAttack", 0.62, {
        "Spine": [(0.0, (-0.35, 0, 0)), (0.4, (-0.4, 0, 0)), (0.7, (0.55, 0, 0)), (1.0, (0.05, 0, 0))],
        "UpperArm_R": [(0.0, (-2.5, 0, -0.2)), (0.4, (-2.6, 0, -0.2)), (0.7, (0.2, 0, -0.2)), (1.0, (0.1, 0, -0.22))],
        "UpperArm_L": [(0.0, (-2.3, 0, 0.2)), (0.4, (-2.4, 0, 0.2)), (0.7, (0.2, 0, 0.2)), (1.0, (0.1, 0, 0.22))],
    }))
    # Special (Power Burst / Cast)
    anims.append(make_anim("Special", 0.55, {
        "Spine": [(0.0, (-0.25, 0, 0)), (0.45, (0.35, 0, 0)), (1.0, (0.05, 0, 0))],
        "UpperArm_R": [(0.0, (-1.2, 0, -0.8)), (0.45, (-1.4, 0, 0.1)), (1.0, (0.1, 0, -0.22))],
        "UpperArm_L": [(0.0, (-1.2, 0, 0.8)), (0.45, (-1.4, 0, -0.1)), (1.0, (0.1, 0, 0.22))],
    }))
    # Ultimate (Cinematic Ascension & Strike)
    anims.append(make_anim("Ultimate", 1.1, {
        "Hips": [(0.0, (0, 0, 0)), (0.4, (0, 3.14, 0)), (0.8, (0, 6.28, 0)), (1.0, (0, 6.28, 0))],
        "Spine": [(0.0, (-0.35, 0, 0)), (0.45, (-0.4, 0, 0)), (0.75, (0.6, 0, 0)), (1.0, (0.05, 0, 0))],
        "UpperArm_R": [(0.0, (-2.4, 0, -0.8)), (0.5, (-2.6, 0, -0.3)), (0.75, (0.2, 0, -0.4)), (1.0, (0.1, 0, -0.22))],
        "UpperArm_L": [(0.0, (-2.4, 0, 0.8)), (0.5, (-2.6, 0, 0.3)), (0.75, (0.2, 0, 0.4)), (1.0, (0.1, 0, 0.22))],
        "HairTail": [(0.0, (1.1, 0, 0)), (0.5, (1.3, 0, 0)), (1.0, (0.1, 0, 0))],
    }))
    # Hit & Stagger
    anims.append(make_anim("Hit", 0.32, {
        "Spine": [(0.0, (-0.35, 0, 0)), (0.5, (-0.45, 0, 0.12)), (1.0, (0.0, 0, 0))],
        "Head": [(0.0, (-0.3, 0, 0)), (1.0, (0.0, 0, 0))],
    }))
    anims.append(make_anim("Telegraph", 0.65, {
        "Spine": [(0.0, (-0.35, -0.4, 0)), (0.7, (-0.45, -0.5, 0)), (1.0, (-0.35, -0.4, 0))],
        "UpperArm_R": [(0.0, (-2.2, 0, -0.6)), (0.7, (-2.5, 0, -0.7)), (1.0, (-2.2, 0, -0.6))],
    }))
    # Death
    anims.append(make_anim("Death", 0.9, {
        "Hips": [(0.0, (0, 0, 0)), (0.6, (-1.2, 0, 0)), (1.0, (-1.52, 0, 0))],
        "UpperArm_L": [(0.0, (0, 0, 0.3)), (1.0, (-0.4, 0, 1.1))],
        "UpperArm_R": [(0.0, (0, 0, -0.3)), (1.0, (-0.4, 0, -1.1))],
    }))
    # Victory
    anims.append(make_anim("Victory", 1.2, {
        "Spine": [(0.0, (0, 0, 0)), (0.5, (-0.12, 0.15, 0)), (1.0, (-0.08, 0.1, 0))],
        "UpperArm_R": [(0.0, (0, 0, -0.2)), (0.5, (-2.3, 0, -0.35)), (1.0, (-2.1, 0, -0.3))],
        "UpperArm_L": [(0.0, (0, 0, 0.2)), (0.5, (0.15, 0, 0.45)), (1.0, (0.15, 0, 0.4))],
    }))
    return anims


def create_female_heroine(cfg, filepath):
    """
    Creates an adult (21+) stylized anime heroine with distinct face, hair,
    costume silhouette, weapon attachment, and full 16-clip animation set.
    """
    # Material indices:
    # 0: Skin, 1: Primary Outfit, 2: Secondary/Trim, 3: Hair, 4: Eyes/AccentGlow, 5: Metal/Boots, 6: Weapon
    mats = [
        {"name": "Skin", "color": cfg["skin"], "metallic": 0.02, "roughness": 0.58},
        {"name": "OutfitMain", "color": cfg["outfit_main"], "metallic": 0.18, "roughness": 0.42},
        {"name": "OutfitTrim", "color": cfg["outfit_trim"], "metallic": 0.55, "roughness": 0.30},
        {"name": "Hair", "color": cfg["hair"], "metallic": 0.12, "roughness": 0.38},
        {"name": "GlowEyes", "color": cfg["glow"], "emissive": cfg["glow"][:3], "metallic": 0.1, "roughness": 0.2},
        {"name": "BootsMetal", "color": cfg["boots"], "metallic": 0.45, "roughness": 0.32},
        {"name": "WeaponMat", "color": cfg["weapon_col"], "emissive": cfg["weapon_emissive"], "metallic": 0.75, "roughness": 0.22},
    ]

    mb = MeshBuilder()
    # Torso & mature hourglass silhouette (Hips=0, Spine=1, Chest=2)
    mb.add_tapered_limb(1, (0, 0.90, 0), (0, 1.08, 0), 0.145, 0.115, 0.098, 0.082, segs=12, rings=4, j0=0, j1=1, twist_bias=0.04)
    mb.add_tapered_limb(1, (0, 1.08, 0), (0, 1.38, 0), 0.098, 0.082, 0.145, 0.105, segs=12, rings=4, j0=1, j1=2, twist_bias=0.06)
    # Adult bust sculpt
    mb.add_ellipsoid(1, (0.062, 1.30, 0.095), (0.065, 0.065, 0.072), segs=10, rings=6, j=2)
    mb.add_ellipsoid(1, (-0.062, 1.30, 0.095), (0.065, 0.065, 0.072), segs=10, rings=6, j=2)
    # Corset belt / waist trim
    mb.add_tapered_limb(2, (0, 1.04, 0), (0, 1.12, 0), 0.108, 0.090, 0.104, 0.088, segs=12, rings=2, j0=1, j1=1)

    # Skirt / Coat Tails / Bodysuit style
    skirt_style = cfg["skirt_style"]
    if skirt_style == "asym_coat":
        mb.add_tapered_limb(1, (0, 0.62, -0.02), (0, 0.96, 0), 0.22, 0.18, 0.15, 0.12, segs=12, rings=3, j0=0, j1=0)
        mb.add_cone_blade(2, (0.14, 0.94, 0.0), (0.24, 0.45, -0.10), 0.06, 0.03, 0.02, 0.01, j=0)
    elif skirt_style == "slit_gown":
        mb.add_tapered_limb(1, (0, 0.48, -0.02), (0, 0.96, 0), 0.25, 0.20, 0.145, 0.115, segs=14, rings=4, j0=0, j1=0)
    elif skirt_style == "valkyrie_tassets":
        mb.add_cone_blade(2, (0.16, 0.96, 0.02), (0.24, 0.64, 0.02), 0.06, 0.08, 0.03, 0.05, j=0)
        mb.add_cone_blade(2, (-0.16, 0.96, 0.02), (-0.24, 0.64, 0.02), 0.06, 0.08, 0.03, 0.05, j=0)
    elif skirt_style == "dancer_ribbons":
        mb.add_tapered_limb(4, (0, 0.72, 0), (0, 0.94, 0), 0.18, 0.14, 0.14, 0.11, segs=10, rings=2, j0=0, j1=0)
        mb.add_cone_blade(4, (0.18, 1.25, -0.08), (0.36, 0.55, -0.22), 0.04, 0.02, 0.01, 0.01, j=2)
        mb.add_cone_blade(4, (-0.18, 1.25, -0.08), (-0.36, 0.55, -0.22), 0.04, 0.02, 0.01, 0.01, j=2)

    # Neck & Anime Head
    mb.add_tapered_limb(0, (0, 1.38, 0), (0, 1.52, 0), 0.044, 0.044, 0.040, 0.040, segs=8, rings=2, j0=2, j1=3)
    mb.add_ellipsoid(0, (0, 1.63, 0.01), (0.105, 0.125, 0.112), segs=14, rings=10, j=4)
    # Expressive Anime Eyes (glowing iris inserts)
    mb.add_ellipsoid(4, (0.042, 1.63, 0.105), (0.022, 0.026, 0.014), segs=8, rings=6, j=4)
    mb.add_ellipsoid(4, (-0.042, 1.63, 0.105), (0.022, 0.026, 0.014), segs=8, rings=6, j=4)

    # Hair cap + bangs + distinct hairstyle
    mb.add_ellipsoid(3, (0, 1.66, -0.015), (0.118, 0.128, 0.125), segs=14, rings=8, j=4)
    mb.add_cone_blade(3, (0.0, 1.73, 0.10), (0.04, 1.63, 0.13), 0.035, 0.02, 0.008, 0.008, j=4)
    mb.add_cone_blade(3, (-0.04, 1.73, 0.10), (-0.07, 1.62, 0.12), 0.035, 0.02, 0.008, 0.008, j=4)

    hair_style = cfg["hair_style"]
    if hair_style == "twin_tails":
        mb.add_tapered_limb(3, (0.11, 1.66, -0.06), (0.26, 1.15, -0.18), 0.045, 0.045, 0.015, 0.015, segs=8, rings=3, j0=4, j1=15)
        mb.add_tapered_limb(3, (-0.11, 1.66, -0.06), (-0.26, 1.15, -0.18), 0.045, 0.045, 0.015, 0.015, segs=8, rings=3, j0=4, j1=15)
    elif hair_style == "sleek_bob":
        mb.add_tapered_limb(3, (0, 1.50, -0.04), (0, 1.68, -0.04), 0.125, 0.11, 0.115, 0.115, segs=12, rings=3, j0=15, j1=4)
    elif hair_style == "empress_long":
        mb.add_tapered_limb(3, (0, 1.00, -0.12), (0, 1.68, -0.04), 0.15, 0.06, 0.115, 0.10, segs=10, rings=4, j0=15, j1=4)
        # Crown/Tiara horns
        mb.add_cone_blade(2, (0.06, 1.75, 0.04), (0.14, 1.90, 0.02), 0.02, 0.02, 0.004, 0.004, j=4)
        mb.add_cone_blade(2, (-0.06, 1.75, 0.04), (-0.14, 1.90, 0.02), 0.02, 0.02, 0.004, 0.004, j=4)
    elif hair_style == "valkyrie_braid":
        mb.add_tapered_limb(3, (0, 1.12, -0.14), (0, 1.65, -0.08), 0.035, 0.035, 0.06, 0.06, segs=8, rings=4, j0=15, j1=4)
        mb.add_cone_blade(2, (0.11, 1.70, 0.0), (0.20, 1.84, -0.05), 0.015, 0.03, 0.004, 0.01, j=4)
        mb.add_cone_blade(2, (-0.11, 1.70, 0.0), (-0.20, 1.84, -0.05), 0.015, 0.03, 0.004, 0.01, j=4)
    elif hair_style == "twin_buns":
        mb.add_ellipsoid(3, (0.11, 1.76, -0.04), (0.055, 0.055, 0.055), segs=10, rings=6, j=4)
        mb.add_ellipsoid(3, (-0.11, 1.76, -0.04), (0.055, 0.055, 0.055), segs=10, rings=6, j=4)
        mb.add_tapered_limb(3, (0, 1.25, -0.12), (0, 1.64, -0.06), 0.04, 0.03, 0.08, 0.05, segs=8, rings=3, j0=15, j1=4)

    # Shoulder armor / pauldrons for Valkyrie or Empress
    if cfg.get("pauldrons"):
        mb.add_ellipsoid(2, (0.20, 1.43, 0.0), (0.085, 0.055, 0.085), segs=10, rings=6, j=2)
        mb.add_ellipsoid(2, (-0.20, 1.43, 0.0), (0.085, 0.055, 0.085), segs=10, rings=6, j=2)

    # Arms (Left: 5->6->7, Right: 8->9->10)
    mb.add_tapered_limb(0, (0.19, 1.41, 0), (0.36, 1.24, 0), 0.045, 0.045, 0.038, 0.038, segs=8, rings=3, j0=5, j1=6)
    mb.add_tapered_limb(1, (0.36, 1.24, 0), (0.48, 1.06, 0.04), 0.038, 0.038, 0.030, 0.030, segs=8, rings=3, j0=6, j1=7)
    mb.add_ellipsoid(0, (0.50, 1.03, 0.05), (0.034, 0.042, 0.030), segs=8, rings=5, j=7)

    mb.add_tapered_limb(0, (-0.19, 1.41, 0), (-0.36, 1.24, 0), 0.045, 0.045, 0.038, 0.038, segs=8, rings=3, j0=8, j1=9)
    mb.add_tapered_limb(1, (-0.36, 1.24, 0), (-0.48, 1.06, 0.04), 0.038, 0.038, 0.030, 0.030, segs=8, rings=3, j0=9, j1=10)
    mb.add_ellipsoid(0, (-0.50, 1.03, 0.05), (0.034, 0.042, 0.030), segs=8, rings=5, j=10)

    # Legs + Thigh-high Gothic Boots (Left: 11->12, Right: 13->14)
    mb.add_tapered_limb(0, (0.10, 0.92, 0), (0.10, 0.56, 0), 0.078, 0.078, 0.052, 0.052, segs=10, rings=4, j0=11, j1=12, twist_bias=0.05)
    mb.add_tapered_limb(5, (0.10, 0.56, 0), (0.10, 0.05, 0), 0.054, 0.054, 0.042, 0.045, segs=10, rings=4, j0=12, j1=12, twist_bias=0.06)
    mb.add_box(5, (0.10, 0.04, 0.05), (0.085, 0.075, 0.19), j=12)

    mb.add_tapered_limb(0, (-0.10, 0.92, 0), (-0.10, 0.56, 0), 0.078, 0.078, 0.052, 0.052, segs=10, rings=4, j0=13, j1=14, twist_bias=0.05)
    mb.add_tapered_limb(5, (-0.10, 0.56, 0), (-0.10, 0.05, 0), 0.054, 0.054, 0.042, 0.045, segs=10, rings=4, j0=14, j1=14, twist_bias=0.06)
    mb.add_box(5, (-0.10, 0.04, 0.05), (0.085, 0.075, 0.19), j=14)

    # Bound signature weapon on Hand_R (joint 10) or dual on Hand_L (joint 7)
    wtype = cfg["weapon_type"]
    if wtype == "katana":
        mb.add_tapered_limb(2, (-0.50, 1.00, 0.02), (-0.50, 1.04, 0.22), 0.016, 0.016, 0.016, 0.016, segs=6, rings=2, j0=10, j1=10)
        mb.add_cone_blade(6, (-0.50, 1.04, 0.22), (-0.50, 1.12, 1.18), 0.012, 0.026, 0.002, 0.004, j=10)
    elif wtype == "dual_daggers":
        mb.add_cone_blade(6, (-0.50, 1.03, 0.10), (-0.52, 0.96, 0.56), 0.016, 0.028, 0.002, 0.004, j=10)
        mb.add_cone_blade(6, (0.50, 1.03, 0.10), (0.52, 0.96, 0.56), 0.016, 0.028, 0.002, 0.004, j=7)
    elif wtype == "staff":
        mb.add_tapered_limb(2, (-0.50, 0.35, 0.10), (-0.50, 1.78, 0.10), 0.018, 0.018, 0.022, 0.022, segs=8, rings=3, j0=10, j1=10)
        mb.add_ellipsoid(6, (-0.50, 1.88, 0.10), (0.08, 0.09, 0.08), segs=10, rings=8, j=10)
    elif wtype == "greatsword":
        mb.add_box(2, (-0.50, 1.04, 0.14), (0.24, 0.04, 0.06), j=10)
        mb.add_cone_blade(6, (-0.50, 1.04, 0.18), (-0.50, 1.15, 1.45), 0.065, 0.022, 0.008, 0.005, j=10)
    elif wtype == "chakrams":
        mb.add_ellipsoid(6, (-0.54, 1.02, 0.12), (0.02, 0.18, 0.18), segs=12, rings=6, j=10)
        mb.add_ellipsoid(6, (0.54, 1.02, 0.12), (0.02, 0.18, 0.18), segs=12, rings=6, j=7)

    anims = build_humanoid_animations()
    build_glb(filepath, mats, HUMANOID_JOINTS, mb, anims)


def create_enemy_or_boss(cfg, filepath):
    scale = cfg.get("scale", 1.0)
    joints = []
    for j in HUMANOID_JOINTS:
        joints.append({
            "name": j["name"],
            "parent": j["parent"],
            "pos": (j["pos"][0] * scale, j["pos"][1] * scale, j["pos"][2] * scale),
        })

    mats = [
        {"name": "Body", "color": cfg["body"], "metallic": cfg.get("metallic", 0.25), "roughness": 0.50},
        {"name": "Armor", "color": cfg["armor"], "metallic": 0.65, "roughness": 0.30},
        {"name": "Glow", "color": cfg["glow"], "emissive": cfg["glow"][:3], "metallic": 0.1, "roughness": 0.2},
        {"name": "Weapon", "color": cfg["weapon"], "emissive": cfg.get("w_emissive", [0.1, 0.0, 0.0]), "metallic": 0.7, "roughness": 0.25},
    ]

    mb = MeshBuilder()
    s = scale
    wmul = cfg.get("bulk", 1.0)
    # Torso
    mb.add_tapered_limb(0, (0, 0.90 * s, 0), (0, 1.42 * s, 0), 0.16 * s * wmul, 0.13 * s * wmul, 0.22 * s * wmul, 0.15 * s * wmul, segs=10, rings=4, j0=0, j1=2)
    # Armor chestplate
    mb.add_box(1, (0, 1.28 * s, 0.02 * s), (0.38 * s * wmul, 0.28 * s, 0.26 * s * wmul), j=2)
    # Head + glowing eyes
    mb.add_ellipsoid(0, (0, 1.62 * s, 0.02 * s), (0.12 * s, 0.14 * s, 0.13 * s), segs=10, rings=8, j=4)
    mb.add_ellipsoid(2, (0.045 * s, 1.63 * s, 0.13 * s), (0.024 * s, 0.018 * s, 0.015 * s), segs=6, rings=4, j=4)
    mb.add_ellipsoid(2, (-0.045 * s, 1.63 * s, 0.13 * s), (0.024 * s, 0.018 * s, 0.015 * s), segs=6, rings=4, j=4)

    # Horns / Crown / Wings based on archetype
    if cfg.get("horns"):
        mb.add_cone_blade(1, (0.08 * s, 1.72 * s, 0), (0.24 * s, 2.02 * s, -0.06 * s), 0.03 * s, 0.03 * s, 0.005 * s, 0.005 * s, j=4)
        mb.add_cone_blade(1, (-0.08 * s, 1.72 * s, 0), (-0.24 * s, 2.02 * s, -0.06 * s), 0.03 * s, 0.03 * s, 0.005 * s, 0.005 * s, j=4)
    if cfg.get("wings"):
        mb.add_cone_blade(2, (0.14 * s, 1.38 * s, -0.14 * s), (0.88 * s, 1.95 * s, -0.45 * s), 0.12 * s, 0.04 * s, 0.02 * s, 0.01 * s, j=2)
        mb.add_cone_blade(2, (-0.14 * s, 1.38 * s, -0.14 * s), (-0.88 * s, 1.95 * s, -0.45 * s), 0.12 * s, 0.04 * s, 0.02 * s, 0.01 * s, j=2)
    if cfg.get("pauldrons"):
        mb.add_ellipsoid(1, (0.26 * s * wmul, 1.44 * s, 0), (0.12 * s, 0.09 * s, 0.12 * s), segs=8, rings=6, j=2)
        mb.add_ellipsoid(1, (-0.26 * s * wmul, 1.44 * s, 0), (0.12 * s, 0.09 * s, 0.12 * s), segs=8, rings=6, j=2)

    # Arms & Legs
    mb.add_tapered_limb(0, (0.20 * s * wmul, 1.41 * s, 0), (0.45 * s * wmul, 1.05 * s, 0.04 * s), 0.065 * s * wmul, 0.065 * s * wmul, 0.045 * s, 0.045 * s, segs=8, rings=3, j0=5, j1=7)
    mb.add_tapered_limb(0, (-0.20 * s * wmul, 1.41 * s, 0), (-0.45 * s * wmul, 1.05 * s, 0.04 * s), 0.065 * s * wmul, 0.065 * s * wmul, 0.045 * s, 0.045 * s, segs=8, rings=3, j0=8, j1=10)
    mb.add_tapered_limb(1, (0.12 * s * wmul, 0.92 * s, 0), (0.12 * s * wmul, 0.04 * s, 0), 0.085 * s * wmul, 0.085 * s * wmul, 0.055 * s, 0.055 * s, segs=8, rings=3, j0=11, j1=12)
    mb.add_tapered_limb(1, (-0.12 * s * wmul, 0.92 * s, 0), (-0.12 * s * wmul, 0.04 * s, 0), 0.085 * s * wmul, 0.085 * s * wmul, 0.055 * s, 0.055 * s, segs=8, rings=3, j0=13, j1=14)

    # Weapon
    mb.add_cone_blade(3, (-0.45 * s * wmul, 1.05 * s, 0.08 * s), (-0.45 * s * wmul, 1.18 * s, 1.15 * s), 0.06 * s, 0.03 * s, 0.008 * s, 0.008 * s, j=10)

    anims = build_humanoid_animations()
    build_glb(filepath, mats, joints, mb, anims)


def create_prop(kind, filepath):
    mb = MeshBuilder()
    if kind == "arch_gothic":
        mats = [
            {"name": "Stone", "color": [0.16, 0.15, 0.19, 1.0], "metallic": 0.1, "roughness": 0.85},
            {"name": "Rune", "color": [0.85, 0.15, 0.35, 1.0], "emissive": [0.7, 0.1, 0.25], "metallic": 0.2, "roughness": 0.3},
        ]
        mb.add_box(0, (-2.2, 2.5, 0), (0.7, 5.0, 0.8))
        mb.add_box(0, (2.2, 2.5, 0), (0.7, 5.0, 0.8))
        mb.add_box(0, (0, 5.2, 0), (5.4, 0.8, 0.9))
        mb.add_box(1, (0, 5.2, 0.46), (3.8, 0.2, 0.05))
    elif kind == "pillar_ruined":
        mats = [{"name": "Marble", "color": [0.22, 0.22, 0.27, 1.0], "metallic": 0.08, "roughness": 0.72}]
        mb.add_box(0, (0, 0.3, 0), (1.2, 0.6, 1.2))
        mb.add_tapered_limb(0, (0, 0.6, 0), (0, 4.2, 0), 0.42, 0.42, 0.36, 0.36, segs=12, rings=3)
    elif kind == "obelisk_rune":
        mats = [
            {"name": "Obsidian", "color": [0.09, 0.08, 0.13, 1.0], "metallic": 0.4, "roughness": 0.4},
            {"name": "Glow", "color": [0.55, 0.2, 0.95, 1.0], "emissive": [0.45, 0.15, 0.85], "metallic": 0.1, "roughness": 0.2},
        ]
        mb.add_cone_blade(0, (0, 0, 0), (0, 4.5, 0), 0.65, 0.65, 0.05, 0.05)
        mb.add_box(1, (0, 2.0, 0.36), (0.18, 1.8, 0.08))
    elif kind == "tree_haunted":
        mats = [
            {"name": "Bark", "color": [0.14, 0.10, 0.12, 1.0], "metallic": 0.05, "roughness": 0.92},
            {"name": "Foliage", "color": [0.18, 0.07, 0.16, 1.0], "metallic": 0.05, "roughness": 0.8},
        ]
        mb.add_tapered_limb(0, (0, 0, 0), (0.2, 3.6, 0.1), 0.38, 0.38, 0.15, 0.15, segs=8, rings=4)
        mb.add_tapered_limb(0, (0.1, 2.8, 0), (1.3, 4.3, 0.4), 0.14, 0.14, 0.04, 0.04, segs=6, rings=2)
        mb.add_tapered_limb(0, (0.1, 2.9, 0), (-1.2, 4.1, -0.5), 0.14, 0.14, 0.04, 0.04, segs=6, rings=2)
        mb.add_ellipsoid(1, (0.2, 4.2, 0.1), (1.6, 0.9, 1.5), segs=10, rings=6)
    elif kind == "brazier_flame":
        mats = [
            {"name": "Iron", "color": [0.15, 0.14, 0.16, 1.0], "metallic": 0.8, "roughness": 0.45},
            {"name": "Ember", "color": [1.0, 0.35, 0.1, 1.0], "emissive": [1.0, 0.32, 0.08], "metallic": 0.0, "roughness": 0.2},
        ]
        mb.add_tapered_limb(0, (0, 0, 0), (0, 1.1, 0), 0.28, 0.28, 0.45, 0.45, segs=8, rings=2)
        mb.add_ellipsoid(1, (0, 1.25, 0), (0.26, 0.32, 0.26), segs=8, rings=6)
    elif kind == "crystal_void":
        mats = [{"name": "VoidCrystal", "color": [0.65, 0.15, 0.95, 1.0], "emissive": [0.55, 0.10, 0.85], "metallic": 0.3, "roughness": 0.15}]
        mb.add_cone_blade(0, (0, 0.5, 0), (0, 2.6, 0), 0.42, 0.42, 0.02, 0.02)
        mb.add_cone_blade(0, (0, 0.5, 0), (0, -0.3, 0), 0.42, 0.42, 0.02, 0.02)
    elif kind == "chest_ornate":
        mats = [
            {"name": "Wood", "color": [0.18, 0.08, 0.10, 1.0], "metallic": 0.1, "roughness": 0.7},
            {"name": "Gold", "color": [0.92, 0.72, 0.25, 1.0], "emissive": [0.25, 0.18, 0.04], "metallic": 0.85, "roughness": 0.25},
        ]
        mb.add_box(0, (0, 0.35, 0), (1.1, 0.7, 0.7))
        mb.add_box(1, (0, 0.52, 0.36), (0.22, 0.24, 0.06))
        mb.add_box(1, (0, 0.70, 0), (1.14, 0.10, 0.74))
    elif kind == "shrine_healing":
        mats = [
            {"name": "Marble", "color": [0.25, 0.24, 0.30, 1.0], "metallic": 0.2, "roughness": 0.5},
            {"name": "Grace", "color": [0.98, 0.35, 0.55, 1.0], "emissive": [0.9, 0.25, 0.45], "metallic": 0.1, "roughness": 0.2},
        ]
        mb.add_box(0, (0, 0.3, 0), (1.4, 0.6, 1.4))
        mb.add_tapered_limb(0, (0, 0.6, 0), (0, 1.9, 0), 0.35, 0.35, 0.22, 0.22, segs=10, rings=2)
        mb.add_ellipsoid(1, (0, 2.35, 0), (0.25, 0.36, 0.25), segs=10, rings=8)

    build_glb(filepath, mats, [], mb, None)


def main():
    heroines = {
        "kaelen_default": {
            "skin": [0.96, 0.82, 0.78, 1.0], "outfit_main": [0.58, 0.06, 0.14, 1.0],
            "outfit_trim": [0.12, 0.10, 0.14, 1.0], "hair": [0.78, 0.08, 0.18, 1.0],
            "glow": [1.0, 0.22, 0.35, 1.0], "boots": [0.10, 0.08, 0.10, 1.0],
            "weapon_col": [0.95, 0.25, 0.32, 1.0], "weapon_emissive": [0.55, 0.05, 0.10],
            "skirt_style": "asym_coat", "hair_style": "twin_tails", "weapon_type": "katana", "pauldrons": False,
        },
        "kaelen_alt": {
            "skin": [0.96, 0.82, 0.78, 1.0], "outfit_main": [0.10, 0.08, 0.13, 1.0],
            "outfit_trim": [0.85, 0.65, 0.25, 1.0], "hair": [0.92, 0.15, 0.28, 1.0],
            "glow": [1.0, 0.35, 0.45, 1.0], "boots": [0.35, 0.04, 0.10, 1.0],
            "weapon_col": [0.95, 0.75, 0.30, 1.0], "weapon_emissive": [0.55, 0.25, 0.08],
            "skirt_style": "asym_coat", "hair_style": "twin_tails", "weapon_type": "katana", "pauldrons": True,
        },
        "seraphina_default": {
            "skin": [0.92, 0.80, 0.82, 1.0], "outfit_main": [0.12, 0.09, 0.18, 1.0],
            "outfit_trim": [0.52, 0.18, 0.78, 1.0], "hair": [0.68, 0.62, 0.85, 1.0],
            "glow": [0.72, 0.28, 1.0, 1.0], "boots": [0.08, 0.07, 0.11, 1.0],
            "weapon_col": [0.45, 0.20, 0.75, 1.0], "weapon_emissive": [0.45, 0.12, 0.75],
            "skirt_style": "asym_coat", "hair_style": "sleek_bob", "weapon_type": "dual_daggers", "pauldrons": False,
        },
        "seraphina_alt": {
            "skin": [0.92, 0.80, 0.82, 1.0], "outfit_main": [0.45, 0.08, 0.32, 1.0],
            "outfit_trim": [0.12, 0.10, 0.16, 1.0], "hair": [0.88, 0.82, 0.96, 1.0],
            "glow": [1.0, 0.28, 0.75, 1.0], "boots": [0.14, 0.08, 0.16, 1.0],
            "weapon_col": [0.95, 0.30, 0.68, 1.0], "weapon_emissive": [0.60, 0.10, 0.45],
            "skirt_style": "dancer_ribbons", "hair_style": "sleek_bob", "weapon_type": "dual_daggers", "pauldrons": False,
        },
        "isolde_default": {
            "skin": [0.97, 0.86, 0.84, 1.0], "outfit_main": [0.24, 0.08, 0.42, 1.0],
            "outfit_trim": [0.92, 0.74, 0.28, 1.0], "hair": [0.94, 0.90, 0.82, 1.0],
            "glow": [0.35, 0.80, 1.0, 1.0], "boots": [0.18, 0.08, 0.28, 1.0],
            "weapon_col": [0.35, 0.85, 1.0, 1.0], "weapon_emissive": [0.20, 0.65, 0.95],
            "skirt_style": "slit_gown", "hair_style": "empress_long", "weapon_type": "staff", "pauldrons": True,
        },
        "isolde_alt": {
            "skin": [0.97, 0.86, 0.84, 1.0], "outfit_main": [0.65, 0.10, 0.22, 1.0],
            "outfit_trim": [0.95, 0.80, 0.38, 1.0], "hair": [0.96, 0.92, 0.88, 1.0],
            "glow": [1.0, 0.45, 0.25, 1.0], "boots": [0.28, 0.05, 0.12, 1.0],
            "weapon_col": [1.0, 0.45, 0.22, 1.0], "weapon_emissive": [0.75, 0.22, 0.08],
            "skirt_style": "slit_gown", "hair_style": "empress_long", "weapon_type": "staff", "pauldrons": True,
        },
        "freya_default": {
            "skin": [0.95, 0.81, 0.75, 1.0], "outfit_main": [0.72, 0.12, 0.14, 1.0],
            "outfit_trim": [0.78, 0.78, 0.84, 1.0], "hair": [0.85, 0.42, 0.16, 1.0],
            "glow": [1.0, 0.62, 0.18, 1.0], "boots": [0.35, 0.36, 0.42, 1.0],
            "weapon_col": [0.88, 0.86, 0.92, 1.0], "weapon_emissive": [0.45, 0.20, 0.08],
            "skirt_style": "valkyrie_tassets", "hair_style": "valkyrie_braid", "weapon_type": "greatsword", "pauldrons": True,
        },
        "freya_alt": {
            "skin": [0.95, 0.81, 0.75, 1.0], "outfit_main": [0.14, 0.14, 0.18, 1.0],
            "outfit_trim": [0.92, 0.68, 0.24, 1.0], "hair": [0.92, 0.56, 0.22, 1.0],
            "glow": [1.0, 0.30, 0.20, 1.0], "boots": [0.15, 0.12, 0.15, 1.0],
            "weapon_col": [0.95, 0.32, 0.18, 1.0], "weapon_emissive": [0.55, 0.12, 0.06],
            "skirt_style": "valkyrie_tassets", "hair_style": "valkyrie_braid", "weapon_type": "greatsword", "pauldrons": True,
        },
        "lilith_default": {
            "skin": [0.90, 0.78, 0.84, 1.0], "outfit_main": [0.14, 0.06, 0.24, 1.0],
            "outfit_trim": [0.22, 0.82, 0.92, 1.0], "hair": [0.09, 0.08, 0.14, 1.0],
            "glow": [0.25, 0.92, 0.98, 1.0], "boots": [0.10, 0.06, 0.18, 1.0],
            "weapon_col": [0.25, 0.88, 0.96, 1.0], "weapon_emissive": [0.15, 0.55, 0.78],
            "skirt_style": "dancer_ribbons", "hair_style": "twin_buns", "weapon_type": "chakrams", "pauldrons": False,
        },
        "lilith_alt": {
            "skin": [0.90, 0.78, 0.84, 1.0], "outfit_main": [0.68, 0.12, 0.42, 1.0],
            "outfit_trim": [0.95, 0.85, 0.92, 1.0], "hair": [0.18, 0.06, 0.22, 1.0],
            "glow": [1.0, 0.35, 0.75, 1.0], "boots": [0.22, 0.06, 0.18, 1.0],
            "weapon_col": [1.0, 0.42, 0.78, 1.0], "weapon_emissive": [0.65, 0.12, 0.45],
            "skirt_style": "dancer_ribbons", "hair_style": "twin_buns", "weapon_type": "chakrams", "pauldrons": False,
        },
    }
    for name, cfg in heroines.items():
        create_female_heroine(cfg, os.path.join(OUT_ROOT, "characters", f"{name}.glb"))

    enemies = {
        "ash_ghoul": {"scale": 0.95, "bulk": 0.9, "body": [0.32, 0.28, 0.30, 1.0], "armor": [0.18, 0.15, 0.17, 1.0], "glow": [0.9, 0.25, 0.2, 1.0], "weapon": [0.4, 0.35, 0.35, 1.0]},
        "blood_acolyte": {"scale": 1.0, "bulk": 0.88, "body": [0.22, 0.08, 0.14, 1.0], "armor": [0.55, 0.08, 0.16, 1.0], "glow": [1.0, 0.2, 0.35, 1.0], "weapon": [0.85, 0.15, 0.25, 1.0], "horns": True},
        "shadow_hound": {"scale": 0.82, "bulk": 1.15, "body": [0.10, 0.09, 0.14, 1.0], "armor": [0.22, 0.12, 0.32, 1.0], "glow": [0.65, 0.2, 1.0, 1.0], "weapon": [0.5, 0.2, 0.8, 1.0], "horns": True},
        "iron_sentinel": {"scale": 1.15, "bulk": 1.25, "body": [0.25, 0.27, 0.32, 1.0], "armor": [0.55, 0.58, 0.65, 1.0], "glow": [0.3, 0.85, 1.0, 1.0], "weapon": [0.7, 0.72, 0.78, 1.0], "pauldrons": True},
        "blight_archer": {"scale": 0.98, "bulk": 0.85, "body": [0.18, 0.26, 0.20, 1.0], "armor": [0.12, 0.18, 0.14, 1.0], "glow": [0.45, 0.95, 0.35, 1.0], "weapon": [0.35, 0.8, 0.3, 1.0]},
        "void_wisp": {"scale": 0.90, "bulk": 0.75, "body": [0.18, 0.10, 0.35, 1.0], "armor": [0.35, 0.18, 0.65, 1.0], "glow": [0.45, 0.75, 1.0, 1.0], "weapon": [0.55, 0.8, 1.0, 1.0], "wings": True},
        "crypt_brute": {"scale": 1.28, "bulk": 1.45, "body": [0.28, 0.22, 0.20, 1.0], "armor": [0.35, 0.28, 0.24, 1.0], "glow": [1.0, 0.45, 0.15, 1.0], "weapon": [0.5, 0.38, 0.32, 1.0], "pauldrons": True},
        "dusk_assassin": {"scale": 1.0, "bulk": 0.85, "body": [0.12, 0.10, 0.16, 1.0], "armor": [0.24, 0.14, 0.30, 1.0], "glow": [0.95, 0.25, 0.65, 1.0], "weapon": [0.85, 0.25, 0.60, 1.0]},
        # Elites (4)
        "crimson_templar": {"scale": 1.32, "bulk": 1.30, "body": [0.22, 0.08, 0.10, 1.0], "armor": [0.75, 0.10, 0.16, 1.0], "glow": [1.0, 0.28, 0.22, 1.0], "weapon": [0.95, 0.25, 0.20, 1.0], "w_emissive": [0.5, 0.08, 0.08], "horns": True, "pauldrons": True},
        "abyssal_matron": {"scale": 1.24, "bulk": 1.05, "body": [0.20, 0.08, 0.28, 1.0], "armor": [0.48, 0.12, 0.58, 1.0], "glow": [0.92, 0.30, 1.0, 1.0], "weapon": [0.85, 0.25, 0.95, 1.0], "w_emissive": [0.45, 0.1, 0.6], "wings": True},
        "bone_executioner": {"scale": 1.35, "bulk": 1.35, "body": [0.72, 0.68, 0.62, 1.0], "armor": [0.18, 0.16, 0.20, 1.0], "glow": [0.35, 0.95, 0.75, 1.0], "weapon": [0.75, 0.75, 0.82, 1.0], "horns": True, "pauldrons": True},
        "obsidian_golem": {"scale": 1.45, "bulk": 1.55, "body": [0.10, 0.09, 0.14, 1.0], "armor": [0.20, 0.18, 0.26, 1.0], "glow": [1.0, 0.42, 0.12, 1.0], "weapon": [0.95, 0.38, 0.10, 1.0], "w_emissive": [0.6, 0.18, 0.04], "pauldrons": True},
    }
    for name, cfg in enemies.items():
        create_enemy_or_boss(cfg, os.path.join(OUT_ROOT, "enemies", f"{name}.glb"))

    bosses = {
        "boss_malakor": {"scale": 1.75, "bulk": 1.50, "body": [0.24, 0.09, 0.10, 1.0], "armor": [0.45, 0.12, 0.14, 1.0], "glow": [1.0, 0.18, 0.12, 1.0], "weapon": [0.95, 0.22, 0.15, 1.0], "w_emissive": [0.65, 0.08, 0.05], "horns": True, "pauldrons": True},
        "boss_vaelora": {"scale": 1.58, "bulk": 1.05, "body": [0.85, 0.78, 0.88, 1.0], "armor": [0.72, 0.56, 0.24, 1.0], "glow": [0.95, 0.75, 0.28, 1.0], "weapon": [1.0, 0.82, 0.35, 1.0], "w_emissive": [0.6, 0.45, 0.1], "wings": True, "pauldrons": True},
        "boss_morwen": {"scale": 1.62, "bulk": 1.15, "body": [0.16, 0.18, 0.22, 1.0], "armor": [0.26, 0.12, 0.34, 1.0], "glow": [0.45, 1.0, 0.55, 1.0], "weapon": [0.4, 0.95, 0.5, 1.0], "w_emissive": [0.15, 0.55, 0.2], "horns": True, "wings": True},
        "boss_kaelthar": {"scale": 1.82, "bulk": 1.55, "body": [0.18, 0.22, 0.30, 1.0], "armor": [0.35, 0.42, 0.56, 1.0], "glow": [0.30, 0.85, 1.0, 1.0], "weapon": [0.45, 0.88, 1.0, 1.0], "w_emissive": [0.15, 0.5, 0.75], "horns": True, "pauldrons": True},
        "boss_azrael": {"scale": 1.92, "bulk": 1.38, "body": [0.14, 0.06, 0.20, 1.0], "armor": [0.78, 0.12, 0.32, 1.0], "glow": [1.0, 0.22, 0.65, 1.0], "weapon": [1.0, 0.28, 0.72, 1.0], "w_emissive": [0.7, 0.1, 0.45], "horns": True, "wings": True, "pauldrons": True},
    }
    for name, cfg in bosses.items():
        create_enemy_or_boss(cfg, os.path.join(OUT_ROOT, "bosses", f"{name}.glb"))

    props = [
        "arch_gothic", "pillar_ruined", "obelisk_rune", "tree_haunted",
        "brazier_flame", "crystal_void", "chest_ornate", "shrine_healing",
    ]
    for p in props:
        create_prop(p, os.path.join(OUT_ROOT, "environments", f"{p}.glb"))

    print(f"Generated {len(heroines)} heroine models, {len(enemies)} enemy models, {len(bosses)} boss models, and {len(props)} environment props.")


if __name__ == "__main__":
    main()
