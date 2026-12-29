// Throne and Sword — Unity client. Real 3D world map: heightfield terrain with
// mountains, a carved river with animated water, roads, walled cities with
// alliance crests and billboard nameplates, alliance territory painted as a real
// ground area (translucent wash + glowing frontier ribbon), resource fields and
// forests, and ordered march columns (commander at the front, ranked troops and
// siege engine behind by arm) walking the road splines inside the territory rule.

using System.Collections.Generic;
using UnityEngine;

namespace Khiyar
{
    public class KhiyarWorldMapStage : MonoBehaviour
    {
        public Transform StageRoot;
        public Camera StageCamera;
        public Light Sun;
        readonly List<KhiyarMarchColumn> _marches = new List<KhiyarMarchColumn>();
        public System.Action<KhiyarCityInfo> OnCitySelected;
        public Transform ServerMarchRoot { get; private set; }
        public Transform BattleRoot { get; private set; }
        KhiyarCityTags _tags;
        GameObject _selectionRing;

        /// <summary>Map-tile coordinates (40x40, as the server stores them) to world space.</summary>
        public Vector3 TileToWorld(float tileX, float tileY)
        {
            return new Vector3((tileX - 20f) * 7.5f, 0f, (tileY - 20f) * 7.5f);
        }
        Vector3 _camTarget = new Vector3(0f, 4f, 14f);
        float _camDistance = 236f;
        float _camAzimuth = 6f;
        float _camElevation = 32f;
        KhiyarWorld _world;

        public int MarchCount => _marches.Count;

        public static KhiyarWorldMapStage Build(Transform parent)
        {
            var go = new GameObject("WorldMapStage");
            go.transform.SetParent(parent, false);
            var stage = go.AddComponent<KhiyarWorldMapStage>();
            stage.StageRoot = go.transform;
            stage._world = KhiyarWorld.I;
            stage.BuildStage();
            return stage;
        }

        void BuildStage()
        {
            ServerMarchRoot = new GameObject("ServerMarches").transform;
            ServerMarchRoot.SetParent(StageRoot, false);
            BattleRoot = new GameObject("ServerBattles").transform;
            BattleRoot.SetParent(StageRoot, false);
            BuildTerrain();
            BuildWater();
            BuildRoads();
            BuildTerritory();
            BuildCities();
            BuildFieldsAndForests();
            BuildMarches();
            SetupCameraAndLight();
            _tags = KhiyarCityTags.Attach(gameObject, StageRoot, StageCamera);
            BuildSelectionRing();
        }

        public float HeightAt(float x, float z) => _world != null ? _world.Height(x, z) : 0f;

        void BuildSelectionRing()
        {
            var b = new MeshBuilder();
            int seg = 32;
            for (int i = 0; i < seg; i++)
            {
                float a0 = (i / (float)seg) * Mathf.PI * 2f, a1 = ((i + 1) / (float)seg) * Mathf.PI * 2f;
                Vector3 p0 = new Vector3(Mathf.Cos(a0), 0f, Mathf.Sin(a0)) * 5.2f;
                Vector3 p1 = new Vector3(Mathf.Cos(a1), 0f, Mathf.Sin(a1)) * 5.2f;
                Vector3 tangent = (p1 - p0).normalized;
                Vector3 up = new Vector3(-tangent.z, 0f, tangent.x);
                b.QuadCS((p0 + p1) * 0.5f, tangent, up, Vector3.Distance(p0, p1) * 0.5f, 0.7f, 0.6f, 1f, Color.white);
            }
            var mesh = new Mesh { name = "CitySelectionRing" };
            mesh.SetVertices(b.V); mesh.SetNormals(b.N); mesh.SetUVs(0, b.UV); mesh.SetColors(b.C); mesh.SetTriangles(b.T, 0);
            mesh.RecalculateBounds();
            _selectionRing = new GameObject("CitySelectionRing");
            _selectionRing.transform.SetParent(StageRoot, false);
            _selectionRing.AddComponent<MeshFilter>().sharedMesh = mesh;
            var mr = _selectionRing.AddComponent<MeshRenderer>();
            mr.sharedMaterial = KhiyarMaterials.Border(new Color(1f, 0.86f, 0.45f));
            mr.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
            _selectionRing.SetActive(false);
        }

        public void ShowSelection(Vector3 groundPos)
        {
            if (_selectionRing == null) return;
            _selectionRing.SetActive(true);
            _selectionRing.transform.position = groundPos + Vector3.up * 0.5f;
        }

        void HandlePicking()
        {
            if (StageCamera == null || OnCitySelected == null || _world == null) return;
            if (!Input.GetMouseButtonDown(0)) return;
            if (UnityEngine.EventSystems.EventSystem.current != null && UnityEngine.EventSystems.EventSystem.current.IsPointerOverGameObject()) return;
            Vector3 mouse = Input.mousePosition;
            KhiyarCityInfo best = null;
            float bestPx = 70f;
            foreach (var city in _world.cities)
            {
                if (city.kind != "barbarian_camp" && city.kind != "player_city" && city.kind != "royal_city") continue;
                Vector3 wp = new Vector3(city.x, _world.Height(city.x, city.z) + 2f, city.z);
                Vector3 sp = StageCamera.WorldToScreenPoint(wp);
                if (sp.z <= 0f) continue;
                float d = Vector2.Distance(new Vector2(mouse.x, mouse.y), new Vector2(sp.x, sp.y));
                if (d < bestPx) { bestPx = d; best = city; }
            }
            if (best != null) OnCitySelected(best);
        }

