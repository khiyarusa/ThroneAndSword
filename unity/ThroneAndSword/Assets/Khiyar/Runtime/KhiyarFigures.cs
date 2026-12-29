// Throne and Sword — Unity client. Procedural living figures (citizens,
// guards, archers, commander on horseback, trees, siege engine) and the waving
// banner cloth, all single-mesh vertex-coloured originals built in code.

using System.Collections.Generic;
using UnityEngine;

namespace Khiyar
{
    public static class KhiyarFigures
    {
        static readonly Dictionary<string, Mesh> Cache = new Dictionary<string, Mesh>();

        static readonly Color[] Cloth = {
            new Color(0.66f, 0.16f, 0.15f), new Color(0.13f, 0.52f, 0.58f), new Color(0.82f, 0.64f, 0.26f),
            new Color(0.86f, 0.82f, 0.70f), new Color(0.22f, 0.30f, 0.58f), new Color(0.24f, 0.46f, 0.28f),
            new Color(0.52f, 0.34f, 0.20f), new Color(0.62f, 0.30f, 0.52f),
        };
        static readonly Color[] Skins = {
            new Color(0.80f, 0.64f, 0.49f), new Color(0.68f, 0.52f, 0.38f), new Color(0.54f, 0.40f, 0.28f),
        };
        static readonly Color Steel = new Color(0.66f, 0.69f, 0.74f);
        static readonly Color Wood = new Color(0.38f, 0.25f, 0.15f);
        static readonly Color WoodDark = new Color(0.26f, 0.17f, 0.10f);
        static readonly Color Leather = new Color(0.32f, 0.21f, 0.13f);
        static readonly Color GoldC = new Color(0.88f, 0.70f, 0.30f);

        static Mesh Finish(MeshBuilder b, string name)
        {
            var mesh = new Mesh { name = name };
            if (b.V.Count > 65000) mesh.indexFormat = UnityEngine.Rendering.IndexFormat.UInt32;
            mesh.SetVertices(b.V);
            mesh.SetNormals(b.N);
            mesh.SetUVs(0, b.UV);
            mesh.SetColors(b.C);
            mesh.SetTriangles(b.T, 0);
            mesh.RecalculateBounds();
            return mesh;
        }

        public static GameObject Spawn(Transform parent, Mesh mesh, Vector3 pos, float yawDeg, float scale = 1f,
            bool shadows = true, bool receive = true, string name = null)
        {
            var go = new GameObject(name ?? mesh.name);
            go.transform.SetParent(parent, false);
            go.transform.position = pos;
            go.transform.rotation = Quaternion.Euler(0f, yawDeg, 0f);
            go.transform.localScale = Vector3.one * scale;
            go.AddComponent<MeshFilter>().sharedMesh = mesh;
            var mr = go.AddComponent<MeshRenderer>();
            mr.sharedMaterial = KhiyarMaterials.Get("vertex");
            mr.shadowCastingMode = shadows ? UnityEngine.Rendering.ShadowCastingMode.On : UnityEngine.Rendering.ShadowCastingMode.Off;
            mr.receiveShadows = receive;
            return go;
        }

        public static Color ClothColor(int i) => Cloth[((i % Cloth.Length) + Cloth.Length) % Cloth.Length];

        /// <summary>Append a cached figure mesh into a batch builder (static batching for weak phones).</summary>
        public static void Append(MeshBuilder b, Mesh source, Vector3 pos, float yawDeg, float scale)
        {
            if (source == null) return;
            Vector3[] sv = source.vertices;
            Vector3[] sn = source.normals;
            Vector2[] suv = source.uv;
            Color[] sc = source.colors;
            int[] st = source.triangles;
            int offset = b.V.Count;
            float yaw = yawDeg * Mathf.Deg2Rad;
            float cy = Mathf.Cos(yaw), sy = Mathf.Sin(yaw);
            for (int i = 0; i < sv.Length; i++)
            {
                Vector3 p = sv[i] * scale;
                b.V.Add(new Vector3(pos.x + p.x * cy + p.z * sy, pos.y + p.y, pos.z - p.x * sy + p.z * cy));
                Vector3 n = sn != null && sn.Length > i ? sn[i] : Vector3.up;
                b.N.Add(new Vector3(n.x * cy + n.z * sy, n.y, -n.x * sy + n.z * cy));
                b.UV.Add(suv != null && suv.Length > i ? suv[i] : Vector2.zero);
                b.C.Add(sc != null && sc.Length > i ? sc[i] : Color.white);
            }
            for (int i = 0; i < st.Length; i++) b.T.Add(offset + st[i]);
        }

