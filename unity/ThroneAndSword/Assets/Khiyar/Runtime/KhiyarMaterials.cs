// Throne and Sword — Unity client. PBR material library built at runtime from
// Khiyar's original textures (albedo + smoothness/metallic); water, terrain,
// territory and banner use the project's own shaders under Resources/shaders.

using System.Collections.Generic;
using UnityEngine;

namespace Khiyar
{
    public static class KhiyarMaterials
    {
        static readonly Dictionary<string, Material> Cache = new Dictionary<string, Material>();

        public static Texture2D Tex(string name)
        {
            var t = Resources.Load<Texture2D>("tex/" + name);
            if (t == null) t = Resources.Load<Texture2D>("ui/" + name);
            return t;
        }

        static Shader StandardShader()
        {
            Shader s = Shader.Find("Standard");
            if (s == null) s = Shader.Find("Legacy Shaders/Diffuse");
            if (s == null) s = Shader.Find("Sprites/Default");
            return s;
        }

        public static Material Pbr(string texture, Color tint, float smoothness, float metallic, float tiling = 1f)
        {
            var m = new Material(StandardShader());
            if (texture != null)
            {
                var tex = Tex(texture);
                if (tex != null)
                {
                    m.mainTexture = tex;
                    m.mainTextureScale = new Vector2(tiling, tiling);
                }
            }
            m.color = tint;
            if (m.HasProperty("_Glossiness")) m.SetFloat("_Glossiness", smoothness);
            if (m.HasProperty("_Metallic")) m.SetFloat("_Metallic", metallic);
            return m;
        }

        public static Material Emissive(Color baseCol, Color emission, string texture = null)
        {
            var m = Pbr(texture, baseCol, 0.35f, 0f);
            m.EnableKeyword("_EMISSION");
            m.SetColor("_EmissionColor", emission);
            m.globalIlluminationFlags = MaterialGlobalIlluminationFlags.RealtimeEmissive;
            return m;
        }

        static Material Custom(string shaderRes, System.Action<Material> setup)
        {
            Shader s = Resources.Load<Shader>("shaders/" + shaderRes);
            Material m;
            if (s != null) m = new Material(s);
            else
            {
                m = new Material(StandardShader());
                Debug.LogWarning("[Khiyar] custom shader missing: " + shaderRes + " — using Standard fallback");
            }
            setup?.Invoke(m);
            return m;
        }

        /// <summary>Vertex-coloured PBR material for a given tint (key "vc_<rrggbb>").</summary>
        public static Material Vertex(Color color, float smoothness = 0.16f, float metallic = 0f)
        {
            string key = "vc_" + ColorUtility.ToHtmlStringRGB(color) + "_" + Mathf.RoundToInt(smoothness * 100) + "_" + Mathf.RoundToInt(metallic * 100);
            if (Cache.TryGetValue(key, out var cached) && cached != null) return cached;
            var mat = Custom("KhiyarVertex", m2 =>
            {
                if (m2.HasProperty("_Smoothness")) m2.SetFloat("_Smoothness", smoothness);
                if (m2.HasProperty("_Metallic")) m2.SetFloat("_Metallic", metallic);
                m2.enableInstancing = true;
            });
            Cache[key] = mat;
            return mat;
        }

