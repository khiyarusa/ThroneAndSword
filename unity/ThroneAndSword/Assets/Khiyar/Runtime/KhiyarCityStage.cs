// Throne and Sword — Unity client. Real 3D isometric city: a walled royal city
// on a plateau with a turquoise-domed palace, minarets, iwan gate, corner and
// wall towers with merlons, houses with parapets and small domes, a fountain
// plaza with market stalls, palms and cypresses, waving banners, an animated
// river, sun with soft shadows + fill light, and living citizens/guards/horsemen.
// All geometry is procedural (MeshBank) from Khiyar's original textures.

using System.Collections.Generic;
using UnityEngine;

namespace Khiyar
{
    public class KhiyarCityStage : MonoBehaviour
    {
        public Transform StageRoot;
        public Camera StageCamera;
        public Light Sun;
        public Transform LifeRoot;
        KhiyarCitizens _citizens;
        readonly List<ParticleSystem> _particles = new List<ParticleSystem>();
        Vector3 _camTarget = new Vector3(-2f, 10f, 4f);
        float _camDistance = 104f;
        float _camAzimuth = 26f;      // degrees east of south -> looks north-west
        float _camElevation = 37f;

        public static KhiyarCityStage Build(Transform parent)
        {
            var go = new GameObject("CityStage");
            go.transform.SetParent(parent, false);
            var stage = go.AddComponent<KhiyarCityStage>();
            stage.StageRoot = go.transform;
            stage.BuildStage();
            return stage;
        }

        void BuildStage()
        {
            var bank = new MeshBank();
            BuildTerrain(bank);
            BuildWalls(bank);
            BuildPalace(bank);
            BuildHouses(bank);
            BuildPlaza(bank);
            BuildOutsideProps(bank);
            bank.Flush(StageRoot, "City");

            BuildWater();
            BuildBanners();
            BuildParticles();
            SetupCameraAndLight();
            var lifeHost = new GameObject("CityLife");
            lifeHost.transform.SetParent(StageRoot, false);
            _lifeHost = lifeHost;
            _citizens = KhiyarCitizens.Attach(lifeHost, lifeHost.transform);
        }

        GameObject _lifeHost;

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
            for (int i = 0; i < 4; i++)
            {
                s += Noise(x, z) * amp;
                norm += amp;
                x *= 2.03f; z *= 2.03f; amp *= 0.5f;
            }
            return s / norm;
        }

        public const float RiverCenterX = 64f;
        public const float RiverHalfWidth = 14f;
        public const float CityHalfX = 40f;
        public const float CityHalfZ = 34f;

        public static float GroundHeight(float x, float z)
        {
            float ax = Mathf.Abs(x), az = Mathf.Abs(z);
            float d = Mathf.Max(ax - CityHalfX, az - CityHalfZ);
            float hills = 1.2f + 3.0f * Fbm(x * 0.016f + 3.1f, z * 0.016f + 8.3f)
                          + Mathf.Max(0f, Mathf.Max(ax, az) - 58f) * 0.075f * (0.4f + Fbm(x * 0.03f + 9f, z * 0.03f + 2f));
            float t = KhiyarWorld.Smooth(0f, 16f, d);
            float h = Mathf.Lerp(0f, hills, t);
            float rb = KhiyarWorld.Smooth(RiverHalfWidth, 4f, Mathf.Abs(x - RiverCenterX));
            h = Mathf.Lerp(h, -1.8f, rb);
            return h;
        }

        void BuildTerrain(MeshBank bank)
        {
            var b = bank["city_ground"];
            int n = 132;
            float span = 260f, step = span / (n - 1);
            float half = span * 0.5f;
            for (int iz = 0; iz < n - 1; iz++)
            {
                for (int ix = 0; ix < n - 1; ix++)
                {
                    float x0 = -half + ix * step, z0 = -half + iz * step;
                    float x1 = x0 + step, z1 = z0 + step;
                    Vector3 p00 = new Vector3(x0, GroundHeight(x0, z0), z0);
                    Vector3 p10 = new Vector3(x1, GroundHeight(x1, z0), z0);
                    Vector3 p11 = new Vector3(x1, GroundHeight(x1, z1), z1);
                    Vector3 p01 = new Vector3(x0, GroundHeight(x0, z1), z1);
                    Color w00 = GroundWeights(x0, z0), w10 = GroundWeights(x1, z0), w11 = GroundWeights(x1, z1), w01 = GroundWeights(x0, z1);
                    int i = b.V.Count;
                    b.V.Add(p00); b.V.Add(p10); b.V.Add(p11); b.V.Add(p01);
                    Vector3 nrm = Vector3.Cross(p10 - p00, p11 - p00).normalized;
                    if (nrm.y < 0) nrm = -nrm;
                    b.N.Add(nrm); b.N.Add(nrm); b.N.Add(nrm); b.N.Add(nrm);
                    b.UV.Add(new Vector2(0, 0)); b.UV.Add(new Vector2(1, 0)); b.UV.Add(new Vector2(1, 1)); b.UV.Add(new Vector2(0, 1));
                    b.C.Add(w00); b.C.Add(w10); b.C.Add(w11); b.C.Add(w01);
                    b.T.Add(i); b.T.Add(i + 2); b.T.Add(i + 1);
                    b.T.Add(i); b.T.Add(i + 3); b.T.Add(i + 2);
                }
            }
        }

        static Color GroundWeights(float x, float z)
        {
            float ax = Mathf.Abs(x), az = Mathf.Abs(z);
            float d = Mathf.Max(ax - CityHalfX, az - CityHalfZ);
            float rb = KhiyarWorld.Smooth(RiverHalfWidth + 4f, RiverHalfWidth - 6f, Mathf.Abs(x - RiverCenterX));
            if (d < -0.5f)
            {
                // inside the walls: paving (C) with plaza sand (D) toward the middle
                float plaza = Mathf.Clamp01(1f - Vector2.Distance(new Vector2(x, z), new Vector2(0f, -8f)) / 22f);
                return new Color(Mathf.Lerp(0.68f, 0.42f, plaza), 0.08f, Mathf.Lerp(0.18f, 0.44f, plaza), 0.06f);
            }
            if (rb > 0.25f) return new Color(0.06f, 0.10f, Mathf.Lerp(0.35f, 0.55f, rb), Mathf.Lerp(0.30f, 0.48f, rb));
            float n = Fbm(x * 0.045f + 1.7f, z * 0.045f + 4.2f);
            float steep = Mathf.Abs(GroundHeight(x + 1.5f, z) - GroundHeight(x - 1.5f, z)) + Mathf.Abs(GroundHeight(x, z + 1.5f) - GroundHeight(x, z - 1.5f));
            if (steep > 0.6f) return new Color(0.72f, 0.08f, 0.04f, 0.16f);
            float edge = KhiyarWorld.Smooth(0f, 18f, d);
            return new Color(0.06f + 0.10f * edge, Mathf.Lerp(0.72f, 0.52f, n), 0.06f, Mathf.Lerp(0.20f, 0.30f, n));
        }

