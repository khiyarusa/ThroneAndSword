// Throne and Sword — Unity client. UI toolkit for the HUD and the commander /
// alliance screens: palette, procedurally drawn rounded panels, rings and gems
// (no imported chrome needed), plus rect/label/button factories with fa/en
// mirroring (RTL flips anchors and pivots, TMP handles the script direction).

using System;
using System.Collections.Generic;
using TMPro;
using UnityEngine;
using UnityEngine.UI;

namespace Khiyar
{
    public enum BtnStyle { Panel, Gold, Round, RoundDark, Ghost }

    public static class KhiyarUi
    {
        // ---- palette (royal night + Khiyar gold / turquoise / crimson) -----
        public static readonly Color Ink = new Color(0.045f, 0.055f, 0.075f, 1f);
        public static readonly Color Panel = new Color(0.07f, 0.085f, 0.115f, 0.90f);
        public static readonly Color PanelSoft = new Color(0.11f, 0.13f, 0.17f, 0.86f);
        public static readonly Color PanelLight = new Color(0.16f, 0.19f, 0.24f, 0.92f);
        public static readonly Color Gold = new Color(0.97f, 0.79f, 0.36f, 1f);
        public static readonly Color GoldDim = new Color(0.70f, 0.56f, 0.28f, 1f);
        public static readonly Color GoldDeep = new Color(0.42f, 0.32f, 0.14f, 1f);
        public static readonly Color TextMain = new Color(0.97f, 0.95f, 0.89f, 1f);
        public static readonly Color TextDim = new Color(0.72f, 0.74f, 0.79f, 1f);
        public static readonly Color TextMuted = new Color(0.54f, 0.56f, 0.62f, 1f);
        public static readonly Color Crimson = new Color(0.88f, 0.28f, 0.25f, 1f);
        public static readonly Color CrimsonDeep = new Color(0.45f, 0.11f, 0.11f, 1f);
        public static readonly Color Teal = new Color(0.16f, 0.74f, 0.76f, 1f);
        public static readonly Color TealDeep = new Color(0.08f, 0.36f, 0.42f, 1f);
        public static readonly Color Green = new Color(0.42f, 0.78f, 0.36f, 1f);
        public static readonly Color Blue = new Color(0.30f, 0.56f, 0.92f, 1f);
        public static readonly Color Purple = new Color(0.56f, 0.38f, 0.86f, 1f);

        // ---- sprite cache --------------------------------------------------
        static readonly Dictionary<string, Sprite> Sprites = new Dictionary<string, Sprite>();

        static Sprite MakeSprite(Texture2D tex, Vector4 border, string key)
        {
            tex.wrapMode = TextureWrapMode.Clamp;
            tex.filterMode = FilterMode.Bilinear;
            var sp = Sprite.Create(tex, new Rect(0, 0, tex.width, tex.height), new Vector2(0.5f, 0.5f), 100f, 0, SpriteMeshType.FullRect, border);
            sp.name = key;
            Sprites[key] = sp;
            return sp;
        }

        static float SdRoundBox(float px, float py, float hx, float hy, float r)
        {
            float qx = Mathf.Abs(px) - hx + r;
            float qy = Mathf.Abs(py) - hy + r;
            float ax = Mathf.Max(qx, 0f), ay = Mathf.Max(qy, 0f);
            return Mathf.Sqrt(ax * ax + ay * ay) + Mathf.Min(Mathf.Max(qx, qy), 0f) - r;
        }

