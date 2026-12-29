// Throne and Sword — Unity client. Procedural mesh toolkit: every 3D form in
// the city and world-map stages (walls, towers, domes, minarets, houses, trees,
// people, horses, banners, roads, territory) is generated here in code, so the
// project carries no imported third-party 3D models.

using System.Collections.Generic;
using UnityEngine;

namespace Khiyar
{
    public class MeshBuilder
    {
        public readonly List<Vector3> V = new List<Vector3>();
        public readonly List<Vector3> N = new List<Vector3>();
        public readonly List<Vector2> UV = new List<Vector2>();
        public readonly List<Color> C = new List<Color>();
        public readonly List<int> T = new List<int>();

        public static readonly Color White = Color.white;

        /// <summary>Planar quad facing normal = Cross(up, right) (Unity front-face winding).</summary>
        public void QuadCS(Vector3 c, Vector3 right, Vector3 up, float halfW, float halfH, float uW, float uH, Color col)
        {
            right = right.normalized;
            up = up.normalized;
            Vector3 n = Vector3.Cross(up, right).normalized;
            Vector3 v0 = c - right * halfW - up * halfH;
            Vector3 v1 = c - right * halfW + up * halfH;
            Vector3 v2 = c + right * halfW + up * halfH;
            Vector3 v3 = c + right * halfW - up * halfH;
            int b = V.Count;
            V.Add(v0); V.Add(v1); V.Add(v2); V.Add(v3);
            N.Add(n); N.Add(n); N.Add(n); N.Add(n);
            UV.Add(new Vector2(0, 0)); UV.Add(new Vector2(0, uH)); UV.Add(new Vector2(uW, uH)); UV.Add(new Vector2(uW, 0));
            C.Add(col); C.Add(col); C.Add(col); C.Add(col);
            T.Add(b); T.Add(b + 1); T.Add(b + 2);
            T.Add(b); T.Add(b + 2); T.Add(b + 3);
        }

        public void QuadCS(Vector3 c, Vector3 right, Vector3 up, float halfW, float halfH, float uvScale, Color col)
        {
            QuadCS(c, right, up, halfW, halfH, halfW * 2f * uvScale, halfH * 2f * uvScale, col);
        }

        public void Tri(Vector3 a, Vector3 b, Vector3 c, Color col)
        {
            Vector3 n = Vector3.Cross(b - a, c - a).normalized;
            int i = V.Count;
            V.Add(a); V.Add(b); V.Add(c);
            N.Add(n); N.Add(n); N.Add(n);
            UV.Add(new Vector2(0, 0)); UV.Add(new Vector2(1, 0)); UV.Add(new Vector2(0, 1));
            C.Add(col); C.Add(col); C.Add(col);
            T.Add(i); T.Add(i + 1); T.Add(i + 2);
        }

        static Vector3 Yaw(Vector3 v, float yawRad)
        {
            if (yawRad == 0f) return v;
            float c = Mathf.Cos(yawRad), s = Mathf.Sin(yawRad);
            return new Vector3(v.x * c + v.z * s, v.y, -v.x * s + v.z * c);
        }

        /// <summary>Box centred at <paramref name="center"/>; yaw about Y then pitch about the local X axis.</summary>
        public void Box(Vector3 center, Vector3 size, float yawDeg, Color col, float uvScale = 0.22f, float pitchDeg = 0f)
        {
            float yaw = yawDeg * Mathf.Deg2Rad, pitch = pitchDeg * Mathf.Deg2Rad;
            Vector3 hx = Yaw(new Vector3(1, 0, 0), yaw);
            Vector3 hy = Yaw(new Vector3(0, Mathf.Cos(pitch), Mathf.Sin(pitch)), yaw);
            Vector3 hz = Yaw(new Vector3(0, -Mathf.Sin(pitch), Mathf.Cos(pitch)), yaw);
            float a = size.x * 0.5f, b = size.y * 0.5f, d = size.z * 0.5f;
            // +X / -X faces
            QuadCS(center + hx * a, hz, hy, d, b, uvScale, col);
            QuadCS(center - hx * a, -hz, hy, d, b, uvScale, col);
            // +Z / -Z faces
            QuadCS(center + hz * d, -hx, hy, a, b, uvScale, col);
            QuadCS(center - hz * d, hx, hy, a, b, uvScale, col);
            // top / bottom
            QuadCS(center + hy * b, hx, hz, a, d, uvScale, col);
            QuadCS(center - hy * b, -hx, hz, a, d, uvScale, col);
        }