        // ------------------------------------------------------------ helpers
        static void GroundQuad(MeshBuilder b, Vector3 p00, Vector3 p10, Vector3 p11, Vector3 p01, Color col, float uScale = 0.06f)
        {
            Vector3 n = Vector3.Cross(p10 - p00, p11 - p00).normalized;
            if (n.y < 0f) n = -n;
            int i = b.V.Count;
            b.V.Add(p00); b.V.Add(p10); b.V.Add(p11); b.V.Add(p01);
            b.N.Add(n); b.N.Add(n); b.N.Add(n); b.N.Add(n);
            float w = Vector3.Distance(p00, p10) * uScale, h = Vector3.Distance(p00, p01) * uScale;
            b.UV.Add(new Vector2(0, 0)); b.UV.Add(new Vector2(w, 0)); b.UV.Add(new Vector2(w, h)); b.UV.Add(new Vector2(0, h));
            b.C.Add(col); b.C.Add(col); b.C.Add(col); b.C.Add(col);
            b.T.Add(i); b.T.Add(i + 2); b.T.Add(i + 1);
            b.T.Add(i); b.T.Add(i + 3); b.T.Add(i + 2);
        }

        /// <summary>Horizontal ribbon hugging the terrain (roads, rivers, borders).</summary>
        static void GroundRibbon(MeshBuilder b, List<Vector3> pts, float halfWidth, Color col, float uvScale = 0.08f)
        {
            for (int i = 0; i + 1 < pts.Count; i++)
            {
                Vector3 a = pts[i], c = pts[i + 1];
                Vector3 t = c - a; t.y = 0f;
                float len = t.magnitude;
                if (len < 0.01f) continue;
                t /= len;
                Vector3 perp = new Vector3(-t.z, 0f, t.x) * halfWidth;
                Vector3 aR = a + perp, aL = a - perp, cR = c + perp, cL = c - perp;
                GroundQuad(b, aR, aL, cL, cR, col, uvScale);
            }
        }

        /// <summary>Glowing border ribbon: uv.x runs along the border, uv.y across (0..1).</summary>
        static void BorderSegment(MeshBuilder b, Vector3 a, Vector3 c, float halfWidth, float uStart)
        {
            Vector3 t = c - a; t.y = 0f;
            float len = t.magnitude;
            if (len < 0.01f) return;
            t /= len;
            Vector3 perp = new Vector3(-t.z, 0f, t.x) * halfWidth;
            Vector3 aR = a + perp, aL = a - perp, cR = c + perp, cL = c - perp;
            Vector3 n = Vector3.up;
            int i = b.V.Count;
            b.V.Add(aR); b.V.Add(aL); b.V.Add(cL); b.V.Add(cR);
            b.N.Add(n); b.N.Add(n); b.N.Add(n); b.N.Add(n);
            b.UV.Add(new Vector2(uStart, 0f)); b.UV.Add(new Vector2(uStart, 1f));
            b.UV.Add(new Vector2(uStart + len * 0.12f, 1f)); b.UV.Add(new Vector2(uStart + len * 0.12f, 0f));
            b.C.Add(Color.white); b.C.Add(Color.white); b.C.Add(Color.white); b.C.Add(Color.white);
            b.T.Add(i); b.T.Add(i + 2); b.T.Add(i + 1);
            b.T.Add(i); b.T.Add(i + 3); b.T.Add(i + 2);
        }

        static List<Vector2> Smooth(List<Vector2> pts, int sub)
        {
            if (pts == null || pts.Count < 2) return pts;
            var output = new List<Vector2>();
            for (int i = 0; i + 1 < pts.Count; i++)
            {
                Vector2 p0 = pts[Mathf.Max(0, i - 1)], p1 = pts[i], p2 = pts[i + 1], p3 = pts[Mathf.Min(pts.Count - 1, i + 2)];
                for (int k = 0; k < sub; k++)
                {
                    float t = k / (float)sub;
                    float t2 = t * t, t3 = t2 * t;
                    Vector2 p = 0.5f * ((2f * p1) + (-p0 + p2) * t + (2f * p0 - 5f * p1 + 4f * p2 - p3) * t2 + (-p0 + 3f * p1 - 3f * p2 + p3) * t3);
                    output.Add(p);
                }
            }
            output.Add(pts[pts.Count - 1]);
            return output;
        }

        // ------------------------------------------------------------ terrain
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

        static float Noise(float x, float z)
        {
            int xi = Mathf.FloorToInt(x), zi = Mathf.FloorToInt(z);
            float fx = x - xi, fz = z - zi;
            fx = fx * fx * (3f - 2f * fx);
            fz = fz * fz * (3f - 2f * fz);
            return Mathf.Lerp(Mathf.Lerp(Hash(xi, zi), Hash(xi + 1, zi), fx), Mathf.Lerp(Hash(xi, zi + 1), Hash(xi + 1, zi + 1), fx), fz);
        }

