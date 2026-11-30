"""Tsukimi — the living sky. A still lake under mountains and the moon.

Shizen (lake, ridges) + Yūgen (veiled moon) + Seijaku (still water) + tech
(the moon's reflection breaks into scan-line dashes, the water is raked like
karesansui) + lofi (grain, vignette). Alive: the moon shows the real phase for
the given date and the palette follows the time of day.

Usage: tsukimi --palette PALETTE.json OUT.png WIDTH HEIGHT [YYYY-MM-DD HH:MM]

Without a date and time it draws the current local time. The palette (every
colour and the time-of-day table) comes from theme.nix as JSON. The image is
written to OUT.tmp and renamed over OUT, so readers never see half a file.

Memory: the picture is drawn in horizontal strips of float32. Only the sky
rows the lake mirrors are kept (as float32) for the water, and the finished
picture is kept as uint8. The output matches the original all-in-one float64
version within ±1 per channel; the random streams (fixed seeds) are drawn in
the same order, so a date and time always give the same image.
"""
import argparse
import datetime as dt
import json
import math
import os

import numpy as np
from PIL import Image

F32 = np.float32
STRIP = 128                 # rows per strip
HORIZON = 0.68              # where the mountains meet the water (fraction of H)


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], dtype=np.float64)


def mix(a, b, t):
    return a * (1 - t) + b * t


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def noise1d(n, octaves, seed, rough=0.5):
    r = np.random.default_rng(seed)
    t = np.linspace(0, 1, n)
    total, amp, freq, norm = np.zeros(n), 1.0, 3, 0.0
    for _ in range(octaves):
        pts = r.uniform(-1, 1, freq + 1)
        idx = np.minimum((t * freq).astype(int), freq - 1)
        f = (1 - np.cos((t * freq - idx) * np.pi)) / 2
        total += amp * (pts[idx] * (1 - f) + pts[idx + 1] * f)
        norm += amp
        amp *= rough
        freq *= 2
    return total / norm


def c32(col):
    """A colour as a float32 pixel, ready to broadcast over (rows, W, 3)."""
    return np.asarray(col, F32)[None, None, :]


def col32(a):
    """A per-row array as a float32 (rows, 1, 1) factor."""
    return np.asarray(a, F32)[:, None, None]