        // -------------------------------------------------------------- walls
        void Tower(MeshBank bank, float x, float z, float radius, float shaft, float cone, bool banner = false)
        {
            var st = bank["stone"];
            st.Cylinder(new Vector3(x, 0, z), radius * 1.06f, radius, shaft, 14, Color.white, 0.20f, false);
            st.Cylinder(new Vector3(x, shaft - 0.2f, z), radius * 1.22f, radius * 1.22f, 1.0f, 14, Color.white, 0.2f, true);
            // machicolation brackets
            for (int i = 0; i < 8; i++)
            {
                float a = i * (360f / 8f) * Mathf.Deg2Rad;
                st.Box(new Vector3(x + Mathf.Cos(a) * radius * 1.08f, shaft - 0.9f, z + Mathf.Sin(a) * radius * 1.08f),
                    new Vector3(radius * 0.42f, 0.9f, radius * 0.42f), -i * 45f, Color.white);
            }
            st.Cylinder(new Vector3(x, shaft + 0.8f, z), radius * 1.16f, radius * 0.98f, 0.55f, 14, Color.white, 0.2f, true);
            bank["turquoise"].Cone(new Vector3(x, shaft + 1.35f, z), radius * 1.34f, cone, 14, Color.white, 0.25f);
            bank["gold"].Cylinder(new Vector3(x, shaft + 1.35f + cone - 0.15f, z), 0.16f, 0.10f, 1.5f, 6, Color.white, 0.3f, true);
            bank["gold"].Sphere(new Vector3(x, shaft + 1.35f + cone + 1.4f, z), 0.34f, 6, 6, Color.white);
            if (banner)
            {
                bank["wood_dark"].Cylinder(new Vector3(x + 0.1f, shaft + 1.4f, z + 0.1f), 0.06f, 0.05f, 3.4f, 5, Color.white);
            }
        }

        void WallRun(MeshBank bank, float x0, float z0, float x1, float z1, float height = 7.6f, float thickness = 2.2f)
        {
            var st = bank["stone"];
            float dx = x1 - x0, dz = z1 - z0;
            float len = Mathf.Sqrt(dx * dx + dz * dz);
            float yaw = Mathf.Atan2(dx, dz) * Mathf.Rad2Deg;
            Vector3 mid = new Vector3((x0 + x1) * 0.5f, height * 0.5f, (z0 + z1) * 0.5f);
            // main body + darker base plinth + walkway kerb
            st.Box(mid, new Vector3(thickness, height, len), yaw, Color.white, 0.18f);
            st.Box(new Vector3(mid.x, 0.55f, mid.z), new Vector3(thickness + 0.5f, 1.1f, len + 0.2f), yaw, Color.white, 0.2f);
            // parapet + merlons
            Vector3 dir = new Vector3(dx, 0, dz).normalized;
            Vector3 outward = new Vector3(dir.z, 0, -dir.x);
            float merlonCount = Mathf.Max(2, Mathf.FloorToInt(len / 2.6f));
            for (int i = 0; i < merlonCount; i++)
            {
                float t = (i + 0.5f) / merlonCount;
                Vector3 c = new Vector3(x0 + dx * t, height + 0.55f, z0 + dz * t) + outward * (thickness * 0.32f);
                st.Box(c, new Vector3(0.9f, 1.1f, 1.35f), yaw, Color.white, 0.3f);
            }
            st.Box(new Vector3(mid.x, height + 0.18f, mid.z) + outward * (thickness * 0.32f), new Vector3(0.6f, 0.36f, len), yaw, Color.white, 0.3f);
        }

        void BuildWalls(MeshBank bank)
        {
            float hw = 36f, hz = 30f;
            // walls with gate gaps (south gate |x| < 4.6, west side gate z in [-11, -5])
            WallRun(bank, -hw, -hz, -4.6f, -hz);
            WallRun(bank, 4.6f, -hz, hw, -hz);
            WallRun(bank, -hw, hz, hw, hz);
            WallRun(bank, -hw, -hz, -hw, -11f);
            WallRun(bank, -hw, -5f, -hw, hz);
            WallRun(bank, hw, -hz, hw, hz);

            // corner towers
            Tower(bank, -hw, -hz, 3.9f, 11.8f, 5.6f, true);
            Tower(bank, hw, -hz, 3.9f, 11.8f, 5.6f, true);
            Tower(bank, -hw, hz, 4.1f, 12.6f, 6.0f, true);
            Tower(bank, hw, hz, 4.1f, 12.6f, 6.0f, true);
            // wall towers
            Tower(bank, -22f, -hz, 2.5f, 9.4f, 3.8f, true);
            Tower(bank, 22f, -hz, 2.5f, 9.4f, 3.8f, true);
            Tower(bank, -20f, hz, 2.7f, 10.0f, 4.0f, true);
            Tower(bank, 0f, hz, 2.9f, 10.6f, 4.2f, true);
            Tower(bank, 20f, hz, 2.7f, 10.0f, 4.0f, true);
            Tower(bank, -hw, 16f, 2.6f, 9.6f, 3.9f, true);
            Tower(bank, hw, 16f, 2.6f, 9.6f, 3.9f, true);
            Tower(bank, hw, -14f, 2.6f, 9.8f, 4.0f, true);

            var st = bank["stone"];
            var gd = bank["gold"];
            var wd = bank["wood_dark"];
            // ---- main south gate ----
            Tower(bank, -6.6f, -hz, 3.3f, 11.0f, 4.8f, false);
            Tower(bank, 6.6f, -hz, 3.3f, 11.0f, 4.8f, false);
            st.Box(new Vector3(-3.4f, 4.3f, -hz), new Vector3(2.6f, 8.6f, 3.6f), 0, Color.white, 0.2f);
            st.Box(new Vector3(3.4f, 4.3f, -hz), new Vector3(2.6f, 8.6f, 3.6f), 0, Color.white, 0.2f);
            st.Box(new Vector3(0f, 8.0f, -hz), new Vector3(9.4f, 2.6f, 3.6f), 0, Color.white, 0.2f);
            // stepped pointed arch shoulders
            st.Box(new Vector3(-1.25f, 6.75f, -hz - 0.2f), new Vector3(1.1f, 0.9f, 3.6f), 0, Color.white, 0.3f);
            st.Box(new Vector3(1.25f, 6.75f, -hz - 0.2f), new Vector3(1.1f, 0.9f, 3.6f), 0, Color.white, 0.3f);
            st.Box(new Vector3(0f, 7.15f, -hz - 0.2f), new Vector3(1.8f, 0.8f, 3.6f), 0, Color.white, 0.3f);
            gd.Box(new Vector3(0f, 9.45f, -hz), new Vector3(10.2f, 0.36f, 4.0f), 0, Color.white, 0.3f);
            gd.Box(new Vector3(-4.85f, 4.4f, -hz - 0.1f), new Vector3(0.42f, 8.8f, 3.7f), 0, Color.white, 0.3f);
            gd.Box(new Vector3(4.85f, 4.4f, -hz - 0.1f), new Vector3(0.42f, 8.8f, 3.7f), 0, Color.white, 0.3f);
            // doors ajar (one leaf swung in)
            wd.Box(new Vector3(-1.15f, 2.75f, -hz - 1.0f), new Vector3(2.1f, 5.5f, 0.34f), 0, Color.white, 0.3f);
            wd.Box(new Vector3(1.6f, 2.75f, -hz + 0.1f), new Vector3(0.34f, 5.5f, 2.0f), 0, Color.white, 0.3f);
            gd.Box(new Vector3(-1.15f, 3.6f, -hz - 1.2f), new Vector3(1.9f, 0.24f, 0.08f), 0, Color.white, 0.3f);
            gd.Box(new Vector3(-1.15f, 1.9f, -hz - 1.2f), new Vector3(1.9f, 0.24f, 0.08f), 0, Color.white, 0.3f);
            // gatehouse merlons
            for (int i = -2; i <= 2; i++)
                st.Box(new Vector3(i * 1.9f, 9.6f, -hz), new Vector3(1.0f, 1.1f, 1.2f), 0, Color.white, 0.3f);

            // ---- west side gate ----
            st.Box(new Vector3(-hw, 4.2f, -8f), new Vector3(3.6f, 8.4f, 7.2f), 0, Color.white, 0.2f);
            bank["dark"].Box(new Vector3(-hw - 1.72f, 3.1f, -8f), new Vector3(0.3f, 6.2f, 3.4f), 0, Color.white, 0.3f);
            wd.Box(new Vector3(-hw - 1.40f, 3.0f, -8f), new Vector3(0.26f, 6.0f, 3.2f), 0, Color.white, 0.3f);
            gd.Box(new Vector3(-hw - 1.50f, 6.35f, -8f), new Vector3(0.34f, 0.34f, 4.0f), 0, Color.white, 0.3f);
            Tower(bank, -hw, -12f, 2.3f, 9.0f, 3.6f, false);
            Tower(bank, -hw, -4f, 2.3f, 9.0f, 3.6f, false);
        }

