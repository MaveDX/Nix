// GLSL ES 1.00 - Default window border with a tiny Takodachi mascot perched
// on top of the border near the rightmost end.

const float MASCOT_SCALE    = 7.5; // Overall mascot size in logical pixels (~21px tall with halo)
const float RIGHT_OFFSET_PX = 28.0; // Distance from the window's right edge in logical pixels
const float SINK_INTO_BORDER = 0.8; // Slight vertical overlap (px) so tentacles rest snugly on the border

const vec3 COL_OUTLINE   = vec3(0.149, 0.129, 0.173); // #26212C dark charcoal-purple outline & features
const vec3 COL_BODY      = vec3(0.435, 0.384, 0.490); // #6F627D dusty lavender-purple body
const vec3 COL_HIGHLIGHT = vec3(0.518, 0.463, 0.580); // #847694 soft lavender gloss highlight
const vec3 COL_HALO      = vec3(0.898, 0.639, 0.431); // #E5A36E warm golden-peach halo & blush

float tk_smin(float a, float b, float k) {
    float h = clamp(0.5 + 0.5 * (b - a) / max(k, 0.0001), 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

float tk_sd_segment(vec2 p, vec2 a, vec2 b) {
    vec2 pa = p - a;
    vec2 ba = b - a;
    float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0);
    return length(pa - ba * h);
}

vec2 tk_rotate(vec2 p, float angle) {
    float c = cos(angle);
    float s = sin(angle);
    return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

// Premultiplied source-over composition
vec4 tk_over(vec4 under, vec3 col, float alpha) {
    alpha = clamp(alpha, 0.0, 1.0);
    return vec4(col * alpha + under.rgb * (1.0 - alpha),
                alpha + under.a * (1.0 - alpha));
}

// Signed distance to the Takodachi main body (domed head + side flaps + wavy 4-lobe bottom)
float tk_body_sdf(vec2 p) {
    vec2 sp = vec2(abs(p.x), p.y);

    // Tapered bell torso (wider at bottom, narrowing toward head dome)
    float y_torso = clamp(sp.y, 0.22, 1.08);
    float torso_w = mix(0.60, 0.44, (y_torso - 0.22) / 0.86);
    float d_torso = length(vec2(max(sp.x - torso_w, 0.0), sp.y - y_torso))
                  + min(max(sp.x - torso_w, abs(sp.y - 0.65) - 0.43), 0.0) - 0.14;

    // Domed crown of the head
    float d_dome = length((sp - vec2(0.0, 1.08)) / vec2(0.62, 0.48)) * 0.54 - 0.54;
    float d_core = tk_smin(d_torso, d_dome, 0.14);

    // Cute lateral ear-flaps / squid fins sloping out on left and right
    vec2 flap_a = vec2(0.24, 1.38);
    vec2 flap_b = vec2(0.76, 1.02);
    vec2 pa = sp - flap_a;
    vec2 ba = flap_b - flap_a;
    float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    float flap_r = mix(0.16, 0.095, h);
    float d_flap = length(pa - ba * h) - flap_r;

    float d_upper = tk_smin(d_core, d_flap, 0.075);

    // Scalloped 4-lobe wavy bottom hem (4 downward tentacle bumps across the base)
    float wave_x = clamp(p.x, -0.74, 0.74);
    float bottom_wave = 0.115 - 0.048 * cos((wave_x / 0.74) * 3.5 * 3.14159265);
    float d_bottom_cut = bottom_wave - p.y;

    return max(d_upper, d_bottom_cut);
}

vec4 border(vec2 uv) {
    vec4 native_border = umbriel_sample(uv);

    // Pixel coordinates in the border surface and client hole bounds in logical pixels
    vec2 px = uv * umbriel_size;
    vec2 hole_min = umbriel_border_hole.xy * umbriel_size;
    vec2 hole_max = (umbriel_border_hole.xy + umbriel_border_hole.zw) * umbriel_size;

    // Anchor the mascot on top of the top border, near the rightmost end
    float anchor_x = max(hole_min.x + MASCOT_SCALE * 1.2, hole_max.x - RIGHT_OFFSET_PX);
    float anchor_y = hole_min.y - SINK_INTO_BORDER;

    // Normalized mascot coordinates: p.x centered horizontally, p.y = 0 at baseline, +y UP
    vec2 p = vec2(px.x - anchor_x, anchor_y - px.y) / MASCOT_SCALE;

    // Fast early exit everywhere outside the tiny mascot's bounding box
    if (abs(p.x) > 1.10 || p.y < -0.12 || p.y > 1.95) {
        return native_border;
    }

    float aa = 1.1 / max(MASCOT_SCALE * umbriel_scale, 1.0);
    vec4 mascot = vec4(0.0);

    // 1. Floating golden-peach halo (drawn first so its back arc tucks behind the head crown)
    vec2 q_halo = tk_rotate(p - vec2(-0.01, 1.63), -0.065);
    vec2 halo_radii = vec2(0.37, 0.115);
    float halo_norm = length(q_halo / halo_radii);
    float d_halo = abs(halo_norm - 1.0) * 0.145 - 0.048;
    float halo_alpha = 1.0 - smoothstep(-aa, aa, d_halo);
    if (halo_alpha > 0.001) {
        mascot = tk_over(mascot, COL_HALO, halo_alpha);
    }

    // 2. Dark underside tentacle scallops peeking under the 3 valleys at the base
    if (abs(p.x) < 0.68 && p.y < 0.22 && p.y > -0.05) {
        float back_wave = 0.055 + 0.045 * cos((p.x / 0.74) * 3.5 * 3.14159265);
        float d_under = max(abs(p.x) - 0.62, max(back_wave - p.y, p.y - 0.20));
        float under_alpha = 1.0 - smoothstep(-aa, aa, d_under);
        mascot = tk_over(mascot, COL_OUTLINE, under_alpha);
    }

    // 3. Main body silhouette + thick dark charcoal-purple outline
    float d_body = tk_body_sdf(p);
    float outline_w = 0.068;
    float outer_alpha = 1.0 - smoothstep(-aa, aa, d_body - outline_w * 0.5);
    if (outer_alpha > 0.001) {
        float fill_alpha = 1.0 - smoothstep(-aa, aa, d_body + outline_w * 0.5);
        vec3 body_col = COL_BODY;

        // Upper-left forehead oval gloss highlight
        vec2 q_spot = tk_rotate(p - vec2(-0.24, 1.29), -0.35);
        float d_spot = length(q_spot / vec2(0.115, 0.078)) - 1.0;
        float spot_mask = 1.0 - smoothstep(-aa * 6.0, aa * 6.0, d_spot);

        // Left-edge vertical contour highlight
        float edge_hl = (1.0 - smoothstep(-0.22, -0.10, d_body))
                      * smoothstep(-0.10, -0.22, d_body)
                      * smoothstep(-0.25, -0.55, p.x)
                      * smoothstep(0.18, 0.35, p.y)
                      * (1.0 - smoothstep(0.82, 1.05, p.y));

        body_col = mix(body_col, COL_HIGHLIGHT, clamp(spot_mask + edge_hl * 0.85, 0.0, 1.0));

        // Composite dark outline and inner lavender body fill
        mascot = tk_over(mascot, COL_OUTLINE, outer_alpha);
        mascot = tk_over(mascot, body_col, fill_alpha);

        // 4. Facial features inside the body
        vec2 sp = vec2(abs(p.x), p.y);

        // Sleepy/happy slanted eyes (tilted gently downward toward outer cheeks)
        float d_eye = tk_sd_segment(sp, vec2(0.19, 0.89), vec2(0.45, 0.82)) - 0.038;
        float eye_alpha = 1.0 - smoothstep(-aa, aa, d_eye);
        mascot = tk_over(mascot, COL_OUTLINE, eye_alpha);

        // Cute 'w' (omega) mouth in the center
        vec2 q_mouth = vec2(sp.x - 0.072, p.y - 0.76);
        float d_arc = max(abs(length(q_mouth) - 0.072) - 0.030, q_mouth.y - 0.01);
        float mouth_alpha = 1.0 - smoothstep(-aa, aa, d_arc);
        mascot = tk_over(mascot, COL_OUTLINE, mouth_alpha);

        // Three tiny vertical peach blush ticks under each eye
        float d_b1 = tk_sd_segment(sp, vec2(0.30, 0.67), vec2(0.30, 0.73)) - 0.017;
        float d_b2 = tk_sd_segment(sp, vec2(0.37, 0.68), vec2(0.37, 0.74)) - 0.017;
        float d_b3 = tk_sd_segment(sp, vec2(0.44, 0.68), vec2(0.44, 0.74)) - 0.017;
        float d_blush = min(d_b1, min(d_b2, d_b3));
        float blush_alpha = 1.0 - smoothstep(-aa, aa, d_blush);
        mascot = tk_over(mascot, COL_HALO, blush_alpha);
    }

    // Composite premultiplied mascot over the native default border
    return native_border * (1.0 - mascot.a) + mascot;
}
