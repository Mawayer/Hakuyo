"""The hero's portrait for the HUD: his own model, inside the ring that is already on it (D212).

    python tools/hero_rebuild/new_head/portrait.py <built head, without .glb>

Run it after build.py on a new head. It redraws only the inside of assets/ui/hud38/portrait.png."""
import sys

from build import *

OUT = R + "assets/ui/hud38/portrait.png"
INSIDE = 147  # px from the middle to the ring


def make(head):
    ring = np.asarray(Image.open(OUT).convert("RGBA")).astype(float) / 255
    n = ring.shape[0]
    y, x = np.mgrid[:n, :n] + 0.5
    back = np.array([0.20, 0.36, 0.40])
    im = draw([whole(head)], -20, 4, center=(0.0, 0.90, 0.02), size=0.72, persp=1.6, W=n, ss=3, outline=0.021, bg=tuple(back))
    empty = (np.abs(im - back).sum(2) < 0.02)[..., None]
    im = np.where(empty, im * (1.12 - 0.35 * np.clip((y / n - 0.2) / 0.7, 0, 1)[..., None]), im)
    k = np.clip(INSIDE + 0.5 - np.hypot(x - n / 2, y - n / 2), 0, 1)[..., None]
    ring[..., :3] = ring[..., :3] * (1 - k) + im * k
    ring[..., 3] = np.maximum(ring[..., 3], k[..., 0])
    return Image.fromarray((ring * 255 + 0.5).clip(0, 255).astype("u1"))


if __name__ == "__main__":
    make(sys.argv[1]).save(OUT, optimize=True)