        // ------------------------------------------------------------- palace
        void BuildPalace(MeshBank bank)
        {
            var sl = bank["stone_light"];
            var gd = bank["gold"];
            var tq = bank["turquoise"];
            var dk = bank["dark"];

            // raised platform (z 4..30) + steps + gold band
            sl.Box(new Vector3(0f, 0.8f, 17f), new Vector3(52f, 1.6f, 26f), 0, Color.white, 0.16f);
            bank["stone_dark"].Box(new Vector3(0f, 1.66f, 4.15f), new Vector3(52.4f, 0.3f, 0.5f), 0, Color.white, 0.25f);
            gd.Box(new Vector3(0f, 0.42f, 3.95f), new Vector3(52.2f, 0.2f, 0.24f), 0, Color.white, 0.3f);
            for (int i = 0; i < 5; i++)
                sl.Box(new Vector3(0f, 1.45f - i * 0.3f, 3.65f - i * 0.72f), new Vector3(14f - i * 0.3f, 0.3f, 0.8f), 0, Color.white, 0.3f);

            // main hall
            sl.Box(new Vector3(0f, 8.1f, 17f), new Vector3(28f, 13f, 14f), 0, Color.white, 0.15f);
            for (int i = -6; i <= 6; i++)
                sl.Box(new Vector3(i * 2.15f, 15.05f, 10.2f), new Vector3(1.1f, 1.1f, 1.0f), 0, Color.white, 0.3f);

            // drum + gold band + great dome + finial
            sl.Cylinder(new Vector3(0f, 14.6f, 17f), 9.4f, 9.2f, 3.3f, 24, Color.white, 0.16f, false);
            gd.Cylinder(new Vector3(0f, 17.75f, 17f), 9.7f, 9.7f, 0.6f, 24, Color.white, 0.2f, true);
            tq.Dome(new Vector3(0f, 18.3f, 17f), 9.75f, 8.4f, 28, 10, Color.white, 0.22f);
            // dome ribs (subtle vertical gold lines via thin box strips)
            for (int i = 0; i < 12; i++)
            {
                float a = i * 30f * Mathf.Deg2Rad;
                gd.Box(new Vector3(Mathf.Sin(a) * 5.6f, 22.6f, 17f + Mathf.Cos(a) * 5.6f), new Vector3(0.22f, 0.22f, 5.8f), -i * 30f, Color.white, 0.4f, 34f);
            }
            gd.Cylinder(new Vector3(0f, 26.5f, 17f), 1.05f, 0.55f, 1.1f, 12, Color.white, 0.3f, true);
            gd.Cylinder(new Vector3(0f, 27.6f, 17f), 0.3f, 0.22f, 2.7f, 8, Color.white, 0.3f, true);
            gd.Sphere(new Vector3(0f, 30.5f, 17f), 0.68f, 8, 8, Color.white);
            gd.Cylinder(new Vector3(0f, 30.9f, 17f), 0.24f, 0f, 1.25f, 6, Color.white, 0.3f, false);

            // iwan (front portal) with recessed dark arch, gold frame and doors
            sl.Box(new Vector3(0f, 9.2f, 7.6f), new Vector3(12f, 15.2f, 5.2f), 0, Color.white, 0.16f);
            for (int i = -2; i <= 2; i++)
                sl.Box(new Vector3(i * 2.4f, 17.05f, 5.4f), new Vector3(1.1f, 1.1f, 1.0f), 0, Color.white, 0.3f);
            dk.Box(new Vector3(0f, 6.8f, 4.95f), new Vector3(6.6f, 10.4f, 0.6f), 0, Color.white, 0.3f);
            dk.Box(new Vector3(-2.9f, 12.4f, 4.95f), new Vector3(0.8f, 0.8f, 0.6f), 0, Color.white, 0.3f);
            dk.Box(new Vector3(2.9f, 12.4f, 4.95f), new Vector3(0.8f, 0.8f, 0.6f), 0, Color.white, 0.3f);
            dk.Box(new Vector3(0f, 12.75f, 4.95f), new Vector3(4.2f, 0.6f, 0.6f), 0, Color.white, 0.3f);
            gd.Box(new Vector3(-3.55f, 6.8f, 4.7f), new Vector3(0.5f, 10.4f, 0.5f), 0, Color.white, 0.3f);
            gd.Box(new Vector3(3.55f, 6.8f, 4.7f), new Vector3(0.5f, 10.4f, 0.5f), 0, Color.white, 0.3f);
            gd.Box(new Vector3(0f, 12.15f, 4.7f), new Vector3(7.6f, 0.55f, 0.5f), 0, Color.white, 0.3f);
            gd.Box(new Vector3(0f, 13.2f, 4.7f), new Vector3(3.6f, 0.42f, 0.5f), 0, Color.white, 0.3f);
            bank["wood_dark"].Box(new Vector3(0f, 4.6f, 5.35f), new Vector3(5.4f, 6.0f, 0.3f), 0, Color.white, 0.3f);
            gd.Box(new Vector3(0f, 5.9f, 5.18f), new Vector3(5.2f, 0.22f, 0.08f), 0, Color.white, 0.3f);
            gd.Box(new Vector3(0f, 4.1f, 5.18f), new Vector3(5.2f, 0.22f, 0.08f), 0, Color.white, 0.3f);
            gd.Box(new Vector3(0f, 2.3f, 5.18f), new Vector3(5.2f, 0.22f, 0.08f), 0, Color.white, 0.3f);

            // flanking minarets (front) + rear minarets
            Minaret(bank, -9.2f, 7.6f, 21.5f);
            Minaret(bank, 9.2f, 7.6f, 21.5f);
            Minaret(bank, -13.5f, 25.0f, 19.5f);
            Minaret(bank, 13.5f, 25.0f, 19.5f);

            // side wings with small turquoise domes
            for (int side = -1; side <= 1; side += 2)
            {
                float wx = side * 19.5f;
                sl.Box(new Vector3(wx, 6.2f, 17f), new Vector3(10.4f, 9.2f, 13.4f), 0, Color.white, 0.16f);
                for (int i = -2; i <= 2; i++)
                    sl.Box(new Vector3(wx + i * 1.9f, 11.35f, 10.5f), new Vector3(1.0f, 1.0f, 0.9f), 0, Color.white, 0.3f);
                sl.Cylinder(new Vector3(wx, 10.8f, 17f), 3.6f, 3.5f, 1.5f, 16, Color.white, 0.16f, false);
                gd.Cylinder(new Vector3(wx, 12.25f, 17f), 3.75f, 3.75f, 0.32f, 16, Color.white, 0.2f, true);
                tq.Dome(new Vector3(wx, 12.55f, 17f), 3.78f, 3.2f, 16, 7, Color.white, 0.24f);
                gd.Sphere(new Vector3(wx, 15.95f, 17f), 0.36f, 6, 6, Color.white);
                gd.Cylinder(new Vector3(wx, 16.2f, 17f), 0.12f, 0f, 1.0f, 6, Color.white, 0.3f, false);
                // arched windows + warm glow on the wings
                for (int r = 0; r < 2; r++)
                {
                    for (int c = -1; c <= 1; c++)
                    {
                        dk.Box(new Vector3(wx + c * 2.9f, 5.4f + r * 2.9f, 10.28f), new Vector3(1.05f, 1.9f, 0.22f), 0, Color.white, 0.3f);
                    }
                }
            }
            // hall side windows (east/west faces)
            for (int side = -1; side <= 1; side += 2)
            {
                for (int row = 0; row < 2; row++)
                {
                    for (int k = -1; k <= 1; k++)
                    {
                        dk.Box(new Vector3(side * 14.05f, 7.6f + row * 3.2f, 17f + k * 3.4f), new Vector3(0.24f, 2.0f, 1.15f), 0, Color.white, 0.3f);
                    }
                }
            }
            bank["glow_warm"].Box(new Vector3(0f, 6.2f, 5.2f), new Vector3(1.5f, 2.2f, 0.12f), 0, Color.white, 0.3f);

            // reflecting pools either side of the steps
            for (int side = -1; side <= 1; side += 2)
            {
                sl.Box(new Vector3(side * 18.5f, 1.68f, 7.4f), new Vector3(9.6f, 0.22f, 3.4f), 0, Color.white, 0.3f);
                bank["water"].Box(new Vector3(side * 18.5f, 1.80f, 7.4f), new Vector3(8.8f, 0.08f, 2.6f), 0, Color.white, 0.3f);
            }
        }

