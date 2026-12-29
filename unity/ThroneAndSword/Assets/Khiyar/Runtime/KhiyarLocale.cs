// Throne and Sword — Unity client. Locale table (fa/en) shared with the Godot
// client and the Rust server: same 568 keys, same Persian/English copy.

using System.Collections.Generic;
using UnityEngine;

namespace Khiyar
{
    public static class KhiyarLocale
    {
        static Dictionary<string, string> _table = new Dictionary<string, string>();
        public static string Language { get; private set; } = "en";
        public static bool Rtl { get; private set; } = false;

        public static void Load(string lang)
        {
            Language = lang == "fa" ? "fa" : "en";
            Rtl = Language == "fa";
            _table = new Dictionary<string, string>();
            var asset = Resources.Load<TextAsset>("locales/" + Language);
            if (asset == null)
            {
                Debug.LogWarning("[Khiyar] locale missing: " + Language);
                return;
            }
            foreach (string rawLine in asset.text.Split('\n'))
            {
                string line = rawLine.TrimEnd('\r');
                if (line.Length == 0) continue;
                int tab = line.IndexOf('\t');
                if (tab <= 0) continue;
                string key = line.Substring(0, tab);
                string val = line.Substring(tab + 1).Replace("\\n", "\n").Replace("\\\\", "\\");
                _table[key] = val;
            }
        }

        public static string T(string key)
        {
            return _table.TryGetValue(key, out string v) ? v : key;
        }

        public static string T(string key, string fallback)
        {
            return _table.TryGetValue(key, out string v) ? v : fallback;
        }
    }
}