        public static Material Get(string key)
        {
            if (Cache.TryGetValue(key, out var m) && m != null) return m;
            if (key.StartsWith("banner_"))
            {
                m = Banner(KhiyarWorld.ParseHex(key.Substring(7)));
                Cache[key] = m;
                return m;
            }
            if (key.StartsWith("vc_"))
            {
                // "vc_<rrggbb>[_smooth]_<metallic>" — tinted vertex-colour material
                string[] parts = key.Split('_');
                Color c = KhiyarWorld.ParseHex(parts.Length > 1 ? parts[1] : "ffffff");
                float sm = parts.Length > 2 && int.TryParse(parts[2], out int sv) ? sv / 100f : 0.16f;
                float mt = parts.Length > 3 && int.TryParse(parts[3], out int mv) ? mv / 100f : 0f;
                m = Vertex(c, sm, mt);
                Cache[key] = m;
                return m;
            }
            switch (key)
            {
                // --- city stone / plaster family ---------------------------
                case "stone": m = Pbr("terrain_rock", new Color(0.86f, 0.76f, 0.60f), 0.20f, 0.02f); break;
                case "stone_light": m = Pbr("terrain_sand", new Color(0.95f, 0.89f, 0.76f), 0.24f, 0.02f); break;
                case "stone_dark": m = Pbr("city_brick", new Color(0.66f, 0.58f, 0.48f), 0.16f, 0f); break;
                case "brick": m = Pbr("city_brick", new Color(0.86f, 0.60f, 0.45f), 0.14f, 0f); break;
                case "plaster": m = Pbr("city_plaster", new Color(0.96f, 0.91f, 0.80f), 0.16f, 0f); break;
                case "paving": m = Pbr("city_paving", new Color(0.93f, 0.86f, 0.73f), 0.26f, 0f); break;
                case "paving_dark": m = Pbr("city_paving", new Color(0.72f, 0.64f, 0.52f), 0.22f, 0f); break;
                case "road": m = Pbr("road_stone", new Color(0.88f, 0.80f, 0.65f), 0.18f, 0f); break;
                // --- royal turquoise glaze + gold --------------------------
                case "turquoise": m = Pbr("city_plaster", new Color(0.16f, 0.68f, 0.70f), 0.78f, 0.12f); break;
                case "turquoise_dark": m = Pbr("city_plaster", new Color(0.10f, 0.46f, 0.52f), 0.66f, 0.10f); break;
                case "gold": m = Pbr("city_paving", new Color(0.98f, 0.76f, 0.30f), 0.74f, 0.80f); break;
                case "gold_dark": m = Pbr("city_paving", new Color(0.74f, 0.55f, 0.20f), 0.66f, 0.70f); break;
                // --- wood, cloth, roof -------------------------------------
                case "wood": m = Pbr("terrain_earth", new Color(0.46f, 0.30f, 0.18f), 0.12f, 0f); break;
                case "wood_dark": m = Pbr("terrain_earth", new Color(0.30f, 0.19f, 0.12f), 0.10f, 0f); break;
                case "roof_red": m = Pbr("city_brick", new Color(0.66f, 0.32f, 0.24f), 0.16f, 0f); break;
                case "roof_ochre": m = Pbr("city_brick", new Color(0.80f, 0.58f, 0.34f), 0.14f, 0f); break;
                case "cloth_crimson": m = Pbr(null, new Color(0.66f, 0.14f, 0.14f), 0.10f, 0f); break;
                case "cloth_crimson_dark": m = Pbr(null, new Color(0.46f, 0.10f, 0.10f), 0.10f, 0f); break;
                case "cloth_turquoise": m = Pbr(null, new Color(0.12f, 0.52f, 0.60f), 0.10f, 0f); break;
                case "cloth_turquoise_dark": m = Pbr(null, new Color(0.09f, 0.38f, 0.44f), 0.10f, 0f); break;
                case "cloth_gold": m = Pbr(null, new Color(0.86f, 0.68f, 0.26f), 0.12f, 0f); break;
                case "cloth_white": m = Pbr(null, new Color(0.90f, 0.86f, 0.76f), 0.10f, 0f); break;
                case "cloth_blue": m = Pbr(null, new Color(0.18f, 0.34f, 0.62f), 0.10f, 0f); break;
                case "cloth_green": m = Pbr(null, new Color(0.22f, 0.46f, 0.26f), 0.10f, 0f); break;
                case "crates": m = Pbr("terrain_earth", new Color(0.58f, 0.42f, 0.26f), 0.12f, 0f); break;
                case "earth": m = Pbr("terrain_earth", new Color(0.62f, 0.50f, 0.34f), 0.06f, 0f); break;
                case "wheat": m = Pbr("terrain_sand", new Color(0.88f, 0.74f, 0.38f), 0.06f, 0f); break;
                // --- nature -------------------------------------------------
                case "foliage": m = Pbr("terrain_grass_dark", new Color(0.24f, 0.46f, 0.18f), 0.06f, 0f); break;
                case "foliage_dark": m = Pbr("terrain_grass_dark", new Color(0.15f, 0.34f, 0.14f), 0.06f, 0f); break;
                case "palm": m = Pbr("terrain_grass", new Color(0.33f, 0.52f, 0.22f), 0.08f, 0f); break;
                case "trunk": m = Pbr("terrain_earth", new Color(0.32f, 0.24f, 0.15f), 0.08f, 0f); break;
                // --- people / gear -----------------------------------------
                case "skin": m = Pbr(null, new Color(0.74f, 0.58f, 0.44f), 0.12f, 0f); break;
                case "steel": m = Pbr("city_paving", new Color(0.62f, 0.64f, 0.68f), 0.62f, 0.75f); break;
                case "leather": m = Pbr(null, new Color(0.36f, 0.24f, 0.15f), 0.14f, 0f); break;
                case "dark": m = Pbr(null, new Color(0.07f, 0.07f, 0.08f), 0.15f, 0f); break;
                case "glow_warm": m = Emissive(new Color(1f, 0.82f, 0.5f), new Color(1.35f, 0.85f, 0.35f)); break;
                case "glow_lamp": m = Emissive(new Color(1f, 0.88f, 0.6f), new Color(1.6f, 1.05f, 0.45f)); break;
                case "glow_turquoise": m = Emissive(new Color(0.3f, 0.9f, 0.95f), new Color(0.4f, 1.3f, 1.4f)); break;
                // --- custom shaders -----------------------------------------
                case "water":
                    m = Custom("KhiyarWater", mat =>
                    {
                        if (mat.HasProperty("_Shallow")) mat.SetTexture("_Shallow", Tex("water_shallow"));
                        if (mat.HasProperty("_Deep")) mat.SetTexture("_Deep", Tex("water_deep"));
                    });
                    break;
                case "terrain":
                    m = Custom("KhiyarTerrain", mat =>
                    {
                        if (mat.HasProperty("_TexA")) mat.SetTexture("_TexA", Tex("terrain_grass"));
                        if (mat.HasProperty("_TexB")) mat.SetTexture("_TexB", Tex("terrain_earth"));
                        if (mat.HasProperty("_TexC")) mat.SetTexture("_TexC", Tex("terrain_rock"));
                        if (mat.HasProperty("_TexD")) mat.SetTexture("_TexD", Tex("terrain_sand"));
                        if (mat.HasProperty("_Tiling")) mat.SetFloat("_Tiling", 0.045f);
                    });
                    break;
                case "city_ground":
                    m = Custom("KhiyarTerrain", mat =>
                    {
                        if (mat.HasProperty("_TexA")) mat.SetTexture("_TexA", Tex("terrain_grass"));
                        if (mat.HasProperty("_TexB")) mat.SetTexture("_TexB", Tex("terrain_earth"));
                        if (mat.HasProperty("_TexC")) mat.SetTexture("_TexC", Tex("city_paving"));
                        if (mat.HasProperty("_TexD")) mat.SetTexture("_TexD", Tex("terrain_sand"));
                        if (mat.HasProperty("_Tiling")) mat.SetFloat("_Tiling", 0.085f);
                    });
                    break;
                case "vertex":
                    m = Custom("KhiyarVertex", mat =>
                    {
                        if (mat.HasProperty("_Smoothness")) mat.SetFloat("_Smoothness", 0.14f);
                        if (mat.HasProperty("_Metallic")) mat.SetFloat("_Metallic", 0f);
                        mat.enableInstancing = true;      // figures share one mesh + material -> instanced batches
                    });
                    break;
                case "vertex_gloss":
                    m = Custom("KhiyarVertex", mat =>
                    {
                        if (mat.HasProperty("_Smoothness")) mat.SetFloat("_Smoothness", 0.72f);
                        if (mat.HasProperty("_Metallic")) mat.SetFloat("_Metallic", 0.35f);
                        mat.enableInstancing = true;
                    });
                    break;
                case "territory":
                    m = Custom("KhiyarTerritory", mat => { });
                    break;
                case "border":
                    m = Custom("KhiyarBorder", mat => { });
                    break;
                case "banner":
                    m = Custom("KhiyarBanner", mat => { });
                    break;
                default:
                    m = Pbr(null, Color.magenta, 0.2f, 0f);
                    Debug.LogWarning("[Khiyar] unknown material key: " + key);
                    break;
            }
            Cache[key] = m;
            return m;
        }