        /// <summary>Banner cloth grid into a shared builder (world-position waves keep per-flag phase).</summary>
        public static void AppendCloth(MeshBuilder b, Vector3 basePos, float poleHeight, float width, float height, float yawDeg)
        {
            const int cols = 8, rows = 4;
            float top = poleHeight - 0.15f, bottom = top - height;
            float yaw = yawDeg * Mathf.Deg2Rad;
            float cy = Mathf.Cos(yaw), sy = Mathf.Sin(yaw);
            int offset = b.V.Count;
            for (int r = 0; r <= rows; r++)
            {
                float fv = r / (float)rows;
                for (int c = 0; c <= cols; c++)
                {
                    float fu = c / (float)cols;
                    float lx = 0.10f + fu * width, ly = Mathf.Lerp(bottom, top, fv);
                    b.V.Add(new Vector3(basePos.x + lx * cy, basePos.y + ly, basePos.z - lx * sy));
                    b.N.Add(Vector3.forward);
                    b.UV.Add(new Vector2(fu, fv));
                    b.C.Add(Color.white);
                }
            }
            for (int r = 0; r < rows; r++)
            {
                for (int c = 0; c < cols; c++)
                {
                    int i0 = r * (cols + 1) + c, i1 = i0 + 1, i2 = i0 + cols + 1, i3 = i2 + 1;
                    b.T.Add(offset + i0); b.T.Add(offset + i1); b.T.Add(offset + i3);
                    b.T.Add(offset + i0); b.T.Add(offset + i3); b.T.Add(offset + i2);
                }
            }
        }

        /// <summary>Banner pole + gold finial into a shared builder.</summary>
        public static void AppendPole(MeshBuilder b, Vector3 basePos, float poleHeight)
        {
            b.Cylinder(basePos, 0.07f, 0.05f, poleHeight, 6, Wood);
            b.Sphere(basePos + Vector3.up * (poleHeight + 0.06f), 0.12f, 6, 5, GoldC);
            b.Cylinder(basePos + Vector3.up * (poleHeight - 0.02f), 0.16f, 0.16f, 0.08f, 8, GoldC);
        }

