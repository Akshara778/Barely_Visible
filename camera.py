import numpy as np
from PIL import Image

class Camera:
    def __init__(self, size=512, fov=60, near=10):
        self.SIZE = size
        self.CX = size // 2
        self.CY = size // 2
        self.FOV = fov
        self.F = (size / 2) / np.tan(np.radians(fov / 2))
        self.NEAR = near
        self.target = np.array([0, 0, 0], dtype=np.float32)
        self.up = np.array([0, -1, 0], dtype=np.float32)
        self.yaw = 0.0
        self.pitch = 0.4
        self.dist = 500.0
    
    def orbit(self, d_yaw, d_pitch):
        self.yaw += d_yaw
        self.pitch = np.clip(self.pitch + d_pitch, -1.5, 1.5)
    
    def zoom(self, d_dist):
        self.dist = max(self.dist + d_dist, 250.0)
    
    def eye_dir(self):
        x = self.dist * np.cos(self.pitch) * np.sin(self.yaw)
        y = -self.dist * np.sin(self.pitch)
        z = -self.dist * np.cos(self.pitch) * np.cos(self.yaw)
        return np.array([x, y, z], dtype=np.float32)

    def view_matrix(self, dtype=np.float32):
        eye = self.eye_dir()
        f = self.target - eye
        f /= np.linalg.norm(f)
        r = np.cross(f, self.up)
        r /= np.linalg.norm(r)
        u = np.cross(r, f)
        u /= np.linalg.norm(u)
        V = np.eye(4, dtype=np.float32)
        V[:3, :3] = np.vstack([r, u, f])
        V[:3, 3] = -V[:3, :3] @ eye
        return V
    
    def to_screen(self, world_coords):
        V = self.view_matrix()
        n = len(world_coords)
        v = np.hstack([world_coords, np.ones((n, 1), dtype=np.float32)])
        v_cam = v @ V.T
        d_vals = v_cam[:, 2]
        valid = d_vals > self.NEAR
        screen = np.zeros((n, 2), dtype=np.int32)
        d = d_vals[valid]
        screen[valid, 0] = np.round(v_cam[valid, 0] * self.F / d + self.CX).astype(np.int32)
        screen[valid, 1] = np.round(-v_cam[valid, 1] * self.F / d + self.CY).astype(np.int32)
        return screen, d_vals, valid
