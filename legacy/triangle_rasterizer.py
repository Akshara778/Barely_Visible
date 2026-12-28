import numpy as np
import pygame
import os
from PIL import Image


def load_obj(path, radius=100):
    v = []
    vt = []
    f = []
    f_uv = []
    for line in open(path):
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

def cross(a, b):
    return a[0] * b[1] - a[1] * b[0]

def barycentric_weights(pa, pb, pc):
    w_a = cross(pb, pc)
    w_b = cross(pc, pa)
    w_c = cross(pa, pb)
    return w_a, w_b, w_c

def is_top_left(e):
    return (e[1] == 0 and e[0] > 0) or (e[1] < 0)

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

def vertex_color(normal, light, inv_d):
    ambient = 50
    d = max(np.dot(normal, light), 0)
    return inv_d * (d * (255 - ambient) + ambient)
            
def render_triangle(frame, z_buf, a, b, c, color_a, color_b, color_c, inv_d_a, inv_d_b, inv_d_c, uv_a, uv_b, uv_c):
    area_abc = cross(b - a, c - a)
    if area_abc >= 0:
        return None
    b, c = c, b
    color_b, color_c = color_c, color_b
    inv_d_b, inv_d_c = inv_d_c, inv_d_b
    uv_b, uv_c = uv_c, uv_b
    area_abc = -area_abc
    
    size = frame.shape[0]
    min_x = max(0, min(a[0], b[0], c[0]))
    max_x = min(size - 1, max(a[0], b[0], c[0]))
    min_y = max(0, min(a[1], b[1], c[1]))
    max_y = min(size - 1, max(a[1], b[1], c[1]))
    
    x = np.arange(min_x, max_x + 1)
    y = np.arange(min_y, max_y + 1)
    p = np.meshgrid(x, y)
    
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
    
    inside = (area_pab + bias_ab >= 0) & (area_pbc + bias_bc >= 0) & (area_pca + bias_ca >= 0)
    if not np.any(inside):
        return None
    px, py = p[0][inside], p[1][inside]
    w_a, w_b, w_c = area_pbc[inside] / area_abc, area_pca[inside] / area_abc, area_pab[inside] / area_abc
    inv_d = w_a * inv_d_a + w_b * inv_d_b + w_c * inv_d_c
    
    front = inv_d > z_buf[py, px]
    if not np.any(front):
        return None
    py, px = py[front], px[front]
    inv_d = inv_d[front]
    w_a, w_b, w_c = w_a[front], w_b[front], w_c[front]
    brightness = (w_a * color_a + w_b * color_b + w_c * color_c) / inv_d
    uv = (w_a[:, None] * uv_a + w_b[:, None] * uv_b + w_c[:, None] * uv_c) / inv_d[:, None]
    tx = np.clip(np.round(uv[:, 0] * (TEX_W - 1)).astype(np.int32), 0, TEX_W - 1)
    ty = np.clip(np.round((1.0 - uv[:, 1]) * (TEX_H - 1)).astype(np.int32), 0, TEX_H - 1)
    frame[py, px] = np.clip(np.round(texture[ty, tx] * brightness[:, None] / 255), 0, 255).astype(np.uint8)
    z_buf[py, px] = inv_d

def view_matrix(eye, target, up=np.array([0, -1, 0], dtype=np.float32)):
    f = target - eye
    f /= np.linalg.norm(f)
    r = np.cross(f, up)
    r /= np.linalg.norm(r)
    u = np.cross(r, f)
    u /= np.linalg.norm(u)
    
    V = np.eye(4, dtype=np.float32)
    V[:3, :3] = np.vstack([r, u, f])
    V[:3, 3] = -V[:3, :3] @ eye
    return V

def to_screen(world_coords, V):
    n = len(world_coords)
    v = np.hstack([world_coords, np.ones((n, 1), dtype=np.float32)])
    v_cam = v @ V.T
    d_vals = v_cam[:, 2]
    valid = d_vals > NEAR
    screen = np.zeros((n, 2), dtype=np.int32)
    d = d_vals[valid]
    screen[valid, 0] = np.round(v_cam[valid, 0] * F / d + CX).astype(np.int32)
    screen[valid, 1] = np.round(-v_cam[valid, 1] * F / d + CY).astype(np.int32)
    return screen, d_vals, valid