        void Minaret(MeshBank bank, float x, float z, float height)
        {
            var sl = bank["stone_light"];
            var gd = bank["gold"];
            sl.Cylinder(new Vector3(x, 1.6f, z), 1.22f, 1.02f, height, 12, Color.white, 0.2f, false);
            sl.Cylinder(new Vector3(x, height * 0.7f, z), 1.16f, 1.10f, 0.5f, 12, Color.white, 0.3f, true);
            gd.Cylinder(new Vector3(x, height - 0.3f, z), 1.86f, 1.86f, 0.55f, 12, Color.white, 0.3f, true);
            sl.Cylinder(new Vector3(x, height + 0.25f, z), 1.02f, 1.88f, 1.1f, 12, Color.white, 0.3f, true);
            sl.Cylinder(new Vector3(x, height + 1.35f, z), 0.95f, 0.80f, 4.4f, 10, Color.white, 0.2f, false);
            bank["turquoise"].Cone(new Vector3(x, height + 5.75f, z), 1.42f, 3.7f, 10, Color.white, 0.25f);
            gd.Sphere(new Vector3(x, height + 9.75f, z), 0.34f, 6, 6, Color.white);
            gd.Cylinder(new Vector3(x, height + 10.0f, z), 0.11f, 0f, 1.2f, 6, Color.white, 0.3f, false);
        }

        // ------------------------------------------------------------- houses
        void House(MeshBank bank, float cx, float cz, float w, float d, float h, int style, float yaw, int variant)
        {
            var pl = bank[variant % 3 == 0 ? "brick" : "plaster"];
            var st = bank["stone"];
            var wd = bank["wood_dark"];
            var gd = bank["gold"];
            pl.Box(new Vector3(cx, h * 0.5f + 0.5f, cz), new Vector3(w, h, d), yaw, Color.white, 0.22f);
            st.Box(new Vector3(cx, 0.5f, cz), new Vector3(w + 0.3f, 1.0f, d + 0.3f), yaw, Color.white, 0.24f);
            float top = h + 0.5f;
            // parapet walls
            float hw = w * 0.5f, hd = d * 0.5f;
            pl.Box(new Vector3(cx, top + 0.3f, cz - hd + 0.18f), new Vector3(w, 0.6f, 0.3f), yaw, Color.white, 0.3f);
            pl.Box(new Vector3(cx, top + 0.3f, cz + hd - 0.18f), new Vector3(w, 0.6f, 0.3f), yaw, Color.white, 0.3f);
            pl.Box(new Vector3(cx - hw + 0.18f, top + 0.3f, cz), new Vector3(0.3f, 0.6f, d), yaw, Color.white, 0.3f);
            pl.Box(new Vector3(cx + hw - 0.18f, top + 0.3f, cz), new Vector3(0.3f, 0.6f, d), yaw, Color.white, 0.3f);
            // windows and door on the south face
            float face = cz - hd - 0.03f;
            wd.Box(new Vector3(cx - 0.9f * (variant % 2 == 0 ? 1 : -1), 1.35f, face), new Vector3(1.1f, 2.1f, 0.16f), yaw, Color.white, 0.3f);
            for (int k = 0; k < 2; k++)
            {
                float wx = cx + (k == 0 ? -1.6f : 1.5f) * (w > 6.6f ? 1f : 0.85f);
                bank["dark"].Box(new Vector3(wx, h * 0.62f + 0.5f, face), new Vector3(0.9f, 1.25f, 0.14f), yaw, Color.white, 0.3f);
                if (variant % 4 == 0)
                    bank["glow_warm"].Box(new Vector3(wx, h * 0.62f + 0.5f, face - 0.05f), new Vector3(0.62f, 0.9f, 0.1f), yaw, Color.white, 0.3f);
            }
            // cloth awning above the door
            bank[variant % 2 == 0 ? "cloth_crimson" : "cloth_turquoise"].Box(new Vector3(cx, 2.75f, face - 0.45f), new Vector3(2.4f, 0.1f, 1.0f), yaw, Color.white, 0.3f, 16f);
            if (style == 1)
            {
                // corner turret
                st.Cylinder(new Vector3(cx - hw + 0.6f, top, cz + hd - 0.6f), 1.15f, 1.0f, 2.6f, 10, Color.white, 0.25f, true);
                bank["turquoise_dark"].Cone(new Vector3(cx - hw + 0.6f, top + 2.6f, cz + hd - 0.6f), 1.3f, 1.9f, 10, Color.white, 0.3f);
            }
            else if (style == 2)
            {
                // two-storey with upper box + parapet
                pl.Box(new Vector3(cx, top + 1.6f, cz + 0.5f), new Vector3(w * 0.62f, 3.2f, d * 0.6f), yaw, Color.white, 0.22f);
                pl.Box(new Vector3(cx, top + 3.45f, cz + 0.5f), new Vector3(w * 0.66f, 0.5f, d * 0.66f), yaw, Color.white, 0.3f);
                bank["dark"].Box(new Vector3(cx, top + 1.8f, face + d * 0.35f - 0.05f), new Vector3(0.9f, 1.2f, 0.14f), yaw, Color.white, 0.3f);
            }
            else if (style == 3)
            {
                // small turquoise dome on a drum
                sl_drum(bank, new Vector3(cx, top + 0.1f, cz));
            }
        }

