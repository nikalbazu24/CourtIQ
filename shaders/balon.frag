#version 460 core
// Balon de basquetbol pintado punto a punto sobre una esfera que gira.
#include <flutter/runtime_effect.glsl>
precision highp float;
uniform float uTam;
uniform vec3 uA;
uniform vec3 uB;
uniform vec3 uC;
out vec4 fragColor;

void main() {
  vec2 p = FlutterFragCoord().xy / uTam * 2.0 - 1.0;
  float q = dot(p, p);
  float borde = 3.0 / uTam;
  float alfa = clamp((1.0 - q) / borde, 0.0, 1.0);
  if (alfa <= 0.0) {
    fragColor = vec4(0.0);
    return;
  }
  vec3 n = vec3(p, sqrt(max(0.0, 1.0 - q)));
  float u = dot(uA, n);
  float v = dot(uB, n);
  float t = dot(uC, n);
  float w = 0.03 + 0.9 / uTam;
  float px = 2.4 / uTam;
  float s = min(min(abs(u), abs(v)), abs(abs(u) - 0.5 - 0.62 * v * v) * 0.82);
  float se = clamp(1.0 - (s - w) / px, 0.0, 1.0);
  float hu = max(0.0, 1.0 - s / (w * 2.3)) * 0.22;
  float gr = uTam > 60.0 ? sin(u * 47.0) * sin(v * 47.0) * sin(t * 47.0) * 0.05 : 0.0;
  float d0 = max(0.0, dot(n, vec3(-0.46, -0.66, 0.6)));
  float df = max(0.0, d0 + gr);
  float hz = max(0.0, 2.0 * d0 * n.z - 0.6);
  float sp = pow(hz, 15.0) * (0.34 + gr);
  float rim = pow(1.0 - n.z, 3.0) * max(0.0, 0.35 + p.y) * 0.55;
  float l = 0.5 + 0.66 * df - hu;
  float ao = max(0.0, p.y - 0.2) * 0.2;
  vec3 c = vec3(0.988, 0.518 * (0.93 + df * 0.12), 0.149) * (l - ao);
  c = mix(c, vec3(0.329, 0.118, 0.039) * (l + 0.1), se);
  c += vec3(1.0, 0.91, 0.769) * sp + vec3(1.0, 0.588, 0.275) * rim;
  fragColor = vec4(clamp(c, 0.0, 1.0) * alfa, alfa);
}
