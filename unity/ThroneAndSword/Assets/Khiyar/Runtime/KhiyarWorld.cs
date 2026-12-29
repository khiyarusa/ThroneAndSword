// Throne and Sword — Unity client. Real 3D world model: data (cities,
// alliances, roads, river, marches loaded from the bundled world.json), the
// procedural heightfield the map terrain is built from, and the alliance
// territory rules (who owns a ground cell and who may march through it).

using System.Collections.Generic;
using UnityEngine;

namespace Khiyar
{
    public class KhiyarCityInfo
    {
        public int id;
        public string kind;      // royal_city, player_city, barbarian_camp, merchant_village
        public float x, z;
        public int level;
        public int alliance;     // -1 neutral, -2 barbarian, else alliance id
        public string nameEn, nameFa, tagEn, tagFa;

        public string Name => KhiyarLocale.Rtl ? nameFa : nameEn;
        public string Tag => KhiyarLocale.Rtl ? tagFa : tagEn;
    }

    public class KhiyarAllianceInfo
    {
        public int id;
        public string en, fa;
        public Color color;
    }

    public class KhiyarMarchInfo
    {
        public int id;
        public int alliance;
        public int commander;
        public int road;
        public float from = 0.2f, to = 0.7f;
        public int infantry = 18, archer = 9, cavalry = 6, siege = 1;
    }

    public class KhiyarFieldInfo
    {
        public string kind;
        public float x, z;
        public int level;
    }

    public class KhiyarWorld
    {
        public static KhiyarWorld I;

        public const float Size = 300f;          // world spans -150..150 on x and z
        public const float WaterLevel = 0.35f;
        public const int PlayerAlliance = 2;     // Sun Shield — the player's banner
        public const int RoyalDomain = -3;

        public float territoryRadius = 46f;
        public float territoryCell = 5f;

        public List<KhiyarCityInfo> cities = new List<KhiyarCityInfo>();
        public List<KhiyarAllianceInfo> alliances = new List<KhiyarAllianceInfo>();
        public List<KhiyarFieldInfo> fields = new List<KhiyarFieldInfo>();
        public List<List<Vector2>> roads = new List<List<Vector2>>();
        public List<Vector2> river = new List<Vector2>();
        public List<KhiyarMarchInfo> marches = new List<KhiyarMarchInfo>();

        float[] _cityPlateau;

        public static void Load()
        {
            var w = new KhiyarWorld();
            var asset = Resources.Load<TextAsset>("world/world");
            if (asset == null)
            {
                Debug.LogWarning("[Khiyar] world.json missing — using an empty world");
                I = w;
                w.Prepare();
                return;
            }
            var root = MiniJson.Obj(MiniJson.Parse(asset.text));
            w.territoryRadius = (float)MiniJson.Num(root, "territory_radius", 46);
            w.territoryCell = (float)MiniJson.Num(root, "territory_cell", 5);

            foreach (object o in MiniJson.Arr(root.ContainsKey("alliances") ? root["alliances"] : null))
            {
                var d = MiniJson.Obj(o);
                var a = new KhiyarAllianceInfo
                {
                    id = MiniJson.Int(d, "id"),
                    en = MiniJson.Str(d, "en"),
                    fa = MiniJson.Str(d, "fa"),
                    color = ParseHex(MiniJson.Str(d, "color", "#cccccc")),
                };
                w.alliances.Add(a);
            }
            foreach (object o in MiniJson.Arr(root.ContainsKey("cities") ? root["cities"] : null))
            {
                var d = MiniJson.Obj(o);
                w.cities.Add(new KhiyarCityInfo
                {
                    id = MiniJson.Int(d, "id"),
                    kind = MiniJson.Str(d, "kind"),
                    x = (float)MiniJson.Num(d, "x"),
                    z = (float)MiniJson.Num(d, "z"),
                    level = MiniJson.Int(d, "level", 1),
                    alliance = MiniJson.Int(d, "alliance", -1),
                    nameEn = MiniJson.Str(d, "name_en"),
                    nameFa = MiniJson.Str(d, "name_fa"),
                    tagEn = MiniJson.Str(d, "tag_en"),
                    tagFa = MiniJson.Str(d, "tag_fa"),
                });
            }
            foreach (object o in MiniJson.Arr(root.ContainsKey("fields") ? root["fields"] : null))
            {
                var d = MiniJson.Obj(o);
                w.fields.Add(new KhiyarFieldInfo
                {
                    kind = MiniJson.Str(d, "kind"),
                    x = (float)MiniJson.Num(d, "x"),
                    z = (float)MiniJson.Num(d, "z"),
                    level = MiniJson.Int(d, "level", 1),
                });
            }
            foreach (object o in MiniJson.Arr(root.ContainsKey("roads") ? root["roads"] : null))
            {
                var pts = new List<Vector2>();
                foreach (object p in MiniJson.Arr(o))
                {
                    var arr = MiniJson.Arr(p);
                    if (arr.Count >= 2) pts.Add(new Vector2((float)ToDouble(arr[0]), (float)ToDouble(arr[1])));
                }
                w.roads.Add(pts);
            }
            foreach (object p in MiniJson.Arr(root.ContainsKey("river") ? root["river"] : null))
            {
                var arr = MiniJson.Arr(p);
                if (arr.Count >= 2) w.river.Add(new Vector2((float)ToDouble(arr[0]), (float)ToDouble(arr[1])));
            }
            foreach (object o in MiniJson.Arr(root.ContainsKey("marches") ? root["marches"] : null))
            {
                var d = MiniJson.Obj(o);
                var troops = MiniJson.Obj(d.ContainsKey("troops") ? d["troops"] : null);
                w.marches.Add(new KhiyarMarchInfo
                {
                    id = MiniJson.Int(d, "id"),
                    alliance = MiniJson.Int(d, "alliance"),
                    commander = MiniJson.Int(d, "commander", 1),
                    road = MiniJson.Int(d, "road"),
                    from = (float)MiniJson.Num(d, "from", 0.2),
                    to = (float)MiniJson.Num(d, "to", 0.7),
                    infantry = MiniJson.Int(troops, "infantry", 18),
                    archer = MiniJson.Int(troops, "archer", 9),
                    cavalry = MiniJson.Int(troops, "cavalry", 6),
                    siege = MiniJson.Int(troops, "siege", 1),
                });
            }
            I = w;
            w.Prepare();
        }