        public static Sprite Rounded(int size, int radius, Color fill, Color border, int borderWidth = 2)
        {
            string key = $"r{size}_{radius}_{ColorUtility.ToHtmlStringRGBA(fill)}_{ColorUtility.ToHtmlStringRGBA(border)}_{borderWidth}";
            if (Sprites.TryGetValue(key, out var cached)) return cached;
            var tex = new Texture2D(size, size, TextureFormat.RGBA32, false);
            var px = new Color32[size * size];
            float half = size * 0.5f - 1f;
            float r = Mathf.Min(radius, half);
            for (int y = 0; y < size; y++)
            {
                for (int x = 0; x < size; x++)
                {
                    float dx = x + 0.5f - size * 0.5f;
                    float dy = y + 0.5f - size * 0.5f;
                    float d = SdRoundBox(dx, dy, half, half, r);
                    float alpha = Mathf.Clamp01(0.5f - d);
                    Color c = fill;
                    float borderMix = 0f;
                    if (borderWidth > 0)
                    {
                        borderMix = Mathf.Clamp01(1f - Mathf.Abs(d + borderWidth * 0.5f) / (borderWidth * 0.5f + 0.6f));
                        c = Color.Lerp(fill, border, borderMix * (border.a > 0f ? 1f : 0f));
                        alpha = Mathf.Max(alpha, borderMix);
                    }
                    // keep the fill's own translucency (panels are semi-transparent over the 3D scene)
                    c.a = Mathf.Clamp01(alpha) * Mathf.Lerp(fill.a, border.a, borderMix);
                    px[y * size + x] = c;
                }
            }
            tex.SetPixels32(px);
            tex.Apply(false, false);
            int slice = Mathf.Min(size / 2 - 1, radius + 2);
            return MakeSprite(tex, new Vector4(slice, slice, slice, slice), key);
        }

        public static Sprite Solid(Color color)
        {
            string key = "solid_" + ColorUtility.ToHtmlStringRGBA(color);
            if (Sprites.TryGetValue(key, out var cached)) return cached;
            var tex = new Texture2D(4, 4, TextureFormat.RGBA32, false);
            var px = new Color32[16];
            for (int i = 0; i < 16; i++) px[i] = color;
            tex.SetPixels32(px);
            tex.Apply(false, false);
            return MakeSprite(tex, Vector4.zero, key);
        }

        public static Sprite Circle(int size, Color fill, Color border, int borderWidth = 4)
        {
            string key = $"c{size}_{ColorUtility.ToHtmlStringRGBA(fill)}_{ColorUtility.ToHtmlStringRGBA(border)}_{borderWidth}";
            if (Sprites.TryGetValue(key, out var cached)) return cached;
            var tex = new Texture2D(size, size, TextureFormat.RGBA32, false);
            var px = new Color32[size * size];
            float R = size * 0.5f - 1.5f;
            for (int y = 0; y < size; y++)
            {
                for (int x = 0; x < size; x++)
                {
                    float dx = x + 0.5f - size * 0.5f, dy = y + 0.5f - size * 0.5f;
                    float d = Mathf.Sqrt(dx * dx + dy * dy);
                    float a = Mathf.Clamp01(R - d + 0.5f);
                    Color c = fill;
                    float ring = Mathf.Clamp01(1f - Mathf.Abs(d - (R - borderWidth * 0.5f)) / (borderWidth * 0.5f + 0.6f));
                    c = Color.Lerp(fill, border, ring);
                    c.a = Mathf.Max(a * fill.a, ring * border.a);
                    // keep the rim opaque
                    if (d > R - borderWidth) c.a = Mathf.Max(c.a, a * border.a);
                    px[y * size + x] = c;
                }
            }
            tex.SetPixels32(px);
            tex.Apply(false, false);
            return MakeSprite(tex, Vector4.zero, key);
        }

        public static Sprite Ring(int size, Color color, int thickness)
        {
            string key = $"ring{size}_{ColorUtility.ToHtmlStringRGBA(color)}_{thickness}";
            if (Sprites.TryGetValue(key, out var cached)) return cached;
            var tex = new Texture2D(size, size, TextureFormat.RGBA32, false);
            var px = new Color32[size * size];
            float R = size * 0.5f - 1.5f;
            for (int y = 0; y < size; y++)
            {
                for (int x = 0; x < size; x++)
                {
                    float dx = x + 0.5f - size * 0.5f, dy = y + 0.5f - size * 0.5f;
                    float d = Mathf.Sqrt(dx * dx + dy * dy);
                    float band = Mathf.Clamp01(1f - Mathf.Abs(d - (R - thickness * 0.5f)) / (thickness * 0.5f + 0.5f));
                    Color c = color;
                    c.a *= band;
                    px[y * size + x] = c;
                }
            }
            tex.SetPixels32(px);
            tex.Apply(false, false);
            return MakeSprite(tex, Vector4.zero, key);
        }

