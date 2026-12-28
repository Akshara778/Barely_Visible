import numpy as np
from PIL import Image


def load_obj(path, radius=100):
    v = []
    f = []
    for line in open(path):
        p = line.split()
        if not p:
            continue
        if p[0] == "v":
            v.append([float(p[1]), float(p[2]), float(p[3])])
        elif p[0] == "f":
            f.append([int(p[1].split("/")[0]) - 1, int(p[2].split("/")[0]) - 1, int(p[3].split("/")[0]) - 1])
    v = np.array(v)
    f = np.array(f)
    v -= np.mean(v, axis=0)
    v /= np.max(np.linalg.norm(v, axis=1))
    v *= radius
    v[:, 1:] *= -1
    vol = sum(np.dot(v[a], np.cross(v[b], v[c])) for a, b, c in f)
    if vol < 0:
        f = f[:, [0, 2, 1]]
    return np.round(v).astype(np.int32), [tuple(face) for face in f]

def cross(a, b):
    return a[0] * b[1] - a[1] * b[0]

def barycentric_weights(pa, pb, pc):
    w_a = cross(pb, pc)
    w_b = cross(pc, pa)
    w_c = cross(pa, pb)
    return w_a, w_b, w_c

def is_top_left(e):
    return (e[1] == 0 and e[0] > 0) or (e[1] < 0)

def render_point(frame, z_buf, p, a, b, c, na, nb, nc, area_abc, light, half, ka, kd, ks, shininess):
    ab = (b[0] - a[0], b[1] - a[1])
    bc = (c[0] - b[0], c[1] - b[1])
    ca = (a[0] - c[0], a[1] - c[1])
    ap = (p[0] - a[0], p[1] - a[1])
    bp = (p[0] - b[0], p[1] - b[1])
    cp = (p[0] - c[0], p[1] - c[1])
    
    bias_ab = 0 if is_top_left(ab) else -1
    bias_bc = 0 if is_top_left(bc) else -1
    bias_ca = 0 if is_top_left(ca) else -1
    
    area_pbc, area_pca, area_pab = barycentric_weights(ap, bp, cp)
    
    if (area_pab + bias_ab >= 0 and area_pbc + bias_bc >= 0 and area_pca + bias_ca >= 0):
        w_a, w_b, w_c = area_pbc / area_abc, area_pca / area_abc, area_pab / area_abc
        z = w_a * a[2] + w_b * b[2] + w_c * c[2]
        if(z < z_buf[p[1], p[0]]):
            n = w_a * na + w_b * nb + w_c * nc
            n /= np.linalg.norm(n) if np.linalg.norm(n) != 0 else 1
            diffuse = max(float(np.dot(n, light)), 0)
            spectral = max(float(np.dot(n, half)), 0) ** shininess
            intensity = ka + kd * diffuse + ks * spectral
            intensity = np.round(np.clip(intensity, 0, 1) * 255) 
            frame[p[1], p[0]] = intensity
            z_buf[p[1], p[0]] = z
            
def vertex_normals(vertices, triangles):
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
            
def render_triangle(frame, z_buf, a, b, c, na, nb, nc, light, half, ka=0.2, kd=0.6, ks=0.6, shininess=128):
    area_abc = cross(b - a, c - a)
    if area_abc >= 0:
        return None
    b, c = c, b
    nb, nc = nc, nb
    area_abc = -area_abc
    
    size = frame.shape[0]
    min_x = max(0, min(a[0], b[0], c[0]))
    max_x = min(size - 1, max(a[0], b[0], c[0]))
    min_y = max(0, min(a[1], b[1], c[1]))
    max_y = min(size - 1, max(a[1], b[1], c[1]))
    
    for x in range(min_x, max_x + 1):
        for y in range(min_y, max_y + 1):
            p = np.array([x, y])
            render_point(frame, z_buf, p, a, b, c, na, nb, nc, area_abc, light, half, ka, kd, ks, shininess)

SIN = np.array([np.round(256 * np.sin(2 * np.pi * i / 256)) for i in range(256)], dtype=np.int32)

def sin(step): 
    return int(SIN[step % 256])

def cos(step): 
    return int(SIN[(step + 64) % 256])

def rotate_vertices(verts, ang_x, ang_y, ang_z):
    sx, cx = sin(ang_x), cos(ang_x)
    sy, cy = sin(ang_y), cos(ang_y)
    sz, cz = sin(ang_z), cos(ang_z)
    
    Rx = np.array([[256, 0, 0], [0, cx, -sx], [0, sx, cx]], dtype=np.int64)
    Ry = np.array([[cy, 0, sy], [0, 256, 0], [-sy, 0, cy]], dtype=np.int64)
    Rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 256]], dtype=np.int64)
    R = (Rx @ Ry) >> 8
    R = (R @ Rz) >> 8
    
    return ((verts.astype(np.int64) @ R.T) >> 8).astype(np.int32)

def to_screen(rotated):
    return rotated + np.array([CX, CY, CZ], dtype=np.int32)


SIZE = 512
CX, CY, CZ = SIZE // 2, SIZE // 2, SIZE // 2
frame = np.zeros((SIZE, SIZE), dtype=np.uint8)
z_buf = np.full((SIZE, SIZE), np.inf, dtype=np.float32)
light = np.array([-1, -1, -2], dtype=np.float32)
light /= np.linalg.norm(light)
view = np.array([0, 0, -1], dtype=np.float32)
half = view + light
half /= np.linalg.norm(half)

vertices, triangles = load_obj("teapot_1000.obj", radius = 200)

frames = []
for step in range(0, 256, 8):
    frame[:] = 0
    z_buf[:] = np.inf
    rv = rotate_vertices(vertices, -24, -step, 0)
    screen = to_screen(rv)
    normals = vertex_normals(rv, triangles)
    for i, (v0, v1, v2) in enumerate(triangles):
        render_triangle(frame, z_buf, screen[v0], screen[v1], screen[v2], normals[v0], normals[v1], normals[v2], light, half)
    frames.append(Image.fromarray(frame.copy()))
    
frames[0].save("phong.gif", save_all=True, append_images=frames[1:], duration=100, loop=0)