        static float Fbm(float x, float z)
        {
            float s = 0f, amp = 0.5f, norm = 0f;
            for (int i = 0; i < 3; i++) { s += Noise(x, z) * amp; norm += amp; x *= 2.03f; z *= 2.03f; amp *= 0.5f; }
            return s / norm;
        }

        Color TerrainWeights(float x, float z, float h)
        {
            float slope = Mathf.Abs(_world.Height(x + 2f, z) - _world.Height(x - 2f, z)) + Mathf.Abs(_world.Height(x, z + 2f) - _world.Height(x, z - 2f));
            if (h < KhiyarWorld.WaterLevel + 0.75f) return new Color(0.05f, 0.04f, 0.62f, 0.32f);
            if (h > 28f) return new Color(0.88f, 0.0f, 0.12f, 0.04f);
            if (slope > 1.5f) return new Color(0.70f, 0.05f, 0.22f, 0.10f);
            float n = Fbm(x * 0.028f + 1.3f, z * 0.028f + 5.9f);
            return new Color(0.05f, 0.58f + 0.26f * n, 0.08f, 0.16f + 0.20f * (1f - n));
        }

        void BuildTerrain()
        {
            var b = new MeshBuilder();
            int n = 96;
            float span = KhiyarWorld.Size, step = span / n, half = span * 0.5f;
            for (int iz = 0; iz < n; iz++)
            {
                for (int ix = 0; ix < n; ix++)
                {
                    float x0 = -half + ix * step, z0 = -half + iz * step;
                    float x1 = x0 + step, z1 = z0 + step;
                    Vector3 p00 = _world.OnGround(x0, z0), p10 = _world.OnGround(x1, z0), p11 = _world.OnGround(x1, z1), p01 = _world.OnGround(x0, z1);
                    Color w00 = TerrainWeights(x0, z0, p00.y), w10 = TerrainWeights(x1, z0, p10.y), w11 = TerrainWeights(x1, z1, p11.y), w01 = TerrainWeights(x0, z1, p01.y);
                    Vector3 nrm = Vector3.Cross(p10 - p00, p11 - p00).normalized;
                    if (nrm.y < 0f) nrm = -nrm;
                    int i = b.V.Count;
                    b.V.Add(p00); b.V.Add(p10); b.V.Add(p11); b.V.Add(p01);
                    b.N.Add(nrm); b.N.Add(nrm); b.N.Add(nrm); b.N.Add(nrm);
                    b.UV.Add(new Vector2(0, 0)); b.UV.Add(new Vector2(1, 0)); b.UV.Add(new Vector2(1, 1)); b.UV.Add(new Vector2(0, 1));
                    b.C.Add(w00); b.C.Add(w10); b.C.Add(w11); b.C.Add(w01);
                    b.T.Add(i); b.T.Add(i + 2); b.T.Add(i + 1);
                    b.T.Add(i); b.T.Add(i + 3); b.T.Add(i + 2);
                }
            }
            var mesh = new Mesh { name = "WorldTerrain" };
            if (b.V.Count > 65000) mesh.indexFormat = UnityEngine.Rendering.IndexFormat.UInt32;
            mesh.SetVertices(b.V); mesh.SetNormals(b.N); mesh.SetUVs(0, b.UV); mesh.SetColors(b.C); mesh.SetTriangles(b.T, 0);
            mesh.RecalculateBounds();
            var go = new GameObject("Terrain");
            go.transform.SetParent(StageRoot, false);
            go.AddComponent<MeshFilter>().sharedMesh = mesh;
            var mr = go.AddComponent<MeshRenderer>();
            mr.sharedMaterial = KhiyarMaterials.Get("terrain");
            mr.receiveShadows = true;
        }

        // -------------------------------------------------------------- water
        void BuildWater()
        {
            var b = new MeshBuilder();
            var smooth = Smooth(_world.river, 6);
            var pts = new List<Vector3>();
            for (int i = 0; i < smooth.Count; i++)
            {
                float w = Mathf.Lerp(7f, 11f, 0.5f + 0.5f * Mathf.Sin(i * 0.7f));
                Vector2 prev = smooth[Mathf.Max(0, i - 1)], next = smooth[Mathf.Min(smooth.Count - 1, i + 1)];
                Vector2 t = (next - prev).normalized;
                Vector2 perp = new Vector2(-t.y, t.x) * w;
                Vector2 a = smooth[i] - perp, c = smooth[i] + perp;
                pts.Clear();
                // build segment quads between i and i+1 using both sides
                if (i + 1 < smooth.Count)
                {
                    Vector2 next2 = smooth[i + 1];
                    Vector2 prev2 = smooth[i];
                    Vector2 t2 = (smooth[Mathf.Min(smooth.Count - 1, i + 2)] - prev2).normalized;
                    Vector2 perp2 = new Vector2(-t2.y, t2.x) * w;
                    Vector2 a2 = next2 - perp2, c2 = next2 + perp2;
                    Vector3 p00 = new Vector3(a2.x, KhiyarWorld.WaterLevel, a2.y);
                    Vector3 p10 = new Vector3(c2.x, KhiyarWorld.WaterLevel, c2.y);
                    Vector3 p11 = new Vector3(c.x, KhiyarWorld.WaterLevel, c.y);
                    Vector3 p01 = new Vector3(a.x, KhiyarWorld.WaterLevel, a.y);
                    GroundQuad(b, p00, p10, p11, p01, Color.white, 0.045f);
                }
            }
            var mesh = new Mesh { name = "WorldRiver" };
            mesh.SetVertices(b.V); mesh.SetNormals(b.N); mesh.SetUVs(0, b.UV); mesh.SetColors(b.C); mesh.SetTriangles(b.T, 0);
            mesh.RecalculateBounds();
            var go = new GameObject("River");
            go.transform.SetParent(StageRoot, false);
            go.AddComponent<MeshFilter>().sharedMesh = mesh;
            var mr = go.AddComponent<MeshRenderer>();
            mr.sharedMaterial = KhiyarMaterials.Get("water");
            mr.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
        }