def render(pal, W, H, when):
    rng = np.random.default_rng(3)

    # --- the real moon phase (0 = new, 0.5 = full) --------------------------
    synodic = 29.530588853
    ref_new_moon = dt.datetime(2000, 1, 6, 18, 14)
    phase = ((when - ref_new_moon).total_seconds() / 86400.0 / synodic) % 1.0
    illum = (1 - math.cos(2 * math.pi * phase)) / 2

    # --- palette by time of day ---------------------------------------------
    h = when.hour + when.minute / 60
    keys = sorted(pal["keys"], key=lambda k: k["hour"])
    for A, B in zip(keys, keys[1:]):
        if A["hour"] <= h <= B["hour"]:
            t = (h - A["hour"]) / (B["hour"] - A["hour"])
            TOP, HOR, BAND = (mix(rgb(A[n]), rgb(B[n]), t) for n in ("skyTop", "horizon", "band"))
            STARS, MOON_Y, MOON_A = (A[n] * (1 - t) + B[n] * t for n in ("stars", "moonHeight", "moonAlpha"))
            break

    DEEP = rgb(pal["deep"])
    FG = rgb(pal["moon"])
    ACCENT = rgb(pal["glitter"])
    BORDER = rgb(pal["rake"])

    aspect = W / H
    xi = np.arange(W)
    u = (xi + 0.5) / W                        # per column, float64
    v_all = (np.arange(H) + 0.5) / H          # per row, float64
    sky_rows = int(np.count_nonzero(v_all <= HORIZON))   # rows 0 .. sky_rows-1

    # --- moon (column- and row-only parts) ----------------------------------
    mx, my, mr = 0.72, MOON_Y, 0.030
    dxm = (u - mx) * aspect
    k = math.cos(2 * math.pi * phase)         # terminator x at k*half_w
    waxing = phase < 0.5                      # lit on the right while waxing
    xn = np.clip(dxm / mr, -1, 1)
    side32 = (xn if waxing else -xn).astype(F32)
    halo_col = c32(mix(HOR, rgb(pal["halo"]), 0.6))
    moon_col = mix(FG, rgb(pal["moonShade"]), 0.4)
    moon32 = c32(moon_col)
    cloud_col = c32(mix(HOR, TOP, 0.4))
    edge = my + mr * 0.95 + 0.002 * noise1d(W, 5, 31)
    cloud_x = (np.exp(-(dxm / 0.30) ** 2) * 0.55 * MOON_A).astype(F32)
    dxm32 = dxm.astype(F32)
    halo_k = MOON_A * (0.4 + 0.6 * illum)

    # --- stars (same draws, same order as drawing them in one pass) ---------
    n = int(220 * (W * H) / (3840 * 2160))
    sx, sy = rng.uniform(0, W, n).astype(int), rng.uniform(0, H * HORIZON * 0.8, n).astype(int)
    keep = (np.abs(sx / W - 0.5) > 0.14) & (np.hypot((sx / W - mx) * aspect, sy / H - my) > 0.10)
    stars = list(zip(sx[keep], sy[keep], rng.uniform(0.15, 0.55, n)[keep]))

    # --- ridges --------------------------------------------------------------
    xs = np.linspace(0, 1, W)
    ridges = []
    for base, amp, seed, col_t in [(HORIZON - 0.005, 0.085, 3, 0.35), (HORIZON + 0.0, 0.045, 8, 0.75)]:
        n1 = noise1d(W, 8, seed, 0.52)
        ridge = base - amp * (0.3 * (0.5 + 0.5 * noise1d(W, 3, seed + 7)) + 0.7 * (1 - np.abs(n1)) ** 1.5)
        ridge += 0.03 * np.exp(-((xs - 0.5) / 0.18) ** 2)             # calm centre
        ridge = np.minimum(ridge, HORIZON)
        col = mix(mix(HOR, BAND, 0.3), DEEP, col_t)
        ridges.append((ridge.astype(F32), c32(col), c32(mix(col, HOR, 0.35))))
    ridge_top = min(float(r[0].min()) for r in ridges) - 2.0 / H   # no ridge above this

    # --- water (row-only parts, float64 so every index and step matches) ----
    rows = np.arange(H)
    hz_px = HORIZON * H
    mirror_rows = np.clip((2 * hz_px - rows - 1).astype(int), 0, H - 1)
    depth_w = np.clip((v_all - HORIZON) / (1 - HORIZON), 0, 1)
    shift = (np.sin(rows * 0.9) * 0.6 + noise1d(H, 6, 77) * 2.0) * (0.3 + 3.0 * depth_w) * (H / 2160)
    spread = 0.012 + 0.10 * depth_w
    row_rand = np.random.default_rng(91).uniform(0, 1, H)
    line_rows = np.floor((v_all - HORIZON) * H / max(3.0 * H / 2160, 1.0)) % 2 == 0
    jitter = (row_rand - 0.5) * spread * 0.9
    seg_f = 0.010 + 0.004 * row_rand
    seg_p = row_rand * 40
    glit_k = np.exp(-depth_w * 1.3) * MOON_A * (0.35 + 0.65 * illum) * line_rows
    glit_col = c32(mix(moon_col, ACCENT, 0.25))
    spacing = 0.010 + 0.03 * depth_w ** 1.5
    phase_l = (v_all - HORIZON) / spacing
    fl = np.abs(phase_l - np.round(phase_l))
    rake = (fl < 0.06) * (1 - depth_w) * 0.18
    shore = np.exp(-((v_all - HORIZON) / (1.5 / H)) ** 2) * 0.6
    path_x32 = dxm32
    xw32 = (u * W).astype(F32)

    # the sky rows the lake mirrors, kept for the water strips
    water_rows = np.arange(sky_rows, H)
    m_lo = int(mirror_rows[water_rows].min()) if len(water_rows) else sky_rows
    assert int(mirror_rows[water_rows].max(initial=0)) < sky_rows
    mirror_src = np.empty((sky_rows - m_lo, W, 3), F32)

    # --- lofi: vignette and grain -------------------------------------------
    vig_x = (((u - 0.5) * 1.6) ** 2).astype(F32)
    vig_y = ((v_all - 0.5) * 1.6) ** 2
    deep32 = c32(DEEP)
    border32 = c32(BORDER)
    # The original draws all the normal grain first, then all the uniform
    # grain: one generator for each, the second one skipped past the normals.
    rng_n = np.random.default_rng()
    rng_n.bit_generator.state = rng.bit_generator.state
    for r0 in range(0, H, STRIP):
        rng.normal(0, 2.0, (min(STRIP, H - r0), W, 1))
    rng_u = rng

    out = np.empty((H, W, 3), np.uint8)

    def finish(img, r0, r1):
        vig = 1 - F32(0.32) * np.clip(vig_x[None, :] + vig_y[r0:r1, None].astype(F32), 0, 1)
        img = mix(img, deep32, col32(shore[r0:r1]))
        img = img * vig[..., None]
        img = img + rng_n.normal(0, 2.0, (r1 - r0, W, 1)).astype(F32)
        img = img + rng_u.uniform(-0.5, 0.5, (r1 - r0, W, 3)).astype(F32)
        out[r0:r1] = np.clip(np.round(img), 0, 255).astype(np.uint8)

    # --- sky and ridges, in strips ------------------------------------------
    for r0 in range(0, sky_rows, STRIP):
        r1 = min(r0 + STRIP, sky_rows)
        v = v_all[r0:r1]
        v32 = v.astype(F32)[:, None]

        sky_t = smoothstep(0.0, HORIZON, v) ** 1.6
        sky = mix(TOP[None], HOR[None], sky_t[:, None])
        band = np.exp(-((v - HORIZON) / 0.06) ** 2)
        sky = mix(sky, BAND[None], (band * 0.55)[:, None])
        sky = np.broadcast_to(sky.astype(F32)[:, None, :], (r1 - r0, W, 3))

        # moon: real phase, terminator drawn as an ellipse
        dym = v - my
        d = np.sqrt(dxm32[None, :] ** 2 + (dym.astype(F32) ** 2)[:, None])
        halo = (np.exp(-(d / F32(0.18)) ** 2) * F32(0.35) + np.exp(-(d / F32(0.05)) ** 2) * F32(0.30)) * F32(halo_k)
        sky = mix(sky, halo_col, np.clip(halo, 0, 1)[..., None])
        disc = 1 - smoothstep(F32(mr - 0.0012), F32(mr + 0.0012), d)
        sky_no_moon = sky                  # the lake reflects the glow, not a hard disc
        yn = np.clip(dym / mr, -1, 1)
        half_w = np.sqrt(np.clip(1 - yn ** 2, 0, 1)).astype(F32)
        lit = smoothstep(F32(-0.04), F32(0.04), side32[None, :] - F32(k) * half_w[:, None])
        earthshine = mix(sky, moon32, F32(0.10))
        moon_px = mix(earthshine, moon32, lit[..., None])
        sky = mix(sky, moon_px, (disc * F32(MOON_A))[..., None])
        # a thin cloud drifting over the lower edge of the moon (yugen)
        cloud_a = np.exp(-((v32 - edge.astype(F32)[None, :]) / F32(0.007)) ** 2) * cloud_x[None, :]
        sky = mix(sky, cloud_col, cloud_a[..., None])

        # stars
        for xx, yy, b in stars:
            if r0 <= yy < r1:
                sky[yy - r0, xx] = mix(sky[yy - r0, xx], FG.astype(F32), F32(b * STARS))

        # distant ridges sitting on the horizon (ink-wash, two layers)
        img = sky
        if v[-1] >= ridge_top:
            for ridge, col, col2 in ridges:
                dv = v32 - ridge[None, :]
                inside = smoothstep(F32(-1.0 / H), F32(1.0 / H), dv) * col32(v <= HORIZON)[..., 0]
                depth = np.clip(dv / F32(0.05), 0, 1)
                fill = mix(col, col2, depth[..., None])
                img = mix(img, fill, inside[..., None])

        # what the lake mirrors: the scene, with the glow instead of the disc
        lo, hi = max(r0, m_lo), r1
        if lo < hi:
            refl = mix(img, sky_no_moon, (disc * col32(v < HORIZON)[..., 0])[..., None])
            mirror_src[lo - m_lo:hi - m_lo] = refl[lo - r0:hi - r0]

        finish(img, r0, r1)

    # --- water: the mirrored scene, darker, rippled, in strips --------------
    for r0 in range(sky_rows, H, STRIP):
        r1 = min(r0 + STRIP, H)
        # horizontal ripple: each row shifts sideways a little, more toward the viewer
        cols = np.clip((xi[None, :] + shift[r0:r1, None]).astype(int), 0, W - 1)
        img = mirror_src[mirror_rows[r0:r1, None] - m_lo, cols]
        img = mix(img, deep32, col32(0.22 + 0.50 * depth_w[r0:r1]))

        # the moon's path on the water: broken horizontal dashes, like scan lines
        sp = spread[r0:r1, None].astype(F32)
        seg = 0.5 + 0.5 * np.sin(xw32[None, :] * seg_f[r0:r1, None].astype(F32) + seg_p[r0:r1, None].astype(F32))
        glitter = np.exp(-((path_x32[None, :] - jitter[r0:r1, None].astype(F32)) / sp) ** 2)
        glitter = glitter * smoothstep(F32(0.30), F32(0.85), seg) * glit_k[r0:r1, None].astype(F32)
        img = mix(img, glit_col, (np.clip(glitter, 0, 1) * F32(0.75))[..., None])

        # raked calm: very faint horizontal lines across the far water (karesansui echo)
        img = mix(img, border32, col32(rake[r0:r1]))

        finish(img, r0, r1)

    return out, phase, illum


def main():
    p = argparse.ArgumentParser(description="Draw the Tsukimi wallpaper.")
    p.add_argument("--palette", required=True, help="JSON palette from theme.nix")
    p.add_argument("out")
    p.add_argument("width", type=int)
    p.add_argument("height", type=int)
    p.add_argument("date", nargs="?", help="YYYY-MM-DD (default: today, local time)")
    p.add_argument("time", nargs="?", help="HH:MM (default: now, local time)")
    a = p.parse_args()

    if a.date and a.time:
        when = dt.datetime.strptime(a.date + " " + a.time, "%Y-%m-%d %H:%M")
    elif a.date or a.time:
        p.error("give both the date and the time, or neither")
    else:
        when = dt.datetime.now().replace(second=0, microsecond=0)

    with open(a.palette) as f:
        pal = json.load(f)

    img, phase, illum = render(pal, a.width, a.height, when)
    tmp = a.out + ".tmp"
    Image.fromarray(img).save(tmp, format="PNG", compress_level=1)
    os.replace(tmp, a.out)
    print(f"{when:%Y-%m-%d %H:%M}  moon phase {phase:.3f}  illuminated {illum:.0%}")


if __name__ == "__main__":
    main()