        static double ToDouble(object o) => o is double d ? d : 0.0;

        public static Color ParseHex(string hex)
        {
            hex = (hex ?? "").TrimStart('#');
            if (hex.Length < 6) return Color.white;
            int r = System.Convert.ToInt32(hex.Substring(0, 2), 16);
            int g = System.Convert.ToInt32(hex.Substring(2, 2), 16);
            int b = System.Convert.ToInt32(hex.Substring(4, 2), 16);
            return new Color(r / 255f, g / 255f, b / 255f, 1f);
        }

        public void Prepare()
        {
            _cityPlateau = new float[cities.Count];
            for (int i = 0; i < cities.Count; i++)
            {
                _cityPlateau[i] = Mathf.Max(NaturalHeight(cities[i].x, cities[i].z), WaterLevel + 1.4f);
            }
        }

        public Color AllianceColor(int allianceId)
        {
            foreach (var a in alliances)
                if (a.id == allianceId) return a.color;
            if (allianceId == RoyalDomain) return new Color(0.90f, 0.74f, 0.30f);
            return new Color(0.85f, 0.85f, 0.85f);
        }

        public string AllianceName(int allianceId)
        {
            foreach (var a in alliances)
                if (a.id == allianceId) return KhiyarLocale.Rtl ? a.fa : a.en;
            return "";
        }

        /// <summary>HLSL-style smoothstep(edge0, edge1, x): 0 at edge0, 1 at edge1 (edges may be reversed).</summary>
        public static float Smooth(float edge0, float edge1, float x)
        {
            float t = Mathf.Clamp01((x - edge0) / (edge1 - edge0));
            return t * t * (3f - 2f * t);
        }

        // ---- terrain -------------------------------------------------------
        static float Hash(int x, int y)
        {
            unchecked
            {
                uint h = (uint)(x * 374761393 + y * 668265263);
                h = (h ^ (h >> 13)) * 1274126177u;
                h ^= h >> 16;
                return (h & 0xffff) / 65535f;
            }
        }

        static float ValueNoise(float x, float z)
        {
            int xi = Mathf.FloorToInt(x), zi = Mathf.FloorToInt(z);
            float fx = x - xi, fz = z - zi;
            fx = fx * fx * (3f - 2f * fx);
            fz = fz * fz * (3f - 2f * fz);
            float a = Hash(xi, zi), b = Hash(xi + 1, zi), c = Hash(xi, zi + 1), d = Hash(xi + 1, zi + 1);
            return Mathf.Lerp(Mathf.Lerp(a, b, fx), Mathf.Lerp(c, d, fx), fz);
        }

        static float Fbm(float x, float z, int oct)
        {
            float sum = 0f, amp = 0.5f, norm = 0f;
            for (int i = 0; i < oct; i++)
            {
                sum += ValueNoise(x, z) * amp;
                norm += amp;
                x *= 2.03f;
                z *= 2.03f;
                amp *= 0.5f;
            }
            return norm > 0f ? sum / norm : 0f;
        }

