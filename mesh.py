import numpy as np


class Mesh:
    def __init__(self, obj_path, radius=100):
        self.vertices, self.triangles, self.uvs = self.load_obj(obj_path, radius)
        self.normals = self.vertex_normals(self.vertices, self.triangles)
        
    def vertex_normals(self, vertices, triangles):
        normals = np.zeros_like(vertices, dtype=np.float32)
        for v0, v1, v2 in triangles:
            e1 = vertices[v1] - vertices[v0]
            e2 = vertices[v2] - vertices[v0]
            normal = np.cross(e1, e2).astype(np.float32)
            normals[v0] += normal
            normals[v1] += normal
            normals[v2] += normal
        norm = np.linalg.norm(normals, axis=1, keepdims=True)
        norm[norm == 0] = 1.0
        return normals / norm
    
    def load_obj(self, obj_path, radius=100):
        v = []
        vt = []
        f = []
        f_uv = []
        for line in open(obj_path):
            p = line.split()
            if not p:
                continue
            if p[0] == "v":
                v.append([float(p[1]), float(p[2]), float(p[3])])
            elif p[0] == "vt":
                vt.append([float(p[1]), float(p[2])])
            elif p[0] == "f":
                parts = [q.split("/") for q in p[1:4]]
                f.append([int(q[0]) - 1 for q in parts])
                f_uv.append([int(q[1]) - 1 if len(q) > 1 and q[1] else 0 for q in parts])
        v = np.array(v)
        f = np.array(f)
        f_uv = np.array(f_uv)
        v -= np.mean(v, axis=0)
        v /= np.max(np.linalg.norm(v, axis=1))
        v *= radius
        v[:, 1:] *= -1
        vol = sum(np.dot(v[a], np.cross(v[b], v[c])) for a, b, c in f)
        if vol < 0:
            f = f[:, [0, 2, 1]]
            f_uv = f_uv[:, [0, 2, 1]]
        if vt:
            uvs = np.array(vt, dtype=np.float32)[f_uv]
        else:
            uvs = np.zeros((len(f), 3, 2), dtype=np.float32)
        return np.round(v).astype(np.int32), [tuple(face) for face in f], uvs