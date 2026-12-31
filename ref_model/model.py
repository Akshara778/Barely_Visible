import numpy as np
from ref_model.mesh import Mesh
from ref_model.texture import Texture

class Model:
    def __init__(self, mesh: Mesh, texture: Texture, pos=(0, 0, 0), ori=(0, 0, 0), scale=1.0):
        self.mesh = mesh
        self.texture = texture
        self.pos = np.array(pos, dtype=np.float32)
        self.ori = np.array(ori, dtype=np.float32)
        self.scale = scale
    
    def rot_mat(self):
        ax, ay, az = self.ori
        ax = np.clip(ax, -np.radians(85), np.radians(85))
        sx, cx = np.sin(ax), np.cos(ax)
        sy, cy = np.sin(ay), np.cos(ay)
        sz, cz = np.sin(az), np.cos(az)
        Rx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]], dtype=np.float32)
        Ry = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]], dtype=np.float32)
        Rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]], dtype=np.float32)
        return Ry @ Rx @ Rz
    
    def world_vertices(self):
        R = self.rot_mat()
        return (self.mesh.vertices @ R.T) * self.scale + self.pos
    
    def world_normals(self):
        R = self.rot_mat()
        return self.mesh.normals @ R.T