        // ------------------------------------------------------------ people
        public static Mesh Person(int variant, bool guard = false, bool archer = false, float height = 1.75f)
        {
            string key = $"person_{variant}_{(guard ? "g" : "")}{(archer ? "a" : "")}_{Mathf.RoundToInt(height * 100)}";
            if (Cache.TryGetValue(key, out var cached)) return cached;
            var b = new MeshBuilder();
            float s = height / 1.75f;
            Color cloth = ClothColor(variant);
            Color cloth2 = Color.Lerp(cloth, Color.black, 0.32f);
            Color trousers = Color.Lerp(new Color(0.24f, 0.22f, 0.20f), cloth, 0.25f);
            Color skin = Skins[variant % Skins.Length];
            // legs
            b.Box(new Vector3(-0.11f * s, 0.36f * s, 0), new Vector3(0.15f * s, 0.72f * s, 0.17f * s), 0, trousers);
            b.Box(new Vector3(0.11f * s, 0.36f * s, 0), new Vector3(0.15f * s, 0.72f * s, 0.17f * s), 0, trousers);
            // robe / tunic
            b.Cylinder(new Vector3(0, 0.66f * s, 0), 0.29f * s, 0.20f * s, 0.68f * s, 8, cloth);
            // belt
            b.Cylinder(new Vector3(0, 0.99f * s, 0), 0.275f * (1f - 0.11f), 0.25f * s, 0.09f * s, 8, guard ? GoldC : Leather, 0.3f, false);
            // arms
            b.Box(new Vector3(-0.30f * s, 1.14f * s, 0), new Vector3(0.12f * s, 0.52f * s, 0.15f * s), 0, cloth2, 0.22f, 8f);
            b.Box(new Vector3(0.30f * s, 1.14f * s, 0), new Vector3(0.12f * s, 0.52f * s, 0.15f * s), 0, cloth2, 0.22f, -8f);
            // head
            b.Sphere(new Vector3(0, 1.50f * s, 0.01f), 0.145f * s, 8, 8, skin);
            // headwear
            int hat = ((variant % 4) + 4) % 4;
            if (guard)
            {
                b.Cylinder(new Vector3(0, 1.55f * s, 0), 0.185f * s, 0.02f, 0.27f * s, 8, Steel);
                b.Cylinder(new Vector3(0, 1.80f * s, 0), 0.035f, 0.0f, 0.16f * s, 5, new Color(0.75f, 0.15f, 0.12f));
            }
            else if (hat == 0)
            {
                b.Cylinder(new Vector3(0, 1.57f * s, 0), 0.18f * s, 0.15f * s, 0.17f * s, 8, cloth2);
            }
            else if (hat == 1)
            {
                b.Cylinder(new Vector3(0, 1.56f * s, 0), 0.17f * s, 0.06f * s, 0.20f * s, 8, cloth2);
            }
            else if (hat == 2)
            {
                b.Sphere(new Vector3(0, 1.56f * s, -0.02f), 0.158f * s, 8, 6, new Color(0.14f, 0.11f, 0.09f));
            }
            else
            {
                b.Sphere(new Vector3(0, 1.54f * s, -0.01f), 0.17f * s, 8, 6, cloth2);
            }
            if (guard)
            {
                // spear + round shield
                b.Cylinder(new Vector3(0.36f * s, 0.02f, 0.10f * s), 0.024f * s, 0.024f * s, 2.1f * s, 5, Wood);
                b.Cylinder(new Vector3(0.36f * s, 2.12f * s, 0.10f * s), 0.055f * s, 0.0f, 0.22f * s, 5, Steel);
                b.CylinderAxis(new Vector3(-0.40f * s, 1.02f * s, 0.10f * s), new Vector3(0.35f, 0, 1f), 0.30f * s, 0.07f * s, 10, new Color(0.10f, 0.46f, 0.52f));
                b.CylinderAxis(new Vector3(-0.42f * s, 1.02f * s, 0.10f * s), new Vector3(0.35f, 0, 1f), 0.11f * s, 0.09f * s, 8, GoldC);
            }
            else if (archer)
            {
                b.Box(new Vector3(-0.32f * s, 1.12f * s, 0.12f * s), new Vector3(0.05f * s, 0.95f * s, 0.07f * s), 0, Wood);
                b.Box(new Vector3(0.20f * s, 1.25f * s, -0.20f * s), new Vector3(0.12f * s, 0.42f * s, 0.10f * s), 0, Leather, 0.22f, -14f);
            }
            var mesh = Finish(b, "PointPerson");
            Cache[key] = mesh;
            return mesh;
        }

        static Color ReturnColor(float r, float g, float b) => new Color(r, g, b, 1f);

