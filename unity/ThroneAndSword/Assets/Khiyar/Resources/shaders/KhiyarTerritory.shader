// Throne and Sword — Unity client. Alliance territory ground fill: a
// translucent colour wash conforming to the real terrain, breathing slowly,
// with the frontier cells (vertex alpha = 1) brightening into the border glow.
Shader "Khiyar/Territory"
{
    Properties
    {
        _Color ("Fill", Color) = (0.80, 0.22, 0.20, 0.34)
        _LineColor ("Frontier", Color) = (1.0, 0.45, 0.35, 1)
        _Pulse ("Pulse", Float) = 1.0
    }
    SubShader
    {
        Tags { "Queue" = "Transparent-10" "RenderType" = "Transparent" "IgnoreProjector" = "True" }
        Blend SrcAlpha OneMinusSrcAlpha
        ZWrite Off
        Cull Off
        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            fixed4 _Color, _LineColor;
            float _Pulse;

            struct v2f
            {
                float4 pos : SV_POSITION;
                fixed4 col : COLOR;
                float3 wpos : TEXCOORD0;
            };

            v2f vert (appdata_full v)
            {
                v2f o;
                o.pos = UnityObjectToClipPos(v.vertex);
                o.col = v.color;
                o.wpos = mul(unity_ObjectToWorld, v.vertex).xyz;
                return o;
            }

            fixed4 frag (v2f i) : SV_Target
            {
                float edge = saturate(i.col.a);
                float pulse = 0.80 + 0.20 * sin(_Time.y * _Pulse * 2.1 + i.wpos.x * 0.11 + i.wpos.z * 0.07);
                fixed4 c = _Color;
                c.rgb = lerp(c.rgb, _LineColor.rgb, edge * 0.75);
                c.rgb *= 0.85 + 0.45 * edge;
                c.a = saturate(_Color.a * (0.80 + 1.15 * edge) * pulse);
                return c;
            }
            ENDCG
        }
    }
    FallBack "Transparent/Diffuse"
}
