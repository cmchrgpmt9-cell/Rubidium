#version 110
attribute vec3 a_Pos; // The position of the vertex
attribute vec4 a_Color; // The color of the vertex
attribute vec2 a_TexCoord; // The block texture coordinate of the vertex
attribute vec2 a_LightCoord; // The light map texture coordinate of the vertex

varying vec4 v_Color;
varying vec2 v_TexCoord;
varying vec2 v_LightCoord;

#ifdef USE_FOG
varying float v_FragDistance;
#endif

uniform mat4 u_ModelViewProjectionMatrix;
uniform vec3 u_ModelScale;
uniform vec2 u_TextureScale;

// The model translation for this draw call.
attribute vec4 d_ModelOffset;

// SoftWind: xyz = camera position (wrapped), w = time in seconds (wrapped)
uniform vec4 u_Wind;
varying vec2 v_Water; // x = sky reflection, y = fresnel

void main() {
    // Translates the vertex position around the position of the camera
    // This can be used to calculate the distance of the vertex from the camera without needing to
    // transform it into model-view space with a matrix, which is much slower.
    vec3 pos = (a_Pos * u_ModelScale) + d_ModelOffset.xyz;

    // SoftWind: effect id is stored in the unused low byte of the block light
    float fx = mod(floor(a_LightCoord.x * 65535.0 + 0.5), 256.0);
    v_Water = vec2(0.0);

    if (fx > 0.5) {
        vec3 world = pos + u_Wind.xyz;
        float t = u_Wind.w;

        if (fx < 2.5) {
            float gust = sin(t * 0.6 + world.x * 0.15 + world.z * 0.1) * 0.5 + 0.5;
            float wx = sin(t * 1.6 + world.x * 0.9 + world.z * 0.7);
            float wz = cos(t * 1.3 + world.z * 0.8 + world.x * 0.5);
            float leaf = fx < 1.5 ? 1.0 : 0.0;
            float amp = mix(0.12, 0.035, leaf) * (0.5 + gust);

            pos.x += wx * amp;
            pos.z += wz * amp;
            pos.y += wx * 0.0105 * leaf;
        } else {
            float a1 = world.x * 1.2 + t * 1.5;
            float a2 = world.z * 1.7 + t * 1.1;
            float a3 = (world.x + world.z) * 0.7 - t * 0.9;

            pos.y += sin(a1) * 0.025 + sin(a2) * 0.025 + sin(a3) * 0.015;

            if (fx < 3.5) {
                float dx = cos(a1) * 0.03 + cos(a3) * 0.0105;
                float dz = cos(a2) * 0.0425 + cos(a3) * 0.0105;
                vec3 n = normalize(vec3(-dx, 1.0, -dz));
                float f = pow(1.0 - clamp(dot(n, -normalize(pos)), 0.0, 1.0), 3.0);
                float sky = clamp(a_LightCoord.y * 1.2, 0.0, 1.0);
                v_Water = vec2((0.06 + 0.35 * f) * sky, f);
            }
        }
    }

#ifdef USE_FOG
    v_FragDistance = length(pos);
#endif

    // Transform the vertex position into model-view-projection space
    gl_Position = u_ModelViewProjectionMatrix * vec4(pos, 1.0);

    // Pass the color and texture coordinates to the fragment shader
    v_Color = a_Color;
    v_TexCoord = a_TexCoord * u_TextureScale;
    v_LightCoord = a_LightCoord;
}

