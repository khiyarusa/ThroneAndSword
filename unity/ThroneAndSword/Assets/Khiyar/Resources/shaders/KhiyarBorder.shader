// Throne and Sword — Unity client. Alliance border line + selection ring glow:
// additive unlit ribbon, colour pulse, soft falloff across the ribbon width
// (uv.y 0..1) and a travelling highlight along the border (uv.x).
Shader "Khiyar/Border"
{
    Properties
    {
        _Color ("Color", Color) = (1.0, 0.42, 0.32, 1)
        _Intensity ("Intensity", Float) = 1.55
        _Flow ("Flow speed", Float) = 0.35
    }
    SubShader
    {
        Tags { "Queue" = "Transparent+5" "RenderType" = "Transparent" "IgnoreProjector" = "True" }
        Blend SrcAlpha One
        ZWrite Off
        Cull Off
        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            fixed4 _Color;
            float _Intensity, _Flow;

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
                float3 wpos : TEXCOORD1;
            };

            v2f vert (appdata v)
            {
                v2f o;
                o.pos = UnityObjectToClipPos(v.vertex);
                o.col = v.color;
                o.uv = v.uv;
                o.wpos = mul(unity_ObjectToWorld, v.vertex).xyz;
                return o;
            }

            fixed4 frag (v2f i) : SV_Target
            {
                float across = sin(saturate(i.uv.y) * 3.14159);
                float pulse = 0.78 + 0.22 * sin(_Time.y * 2.4 + i.wpos.x * 0.15 + i.wpos.z * 0.12);
                float flow = 0.75 + 0.25 * sin(i.uv.x * 1.7 - _Time.y * _Flow * 6.0);
                fixed4 c = _Color;
                c.rgb *= _Intensity * pulse * flow * i.col.rgb;
                c.a = saturate(_Color.a * across * i.col.a * (0.75 + 0.35 * pulse));
                return c;
            }
            ENDCG
        }
    }
    FallBack "Transparent/Diffuse"
}
