import numpy as np
from ref_model.mesh import Mesh
from ref_model.texture import Texture
from ref_model.model import Model
from ref_model.camera import Camera
from ref_model.light import Light

SIZE, FOV, NEAR = 512, 60, 10
OBJ_PATH = "meshes/teapot_600.obj"
OUT_HEX = "hex/"
OUT_VH = "rtl/mesh_params.vh"

def fixed_point_hex(v):
    return format(int(round(float(v) * 2**24)) & (2**48 - 1), "012x")

def vec(v):
    return "".join(fixed_point_hex(c) for c in v)

def scalar(v):
    return fixed_point_hex(v).zfill(36)

def write(name, lines):
    with open(OUT_HEX + name, "w") as f:
        f.write("\n".join(lines) + "\n")

mesh = Mesh(OBJ_PATH, radius=200.0)
model = Model(mesh, Texture(None, ka=0.2))
camera = Camera(size=SIZE, fov=FOV, near=NEAR)
light = Light(direction=(-1, -1, -2), intensity=1.0)

write("verts.hex", [vec(v) for v in mesh.vertices])
write("normals.hex", [vec(n) for n in mesh.normals])

w = (len(mesh.vertices) - 1).bit_length()
write("triangles.hex", [format((int(a) << 2*w) | (int(b) << w) | int(c), "x") for a, b, c in mesh.triangles])


R = model.rot_mat()
V = camera.view_matrix()
M = V[:3, :3] @ R * model.scale
t = V[:3, :3] @ model.pos + V[:3, 3]

write("params.hex",
      [vec(row) for row in M] +
      [vec(t)] +
      [vec(row) for row in R] +
      [vec(light.direction), scalar(light.intensity), scalar(model.texture.ka * 255)])

with open(OUT_VH, "w") as f:
    f.write(f"localparam NUM_VERTS = {len(mesh.vertices)};\n")
    f.write(f"localparam NUM_TRIANGLES = {len(mesh.triangles)};\n")