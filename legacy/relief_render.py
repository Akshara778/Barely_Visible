import numpy as np
from PIL import Image

MAX_SIZE = 480      # longest side while testing
DEPTH_DIV = 0.5     # smaller = deeper relief
MARGIN = 128        # extra frame width

with Image.open("image.png") as img:
    img_gray = img.convert("L")
img_gray.thumbnail((MAX_SIZE, MAX_SIZE))   # keeps the aspect ratio
w, h = img_gray.size
img_arr = np.array(img_gray)

X, Y = np.meshgrid(np.arange(w) - w // 2, np.arange(h) - h // 2)
brightness = img_arr.ravel()
base = np.percentile(brightness[brightness > 10], 4)
px, py, pz = X.ravel(), Y.ravel(), np.clip(brightness.astype(int) - int(base), 0, None) / DEPTH_DIV


def render(angle):
    sin_a = np.sin(np.radians(angle))
    cos_a = np.cos(np.radians(angle))
    pz_1 = np.array([(1 + (np.sin(z / 255 * np.pi / 2))**2)**0.5 * 255 * 0.6 for z in pz])  # smooth the depth
    xr = px * cos_a + pz_1 * sin_a
    zr = -px * sin_a + pz_1 * cos_a

    frame_w = w + MARGIN
    frame = np.zeros((h, frame_w), dtype=np.uint8)
    z_buf = np.full((h, frame_w), -np.inf, dtype=np.float32)

    for x, y, z, b in zip(xr.tolist(), py.tolist(), zr.tolist(), brightness.tolist()):
        col = round(x) + frame_w // 2
        row = y + h // 2
        # draw a 2x2 block to fill gaps
        for r in (row, row + 1):
            for c in (col, col + 1):
                if 0 <= c < frame_w and 0 <= r < h and z > z_buf[r, c]:
                    z_buf[r, c] = z
                    frame[r, c] = b

    return Image.fromarray(frame)


frames = []
for angle in range(0, 360, 6):
    print("rendering", angle)
    frames.append(render(angle))

    
frames[0].save("relief.gif", save_all=True, append_images=frames[1:],
               duration=60, loop=0)
print("saved relief.gif")