        /// <summary>Cylinder lying along an arbitrary axis (wheels, axles, barrels, rollers).</summary>
        public void CylinderAxis(Vector3 center, Vector3 axis, float radius, float length, int seg, Color col,
            float uvScale = 0.3f, bool caps = true)
        {
            axis = axis.sqrMagnitude > 1e-8f ? axis.normalized : Vector3.right;
            Vector3 u = Mathf.Abs(axis.y) < 0.9f ? Vector3.Cross(axis, Vector3.up).normalized : Vector3.Cross(axis, Vector3.right).normalized;
            Vector3 v = Vector3.Cross(axis, u).normalized;
            float halfLen = length * 0.5f;
            for (int i = 0; i < seg; i++)
            {
                float a0 = (i / (float)seg) * Mathf.PI * 2f, a1 = ((i + 1) / (float)seg) * Mathf.PI * 2f;
                float am = (a0 + a1) * 0.5f;
                Vector3 radialMid = u * Mathf.Cos(am) + v * Mathf.Sin(am);
                Vector3 tangent = (-u * Mathf.Sin(am) + v * Mathf.Cos(am)).normalized;
                float halfArc = radius * Mathf.Sin(Mathf.PI / seg);
                QuadCS(center + radialMid * radius, axis, tangent, halfLen, halfArc, length * uvScale, halfArc * 2f * uvScale, col);
            }
            if (caps)
            {
                for (int side = -1; side <= 1; side += 2)
                {
                    Vector3 cCap = center + axis * (halfLen * side);
                    Vector3 nrm = axis * side;
                    for (int i = 0; i < seg; i++)
                    {
                        float a0 = (i / (float)seg) * Mathf.PI * 2f, a1 = ((i + 1) / (float)seg) * Mathf.PI * 2f;
                        Vector3 p0 = cCap + (u * Mathf.Cos(a0) + v * Mathf.Sin(a0)) * radius;
                        Vector3 p1 = cCap + (u * Mathf.Cos(a1) + v * Mathf.Sin(a1)) * radius;
                        if (Vector3.Dot(Vector3.Cross(p0 - cCap, p1 - cCap), nrm) >= 0f) Tri(cCap, p0, p1, col);
                        else Tri(cCap, p1, p0, col);
                    }
                }
            }
        }

        public void BoxTop(Vector3 topCenter, Vector3 size, float yawDeg, Color col, float uvScale = 0.22f)
        {
            Box(topCenter - Vector3.up * (size.y * 0.5f), size, yawDeg, col, uvScale);
        }

        public void BoxBase(Vector3 baseCenter, Vector3 size, float yawDeg, Color col, float uvScale = 0.22f)
        {
            Box(baseCenter + Vector3.up * (size.y * 0.5f), size, yawDeg, col, uvScale);
        }

        /// <summary>Vertical tapered cylinder (rTop = 0 gives a cone).</summary>
        public void Cylinder(Vector3 baseCenter, float rBottom, float rTop, float height, int seg, Color col,
            float uvScale = 0.25f, bool capTop = true, bool capBottom = false, float capTint = 1f)
        {
            for (int i = 0; i < seg; i++)
            {
                float a0 = (i / (float)seg) * Mathf.PI * 2f;
                float a1 = ((i + 1) / (float)seg) * Mathf.PI * 2f;
                float am = (a0 + a1) * 0.5f;
                Vector3 d0 = new Vector3(Mathf.Cos(a0), 0, Mathf.Sin(a0));
                Vector3 d1 = new Vector3(Mathf.Cos(a1), 0, Mathf.Sin(a1));
                Vector3 tangent = new Vector3(-Mathf.Sin(am), 0, Mathf.Cos(am));
                Vector3 p0b = baseCenter + d0 * rBottom, p1b = baseCenter + d1 * rBottom;
                Vector3 p0t = baseCenter + d0 * rTop + Vector3.up * height, p1t = baseCenter + d1 * rTop + Vector3.up * height;
                int b = V.Count;
                Vector3 n0 = (d0 + Vector3.up * ((rBottom - rTop) / Mathf.Max(0.001f, height))).normalized;
                Vector3 n1 = (d1 + Vector3.up * ((rBottom - rTop) / Mathf.Max(0.001f, height))).normalized;
                if (rTop <= 0.0001f)
                {
                    // cone: one apex vertex (clockwise from outside: p0b -> apex -> p1b)
                    Vector3 apex = baseCenter + Vector3.up * height;
                    float arc = Vector2.Distance(new Vector2(d0.x, d0.z) * rBottom, new Vector2(d1.x, d1.z) * rBottom);
                    V.Add(p0b); V.Add(apex); V.Add(p1b);
                    N.Add(n0); N.Add((n0 + n1).normalized); N.Add(n1);
                    UV.Add(new Vector2(0, 0)); UV.Add(new Vector2(arc * uvScale * 0.5f, height * uvScale)); UV.Add(new Vector2(arc * uvScale, 0));
                    C.Add(col); C.Add(col); C.Add(col);
                    T.Add(b); T.Add(b + 1); T.Add(b + 2);
                    continue;
                }
                float arcLen = Vector2.Distance(new Vector2(d0.x, d0.z) * rBottom, new Vector2(d1.x, d1.z) * rBottom);
                V.Add(p0b); V.Add(p0t); V.Add(p1t); V.Add(p1b);
                N.Add(n0); N.Add(n0); N.Add(n1); N.Add(n1);
                UV.Add(new Vector2(0, 0)); UV.Add(new Vector2(0, height * uvScale));
                UV.Add(new Vector2(arcLen * uvScale, height * uvScale)); UV.Add(new Vector2(arcLen * uvScale, 0));
                C.Add(col); C.Add(col); C.Add(col); C.Add(col);
                T.Add(b); T.Add(b + 1); T.Add(b + 2);
                T.Add(b); T.Add(b + 2); T.Add(b + 3);
            }
            if (capTop && rTop > 0.0001f)
            {
                Vector3 cTop = baseCenter + Vector3.up * height;
                for (int i = 0; i < seg; i++)
                {
                    float a0 = (i / (float)seg) * Mathf.PI * 2f, a1 = ((i + 1) / (float)seg) * Mathf.PI * 2f;
                    Vector3 p0 = cTop + new Vector3(Mathf.Cos(a0), 0, Mathf.Sin(a0)) * rTop;
                    Vector3 p1 = cTop + new Vector3(Mathf.Cos(a1), 0, Mathf.Sin(a1)) * rTop;
                    Tri(cTop, p1, p0, col * capTint); // top fan, normal +Y
                }
            }
            if (capBottom)
            {
                for (int i = 0; i < seg; i++)
                {
                    float a0 = (i / (float)seg) * Mathf.PI * 2f, a1 = ((i + 1) / (float)seg) * Mathf.PI * 2f;
                    Vector3 p0 = baseCenter + new Vector3(Mathf.Cos(a0), 0, Mathf.Sin(a0)) * rBottom;
                    Vector3 p1 = baseCenter + new Vector3(Mathf.Cos(a1), 0, Mathf.Sin(a1)) * rBottom;
                    Tri(baseCenter, p0, p1, col * capTint); // bottom fan, normal -Y
                }
            }
        }

