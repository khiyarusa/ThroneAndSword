// Throne and Sword — Unity client. Animated river / sea water: two scrolling
// Khiyar water textures, deep tint, sun glints, transparent with soft alpha.
Shader "Khiyar/Water"
{
    Properties
    {
        _Shallow ("Shallow water", 2D) = "white" {}
        _Deep ("Deep water", 2D) = "white" {}
        _Color ("Tint", Color) = (0.25, 0.58, 0.70, 0.86)
        _WaveSpeed ("Scroll speed", Float) = 0.07
        _WaveScale ("World scale", Float) = 0.03
        _Glint ("Glint", Float) = 0.75
    }
    SubShader
    {
        Tags { "Queue" = "Transparent" "RenderType" = "Transparent" "IgnoreProjector" = "True" }
        Blend SrcAlpha OneMinusSrcAlpha
        ZWrite Off
        CGPROGRAM
        #pragma surface surf Lambert alpha:blend noforwardadd
        #pragma target 3.0

        sampler2D _Shallow, _Deep;
        fixed4 _Color;
        float _WaveSpeed, _WaveScale, _Glint;

        struct Input
        {
            float3 worldPos;
        };

        void surf (Input IN, inout SurfaceOutput o)
        {
            float t = _Time.y * _WaveSpeed;
            float2 base = IN.worldPos.xz * _WaveScale;
            fixed4 a = tex2D(_Shallow, base + float2(t, t * 0.62));
            fixed4 b = tex2D(_Shallow, base * 1.73 + float2(-t * 0.71, t * 0.38));
            fixed4 d = tex2D(_Deep, base * 0.57 + float2(t * 0.22, -t * 0.27));
            fixed3 col = lerp(d.rgb * 0.5, a.rgb, 0.58) * _Color.rgb * 1.22;
            col += pow(saturate(a.r * b.r * 2.4), 5) * _Glint;
            o.Albedo = col;
            o.Emission = col * 0.10;
            o.Alpha = _Color.a;
        }
        ENDCG
    }
    FallBack "Transparent/Diffuse"
}
