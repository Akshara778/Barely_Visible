import numpy as np
from PIL import Image
from camera import Camera

class Scene:
    def __init__(self, camera: Camera):
        self.camera = camera
        self.models = []
        self.lights = []
        
    def add_model(self, model):
        self.models.append(model)
    
    def add_light(self, light):
        self.lights.append(light)
        