        // -------------------------------------------------------------- roads
        void BuildRoads()
        {
            foreach (var road in _world.roads)
            {
                var smooth = Smooth(road, 6);
                var pts = new List<Vector3>();
                foreach (var p in smooth) pts.Add(_world.OnGround(p.x, p.y, 0.16f));
                var b = new MeshBuilder();
                GroundRibbon(b, pts, 1.7f, Color.white, 0.09f);
                var mesh = new Mesh { name = "Road" };
                mesh.SetVertices(b.V); mesh.SetNormals(b.N); mesh.SetUVs(0, b.UV); mesh.SetColors(b.C); mesh.SetTriangles(b.T, 0);
                mesh.RecalculateBounds();
                var go = new GameObject("Road");
                go.transform.SetParent(StageRoot, false);
                go.AddComponent<MeshFilter>().sharedMesh = mesh;
                var mr = go.AddComponent<MeshRenderer>();
                mr.sharedMaterial = KhiyarMaterials.Get("road");
                mr.receiveShadows = true;
            }
        }

        // ---------------------------------------------------------- territory
        void BuildTerritory()
        {
            var world = _world;
            float cell = world.territoryCell;
            int n = Mathf.RoundToInt(KhiyarWorld.Size / cell);
            float half = KhiyarWorld.Size * 0.5f;

            int[,] owner = new int[n, n];
            for (int iz = 0; iz < n; iz++)
            {
                for (int ix = 0; ix < n; ix++)
                {
                    float cx = -half + (ix + 0.5f) * cell, cz = -half + (iz + 0.5f) * cell;
                    owner[ix, iz] = world.TerritoryOwner(cx, cz);
                }
            }
            int OwnerAt(int ix, int iz)
            {
                if (ix < 0 || iz < 0 || ix >= n || iz >= n) return -1;
                return owner[ix, iz];
            }

            var fills = new Dictionary<int, MeshBuilder>();
            var borders = new Dictionary<int, MeshBuilder>();
            for (int iz = 0; iz < n; iz++)
            {
                for (int ix = 0; ix < n; ix++)
                {
                    int o = owner[ix, iz];
                    if (o == -1) continue;
                    float x0 = -half + ix * cell, x1 = x0 + cell, z0 = -half + iz * cell, z1 = z0 + cell;
                    bool frontier = OwnerAt(ix - 1, iz) != o || OwnerAt(ix + 1, iz) != o || OwnerAt(ix, iz - 1) != o || OwnerAt(ix, iz + 1) != o;
                    if (!fills.TryGetValue(o, out var fb)) { fb = new MeshBuilder(); fills[o] = fb; }
                    Vector3 p00 = world.OnGround(x0, z0, 0.22f), p10 = world.OnGround(x1, z0, 0.22f);
                    Vector3 p11 = world.OnGround(x1, z1, 0.22f), p01 = world.OnGround(x0, z1, 0.22f);
                    // vertex alpha = frontier factor (the territory shader brightens it)
                    Color col = frontier ? new Color(1f, 1f, 1f, 1f) : new Color(1f, 1f, 1f, 0.12f);
                    GroundQuad(fb, p00, p10, p11, p01, col, 0.05f);

                    if (!borders.TryGetValue(o, out var bb)) { bb = new MeshBuilder(); borders[o] = bb; }
                    // frontier edges: one ribbon per cell side facing a different owner
                    float uStart = (ix * 0.37f + iz * 0.53f);
                    if (OwnerAt(ix, iz + 1) != o)
                        BorderSegment(bb, world.OnGround(x0, z1, 0.45f), world.OnGround(x1, z1, 0.45f), 0.55f, uStart);
                    if (OwnerAt(ix, iz - 1) != o)
                        BorderSegment(bb, world.OnGround(x0, z0, 0.45f), world.OnGround(x1, z0, 0.45f), 0.55f, uStart);
                    if (OwnerAt(ix + 1, iz) != o)
                        BorderSegment(bb, world.OnGround(x1, z0, 0.45f), world.OnGround(x1, z1, 0.45f), 0.55f, uStart);
                    if (OwnerAt(ix - 1, iz) != o)
                        BorderSegment(bb, world.OnGround(x0, z0, 0.45f), world.OnGround(x0, z1, 0.45f), 0.55f, uStart);
                }
            }

            foreach (var kv in fills)
            {
                int o = kv.Key;
                Color color = o == KhiyarWorld.RoyalDomain ? new Color(0.95f, 0.80f, 0.38f) : world.AllianceColor(o);
                float alpha = o == KhiyarWorld.RoyalDomain ? 0.20f : (o == KhiyarWorld.PlayerAlliance ? 0.34f : 0.30f);
                MakeMeshObject(kv.Value, "TerritoryFill_" + o, KhiyarMaterials.Territory(color, alpha), false, false);
                if (borders.TryGetValue(o, out var bb) && bb.V.Count > 0)
                    MakeMeshObject(bb, "TerritoryBorder_" + o, KhiyarMaterials.Border(color), false, false);
            }
        }

