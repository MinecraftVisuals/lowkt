#version 330
uniform sampler2D InSampler;       // the finished frame (color)
uniform sampler2D InDepthSampler;  // the main depth buffer

layout(std140) uniform SamplerInfo {
    vec2 OutSize;
    vec2 InSize;
};

layout(std140) uniform OutlineConfig {
    vec4 OutlineColor;  // rgb = outline color, a = overall strength
    float Width;        // outline thickness in pixels at 1080p
    float Glow;         // glow size in pixels at 1080p
};

in vec2 texCoord;

out vec4 fragColor;

// ---- look settings (edit and rebuild) ---------------------------------------------------
// How strongly the glow starts right next to the outline (0 = no glow, 1 = as solid as the outline).
const float GLOW_STRENGTH = 0.85;
// How quickly the glow fades. Higher = tighter glow close to the edge, lower = wide soft haze.
const float GLOW_FALLOFF = 2.2;
// Extra additive "bloom" so the glow looks like it emits light instead of just tinting.
const float GLOW_BLOOM = 0.45;
// -----------------------------------------------------------------------------------------

const int RING_COUNT = 16;

// 24 directions, 15 degrees apart (cos, sin), so no trigonometry runs per pixel
const vec2 DIRS[24] = vec2[24](
    vec2(1.0, 0.0), vec2(0.9659258, 0.2588190), vec2(0.8660254, 0.5), vec2(0.7071068, 0.7071068),
    vec2(0.5, 0.8660254), vec2(0.2588190, 0.9659258), vec2(0.0, 1.0), vec2(-0.2588190, 0.9659258),
    vec2(-0.5, 0.8660254), vec2(-0.7071068, 0.7071068), vec2(-0.8660254, 0.5), vec2(-0.9659258, 0.2588190),
    vec2(-1.0, 0.0), vec2(-0.9659258, -0.2588190), vec2(-0.8660254, -0.5), vec2(-0.7071068, -0.7071068),
    vec2(-0.5, -0.8660254), vec2(-0.2588190, -0.9659258), vec2(0.0, -1.0), vec2(0.2588190, -0.9659258),
    vec2(0.5, -0.8660254), vec2(0.7071068, -0.7071068), vec2(0.8660254, -0.5), vec2(0.9659258, -0.2588190)
);

// 1.0 where the held item was drawn, 0.0 everywhere else
float coverage(vec2 uv) {
    return step(texture(InDepthSampler, uv).r, 0.99999);
}

void main() {
    vec4 scene = texture(InSampler, texCoord);

    // Inside the item itself: leave the picture untouched.
    if (coverage(texCoord) > 0.5) {
        fragColor = vec4(scene.rgb, 1.0);
        return;
    }

    vec2 px = 1.0 / OutSize;
    float scale = max(OutSize.y / 1080.0, 1.0);
    float width = Width * scale;
    float reach = (Width + Glow) * scale;   // how far from the item anything is drawn, in pixels

    // Quick look first: nearly all of the screen is far from the item, so a few samples decide that.
    float near = 0.0;
    for (int i = 0; i < 24; i += 2) {
        vec2 d = DIRS[i] * px;
        near = max(near, coverage(texCoord + d * reach * 0.34));
        near = max(near, coverage(texCoord + d * reach * 0.67));
        near = max(near, coverage(texCoord + d * reach));
    }
    if (near < 0.5) {
        fragColor = vec4(scene.rgb, 1.0);
        return;
    }

    // Walk outward ring by ring; the first ring that touches the item tells us the distance to it.
    float dist = reach + 1.0;
    for (int k = 1; k <= RING_COUNT; k++) {
        float r = reach * float(k) / float(RING_COUNT);
        float hit = 0.0;
        for (int i = 0; i < 24; i++) {
            hit = max(hit, coverage(texCoord + DIRS[i] * px * r));
        }
        if (hit > 0.5) {
            dist = r;
            break;
        }
    }

    if (dist > reach) {
        fragColor = vec4(scene.rgb, 1.0);
        return;
    }

    vec3 color = OutlineColor.rgb;
    float strength = OutlineColor.a;

    // Solid outline: fully opaque up to Width, with a slightly soft rim so it is not jagged.
    float edge = 1.0 - smoothstep(width - 0.75 * scale, width + 0.75 * scale, dist);

    // Glow: starts bright right outside the outline and fades smoothly to nothing at the reach.
    float t = clamp((dist - width) / max(reach - width, 0.001), 0.0, 1.0);
    float glow = pow(1.0 - t, GLOW_FALLOFF) * GLOW_STRENGTH;

    vec3 result = mix(scene.rgb, color, clamp(glow, 0.0, 1.0) * strength);   // tint
    result += color * glow * glow * GLOW_BLOOM * strength;                  // light bloom
    result = mix(result, color, edge * strength);                           // solid outline on top

    fragColor = vec4(clamp(result, 0.0, 1.0), 1.0);
}
