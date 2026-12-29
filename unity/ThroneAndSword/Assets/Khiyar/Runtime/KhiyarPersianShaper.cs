// Throne and Sword — Unity client. Persian/Arabic text shaper for TextMeshPro.
// TMP's built-in RTL flag only reverses lines; it does not join Arabic letters.
// This shaper maps letters to their Unicode Arabic Presentation Forms-B
// (isolated/final/initial/medial) following the joining rules, then reorders the
// line for an RTL paragraph (Latin/digit runs kept intact) so the result can be
// drawn left-to-right and still read correctly right-to-left.

using System.Collections.Generic;
using System.Text;

namespace Khiyar
{
    public static class KhiyarPersianShaper
    {
        // letter -> isolated, final, initial, medial (dual-joining letters)
        static readonly Dictionary<char, string> Dual = new Dictionary<char, string>
        {
            { 'ئ', "\uFE89\uFE8A\uFE8B\uFE8C" },
            { 'ب', "\uFE8F\uFE90\uFE91\uFE92" },
            { 'ت', "\uFE95\uFE96\uFE97\uFE98" },
            { 'ث', "\uFE99\uFE9A\uFE9B\uFE9C" },
            { 'ج', "\uFE9D\uFE9E\uFE9F\uFEA0" },
            { 'ح', "\uFEA1\uFEA2\uFEA3\uFEA4" },
            { 'خ', "\uFEA5\uFEA6\uFEA7\uFEA8" },
            { 'س', "\uFEB1\uFEB2\uFEB3\uFEB4" },
            { 'ش', "\uFEB5\uFEB6\uFEB7\uFEB8" },
            { 'ص', "\uFEB9\uFEBA\uFEBB\uFEBC" },
            { 'ض', "\uFEBD\uFEBE\uFEBF\uFEC0" },
            { 'ط', "\uFEC1\uFEC2\uFEC3\uFEC4" },
            { 'ظ', "\uFEC5\uFEC6\uFEC7\uFEC8" },
            { 'ع', "\uFEC9\uFECA\uFECB\uFECC" },
            { 'غ', "\uFECD\uFECE\uFECF\uFED0" },
            { 'ف', "\uFED1\uFED2\uFED3\uFED4" },
            { 'ق', "\uFED5\uFED6\uFED7\uFED8" },
            { 'ك', "\uFED9\uFEDA\uFEDB\uFEDC" },
            { 'ل', "\uFEDD\uFEDE\uFEDF\uFEE0" },
            { 'م', "\uFEE1\uFEE2\uFEE3\uFEE4" },
            { 'ن', "\uFEE5\uFEE6\uFEE7\uFEE8" },
            { 'ه', "\uFEE9\uFEEA\uFEEB\uFEEC" },
            { 'ى', "\uFEEF\uFEF0\uFBE8\uFBE9" },
            { 'ي', "\uFEF1\uFEF2\uFEF3\uFEF4" },
            { 'ٹ', "\uFB66\uFB67\uFB68\uFB69" },
            { 'ٺ', "\uFB5E\uFB5F\uFB60\uFB61" },
            { 'ٻ', "\uFB52\uFB53\uFB54\uFB55" },
            { 'پ', "\uFB56\uFB57\uFB58\uFB59" },
            { 'ٿ', "\uFB62\uFB63\uFB64\uFB65" },
            { 'ڀ', "\uFB5A\uFB5B\uFB5C\uFB5D" },
            { 'ڃ', "\uFB76\uFB77\uFB78\uFB79" },
            { 'ڄ', "\uFB72\uFB73\uFB74\uFB75" },
            { 'چ', "\uFB7A\uFB7B\uFB7C\uFB7D" },
            { 'ڇ', "\uFB7E\uFB7F\uFB80\uFB81" },
            { 'ڤ', "\uFB6A\uFB6B\uFB6C\uFB6D" },
            { 'ڦ', "\uFB6E\uFB6F\uFB70\uFB71" },
            { 'ک', "\uFB8E\uFB8F\uFB90\uFB91" },
            { 'ڭ', "\uFBD3\uFBD4\uFBD5\uFBD6" },
            { 'گ', "\uFB92\uFB93\uFB94\uFB95" },
            { 'ڱ', "\uFB9A\uFB9B\uFB9C\uFB9D" },
            { 'ڳ', "\uFB96\uFB97\uFB98\uFB99" },
            { 'ڻ', "\uFBA0\uFBA1\uFBA2\uFBA3" },
            { 'ھ', "\uFBAA\uFBAB\uFBAC\uFBAD" },
            { 'ہ', "\uFBA6\uFBA7\uFBA8\uFBA9" },
            { 'ی', "\uFBFC\uFBFD\uFBFE\uFBFF" },
            { 'ې', "\uFBE4\uFBE5\uFBE6\uFBE7" },
        };

