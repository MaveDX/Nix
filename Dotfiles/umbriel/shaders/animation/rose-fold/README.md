# Rose Fold

Folds the window into a small, multi-tiered rose at the centre of the window frame.
On `windows_in`, the small rose unfurls and expands outwards into the full window;
on `windows_out`, the window gathers and folds inwards into a rose bud at the centre.

## Use

Save `effect.toml` and `shader.glsl` under
`~/.config/umbriel/shaders/animation/rose-fold/` and merge [config.toml](config.toml)
into your configuration:

```toml
[include]
files = ["shaders/animation/rose-fold/effect.toml"]

[animation]
enabled = true

[animation.windows_in]
enabled = true
effect = "rose-fold"
duration_ms = 550
curve = "ease-out-quad"

[animation.windows_out]
enabled = true
effect = "rose-fold"
duration_ms = 550
curve = "ease-out-expo"
```

## Tuning

Edit named constants in `shader.glsl`:

| Control | Default | Effect |
| --- | --- | --- |
| `BUD_MIN_SCALE` | `0.12` | Initial folded rose size as a fraction of the shorter window dimension. |
| `PETAL_TIERS` | `3.6` | Number of concentric overlapping petal rings inside the rose. |
| `PLEAT_STRENGTH` | `0.085` | Strength of the petal UV folding/pleating distortion while furled. |
| `SPIN_TURNS` | `0.18` | Rotational unfurling (in full turns) during bloom and collapse. |
| `RIM_INTENSITY` | `0.85` | Brightness of the palette-colored petal edge highlights. |

## Compatibility and cost

- **Kind:** `animation` (`vec4 animation(vec2 uv)`), supporting both `windows_in` (`umbriel_direction > 0.0`) and `windows_out` (`umbriel_direction < 0.0`).
- **Endpoints:** Returns `vec4(0.0)` when fully closed (`visibility <= 0.0`) and unmodified `umbriel_sample(uv)` when fully open (`visibility >= 1.0`).
- **Cost:** Single `umbriel_sample` lookup per pixel inside the silhouette with analytic SDF and spiral whorl evaluation (zero loops, no feedback buffers).