        void sl_drum(MeshBank bank, Vector3 basePos)
        {
            bank["plaster"].Cylinder(basePos, 2.1f, 2.0f, 0.9f, 12, Color.white, 0.3f, false);
            bank["gold"].Cylinder(basePos + Vector3.up * 0.85f, 2.18f, 2.18f, 0.2f, 12, Color.white, 0.3f, true);
            bank["turquoise_dark"].Dome(basePos + Vector3.up * 1.0f, 2.2f, 1.8f, 14, 6, Color.white, 0.3f);
            bank["gold"].Sphere(basePos + Vector3.up * 2.9f, 0.2f, 6, 5, Color.white);
        }

        void BuildHouses(MeshBank bank)
        {
            // Enclosure blocks: two rows west, two rows east of the gate avenue,
            // plus strips beside the palace, and two larger halls by the plaza.
            float[] xs = { -31f, -22f, -13f, 13f, 22f, 31f };
            float[] zs = { -25f, -16.5f, 0.5f, 9f, 17f, 25f };
            int idx = 0;
            foreach (float x in xs)
            {
                foreach (float z in zs)
                {
                    idx++;
                    float distPlaza = Vector2.Distance(new Vector2(x, z), new Vector2(0f, -8f));
                    if (distPlaza < 16.5f) continue;
                    if (Mathf.Abs(x) < 27f && z > 3.2f) continue;      // palace platform
                    if (Mathf.Abs(x) < 8.5f && z < -12f) continue;      // gate avenue
                    if (Mathf.Abs(z + 8f) < 4.2f && Mathf.Abs(x) < 33f) continue; // cross avenue
                    uint h = (uint)(x * 73856093) ^ (uint)(z * 19349663) ^ 0x9e3779b9u;
                    if ((h % 100) < 26) continue;                        // gaps/yards
                    float w = 5.8f + (h >> 3) % 20 * 0.1f;
                    float d = 6.2f + (h >> 7) % 22 * 0.1f;
                    float hh = 3.9f + (h >> 11) % 17 * 0.1f;
                    int style = (int)((h >> 5) % 4);
                    float yaw = ((h >> 13) % 3 == 0) ? 90f : 0f;
                    if (yaw == 90f) { float tmp = w; w = d; d = tmp; }
                    House(bank, x, z, w, d, hh, style, yaw, idx);
                }
            }
            // two grand halls facing the plaza (east and west)
            for (int side = -1; side <= 1; side += 2)
            {
                float hx = side * 23f, hz = -8f;
                bank["plaster"].Box(new Vector3(hx, 3.6f, hz), new Vector3(12.2f, 7.2f, 9.6f), 0, Color.white, 0.2f);
                bank["stone"].Box(new Vector3(hx, 0.55f, hz), new Vector3(12.6f, 1.1f, 10.0f), 0, Color.white, 0.25f);
                bank["plaster"].Cylinder(new Vector3(hx, 7.2f, hz), 3.9f, 3.7f, 1.3f, 16, Color.white, 0.2f, false);
                bank["gold"].Cylinder(new Vector3(hx, 8.45f, hz), 3.95f, 3.95f, 0.28f, 16, Color.white, 0.3f, true);
                bank["turquoise"].Dome(new Vector3(hx, 8.72f, hz), 4.0f, 3.4f, 16, 7, Color.white, 0.22f);
                bank["gold"].Sphere(new Vector3(hx, 12.4f, hz), 0.34f, 6, 6, Color.white);
                for (int k = -1; k <= 1; k++)
                    bank["dark"].Box(new Vector3(hx + k * 3.4f, 3.4f, hz - 4.85f), new Vector3(1.5f, 2.8f, 0.2f), 0, Color.white, 0.3f);
                bank["glow_warm"].Box(new Vector3(hx, 4.2f, hz - 4.9f), new Vector3(1.4f, 2.2f, 0.1f), 0, Color.white, 0.3f);
            }
        }

