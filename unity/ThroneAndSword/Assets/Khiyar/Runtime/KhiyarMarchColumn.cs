// Throne and Sword — Unity client. Ordered march column on the 3D world map:
// the commander rides at the front (horse, cape, lance, banner, selection
// ring), with ranked blocks of troops behind by arm — infantry, archers,
// cavalry, then the siege engine — marching along the real road spline and
// obeying the alliance territory rule (a column stops at a hostile border).

using System.Collections.Generic;
using UnityEngine;

namespace Khiyar
{
    public class KhiyarMarchColumn : MonoBehaviour
    {
        public KhiyarMarchInfo Info;
        List<Vector2> _road;
        Color _color;
        int _alliance;
        float _t;
        float _dir = 1f;
        float _speed = 0.0042f;
        float _bobPhase;
        Transform _commander;
        float _minT, _maxT;
        public bool ServerDriven;

        public static KhiyarMarchColumn Create(Transform parent, KhiyarMarchInfo info, List<Vector2> road, Color color)
        {
            var go = new GameObject("March_" + info.id);
            go.transform.SetParent(parent, false);
            var column = go.AddComponent<KhiyarMarchColumn>();
            column.Info = info;
            column._road = road;
            column._color = color;
            column._alliance = info.alliance;
            column._t = Mathf.Clamp01(info.from);
            column._dir = info.to >= info.from ? 1f : -1f;
            column._minT = Mathf.Min(info.from, info.to);
            column._maxT = Mathf.Max(info.from, info.to);
            column._bobPhase = info.id * 1.3f;
            column.Build();
            return column;
        }

        /// <summary>A column driven by the authoritative server snapshot (progress 0..1 along a straight leg).</summary>
        public static KhiyarMarchColumn CreateServerMarch(Transform parent, long id, Vector3 fromWorld, Vector3 toWorld,
            float progress, int infantry, int archer, int cavalry, int siege, int commander, Color color)
        {
            var go = new GameObject("ServerMarch_" + id);
            go.transform.SetParent(parent, false);
            var column = go.AddComponent<KhiyarMarchColumn>();
            column.Info = new KhiyarMarchInfo
            {
                id = (int)(id % 100000),
                alliance = KhiyarWorld.PlayerAlliance,
                commander = commander,
                infantry = infantry,
                archer = archer,
                cavalry = cavalry,
                siege = siege,
            };
            column._road = new List<Vector2> { new Vector2(fromWorld.x, fromWorld.z), new Vector2(toWorld.x, toWorld.z) };
            column._color = color;
            column._alliance = KhiyarWorld.PlayerAlliance;
            column._t = Mathf.Clamp01(progress);
            column._dir = 1f;
            column._minT = 0f;
            column._maxT = 1f;
            column._bobPhase = (float)(id % 7);
            column.ServerDriven = true;
            column.Build();
            return column;
        }

        public void SetProgress(float progress)
        {
            _t = Mathf.Clamp01(progress);
            ApplyPosition(false);
        }

        static Mesh BuildRing(float radius, float width, int seg)
        {
            var b = new MeshBuilder();
            for (int i = 0; i < seg; i++)
            {
                float a0 = (i / (float)seg) * Mathf.PI * 2f;
                float a1 = ((i + 1) / (float)seg) * Mathf.PI * 2f;
                float am = (a0 + a1) * 0.5f;
                Vector3 p0 = new Vector3(Mathf.Cos(a0), 0, Mathf.Sin(a0)) * radius;
                Vector3 p1 = new Vector3(Mathf.Cos(a1), 0, Mathf.Sin(a1)) * radius;
                Vector3 mid = (p0 + p1) * 0.5f;
                Vector3 tangent = (p1 - p0).normalized;
                Vector3 up = new Vector3(-tangent.z, 0, tangent.x);
                b.QuadCS(mid, tangent, up, Vector3.Distance(p0, p1) * 0.5f, width * 0.5f, 0.6f, 1f, Color.white);
            }
            var mesh = new Mesh { name = "SelectionRing" };
            mesh.SetVertices(b.V); mesh.SetNormals(b.N); mesh.SetUVs(0, b.UV); mesh.SetColors(b.C); mesh.SetTriangles(b.T, 0);
            mesh.RecalculateBounds();
            return mesh;
        }

        void PlaceLocal(GameObject go, Vector3 localPos, float yaw = 0f, float scale = 1f)
        {
            go.transform.localPosition = localPos;
            go.transform.localRotation = Quaternion.Euler(0f, yaw, 0f);
            go.transform.localScale = Vector3.one * scale;
        }