        public void Cone(Vector3 baseCenter, float radius, float height, int seg, Color col, float uvScale = 0.25f)
        {
            Cylinder(baseCenter, radius, 0f, height, seg, col, uvScale, false);
        }

        /// <summary>Hemisphere-ish dome (cap) sitting on <paramref name="baseCenter"/>.</summary>
        public void Dome(Vector3 baseCenter, float radius, float height, int seg, int rings, Color col, float uvScale = 0.3f)
        {
            for (int r = 0; r < rings; r++)
            {
                float t0 = r / (float)rings, t1 = (r + 1) / (float)rings;
                float phi0 = t0 * Mathf.PI * 0.5f, phi1 = t1 * Mathf.PI * 0.5f;
                float rad0 = Mathf.Cos(phi0) * radius, y0 = Mathf.Sin(phi0) * height;
                float rad1 = Mathf.Cos(phi1) * radius, y1 = Mathf.Sin(phi1) * height;
                for (int i = 0; i < seg; i++)
                {
                    float a0 = (i / (float)seg) * Mathf.PI * 2f, a1 = ((i + 1) / (float)seg) * Mathf.PI * 2f;
                    Vector3 d0 = new Vector3(Mathf.Cos(a0), 0, Mathf.Sin(a0));
                    Vector3 d1 = new Vector3(Mathf.Cos(a1), 0, Mathf.Sin(a1));
                    float am = (a0 + a1) * 0.5f;
                    Vector3 p00 = baseCenter + d0 * rad0 + Vector3.up * y0;
                    Vector3 p10 = baseCenter + d1 * rad0 + Vector3.up * y0;
                    Vector3 p01 = baseCenter + d0 * rad1 + Vector3.up * y1;
                    Vector3 p11 = baseCenter + d1 * rad1 + Vector3.up * y1;
                    Vector3 dm = new Vector3(Mathf.Cos(am), 0, Mathf.Sin(am));
                    Vector3 nLo = (dm * Mathf.Cos(phi0) * height + Vector3.up * Mathf.Sin(phi0) * radius).normalized;
                    Vector3 nHi = (dm * Mathf.Cos(phi1) * height + Vector3.up * Mathf.Sin(phi1) * radius).normalized;
                    float u0 = am * radius * uvScale, u1 = u0 + radius * (a1 - a0) * uvScale;
                    float v0 = y0 * uvScale * 1.5f, v1 = y1 * uvScale * 1.5f;
                    int b = V.Count;
                    if (rad1 <= 0.0005f)
                    {
                        Vector3 apex = baseCenter + Vector3.up * height;
                        V.Add(p00); V.Add(apex); V.Add(p10);
                        N.Add(nLo); N.Add(Vector3.up); N.Add(nLo);
                        UV.Add(new Vector2(u0, v0)); UV.Add(new Vector2((u0 + u1) * 0.5f, v1)); UV.Add(new Vector2(u1, v0));
                        C.Add(col); C.Add(col); C.Add(col);
                        T.Add(b); T.Add(b + 1); T.Add(b + 2);
                        continue;
                    }
                    V.Add(p00); V.Add(p01); V.Add(p11); V.Add(p10);
                    N.Add(nLo); N.Add(nHi); N.Add(nHi); N.Add(nLo);
                    UV.Add(new Vector2(u0, v0)); UV.Add(new Vector2(u0, v1));
                    UV.Add(new Vector2(u1, v1)); UV.Add(new Vector2(u1, v0));
                    C.Add(col); C.Add(col); C.Add(col); C.Add(col);
                    T.Add(b); T.Add(b + 1); T.Add(b + 2);
                    T.Add(b); T.Add(b + 2); T.Add(b + 3);
                }
            }
        }