        // -------------------------------------------------------------- plaza
        void BuildPlaza(MeshBank bank)
        {
            var pv = bank["paving"];
            var pd = bank["paving_dark"];
            var sl = bank["stone_light"];
            var gd = bank["gold"];
            Vector3 plaza = new Vector3(0f, 0f, -8f);
            pd.Cylinder(plaza + Vector3.up * 0.016f, 14.6f, 14.6f, 0.03f, 40, Color.white, 0.2f, true);
            pv.Cylinder(plaza + Vector3.up * 0.03f, 13.7f, 13.7f, 0.03f, 40, Color.white, 0.2f, true);
            pd.Cylinder(plaza + Vector3.up * 0.045f, 5.8f, 5.8f, 0.03f, 32, Color.white, 0.2f, true);

            // avenues: gate -> plaza -> palace steps, and the east-west cross street
            pv.Ribbon(new List<Vector3> { new Vector3(0, 0.05f, -30f), new Vector3(0, 0.05f, -22f), new Vector3(0, 0.05f, -14f), new Vector3(0, 0.05f, -8f) }, 7.0f, Color.white, 0.18f);
            pv.Ribbon(new List<Vector3> { new Vector3(0, 0.05f, -8f), new Vector3(0, 0.05f, 0f), new Vector3(0, 0.05f, 4f) }, 7.0f, Color.white, 0.18f);
            pv.Ribbon(new List<Vector3> { new Vector3(-36f, 0.05f, -8f), new Vector3(-24f, 0.05f, -8f), new Vector3(-14f, 0.05f, -8f) }, 5.2f, Color.white, 0.18f);
            pv.Ribbon(new List<Vector3> { new Vector3(14f, 0.05f, -8f), new Vector3(24f, 0.05f, -8f), new Vector3(36f, 0.05f, -8f) }, 5.2f, Color.white, 0.18f);

            // fountain: octagonal basin, water, pedestal, upper bowl, finial
            sl.Cylinder(plaza + Vector3.up * 0.02f, 5.4f, 5.2f, 1.05f, 8, Color.white, 0.18f, true);
            bank["paving_dark"].Cylinder(plaza + Vector3.up * 0.86f, 4.75f, 4.75f, 0.06f, 24, Color.white, 0.3f, true);
            bank["water"].Cylinder(plaza + Vector3.up * 0.93f, 4.6f, 4.6f, 0.06f, 24, Color.white, 0.3f, true);
            sl.Cylinder(plaza + Vector3.up * 0.9f, 1.2f, 0.95f, 2.5f, 12, Color.white, 0.2f, false);
            sl.Cylinder(plaza + Vector3.up * 3.4f, 1.05f, 2.15f, 0.5f, 16, Color.white, 0.2f, true);
            bank["water"].Cylinder(plaza + Vector3.up * 3.82f, 1.95f, 1.95f, 0.05f, 16, Color.white, 0.3f, true);
            sl.Cylinder(plaza + Vector3.up * 3.9f, 0.55f, 0.32f, 1.5f, 10, Color.white, 0.2f, false);
            gd.Sphere(plaza + Vector3.up * 5.55f, 0.36f, 8, 6, Color.white);
            gd.Cylinder(plaza + Vector3.up * 5.75f, 0.14f, 0f, 0.9f, 6, Color.white, 0.3f, false);

            // market stalls around the plaza: poles, cloth canopy, counter, crates
            float[] stallAngles = { 20f, 70f, 110f, 160f, 200f, 250f, 290f, 340f };
            for (int i = 0; i < stallAngles.Length; i++)
            {
                float a = stallAngles[i] * Mathf.Deg2Rad;
                Vector3 p = plaza + new Vector3(Mathf.Cos(a) * 10.8f, 0f, Mathf.Sin(a) * 10.8f);
                float yaw = -stallAngles[i] + 90f;
                bool crimson = i % 2 == 0;
                for (int c = -1; c <= 1; c += 2)
                {
                    for (int r = -1; r <= 1; r += 2)
                        bank["wood"].Cylinder(p + new Vector3(c * 1.4f, 0f, r * 0.95f), 0.07f, 0.06f, 2.5f, 5, Color.white, 0.3f, false);
                }
                bank[crimson ? "cloth_crimson" : "cloth_turquoise"].Box(p + Vector3.up * 2.62f, new Vector3(3.5f, 0.12f, 2.5f), yaw, Color.white, 0.3f, 6f);
                bank["wood_dark"].Box(p + new Vector3(0f, 0.72f, -0.5f), new Vector3(2.9f, 0.9f, 0.7f), yaw, Color.white, 0.3f);
                bank["cloth_gold"].Box(p + new Vector3(0.5f, 1.22f, -0.5f), new Vector3(1.0f, 0.14f, 0.6f), yaw, Color.white, 0.3f);
                bank["crates"].Box(p + new Vector3(-1.5f, 0.32f, 0.9f), new Vector3(0.62f, 0.62f, 0.62f), yaw + 12f, Color.white, 0.3f);
                bank["crates"].Box(p + new Vector3(-1.7f, 0.28f, 0.4f), new Vector3(0.5f, 0.5f, 0.5f), yaw - 8f, Color.white, 0.3f);
            }
        }

        // ------------------------------------------------- outside set dressing
        void BuildOutsideProps(MeshBank bank)
        {
            // street lamps inside the walls
            Vector3[] lamps = {
                new Vector3(-4.6f, 0, -26f), new Vector3(4.6f, 0, -26f),
                new Vector3(-4.6f, 0, -19f), new Vector3(4.6f, 0, -19f),
                new Vector3(-4.6f, 0, -12f), new Vector3(4.6f, 0, -12f),
                new Vector3(-11f, 0, -10.6f), new Vector3(11f, 0, -10.6f),
                new Vector3(-22f, 0, -10.6f), new Vector3(22f, 0, -10.6f),
                new Vector3(-30f, 0, -10.6f), new Vector3(30f, 0, -10.6f),
                new Vector3(-11f, 0, -5.4f), new Vector3(11f, 0, -5.4f),
                new Vector3(-22f, 0, -5.4f), new Vector3(22f, 0, -5.4f),
            };
            foreach (var p in lamps)
            {
                bank["wood_dark"].Cylinder(p, 0.14f, 0.10f, 3.0f, 6, Color.white, 0.3f, true);
                bank["glow_lamp"].Box(p + Vector3.up * 3.25f, new Vector3(0.46f, 0.6f, 0.46f), 0, Color.white, 0.3f);
                bank["gold"].Cone(p + Vector3.up * 3.55f, 0.42f, 0.36f, 4, Color.white, 0.3f);
            }
            // outside: cypress and palm groves, farm plots, village houses
            var rng = new System.Random(20261229);
            for (int i = 0; i < 110; i++)
            {
                float ang = (float)rng.NextDouble() * Mathf.PI * 2f;
                float rad = 44f + (float)rng.NextDouble() * 62f;
                float x = Mathf.Cos(ang) * rad, z = Mathf.Sin(ang) * rad;
                if (Mathf.Abs(x - RiverCenterX) < RiverHalfWidth + 3f) continue;
                if (x > -42f && x < 42f && z > -38f && z < 38f) continue;
                float y = GroundHeight(x, z);
                int kind = rng.Next(100);
                // placeholder markers are replaced by real meshes in BuildLifeScenery
                _scenery.Add(new ScenerySpot { x = x, y = y, z = z, kind = kind, seed = i });
            }
            // farms south-west of the gate (earth beds with wheat strips)
            for (int i = 0; i < 4; i++)
            {
                float fx = -52f - i * 0.5f, fz = -46f - i * 8.5f;
                float y = GroundHeight(fx, fz);
                bank["earth"].Box(new Vector3(fx, y + 0.08f, fz), new Vector3(18f, 0.16f, 7.0f), 12f, Color.white, 0.2f);
                for (int r = -2; r <= 2; r++)
                    bank["wheat"].Box(new Vector3(fx + r * 0.1f, y + 0.35f, fz + r * 1.3f), new Vector3(16.5f, 0.5f, 0.75f), 12f, Color.white, 0.2f);
            }
        }

        struct ScenerySpot { public float x, y, z; public int kind, seed; }
        readonly List<ScenerySpot> _scenery = new List<ScenerySpot>();

        void BuildSceneryMeshes()
        {
            // Everything static outside the walls is appended into shared builders:
            // one draw call for all cypress/palm trees, one set of meshes for the village.
            var trees = new MeshBank();
            var houses = new MeshBank();
            foreach (var s in _scenery)
            {
                if (s.kind < 62)
                {
                    KhiyarFigures.Append(trees["vertex"], KhiyarFigures.Cypress(s.seed), new Vector3(s.x, s.y, s.z),
                        (s.seed * 37) % 360, 0.85f + (s.seed % 6) * 0.09f);
                }
                else if (s.kind < 82)
                {
                    KhiyarFigures.Append(trees["vertex"], KhiyarFigures.Palm(s.seed), new Vector3(s.x, s.y, s.z),
                        (s.seed * 47) % 360, 0.9f + (s.seed % 4) * 0.12f);
                }
                else
                {
                    float y = s.y;
                    float w = 5.4f + (s.seed % 4) * 0.7f, h = 3.4f + (s.seed % 3) * 0.5f;
                    float yaw = (s.seed * 23) % 360;
                    houses["plaster"].Box(new Vector3(s.x, y + h * 0.5f, s.z), new Vector3(w, h, w * 0.85f), yaw, Color.white, 0.22f);
                    houses["plaster"].Box(new Vector3(s.x, y + h + 0.25f, s.z), new Vector3(w + 0.4f, 0.5f, w * 0.85f + 0.4f), yaw, Color.white, 0.3f);
                }
            }
            trees.Flush(StageRoot, "SceneryTrees");
            houses.Flush(StageRoot, "VillageHouses");
        }