        /// <summary>Faceted gem (resource icon for gems, crests): original drawn art.</summary>
        public static Sprite Gem(int size, Color fill, Color hi)
        {
            string key = $"gem{size}_{ColorUtility.ToHtmlStringRGBA(fill)}_{ColorUtility.ToHtmlStringRGBA(hi)}";
            if (Sprites.TryGetValue(key, out var cached)) return cached;
            var tex = new Texture2D(size, size, TextureFormat.RGBA32, false);
            var px = new Color32[size * size];
            Vector2[] poly = { new Vector2(0.5f, 1f), new Vector2(0.92f, 0.62f), new Vector2(0.72f, 0f), new Vector2(0.28f, 0f), new Vector2(0.08f, 0.62f) };
            for (int y = 0; y < size; y++)
            {
                for (int x = 0; x < size; x++)
                {
                    float u = (x + 0.5f) / size, v = (y + 0.5f) / size;
                    bool inside = true;
                    for (int i = 0; i < poly.Length; i++)
                    {
                        Vector2 a = poly[i], b = poly[(i + 1) % poly.Length];
                        float cross = (b.x - a.x) * (v - a.y) - (b.y - a.y) * (u - a.x);
                        if (cross < 0f) { inside = false; break; }
                    }
                    Color c = Color.clear;
                    if (inside)
                    {
                        // facet shading by distance from the central ridge
                        float ridge = Mathf.Abs(u - 0.5f + (v - 0.5f) * 0.35f);
                        c = Color.Lerp(hi, fill, Mathf.Clamp01(ridge * 3.4f));
                        c.a = 1f;
                    }
                    px[y * size + x] = c;
                }
            }
            tex.SetPixels32(px);
            tex.Apply(false, false);
            return MakeSprite(tex, Vector4.zero, key);
        }

        public static string FormatResourceOrNumber(long value) => KhiyarHud.FormatResource(value);

        /// <summary>Update a label with logical-order text (shaped for Persian when needed).</summary>
        public static void SetText(TextMeshProUGUI label, string logical)
        {
            if (label == null) return;
            label.text = KhiyarLocale.Rtl ? KhiyarPersianShaper.Visual(logical) : logical;
        }

        public static Sprite TexSprite(string resourcePath)
        {
            string key = "tex:" + resourcePath;
            if (Sprites.TryGetValue(key, out var cached)) return cached;
            var tex = Resources.Load<Texture2D>(resourcePath);
            if (tex == null) return null;
            return MakeSprite(tex, Vector4.zero, key);
        }

        // ---- factories -----------------------------------------------------
        static Vector2 A(bool rtl, Vector2 anchor) => rtl ? new Vector2(1f - anchor.x, anchor.y) : anchor;
        static Vector2 P(bool rtl, Vector2 pivot) => rtl ? new Vector2(1f - pivot.x, pivot.y) : pivot;
        static Vector2 Pos(bool rtl, Vector2 pos) => rtl ? new Vector2(-pos.x, pos.y) : pos;

        public static RectTransform Node(string name, Transform parent, Vector2 anchor, Vector2 pivot, Vector2 pos, Vector2 size, bool rtl)
        {
            var go = new GameObject(name, typeof(RectTransform));
            var rt = go.GetComponent<RectTransform>();
            rt.SetParent(parent, false);
            rt.anchorMin = rt.anchorMax = A(rtl, anchor);
            rt.pivot = P(rtl, pivot);
            rt.anchoredPosition = Pos(rtl, pos);
            rt.sizeDelta = size;
            return rt;
        }

        public static RectTransform Stretch(string name, Transform parent, float left = 0, float top = 0, float right = 0, float bottom = 0)
        {
            var go = new GameObject(name, typeof(RectTransform));
            var rt = go.GetComponent<RectTransform>();
            rt.SetParent(parent, false);
            rt.anchorMin = Vector2.zero;
            rt.anchorMax = Vector2.one;
            rt.pivot = new Vector2(0.5f, 0.5f);
            rt.offsetMin = new Vector2(left, bottom);
            rt.offsetMax = new Vector2(-right, -top);
            return rt;
        }

