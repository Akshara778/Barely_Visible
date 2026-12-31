import numpy as np
import pygame
from ref_model.mesh import Mesh
from ref_model.texture import Texture
from ref_model.model import Model
from ref_model.scene import Scene
from ref_model.camera import Camera
from ref_model.light import Light
from ref_model.renderer import Renderer

SIZE = 512
FOV = 60
NEAR = 10

light_1 = Light(direction=(-1, -1, -2), intensity=1.0)

mesh_1 = Mesh("../meshes/african_head.obj", radius=200.0)
texture_1 = Texture(None, ka=0.2)

mesh_2 = Mesh("../meshes/teapot_1000.obj", radius=200.0)
texture_2 = Texture(None, ka=0.2)


camera = Camera(size=SIZE, fov=FOV, near=NEAR)
scene = Scene(camera)
scene.add_model(Model(mesh_1, texture_1))
scene.add_model(Model(mesh_2, texture_2, pos=[0, -15, -135], ori=(0, -np.pi/2, np.pi/4), scale=0.5))
scene.add_light(light_1)

renderer = Renderer(SIZE)


pygame.init()
window = pygame.display.set_mode((SIZE, SIZE))
pygame.display.set_caption("Software Rasterizer")
clock = pygame.time.Clock()

wireframe = False
running = True
while running:
    dt = clock.tick(60) / 1000.0

    for event in pygame.event.get():
        if event.type == pygame.QUIT:
            running = False
        elif event.type == pygame.KEYDOWN and event.key == pygame.K_p:
            wireframe = not wireframe

    keys = pygame.key.get_pressed()
    if keys[pygame.K_LEFT] or keys[pygame.K_a]:
        camera.orbit(-1.5 * dt, 0)
    if keys[pygame.K_RIGHT] or keys[pygame.K_d]:
        camera.orbit(1.5 * dt, 0)
    if keys[pygame.K_UP] or keys[pygame.K_w]:
        camera.orbit(0, 1.5 * dt)
    if keys[pygame.K_DOWN] or keys[pygame.K_s]:
        camera.orbit(0, -1.5 * dt)
    if keys[pygame.K_q]:
        camera.zoom(-250 * dt)
    if keys[pygame.K_e]:
        camera.zoom(250 * dt)

    if wireframe:
        window.fill((0, 0, 0))
        for model in scene.models:
            screen, d_vals, valid = scene.camera.to_screen(model.world_vertices())
            for v0, v1, v2 in model.mesh.triangles:
                if not (valid[v0] and valid[v1] and valid[v2]):
                    continue
                a, b, c = screen[v0], screen[v1], screen[v2]
                if renderer.cross(b - a, c - a) >= 0:
                    continue
                pygame.draw.polygon(window, (0, 255, 0), [tuple(a), tuple(b), tuple(c)], 1)
    
    else:
        frame = renderer.render_scene(scene)
        pygame.surfarray.blit_array(window, frame.swapaxes(0, 1))
        
    pygame.display.flip()

pygame.quit()