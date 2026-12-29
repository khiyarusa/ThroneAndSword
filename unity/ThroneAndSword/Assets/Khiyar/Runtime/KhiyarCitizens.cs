// Throne and Sword — Unity client. City life: strolling citizens on the plaza
// and avenues, market browsers, wall guards, mounted riders on the gate road and
// birds circling the great dome — every agent walks a real ground route.

using System.Collections.Generic;
using UnityEngine;

namespace Khiyar
{
    public class KhiyarCitizens : MonoBehaviour
    {
        class Walker
        {
            public Transform tr;
            public List<Vector3> path;
            public float t;
            public float speed;
            public float phase;
            public float stepHz;
            public float bobAmp;
            public float baseY;
            public bool flying;
            public float flyRadius;
            public float flyCenterX, flyCenterZ, flyHeight, flyOmega;
            public float flyAngle;
        }

        readonly List<Walker> _walkers = new List<Walker>();

        public int Walkers => _walkers.Count;

        public static KhiyarCitizens Attach(GameObject host, Transform parent)
        {
            var c = host.AddComponent<KhiyarCitizens>();
            c.Build(parent);
            return c;
        }

        static List<Vector3> CircleRoute(float cx, float cz, float radius, int points, float y, float startAngle = 0f, bool reverse = false)
        {
            var list = new List<Vector3>();
            for (int i = 0; i < points; i++)
            {
                float a = (startAngle + i * (360f / points)) * Mathf.Deg2Rad;
                list.Add(new Vector3(cx + Mathf.Cos(a) * radius, y, cz + Mathf.Sin(a) * radius));
            }
            if (reverse) list.Reverse();
            return list;
        }

        static List<Vector3> LineRoute(Vector3 a, Vector3 b, float jitterX, float y)
        {
            var p0 = new Vector3(a.x + jitterX, y, a.z);
            var p1 = new Vector3(b.x + jitterX, y, b.z);
            return new List<Vector3> { p0, p1, p0 };   // walk there and back, no teleport
        }

        static List<Vector3> ClosedLoop(params Vector3[] pts)
        {
            return new List<Vector3>(pts);
        }

        void AddPerson(Transform parent, List<Vector3> path, float speed, int variant, bool guard, bool archer, float scale, float startT, bool pingPong = true, float height = 1.75f)
        {
            var mesh = KhiyarFigures.Person(variant, guard, archer, height);
            Vector3 start = path.Count > 0 ? path[0] : Vector3.zero;
            var go = KhiyarFigures.Spawn(parent, mesh, start, 0f, scale, true, true, guard ? "Guard" : "Citizen");
            var w = new Walker
            {
                tr = go.transform,
                path = path,
                t = startT,
                speed = speed,
                phase = (variant * 1.7f) % 6.28f,
                stepHz = 5.4f + (variant % 3) * 0.5f,
                bobAmp = 0.055f,
                baseY = start.y,
                flying = false,
            };
            _walkers.Add(w);
        }

        void AddRider(Transform parent, List<Vector3> path, float speed, int variant, bool commander, float startT)
        {
            var mesh = KhiyarFigures.HorseRider(variant, commander);
            Vector3 start = path.Count > 0 ? path[0] : Vector3.zero;
            var go = KhiyarFigures.Spawn(parent, mesh, start, 0f, 1f, true, true, commander ? "CommanderRider" : "Rider");
            _walkers.Add(new Walker
            {
                tr = go.transform,
                path = path,
                t = startT,
                speed = speed,
                phase = variant * 1.1f,
                stepHz = 3.4f,
                bobAmp = 0.07f,
                baseY = start.y,
            });
        }

        void AddBird(Transform parent, float cx, float cz, float radius, float height, float omega, float startAngle)
        {
            var bank = new MeshBuilder();
            Color dark = new Color(0.12f, 0.12f, 0.14f);
            bank.Box(Vector3.zero, new Vector3(0.26f, 0.14f, 0.62f), 0, dark);
            bank.Box(new Vector3(-0.62f, 0.06f, 0f), new Vector3(1.0f, 0.05f, 0.30f), -18f, dark, 0.3f, 0f);
            bank.Box(new Vector3(0.62f, 0.06f, 0f), new Vector3(1.0f, 0.05f, 0.30f), 18f, dark, 0.3f, 0f);
            var mesh = new Mesh { name = "Bird" };
            mesh.SetVertices(bank.V); mesh.SetNormals(bank.N); mesh.SetUVs(0, bank.UV); mesh.SetColors(bank.C); mesh.SetTriangles(bank.T, 0);
            mesh.RecalculateBounds();
            var go = KhiyarFigures.Spawn(parent, mesh, new Vector3(cx + radius, height, cz), 0f, 1f, false, false, "Bird");
            _walkers.Add(new Walker
            {
                tr = go.transform,
                path = null,
                phase = startAngle,
                flying = true,
                flyCenterX = cx,
                flyCenterZ = cz,
                flyRadius = radius,
                flyHeight = height,
                flyOmega = omega,
                flyAngle = startAngle,
            });
        }