        GameObject MakeMeshObject(MeshBuilder b, string name, Material material, bool shadows, bool receive)
        {
            var mesh = new Mesh { name = name };
            if (b.V.Count > 65000) mesh.indexFormat = UnityEngine.Rendering.IndexFormat.UInt32;
            mesh.SetVertices(b.V); mesh.SetNormals(b.N); mesh.SetUVs(0, b.UV); mesh.SetColors(b.C); mesh.SetTriangles(b.T, 0);
            mesh.RecalculateBounds();
            var go = new GameObject(name);
            go.transform.SetParent(StageRoot, false);
            go.AddComponent<MeshFilter>().sharedMesh = mesh;
            var mr = go.AddComponent<MeshRenderer>();
            mr.sharedMaterial = material;
            mr.shadowCastingMode = shadows ? UnityEngine.Rendering.ShadowCastingMode.On : UnityEngine.Rendering.ShadowCastingMode.Off;
            mr.receiveShadows = receive;
            return go;
        }

        // -------------------------------------------------------------- cities
        static string VcKey(Color c) => "vc_" + ColorUtility.ToHtmlStringRGB(c);

        void TownWalls(MeshBank bank, Vector3 basePos, float radius, int sides, float height, float thickness, Color allianceColor)
        {
            string accent = VcKey(allianceColor);
            for (int i = 0; i < sides; i++)
            {
                float a0 = (i / (float)sides) * Mathf.PI * 2f, a1 = ((i + 1) / (float)sides) * Mathf.PI * 2f;
                Vector3 p0 = basePos + new Vector3(Mathf.Cos(a0), 0f, Mathf.Sin(a0)) * radius;
                Vector3 p1 = basePos + new Vector3(Mathf.Cos(a1), 0f, Mathf.Sin(a1)) * radius;
                Vector3 mid = (p0 + p1) * 0.5f;
                float yaw = Mathf.Atan2(p1.x - p0.x, p1.z - p0.z) * Mathf.Rad2Deg;
                bank["stone"].Box(mid + Vector3.up * (height * 0.5f), new Vector3(thickness, height, Vector3.Distance(p0, p1) + 0.1f), yaw, Color.white, 0.3f);
                if (i % Mathf.Max(1, sides / 4) == 0)
                {
                    bank["stone"].Cylinder(p0 + Vector3.up * 0f, radius * 0.10f + 0.5f, radius * 0.09f + 0.45f, height * 1.5f, 8, Color.white, 0.3f, true);
                    bank["turquoise"].Cone(p0 + Vector3.up * (height * 1.5f), radius * 0.11f + 0.62f, height * 0.9f, 8, Color.white, 0.3f);
                    // alliance pennant on the tower
                    bank[accent].Box(p0 + Vector3.up * (height * 1.5f + height * 0.9f + 0.7f), new Vector3(0.16f, 1.5f, 0.9f), yaw, Color.white, 0.3f);
                }
            }
        }

