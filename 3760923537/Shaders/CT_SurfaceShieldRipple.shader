Shader "CeleTech/SurfaceShieldRipple"
{
    Properties
    {
        _ShieldColor ("Shield Color", Color) = (0.35, 0.9, 1, 0.55)
        _ShieldStrength ("Shield Strength", Range(0, 1)) = 1
        _SelectedRadius ("Selected Radius", Float) = 5
        _GameTick ("Game Tick", Float) = 0
        _PulseLifetimeTicks ("Pulse Lifetime Ticks", Float) = 45
        _HitCount ("Hit Count", Float) = 0
        _Hit0 ("Hit 0", Vector) = (0, 0, 0, 0)
        _Hit1 ("Hit 1", Vector) = (0, 0, 0, 0)
        _Hit2 ("Hit 2", Vector) = (0, 0, 0, 0)
        _Hit3 ("Hit 3", Vector) = (0, 0, 0, 0)
        _HitRadius0 ("Hit Radius 0", Float) = 0
        _HitRadius1 ("Hit Radius 1", Float) = 0
        _HitRadius2 ("Hit Radius 2", Float) = 0
        _HitRadius3 ("Hit Radius 3", Float) = 0
        _BaseAlpha ("Base Alpha", Range(0, 0.25)) = 0.055
        _RippleWidth ("Ripple Width", Range(0.005, 0.2)) = 0.035
        _RippleSpeed ("Ripple Speed", Range(0.1, 2)) = 1
        _FlashIntensity ("Flash Intensity", Range(0, 3)) = 1.35
        _RingIntensity ("Ring Intensity", Range(0, 3)) = 1
    }

    SubShader
    {
        Tags { "Queue"="Transparent" "RenderType"="Transparent" }
        Blend SrcAlpha OneMinusSrcAlpha
        ZWrite Off
        Cull Off

        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            fixed4 _ShieldColor;
            float _ShieldStrength;
            float _GameTick;
            float _PulseLifetimeTicks;
            float _HitCount;
            float4 _Hit0;
            float4 _Hit1;
            float4 _Hit2;
            float4 _Hit3;
            float _HitRadius0;
            float _HitRadius1;
            float _HitRadius2;
            float _HitRadius3;
            float _BaseAlpha;
            float _RippleWidth;
            float _RippleSpeed;
            float _FlashIntensity;
            float _RingIntensity;

            struct appdata
            {
                float4 vertex : POSITION;
                float2 uv : TEXCOORD0;
            };

            struct v2f
            {
                float4 vertex : SV_POSITION;
                float2 uv : TEXCOORD0;
            };

            v2f vert(appdata v)
            {
                v2f o;
                o.vertex = UnityObjectToClipPos(v.vertex);
                o.uv = v.uv;
                return o;
            }

            float RingPulse(float2 uv, float4 hit, float radius)
            {
                float lifetime = max(1.0, _PulseLifetimeTicks);
                float age = saturate((_GameTick - hit.z) / lifetime);
                float dist = distance(uv, hit.xy);
                float maxRadius = max(0.02, radius);
                float travel = age * maxRadius * max(0.1, _RippleSpeed);
                float width = max(0.005, _RippleWidth);
                float ring = 1.0 - smoothstep(width * 0.35, width, abs(dist - travel));
                float fade = (1.0 - age) * (1.0 - age);
                return ring * fade * hit.w * _RingIntensity;
            }

            float FlashPulse(float2 uv, float4 hit)
            {
                float lifetime = max(1.0, _PulseLifetimeTicks);
                float age = saturate((_GameTick - hit.z) / lifetime);
                float dist = distance(uv, hit.xy);
                float flashCore = 1.0 - smoothstep(0.0, 0.075, dist);
                float flashFade = saturate(1.0 - age * 4.0);
                return flashCore * flashFade * hit.w * _FlashIntensity;
            }

            float Pulse(float2 uv, float4 hit, float radius)
            {
                return RingPulse(uv, hit, radius) + FlashPulse(uv, hit);
            }

            fixed4 frag(v2f i) : SV_Target
            {
                float ripple = 0.0;
                if (_HitCount > 0.5) ripple += Pulse(i.uv, _Hit0, _HitRadius0);
                if (_HitCount > 1.5) ripple += Pulse(i.uv, _Hit1, _HitRadius1);
                if (_HitCount > 2.5) ripple += Pulse(i.uv, _Hit2, _HitRadius2);
                if (_HitCount > 3.5) ripple += Pulse(i.uv, _Hit3, _HitRadius3);

                float2 centered = abs(i.uv - 0.5) * 2.0;
                float edgeDistance = max(centered.x, centered.y);
                float edgeGlow = smoothstep(0.68, 1.0, edgeDistance);
                float membrane = _BaseAlpha * lerp(0.35, 1.0, saturate(_ShieldStrength));
                float alpha = saturate(membrane + edgeGlow * 0.035 + ripple * 0.42);
                float3 pulseTint = lerp(_ShieldColor.rgb, float3(0.9, 1.0, 1.0), saturate(ripple));
                return fixed4(pulseTint, alpha * _ShieldColor.a);
            }
            ENDCG
        }
    }
}
