Shader "Map/CMC_ShuttleVapor"
{
    Properties
    {
        _Color ("Vapor Color", Color) = (0.88, 0.96, 1.00, 1)
        _Alpha ("Alpha", Float) = 0.55
        _WidthStart ("Width Start", Float) = 0.04
        _WidthPeak ("Width Peak", Float) = 0.14
        _WidthEnd ("Width End", Float) = 0.025
        _PeakPos ("Peak Position", Float) = 0.25
        _EdgeFeather ("Edge Feather", Float) = 0.035
        _RootFade ("Root Fade", Float) = 0.035
        _TailFadeStart ("Tail Fade Start", Float) = 0.90
        _CenterPower ("Center Power", Float) = 1.1
        _NoiseScaleX ("Noise Scale X", Float) = 6.5
        _NoiseScaleY ("Noise Scale Y", Float) = 1.8
        _NoiseStrengthFront ("Noise Strength Front", Float) = 0.04
        _NoiseStrengthTail ("Noise Strength Tail", Float) = 0.35
        _TailNoiseStart ("Tail Noise Start", Float) = 0.62
        _Dissolve ("Dissolve", Float) = 0.08
        _TailBreakup ("Tail Breakup", Float) = 0.35
        _FlowSpeed ("Flow Speed", Float) = 0.20
        _TimePhase ("Time Phase", Float) = 0
        _PhaseOffset ("Phase Offset", Float) = 0
        _CurlAmp ("Curl Amp", Float) = 0.006
        _CurlFreq ("Curl Freq", Float) = 2.0
        _MotionMultiplier ("Motion Multiplier", Float) = 1
        _DetailLayer ("Detail Layer", Float) = 0
    }

    SubShader
    {
        Tags { "Queue"="Transparent" "RenderType"="Transparent" }
        Blend SrcAlpha OneMinusSrcAlpha
        ZWrite Off
        Cull Off
        Lighting Off

        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            fixed4 _Color;
            float _Alpha;
            float _WidthStart;
            float _WidthPeak;
            float _WidthEnd;
            float _PeakPos;
            float _EdgeFeather;
            float _RootFade;
            float _TailFadeStart;
            float _CenterPower;
            float _NoiseScaleX;
            float _NoiseScaleY;
            float _NoiseStrengthFront;
            float _NoiseStrengthTail;
            float _TailNoiseStart;
            float _Dissolve;
            float _TailBreakup;
            float _FlowSpeed;
            float _TimePhase;
            float _PhaseOffset;
            float _CurlAmp;
            float _CurlFreq;
            float _MotionMultiplier;
            float _DetailLayer;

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

            float Hash21(float2 p)
            {
                return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453);
            }

            float ValueNoise(float2 p)
            {
                float2 cell = floor(p);
                float2 local = frac(p);
                float2 u = local * local * (3.0 - (2.0 * local));

                float a = Hash21(cell);
                float b = Hash21(cell + float2(1.0, 0.0));
                float c = Hash21(cell + float2(0.0, 1.0));
                float d = Hash21(cell + float2(1.0, 1.0));
                return lerp(lerp(a, b, u.x), lerp(c, d, u.x), u.y);
            }

            float Fbm(float2 p)
            {
                float value = 0.0;
                float amp = 0.5;
                value += ValueNoise(p) * amp;
                p = (p * 2.03) + float2(19.1, 7.7);
                amp *= 0.5;
                value += ValueNoise(p) * amp;
                p = (p * 2.07) + float2(3.3, 41.9);
                amp *= 0.5;
                value += ValueNoise(p) * amp;
                return saturate(value / 0.875);
            }

            float ResolveRibbonHalfWidth(float u)
            {
                float peakPos = clamp(_PeakPos, 0.05, 0.95);
                float widthGrow = Smooth01(0.0, peakPos, u);
                float widthShrink = Smooth01(peakPos, 1.0, u);
                float halfWidth = lerp(_WidthStart, _WidthPeak, widthGrow);
                halfWidth = lerp(halfWidth, _WidthEnd, widthShrink);
                return max(0.001, halfWidth);
            }

            fixed4 frag(v2f i) : SV_Target
            {
                float2 uv = saturate(i.uv);
                float u = uv.x;
                float cross = abs((uv.y * 2.0) - 1.0);
                float flow = (_TimePhase * _FlowSpeed * _MotionMultiplier) + _PhaseOffset;

                float rootPin = Smooth01(0.08, 0.42, u);
                float tailRegion = Smooth01(_TailNoiseStart, 1.0, u);
                float curl = sin((u * _CurlFreq * 6.28318) + (flow * 1.55)) *
                    _CurlAmp *
                    rootPin *
                    tailRegion;

                float halfWidth = ResolveRibbonHalfWidth(u);
                float tailNarrow = 1.0 - (Smooth01(_TailNoiseStart, 1.0, u) * _TailBreakup * 0.18);
                halfWidth = max(0.001, halfWidth * tailNarrow);

                float adjustedCross = cross;
                float edgeFeather = max(0.001, _EdgeFeather);
                float normalizedCross = adjustedCross / max(halfWidth, 0.0001);
                float edgeMask = 1.0 - Smooth01(halfWidth, halfWidth + edgeFeather, adjustedCross);
                float centerCore = pow(saturate(1.0 - normalizedCross), max(0.1, _CenterPower));
                float radial = edgeMask * pow(saturate(1.0 - (normalizedCross * 0.82)), max(0.1, _CenterPower));

                float rootMask = Smooth01(0.0, max(0.001, _RootFade), u);
                float tailMask = 1.0 - Smooth01(saturate(_TailFadeStart), 1.0, u);
                float axial = rootMask * tailMask;
                float midHold = Smooth01(0.05, _PeakPos, u) * (1.0 - Smooth01(_TailFadeStart, 1.0, u));
                axial *= lerp(0.88, 1.18, midHold);

                float2 noiseUv = float2(
                    (u * max(0.1, _NoiseScaleX)) - flow,
                    ((uv.y + curl) * max(0.1, _NoiseScaleY)) + (_PhaseOffset * 0.17));
                float noise = Fbm(noiseUv);
                float fineNoise = Fbm((noiseUv * 2.71) + float2(7.3, -13.8));
                float breakupStrength = lerp(_NoiseStrengthFront, _NoiseStrengthTail, tailRegion);
                float breakupNoise = lerp(noise, fineNoise, tailRegion * 0.55);
                float breakupThreshold = saturate(_Dissolve + (_TailBreakup * tailRegion * 0.28));
                float breakupMask = Smooth01(breakupThreshold, 1.0, breakupNoise);
                float noiseMask = lerp(1.0, breakupMask, saturate(breakupStrength));

                float edgeFrayRegion = tailRegion * Smooth01(halfWidth * 0.55, halfWidth + edgeFeather, adjustedCross);
                float edgeFray = Smooth01(0.58, 0.96, fineNoise) *
                    edgeFrayRegion *
                    _TailBreakup *
                    0.20;
                float density = (radial * axial * noiseMask) + (edgeFray * axial);
                density *= lerp(0.78, 1.16, centerCore);

                float alpha = saturate(density * _Alpha * lerp(1.0, 1.08, _DetailLayer));
                return fixed4(_Color.rgb, alpha * _Color.a);
            }
            ENDCG
        }
    }
}