        static Vector3 Sample(List<Vector3> path, float t)
        {
            if (path.Count == 0) return Vector3.zero;
            if (path.Count == 1) return path[0];
            float total = 0f;
            for (int i = 0; i + 1 < path.Count; i++) total += Vector3.Distance(path[i], path[i + 1]);
            float target = Mathf.Repeat(t, 1f) * total;
            for (int i = 0; i + 1 < path.Count; i++)
            {
                float seg = Vector3.Distance(path[i], path[i + 1]);
                if (target <= seg || i + 2 == path.Count)
                {
                    float k = seg > 1e-4f ? Mathf.Clamp01(target / seg) : 0f;
                    return Vector3.Lerp(path[i], path[i + 1], k);
                }
                target -= seg;
            }
            return path[path.Count - 1];
        }

        void Build(Transform parent)
        {
            var life = new GameObject("CityLife");
            life.transform.SetParent(parent, false);

            // Weak-phone profile spawns a lighter crowd (same routes, fewer agents).
            bool weak = KhiyarBoot.WeakProfile;
            int strollers = weak ? 6 : 12;
            int walkers = weak ? 6 : 12;
            int crossers = weak ? 4 : 8;
            int browsers = weak ? 4 : 6;
            int archers = weak ? 2 : 4;
            int guards = weak ? 4 : 6;
            int birds = weak ? 5 : 9;

            // ---- plaza strollers (two directions) --------------------------
            for (int i = 0; i < strollers; i++)
            {
                bool rev = i % 2 == 1;
                var route = CircleRoute(0f, -8f, 8.4f + (i % 3) * 0.9f, 20, 0.03f, i * 31f, rev);
                AddPerson(life.transform, route, 0.85f + (i % 4) * 0.12f, i, false, false, 0.94f + (i % 3) * 0.05f, i * 0.083f);
            }
            // ---- gate avenue walkers (both directions) ---------------------
            for (int i = 0; i < walkers; i++)
            {
                float jitter = (i % 2 == 0 ? -1f : 1f) * (1.1f + (i % 3) * 0.9f);
                var route = LineRoute(new Vector3(0f, 0.05f, -29f), new Vector3(0f, 0.05f, -11f), jitter, 0.05f);
                AddPerson(life.transform, route, 0.9f + (i % 5) * 0.1f, i + 3, false, false, 0.92f + (i % 4) * 0.05f, (i * 0.137f) + 0.1f);
            }
            // ---- cross-street walkers --------------------------------------
            for (int i = 0; i < crossers; i++)
            {
                bool east = i % 2 == 0;
                float jitter = (i % 3 - 1) * 1.0f;
                var route = LineRoute(new Vector3(east ? -33f : 33f, 0.05f, -8f), new Vector3(east ? -15f : 15f, 0.05f, -8f), jitter, 0.06f);
                AddPerson(life.transform, route, 0.8f + (i % 3) * 0.12f, i + 11, false, false, 0.9f + (i % 3) * 0.06f, i * 0.16f);
            }
            // ---- market browsers around the stalls --------------------------
            for (int i = 0; i < browsers; i++)
            {
                float baseA = (20f + i * 55f) * Mathf.Deg2Rad;
                float cx = Mathf.Cos(baseA) * 10.8f, cz = -8f + Mathf.Sin(baseA) * 10.8f;
                var route = CircleRoute(cx, cz, 2.2f, 9, 0.04f, i * 40f, i % 2 == 0);
                AddPerson(life.transform, route, 0.55f + (i % 2) * 0.15f, i + 21, false, false, 0.9f, i * 0.2f);
            }
            // ---- archers practising in the yard by the west gate -------------
            for (int i = 0; i < archers; i++)
            {
                var route = CircleRoute(-27f, 5f, 3.0f, 8, 0.04f, i * 70f, i % 2 == 0);
                AddPerson(life.transform, route, 0.35f, i + 30, false, true, 1.0f, i * 0.25f);
            }
            // ---- wall guards patrolling the rampart (closed loop) -----------
            var wallLoop = ClosedLoop(
                new Vector3(-33f, 8.05f, -27.2f), new Vector3(33f, 8.05f, -27.2f),
                new Vector3(33f, 8.05f, 27.2f), new Vector3(-33f, 8.05f, 27.2f),
                new Vector3(-33f, 8.05f, -27.2f));
            for (int i = 0; i < guards; i++)
                AddPerson(life.transform, wallLoop, 1.15f, i + 40, true, false, 1.02f, i / (float)guards, false);
            // pair of gate sentries pacing in front of the gate arch
            var gatePace = LineRoute(new Vector3(-3.4f, 0.05f, -32.4f), new Vector3(3.4f, 0.05f, -32.4f), 0f, 0.05f);
            AddPerson(life.transform, gatePace, 0.5f, 46, true, false, 1.05f, 0.0f);
            AddPerson(life.transform, gatePace, 0.5f, 47, true, false, 1.05f, 0.5f);

            // ---- mounted riders: commander through the gate to the bridge ----
            var ride = ClosedLoop(
                new Vector3(0f, 0.05f, -24f), new Vector3(0f, 0.05f, -31f), new Vector3(10f, 0.05f, -32f),
                new Vector3(30f, 0.05f, -20f), new Vector3(48f, 0.7f, -14.5f), new Vector3(66f, 1.4f, -14f),
                new Vector3(84f, 0.7f, -14f), new Vector3(66f, 1.4f, -14f), new Vector3(48f, 0.7f, -14.5f),
                new Vector3(30f, 0.05f, -20f), new Vector3(10f, 0.05f, -32f), new Vector3(0f, 0.05f, -31f));
            AddRider(life.transform, ride, 2.2f, 1, true, 0.12f);
            AddRider(life.transform, ride, 2.0f, 4, false, 0.55f);

            // ---- birds circling the great dome -------------------------------
            for (int i = 0; i < birds; i++)
                AddBird(life.transform, 0f, 16f, 16f + (i % 3) * 6f, 34f + (i % 4) * 3.4f, 0.22f + (i % 3) * 0.05f, i * 0.7f);

            // ---- a pair of camels / carts parked near the market ------------
            for (int i = 0; i < 2; i++)
            {
                var cart = KhiyarFigures.Person(50 + i, false, false, 1.8f);
                KhiyarFigures.Spawn(life.transform, cart, new Vector3(-13.5f + i * 27f, 0.05f, -13.5f), i * 180f, 1f, true, true, "IdleTrader");
            }
        }

