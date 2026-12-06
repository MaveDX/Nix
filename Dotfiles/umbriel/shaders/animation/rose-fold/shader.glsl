// GLSL ES 1.00 - Window unfolds from a small layered rose into the full window on open,
// and folds back into a small rose at the center on close.

const float TAU             = 6.28318530718;
const float BUD_MIN_SCALE   = 0.12;  // Initial folded rose bud size as a fraction of min(width, height)
const float PETAL_TIERS     = 3.6;   // Number of concentric overlapping petal rings in the rose
const float PLEAT_STRENGTH  = 0.085; // Intensity of origami/petal UV folding while furled
const float SPIN_TURNS      = 0.18;  // Rotational unfurling (in full turns) during bloom/collapse
const float RIM_INTENSITY   = 0.85;  // Strength of palette-colored petal edge highlights

vec2 rf_rotate(vec2 p, float angle) {
    float c = cos(angle);
    float s = sin(angle);
    return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

// Resolve rose palette colors across radial tiers (heart -> mid petals -> outer petals)
vec3 rf_palette_color(float t) {
    vec3 rose_deep  = vec3(0.72, 0.28, 0.52);
    vec3 rose_mid   = vec3(0.82, 0.54, 0.96);
    vec3 rose_light = vec3(0.96, 0.78, 1.00);
    vec3 fallback = (t < 0.5)
        ? mix(rose_deep, rose_mid, t * 2.0)
        : mix(rose_mid, rose_light, (t - 0.5) * 2.0);
    if (umbriel_palette_count > 0) {
        vec3 c0 = umbriel_palette_at(0.75).rgb; // Accent/rose core
        vec3 c1 = umbriel_palette_at(0.00).rgb; // Primary accent
        vec3 c2 = umbriel_palette_at(0.50).rgb; // Highlight/warning stop
        return (t < 0.5)
            ? mix(c0, c1, t * 2.0)
            : mix(c1, c2, (t - 0.5) * 2.0);
    }
    return fallback;
}

vec4 animation(vec2 uv) {
    float p = umbriel_clamped_progress;
    bool opening = (umbriel_direction > 0.0);

    // Lifecycle visibility: 0.0 when closed, 1.0 when fully open
    float visibility = opening ? p : (1.0 - p);

    if (visibility <= 0.0) return vec4(0.0);
    if (visibility >= 1.0) return umbriel_sample(uv);

    float fold = 1.0 - visibility;

    vec2 size = max(umbriel_size, vec2(1.0));
    float unit = min(size.x, size.y);
    float max_corner = length(size * 0.5);
    float aa = 1.0 / max(umbriel_scale, 0.01);

    // Logical-pixel coordinates centered on the window
    vec2 pos = (uv - vec2(0.5)) * size;
    float r = length(pos);
    float theta = atan(pos.y, pos.x);

    // Gentle rotational unfurling on open and furling on close
    float seed_angle = umbriel_random_seed.x * TAU;
    float spin_dir = opening ? -1.0 : 1.0;
    float spin = fold * fold * SPIN_TURNS * TAU * spin_dir;
    float a = theta + spin + seed_angle * 0.25;

    // Rose scale grows from a small central rose bud to beyond the window corners
    float bloom_curve = smoothstep(0.0, 0.94, visibility);
    float rose_scale = mix(unit * BUD_MIN_SCALE, max_corner * 1.08, bloom_curve);

    // Layered rose silhouette profile: 5 primary outer petals + 5 staggered inner lobes + spiral wave
    float lobe_outer = abs(cos(a * 2.5));
    float lobe_inner = abs(sin(a * 2.5 + 0.52));
    float spiral_scallop = 0.80
                         + 0.15 * pow(lobe_outer, 1.35)
                         + 0.11 * pow(lobe_inner, 1.75)
                         + 0.04 * cos(a * 5.0 - fold * 3.5);
    float rose_radius = rose_scale * spiral_scallop;
    float d_rose = r - rose_radius;

    // Expanding rounded rectangle SDF that relaxes into the exact window bounds
    float rect_progress = smoothstep(0.0, 0.92, visibility);
    vec2 half_box = size * 0.5 * mix(BUD_MIN_SCALE * 1.15, 1.0, rect_progress);
    float corner_r = min(half_box.x, half_box.y) * smoothstep(0.0, 0.70, fold);
    vec2 q_box = abs(pos) - half_box + corner_r;
    float d_rect = length(max(q_box, 0.0)) + min(max(q_box.x, q_box.y), 0.0) - corner_r;

    // Morph silhouette from the scalloped rose bud into the full window rectangle
    float to_rect = smoothstep(0.48, 0.96, visibility);
    float d_shape = mix(d_rose, d_rect, to_rect);

    // Early out for pixels outside the rose/window silhouette and outer glow
    if (d_shape > aa * 4.0) {
        return vec4(0.0);
    }

    float shape_mask = 1.0 - smoothstep(-aa, aa, d_shape);

    // Internal spiral rose petal tiers (0 at rose heart -> 1 at outer edge)
    float norm_r = clamp(r / max(rose_scale, 1.0), 0.0, 1.2);
    float whorl_angle = a * 5.0 + norm_r * 6.0 - sin(a * 3.0) * 0.55;
    float petal_field = norm_r * PETAL_TIERS
                      + 0.22 * cos(whorl_angle)
                      + 0.11 * sin(a * 5.0 - norm_r * 7.5);
    float tier_fract = fract(petal_field);

    // Folded UV mapping: window content is gathered and pleated into the rose petals when folded,
    // and smoothly unwraps to exact uv at visibility = 1.0.
    float scale_factor = mix(BUD_MIN_SCALE * 1.35, 1.0, smoothstep(0.0, 0.90, visibility));
    vec2 unfolded_pos = rf_rotate(pos / max(scale_factor, 0.05), spin * 0.65);

    // Radial and tangential petal pleating across overlapping tiers
    float pleat_env = fold * smoothstep(0.0, 0.25, fold);
    vec2 radial_dir = pos / max(r, 0.001);
    vec2 tangent_dir = vec2(-radial_dir.y, radial_dir.x);
    float radial_pleat = (tier_fract - 0.5) * PLEAT_STRENGTH * unit * pleat_env;
    float angular_curl = sin(whorl_angle) * PLEAT_STRENGTH * 0.45 * unit * pleat_env * norm_r;

    vec2 sample_pos = mix(pos, unfolded_pos + radial_dir * radial_pleat + tangent_dir * angular_curl,
                          smoothstep(0.0, 0.85, fold));
    vec2 sample_uv = clamp(sample_pos / size + vec2(0.5), vec2(0.001), vec2(0.999));

    vec4 source = umbriel_sample(sample_uv);

    // Rose petal shading: crease shadows under each overlapping tier + luminous curled petal rims
    float fade_folds = smoothstep(0.04, 0.55, fold);
    float inner_rim = smoothstep(0.74, 0.94, tier_fract)
                    * (1.0 - smoothstep(0.94, 1.0, tier_fract))
                    * smoothstep(0.05, 0.95, norm_r);
    float outer_rim = exp(-abs(d_shape) / max(aa * 2.2, 1.5));
    float crease_shadow = (1.0 - smoothstep(0.0, 0.28, tier_fract)) * 0.28 * fade_folds;

    // Heart swirl at the very center of the rose bud
    float heart_mask = (1.0 - smoothstep(0.0, 0.26, norm_r)) * fade_folds;

    vec3 pal_col = rf_palette_color(clamp(norm_r * 0.85, 0.0, 1.0));
    vec3 rim_col = mix(pal_col, vec3(1.0), 0.32);

    // Softly tint the window toward the rose palette while tightly furled into a small bud
    float bud_tint = smoothstep(0.20, 0.92, fold) * 0.52 + heart_mask * 0.35;
    vec3 shaded_rgb = mix(source.rgb, pal_col * source.a, bud_tint);
    shaded_rgb *= (1.0 - crease_shadow);

    // Add curled petal rim highlights inside the rose
    float rim_amount = clamp((inner_rim * 0.75 + outer_rim * 0.95) * fade_folds * RIM_INTENSITY, 0.0, 1.0);
    shaded_rgb = mix(shaded_rgb, rim_col * source.a, rim_amount * 0.65);

    // Fade in smoothly from zero at the very start/end of the bud lifecycle
    float bud_fade = smoothstep(0.0, 0.08, visibility);
    float final_mask = shape_mask * bud_fade;

    // Composite outer petal border glow so the rose outline remains crisp even over dark/translucent content
    float border_alpha = outer_rim * fade_folds * bud_fade * RIM_INTENSITY * 0.75;
    vec4 window_layer = vec4(shaded_rgb, source.a) * final_mask;
    vec4 border_layer = vec4(rim_col * border_alpha, border_alpha);

    return window_layer * (1.0 - border_layer.a) + border_layer;
}