        void BuildCities()
        {
            var life = new GameObject("Cities");
            life.transform.SetParent(StageRoot, false);
            // One shared mesh bank for all cities: flushed as a handful of merged
            // meshes (one per material) instead of four draw calls per city.
            var bank = new MeshBank();
            foreach (var city in _world.cities)
            {
                float y = _world.Height(city.x, city.z);
                Vector3 basePos = new Vector3(city.x, y, city.z);
                Color acc = city.alliance >= 0 ? _world.AllianceColor(city.alliance) : new Color(0.92f, 0.80f, 0.45f);
                string accent = VcKey(acc);
                if (city.kind == "player_city")
                {
                    float r = 4.2f + city.level * 0.30f;
                    bank["paving_dark"].Cylinder(basePos + Vector3.up * 0.12f, r + 1.5f, r + 1.5f, 0.22f, 20, Color.white, 0.2f, true);
                    TownWalls(bank, basePos, r, 8, 1.9f, 0.8f, acc);
                    // keep with dome + banner
                    bank["plaster"].Box(basePos + Vector3.up * 2.3f, new Vector3(r * 0.62f, 3.6f, r * 0.62f), 12f, Color.white, 0.25f);
                    bank["stone"].Cylinder(basePos + Vector3.up * 4.1f, r * 0.24f, r * 0.22f, 0.7f, 12, Color.white, 0.3f, false);
                    bank["turquoise"].Dome(basePos + Vector3.up * 4.8f, r * 0.26f, r * 0.24f, 12, 5, Color.white, 0.3f);
                    bank["gold"].Sphere(basePos + Vector3.up * (4.8f + r * 0.24f + 0.35f), 0.22f, 6, 5, Color.white);
                    // houses in the yard
                    bank["plaster"].Box(basePos + new Vector3(r * 0.42f, 0.95f, r * 0.18f), new Vector3(2.0f, 1.9f, 2.2f), 24f, Color.white, 0.25f);
                    bank["plaster"].Box(basePos + new Vector3(-r * 0.40f, 0.85f, -r * 0.24f), new Vector3(1.9f, 1.7f, 1.8f), -18f, Color.white, 0.25f);
                    bank["brick"].Box(basePos + new Vector3(-r * 0.20f, 0.80f, r * 0.48f), new Vector3(1.8f, 1.6f, 1.6f), 40f, Color.white, 0.25f);
                    // alliance crest banners on the gate
                    bank[accent].Box(basePos + new Vector3(0f, 3.3f, -r - 0.5f), new Vector3(0.2f, 2.0f, 1.1f), 0f, Color.white, 0.3f);
                    bank[accent].Box(basePos + new Vector3(r + 0.7f, 3.0f, 0f), new Vector3(1.0f, 1.8f, 0.2f), 0f, Color.white, 0.3f);
                }
                else if (city.kind == "royal_city")
                {
                    float r = 10.5f;
                    bank["paving_dark"].Cylinder(basePos + Vector3.up * 0.12f, r + 2.6f, r + 2.6f, 0.24f, 24, Color.white, 0.2f, true);
                    TownWalls(bank, basePos, r, 12, 3.1f, 1.1f, new Color(0.95f, 0.80f, 0.38f));
                    bank["stone_light"].Box(basePos + Vector3.up * 3.4f, new Vector3(6.4f, 5.4f, 6.4f), 15f, Color.white, 0.2f);
                    bank["stone_light"].Cylinder(basePos + Vector3.up * 6.1f, 3.3f, 3.1f, 1.4f, 16, Color.white, 0.25f, false);
                    bank["gold"].Cylinder(basePos + Vector3.up * 7.45f, 3.4f, 3.4f, 0.3f, 16, Color.white, 0.3f, true);
                    bank["turquoise"].Dome(basePos + Vector3.up * 7.75f, 3.45f, 3.2f, 18, 8, Color.white, 0.28f);
                    bank["gold"].Cylinder(basePos + Vector3.up * 11.0f, 0.3f, 0.12f, 1.9f, 8, Color.white, 0.3f, true);
                    bank["gold"].Sphere(basePos + Vector3.up * 13.0f, 0.42f, 8, 6, Color.white);
                    for (int i = 0; i < 4; i++)
                    {
                        float a = (i * 90f + 45f) * Mathf.Deg2Rad;
                        Vector3 p = basePos + new Vector3(Mathf.Cos(a) * r * 0.72f, 0f, Mathf.Sin(a) * r * 0.72f);
                        bank["stone_light"].Cylinder(p, 0.55f, 0.42f, 9.0f, 8, Color.white, 0.3f, false);
                        bank["turquoise"].Cone(p + Vector3.up * 9.0f, 0.85f, 2.2f, 8, Color.white, 0.3f);
                        bank["gold"].Sphere(p + Vector3.up * 11.5f, 0.22f, 6, 5, Color.white);
                    }
                    bank["plaster"].Box(basePos + new Vector3(6.2f, 1.6f, 3.4f), new Vector3(3.2f, 3.0f, 3.6f), 20f, Color.white, 0.25f);
                    bank["plaster"].Box(basePos + new Vector3(-6.4f, 1.4f, -3.0f), new Vector3(3.0f, 2.6f, 3.0f), -25f, Color.white, 0.25f);
                    bank["plaster"].Box(basePos + new Vector3(-5.6f, 1.5f, 4.0f), new Vector3(2.8f, 2.8f, 3.0f), 36f, Color.white, 0.25f);
                    bank["plaster"].Box(basePos + new Vector3(5.0f, 1.4f, -5.0f), new Vector3(2.8f, 2.6f, 2.8f), -10f, Color.white, 0.25f);
                    bank["gold"].Box(basePos + new Vector3(0f, 6.2f, -r - 1.0f), new Vector3(0.24f, 3.0f, 1.6f), 0f, Color.white, 0.3f);
                }
                else if (city.kind == "barbarian_camp")
                {
                    for (int i = 0; i < 3; i++)
                    {
                        float a = i * 2.1f;
                        Vector3 p = basePos + new Vector3(Mathf.Cos(a) * 2.4f, 0f, Mathf.Sin(a) * 2.4f);
                        bank["cloth_crimson_dark"].Cone(p, 1.9f, 2.8f, 7, Color.white, 0.3f);
                        bank["wood_dark"].Box(p + Vector3.up * 2.9f, new Vector3(0.14f, 0.8f, 0.14f), 0f, Color.white, 0.3f);
                    }
                    bank["glow_warm"].Box(basePos + Vector3.up * 0.35f, new Vector3(0.7f, 0.5f, 0.7f), 0f, Color.white, 0.3f);
                }
                else if (city.kind == "merchant_village")
                {
                    bank["plaster"].Box(basePos + new Vector3(0f, 1.1f, 0f), new Vector3(2.8f, 2.2f, 2.6f), 18f, Color.white, 0.25f);
                    bank["plaster"].Box(basePos + new Vector3(2.6f, 0.9f, 1.6f), new Vector3(2.2f, 1.8f, 2.0f), -24f, Color.white, 0.25f);
                    bank["cloth_gold"].Box(basePos + new Vector3(-2.2f, 2.0f, -1.2f), new Vector3(2.6f, 0.14f, 2.0f), 30f, Color.white, 0.3f);
                }
            }
            bank.Flush(life.transform, "Cities");
        }