        // right-joining letters: isolated, final
        static readonly Dictionary<char, string> RightOnly = new Dictionary<char, string>
        {
            { 'آ', "\uFE81\uFE82" },
            { 'أ', "\uFE83\uFE84" },
            { 'ؤ', "\uFE85\uFE86" },
            { 'إ', "\uFE87\uFE88" },
            { 'ا', "\uFE8D\uFE8E" },
            { 'ة', "\uFE93\uFE94" },
            { 'د', "\uFEA9\uFEAA" },
            { 'ذ', "\uFEAB\uFEAC" },
            { 'ر', "\uFEAD\uFEAE" },
            { 'ز', "\uFEAF\uFEB0" },
            { 'و', "\uFEED\uFEEE" },
            { 'ٱ', "\uFB50\uFB51" },
            { 'ڈ', "\uFB88\uFB89" },
            { 'ڌ', "\uFB84\uFB85" },
            { 'ڍ', "\uFB82\uFB83" },
            { 'ڎ', "\uFB86\uFB87" },
            { 'ڑ', "\uFB8C\uFB8D" },
            { 'ژ', "\uFB8A\uFB8B" },
            { 'ں', "\uFB9E\uFB9F" },
            { 'ۀ', "\uFBA4\uFBA5" },
            { 'ۅ', "\uFBE0\uFBE1" },
            { 'ۆ', "\uFBD9\uFBDA" },
            { 'ۇ', "\uFBD7\uFBD8" },
            { 'ۈ', "\uFBDB\uFBDC" },
            { 'ۉ', "\uFBE2\uFBE3" },
            { 'ۋ', "\uFBDE\uFBDF" },
            { 'ے', "\uFBAE\uFBAF" },
            { 'ۓ', "\uFBB0\uFBB1" },
        };

        // non-joining letters: isolated only
        static readonly Dictionary<char, string> Single = new Dictionary<char, string>
        {
            { 'ء', "\uFE80" },
            { 'ٷ', "\uFBDD" },
        };

        static bool JoinsForward(char c) => Dual.ContainsKey(c);
        static bool JoinsBackward(char c) => Dual.ContainsKey(c) || RightOnly.ContainsKey(c);

        static bool HasArabic(string s)
        {
            for (int i = 0; i < s.Length; i++)
            {
                char c = s[i];
                if (Dual.ContainsKey(c) || RightOnly.ContainsKey(c) || Single.ContainsKey(c)) return true;
            }
            return false;
        }

        static bool IsLtrChar(char c)
        {
            return (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || (c >= '\u06F0' && c <= '\u06F9');
        }

        /// <summary>Logical (typed) order -> shaped visual order for an RTL paragraph.</summary>
        public static string Visual(string logical)
        {
            if (string.IsNullOrEmpty(logical) || !HasArabic(logical)) return logical;
            string shaped = Join(logical);
            return Reorder(shaped);
        }

        static string Join(string s)
        {
            var sb = new StringBuilder(s.Length + 8);
            for (int i = 0; i < s.Length; i++)
            {
                char c = s[i];
                if (Dual.TryGetValue(c, out string f4))
                {
                    bool prev = i > 0 && JoinsForward(s[i - 1]);
                    bool next = i + 1 < s.Length && JoinsBackward(s[i + 1]);
                    int idx = prev && next ? 3 : prev ? 1 : next ? 2 : 0;
                    sb.Append(f4[idx]);
                }
                else if (RightOnly.TryGetValue(c, out string f2))
                {
                    bool prev = i > 0 && JoinsForward(s[i - 1]);
                    sb.Append(f2[prev ? 1 : 0]);
                }
                else if (Single.TryGetValue(c, out string f1))
                {
                    sb.Append(f1);
                }
                else
                {
                    sb.Append(c);
                }
            }
            return sb.ToString();
        }

        static string Reorder(string s)
        {
            var units = new List<string>();
            int i = 0;
            while (i < s.Length)
            {
                if (IsLtrChar(s[i]))
                {
                    int j = i;
                    while (j < s.Length && (IsLtrChar(s[j]) || s[j] == ',' || s[j] == '.' || s[j] == '%' || s[j] == '/')) j++;
                    units.Add(s.Substring(i, j - i));
                    i = j;
                }
                else
                {
                    units.Add(s[i].ToString());
                    i++;
                }
            }
            var sb = new StringBuilder(s.Length);
            for (int k = units.Count - 1; k >= 0; k--) sb.Append(units[k]);
            return sb.ToString();
        }
    }
}
