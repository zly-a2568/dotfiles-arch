// zip.glsl — niri window open/close animation.
//
// A thin glowing crack is slashed diagonally across the window (top-left to
// bottom-right), then the crack tears open: its two clean, straight edges move
// apart perpendicular to the seam and the window is revealed between them.
// Closing runs the same effect in reverse (window -> crack -> gone).
//
// Use it for both window-open and window-close:
//
//   animations {
//       window-open {
//           duration-ms 450
//           curve "linear"
//           custom-shader path="./zip.glsl"
//       }
//       window-close {
//           duration-ms 450
//           curve "linear"
//           custom-shader path="./zip.glsl"
//       }
//   }
//
// "linear" is recommended so the crack timing below stays consistent.

// Fraction of the animation spent drawing the crack before it starts opening.
const float ZIP_CRACK_PHASE = 0.30;

vec4 zip_color(vec3 coords_geo, vec3 size_geo, float open_p) {
    float x = coords_geo.x;
    float y = coords_geo.y;
    float w = max(size_geo.x, 1.0);
    float h = max(size_geo.y, 1.0);

    float crack_p = clamp(open_p / ZIP_CRACK_PHASE, 0.0, 1.0);
    float open_t  = clamp((open_p - ZIP_CRACK_PHASE) / (1.0 - ZIP_CRACK_PHASE), 0.0, 1.0);

    float crack_e = crack_p * crack_p * (3.0 - 2.0 * crack_p);
    float open_e  = open_t * open_t * (3.0 - 2.0 * open_t);

    // Clip the whole effect to the window rectangle. The shader runs over an
    // expanded area, so without this the crack/glow would spill outside.
    float edge_px = min(min(x, 1.0 - x) * w, min(y, 1.0 - y) * h);
    float rect_mask = smoothstep(-1.0, 0.0, edge_px);

    // The seam is the top-left -> bottom-right diagonal: x - y = 0.
    float band = x - y;

    // Pixels per unit of "x - y", i.e. the distance perpendicular to the seam.
    float px_per_band = w * h / sqrt(w * w + h * h);

    // The crack is drawn from the top-left corner towards the bottom-right.
    float head = mix(-0.02, 1.06, crack_e);
    float line_vis = 1.0 - smoothstep(head - 0.045, head, x);

    // Half-width of the opening, measured in "x - y" units. 1.06 is enough to
    // cover every point of the unit square (max |x - y| is 1.0).
    float half_gap = open_e * 1.06;

    // Reveal the window inside the opening, with a ~1.5px soft edge.
    float aa = 1.5 * sqrt(1.0 / (w * w) + 1.0 / (h * h));
    float vis = 1.0 - smoothstep(half_gap - aa, half_gap + aa, abs(band));

    vec4 window = vec4(0.0);
    float shape = 0.0;
    if (x >= 0.0 && x <= 1.0 && y >= 0.0 && y <= 1.0)
    {
        vec3 coords_tex = niri_geo_to_tex * vec3(x, y, 1.0);
        vec4 texel = texture2D(niri_tex, coords_tex.st);

        // Alpha of the window texture also follows rounded corners, so using
        // it keeps the glow inside the actual visible window shape.
        shape = texel.a;
        if (open_t > 0.0)
            window = texel * vis * rect_mask;
    }

    // Glow along the two straight tear edges (they coincide before opening).
    float d_a = abs(band + half_gap) * px_per_band;
    float d_b = abs(band - half_gap) * px_per_band;

    float core = exp(-d_a * 1.15) + exp(-d_b * 1.15);
    float halo = exp(-d_a * 0.16) + exp(-d_b * 0.16);
    core *= line_vis;
    halo *= line_vis;

    // A hot tip travels along the diagonal while the crack is being drawn.
    float tip = 0.0;
    if (open_t <= 0.0 && head > 0.0 && head < 1.06) {
        vec2 d = vec2((x - head) * w, (y - head) * h);
        tip = exp(-length(d) * 0.85);
        tip *= smoothstep(0.0, 0.04, head) * (1.0 - smoothstep(0.98, 1.06, head));
    }

    // Fade the glow out once the window is nearly fully open/closed, and clip
    // it to the rounded window shape.
    float glow_fade = 1.0 - smoothstep(0.85, 1.0, open_t);
    core *= glow_fade * rect_mask * shape;
    halo *= glow_fade * rect_mask * shape;
    tip  *= glow_fade * rect_mask * shape;

    vec3 core_col = vec3(1.00, 0.97, 0.90);
    vec3 halo_col = vec3(1.00, 0.55, 0.16);

    vec3 glow_rgb =
        core_col * (core * 0.95) +
        halo_col * (halo * 0.42) +
        core_col * tip;
    float glow_a = clamp(core * 0.95 + halo * 0.42 + tip, 0.0, 1.0);
    glow_rgb = min(glow_rgb, vec3(glow_a));

    vec4 glow = vec4(glow_rgb, glow_a);

    // Premultiplied "glow over window".
    return glow + window * (1.0 - glow.a);
}

vec4 open_color(vec3 coords_geo, vec3 size_geo) {
    return zip_color(coords_geo, size_geo, niri_clamped_progress);
}

vec4 close_color(vec3 coords_geo, vec3 size_geo) {
    return zip_color(coords_geo, size_geo, 1.0 - niri_clamped_progress);
}
