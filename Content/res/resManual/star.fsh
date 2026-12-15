// Shader from http://www.iquilezles.org/apps/shadertoy/

#ifdef GL_ES
precision highp float;
#endif

uniform vec2 center;
uniform vec2 resolution;
uniform vec4 iMouse; 
uniform sampler2D iChannel0;

float iGlobalTime = CC_Time[3];
vec2 iResolution = resolution;

#define M_PI 3.1415926535897932384626433832795

float rand(vec2 co)
{
    return fract(sin(dot(co.xy ,vec2(12.9898,78.233))) * 43758.5453);
}

void main(void)
{
    float size = 40.0;
    float prob = 0.99;
    
    vec2 pos = floor(1.0 / size * gl_FragCoord.xy);
    
    float color = 0.0;
    float starValue = rand(pos);
    
    if (starValue > prob)
    {
        vec2 center = size * pos + vec2(size, size) * 0.5;
        
        float t = 0.9 + 0.2 * sin(iGlobalTime + (starValue - prob) / (1.0 - prob) * 45.0);
                
        color = 1.0 - distance(gl_FragCoord.xy, center) / (0.5 * size);
        color = color * t / (abs(gl_FragCoord.y - center.y)) * t / (abs(gl_FragCoord.x - center.x));
    }
    else if (rand(gl_FragCoord.xy / iResolution.xy) > 0.999)
    {
        float r = rand(gl_FragCoord.xy);
        color = r * (0.25 * sin(iGlobalTime * (r * 10.0) + 720.0 * r) + 0.75);
    }
    
    gl_FragColor = vec4(vec3(color), 1.0);
}