        public void Sphere(Vector3 center, float radius, int seg, int rings, Color col, float uvScale = 0.4f)
        {
            Dome(center, radius, radius, seg, rings / 2, col, uvScale);
            // lower hemisphere: mirror rings by emitting a second dome upside down
            int before = V.Count;
            int beforeT = T.Count;
            Dome(center, radius, radius, seg, rings / 2, col, uvScale);
            for (int i = before; i < V.Count; i++)
            {
                V[i] = new Vector3(V[i].x, center.y - (V[i].y - center.y), V[i].z);
                N[i] = new Vector3(N[i].x, -N[i].y, N[i].z);
            }
            for (int i = beforeT; i < T.Count; i += 3)
            {
                int tmp = T[i + 1]; T[i + 1] = T[i + 2]; T[i + 2] = tmp;
            }
        }

        /// <summary>Horizontal ribbon following a polyline at explicit heights.</summary>
        public void Ribbon(IList<Vector3> centers, float width, Color col, float uvScale = 0.1f)
        {
            for (int i = 0; i + 1 < centers.Count; i++)
            {
                Vector3 a = centers[i], b = centers[i + 1];
                Vector3 d = b - a;
                float len = new Vector2(d.x, d.z).magnitude;
                if (len < 0.001f) continue;
                Vector3 tangent = new Vector3(d.x, 0, d.z) / len;
                Vector3 up = new Vector3(-tangent.z, 0, tangent.x);
                Vector3 mid = (a + b) * 0.5f + Vector3.Cross(up, tangent) * 0f;
                Vector3 n = Vector3.up; // horizontal ribbon faces up
                QuadCS(mid + n * 0.0f, tangent, up, len * 0.5f, width * 0.5f, len * uvScale, width * uvScale, col);
            }
        }
    }

    /// <summary>Named bank of mesh builders: one per material, flushed into GameObjects.</summary>
    public class MeshBank
    {
        readonly Dictionary<string, MeshBuilder> _pools = new Dictionary<string, MeshBuilder>();

        public MeshBuilder this[string materialKey]
        {
            get
            {
                if (!_pools.TryGetValue(materialKey, out var b))
                {
                    b = new MeshBuilder();
                    _pools[materialKey] = b;
                }
                return b;
            }
        }

        public void Flush(Transform parent, string namePrefix, bool castShadows = true, bool receiveShadows = true)
        {
            foreach (var kv in _pools)
            {
                if (kv.Value.V.Count == 0) continue;
                var mesh = new Mesh { name = namePrefix + "_" + kv.Key };
                if (kv.Value.V.Count > 65000) mesh.indexFormat = UnityEngine.Rendering.IndexFormat.UInt32;
                mesh.SetVertices(kv.Value.V);
                mesh.SetNormals(kv.Value.N);
                mesh.SetUVs(0, kv.Value.UV);
                mesh.SetColors(kv.Value.C);
                mesh.SetTriangles(kv.Value.T, 0);
                mesh.RecalculateBounds();
                var go = new GameObject(namePrefix + "_" + kv.Key);
                go.transform.SetParent(parent, false);
                go.AddComponent<MeshFilter>().sharedMesh = mesh;
                var mr = go.AddComponent<MeshRenderer>();
                mr.sharedMaterial = KhiyarMaterials.Get(kv.Key);
                mr.shadowCastingMode = castShadows
                    ? UnityEngine.Rendering.ShadowCastingMode.On
                    : UnityEngine.Rendering.ShadowCastingMode.Off;
                mr.receiveShadows = receiveShadows;
            }
            _pools.Clear();
        }
    }
}