        // ------------------------------------------------- commander on horse
        public static Mesh HorseRider(int variant, bool commander = false)
        {
            string key = $"horse_{variant}_{(commander ? "c" : "")}";
            if (Cache.TryGetValue(key, out var cached)) return cached;
            var b = new MeshBuilder();
            Color horse = variant % 3 == 0 ? new Color(0.30f, 0.21f, 0.14f)
                : variant % 3 == 1 ? new Color(0.62f, 0.58f, 0.54f) : new Color(0.20f, 0.14f, 0.10f);
            Color horseDark = Color.Lerp(horse, Color.black, 0.35f);
            Color cape = commander ? new Color(0.62f, 0.14f, 0.16f) : ClothColor(variant + 3);
            Color armour = commander ? GoldC : Steel;
            // body + neck + head
            b.Box(new Vector3(0, 1.18f, 0), new Vector3(0.72f, 0.82f, 1.95f), 0, horse);
            b.Box(new Vector3(0, 1.80f, 0.98f), new Vector3(0.36f, 0.78f, 0.46f), 0, horse, 0.22f, -22f);
            b.Box(new Vector3(0, 2.14f, 1.34f), new Vector3(0.30f, 0.36f, 0.66f), 0, horse, 0.22f, -6f);
            b.Box(new Vector3(-0.13f, 2.44f, 1.16f), new Vector3(0.07f, 0.22f, 0.10f), 0, horseDark);
            b.Box(new Vector3(0.13f, 2.44f, 1.16f), new Vector3(0.07f, 0.22f, 0.10f), 0, horseDark);
            // mane + tail
            b.Box(new Vector3(0, 2.02f, 0.78f), new Vector3(0.12f, 0.72f, 0.20f), 0, horseDark, 0.22f, -24f);
            b.Box(new Vector3(0, 1.16f, -1.06f), new Vector3(0.14f, 0.62f, 0.18f), 0, horseDark, 0.22f, 18f);
            // legs
            for (int i = 0; i < 4; i++)
            {
                float sx = (i % 2 == 0) ? -0.25f : 0.25f;
                float sz = (i < 2) ? 0.68f : -0.66f;
                b.Box(new Vector3(sx, 0.50f, sz), new Vector3(0.18f, 1.0f, 0.20f), 0, i < 2 ? horse : horseDark);
                b.Box(new Vector3(sx, 0.05f, sz), new Vector3(0.21f, 0.12f, 0.24f), 0, new Color(0.10f, 0.09f, 0.08f));
            }
            // saddle blanket + trappings
            b.Box(new Vector3(0, 1.66f, 0.02f), new Vector3(0.82f, 0.16f, 1.0f), 0, cape);
            b.Box(new Vector3(0, 1.60f, 0.02f), new Vector3(0.86f, 0.05f, 1.04f), 0, GoldC);
            // rider legs + torso + arms + head
            b.Box(new Vector3(-0.42f, 1.42f, 0.02f), new Vector3(0.16f, 0.56f, 0.22f), 0, Leather);
            b.Box(new Vector3(0.42f, 1.42f, 0.02f), new Vector3(0.16f, 0.56f, 0.22f), 0, Leather);
            b.Cylinder(new Vector3(0, 1.76f, 0.02f), 0.26f, 0.22f, 0.64f, 8, armour);
            b.Box(new Vector3(-0.33f, 2.02f, 0.14f), new Vector3(0.12f, 0.54f, 0.15f), 0, armour, 0.22f, 24f);
            b.Box(new Vector3(0.33f, 2.02f, 0.14f), new Vector3(0.12f, 0.54f, 0.15f), 0, armour, 0.22f, 24f);
            b.Sphere(new Vector3(0, 2.56f, 0.02f), 0.155f, 8, 8, Skins[variant % Skins.Length]);
            // helmet + plume
            b.Cylinder(new Vector3(0, 2.62f, 0.02f), 0.19f, 0.02f, 0.30f, 8, armour);
            b.Cylinder(new Vector3(0, 2.90f, 0.02f), 0.045f, 0.0f, 0.24f, 5, new Color(0.80f, 0.16f, 0.14f));
            // cape behind
            b.Box(new Vector3(0, 1.94f, -0.32f), new Vector3(0.66f, 0.94f, 0.08f), 0, cape, 0.22f, 12f);
            if (commander)
            {
                // sword at the side + lance with pennant
                b.Box(new Vector3(0.46f, 1.86f, -0.10f), new Vector3(0.07f, 0.95f, 0.10f), 0, Steel, 0.22f, 28f);
                b.Cylinder(new Vector3(0.44f, 1.30f, 0.30f), 0.035f, 0.035f, 2.6f, 5, Wood);
                b.Cylinder(new Vector3(0.44f, 3.90f, 0.30f), 0.07f, 0.0f, 0.28f, 5, Steel);
            }
            var mesh = Finish(b, "HorseRider");
            Cache[key] = mesh;
            return mesh;
        }