#OBJ_PATH = "teapot_1000.obj"
OBJ_PATH = "african_head.obj"
TEXTURE_PATH = "african_head_diffuse.tga"
TEX_ON = True
wireframe = False
SIZE = 512
CX, CY = SIZE // 2, SIZE // 2
FOV = 60
F = (SIZE / 2) / np.tan(np.radians(FOV / 2))
NEAR = 10

frame = np.zeros((SIZE, SIZE, 3), dtype=np.uint8)
z_buf = np.full((SIZE, SIZE), 0, dtype=np.float32)
light = np.array([-1, -1, -2], dtype=np.float32)
light = light / np.linalg.norm(light)
eye = np.array([-300, -100, -200], dtype=np.float32)
target = np.array([0, 0, 0], dtype=np.float32)

vertices, triangles, uvs = load_obj(OBJ_PATH, radius=200)
if (TEX_ON and os.path.exists(TEXTURE_PATH)):
    texture = np.array(Image.open(TEXTURE_PATH).convert("RGB"))
else:
    texture = np.full((1, 1, 3), 255, dtype=np.uint8)
TEX_H, TEX_W = texture.shape[:2]

normals = vertex_normals(vertices, triangles)

pygame.init()
window = pygame.display.set_mode((SIZE, SIZE))
pygame.display.set_caption("Software Rasterizer")
clock = pygame.time.Clock()

# Spherical coordinates for camera orbit
yaw = 0.0       # left/right angle (radians)
pitch = 0.4     # up/down angle (radians)
dist = 500.0    # distance from target

running = True
while running:
    dt = clock.tick(60) / 1000.0  # seconds since last frame

    for event in pygame.event.get():
        if event.type == pygame.QUIT:
            running = False
        elif event.type == pygame.KEYDOWN and event.key == pygame.K_p:
            wireframe = not wireframe

    # Smooth continuous camera controls
    keys = pygame.key.get_pressed()
    if keys[pygame.K_LEFT] or keys[pygame.K_a]:
        yaw -= 1.5 * dt
    if keys[pygame.K_RIGHT] or keys[pygame.K_d]:
        yaw += 1.5 * dt
    if keys[pygame.K_UP] or keys[pygame.K_w]:
        pitch = min(pitch + 1.5 * dt, 1.5)
    if keys[pygame.K_DOWN] or keys[pygame.K_s]:
        pitch = max(pitch - 1.5 * dt, -1.5)
    if keys[pygame.K_q]:
        dist = max(dist - 250 * dt, 250.0)
    if keys[pygame.K_e]:
        dist += 250 * dt

    # Convert spherical coords (yaw, pitch, dist) -> eye (x, y, z)
    # Reminder: +X right, +Y down, +Z into screen
    eye = np.array([dist * np.cos(pitch) * np.sin(yaw), -dist * np.sin(pitch), -dist * np.cos(pitch) * np.cos(yaw),], dtype=np.float32)
    V = view_matrix(eye, target)
    screen, d_vals, valid = to_screen(vertices, V)

    # Render frame
    
    if wireframe:
        window.fill((0, 0, 0))
        for v0, v1, v2 in triangles:
            if not (valid[v0] and valid[v1] and valid[v2]):
                continue
            a, b, c = screen[v0], screen[v1], screen[v2]
            if cross(b - a, c - a) >= 0:        # facing away from the camera: skip
                continue
            pygame.draw.polygon(window, (0, 255, 0), [tuple(a), tuple(b), tuple(c)], 1)
    
    else:
        frame[:] = 0
        z_buf[:] = 0
        for i, (v0, v1, v2) in enumerate(triangles):
            if not (valid[v0] and valid[v1] and valid[v2]):
                continue
            inv_d_a, inv_d_b, inv_d_c = 1 / d_vals[v0], 1 / d_vals[v1], 1 / d_vals[v2]
            color_a = vertex_color(normals[v0], light, inv_d_a)
            color_b = vertex_color(normals[v1], light, inv_d_b)
            color_c = vertex_color(normals[v2], light, inv_d_c)
            uv_a = uvs[i][0] * inv_d_a
            uv_b = uvs[i][1] * inv_d_b
            uv_c = uvs[i][2] * inv_d_c
            render_triangle(frame, z_buf, screen[v0], screen[v1], screen[v2], color_a, color_b, color_c, inv_d_a, inv_d_b, inv_d_c, uv_a, uv_b, uv_c)

        # Pygame expects (width, height, 3) RGB in column-major order (swap axes 0 and 1)
        rgb = frame.swapaxes(0, 1)
        pygame.surfarray.blit_array(window, rgb)
        
    pygame.display.flip()

pygame.quit()