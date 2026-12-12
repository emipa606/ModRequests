Shader "Map/CMC_ShuttleFlame"
{
    Properties
    {
        _Color ("Tint", Color) = (1, 1, 1, 1)
        _MainTex ("Main Texture", 2D) = "white" {}
        _Intensity ("Intensity", Float) = 1
        _LengthScale ("Length Scale", Float) = 1
        _WidthScale ("Width Scale", Float) = 1
        _TimePhase ("Time Phase", Float) = 0
        _CoreColor ("Core Color", Color) = (0.85, 1, 1, 1)
        _OuterColor ("Outer Color", Color) = (0.08, 0.65, 1, 1)
        _HaloColor ("Halo Color", Color) = (0.18, 0.22, 1, 1)
        _NoiseScroll ("Noise Scroll", Float) = 0.5
        _EdgeSoftness ("Edge Softness", Float) = 0.85
        _TipFade ("Tip Fade", Float) = 0.82
        _RingStrength ("Ring Strength", Float) = 0.2
        _RingFrequency ("Ring Frequency", Float) = 5
        _FlickerStrength ("Flicker Strength", Float) = 0.12
        _FlickerSpeed ("Flicker Speed", Float) = 1.8
        _PhaseOffset ("Phase Offset", Float) = 0
        _CylinderEnd ("Cylinder End", Float) = 0.38
        _TipRadius ("Tip Radius", Float) = 0.07
        _EdgeNoiseStrength ("Edge Noise Strength", Float) = 0.05
        _FlowSpeed ("Flow Speed", Float) = 2.2
        _FlowScale ("Flow Scale", Float) = 16
        _FilamentStrength ("Filament Strength", Float) = 0.35
        _PulseStrength ("Pulse Strength", Float) = 0.10
    }

    SubShader
    {
        Tags { "Queue"="Transparent" "RenderType"="Transparent" }
        Blend SrcAlpha One
        ZWrite Off
        Cull Off

        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            sampler2D _MainTex;
            fixed4 _Color;
            float _Intensity;
            float _LengthScale;
            float _WidthScale;
            float _TimePhase;
            fixed4 _CoreColor;
            fixed4 _OuterColor;
            fixed4 _HaloColor;
            float _NoiseScroll;
            float _EdgeSoftness;
            float _TipFade;
            float _RingStrength;
            float _RingFrequency;
            float _FlickerStrength;
            float _FlickerSpeed;
            float _PhaseOffset;
            float _CylinderEnd;
            float _TipRadius;
            float _EdgeNoiseStrength;
            float _FlowSpeed;
            float _FlowScale;
            float _FilamentStrength;
            float _PulseStrength;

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

            float Smooth01(float edge0, float edge1, float x)
            {
                float t = saturate((x - edge0) / max(0.0001, edge1 - edge0));
                return t * t * (3.0 - (2.0 * t));
            }

            float FlameNoise(float2 uv, float phase)
            {
                float n1 = sin((uv.x * 17.0) + (uv.y * 23.0) + phase * 1.7);
                float n2 = sin((uv.x * 41.0) - (uv.y * 13.0) + phase * 2.4);
                float n3 = sin((uv.x * 9.0) + (uv.y * 67.0) - phase * 1.2);
                return saturate(0.52 + (0.22 * n1) + (0.17 * n2) + (0.11 * n3));
            }

            float RadiusAt(float v)
            {
                float cylinderEnd = saturate(_CylinderEnd);
                float t = Smooth01(cylinderEnd, 1.0, v);
                return lerp(0.78, saturate(_TipRadius), t);
            }

            fixed4 frag(v2f i) : SV_Target
            {
                float2 uv = saturate(i.uv);
                float v = uv.y;
                float lateral = abs(uv.x - 0.5) * 2.0;
                float phase = _TimePhase + _PhaseOffset;

                float radius = RadiusAt(v);
                float edgeRegion = Smooth01(radius * 0.48, radius, lateral);
                float edgeNoise = FlameNoise(float2(uv.x, (v * _FlowScale * 0.11) + (phase * _NoiseScroll)), phase);
                radius += (edgeNoise - 0.5) * _EdgeNoiseStrength * edgeRegion;
                radius = max(0.015, radius * lerp(0.92, 1.08, saturate(_WidthScale)));

                float rootFade = Smooth01(0.0, 0.04, v);
                float tipFade = 1.0 - Smooth01(saturate(_TipFade), 1.0, v);
                float edgeAlpha = 1.0 - Smooth01(radius * 0.72 * saturate(_EdgeSoftness), radius, lateral);
                float coreAlpha = 1.0 - Smooth01(radius * 0.16, radius * 0.42, lateral);

                float flowPhase = (v * _FlowScale) - (phase * _FlowSpeed);
                float axialFlow = sin(flowPhase);
                float secondaryFlow = sin((v * (_FlowScale * 1.87)) - (phase * (_FlowSpeed * 1.31)) + 1.9);
                float flowBands = pow(saturate(0.5 + (0.5 * axialFlow)), 4.0);
                float rings = 1.0 + (axialFlow * _RingStrength * Smooth01(0.05, 0.82, v) * tipFade);

                float filament =
                    (1.0 - Smooth01(radius * 0.05, radius * 0.36, lateral)) *
                    (0.55 + (0.45 * pow(saturate(0.5 + (0.5 * secondaryFlow)), 3.0))) *
                    _FilamentStrength;

                float rootJet =
                    (1.0 - Smooth01(0.0, 0.18, v)) *
                    (1.0 - Smooth01(radius * 0.20, radius * 0.66, lateral));
                float pulse = 1.0 + (_PulseStrength * sin((phase * _FlickerSpeed * 2.5) + (_PhaseOffset * 0.37)));
                float flicker = 1.0 +
                    ((edgeNoise - 0.5) * _FlickerStrength) +
                    (flowBands * _FlickerStrength * 0.65);

                float alpha = edgeAlpha * rootFade * tipFade * saturate(_Intensity) * rings * flicker * pulse;
                alpha += rootJet * saturate(_Intensity) * 0.42;
                alpha = saturate(alpha);

                fixed3 color = lerp(_HaloColor.rgb, _OuterColor.rgb, saturate(edgeAlpha));
                color = lerp(color, _CoreColor.rgb, saturate(coreAlpha + filament + (rootJet * 0.7)));
                color *= lerp(0.75, 1.42, saturate(coreAlpha + filament + (flowBands * _RingStrength)));
                color += _CoreColor.rgb * rootJet * 0.52;

                fixed4 mainSample = tex2D(_MainTex, uv);
                alpha *= mainSample.a * _Color.a;
                color *= mainSample.rgb * _Color.rgb;
                return fixed4(saturate(color), alpha);
            }
            ENDCG
        }
    }
}
