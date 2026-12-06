# Leaf Ring

A wreath of overlapping leaves following the active theme palette expands from
the centre of a window out to its edges on `windows_in`, and contracts from the
outer edges back to the centre on `windows_out`. Sparse 5-petal flowers bloom
along the leaf ring.

## Use

Save `effect.toml` and `shader.glsl` under
`~/.config/umbriel/shaders/animation/leaf-ring/` and merge [config.toml](config.toml)
into your configuration:

```toml
[include]
files = ["shaders/animation/leaf-ring/effect.toml"]

[animation]
enabled = true

[animation.windows_in]
enabled = true
effect = "leaf-ring"
duration_ms = 500
curve = "ease-out-quad"

[animation.windows_out]
enabled = true
effect = "leaf-ring"
duration_ms = 500
curve = "ease-out-expo"
```

## Tuning

Edit named constants in `shader.glsl`:

| Control | Default | Effect |
| --- | --- | --- |
| `LEAF_SIZE` | `15.0` logical pixels | Base half-length of leaves in the wreath. |
| `FLOWER_SIZE` | `12.5` logical pixels | Base radius of the 5-petal flowers. |
| `RING_SPREAD_PX` | `14.0` logical pixels | Radial thickness of the leaf ring. |
| `FLOWER_DENSITY` | `0.42` | Fraction of flower slots populated (`0.0`–`1.0`); lower values make flowers sparser. |
| `SPIN_TURNS` | `0.12` | Fractional rotation of the wreath across the transition. |
| `FOLIAGE_ALPHA` | `0.96` | Overall opacity of leaves and flowers. |

## Compatibility and cost

- **Kind:** `animation` (`vec4 animation(vec2 uv)`), handling both `windows_in` (`umbriel_direction > 0.0`) and `windows_out` (`umbriel_direction < 0.0`).
- **Endpoints:** Returns `vec4(0.0)` when fully closed and unmodified `umbriel_sample(uv)` when fully open.
- **Cost:** One `umbriel_sample(uv)` call per pixel. Pixels outside the radial ring band early-exit before evaluating any leaf or flower shapes; pixels inside the band evaluate only the local angular neighbor slots. No feedback buffers.

