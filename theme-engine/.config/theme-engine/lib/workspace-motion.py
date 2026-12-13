"""Render the desktop profile into the compositor configuration fragments."""
import json
import sys
from pathlib import Path


ENGINE = Path(__file__).resolve().parents[1]
EFFECTS = {
    "split": "atlasSplit",
    "push": "atlasPush",
    "glide": "atlasGlide",
    "redraw": "atlasRedraw",
    "sheet": "atlasSheet",
    "tiles": "atlasTiles",
}


def render(output):
    motion = json.loads((output / "motion.json").read_text())
    workspace = motion["workspace"]
    effect = EFFECTS[workspace["effect"]]
    tokens = motion["semantic"]
    style = motion["window"]["style"]
    scale = motion["window"]["scale"] / 100
    if workspace["duration_ms"] != tokens["workspace"]["duration_ms"]:
        raise ValueError("workspace duration differs from the resolved motion token")

    def ms(key):
        return tokens[key]["duration_ms"]

    def curve(key, separator=","):
        return separator.join(map(str, tokens[key]["bezier"][:4]))

    def niri_event(name, token, instant=False):
        if instant:
            return f"    {name} {{ off; }}\n"
        timing = f'duration-ms {ms(token)}; curve "cubic-bezier" {curve(token, " ")};'
        if name not in ("window-open", "window-close"):
            return f"    {name} {{ {timing} }}\n"
        event = name.removeprefix("window-")
        progress = "niri_clamped_progress" if event == "open" else "(1.0 - niri_clamped_progress)"
        geometry = ("point.y -= (1.0 - p) * 18.0 / size.y;" if style == "slide" else
                    f"point.xy = (point.xy - 0.5) / mix({scale:.2f}, 1.0, p) + 0.5;")
        return f'''    {name} {{
        {timing}
        custom-shader r"
            vec4 {event}_color(vec3 point, vec3 size) {{
                float p = {progress};
                {geometry}
                return texture2D(niri_tex, (niri_geo_to_tex * point).st) * p;
            }}
        "
    }}
'''

    with (output / "niri.kdl").open("a") as niri:
        niri.write("\nanimations {\n")
        for name, token in (
            ("workspace-switch", "workspace"),
            ("window-open", "window-open"),
            ("window-close", "window-close"),
            ("horizontal-view-movement", "window-move"),
            ("window-movement", "window-move"),
            ("window-resize", "window-move"),
            ("overview-open-close", "spatial-in"),
        ):
            niri.write(niri_event(name, token, style == "none" and token.startswith("window-")))
        niri.write("}\n")

    mango_style = "zoom" if style == "popin" else style
    (output / "mango-motion.conf").write_text(f"""animation_type_open={mango_style}
animation_type_close={mango_style}
zoom_initial_ratio={scale}
zoom_end_ratio={scale}
animation_curve_open={curve("window-open")}
animation_curve_close={curve("window-close")}
animation_curve_move={curve("window-move")}
animation_curve_tag={curve("workspace")}
tag_animation_direction={int(workspace["effect"] == "redraw")}
animation_duration_open={ms("window-open")}
animation_duration_close={ms("window-close")}
animation_duration_move={ms("window-move")}
animation_duration_tag={ms("workspace")}
animation_duration_workspace_overview_open={ms("spatial-in")}
animation_duration_workspace_overview_close={ms("spatial-out")}
animation_duration_workspace_overview_move={ms("spatial-move")}
""")

    (output / "umbriel-motion.toml").write_text(f"""[animation]
duration_ms = {ms("window-move")}
curve = "{curve("window-move")}"

[animation.windows_in]
enabled = {str(style != "none").lower()}
style = "{style}"
scale = {scale}
duration_ms = {ms("window-open")}
curve = "{curve("window-open")}"

[animation.windows_out]
enabled = {str(style != "none").lower()}
style = "{'fade' if style == 'none' else style}"
scale = {scale}
duration_ms = {ms("window-close")}
curve = "{curve("window-close")}"

[animation.windows_move]
enabled = {str(style != "none").lower()}

[animation.windows_resize]
enabled = {str(style != "none").lower()}

[animation.workspaces]
style = "reveal"
effect = "atlas_workspace"
duration_ms = {ms("workspace")}
curve = "linear"

[animation.overview]
duration_ms = {ms("spatial-in")}
curve = "{curve("spatial-in")}"
workspace_curve = "{curve("spatial-move")}"

[animation.scratchpad]
duration_ms = {ms("spatial-in")}
curve = "{curve("spatial-in")}"

[effects.preset.atlas_workspace]
kind = "animation"
shader = "umbriel-workspace.glsl"
""")

    shared = (ENGINE / "shaders/workspace-motion.glsl").read_text()
    (output / "umbriel-workspace.glsl").write_text("""
uniform vec2 umbriel_workspace_axis;

vec4 atlasOutgoing(vec2 uv) { return umbriel_sample(uv); }
vec4 atlasIncoming(vec2 uv) { return umbriel_sample_incoming(uv); }
""" + shared + f"""
vec4 animation(vec2 uv) {{
    return atlasWorkspace({effect}, uv, umbriel_size, umbriel_linear_progress,
                          umbriel_workspace_axis.x + umbriel_workspace_axis.y);
}}
""")


if __name__ == "__main__":
    render(Path(sys.argv[1]))
