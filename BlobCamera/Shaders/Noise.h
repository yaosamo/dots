// Value noise shared by the bubble's shaders.
#pragma once
#include <metal_stdlib>
using namespace metal;

static inline float hash(float2 p) {
    p = fract(p * float2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

static inline float noise(float2 p) {
    float2 i = floor(p);
    float2 f = fract(p);
    float2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + float2(1, 0)), u.x),
               mix(hash(i + float2(0, 1)), hash(i + float2(1, 1)), u.x), u.y);
}

/// Fractal (octave-summed) noise, roughly in 0...1.
static inline float fbm(float2 p, int octaves = 4) {
    float value = 0.0;
    float amplitude = 0.5;
    for (int i = 0; i < octaves; i++) {
        value += amplitude * noise(p);
        p *= 2.03;
        amplitude *= 0.5;
    }
    return value;
}

/// Billowy fractal noise: each octave folded (1 - |2n - 1|), for puffy, cauliflower edges.
static inline float billow(float2 p, int octaves = 3) {
    float value = 0.0;
    float amplitude = 0.5;
    for (int i = 0; i < octaves; i++) {
        value += amplitude * (1.0 - abs(noise(p) * 2.0 - 1.0));
        p *= 2.03;
        amplitude *= 0.5;
    }
    return value;
}
