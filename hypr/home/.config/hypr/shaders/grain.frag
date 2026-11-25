#version 300 es
// grain.frag: film grain screen shader (toggled by grain.lua). Static cost: one hash per pixel, no blur, no extra texture reads.
precision highp float;
in vec2 v_texcoord;
uniform sampler2D tex;
uniform float time;
layout(location = 0) out vec4 fragColor;

const float AMOUNT = 0.04;   // ~4 % luminance amplitude
const float RATE   = 8.0;    // grain frames per second (the slow time seed)

float hash(vec2 p) {         // Dave Hoskins hash12 (no sin), stays stable at large coordinates
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

void main() {
    vec4 c = texture(tex, v_texcoord);
    float seed = floor(time * RATE);
    float n = hash(gl_FragCoord.xy + vec2(seed * 17.0, seed * 31.0)) - 0.5;
    fragColor = vec4(c.rgb + n * 2.0 * AMOUNT, c.a);
}
