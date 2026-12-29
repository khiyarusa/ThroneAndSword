// Throne and Sword — Unity client. Splat-blended terrain / city ground shader:
// four Khiyar textures (A grass/lawn, B earth, C rock/stone, D sand/plaza)
// blended by vertex-colour weights (g=A, a=B, r=C, b=D) in world space.
Shader "Khiyar/Terrain"
{
    Properties
    {
        _TexA ("A lawn / grass", 2D) = "white" {}
        _TexB ("B earth / dirt", 2D) = "white" {}
        _TexC ("C rock / stone", 2D) = "white" {}
        _TexD ("D sand / plaza", 2D) = "white" {}
        _Color ("Tint", Color) = (1,1,1,1)
        _Tiling ("World tiling", Float) = 0.06
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" "Queue" = "Geometry-10" }
        LOD 200
        CGPROGRAM
        #pragma surface surf Lambert fullforwardshadows
        #pragma target 3.0

        sampler2D _TexA, _TexB, _TexC, _TexD;
        fixed4 _Color;
        float _Tiling;

        struct Input
        {
            float3 worldPos;
            float4 color : COLOR;
        };

        void surf (Input IN, inout SurfaceOutput o)
        {
            float2 p = IN.worldPos.xz;
            float2 u1 = p * _Tiling;
            float2 u2 = p * (_Tiling * 0.31) + float2(0.37, 0.11);
            fixed4 a = tex2D(_TexA, u1) * 0.62 + tex2D(_TexA, u2) * 0.38;
            fixed4 b = tex2D(_TexB, u1) * 0.62 + tex2D(_TexB, u2) * 0.38;
            fixed4 c = tex2D(_TexC, u1) * 0.62 + tex2D(_TexC, u2) * 0.38;
            fixed4 d = tex2D(_TexD, u1) * 0.62 + tex2D(_TexD, u2) * 0.38;

            fixed4 w = IN.color;
            float total = max(0.0001, w.r + w.g + w.b + w.a);
            fixed4 col = (c * w.r + a * w.g + d * w.b + b * w.a) / total;
            // gentle height-agnostic grain so distant fields do not look flat
            col.rgb *= 0.92 + 0.16 * a.r;
            o.Albedo = col.rgb * _Color.rgb;
            o.Alpha = 1;
        }
        ENDCG
    }
    FallBack "Diffuse"
}
