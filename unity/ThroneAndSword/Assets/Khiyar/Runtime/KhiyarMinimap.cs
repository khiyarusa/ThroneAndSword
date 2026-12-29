// Throne and Sword — Unity client. Minimap / territory map drawn from the
// real world model (terrain heightfield, river, alliance territory ownership,
// cities) so the HUD map and the alliance territory panel agree with the 3D map.

using UnityEngine;

namespace Khiyar
{
    public static class KhiyarMinimap
    {
        static Sprite _cached;

        public static Sprite Build(int width = 220, int height = 160, bool territory = true)
        {
            if (_cached != null) return _cached;
            var world = KhiyarWorld.I;
            var tex = new Texture2D(width, height, TextureFormat.RGBA32, false);
            tex.wrapMode = TextureWrapMode.Clamp;
            tex.filterMode = FilterMode.Bilinear;
            var px = new Color32[width * height];

            for (int y = 0; y < height; y++)
            {
                float z = ((y + 0.5f) / height - 0.5f) * KhiyarWorld.Size;
                for (int x = 0; x < width; x++)
                {
                    float wx = ((x + 0.5f) / width - 0.5f) * KhiyarWorld.Size;
                    float h = world != null ? world.Height(wx, z) : 2f;
                    Color c;
                    if (h < KhiyarWorld.WaterLevel + 0.55f)
                    {
                        c = h < KhiyarWorld.WaterLevel - 0.2f
                            ? new Color(0.16f, 0.36f, 0.52f)
                            : new Color(0.26f, 0.52f, 0.64f);
                    }
                    else if (h > 26f)
                    {
                        c = Color.Lerp(new Color(0.56f, 0.53f, 0.50f), new Color(0.93f, 0.95f, 0.98f), Mathf.InverseLerp(28f, 46f, h));
                    }
                    else if (h > 10f)
                    {
                        c = Color.Lerp(new Color(0.42f, 0.52f, 0.30f), new Color(0.58f, 0.53f, 0.40f), Mathf.InverseLerp(10f, 24f, h));
                    }
                    else
                    {
                        float n = Mathf.PerlinNoise(wx * 0.06f + 12f, z * 0.06f + 5f);
                        c = Color.Lerp(new Color(0.32f, 0.50f, 0.24f), new Color(0.44f, 0.60f, 0.28f), n);
                    }
                    if (territory && world != null && h >= KhiyarWorld.WaterLevel + 0.2f)
                    {
                        int owner = world.TerritoryOwner(wx, z);
                        if (owner >= 0)
                        {
                            Color ac = world.AllianceColor(owner);
                            c = Color.Lerp(c, ac, 0.46f);
                        }
                        else if (owner == KhiyarWorld.RoyalDomain)
                        {
                            c = Color.Lerp(c, new Color(0.95f, 0.80f, 0.38f), 0.30f);
                        }
                    }
                    px[y * width + x] = c;
                }
            }

            // cities: bright dot with the alliance colour core
            if (world != null)
            {
                foreach (var city in world.cities)
                {
                    if (city.kind != "player_city" && city.kind != "royal_city") continue;
                    int cx = Mathf.RoundToInt((city.x / KhiyarWorld.Size + 0.5f) * width);
                    int cy = Mathf.RoundToInt((city.z / KhiyarWorld.Size + 0.5f) * height);
                    Color core = city.kind == "royal_city" ? new Color(1f, 0.92f, 0.62f)
                        : (city.alliance >= 0 ? world.AllianceColor(city.alliance) : new Color(0.9f, 0.9f, 0.9f));
                    Color edge = new Color(0.05f, 0.05f, 0.07f);
                    for (int dy = -3; dy <= 3; dy++)
                    {
                        for (int dx = -3; dx <= 3; dx++)
                        {
                            int x = cx + dx, y = cy + dy;
                            if (x < 0 || y < 0 || x >= width || y >= height) continue;
                            bool inner = Mathf.Abs(dx) <= 1 && Mathf.Abs(dy) <= 1;
                            px[y * width + x] = inner ? core : edge;
                        }
                    }
                }
            }

            tex.SetPixels32(px);
            tex.Apply(false, false);
            _cached = Sprite.Create(tex, new Rect(0, 0, width, height), new Vector2(0.5f, 0.5f), 100f);
            return _cached;
        }

        public static void Reset() { _cached = null; }
    }
}
