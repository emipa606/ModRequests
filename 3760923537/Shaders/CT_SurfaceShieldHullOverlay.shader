Shader "CeleTech/SurfaceShieldHullOverlay"
{
    Properties
    {
        _HullTex ("Hull Texture", 2D) = "white" {}
        _SurfaceMaskTex ("Surface Mask Texture", 2D) = "black" {}
        _ShieldColor ("Shield Color", Color) = (0.42, 0.68, 0.74, 1)
        _EdgeColor ("Edge Color", Color) = (0.36, 0.9, 1, 1)
        _SweepColor ("Flow Accent Color", Color) = (0.54, 1, 0.98, 1)
        _ImpactColor ("Impact Color", Color) = (0.9, 1, 0.98, 1)
        _HexColor ("Hex Color", Color) = (0.02, 0.82, 0.95, 1)
        _HexFillColor ("Hex Fill Color", Color) = (0.10, 0.13, 0.14, 1)
        _HexEdgeAccentColor ("Hex Edge Accent Color", Color) = (0.72, 0.57, 0.34, 1)
        _HexEdgeAccentStrength ("Hex Edge Accent Strength", Range(0, 1)) = 0.045
        _NoiseTex ("Noise Texture", 2D) = "white" {}
        _ShieldStrength ("Shield Strength", Range(0, 1)) = 1
        _GameTick ("Game Tick", Float) = 0
        _PulseLifetimeTicks ("Pulse Lifetime Ticks", Float) = 45
        _SelectedRadius ("Selected Radius", Float) = 0
        _HitCount ("Hit Count", Float) = 0
        _Hit0 ("Hit 0", Vector) = (0, 0, 0, 0)
        _Hit1 ("Hit 1", Vector) = (0, 0, 0, 0)
        _Hit2 ("Hit 2", Vector) = (0, 0, 0, 0)
        _Hit3 ("Hit 3", Vector) = (0, 0, 0, 0)
        _HitRadius0 ("Hit Radius 0", Float) = 0.08
        _HitRadius1 ("Hit Radius 1", Float) = 0.08
        _HitRadius2 ("Hit Radius 2", Float) = 0.08
        _HitRadius3 ("Hit Radius 3", Float) = 0.08
        _AlphaThreshold ("Alpha Threshold", Range(0, 1)) = 0.1
        _BaseAlpha ("Base Alpha", Range(0, 1)) = 0.06
        _EdgeGlowAlpha ("Edge Glow Alpha", Range(0, 1)) = 0.58
        _EdgeWidth ("Edge Width", Range(0.75, 5)) = 1.1
        _EnableGpuHullEdgeGlow ("Enable GPU Hull Edge Glow", Float) = 1
        _EdgeDetectScale ("Edge Detect Scale", Range(0, 16)) = 13
        _EdgeSampleOffset ("Edge Sample Offset", Float) = 3.6
        _EdgePulseStrength ("Edge Pulse Strength", Range(0, 1)) = 0.35
        _EdgeSoftness ("Edge Softness", Range(0.02, 0.8)) = 0.16
        _SweepAlpha ("Legacy Sweep Alpha", Range(0, 1)) = 0.015
        _SweepSpeed ("Legacy Sweep Speed", Float) = 0.0008
        _SweepSpacing ("Sweep Spacing", Range(0.08, 0.8)) = 0.26
        _SweepWidth ("Sweep Width", Range(0.005, 0.12)) = 0.04
        _SweepSharpness ("Sweep Sharpness", Range(0.5, 8)) = 2.4
        _SweepAngle ("Sweep Angle", Range(-3.1416, 3.1416)) = 0.55
        _SweepHexBoost ("Legacy Sweep Hex Boost", Range(0, 2)) = 0.18
        _SweepEdgeBoost ("Legacy Sweep Edge Boost", Range(0, 1)) = 0.05
        _SweepMinVisibility ("Legacy Sweep Min Visibility", Range(0, 1)) = 0
        _HexScale ("Hex Scale", Range(8, 96)) = 20
        _HexLineAlpha ("Hex Line Alpha", Range(0, 1)) = 0.31
        _HexFillAlpha ("Hex Fill Alpha", Range(0, 1)) = 0.012
        _HexBreathAlpha ("Hex Breath Alpha", Range(0, 1)) = 0.026
        _HexPulseStrength ("Hex Pulse Strength", Range(0, 3)) = 1.18
        _HexLineWidth ("Hex Line Width", Range(0.002, 0.08)) = 0.016
        _HexSweepBoost ("Legacy Hex Sweep Boost", Range(0, 3)) = 0.18
        _HexHitBoost ("Hex Hit Boost", Range(0, 3)) = 1.85
        _NoiseScale ("Noise Scale", Float) = 18
        _NoiseAlpha ("Noise Alpha", Range(0, 1)) = 0.05
        _NoiseSpeed ("Noise Speed", Float) = 0.003
        _NoiseDistortion ("Noise Distortion", Range(0, 0.25)) = 0.014
        _LowShieldNoiseBoost ("Low Shield Noise Boost", Range(0, 4)) = 1.65
        _LowShieldFlicker ("Low Shield Flicker", Range(0, 1)) = 0.13
        _ImpactCoreAlphaMultiplier ("Impact Core Alpha Multiplier", Float) = 1.55
        _ImpactAfterglowAlpha ("Impact Afterglow Alpha", Range(0, 2)) = 0.75
        _IdlePanelAlpha ("Idle Panel Alpha", Range(0, 1)) = 0.025
        _IdlePanelDensity ("Idle Panel Density", Range(0, 1)) = 0.09
        _ImpactPanelAlphaMultiplier ("Impact Panel Alpha Multiplier", Float) = 0.85
        _ImpactArcAlphaMultiplier ("Impact Arc Alpha Multiplier", Float) = 0.55
        _RippleAlpha ("Ripple Alpha", Range(0, 2)) = 1.05
        _RippleWidth ("Ripple Width", Range(0.005, 0.2)) = 0.032
        _EdgeOnlyDebug ("Edge Debug Mode", Float) = 0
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

            sampler2D _HullTex;
            sampler2D _SurfaceMaskTex;
            sampler2D _NoiseTex;
            float4 _SurfaceMaskTex_TexelSize;
            fixed4 _ShieldColor;
            fixed4 _EdgeColor;
            fixed4 _SweepColor;
            fixed4 _ImpactColor;
            fixed4 _HexColor;
            fixed4 _HexFillColor;
            fixed4 _HexEdgeAccentColor;
            float _HexEdgeAccentStrength;
            float _ShieldStrength;
            float _GameTick;
            float _PulseLifetimeTicks;
            float _SelectedRadius;
            float _HitCount;
            float4 _Hit0;
            float4 _Hit1;
            float4 _Hit2;
            float4 _Hit3;
            float _HitRadius0;
            float _HitRadius1;
            float _HitRadius2;
            float _HitRadius3;
            float _AlphaThreshold;
            float _BaseAlpha;
            float _EdgeGlowAlpha;
            float _EdgeWidth;
            float _EnableGpuHullEdgeGlow;
            float _EdgeDetectScale;
            float _EdgeSampleOffset;
            float _EdgePulseStrength;
            float _EdgeSoftness;
            float _SweepAlpha;
            float _SweepSpeed;
            float _SweepSpacing;
            float _SweepWidth;
            float _SweepSharpness;
            float _SweepAngle;
            float _SweepHexBoost;
            float _SweepEdgeBoost;
            float _SweepMinVisibility;
            float _HexScale;
            float _HexLineAlpha;
            float _HexFillAlpha;
            float _HexBreathAlpha;
            float _HexPulseStrength;
            float _HexLineWidth;
            float _HexSweepBoost;
            float _HexHitBoost;
            float _NoiseScale;
            float _NoiseAlpha;
            float _NoiseSpeed;
            float _NoiseDistortion;
            float _LowShieldNoiseBoost;
            float _LowShieldFlicker;
            float _ImpactCoreAlphaMultiplier;
            float _ImpactAfterglowAlpha;
            float _IdlePanelAlpha;
            float _IdlePanelDensity;
            float _ImpactPanelAlphaMultiplier;
            float _ImpactArcAlphaMultiplier;
            float _RippleAlpha;
            float _RippleWidth;
            float _EdgeOnlyDebug;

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

            float Hash21(float2 p)
            {
                p = frac(p * float2(123.34, 345.45));
                p += dot(p, p + 34.345);
                return frac(p.x * p.y);
            }

            float ValueNoise(float2 p)
            {
                float2 cell = floor(p);
                float2 local = frac(p);
                float a = Hash21(cell);
                float b = Hash21(cell + float2(1.0, 0.0));
                float c = Hash21(cell + float2(0.0, 1.0));
                float d = Hash21(cell + float2(1.0, 1.0));
                float2 u = local * local * (3.0 - 2.0 * local);
                return lerp(lerp(a, b, u.x), lerp(c, d, u.x), u.y);
            }

            float FlowNoise(float2 uv)
            {
                float scale = max(_NoiseScale, 0.001);
                float time = _GameTick * _NoiseSpeed;
                float2 flowUv = uv * scale + float2(time, -time * 0.73);
                float coarse = ValueNoise(flowUv);
                float fine = ValueNoise(flowUv * 2.17 + coarse * 1.9);
                float textureNoise = tex2D(_NoiseTex, uv * scale * 0.13 + float2(time * 0.37, time * 0.19)).r;
                textureNoise = abs(textureNoise - 1.0) < 0.001 ? 0.5 : textureNoise;
                return saturate(coarse * 0.55 + fine * 0.30 + textureNoise * 0.15);
            }

            float HullEdge(float2 uv, float maskAlpha)
            {
                if (_EnableGpuHullEdgeGlow < 0.5)
                {
                    return 0.0;
                }

                float sampleScale = max(_EdgeSampleOffset * max(_EdgeWidth, 0.25), 0.25);
                float edgeScale = max(_EdgeDetectScale, 0.0);
                float2 px = max(_SurfaceMaskTex_TexelSize.xy * sampleScale, float2(0.00001, 0.00001));

                float4 nearAlpha = float4(
                    tex2D(_SurfaceMaskTex, uv + float2(px.x, 0)).a,
                    tex2D(_SurfaceMaskTex, uv - float2(px.x, 0)).a,
                    tex2D(_SurfaceMaskTex, uv + float2(0, px.y)).a,
                    tex2D(_SurfaceMaskTex, uv - float2(0, px.y)).a);
                float minNear = min(min(nearAlpha.x, nearAlpha.y), min(nearAlpha.z, nearAlpha.w));
                float maxNear = max(max(nearAlpha.x, nearAlpha.y), max(nearAlpha.z, nearAlpha.w));
                float nearEdge = saturate((maskAlpha - minNear) * edgeScale);
                float alphaGradient = saturate(abs(maxNear - maskAlpha) * edgeScale * 0.62);
                float edge = max(nearEdge, alphaGradient);
                return smoothstep(0.0, max(_EdgeSoftness, 0.02), edge);
            }

            float SweepTrain(float2 uv, out float lineBand, out float fillBand)
            {
                float2 direction = normalize(float2(cos(_SweepAngle), sin(_SweepAngle)));
                float coord = dot(uv, direction) - _GameTick * _SweepSpeed;
                float spacing = max(_SweepSpacing, 0.02);
                float phase = frac(coord / spacing);
                float centered = abs(phase - 0.5) * spacing;
                float width = max(_SweepWidth, 0.001);
                float halfWidth = width;
                float inside = 1.0 - smoothstep(halfWidth, halfWidth * 1.22, centered);
                float lineDistance = abs(centered - halfWidth * 0.78);
                float sweepLineMask = 1.0 - smoothstep(width * 0.055, width * 0.24, lineDistance);
                float sweepFillMask = (1.0 - smoothstep(halfWidth * 0.58, halfWidth, centered)) * 0.56;
                sweepLineMask = pow(saturate(sweepLineMask), max(_SweepSharpness, 0.5));
                sweepFillMask = pow(saturate(sweepFillMask), max(_SweepSharpness * 0.42, 0.5));
                lineBand = sweepLineMask * inside;
                fillBand = sweepFillMask * inside;
                return saturate(lineBand + fillBand * 0.5);
            }

            float HexPatch(float2 uv, float2 center, float radius)
            {
                float2 local = (uv - center) / max(radius, 0.001);
                float dist = length(local);
                float angle = atan2(local.y, local.x);
                float hex = 0.5 + 0.5 * cos(angle * 6.0);
                float cell = smoothstep(0.2, 0.95, hex) * (1.0 - smoothstep(0.55, 1.05, dist));
                float grid = step(0.78, Hash21(floor((uv - center) * 80.0)));
                return cell * lerp(0.72, 1.0, grid);
            }

            float RegularHexGrid(float2 uv, out float cellInterior)
            {
                float scale = max(_HexScale, 1.0);
                float2 p = uv * scale;
                float2 tile = float2(1.0, 1.7320508);
                float2 halfTile = tile * 0.5;
                float2 cellA = frac(p / tile) * tile - halfTile;
                float2 cellB = frac((p - halfTile) / tile) * tile - halfTile;
                float2 cell = dot(cellA, cellA) < dot(cellB, cellB) ? cellA : cellB;
                float2 q = abs(cell);
                float signedDistance = max(q.y * 0.8660254 + q.x * 0.5, q.x) - 0.43;
                float edgeDistance = abs(signedDistance);
                float hexLineMask = 1.0 - smoothstep(_HexLineWidth, _HexLineWidth * 2.4, edgeDistance);
                cellInterior = 1.0 - smoothstep(0.30, 0.43, max(q.y * 0.8660254 + q.x * 0.5, q.x));
                return saturate(hexLineMask);
            }

            float SparsePanel(float2 uv, float edge, float lowShield)
            {
                float2 gridUv = uv * float2(12.0, 17.0);
                float2 cell = floor(gridUv);
                float2 local = frac(gridUv);
                float cellHash = Hash21(cell);
                float sparse = step(1.0 - saturate(_IdlePanelDensity), cellHash);
                float panelLineMask = 1.0 - smoothstep(0.012, 0.035, min(min(local.x, 1.0 - local.x), min(local.y, 1.0 - local.y)));
                float edgePreference = saturate(edge * 0.65 + step(0.92, Hash21(cell + 19.7)) * 0.35);
                float lowBreak = lerp(1.0, lerp(0.45, 1.1, Hash21(cell + floor(_GameTick / 4.0))), lowShield);
                return sparse * panelLineMask * edgePreference * lowBreak;
            }

            float ArcCrawl(float2 uv, float2 center, float2 outward, float radius, float age)
            {
                float2 local = uv - center;
                float dist = length(local);
                float angle = atan2(local.y, local.x);
                float frontBias = smoothstep(-0.1, 0.85, dot(normalize(local + outward * 0.0001), outward));
                float shell = 1.0 - smoothstep(radius * 0.08, radius * 0.42, abs(dist - radius * lerp(0.18, 0.55, age)));
                float lanes = max(
                    smoothstep(0.965, 1.0, cos(angle * 3.0 + Hash21(center) * 6.283 + age * 2.7)),
                    smoothstep(0.975, 1.0, cos(angle * 5.0 - Hash21(center + 0.37) * 6.283 - age * 3.1)));
                float gaps = step(0.34, Hash21(floor((uv - center) * 60.0) + floor(_GameTick / 2.0)));
                return shell * lanes * gaps * frontBias * (1.0 - smoothstep(0.08, 0.46, age));
            }

            float4 PulseContribution(float2 uv, float4 hit, float hitRadius)
            {
                if (hit.w <= 0.001)
                {
                    return float4(0.0, 0.0, 0.0, 0.0);
                }

                float lifetime = max(1.0, _PulseLifetimeTicks);
                float rawAge = (_GameTick - hit.z) / lifetime;
                if (rawAge < 0.0 || rawAge >= 1.0)
                {
                    return float4(0.0, 0.0, 0.0, 0.0);
                }

                float age = saturate(rawAge);
                float currentAlpha = tex2D(_SurfaceMaskTex, uv).a;
                float hullMask = saturate((currentAlpha - _AlphaThreshold * 0.45) / max(_AlphaThreshold, 0.001));
                float2 local = uv - hit.xy;
                float dist = length(local);
                float fade = pow(1.0 - age, 2.15);
                float radius = max(hitRadius, 0.045);
                radius *= lerp(0.78, 1.08, saturate(hit.w * 0.5));
                float2 outward = hit.xy - float2(0.5, 0.5);
                outward = dot(outward, outward) > 0.0001 ? normalize(outward) : float2(0.0, 1.0);
                float2 tangent = float2(-outward.y, outward.x);
                float2 localDir = dot(local, local) > 0.000001 ? normalize(local) : outward;
                float directional = smoothstep(0.18, 0.96, dot(localDir, outward));
                float along = dot(local, outward);
                float across = dot(local, tangent);
                float localEllipse = length(float2(along / max(radius * 0.58, 0.001), across / max(radius * 0.34, 0.001)));
                float localPlate = (1.0 - smoothstep(0.24, 1.0, localEllipse)) * pow(1.0 - age, 1.65);
                float expandingRadius = radius * lerp(0.13, 0.92, smoothstep(0.0, 1.0, age));
                float ringBand = 1.0 - smoothstep(_RippleWidth * 0.18, _RippleWidth * 0.82, abs(dist - expandingRadius));
                float ringWindow = 1.0 - smoothstep(radius * 0.16, radius * 1.22, dist);
                float ringDirectional = lerp(0.58, 1.15, directional);
                float ringPart = ringBand * ringWindow * ringDirectional * fade;
                float corePart = (1.0 - smoothstep(0.0, radius * 0.16, dist)) * saturate(1.0 - age * 10.0) * _ImpactCoreAlphaMultiplier;
                float residualWindow = (1.0 - smoothstep(0.18, 1.12, localEllipse)) *
                    smoothstep(0.12, 0.34, age) *
                    pow(1.0 - age, 1.18) *
                    _ImpactAfterglowAlpha;
                float panelWindow = saturate(ringBand * 0.95 + localPlate * 0.34 + residualWindow * 0.92) * saturate(1.0 - age * 2.1);
                float hexPart = HexPatch(uv, hit.xy, radius * 0.78) * panelWindow * _ImpactPanelAlphaMultiplier;
                float arcPart = ArcCrawl(uv, hit.xy, outward, radius, age) * _ImpactArcAlphaMultiplier;
                float overload = saturate((hit.w - 1.35) / 0.65);
                float impactStrength = hit.w * hullMask;
                corePart *= lerp(2.1, 3.2, overload) * impactStrength;
                ringPart = (ringPart * 1.55 + localPlate * 0.28) * impactStrength;
                hexPart *= impactStrength;
                arcPart = (arcPart + residualWindow * 0.82) * impactStrength;
                return float4(corePart, ringPart, hexPart, arcPart);
            }

            fixed4 frag(v2f i) : SV_Target
            {
                fixed4 surfaceMask = tex2D(_SurfaceMaskTex, i.uv);
                float maskAlpha = surfaceMask.a;
                float debugMode = floor(_EdgeOnlyDebug + 0.5);
                if (maskAlpha < _AlphaThreshold && !(debugMode > 2.5 && debugMode < 3.5))
                {
                    discard;
                }

                float4 pulseParts = float4(0.0, 0.0, 0.0, 0.0);
                if (_HitCount > 0.5) pulseParts += PulseContribution(i.uv, _Hit0, _HitRadius0);
                if (_HitCount > 1.5) pulseParts += PulseContribution(i.uv, _Hit1, _HitRadius1);
                if (_HitCount > 2.5) pulseParts += PulseContribution(i.uv, _Hit2, _HitRadius2);
                if (_HitCount > 3.5) pulseParts += PulseContribution(i.uv, _Hit3, _HitRadius3);
                float hitCore = saturate(pulseParts.x);
                float hitRing = saturate(pulseParts.y);
                float hitHex = saturate(pulseParts.z);
                float hitArc = saturate(pulseParts.w);
                float pulse = saturate(hitCore + hitRing + hitHex + hitArc);

                float strength = saturate(_ShieldStrength);
                float online = step(0.001, strength);
                float lowShield = saturate((0.35 - strength) / 0.35) * online;
                float flowNoise = FlowNoise(i.uv);
                float slowNoise = FlowNoise(i.uv * 0.43 + float2(0.17, 0.31));
                float2 distortedUv = i.uv + (flowNoise - 0.5) * _NoiseDistortion * lerp(1.0, 2.2, lowShield);
                float flickerNoise = Hash21(float2(floor(_GameTick / 3.0), floor(distortedUv.x * 19.0 + distortedUv.y * 23.0)));
                float lowFlicker = lerp(1.0, lerp(1.0 - _LowShieldFlicker, 1.04, flickerNoise), lowShield);
                float edge = HullEdge(i.uv, maskAlpha);
                float panel = SparsePanel(i.uv, edge, lowShield);
                float regularHexInterior;
                float regularHexLine = RegularHexGrid(distortedUv, regularHexInterior);
                float sweepLine;
                float sweepFill;
                float sweepBand = SweepTrain(distortedUv, sweepLine, sweepFill);
                float strengthVisibility = online * lerp(0.28, 1.0, smoothstep(0.0, 1.0, strength));
                float2 flowDir = normalize(float2(0.68, 0.29));
                float directionalPhase = dot(distortedUv, flowDir) * 13.0 + _GameTick * _NoiseSpeed * 28.0 + slowNoise * 2.35;
                float directionalFlow = pow(saturate(0.5 + 0.5 * sin(directionalPhase)), 3.2) *
                    lerp(0.42, 1.0, flowNoise) *
                    strengthVisibility *
                    saturate(maskAlpha * 1.05);
                float edgeFlowPhase = _GameTick * _NoiseSpeed * 36.0 + i.uv.x * 10.0 - i.uv.y * 7.0 + flowNoise * 3.1;
                float edgeFlow = pow(edge, 0.72) * (0.55 + 0.45 * sin(edgeFlowPhase)) * strengthVisibility;
                float sweepVisibility = online * max(strengthVisibility, _SweepMinVisibility) * 0.1;
                float membraneNoise = lerp(0.72, 1.08, saturate(flowNoise * 0.82 + Hash21(floor(i.uv * 38.0) + floor(_GameTick / 41.0)) * 0.18));
                float membraneStability = lerp(1.0, lerp(0.42, 0.84, flickerNoise), lowShield);
                float membrane = _BaseAlpha * strengthVisibility * saturate(maskAlpha * 1.05) * lowFlicker * membraneNoise * membraneStability;
                float edgeInstability = lerp(1.0, lerp(0.35, 1.12, flickerNoise), lowShield);
                float edgePulseBoost = 1.0 + saturate(pulse) * _EdgePulseStrength;
                float edgeGlow = pow(edge, 0.58) * _EdgeGlowAlpha * strengthVisibility * edgeInstability * edgePulseBoost * (1.0 + sweepBand * _SweepEdgeBoost * 0.12 + edgeFlow * 0.18);
                float sweepStability = lerp(1.0, lerp(0.25, 0.98, flickerNoise), lowShield);
                float microFlow = (sweepLine * 0.32 + sweepFill * 0.16) * _SweepAlpha * sweepVisibility * saturate(maskAlpha * 1.05) * lowFlicker * sweepStability;
                float noiseAlpha = _NoiseAlpha * strengthVisibility * saturate(maskAlpha * 1.05) * lerp(0.55, 1.0, flowNoise) * lerp(1.0, _LowShieldNoiseBoost, lowShield);
                float hexBreath = 0.55 + 0.45 * sin(_GameTick * 0.018 + slowNoise * 6.2831853);
                float sweepHexBoost = saturate((sweepFill * 0.24 + sweepLine * 0.12) * _HexSweepBoost * 0.18);
                float hexHitActivation = regularHexLine * (hitHex * 1.05 + hitRing * 0.36 + hitArc * 0.58) * _HexHitBoost * _HexPulseStrength;
                float2 hexCellId = floor(distortedUv * _HexScale * float2(0.72, 0.42));
                float hexCellPhase = Hash21(hexCellId + 3.17) * 6.2831853;
                float hexCellWave = 0.5 + 0.5 * sin(_GameTick * _NoiseSpeed * 12.0 + hexCellPhase + slowNoise * 1.7);
                float hexCellPulse = smoothstep(0.86, 1.0, Hash21(hexCellId + floor(_GameTick / 59.0))) * (0.42 + hexBreath * 0.58);
                float hexEnergyLane = smoothstep(0.62, 0.96, directionalFlow + hexCellPulse * 0.45 + slowNoise * 0.16);
                float hexLineContrast = 0.72 + hexCellPulse * 0.26 + hexCellWave * 0.05 + hexEnergyLane * 0.24 + lowShield * 0.16;
                float hexInteriorGradient = lerp(0.78, 1.12, saturate(slowNoise * 0.62 + flowNoise * 0.22 + directionalFlow * 0.16));
                float hexBaseActivation = regularHexLine * _HexLineAlpha * strengthVisibility * (0.30 + _HexBreathAlpha * hexBreath * 4.4) * hexLineContrast;
                float hexFillStateBoost = saturate(lowShield * 0.72 + pulse * 0.82);
                float hexFillActivation = regularHexInterior * _HexFillAlpha * strengthVisibility * hexInteriorGradient * lerp(0.18, 1.12, hexFillStateBoost);
                float regularHexAlpha = saturate(hexBaseActivation + hexFillActivation + sweepHexBoost * _HexLineAlpha + hexHitActivation * _HexLineAlpha);
                float goldNodeMask = smoothstep(0.965, 1.0, Hash21(hexCellId * 1.37 + floor(_GameTick / 47.0)));
                float hexEdgeAccent = regularHexLine *
                    strengthVisibility *
                    saturate(maskAlpha * 1.15) *
                    _HexEdgeAccentStrength *
                    saturate(goldNodeMask * 0.55 + lowShield * flickerNoise * 0.34 + pulse * 0.62) *
                    (0.14 + hexCellPulse * 0.28 + edgeFlow * 0.16 + directionalFlow * 0.10);
                float panelAlpha = panel * (_IdlePanelAlpha + _IdlePanelAlpha * (slowNoise * 0.65 + lowShield * 0.45)) * strengthVisibility * saturate(maskAlpha * 1.1);
                panelAlpha += regularHexAlpha * saturate(maskAlpha * 1.15);
                float directionalFlowAlpha = directionalFlow * _NoiseAlpha * 0.72 * lowFlicker;
                float edgeFlowAlpha = edgeFlow * _NoiseAlpha * 0.78 * lowFlicker;
                float pulseAlpha = saturate((hitCore * 1.25 + hitRing * 0.92 + hitHex * 0.72 + hitArc * 0.55) * _RippleAlpha) * saturate(maskAlpha * 1.25);
                if (debugMode > 0.5 && debugMode < 1.5)
                {
                    float edgeOnlyAlpha = saturate(max(edge * 0.95, edgeGlow + panelAlpha * 0.35));
                    return fixed4(float3(0.18, 0.92, 1.0), edgeOnlyAlpha * _ShieldColor.a);
                }
                if (debugMode > 1.5 && debugMode < 2.5)
                {
                    return fixed4(float3(0.10, 0.85, 1.0), saturate(maskAlpha) * 0.88);
                }
                if (debugMode > 2.5 && debugMode < 3.5)
                {
                    return fixed4(float3(0.02, 1.0, 0.95), maskAlpha >= _AlphaThreshold ? 0.92 : 0.0);
                }
                if (debugMode > 3.5 && debugMode < 4.5)
                {
                    float debugFlowAlpha = saturate(noiseAlpha + microFlow + directionalFlowAlpha * 5.0 + edgeFlowAlpha * 4.0 + membrane * 0.45);
                    return fixed4(_SweepColor.rgb, debugFlowAlpha);
                }
                if (debugMode > 4.5 && debugMode < 5.5)
                {
                    float debugHex = saturate(regularHexAlpha + regularHexLine * (hitHex * 1.25 + hitArc * 0.75));
                    return fixed4(_HexColor.rgb, debugHex);
                }
                if (debugMode > 5.5 && debugMode < 6.5)
                {
                    float debugHexFill = regularHexInterior * strengthVisibility * saturate(maskAlpha * 1.15);
                    return fixed4(float3(0.018, 0.022, 0.024), debugHexFill * 0.35);
                }

                float hexFillDarkenAlpha = hexFillActivation * saturate(maskAlpha * 1.15);
                float alpha = saturate(membrane + edgeGlow + microFlow + noiseAlpha + directionalFlowAlpha + edgeFlowAlpha + panelAlpha + hexFillDarkenAlpha * 1.15 + hexEdgeAccent * 0.42 + pulseAlpha);
                float edgeWeight = saturate(edgeGlow * 2.2 + edge * 0.35);
                float flowWeight = saturate(noiseAlpha * 3.4 + microFlow * 2.2 + directionalFlowAlpha * 9.0 + edgeFlowAlpha * 8.0 + flowNoise * 0.05);
                float hexFillWeight = saturate(hexFillDarkenAlpha * 3.2);
                float hexLineWeight = saturate(hexBaseActivation * 3.4 + regularHexAlpha * 0.42 + hitHex * 0.92 + hitArc * 0.38);
                float goldAccentWeight = saturate(hexEdgeAccent * 5.2);
                float3 baseTint = lerp(float3(0.05, 0.15, 0.17), _ShieldColor.rgb, 0.46);
                float3 idleTint = baseTint;
                idleTint = lerp(idleTint, _HexFillColor.rgb, hexFillWeight);
                idleTint = lerp(idleTint, _SweepColor.rgb, flowWeight);
                idleTint = lerp(idleTint, _EdgeColor.rgb, edgeWeight);
                idleTint = lerp(idleTint, _HexColor.rgb, hexLineWeight);
                idleTint = lerp(idleTint, _HexEdgeAccentColor.rgb, goldAccentWeight);
                float3 ringTint = lerp(_SweepColor.rgb, _ImpactColor.rgb, 0.55);
                float3 pulseTint = idleTint;
                pulseTint = lerp(pulseTint, _HexColor.rgb, saturate(hitHex * 0.9));
                pulseTint = lerp(pulseTint, ringTint, saturate(hitRing * 1.05 + hitArc * 0.65));
                pulseTint = lerp(pulseTint, _ImpactColor.rgb, saturate(hitCore * 1.4));
                float3 finalTint = lerp(idleTint, pulseTint, saturate(pulse * 1.35));
                return fixed4(finalTint, alpha * _ShieldColor.a);
            }
            ENDCG
        }
    }
}