        public static float DistanceToPolyline(List<Vector2> pts, float x, float z)
        {
            if (pts == null || pts.Count == 0) return 999f;
            float best = 999f;
            for (int i = 0; i + 1 < pts.Count; i++)
            {
                Vector2 a = pts[i], b = pts[i + 1];
                float abx = b.x - a.x, abz = b.y - a.y;
                float len2 = abx * abx + abz * abz;
                float t = len2 > 1e-5f ? Mathf.Clamp01(((x - a.x) * abx + (z - a.y) * abz) / len2) : 0f;
                float px = a.x + abx * t, pz = a.y + abz * t;
                float d = Mathf.Sqrt((x - px) * (x - px) + (z - pz) * (z - pz));
                if (d < best) best = d;
            }
            return best;
        }

        /// <summary>Height before city plateaus are stamped in.</summary>
        public float NaturalHeight(float x, float z)
        {
            float h = Fbm(x * 0.012f + 11.3f, z * 0.012f + 7.7f, 4) * 6.5f;
            // mountain ring along the map edge (RoK-style border range)
            float edge = Mathf.Max(Mathf.Abs(x), Mathf.Abs(z)) / 150f;
            float m = Smooth(0.62f, 1.0f, edge);
            h += m * (20f + 42f * Fbm(x * 0.028f + 31.1f, z * 0.028f + 17.9f, 3));
            // river valley: flatten and cut a channel
            float d = DistanceToPolyline(river, x, z);
            float carve = Smooth(17f, 2.2f, d);
            if (carve > 0.001f)
            {
                float valley = Mathf.Min(h, 1.9f);
                h = Mathf.Lerp(h, valley, carve);
                h -= carve * (1.5f + 1.3f * Smooth(8f, 0f, d));
            }
            return h;
        }

        /// <summary>Final terrain height used by terrain, roads, territory and placement.</summary>
        public float Height(float x, float z)
        {
            float h = NaturalHeight(x, z);
            for (int i = 0; i < cities.Count; i++)
            {
                if (cities[i].alliance == -2) continue;
                float dx = cities[i].x - x, dz = cities[i].z - z;
                float dist = Mathf.Sqrt(dx * dx + dz * dz);
                if (dist < 18f)
                {
                    float t = Smooth(18f, 9f, dist);
                    h = Mathf.Lerp(h, _cityPlateau[i], t);
                }
            }
            return h;
        }

        public Vector3 OnGround(float x, float z, float lift = 0f)
        {
            return new Vector3(x, Height(x, z) + lift, z);
        }

        // ---- territory -----------------------------------------------------
        public static int OwnerOf(List<KhiyarCityInfo> cities, float radius, float x, float z)
        {
            int owner = -1;
            float best = radius;
            for (int i = 0; i < cities.Count; i++)
            {
                var c = cities[i];
                if (c.alliance < 0) continue;
                float dx = c.x - x, dz = c.z - z;
                float d = Mathf.Sqrt(dx * dx + dz * dz);
                if (d < best)
                {
                    best = d;
                    owner = c.alliance;
                }
            }
            return owner;
        }

        /// <summary>Territory owner of a ground cell: alliance id, RoyalDomain, or -1 neutral.</summary>
        public int TerritoryOwner(float x, float z)
        {
            if (Mathf.Abs(x) < 26f && Mathf.Abs(z) < 26f) return RoyalDomain;
            return OwnerOf(cities, territoryRadius, x, z);
        }

        /// <summary>Territory rule: a march of <paramref name="alliance"/> may enter this cell.</summary>
        public bool CanEnter(int alliance, float x, float z)
        {
            int owner = TerritoryOwner(x, z);
            return owner < 0 || owner == alliance;
        }

        /// <summary>True when the cell is ground held by another alliance (hostile border).</summary>
        public bool IsForeign(int alliance, float x, float z)
        {
            int owner = TerritoryOwner(x, z);
            return owner >= 0 && owner != alliance;
        }

        // ---- splines -------------------------------------------------------
        public static Vector2 PointOnPolyline(List<Vector2> pts, float t)
        {
            if (pts == null || pts.Count == 0) return Vector2.zero;
            if (pts.Count == 1) return pts[0];
            float total = 0f;
            for (int i = 0; i + 1 < pts.Count; i++) total += Vector2.Distance(pts[i], pts[i + 1]);
            float target = Mathf.Clamp01(t) * total;
            for (int i = 0; i + 1 < pts.Count; i++)
            {
                float seg = Vector2.Distance(pts[i], pts[i + 1]);
                if (target <= seg || i + 2 == pts.Count)
                {
                    float k = seg > 1e-4f ? Mathf.Clamp01(target / seg) : 0f;
                    return Vector2.Lerp(pts[i], pts[i + 1], k);
                }
                target -= seg;
            }
            return pts[pts.Count - 1];
        }

        public static Vector2 TangentOnPolyline(List<Vector2> pts, float t)
        {
            Vector2 a = PointOnPolyline(pts, Mathf.Clamp01(t - 0.02f));
            Vector2 b = PointOnPolyline(pts, Mathf.Clamp01(t + 0.02f));
            Vector2 d = b - a;
            return d.sqrMagnitude > 1e-6f ? d.normalized : Vector2.up;
        }
    }
}
