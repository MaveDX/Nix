// GLSL ES 1.00 - Expanding/contracting palette-colored leaf ring with sparse flowers
// Works for both windows_in (expands from center to edges) and windows_out (contracts from edges to center).

const float TAU            = 6.28318530718;
const float LEAF_SIZE      = 15.0;  // Base leaf half-length in logical pixels
const float FLOWER_SIZE    = 12.5;  // Base flower radius in logical pixels
const float RING_SPREAD_PX = 14.0;  // Radial thickness of the foliage wreath in logical pixels
const float FLOWER_DENSITY = 0.9;  // Fraction of flower slots populated (0.0-1.0; lower = sparser)
const float SPIN_TURNS     = 0.05;  // Gentle rotation of the wreath across the transition
const float FOLIAGE_ALPHA  = 0.96;  // Overall opacity of leaves and flowers

float lr_hash(float n) {
    return fract(sin(n * 127.1 + 311.7) * 43758.5453);
}

vec2 lr_rotate(vec2 q, float angle) {
    float c = cos(angle);
    float s = sin(angle);
    return vec2(c * q.x + s * q.y, -s * q.x + c * q.y);
}

// Premultiplied source-over composition
vec4 lr_over(vec4 under, vec3 colour, float alpha) {
    alpha = clamp(alpha, 0.0, 1.0);
    return vec4(colour * alpha + under.rgb * (1.0 - alpha),
                alpha + under.a * (1.0 - alpha));
}

// Palette color lookup for leaves (follows active theme palette with fallback)
vec3 lr_leaf_palette(float seed) {
    vec3 fallback_a = vec3(0.71, 0.56, 1.00);
    vec3 fallback_b = vec3(0.78, 0.60, 1.00);
    vec3 fallback_c = vec3(0.85, 0.71, 1.00);
    vec3 col = (seed < 0.45)
        ? mix(fallback_a, fallback_b, seed / 0.45)
        : mix(fallback_b, fallback_c, (seed - 0.45) / 0.55);
    if (umbriel_palette_count > 0) {
        // Sample smoothly across primary, secondary, and warning palette stops
        col = umbriel_palette_at(seed * 0.72).rgb;
    }
    return col;
}

// Palette color lookup for sparse flowers (uses complementary/accent stops of active palette)
vec3 lr_flower_palette(float seed) {
    vec3 fallback = mix(vec3(1.0, 0.44, 0.61), vec3(0.92, 0.78, 1.0), seed);
    if (umbriel_palette_count > 0) {
        vec3 c_err  = umbriel_palette_at(0.75).rgb;
        vec3 c_warn = umbriel_palette_at(0.50).rgb;
        vec3 c_sec  = umbriel_palette_at(0.25).rgb;
        vec3 base   = (seed < 0.55) ? mix(c_err, c_warn, seed / 0.55)
                                    : mix(c_warn, c_sec, (seed - 0.55) / 0.45);
        return mix(base, vec3(1.0), 0.14);
    }
    return fallback;
}

// Tapered botanical leaf with central midrib vein and directional shading
vec4 lr_leaf(vec2 q, float size, float angle, float seed, float aa) {
    q = lr_rotate(q, angle);
    float inv_size = 1.0 / max(size, 0.001);
    float x = q.x * inv_size;
    if (abs(x) > 1.15) return vec4(0.0);

    // Subtle natural arch along the leaf blade
    float y = q.y - size * 0.07 * (1.0 - x * x);

    // Tapered profile: fuller near base, sharp point at tip (x = +1)
    float profile = max(1.0 - x * x, 0.0) * (0.88 - 0.16 * x);
    float half_w = size * 0.42 * profile;

    float d = abs(y) - half_w;
    float end_clip = (abs(x) - 1.0) * size;
    float dist = max(d, end_clip);

    float alpha = 1.0 - smoothstep(-aa, aa, dist);
    if (alpha <= 0.001) return vec4(0.0);

    vec3 base_col = lr_leaf_palette(seed);

    // Gradient from deeper leaf base to brighter tip, plus half-blade shading
    float tip_grad = 0.78 + 0.30 * clamp(0.5 + 0.5 * x, 0.0, 1.0);
    float side_shade = (y >= 0.0) ? 1.04 : 0.92;
    vec3 col = base_col * tip_grad * side_shade;

    // Central midrib vein and soft outer rim highlight
    float vein = (1.0 - smoothstep(0.0, max(aa * 1.4, size * 0.06), abs(y)))
               * smoothstep(-0.85, 0.65, x) * (1.0 - smoothstep(0.65, 0.95, x));
    float rim = smoothstep(half_w * 0.55, half_w, abs(y));
    vec3 highlight = mix(base_col * 1.25, vec3(1.0), 0.30);
    col = mix(col, highlight, clamp(vein * 0.45 + rim * 0.22, 0.0, 0.65));

    return vec4(col, alpha);
}