        // -------------------------------------------------------------- water
        void BuildWater()
        {
            var b = new MeshBuilder();
            float x0 = RiverCenterX - RiverHalfWidth - 2f, x1 = RiverCenterX + RiverHalfWidth + 2f;
            float z0 = -130f, z1 = 130f, y = -0.55f;
            b.QuadCS(new Vector3((x0 + x1) * 0.5f, y, (z0 + z1) * 0.5f), new Vector3(1, 0, 0), new Vector3(0, 0, 1), (x1 - x0) * 0.5f, (z1 - z0) * 0.5f, 1f, 1f, Color.white);
            var mesh = new Mesh { name = "CityRiver" };
            mesh.SetVertices(b.V); mesh.SetNormals(b.N); mesh.SetUVs(0, b.UV); mesh.SetColors(b.C); mesh.SetTriangles(b.T, 0);
            mesh.RecalculateBounds();
            var go = new GameObject("River");
            go.transform.SetParent(StageRoot, false);
            go.AddComponent<MeshFilter>().sharedMesh = mesh;
            var mr = go.AddComponent<MeshRenderer>();
            mr.sharedMaterial = KhiyarMaterials.Get("water");
            mr.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;

            // stone bridge across the river at z = -14
            var bank = new MeshBank();
            var st = bank["stone"];
            st.Box(new Vector3(RiverCenterX, 0.9f, -14f), new Vector3(RiverHalfWidth * 2f + 8f, 0.9f, 6.0f), 0, Color.white, 0.2f);
            for (int i = -3; i <= 3; i++)
            {
                st.Box(new Vector3(RiverCenterX + i * 4.2f, 0.2f, -14f), new Vector3(2.2f, 1.6f, 5.2f), 0, Color.white, 0.24f);
                st.Box(new Vector3(RiverCenterX + i * 4.2f, 1.8f, -11.3f), new Vector3(0.5f, 0.9f, 0.5f), 0, Color.white, 0.3f);
                st.Box(new Vector3(RiverCenterX + i * 4.2f, 1.8f, -16.7f), new Vector3(0.5f, 0.9f, 0.5f), 0, Color.white, 0.3f);
            }
            bank.Flush(StageRoot, "Bridge");
        }

        // ------------------------------------------------------------ banners
        void BuildBanners()
        {
            // Batched: cloth merged per colour (the shader waves by world position),
            // poles merged into the shared vertex-colour mesh bank.
            Color crimson = new Color(0.72f, 0.15f, 0.14f, 1f);
            Color turquoise = new Color(0.13f, 0.56f, 0.62f, 1f);
            string crimsonKey = "banner_" + ColorUtility.ToHtmlStringRGB(crimson);
            string turquoiseKey = "banner_" + ColorUtility.ToHtmlStringRGB(turquoise);
            var banners = new MeshBank();
            var poles = new MeshBank();
            float hz = 30f, hw = 36f;

            void AddBanner(Vector3 basePos, float poleH, float width, float height, bool crimsonFlag, float yaw)
            {
                var builder = banners[crimsonFlag ? crimsonKey : turquoiseKey];
                KhiyarFigures.AppendCloth(builder, basePos, poleH, width, height, yaw);
                KhiyarFigures.AppendPole(poles["vertex"], basePos, poleH);
            }

            // gate banners facing the camera (-Z)
            AddBanner(new Vector3(-5.0f, 0f, -31.9f), 9.2f, 1.7f, 3.6f, true, 0f);
            AddBanner(new Vector3(5.0f, 0f, -31.9f), 9.2f, 1.7f, 3.6f, false, 0f);
            // wall tower banners (base on the walkway)
            float[] wx = { -22f, 22f, -20f, 0f, 20f };
            for (int i = 0; i < wx.Length; i++)
                AddBanner(new Vector3(wx[i] + 1.4f, 8.4f, -hz - 1.2f), 4.2f, 1.3f, 2.8f, i % 2 == 0, 0f);
            // palace iwan corner banners
            AddBanner(new Vector3(-5.2f, 16.9f, 5.2f), 5.0f, 1.5f, 3.2f, false, 0f);
            AddBanner(new Vector3(5.2f, 16.9f, 5.2f), 5.0f, 1.5f, 3.2f, true, 0f);
            // corner tower banners
            AddBanner(new Vector3(-hw + 2.2f, 12.0f, -hz + 2.2f), 4.6f, 1.4f, 3.0f, true, 20f);
            AddBanner(new Vector3(hw - 2.2f, 12.0f, -hz + 2.2f), 4.6f, 1.4f, 3.0f, false, -20f);

            banners.Flush(StageRoot, "Banners", false, false);
            poles.Flush(StageRoot, "BannerPoles");
        }

        // ----------------------------------------------------------- particles
        Material ParticleMaterial(string texture)
        {
            var sh = Shader.Find("Sprites/Default");
            if (sh == null) sh = Shader.Find("Legacy Shaders/Particles/Alpha Blended");
            var m = new Material(sh);
            m.mainTexture = KhiyarMaterials.Tex(texture);
            return m;
        }

        ParticleSystem MakeParticles(string name, Vector3 pos, string tex, float rate, float lifetime, float speed, float size, float radius, Color tint)
        {
            var go = new GameObject(name);
            go.transform.SetParent(StageRoot, false);
            go.transform.position = pos;
            var ps = go.AddComponent<ParticleSystem>();
            ps.Stop(true, ParticleSystemStopBehavior.StopEmittingAndClear);
            var main = ps.main;
            main.loop = true;
            main.playOnAwake = true;
            main.startLifetime = lifetime;
            main.startSpeed = speed;
            main.startSize = size;
            main.startColor = tint;
            main.maxParticles = 160;
            main.simulationSpace = ParticleSystemSimulationSpace.World;
            main.startRotation = new ParticleSystem.MinMaxCurve(0f, Mathf.PI * 2f);
            var em = ps.emission;
            em.enabled = true;
            em.rateOverTime = KhiyarBoot.WeakProfile ? rate * 0.5f : rate;
            var shape = ps.shape;
            shape.enabled = true;
            shape.shapeType = ParticleSystemShapeType.Cone;
            shape.angle = 12f;
            shape.radius = radius;
            shape.rotation = new Vector3(-90f, 0f, 0f);
            var colOverLife = ps.colorOverLifetime;
            colOverLife.enabled = true;
            var grad = new Gradient();
            grad.SetKeys(new[] { new GradientColorKey(Color.white, 0f), new GradientColorKey(Color.white, 1f) },
                new[] { new GradientAlphaKey(0.85f, 0f), new GradientAlphaKey(0.0f, 1f) });
            colOverLife.color = grad;
            var sizeOverLife = ps.sizeOverLifetime;
            sizeOverLife.enabled = true;
            sizeOverLife.size = new ParticleSystem.MinMaxCurve(1f, new AnimationCurve(new Keyframe(0f, 0.4f), new Keyframe(1f, 1.5f)));
            var renderer = go.GetComponent<ParticleSystemRenderer>();
            renderer.sharedMaterial = ParticleMaterial(tex);
            renderer.renderMode = ParticleSystemRenderMode.Billboard;
            ps.Play();
            _particles.Add(ps);
            return ps;
        }

