// Throne and Sword — Unity client. Waving banner cloth: subdivided quads are
// displaced in the vertex shader along the cloth normal with uv.x travelling
// down the fabric from the pole, shaded with a warm key + cool fill term.
Shader "Khiyar/Banner"
{
    Properties
    {
        _Color ("Cloth", Color) = (0.70, 0.16, 0.14, 1)
        _Wave ("Wave amplitude", Float) = 0.22
        _WaveLen ("Wave length", Float) = 3.2
        _Speed ("Speed", Float) = 3.4
    }
    SubShader
    {
        Tags { "Queue" = "AlphaTest" "RenderType" = "TransparentCutout" "IgnoreProjector" = "True" }
        Cull Off
        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            fixed4 _Color;
            float _Wave, _WaveLen, _Speed;

            struct appdata
            {
                float4 vertex : POSITION;
                fixed4 color : COLOR;
                float2 uv : TEXCOORD0;
            };

            struct v2f
            {
                float4 pos : SV_POSITION;
                fixed4 col : COLOR;
                float2 uv : TEXCOORD0;
            };

            v2f vert (appdata v)
            {
                v2f o;
                float3 w = mul(unity_ObjectToWorld, v.vertex).xyz;
                // uv.x runs from the pole (0) to the free edge (1); uv.y is height
                float fromPole = v.uv.x;
                float phase = _Time.y * _Speed + w.y * 0.8 + w.x * 0.35;
                float3 offset = float3(0, 0, 1);
                w += offset * sin(phase + fromPole * _WaveLen) * _Wave * fromPole;
                w.y += cos(phase * 0.7 + fromPole * _WaveLen) * _Wave * 0.25 * fromPole;
                o.pos = mul(UNITY_MATRIX_VP, float4(w, 1));
                float shade = 0.72 + 0.28 * sin(phase + fromPole * _WaveLen + 0.9);
                o.col = fixed4(v.color.rgb, v.color.a);
                o.col.rgb *= shade;
                o.uv = v.uv;
                return o;
            }

            fixed4 frag (v2f i) : SV_Target
            {
                float hem = smoothstep(0.0, 0.06, i.uv.y) * (1.0 - smoothstep(0.94, 1.0, i.uv.y));
                fixed4 c = _Color * i.col;
                c.rgb *= 0.88 + 0.22 * hem;
                c.a = _Color.a;
                return c;
            }
            ENDCG
        }
    }
    FallBack "Diffuse"
}