        void Build()
        {
            // selection ring on the ground under the commander
            var ringGo = new GameObject("SelectionRing");
            ringGo.transform.SetParent(transform, false);
            ringGo.AddComponent<MeshFilter>().sharedMesh = BuildRing(2.6f, 0.55f, 28);
            var rmr = ringGo.AddComponent<MeshRenderer>();
            rmr.sharedMaterial = KhiyarMaterials.Border(_color);
            rmr.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
            ringGo.transform.localPosition = new Vector3(0f, 0.15f, 0f);
            ringGo.transform.localRotation = Quaternion.Euler(0f, 0f, 0f);

            // commander at the front
            var commander = KhiyarFigures.Spawn(transform, KhiyarFigures.HorseRider(Info.commander, true), Vector3.zero, 0f, 1.25f, true, true, "Commander");
            PlaceLocal(commander, Vector3.zero, 0f, 1.25f);
            _commander = commander.transform;
            // banner over the commander
            var banner = KhiyarFigures.Banner(transform, Vector3.zero, 5.4f, 1.9f, 2.8f, _color, 0f, true, "MarchBanner");
            PlaceLocal(banner, new Vector3(1.1f, 0.4f, 0.4f), 0f, 1f);

            // infantry: 4 files per rank directly behind the commander (max 3 ranks shown)
            int infantryRanks = Mathf.Clamp(Mathf.CeilToInt(Info.infantry / 4f), 1, 3);
            int idx = 0;
            for (int rank = 0; rank < infantryRanks; rank++)
            {
                for (int file = 0; file < 4; file++)
                {
                    if (rank * 4 + file >= Mathf.Max(1, Info.infantry)) break;
                    var mesh = KhiyarFigures.Person(1 + (idx % 6), true, false, 1.78f);
                    var go = KhiyarFigures.Spawn(transform, mesh, Vector3.zero, 0f, 1.08f, true, true, "Infantry");
                    PlaceLocal(go, new Vector3(-1.95f + file * 1.3f, 0f, -3.6f - rank * 2.15f), 0f, 1.08f);
                    idx++;
                }
            }
            float tail = -3.6f - infantryRanks * 2.15f;
            // archers: 3 files per rank behind the infantry (max 2 ranks shown)
            int archerRanks = Mathf.Clamp(Mathf.CeilToInt(Info.archer / 3f), 1, 2);
            if (Info.archer > 0)
            {
                for (int rank = 0; rank < archerRanks; rank++)
                {
                    for (int file = 0; file < 3; file++)
                    {
                        if (rank * 3 + file >= Info.archer) break;
                        var mesh = KhiyarFigures.Person(9 + rank * 3 + file, false, true, 1.74f);
                        var go = KhiyarFigures.Spawn(transform, mesh, Vector3.zero, 0f, 1.04f, true, true, "Archer");
                        PlaceLocal(go, new Vector3(-1.4f + file * 1.4f, 0f, tail - 1.4f - rank * 2.1f), 0f, 1.04f);
                    }
                }
                tail -= archerRanks * 2.1f + 0.8f;
            }
            // cavalry: 2 riders per rank behind the archers (max 2 ranks shown)
            int cavalryRanks = Mathf.Clamp(Mathf.CeilToInt(Info.cavalry / 2f), 1, 2);
            if (Info.cavalry > 0)
            {
                for (int rank = 0; rank < cavalryRanks; rank++)
                {
                    for (int file = 0; file < 2; file++)
                    {
                        if (rank * 2 + file >= Info.cavalry) break;
                        var go = KhiyarFigures.Spawn(transform, KhiyarFigures.HorseRider(2 + rank * 2 + file, false), Vector3.zero, 0f, 1.15f, true, true, "Cavalry");
                        PlaceLocal(go, new Vector3(-1.6f + file * 3.2f, 0f, tail - 2.0f - rank * 2.9f), 0f, 1.15f);
                    }
                }
                tail -= cavalryRanks * 2.9f + 1.2f;
            }
            // siege engine at the tail
            if (Info.siege > 0)
            {
                var siege = KhiyarFigures.Spawn(transform, KhiyarFigures.Catapult(), Vector3.zero, 0f, 0.85f, true, true, "Siege");
                PlaceLocal(siege, new Vector3(0f, 0f, tail - 0.6f), 0f, 0.85f);
            }

            ApplyPosition(true);
        }

        bool CanStand(float t)
        {
            if (_road == null || _road.Count == 0) return true;
            Vector2 p = KhiyarWorld.PointOnPolyline(_road, Mathf.Clamp01(t));
            return KhiyarWorld.I.CanEnter(_alliance, p.x, p.y);
        }

        void ApplyPosition(bool hard)
        {
            if (_road == null || _road.Count == 0) return;
            Vector2 p = KhiyarWorld.PointOnPolyline(_road, _t);
            Vector2 tangent = KhiyarWorld.TangentOnPolyline(_road, _t) * _dir;
            float yaw = Mathf.Atan2(tangent.x, tangent.y) * Mathf.Rad2Deg;
            float y = KhiyarWorld.I.Height(p.x, p.y);
            transform.position = new Vector3(p.x, y, p.y);
            transform.rotation = Quaternion.Euler(0f, yaw, 0f);
            if (_commander != null)
            {
                float bob = Mathf.Abs(Mathf.Sin(Time.time * 3.6f + _bobPhase)) * 0.12f;
                _commander.localPosition = new Vector3(0f, bob, 0f);
            }
        }

        public string ArmySummary()
        {
            int inf = Info.infantry, arc = Info.archer, cav = Info.cavalry, sie = Info.siege;
            return inf + " / " + arc + " / " + cav + " / " + sie;
        }

        void Update()
        {
            if (ServerDriven) return;
            if (_road == null || _road.Count == 0) return;
            float step = _speed * Time.deltaTime;
            float next = _t + step * _dir;
            // territorial rule: do not cross into a foreign alliance's ground
            if (next < _minT || next > _maxT)
            {
                _dir = -_dir;
            }
            else if (!CanStand(next))
            {
                _dir = -_dir;
            }
            else
            {
                _t = next;
            }
            ApplyPosition(false);
        }
    }
}
