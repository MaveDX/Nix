# Takodachi Perch

Renders the native default window border unchanged, with a tiny Takodachi
mascot (complete with floating halo, squid flaps, sleepy eyes, `w` mouth, and
blush ticks) perched on top of the border near the rightmost end.

## Use

Save `effect.toml` and `shader.glsl` under
`~/.config/umbriel/shaders/border/takodachi-perch/` and merge [config.toml](config.toml)
into your configuration:

```toml
[include]
files = ["shaders/border/takodachi-perch/effect.toml"]

[effects]
border = "takodachi-perch"
```

## Tuning

Edit named constants in `shader.glsl` or `padding` in `effect.toml`:

| Control | Default | Effect |
| --- | --- | --- |
| `MASCOT_SCALE` | `11.5` logical pixels | Scale factor of the mascot (~21 logical pixels tall including the halo). If increasing significantly, also increase `padding` in `effect.toml`. |
| `RIGHT_OFFSET_PX` | `28.0` logical pixels | Horizontal offset of the mascot's center from the right edge of the window. |
| `SINK_INTO_BORDER` | `0.8` logical pixels | How far the bottom tentacle lobes overlap the top border line. |

## Compatibility and cost

- **Kind:** `border` (`vec4 border(vec2 uv)`), with `padding = 26` and `animated = false`.
- **Cost:** Static (`animated = false`, does not read `umbriel_time`, requests zero extra animation frames when idle). Pixels outside the ~25×25 logical-pixel mascot bounding box immediately return `umbriel_sample(uv)`.

