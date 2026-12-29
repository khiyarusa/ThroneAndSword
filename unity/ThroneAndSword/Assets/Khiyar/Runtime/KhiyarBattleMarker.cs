// Throne and Sword — Unity client. Live battle marker on the 3D world map for
// every entry of snapshot.battles: two facing formations (royal attackers in
// turquoise, defenders in crimson), glowing ground rings, a spinning crossed-
// swords sigil and strength bars sized from the live troop totals.

using UnityEngine;

namespace Khiyar
{
    public class KhiyarBattleMarker : MonoBehaviour
    {
        public long BattleId;
        Transform _sigil;
        Transform _attackerBar, _defenderBar;
        float _attackerWidth = 4.4f, _defenderWidth = 4.4f;
        ParticleSystem _sparks;
        float _phase;

        static Mesh RingMesh(float radius, float width, int seg)
        {
            var b = new MeshBuilder();
            for (int i = 0; i < seg; i++)
            {
                float a0 = (i / (float)seg) * Mathf.PI * 2f, a1 = ((i + 1) / (float)seg) * Mathf.PI * 2f;
                Vector3 p0 = new Vector3(Mathf.Cos(a0), 0f, Mathf.Sin(a0)) * radius;
                Vector3 p1 = new Vector3(Mathf.Cos(a1), 0f, Mathf.Sin(a1)) * radius;
                Vector3 mid = (p0 + p1) * 0.5f;
                Vector3 tangent = (p1 - p0).normalized;
                Vector3 up = new Vector3(-tangent.z, 0f, tangent.x);
                b.QuadCS(mid, tangent, up, Vector3.Distance(p0, p1) * 0.5f, width * 0.5f, 0.6f, 1f, Color.white);
            }
            var mesh = new Mesh { name = "BattleRing" };
            mesh.SetVertices(b.V); mesh.SetNormals(b.N); mesh.SetUVs(0, b.UV); mesh.SetColors(b.C); mesh.SetTriangles(b.T, 0);
            mesh.RecalculateBounds();
            return mesh;
        }

        static GameObject AddRing(Transform parent, string name, float x, float z, float radius, float width, Color color)
        {
            var go = new GameObject(name);
            go.transform.SetParent(parent, false);
            go.transform.localPosition = new Vector3(x, 0.55f, z);
            go.AddComponent<MeshFilter>().sharedMesh = RingMesh(radius, width, 26);
            var mr = go.AddComponent<MeshRenderer>();
            mr.sharedMaterial = KhiyarMaterials.Border(color);
            mr.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
            return go;
        }

        static Transform AddBar(Transform parent, string name, Color color, float y, float x)
        {
            var bank = new MeshBuilder();
            bank.Box(Vector3.zero, new Vector3(1f, 0.28f, 0.28f), 0, Color.white);
            var mesh = new Mesh { name = name };
            mesh.SetVertices(bank.V); mesh.SetNormals(bank.N); mesh.SetUVs(0, bank.UV); mesh.SetColors(bank.C); mesh.SetTriangles(bank.T, 0);
            mesh.RecalculateBounds();
            var go = new GameObject(name);
            go.transform.SetParent(parent, false);
            go.transform.localPosition = new Vector3(x, y, 0f);
            go.AddComponent<MeshFilter>().sharedMesh = mesh;
            var mr = go.AddComponent<MeshRenderer>();
            mr.sharedMaterial = KhiyarMaterials.Get("vc_" + ColorUtility.ToHtmlStringRGB(color) + "_40_0");
            mr.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
            return go.transform;
        }

        public static KhiyarBattleMarker Create(Transform parent, long id, Vector3 worldPos, int attackerTotal, int defenderTotal, int round, int maxRounds)
        {
            var go = new GameObject("Battle_" + id);
            go.transform.SetParent(parent, false);
            go.transform.position = worldPos;
            var marker = go.AddComponent<KhiyarBattleMarker>();
            marker.BattleId = id;
            marker._phase = (id % 9) * 0.7f;
            marker.Build(attackerTotal, defenderTotal, round, maxRounds);
            return marker;
        }