        public static Image Img(Transform parent, string name, Vector2 anchor, Vector2 pivot, Vector2 pos, Vector2 size,
            Sprite sprite, Color color, bool rtl, bool sliced = false, bool raycast = false)
        {
            var rt = Node(name, parent, anchor, pivot, pos, size, rtl);
            var img = rt.gameObject.AddComponent<Image>();
            img.sprite = sprite;
            img.color = color;
            img.raycastTarget = raycast;
            if (sliced && sprite != null) img.type = Image.Type.Sliced;
            return img;
        }

        public static Image PanelBox(Transform parent, string name, Vector2 anchor, Vector2 pivot, Vector2 pos, Vector2 size, bool rtl,
            Color? fill = null, Color? border = null, int radius = 14, int pad = 2, bool raycast = false)
        {
            Color f = fill ?? Panel;
            Color b = border ?? new Color(GoldDim.r, GoldDim.g, GoldDim.b, 0.55f);
            int texSize = radius * 2 + pad * 2 + 4;
            var sp = Rounded(texSize, radius, f, b, pad);
            return Img(parent, name, anchor, pivot, pos, size, sp, Color.white, rtl, true, raycast);
        }

        public static TextMeshProUGUI Label(Transform parent, string name, Vector2 anchor, Vector2 pivot, Vector2 pos, Vector2 size,
            string text, float fontSize, Color color, TextAlignmentOptions align, bool rtl, bool bold = false, bool wrap = false)
        {
            var rt = Node(name, parent, anchor, pivot, pos, size, rtl);
            var t = rt.gameObject.AddComponent<TextMeshProUGUI>();
            if (rtl)
            {
                // Persian: shape into presentation forms and lay the line out visually
                text = KhiyarPersianShaper.Visual(text);
                if (align == TextAlignmentOptions.Left) align = TextAlignmentOptions.Right;
                else if (align == TextAlignmentOptions.Right) align = TextAlignmentOptions.Left;
            }
            t.text = text;
            t.fontSize = fontSize;
            t.color = color;
            t.alignment = align;
            t.isRightToLeftText = false;
            t.textWrappingMode = wrap ? TextWrappingModes.Normal : TextWrappingModes.NoWrap;
            t.overflowMode = wrap ? TextOverflowModes.Overflow : TextOverflowModes.Ellipsis;
            t.raycastTarget = false;
            t.richText = true;
            t.font = bold ? KhiyarFonts.Bold : KhiyarFonts.Body;
            t.characterSpacing = 0f;
            return t;
        }