        // ------------------------------------------------------ fields / trees
        void BuildFieldsAndForests()
        {
            var root = new GameObject("FieldsAndForests");
            root.transform.SetParent(StageRoot, false);
            var bank = new MeshBank();
            foreach (var f in _world.fields)
            {
                float y = _world.Height(f.x, f.z);
                Vector3 p = new Vector3(f.x, y, f.z);
                float yaw = (f.x * 13f + f.z * 7f) % 360f;
                switch (f.kind)
                {
                    case "farm_estate":
                        bank["earth"].Box(p + Vector3.up * 0.14f, new Vector3(11f, 0.28f, 7f), yaw, Color.white, 0.2f);
                        for (int r = -2; r <= 2; r++)
                            bank["wheat"].Box(p + new Vector3(0f, 0.42f + r * 0.01f, r * 1.2f), new Vector3(10.2f, 0.42f, 0.7f), yaw, Color.white, 0.3f);
                        break;
                    case "lumber_camp":
                        bank["earth"].Box(p + Vector3.up * 0.10f, new Vector3(6f, 0.2f, 5f), yaw, Color.white, 0.2f);
                        bank["wood"].Box(p + new Vector3(0.6f, 0.9f, 0.4f), new Vector3(2.6f, 1.8f, 2.2f), yaw, Color.white, 0.3f);
                        break;
                    case "stone_outcrop":
                        bank["stone"].Box(p + Vector3.up * 0.9f, new Vector3(3.4f, 1.8f, 2.8f), yaw, Color.white, 0.2f);
                        bank["stone_dark"].Box(p + new Vector3(1.5f, 0.5f, -1.1f), new Vector3(2.0f, 1.0f, 1.8f), yaw + 30f, Color.white, 0.2f);
                        break;
                    case "gold_vein":
                        bank["stone_dark"].Box(p + Vector3.up * 0.8f, new Vector3(3.0f, 1.6f, 2.4f), yaw, Color.white, 0.2f);
                        bank["gold"].Box(p + new Vector3(0.2f, 1.2f, 0.1f), new Vector3(1.5f, 1.1f, 1.3f), yaw + 45f, Color.white, 0.3f);
                        break;
                    case "oasis":
                        bank["water"].Cylinder(p + Vector3.up * 0.12f, 3.4f, 3.4f, 0.12f, 16, Color.white, 0.3f, true);
                        break;
                }
            }
            bank.Flush(root.transform, "Fields");

            // forests: cypress and palms where the heightfield allows, away from cities/roads/river
            // (merged into one vertex-colour mesh = a single draw call for the whole forest)
            var forest = new MeshBank();
            var rng = new System.Random(424242);
            int placed = 0;
            int forestTarget = KhiyarBoot.WeakProfile ? 54 : 96;
            for (int i = 0; i < 260 && placed < forestTarget; i++)
            {
                float x = ((float)rng.NextDouble() - 0.5f) * 286f;
                float z = ((float)rng.NextDouble() - 0.5f) * 286f;
                float h = _world.Height(x, z);
                if (h < KhiyarWorld.WaterLevel + 1.2f || h > 22f) continue;
                if (KhiyarWorld.DistanceToPolyline(_world.river, x, z) < 12f) continue;
                bool nearCity = false;
                foreach (var c in _world.cities)
                {
                    if ((c.x - x) * (c.x - x) + (c.z - z) * (c.z - z) < (c.kind == "royal_city" ? 16f * 16f : 9f * 9f)) { nearCity = true; break; }
                }
                if (nearCity) continue;
                bool palm = (i % 9 == 0) && h < 8f;
                var mesh = palm ? KhiyarFigures.Palm(i) : KhiyarFigures.Cypress(i);
                KhiyarFigures.Append(forest["vertex"], mesh, new Vector3(x, h, z), (i * 53) % 360, palm ? 1.6f : 1.5f + (i % 5) * 0.16f);
                placed++;
            }
            forest.Flush(root.transform, "Forest", true, true);
        }

        // -------------------------------------------------------------- marches
        void BuildMarches()
        {
            var root = new GameObject("Marches");
            root.transform.SetParent(StageRoot, false);
            if (_world.roads.Count == 0) return;
            foreach (var info in _world.marches)
            {
                var road = _world.roads[((info.road % _world.roads.Count) + _world.roads.Count) % _world.roads.Count];
                Color color = _world.AllianceColor(info.alliance);
                var column = KhiyarMarchColumn.Create(root.transform, info, road, color);
                _marches.Add(column);
            }
        }