        // -------------------------------------------------------------- trees
        public static Mesh Cypress(int seed)
        {
            string key = "cypress_" + seed;
            if (Cache.TryGetValue(key, out var cached)) return cached;
            float h = 6.4f + (seed % 5) * 0.55f;
            var b = new MeshBuilder();
            Color green = Color.Lerp(new Color(0.13f, 0.30f, 0.13f), new Color(0.20f, 0.38f, 0.16f), (seed % 7) / 7f);
            b.Cylinder(new Vector3(0, 0, 0), 0.17f, 0.11f, 1.3f, 6, WoodDark);
            b.Cylinder(new Vector3(0, 0.95f, 0), 1.15f, 0.55f, h * 0.44f, 9, green);
            b.Cylinder(new Vector3(0, 0.95f + h * 0.36f, 0), 0.86f, 0.38f, h * 0.36f, 9, Color.Lerp(green, Color.black, 0.08f));
            b.Cylinder(new Vector3(0, 0.95f + h * 0.64f, 0), 0.50f, 0f, h * 0.30f, 8, green);
            var mesh = Finish(b, "Cypress");
            Cache[key] = mesh;
            return mesh;
        }

        public static Mesh Palm(int seed)
        {
            string key = "palm_" + seed;
            if (Cache.TryGetValue(key, out var cached)) return cached;
            var b = new MeshBuilder();
            float h = 4.2f + (seed % 4) * 0.4f;
            Color trunk = new Color(0.42f, 0.32f, 0.20f);
            Color leaf = Color.Lerp(new Color(0.24f, 0.44f, 0.18f), new Color(0.34f, 0.52f, 0.22f), (seed % 5) / 5f);
            b.Cylinder(new Vector3(0, 0, 0), 0.22f, 0.17f, h * 0.55f, 7, trunk);
            b.Cylinder(new Vector3(0.14f, h * 0.55f, 0.05f), 0.17f, 0.13f, h * 0.45f, 7, trunk);
            Vector3 top = new Vector3(0.20f, h, 0.08f);
            for (int i = 0; i < 7; i++)
            {
                float yaw = i * (360f / 7f) + seed * 13f;
                float a = yaw * Mathf.Deg2Rad;
                Vector3 dir = new Vector3(Mathf.Sin(a), 0, Mathf.Cos(a));
                for (int seg = 0; seg < 2; seg++)
                {
                    float r = 0.9f + seg * 0.95f;
                    float drop = seg == 0 ? 0.20f : 0.95f;
                    Vector3 c = top + dir * r - Vector3.up * drop;
                    b.Box(c, new Vector3(0.42f, 0.07f, 1.05f), yaw, leaf, 0.3f, seg == 0 ? 14f : 34f);
                }
            }
            b.Sphere(top + Vector3.down * 0.1f, 0.30f, 6, 5, new Color(0.36f, 0.28f, 0.16f));
            var mesh = Finish(b, "Palm");
            Cache[key] = mesh;
            return mesh;
        }

        // --------------------------------------------------------- siege engine
        public static Mesh Catapult()
        {
            if (Cache.TryGetValue("catapult", out var cached)) return cached;
            var b = new MeshBuilder();
            // chassis
            b.Box(new Vector3(0, 0.78f, 0), new Vector3(1.25f, 0.22f, 2.5f), 0, Wood);
            b.Box(new Vector3(-0.60f, 0.78f, 0), new Vector3(0.14f, 0.30f, 2.7f), 0, WoodDark);
            b.Box(new Vector3(0.60f, 0.78f, 0), new Vector3(0.14f, 0.30f, 2.7f), 0, WoodDark);
            // wheels
            float[] wz = { -0.95f, 0.95f };
            foreach (float z in wz)
            {
                b.CylinderAxis(new Vector3(-0.72f, 0.56f, z), Vector3.right, 0.56f, 0.20f, 12, WoodDark);
                b.CylinderAxis(new Vector3(0.72f, 0.56f, z), Vector3.right, 0.56f, 0.20f, 12, WoodDark);
                b.CylinderAxis(new Vector3(-0.80f, 0.56f, z), Vector3.right, 0.18f, 0.06f, 8, GoldC);
                b.CylinderAxis(new Vector3(0.80f, 0.56f, z), Vector3.right, 0.18f, 0.06f, 8, GoldC);
            }
            // uprights
            b.Box(new Vector3(-0.48f, 1.55f, 0.30f), new Vector3(0.16f, 1.55f, 0.20f), 0, Wood, 0.22f, 0f);
            b.Box(new Vector3(0.48f, 1.55f, 0.30f), new Vector3(0.16f, 1.55f, 0.20f), 0, Wood, 0.22f, 0f);
            // throwing arm + counterweight + sling cup
            b.Box(new Vector3(0, 2.45f, -0.55f), new Vector3(0.22f, 0.22f, 2.6f), 0, Wood, 0.22f, -34f);
            b.Box(new Vector3(0, 1.92f, -1.72f), new Vector3(0.70f, 0.66f, 0.70f), 0, new Color(0.42f, 0.40f, 0.38f));
            b.Box(new Vector3(0, 2.98f, 0.66f), new Vector3(0.40f, 0.44f, 0.10f), 0, Leather, 0.22f, -34f);
            // side braces
            b.Box(new Vector3(-0.48f, 1.05f, -0.55f), new Vector3(0.12f, 0.12f, 1.7f), 0, WoodDark, 0.22f, 24f);
            b.Box(new Vector3(0.48f, 1.05f, -0.55f), new Vector3(0.12f, 0.12f, 1.7f), 0, WoodDark, 0.22f, 24f);
            var mesh = Finish(b, "Catapult");
            Cache["catapult"] = mesh;
            return mesh;
        }

