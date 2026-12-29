// Throne and Sword — Unity client. TextMeshPro font assets built at runtime
// from the project fonts: Vazirmatn (Persian, bold + regular) and Cinzel
// (English display titles); LiberationSans SDF (TMP default) covers English body.

using TMPro;
using UnityEngine;

namespace Khiyar
{
    public static class KhiyarFonts
    {
        static TMP_FontAsset _bodyRtl, _boldRtl, _titleEn;

        static TMP_FontAsset DefaultFont
        {
            get
            {
                try { return TMP_Settings.defaultFontAsset; }
                catch { return null; }
            }
        }

        public static TMP_FontAsset Body
        {
            get
            {
                if (!KhiyarLocale.Rtl) return DefaultFont;
                if (_bodyRtl == null) _bodyRtl = Make("Vazirmatn-Regular");
                return _bodyRtl != null ? _bodyRtl : DefaultFont;
            }
        }

        public static TMP_FontAsset Bold
        {
            get
            {
                if (KhiyarLocale.Rtl)
                {
                    if (_boldRtl == null) _boldRtl = Make("Vazirmatn-Bold");
                    return _boldRtl != null ? _boldRtl : DefaultFont;
                }
                if (_titleEn == null) _titleEn = Make("Cinzel");
                return _titleEn != null ? _titleEn : DefaultFont;
            }
        }

        static TMP_FontAsset Make(string name)
        {
            Font font = Resources.Load<Font>("fonts/" + name);
            if (font == null)
            {
                Debug.LogWarning("[Khiyar] font missing in Resources: " + name);
                return null;
            }
            TMP_FontAsset asset = null;
            try
            {
                asset = TMP_FontAsset.CreateFontAsset(font, 90, 9, UnityEngine.TextCore.LowLevel.GlyphRenderMode.SDFAA, 2048, 2048,
                    AtlasPopulationMode.Dynamic, true);
                if (asset != null) asset.name = name + " SDF";
            }
            catch (System.Exception e)
            {
                Debug.LogWarning("[Khiyar] TMP font creation failed for " + name + ": " + e.Message);
            }
            return asset;
        }

        /// <summary>Drop cached assets after a language switch.</summary>
        public static void Reset()
        {
            _bodyRtl = null;
            _boldRtl = null;
            _titleEn = null;
        }
    }
}