// 5-petal blossom with notched petal tips and glowing center
vec4 lr_flower(vec2 q, float size, float angle, float seed, float aa) {
    float dist = length(q);
    if (dist > size * 1.15) return vec4(0.0);

    float theta = atan(q.y, q.x + 0.00001) + angle;
    float c5 = cos(5.0 * theta);
    float notch = 0.07 * pow(max(c5, 0.0), 4.0);
    float radius = size * (0.66 + 0.34 * c5 - notch);

    float alpha = 1.0 - smoothstep(radius - aa, radius + aa, dist);
    if (alpha <= 0.001) return vec4(0.0);

    vec3 petal_col = lr_flower_palette(seed);
    float radial_t = clamp(dist / max(size, 0.001), 0.0, 1.0);
    vec3 col = petal_col * (0.80 + 0.26 * smoothstep(0.15, 0.95, radial_t));

    // Warm stamen center harmonized with theme palette
    vec3 core_col = vec3(1.0, 0.86, 0.48);
    if (umbriel_palette_count > 0) {
        core_col = mix(umbriel_palette_at(0.50).rgb, core_col, 0.60);
    }
    float centre = 1.0 - smoothstep(size * 0.21 - aa, size * 0.21 + aa, dist);
    col = mix(col, core_col, centre);

    return vec4(col, alpha);
}