        void BuildParticles()
        {
            // fountain spray (two jets: central + ring)
            MakeParticles("FountainSpray", new Vector3(0f, 4.1f, -8f), "fx_spray", 26f, 1.6f, 2.4f, 0.5f, 0.25f, new Color(0.86f, 0.95f, 1f, 0.9f));
            MakeParticles("FountainRing", new Vector3(0f, 1.15f, -8f), "fx_spray", 14f, 1.2f, 1.1f, 0.4f, 3.6f, new Color(0.86f, 0.95f, 1f, 0.75f));
            // chimney smoke from the houses on the west side
            MakeParticles("ForgeSmoke", new Vector3(-22f, 6.8f, -16.5f), "fx_smoke", 5f, 4.5f, 1.2f, 2.0f, 0.3f, new Color(0.72f, 0.70f, 0.68f, 0.40f));
            MakeParticles("KitchenSmoke", new Vector3(22f, 6.4f, 0.5f), "fx_smoke", 4f, 4.0f, 1.0f, 1.7f, 0.3f, new Color(0.74f, 0.72f, 0.70f, 0.32f));
        }

        // ------------------------------------------------------ camera + light
        void SetupCameraAndLight()
        {
            var camGo = new GameObject("CityCamera");
            camGo.transform.SetParent(StageRoot, false);
            camGo.tag = "MainCamera";
            StageCamera = camGo.AddComponent<Camera>();
            StageCamera.fieldOfView = 32f;
            StageCamera.nearClipPlane = 0.4f;
            StageCamera.farClipPlane = 800f;
            StageCamera.clearFlags = CameraClearFlags.Skybox;
            StageCamera.allowMSAA = true;
            camGo.AddComponent<AudioListener>();
            ApplyCamera();

            var sunGo = new GameObject("Sun");
            sunGo.transform.SetParent(StageRoot, false);
            Sun = sunGo.AddComponent<Light>();
            Sun.type = LightType.Directional;
            Sun.color = new Color(1.0f, 0.93f, 0.80f);
            Sun.intensity = 1.32f;
            Sun.shadows = LightShadows.Soft;
            Sun.shadowStrength = 0.80f;
            Sun.shadowBias = 0.04f;
            Sun.shadowNormalBias = 0.35f;
            sunGo.transform.rotation = Quaternion.Euler(47f, -42f, 0f);
            Sun.shadowCustomResolution = KhiyarBoot.WeakProfile ? 1024 : 2048;

            var fillGo = new GameObject("SkyFill");
            fillGo.transform.SetParent(StageRoot, false);
            var fill = fillGo.AddComponent<Light>();
            fill.type = LightType.Directional;
            fill.color = new Color(0.55f, 0.68f, 0.96f);
            fill.intensity = 0.30f;
            fill.shadows = LightShadows.None;
            fillGo.transform.rotation = Quaternion.Euler(32f, 140f, 0f);

            RenderSettings.ambientMode = UnityEngine.Rendering.AmbientMode.Trilight;
            RenderSettings.ambientSkyColor = new Color(0.52f, 0.62f, 0.80f);
            RenderSettings.ambientEquatorColor = new Color(0.62f, 0.60f, 0.55f);
            RenderSettings.ambientGroundColor = new Color(0.30f, 0.26f, 0.20f);
            RenderSettings.fog = true;
            RenderSettings.fogMode = FogMode.ExponentialSquared;
            RenderSettings.fogDensity = 0.0019f;
            RenderSettings.fogColor = new Color(0.74f, 0.82f, 0.92f);
            var skyShader = Shader.Find("Skybox/Procedural");
            if (skyShader != null)
            {
                var sky = new Material(skyShader);
                sky.SetFloat("_SunSize", 0.048f);
                sky.SetFloat("_SunSizeConvergence", 5f);
                sky.SetFloat("_AtmosphereThickness", 0.90f);
                sky.SetColor("_SkyTint", new Color(0.52f, 0.66f, 0.86f));
                sky.SetColor("_GroundColor", new Color(0.58f, 0.54f, 0.46f));
                sky.SetFloat("_Exposure", 1.25f);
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
            // distance culling (LOD): zoomed-out views drop the agents and particle
            // systems; they come back as soon as the camera returns to city range
            bool near = _camDistance <= 138f;
            if (_lifeHost != null && _lifeHost.activeSelf != near) _lifeHost.SetActive(near);
            bool fxOn = _camDistance <= 165f;
            for (int i = 0; i < _particles.Count; i++)
            {
                if (_particles[i] != null && _particles[i].gameObject.activeSelf != fxOn)
                    _particles[i].gameObject.SetActive(fxOn);
            }
        }

        /// <summary>Slow cinematic orbit behind the living title menu (animated menus).</summary>
        public void MenuOrbit(float time)
        {
            if (StageCamera == null) return;
            _camTarget = new Vector3(-2f + Mathf.Sin(time * 0.07f) * 4f, 9.5f + Mathf.Sin(time * 0.25f) * 0.8f, 4f);
            _camAzimuth = 24f + Mathf.Sin(time * 0.11f) * 48f;
            _camElevation = 27f + Mathf.Sin(time * 0.17f) * 4f;
            _camDistance = 96f - Mathf.Sin(time * 0.09f) * 10f;
            ApplyCamera();
        }

        public void FrameForCapture()
        {
            _camTarget = new Vector3(-2f, 10f, 4f);
            _camDistance = 104f;
            _camAzimuth = 24f;
            _camElevation = 36f;
            ApplyCamera();
        }

        void Update()
        {
            if (StageCamera == null || !gameObject.activeInHierarchy) return;
            // gentle camera drift + keyboard pan/zoom (interactive play)
            _camAzimuth = 24f + Mathf.Sin(Time.time * 0.07f) * 1.6f;
            float panX = Input.GetAxisRaw("Horizontal");
            float panZ = Input.GetAxisRaw("Vertical");
            if (Mathf.Abs(panX) > 0.01f || Mathf.Abs(panZ) > 0.01f)
            {
                _camTarget += new Vector3(panX, 0f, panZ) * (28f * Time.deltaTime);
                _camTarget.x = Mathf.Clamp(_camTarget.x, -50f, 50f);
                _camTarget.z = Mathf.Clamp(_camTarget.z, -44f, 44f);
            }
            float scroll = Input.mouseScrollDelta.y;
            if (Mathf.Abs(scroll) > 0.01f)
                _camDistance = Mathf.Clamp(_camDistance - scroll * 8f, 46f, 150f);
            ApplyCamera();
        }

        void Start()
        {
            BuildSceneryMeshes();
        }
    }
}