        // ------------------------------------------------------ camera + light
        void SetupCameraAndLight()
        {
            var camGo = new GameObject("MapCamera");
            camGo.transform.SetParent(StageRoot, false);
            camGo.tag = "MainCamera";
            StageCamera = camGo.AddComponent<Camera>();
            StageCamera.fieldOfView = 30f;
            StageCamera.nearClipPlane = 0.6f;
            StageCamera.farClipPlane = 1200f;
            StageCamera.clearFlags = CameraClearFlags.Skybox;
            StageCamera.allowMSAA = true;
            camGo.AddComponent<AudioListener>();
            ApplyCamera();

            var sunGo = new GameObject("Sun");
            sunGo.transform.SetParent(StageRoot, false);
            Sun = sunGo.AddComponent<Light>();
            Sun.type = LightType.Directional;
            Sun.color = new Color(1.0f, 0.92f, 0.78f);
            Sun.intensity = 1.30f;
            Sun.shadows = LightShadows.Soft;
            Sun.shadowStrength = 0.74f;
            Sun.shadowBias = 0.06f;
            Sun.shadowNormalBias = 0.5f;
            Sun.shadowCustomResolution = KhiyarBoot.WeakProfile ? 1024 : 2048;
            sunGo.transform.rotation = Quaternion.Euler(42f, -52f, 0f);

            var fillGo = new GameObject("SkyFill");
            fillGo.transform.SetParent(StageRoot, false);
            var fill = fillGo.AddComponent<Light>();
            fill.type = LightType.Directional;
            fill.color = new Color(0.55f, 0.68f, 0.96f);
            fill.intensity = 0.30f;
            fill.shadows = LightShadows.None;
            fillGo.transform.rotation = Quaternion.Euler(30f, 130f, 0f);

            RenderSettings.ambientMode = UnityEngine.Rendering.AmbientMode.Trilight;
            RenderSettings.ambientSkyColor = new Color(0.50f, 0.60f, 0.80f);
            RenderSettings.ambientEquatorColor = new Color(0.58f, 0.58f, 0.54f);
            RenderSettings.ambientGroundColor = new Color(0.26f, 0.24f, 0.19f);
            RenderSettings.fog = true;
            RenderSettings.fogMode = FogMode.ExponentialSquared;
            RenderSettings.fogDensity = 0.0011f;
            RenderSettings.fogColor = new Color(0.72f, 0.80f, 0.92f);
            var skyShader = Shader.Find("Skybox/Procedural");
            if (skyShader != null)
            {
                var sky = new Material(skyShader);
                sky.SetFloat("_SunSize", 0.040f);
                sky.SetFloat("_SunSizeConvergence", 5f);
                sky.SetFloat("_AtmosphereThickness", 0.95f);
                sky.SetColor("_SkyTint", new Color(0.50f, 0.65f, 0.86f));
                sky.SetColor("_GroundColor", new Color(0.52f, 0.50f, 0.44f));
                sky.SetFloat("_Exposure", 1.22f);
                RenderSettings.skybox = sky;
            }
        }

        public void ApplyCamera()
        {
            if (StageCamera == null) return;
            float az = _camAzimuth * Mathf.Deg2Rad, el = _camElevation * Mathf.Deg2Rad;
            Vector3 dir = new Vector3(Mathf.Sin(az) * Mathf.Cos(el), Mathf.Sin(el), -Mathf.Cos(az) * Mathf.Cos(el));
            StageCamera.transform.position = _camTarget + dir * _camDistance;
            StageCamera.transform.LookAt(_camTarget);
            // distance culling: nameplates disappear on the widest zoom-out
            if (_tags != null) _tags.SetVisible(_camDistance <= 305f);
        }

        public void FrameForCapture()
        {
            _camTarget = new Vector3(0f, 4f, 14f);
            _camDistance = 236f;
            _camAzimuth = 6f;
            _camElevation = 32f;
            ApplyCamera();
        }

        void Update()
        {
            if (StageCamera == null || !gameObject.activeInHierarchy) return;
            _camAzimuth = 6f + Mathf.Sin(Time.time * 0.05f) * 3.4f;
            float panX = Input.GetAxisRaw("Horizontal");
            float panZ = Input.GetAxisRaw("Vertical");
            if (Mathf.Abs(panX) > 0.01f || Mathf.Abs(panZ) > 0.01f)
            {
                _camTarget += new Vector3(panX, 0f, panZ) * (40f * Time.deltaTime);
                _camTarget.x = Mathf.Clamp(_camTarget.x, -110f, 110f);
                _camTarget.z = Mathf.Clamp(_camTarget.z, -120f, 120f);
            }
            float scroll = Input.mouseScrollDelta.y;
            if (Mathf.Abs(scroll) > 0.01f)
                _camDistance = Mathf.Clamp(_camDistance - scroll * 18f, 70f, 330f);
            ApplyCamera();
            HandlePicking();
        }
    }
}