        public static Button Btn(Transform parent, string name, Vector2 anchor, Vector2 pivot, Vector2 pos, Vector2 size,
            string caption, float fontSize, BtnStyle style, Action onClick, bool rtl, out TextMeshProUGUI label, Sprite icon = null)
        {
            var rt = Node(name, parent, anchor, pivot, pos, size, rtl);
            var img = rt.gameObject.AddComponent<Image>();
            img.raycastTarget = true;
            Color labelColor = TextMain;
            switch (style)
            {
                case BtnStyle.Gold:
                    img.sprite = Rounded(48, 14, new Color(0.92f, 0.72f, 0.30f, 1f), new Color(1f, 0.92f, 0.66f, 1f), 3);
                    img.type = Image.Type.Sliced;
                    labelColor = new Color(0.16f, 0.10f, 0.03f, 1f);
                    break;
                case BtnStyle.Round:
                    img.sprite = Circle(96, new Color(0.09f, 0.11f, 0.15f, 0.94f), Gold, 5);
                    break;
                case BtnStyle.RoundDark:
                    img.sprite = Circle(96, new Color(0.07f, 0.085f, 0.115f, 0.92f), new Color(GoldDim.r, GoldDim.g, GoldDim.b, 0.8f), 4);
                    break;
                case BtnStyle.Ghost:
                    img.sprite = Solid(new Color(0, 0, 0, 0));
                    break;
                default:
                    img.sprite = Rounded(48, 12, Panel, new Color(GoldDim.r, GoldDim.g, GoldDim.b, 0.7f), 3);
                    img.type = Image.Type.Sliced;
                    break;
            }
            img.color = Color.white;
            var btn = rt.gameObject.AddComponent<Button>();
            btn.targetGraphic = img;
            var cb = btn.colors;
            cb.normalColor = Color.white;
            cb.highlightedColor = new Color(1.12f, 1.08f, 1.0f, 1f);
            cb.pressedColor = new Color(0.82f, 0.80f, 0.74f, 1f);
            cb.selectedColor = Color.white;
            cb.fadeDuration = 0.06f;
            btn.colors = cb;
            if (onClick != null)
            {
                btn.onClick.AddListener(() =>
                {
                    KhiyarAudio.Play("sfx_click");
                    onClick();
                });
            }

            label = null;
            if (!string.IsNullOrEmpty(caption))
            {
                float iconPad = icon != null ? size.y * 0.72f : 0f;
                Vector2 labelSize = new Vector2(Mathf.Max(10f, size.x - iconPad - 8f), size.y);
                Vector2 labelPos = new Vector2(iconPad * 0.5f, 0f);
                label = Label(rt, name + "_label", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f), labelPos, labelSize,
                    caption, fontSize, labelColor, TextAlignmentOptions.Center, rtl, style == BtnStyle.Gold || style == BtnStyle.Panel);
            }
            if (icon != null)
            {
                float s = size.y * 0.62f;
                Img(rt, name + "_icon", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f),
                    new Vector2(-(size.x * 0.5f) + s * 0.62f, 0f), new Vector2(s, s), icon, Color.white, rtl);
            }
            return btn;
        }

        /// <summary>Progress bar: dark trough + coloured fill + optional label.</summary>
        public static RectTransform Bar(Transform parent, string name, Vector2 anchor, Vector2 pivot, Vector2 pos, Vector2 size,
            float fill01, Color fillColor, bool rtl, out Image fillImage)
        {
            var rt = Node(name, parent, anchor, pivot, pos, size, rtl);
            var bg = rt.gameObject.AddComponent<Image>();
            bg.sprite = Rounded(24, 10, new Color(0.03f, 0.04f, 0.06f, 0.92f), new Color(GoldDim.r, GoldDim.g, GoldDim.b, 0.55f), 2);
            bg.type = Image.Type.Sliced;
            bg.raycastTarget = false;
            var fillRt = Node("fill", rt, new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(2f, 0f), new Vector2(Mathf.Max(4f, (size.x - 4f) * Mathf.Clamp01(fill01)), size.y - 4f), false);
            fillRt.anchorMin = fillRt.anchorMax = new Vector2(0f, 0.5f);
            fillImage = fillRt.gameObject.AddComponent<Image>();
            fillImage.sprite = Rounded(24, 8, fillColor, new Color(1f, 1f, 1f, 0.25f), 1);
            fillImage.type = Image.Type.Sliced;
            fillImage.raycastTarget = false;
            return rt;
        }

        /// <summary>Circular portrait with gold ring frame; texture from Resources.</summary>
        public static Image Portrait(Transform parent, string name, Vector2 anchor, Vector2 pivot, Vector2 pos, float diameter,
            string resourcePath, bool rtl, Color? ring = null)
        {
            Color ringCol = ring ?? Gold;
            var holder = Node(name, parent, anchor, pivot, pos, new Vector2(diameter, diameter), rtl);
            var mask = holder.gameObject.AddComponent<Image>();
            mask.sprite = Circle(96, Color.white, Color.white, 0);
            mask.raycastTarget = false;
            var maskComp = holder.gameObject.AddComponent<Mask>();
            maskComp.showMaskGraphic = false;
            var art = Img(holder, name + "_art", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f), Vector2.zero,
                new Vector2(diameter, diameter), TexSprite(resourcePath), Color.white, false);
            art.preserveAspect = false;
            // The gold ring is a sibling created right after the masked holder: a
            // child of the holder would be clipped by the circular mask.
            var ringRt = Node(name + "_ring", parent, anchor, pivot, pos, new Vector2(diameter + 6f, diameter + 6f), rtl);
            var frame = ringRt.gameObject.AddComponent<Image>();
            frame.sprite = Ring(96, ringCol, Mathf.Max(3, Mathf.RoundToInt(diameter * 0.075f)));
            frame.color = Color.white;
            frame.raycastTarget = false;
            ringRt.SetSiblingIndex(holder.GetSiblingIndex() + 1);
            return art;
        }
    }
}