vec4 animation(vec2 uv) {
    float p = umbriel_clamped_progress;
    bool opening = (umbriel_direction > 0.0);

    // Lifecycle visibility: 0.0 when closed, 1.0 when fully open
    float visibility = opening ? p : (1.0 - p);

    vec4 source = umbriel_sample(uv);
    if (visibility <= 0.0) return vec4(0.0);
    if (visibility >= 1.0) return source;

    vec2 size = max(umbriel_size, vec2(1.0));
    vec2 pos = (uv - vec2(0.5)) * size;
    float dist = length(pos);
    float theta = atan(pos.y, pos.x);
    float aa = 0.85 / max(umbriel_scale, 0.01);

    // Maximum distance from window center to corner
    float max_radius = length(size * 0.5);
    float pad = (LEAF_SIZE + RING_SPREAD_PX) * 1.35;

    // Ring radius expands 0 -> max_radius+pad on open, and contracts max_radius+pad -> 0 on close
    float ring_radius = visibility * (max_radius + pad);

    // Smooth fade-in at center birth and fade-out once past the window corners
    float envelope = smoothstep(0.0, 0.07, visibility)
                   * (1.0 - smoothstep(0.90, 1.0, visibility));

    // Organic undulation along the reveal boundary so the window cut feels woven into the leaves
    float seed_phase = umbriel_random_seed.x * TAU;
    float wave = (4.5 * sin(theta * 7.0 + seed_phase)
                + 3.0 * cos(theta * 13.0 - seed_phase * 1.4)) * envelope;
    float reveal_radius = max(ring_radius + wave, 0.0);

    // Window content mask inside the expanding/contracting ring
    float coverage = 1.0 - smoothstep(reveal_radius - aa * 1.5, reveal_radius + aa * 1.5, dist);
    vec4 masked_window = source * coverage;

    // Early out for pixels far from the active foliage ring band
    float max_band = LEAF_SIZE * 2.4 + RING_SPREAD_PX + 8.0;
    if (abs(dist - ring_radius) > max_band) {
        return masked_window;
    }

    // Scale foliage smoothly from a compact central bud to full size as radius grows
    float bud_scale = mix(0.42, 1.0, smoothstep(0.0, 0.20, visibility));
    float spin = (opening ? visibility : (1.0 - visibility)) * SPIN_TURNS * TAU
               * (opening ? 1.0 : -1.0);

    vec4 paint = vec4(0.0);

    // Layer 1 & 2: Woven double row of leaves around the ring (24 slots per row = 48 leaves)
    const float LEAF_SLOTS = 24.0;
    for (int row = 0; row < 2; ++row) {
        float row_f = float(row);
        float row_spin = spin + row_f * (TAU / (LEAF_SLOTS * 2.0)) + seed_phase * 0.35;
        float sector_pos = mod((theta + row_spin) / TAU * LEAF_SLOTS + LEAF_SLOTS, LEAF_SLOTS);
        float base_idx = floor(sector_pos);

        for (int k = -2; k <= 2; ++k) {
            float slot_id = mod(base_idx + float(k) + LEAF_SLOTS, LEAF_SLOTS);
            float id_seed = slot_id + row_f * 37.0 + floor(umbriel_random_seed.y * 53.0);
            float h1 = lr_hash(id_seed + 5.0);
            float h2 = lr_hash(id_seed + 17.0);
            float h3 = lr_hash(id_seed + 41.0);

            float jitter_a = (h1 - 0.5) * 0.42;
            float slot_angle = ((slot_id + 0.5 + jitter_a) / LEAF_SLOTS) * TAU - row_spin;

            float radial_offset = ((row == 0) ? -0.45 : 0.45) * RING_SPREAD_PX
                                + (h2 - 0.5) * RING_SPREAD_PX * 0.75;
            float flutter = sin(visibility * 11.0 + h1 * TAU) * 3.0 * bud_scale;
            float item_r = max(ring_radius + (radial_offset + flutter) * bud_scale, 0.0);

            vec2 center = vec2(cos(slot_angle), sin(slot_angle)) * item_r;
            vec2 q = pos - center;

            float l_size = LEAF_SIZE * (0.78 + 0.44 * h3) * bud_scale;
            if (abs(q.x) > l_size * 1.25 || abs(q.y) > l_size * 1.25) continue;

            // Orient leaves tangentially around the ring with alternating laurel tilt
            float tangent = slot_angle + 1.5707963;
            float tilt = ((row == 0) ? 0.38 : -0.38) + (h2 - 0.5) * 0.32
                       + 0.14 * sin(visibility * 9.0 + h3 * TAU);
            vec4 leaf = lr_leaf(q, l_size, -(tangent + tilt), h3, aa);
            if (leaf.a > 0.001) {
                paint = lr_over(paint, leaf.rgb, leaf.a * envelope * FOLIAGE_ALPHA);
            }
        }
    }

    // Layer 3: Drifting/fluttering leaves trailing slightly behind the moving ring front
    const float TRAIL_SLOTS = 14.0;
    float trail_spin = spin * 0.7 - seed_phase * 0.5;
    float trail_pos = mod((theta + trail_spin) / TAU * TRAIL_SLOTS + TRAIL_SLOTS, TRAIL_SLOTS);
    float trail_base = floor(trail_pos);
    float trail_dir = opening ? -1.0 : 1.0;

    for (int k = -1; k <= 1; ++k) {
        float slot_id = mod(trail_base + float(k) + TRAIL_SLOTS, TRAIL_SLOTS);
        float id_seed = slot_id + 113.0 + floor(umbriel_random_seed.z * 67.0);
        float h1 = lr_hash(id_seed + 11.0);
        float h2 = lr_hash(id_seed + 29.0);
        float h3 = lr_hash(id_seed + 61.0);

        float flight = fract(visibility * 1.6 + h1);
        float slot_angle = ((slot_id + 0.5 + (h2 - 0.5) * 0.5) / TRAIL_SLOTS) * TAU - trail_spin;
        float lag = trail_dir * (0.35 + 1.15 * flight) * RING_SPREAD_PX * bud_scale;
        float item_r = max(ring_radius + lag, 0.0);

        vec2 center = vec2(cos(slot_angle), sin(slot_angle)) * item_r;
        vec2 q = pos - center;
        float l_size = LEAF_SIZE * (0.62 + 0.36 * h3) * bud_scale;
        if (abs(q.x) > l_size * 1.3 || abs(q.y) > l_size * 1.3) continue;

        float angle = h3 * TAU + flight * 4.5;
        float fade = sin(flight * 3.14159265);
        vec4 leaf = lr_leaf(q, l_size, angle, fract(h3 + 0.18), aa);
        if (leaf.a > 0.001) {
            paint = lr_over(paint, leaf.rgb, leaf.a * fade * envelope * FOLIAGE_ALPHA * 0.88);
        }
    }

    // Layer 4: Sparse 5-petal flowers nestled along the leaf ring
    const float FLOWER_SLOTS = 12.0;
    float fl_spin = spin * 0.85 + seed_phase * 0.2;
    float fl_pos = mod((theta + fl_spin) / TAU * FLOWER_SLOTS + FLOWER_SLOTS, FLOWER_SLOTS);
    float fl_base = floor(fl_pos);

    for (int k = -1; k <= 1; ++k) {
        float slot_id = mod(fl_base + float(k) + FLOWER_SLOTS, FLOWER_SLOTS);
        float id_seed = slot_id + 211.0 + floor(umbriel_random_seed.w * 83.0);
        float h_spawn = lr_hash(id_seed + 7.0);

        // Keep flowers sparse: only slots below FLOWER_DENSITY spawn a blossom
        if (h_spawn > FLOWER_DENSITY) continue;

        float h1 = lr_hash(id_seed + 23.0);
        float h2 = lr_hash(id_seed + 47.0);
        float h3 = lr_hash(id_seed + 71.0);

        float slot_angle = ((slot_id + 0.5 + (h1 - 0.5) * 0.35) / FLOWER_SLOTS) * TAU - fl_spin;
        float radial_jitter = (h2 - 0.5) * RING_SPREAD_PX * 0.7 * bud_scale;
        float item_r = max(ring_radius + radial_jitter, 0.0);

        vec2 center = vec2(cos(slot_angle), sin(slot_angle)) * item_r;
        vec2 q = pos - center;

        float f_size = FLOWER_SIZE * (0.82 + 0.36 * h3) * bud_scale;
        if (abs(q.x) > f_size * 1.2 || abs(q.y) > f_size * 1.2) continue;

        float f_rot = h1 * TAU + visibility * 2.2;
        vec4 fl = lr_flower(q, f_size, f_rot, h3, aa);
        if (fl.a > 0.001) {
            paint = lr_over(paint, fl.rgb, fl.a * envelope * FOLIAGE_ALPHA);
        }
    }

    return masked_window * (1.0 - paint.a) + paint;
}

