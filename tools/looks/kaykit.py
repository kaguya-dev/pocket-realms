"""Reads the KayKit heroes: every part as plain arrays in the shared skeleton's space."""
import json, os, struct
import numpy as np
from PIL import Image

HEROES = os.path.join(os.path.dirname(__file__), "../../game/assets/heroes")
KINDS = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
SIZES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def rotation(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


class Hero:
    def __init__(self, name):
        raw = open(f"{HEROES}/{name}.glb", "rb").read()
        size = struct.unpack("<I", raw[12:16])[0]
        self.j = json.loads(raw[20:20 + size])
        self.bin = raw[20 + size + 8:]
        self.texture = np.asarray(Image.open(f"{HEROES}/{name}_{name.lower()}_texture.png").convert("RGB")).astype(float) / 255
        nodes = self.j["nodes"]
        self.parent = {c: i for i, n in enumerate(nodes) for c in n.get("children", [])}
        self.joints = [nodes[i]["name"] for i in self.j["skins"][0]["joints"]]

    def read(self, index):
        a = self.j["accessors"][index]
        view = self.j["bufferViews"][a["bufferView"]]
        kind, n = KINDS[a["componentType"]], SIZES[a["type"]]
        start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        return np.frombuffer(self.bin, kind, a["count"] * n, start).reshape(-1, n)

    def world(self, node):
        m = np.eye(4)
        while node is not None:
            n = self.j["nodes"][node]
            local = np.eye(4)
            local[:3, :3] = rotation(n.get("rotation", [0, 0, 0, 1])) * np.array(n.get("scale", [1, 1, 1]))
            local[:3, 3] = n.get("translation", [0, 0, 0])
            m = local @ m
            node = self.parent.get(node)
        return m

    def part(self, name):
        """dict: v, n, uv, c (texture colour at each corner), b, w, i"""
        index = next(i for i, n in enumerate(self.j["nodes"]) if n.get("name") == name and "mesh" in n)
        node = self.j["nodes"][index]
        p = self.j["meshes"][node["mesh"]]["primitives"][0]
        at = p["attributes"]
        out = {"v": self.read(at["POSITION"]).astype(float), "n": self.read(at["NORMAL"]).astype(float), "uv": self.read(at["TEXCOORD_0"]).astype(float),
               "i": self.read(p["indices"]).reshape(-1, 3).astype(int)}
        if "skin" in node:
            out["b"], out["w"] = self.read(at["JOINTS_0"]).astype(int), self.read(at["WEIGHTS_0"]).astype(float)
        else:
            m = self.world(index)
            out["v"] = out["v"] @ m[:3, :3].T + m[:3, 3]
            out["n"] = out["n"] @ m[:3, :3].T
            bone = self.joints.index(self.j["nodes"][self.parent[index]]["name"])
            out["b"] = np.tile([bone, 0, 0, 0], (len(out["v"]), 1))
            out["w"] = np.tile([1.0, 0, 0, 0], (len(out["v"]), 1))
        h, w, _ = self.texture.shape
        x, y = np.clip((out["uv"][:, 0] * w).astype(int), 0, w - 1), np.clip((out["uv"][:, 1] * h).astype(int), 0, h - 1)
        out["c"] = self.texture[y, x]
        return out


def item(name):
    """A weapon model, as arrays around the hand that holds it."""
    folder = os.path.join(HEROES, "../items")
    j = json.load(open(f"{folder}/{name}.gltf"))
    data = open(f"{folder}/{j['buffers'][0]['uri']}", "rb").read()
    def read(index):
        a = j["accessors"][index]; view = j["bufferViews"][a["bufferView"]]
        kind, n = KINDS[a["componentType"]], SIZES[a["type"]]
        return np.frombuffer(data, kind, a["count"] * n, view.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, n)
    p = j["meshes"][0]["primitives"][0]
    texture = np.asarray(Image.open(f"{folder}/{j['images'][0]['uri']}").convert("RGB")).astype(float) / 255
    at, node = p["attributes"], next(n for n in j["nodes"] if "mesh" in n)
    out = {"v": read(at["POSITION"]).astype(float), "n": read(at["NORMAL"]).astype(float), "uv": read(at["TEXCOORD_0"]).astype(float), "i": read(p["indices"]).reshape(-1, 3).astype(int)}
    r = rotation(node.get("rotation", [0, 0, 0, 1])); s = np.array(node.get("scale", [1, 1, 1]))
    out["v"], out["n"] = (out["v"] * s) @ r.T + node.get("translation", [0, 0, 0]), out["n"] @ r.T
    h, w, _ = texture.shape
    out["c"] = texture[np.clip((out["uv"][:, 1] * h).astype(int), 0, h - 1), np.clip((out["uv"][:, 0] * w).astype(int), 0, w - 1)]
    out["b"], out["w"] = np.zeros((len(out["v"]), 4), int), np.tile([1.0, 0, 0, 0], (len(out["v"]), 1))
    return out
