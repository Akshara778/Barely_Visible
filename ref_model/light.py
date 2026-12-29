import numpy as np

class Light:
    def __init__(self, direction=(-1, -1, -2), intensity=1.0):
        self.direction = np.array(direction, dtype=np.float32)
        self.direction /= np.linalg.norm(self.direction)
        self.intensity = intensity