        // ------------------------------------------------------------- banners
        /// <summary>Waving cloth banner on a pole (Khiyar/Banner shader). Faces -Z before yaw.</summary>
        public static GameObject Banner(Transform parent, Vector3 basePos, float poleHeight, float width, float height,
            Color color, float yawDeg = 0f, bool withPole = true, string name = "Banner")
        {
            var root = new GameObject(name);
            root.transform.SetParent(parent, false);
            root.transform.position = basePos;
            root.transform.rotation = Quaternion.Euler(0f, yawDeg, 0f);

            // cloth: grid 8 x 4, x from pole to free edge, uv.x = u, uv.y = v
            const int cols = 8, rows = 4;
            var v = new List<Vector3>(); var uv = new List<Vector2>(); var col = new List<Color>(); var tris = new List<int>();
            float top = poleHeight - 0.15f, bottom = top - height;
            for (int r = 0; r <= rows; r++)
            {
                float fv = r / (float)rows;
                for (int c = 0; c <= cols; c++)
                {
                    float fu = c / (float)cols;
                    v.Add(new Vector3(0.10f + fu * width, Mathf.Lerp(bottom, top, fv), 0f));
                    uv.Add(new Vector2(fu, fv));
                    col.Add(Color.white);
                }
            }
            for (int r = 0; r < rows; r++)
            {
                for (int c = 0; c < cols; c++)
                {
                    int i0 = r * (cols + 1) + c, i1 = i0 + 1, i2 = i0 + cols + 1, i3 = i2 + 1;
                    tris.Add(i0); tris.Add(i1); tris.Add(i3);
                    tris.Add(i0); tris.Add(i3); tris.Add(i2);
                }
            }
            var clothMesh = new Mesh { name = "BannerCloth" };
            clothMesh.SetVertices(v);
            clothMesh.SetUVs(0, uv);
            clothMesh.SetColors(col);
            clothMesh.SetTriangles(tris, 0);
            clothMesh.RecalculateNormals();
            clothMesh.RecalculateBounds();
            var cloth = new GameObject("cloth");
            cloth.transform.SetParent(root.transform, false);
            cloth.AddComponent<MeshFilter>().sharedMesh = clothMesh;
            var cmr = cloth.AddComponent<MeshRenderer>();
            cmr.sharedMaterial = KhiyarMaterials.Banner(color);
            cmr.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;

            if (withPole)
            {
                var pb = new MeshBuilder();
                pb.Cylinder(Vector3.zero, 0.07f, 0.05f, poleHeight, 6, Wood);
                pb.Sphere(new Vector3(0, poleHeight + 0.06f, 0), 0.12f, 6, 5, GoldC);
                pb.Cylinder(new Vector3(0, poleHeight - 0.02f, 0), 0.16f, 0.16f, 0.08f, 8, GoldC);
                var poleMesh = Finish(pb, "BannerPole");
                var pole = new GameObject("pole");
                pole.transform.SetParent(root.transform, false);
                pole.AddComponent<MeshFilter>().sharedMesh = poleMesh;
                var pmr = pole.AddComponent<MeshRenderer>();
                pmr.sharedMaterial = KhiyarMaterials.Get("vertex");
            }
            return root;
        }
    }
}