        void Build(int attackerTotal, int defenderTotal, int round, int maxRounds)
        {
            Color attackerColor = new Color(0.16f, 0.74f, 0.76f);
            Color defenderColor = new Color(0.88f, 0.28f, 0.25f);
            AddRing(transform, "AttackerRing", 0f, 0f, 6.4f, 0.75f, attackerColor);
            AddRing(transform, "DefenderRing", 0f, 0f, 4.4f, 0.6f, defenderColor);

            // attacker formation: royal guards facing +X (east) — 2 ranks x 4 files
            int attackers = Mathf.Clamp(Mathf.CeilToInt(attackerTotal / 4f), 1, 8);
            for (int i = 0; i < attackers; i++)
            {
                int rank = i / 4, file = i % 4;
                var go = KhiyarFigures.Spawn(transform, KhiyarFigures.Person(1 + i % 6, true, false, 1.78f), Vector3.zero, 90f, 1.05f, true, true, "BattleAttacker");
                go.transform.localPosition = new Vector3(-2.4f - rank * 2.1f, 0f, -1.95f + file * 1.3f);
                go.transform.localRotation = Quaternion.Euler(0f, 90f, 0f);
            }
            // defender formation: warband facing -X (west) — 2 ranks x 4 files
            int defenders = Mathf.Clamp(Mathf.CeilToInt(defenderTotal / 4f), 1, 8);
            for (int i = 0; i < defenders; i++)
            {
                int rank = i / 4, file = i % 4;
                var go = KhiyarFigures.Spawn(transform, KhiyarFigures.Person(21 + i % 6, false, i % 3 == 0, 1.76f), Vector3.zero, -90f, 1.05f, true, true, "BattleDefender");
                go.transform.localPosition = new Vector3(2.4f + rank * 2.1f, 0f, -1.95f + file * 1.3f);
                go.transform.localRotation = Quaternion.Euler(0f, -90f, 0f);
            }

            // crossed swords sigil spinning above the melee
            var sigil = new GameObject("Sigil");
            sigil.transform.SetParent(transform, false);
            sigil.transform.localPosition = new Vector3(0f, 5.4f, 0f);
            _sigil = sigil.transform;
            var sb = new MeshBuilder();
            sb.Box(new Vector3(0f, 0f, 0f), new Vector3(3.2f, 0.26f, 0.26f), 0f, Color.white, 0.3f, 0f);
            sb.Box(new Vector3(0f, 0f, 0f), new Vector3(3.2f, 0.26f, 0.26f), 90f, Color.white, 0.3f, 0f);
            var smesh = new Mesh { name = "BattleSigil" };
            smesh.SetVertices(sb.V); smesh.SetNormals(sb.N); smesh.SetUVs(0, sb.UV); smesh.SetColors(sb.C); smesh.SetTriangles(sb.T, 0);
            smesh.RecalculateBounds();
            var sgo = new GameObject("Swords");
            sgo.transform.SetParent(sigil.transform, false);
            sgo.transform.localRotation = Quaternion.Euler(45f, 0f, 45f);
            sgo.AddComponent<MeshFilter>().sharedMesh = smesh;
            var smr = sgo.AddComponent<MeshRenderer>();
            smr.sharedMaterial = KhiyarMaterials.Get("glow_lamp");
            smr.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;

            // strength bars above the sigil
            _attackerBar = AddBar(transform, "AttackerBar", attackerColor, 8.4f, -1.6f);
            _defenderBar = AddBar(transform, "DefenderBar", defenderColor, 7.8f, 1.6f);
            SetState(attackerTotal, defenderTotal, round, maxRounds);

            // warm clash sparks in the middle of the melee
            var fxGo = new GameObject("ClashSparks");
            fxGo.transform.SetParent(transform, false);
            fxGo.transform.localPosition = new Vector3(0f, 1.4f, 0f);
            _sparks = fxGo.AddComponent<ParticleSystem>();
            var main = _sparks.main;
            main.loop = true;
            main.startLifetime = 0.9f;
            main.startSpeed = 2.4f;
            main.startSize = 0.45f;
            main.startColor = new Color(1f, 0.82f, 0.42f, 0.9f);
            main.maxParticles = 60;
            main.simulationSpace = ParticleSystemSimulationSpace.World;
            var em = _sparks.emission;
            em.rateOverTime = 14f;
            var shape = _sparks.shape;
            shape.shapeType = ParticleSystemShapeType.Sphere;
            shape.radius = 0.9f;
            var sh = Shader.Find("Sprites/Default");
            var mat = new Material(sh != null ? sh : Shader.Find("Legacy Shaders/Particles/Alpha Blended"));
            mat.mainTexture = KhiyarMaterials.Tex("fx_spray");
            fxGo.GetComponent<ParticleSystemRenderer>().sharedMaterial = mat;
            _sparks.Play();
        }

        public void SetState(int attackerTotal, int defenderTotal, int round, int maxRounds)
        {
            int total = Mathf.Max(1, attackerTotal + defenderTotal);
            _attackerWidth = Mathf.Lerp(0.6f, 4.4f, attackerTotal / (float)total);
            _defenderWidth = Mathf.Lerp(0.6f, 4.4f, defenderTotal / (float)total);
            if (_attackerBar != null) _attackerBar.localScale = new Vector3(_attackerWidth, 1f, 1f);
            if (_defenderBar != null) _defenderBar.localScale = new Vector3(_defenderWidth, 1f, 1f);
        }

        void Update()
        {
            if (_sigil != null)
            {
                _sigil.Rotate(0f, 70f * Time.deltaTime, 0f, Space.World);
                float bob = Mathf.Sin(Time.time * 2.2f + _phase) * 0.35f;
                var p = _sigil.localPosition;
                p.y = 5.4f + bob;
                _sigil.localPosition = p;
            }
        }
    }
}
