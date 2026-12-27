#!/usr/bin/env python3
"""Bake recolor masks for the single-mesh survivor models.

Each texel is assigned to a clothing region from the dominant bone of the triangle that uses it,
with bare skin and hair excluded by color. Output channels:
  R = vest, G = sleeves, B = pants, R+G = boots and pack, G+B = visor / accent, black = untouched.

Usage: python3 tools/bake_skin_masks.py   (needs numpy and Pillow; run from the repo root)
"""
import io
import json
import struct

import numpy as np
from PIL import Image, ImageFilter

SIZE = 1024
COLORS = {
    "vest": (255, 0, 0),
    "sleeves": (0, 255, 0),
    "pants": (0, 0, 255),
    "pack": (255, 255, 0),
    "accent": (0, 255, 255),
    "none": (0, 0, 0),
}
DTYPES = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
WIDTHS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def load_glb(path):
    raw = open(path, "rb").read()
    json_len = struct.unpack("<I", raw[12:16])[0]
    doc = json.loads(raw[20:20 + json_len])
    blob = raw[28 + json_len:]

    def accessor(index):
        acc = doc["accessors"][index]
        view = doc["bufferViews"][acc["bufferView"]]
        dtype = np.dtype(DTYPES[acc["componentType"]])
        width = WIDTHS[acc["type"]]
        start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
        stride = view.get("byteStride", dtype.itemsize * width)
        rows = [np.frombuffer(blob, dtype, width, start + k * stride) for k in range(acc["count"])]
        return np.stack(rows)

    prim = doc["meshes"][0]["primitives"][0]
    attrs = prim["attributes"]
    material = doc["materials"][prim["material"]]["pbrMetallicRoughness"]
    image = doc["images"][doc["textures"][material["baseColorTexture"]["index"]]["source"]]
    view = doc["bufferViews"][image["bufferView"]]
    start = view.get("byteOffset", 0)
    albedo = Image.open(io.BytesIO(blob[start:start + view["byteLength"]])).convert("RGB")
    bones = [doc["nodes"][n]["name"] for n in doc["skins"][0]["joints"]]
    return {
        "pos": accessor(attrs["POSITION"]),
        "uv": accessor(attrs["TEXCOORD_0"]),
        "joints": accessor(attrs["JOINTS_0"]),
        "weights": accessor(attrs["WEIGHTS_0"]),
        "tris": accessor(prim["indices"]).reshape(-1, 3).astype(int),
        "albedo": np.asarray(albedo.resize((SIZE, SIZE), Image.LANCZOS)).astype(float) / 255.0,
        "bones": bones,
    }


def region_for(character, bone, pos, rgb):
    r, g, b = rgb
    is_blue = b > r + 0.12 and b > 0.35
    is_flesh = r > 0.55 and r > g + 0.12 and g > b + 0.02
    x, y = pos[0], pos[1]
    if any(k in bone for k in ("Head", "Facial", "Eye", "Neck")):
        return "accent" if is_blue and character == "male" and y > 0.88 else "none"
    if character == "male":
        if any(k in bone for k in ("Forearm", "Hand", "Elbow", "Pinky", "Ring", "Mid", "Index", "Thumb")):
            return "sleeves" if y > 0.68 else "none"
        if "Foot" in bone or "Toe" in bone or y < 0.135:
            return "pack"
        if any(k in bone for k in ("Thigh", "Calf", "Knee")):
            return "pants"
        if "Upperarm" in bone:
            return "sleeves"
        if x < -0.055 and y > 0.60:
            return "pack"
        return "vest" if y > 0.585 else "pants"
    if is_flesh:
        return "none"
    if any(k in bone for k in ("Hand", "Pinky", "Ring", "Mid", "Index", "Thumb")):
        return "pack"
    if any(k in bone for k in ("Upperarm", "Forearm", "Elbow")):
        return "sleeves"
    if "Foot" in bone or "Toe" in bone or y < 0.10:
        return "pack"
    if any(k in bone for k in ("Thigh", "Calf", "Knee")):
        return "pants"
    return "vest" if y > 0.60 else "pants"


def bake(character, glb_path, out_path):
    mesh = load_glb(glb_path)
    mask = np.zeros((SIZE, SIZE, 3), np.uint8)
    covered = np.zeros((SIZE, SIZE), bool)
    dominant = mesh["joints"][np.arange(len(mesh["joints"])), mesh["weights"].argmax(1)]
    for tri in mesh["tris"]:
        uv = (mesh["uv"][tri] % 1.0001) * SIZE - 0.5
        lo = np.clip(np.floor(uv.min(0)).astype(int) - 1, 0, SIZE - 1)
        hi = np.clip(np.ceil(uv.max(0)).astype(int) + 1, 0, SIZE - 1)
        a, b, c = uv
        det = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(det) < 1e-9:
            continue
        xs, ys = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
        w0 = ((b[1] - c[1]) * (xs - c[0]) + (c[0] - b[0]) * (ys - c[1])) / det
        w1 = ((c[1] - a[1]) * (xs - c[0]) + (a[0] - c[0]) * (ys - c[1])) / det
        w2 = 1.0 - w0 - w1
        inside = (w0 > -0.02) & (w1 > -0.02) & (w2 > -0.02)
        for x, y, *w in zip(xs[inside], ys[inside], w0[inside], w1[inside], w2[inside]):
            vertex = tri[int(np.argmax(w))]
            pos = np.dot(w, mesh["pos"][tri])
            region = region_for(character, mesh["bones"][dominant[vertex]], pos, mesh["albedo"][y, x])
            mask[y, x] = COLORS[region]
            covered[y, x] = True
    # Pad UV islands so filtering does not pull in uncovered texels.
    for _ in range(4):
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            src_cov = np.roll(covered, (dy, dx), (0, 1))
            fill = src_cov & ~covered
            mask[fill] = np.roll(mask, (dy, dx), (0, 1))[fill]
            covered |= fill
    Image.fromarray(mask).filter(ImageFilter.MedianFilter(3)).save(out_path, optimize=True)
    lum = mesh["albedo"] @ np.array([0.2126, 0.7152, 0.0722])
    used = mask.any(2)
    print(f"{character}: {used.mean():.0%} of texels recolored, mean clothing luminance {lum[used].mean():.3f}")


if __name__ == "__main__":
    bake("male", "assets/models/survivor.glb", "assets/textures/survivor_skin_mask.png")
    bake("female", "assets/models/survivor_female.glb", "assets/textures/survivor_female_skin_mask.png")
