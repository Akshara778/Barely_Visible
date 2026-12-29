import numpy as np
from PIL import Image


class Texture:
    def __init__(self, texture_path=None, shading="gouraud", ka=0.2, kd=0.6, ks=0.6, shininess=128):
        if texture_path:
            self.texture = np.array(Image.open(texture_path).convert("RGB"))
        else:
            self.texture = np.full((1, 1, 3), 255, dtype=np.uint8)
        self.TEX_H, self.TEX_W = self.texture.shape[:2]
        self.ka = ka
        self.kd = kd
        self.ks = ks
        self.shininess = shininess
        self.shading = shading
        