import numpy as np
from ref_model.texture import Texture
from ref_model.model import Model
from ref_model.scene import Scene

class Renderer:
    def __init__(self, size):
        self.SIZE = size
        self.frame = np.zeros((size, size, 3), dtype=np.uint8)
        self.z_buf = np.full((size, size), 0, dtype=np.float32)
    
    def cross(self, a, b):
        return a[0] * b[1] - a[1] * b[0]

    def barycentric_weights(self, pa, pb, pc):
        w_a = self.cross(pb, pc)
        w_b = self.cross(pc, pa)
        w_c = self.cross(pa, pb)
        return w_a, w_b, w_c

    def is_top_left(self, e):
        return (e[1] == 0 and e[0] > 0) or (e[1] < 0)

    def vertex_brightness(self, normals, lights, ambient):
        total = np.zeros(len(normals), dtype=np.float32)
        for light in lights:
            total += light.intensity * np.maximum(normals @ light.direction, 0)
        return ambient + (255 - ambient) * np.clip(total, 0, 1)
    
    def render_scene(self, scene: Scene):
        self.frame[:] = 0
        self.z_buf[:] = 0
        for model in scene.models:
            self.render_model(model, scene)
        return self.frame

    def render_model(self, model: Model, scene: Scene):
        mesh = model.mesh
        screen, d_vals, valid = scene.camera.to_screen(model.world_vertices())
        brightness = self.vertex_brightness(model.world_normals(), scene.lights, model.texture.ka * 255)
        for i, (v0, v1, v2) in enumerate(mesh.triangles):
            if not (valid[v0] and valid[v1] and valid[v2]):
                continue
            inv_d_a, inv_d_b, inv_d_c = 1 / d_vals[v0], 1 / d_vals[v1], 1 / d_vals[v2]
            color_a = brightness[v0] * inv_d_a
            color_b = brightness[v1] * inv_d_b
            color_c = brightness[v2] * inv_d_c
            uv_a = mesh.uvs[i][0] * inv_d_a
            uv_b = mesh.uvs[i][1] * inv_d_b
            uv_c = mesh.uvs[i][2] * inv_d_c
            self.render_triangle(screen[v0], screen[v1], screen[v2], color_a, color_b, color_c, inv_d_a, inv_d_b, inv_d_c, uv_a, uv_b, uv_c, model.texture)

    def render_triangle(self, a, b, c, color_a, color_b, color_c, inv_d_a, inv_d_b, inv_d_c, uv_a, uv_b, uv_c, texture: Texture):
        area_abc = self.cross(b - a, c - a)
        if area_abc >= 0:
            return None
        b, c = c, b
        color_b, color_c = color_c, color_b
        inv_d_b, inv_d_c = inv_d_c, inv_d_b
        uv_b, uv_c = uv_c, uv_b
        area_abc = -area_abc
        
        size = self.SIZE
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
        
        bias_ab = 0 if self.is_top_left(ab) else -1
        bias_bc = 0 if self.is_top_left(bc) else -1
        bias_ca = 0 if self.is_top_left(ca) else -1
        
        area_pbc, area_pca, area_pab = self.barycentric_weights(ap, bp, cp)
        
        inside = (area_pab + bias_ab >= 0) & (area_pbc + bias_bc >= 0) & (area_pca + bias_ca >= 0)
        if not np.any(inside):
            return None
        px, py = p[0][inside], p[1][inside]
        w_a, w_b, w_c = area_pbc[inside] / area_abc, area_pca[inside] / area_abc, area_pab[inside] / area_abc
        inv_d = w_a * inv_d_a + w_b * inv_d_b + w_c * inv_d_c
        
        front = inv_d > self.z_buf[py, px]
        if not np.any(front):
            return None
        py, px = py[front], px[front]
        inv_d = inv_d[front]
        w_a, w_b, w_c = w_a[front], w_b[front], w_c[front]
        brightness = (w_a * color_a + w_b * color_b + w_c * color_c) / inv_d
        uv = (w_a[:, None] * uv_a + w_b[:, None] * uv_b + w_c[:, None] * uv_c) / inv_d[:, None]
        tx = np.clip(np.round(uv[:, 0] * (texture.TEX_W - 1)).astype(np.int32), 0, texture.TEX_W - 1)
        ty = np.clip(np.round((1.0 - uv[:, 1]) * (texture.TEX_H - 1)).astype(np.int32), 0, texture.TEX_H - 1)
        self.frame[py, px] = np.clip(np.round(texture.texture[ty, tx] * brightness[:, None] / 255), 0, 255).astype(np.uint8)
        self.z_buf[py, px] = inv_d