        void Update()
        {
            // Weak-phone profile: advance half the walkers per frame (dt doubled),
            // halving the per-frame animation cost while keeping the same motion speed.
            bool weak = KhiyarBoot.WeakProfile;
            float dt = Time.deltaTime * (weak ? 2f : 1f);
            int parity = Time.frameCount & 1;
            for (int i = 0; i < _walkers.Count; i++)
            {
                if (weak && (i & 1) != parity) continue;
                var w = _walkers[i];
                if (w.tr == null) continue;
                if (w.flying)
                {
                    w.flyAngle += w.flyOmega * dt;
                    float a = w.flyAngle;
                    Vector3 p = new Vector3(w.flyCenterX + Mathf.Cos(a) * w.flyRadius, w.flyHeight + Mathf.Sin(a * 2.3f) * 1.2f, w.flyCenterZ + Mathf.Sin(a) * w.flyRadius);
                    w.tr.position = p;
                    w.tr.rotation = Quaternion.Euler(Mathf.Sin(Time.time * 3.1f + w.phase) * 8f, 90f - a * Mathf.Rad2Deg, 0f);
                    continue;
                }
                if (w.path == null || w.path.Count < 2) continue;
                w.t += dt * w.speed / Mathf.Max(1f, PathLength(w.path));
                if (w.t > 1f) w.t -= Mathf.Floor(w.t);
                Vector3 pos = Sample(w.path, w.t);
                Vector3 ahead = Sample(w.path, Mathf.Repeat(w.t + 0.01f, 1f));
                Vector3 dir = ahead - pos;
                if (dir.sqrMagnitude > 1e-5f)
                {
                    float yaw = Mathf.Atan2(dir.x, dir.z) * Mathf.Rad2Deg;
                    w.tr.rotation = Quaternion.Euler(0f, yaw, 0f);
                }
                float bob = Mathf.Abs(Mathf.Sin(Time.time * w.stepHz + w.phase)) * w.bobAmp;
                w.tr.position = new Vector3(pos.x, pos.y + bob, pos.z);
            }
        }

        static float PathLength(List<Vector3> path)
        {
            float total = 0f;
            for (int i = 0; i + 1 < path.Count; i++) total += Vector3.Distance(path[i], path[i + 1]);
            return total;
        }
    }
}
