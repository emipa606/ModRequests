Shader "Map/CMC_ShuttlePaint_RGBMask"
{
    Properties
    {
        _MainTex ("Paint Source", 2D) = "white" {}
        _PaintMaskTex ("Paint Mask", 2D) = "black" {}
        _PrimaryColor ("Primary Color", Color) = (1, 1, 1, 1)
        _SecondaryColor ("Secondary Color", Color) = (1, 1, 1, 1)
        _AccentColor ("Accent Color", Color) = (1, 1, 1, 1)
        _OverlayAlpha ("Overlay Alpha", Float) = 1
        _PreviewOpaque ("Preview Opaque", Float) = 0
        _PreviewBackgroundColor ("Preview Background Color", Color) = (0.035, 0.04, 0.045, 1)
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

            sampler2D _MainTex;
            sampler2D _PaintMaskTex;
            fixed4 _PrimaryColor;
            fixed4 _SecondaryColor;
            fixed4 _AccentColor;
            float _OverlayAlpha;
            float _PreviewOpaque;
            fixed4 _PreviewBackgroundColor;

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

            fixed4 frag(v2f i) : SV_Target
            {
                fixed4 source = tex2D(_MainTex, i.uv);
                fixed4 mask = saturate(tex2D(_PaintMaskTex, i.uv));

                float maskAmount = saturate(mask.r + mask.g + mask.b);
                if (_PreviewOpaque < 0.5 && (maskAmount <= 0.001 || source.a <= 0.001))
                {
                    return fixed4(0, 0, 0, 0);
                }

                fixed3 weightedPaint =
                    _PrimaryColor.rgb * mask.r +
                    _SecondaryColor.rgb * mask.g +
                    _AccentColor.rgb * mask.b;
                fixed3 paintColor = weightedPaint / max(maskAmount, 0.001);

                float sourceLuma = dot(source.rgb, fixed3(0.299, 0.587, 0.114));
                float shade = lerp(0.55, 1.25, saturate(sourceLuma));
                fixed3 shadedPaint = saturate(paintColor * shade);
                float alpha = saturate(maskAmount * source.a * _OverlayAlpha);

                if (_PreviewOpaque >= 0.5)
                {
                    fixed3 hull = lerp(source.rgb, shadedPaint, saturate(maskAmount * _OverlayAlpha));
                    fixed3 composite = lerp(_PreviewBackgroundColor.rgb, hull, saturate(source.a));
                    return fixed4(composite, 1);
                }

                return fixed4(shadedPaint, alpha);
            }
            ENDCG
        }
    }
}