        /// <summary>Territory fill material tinted with an alliance colour.</summary>
        public static Material Territory(Color color, float alpha)
        {
            string key = "territory_" + ColorUtility.ToHtmlStringRGB(color) + "_" + Mathf.RoundToInt(alpha * 100);
            if (Cache.TryGetValue(key, out var m) && m != null) return m;
            m = Custom("KhiyarTerritory", mat =>
            {
                if (mat.HasProperty("_Color")) mat.SetColor("_Color", new Color(color.r, color.g, color.b, alpha));
                if (mat.HasProperty("_LineColor")) mat.SetColor("_LineColor", new Color(color.r * 1.35f, color.g * 1.35f, color.b * 1.35f, 1f));
            });
            Cache[key] = m;
            return m;
        }

        public static Material Border(Color color)
        {
            string key = "border_" + ColorUtility.ToHtmlStringRGB(color);
            if (Cache.TryGetValue(key, out var m) && m != null) return m;
            m = Custom("KhiyarBorder", mat =>
            {
                if (mat.HasProperty("_Color")) mat.SetColor("_Color", color);
            });
            Cache[key] = m;
            return m;
        }

        public static Material Banner(Color color)
        {
            string key = "banner_" + ColorUtility.ToHtmlStringRGB(color);
            if (Cache.TryGetValue(key, out var m) && m != null) return m;
            m = Custom("KhiyarBanner", mat =>
            {
                if (mat.HasProperty("_Color")) mat.SetColor("_Color", color);
            });
            Cache[key] = m;
            return m;
        }
    }
}
