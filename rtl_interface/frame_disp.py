import numpy as np
import pygame

SIZE = 512

values = []
with open("hex/frame.hex") as f:
    for line in f:
        line = line.strip()
        if not line or line.startswith(("//", "@")):
            continue
        values.append(0 if "x" in line.lower() else int(line, 16))

img = np.array(values, dtype=np.uint8).reshape(SIZE, SIZE)
rgb = np.stack([img] * 3, axis=-1).swapaxes(0, 1)

pygame.init()
window = pygame.display.set_mode((SIZE, SIZE))
pygame.display.set_caption("Verilog frame")
pygame.surfarray.blit_array(window, rgb)
pygame.display.flip()
pygame.image.save(window, "output/verilog_frame.png")

while pygame.event.wait().type != pygame.QUIT:
    pass
pygame.quit()