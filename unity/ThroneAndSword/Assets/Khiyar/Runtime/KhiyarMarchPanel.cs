// Throne and Sword — Unity client. March troop picker: when a hostile camp or
// rival city is clicked on the 3D map, the governor chooses how many infantry,
// archers, cavalry and siege engines leave the city before the real start_march
// intent is sent to the Rust server. Counts are clamped to the live garrison.

using System.Collections.Generic;
using TMPro;
using UnityEngine;
using UnityEngine.UI;

namespace Khiyar
{
    public static class KhiyarMarchPanel
    {
        static KhiyarHud _hud;
        static bool _rtl;
        static GameObject _root;
        static TextMeshProUGUI _title, _total;
        static readonly TextMeshProUGUI[] _counts = new TextMeshProUGUI[4];
        static readonly int[] _picked = new int[4];
        static readonly int[] _caps = new int[4];
        static int _toX, _toY;

        static readonly string[] ArmKeys = { "sim.troop_infantry", "sim.troop_archer", "sim.troop_cavalry", "sim.troop_siege" };
        static readonly string[] ArmIcons = { "ui/skill_sword", "ui/skill_bow", "ui/army_banner_turquoise", "ui/skill_spear" };

        public static void Build(KhiyarHud hud, RectTransform root, bool rtl)
        {
            _hud = hud;
            _rtl = rtl;
            _root = KhiyarUi.Stretch("MarchScreen", root).gameObject;
            var bg = _root.AddComponent<Image>();
            bg.sprite = KhiyarUi.Solid(new Color(0.02f, 0.03f, 0.045f, 0.58f));
            bg.color = Color.white;
            bg.raycastTarget = true;

            var panel = KhiyarUi.PanelBox(_root.transform, "MarchPanel", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f),
                new Vector2(0f, 10f), new Vector2(640f, 520f), _rtl,
                new Color(0.06f, 0.075f, 0.10f, 0.97f), KhiyarUi.Gold, 18, 3, true);
            _title = KhiyarUi.Label(panel.transform, "title", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(28f, -20f),
                new Vector2(540f, 40f), "", 26f, KhiyarUi.Gold, TextAlignmentOptions.Left, _rtl, true);
            KhiyarUi.Btn(panel.transform, "close", new Vector2(1f, 1f), new Vector2(1f, 1f), new Vector2(-16f, -14f),
                new Vector2(50f, 50f), "✕", 22f, BtnStyle.RoundDark, () => Show(false), _rtl, out _);

            for (int i = 0; i < 4; i++)
            {
                float y = -96f - i * 78f;
                var row = KhiyarUi.Img(panel.transform, "ArmRow" + i, new Vector2(0f, 1f), new Vector2(0f, 1f),
                    new Vector2(24f, y), new Vector2(592f, 64f),
                    KhiyarUi.Rounded(32, 12, new Color(0.08f, 0.095f, 0.125f, 0.95f), new Color(0.70f, 0.56f, 0.28f, 0.5f), 2),
                    Color.white, _rtl, true);
                var icon = KhiyarUi.Img(row.transform, "icon" + i, new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(14f, 0f),
                    new Vector2(42f, 42f), KhiyarUi.TexSprite(ArmIcons[i]), Color.white, false);
                icon.preserveAspect = true;
                KhiyarUi.Label(row.transform, "name" + i, new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(68f, 0f),
                    new Vector2(190f, 38f), KhiyarLocale.T(ArmKeys[i]), 20f, KhiyarUi.TextMain, TextAlignmentOptions.Left, _rtl, true);
                int arm = i;
                KhiyarUi.Btn(row.transform, "minus" + i, new Vector2(1f, 0.5f), new Vector2(1f, 0.5f), new Vector2(-236f, 0f),
                    new Vector2(56f, 44f), "−", 24f, BtnStyle.RoundDark, () => Adjust(arm, -10), false, out _);
                _counts[i] = KhiyarUi.Label(row.transform, "count" + i, new Vector2(1f, 0.5f), new Vector2(1f, 0.5f), new Vector2(-146f, 0f),
                    new Vector2(160f, 42f), "0", 24f, KhiyarUi.Gold, TextAlignmentOptions.Center, false, true);
                KhiyarUi.Btn(row.transform, "plus" + i, new Vector2(1f, 0.5f), new Vector2(1f, 0.5f), new Vector2(-16f, 0f),
                    new Vector2(56f, 44f), "+", 24f, BtnStyle.RoundDark, () => Adjust(arm, 10), false, out _);
            }

            _total = KhiyarUi.Label(panel.transform, "total", new Vector2(0f, 0f), new Vector2(0f, 0f), new Vector2(28f, 94f),
                new Vector2(560f, 32f), "", 20f, KhiyarUi.TextDim, TextAlignmentOptions.Left, _rtl);
            KhiyarUi.Btn(panel.transform, "cancel", new Vector2(0f, 0f), new Vector2(0f, 0f), new Vector2(28f, 26f),
                new Vector2(220f, 58f), KhiyarLocale.T("court.close"), 20f, BtnStyle.Panel, () => Show(false), _rtl, out _);
            KhiyarUi.Btn(panel.transform, "send", new Vector2(1f, 0f), new Vector2(1f, 0f), new Vector2(-28f, 26f),
                new Vector2(300f, 58f), KhiyarLocale.T("map.send_march"), 22f, BtnStyle.Gold, Send, _rtl, out _);
            Show(false);
        }

        public static void Open(string targetName, int toX, int toY)
        {
            _toX = toX; _toY = toY;
            _caps[0] = KhiyarBoot.I != null ? KhiyarBoot.I.GarrisonInfantry : 0;
            _caps[1] = KhiyarBoot.I != null ? KhiyarBoot.I.GarrisonArcher : 0;
            _caps[2] = KhiyarBoot.I != null ? KhiyarBoot.I.GarrisonCavalry : 0;
            _caps[3] = KhiyarBoot.I != null ? KhiyarBoot.I.GarrisonSiege : 0;
            for (int i = 0; i < 4; i++) _picked[i] = _caps[i] / 2;
            KhiyarUi.SetText(_title, KhiyarLocale.T("map.send_march") + " · " + targetName);
            Redraw();
            Show(true);
        }

        static void Adjust(int arm, int delta)
        {
            _picked[arm] = Mathf.Clamp(_picked[arm] + delta, 0, _caps[arm]);
            Redraw();
        }

        static void Redraw()
        {
            int total = 0;
            for (int i = 0; i < 4; i++)
            {
                total += _picked[i];
                KhiyarUi.SetText(_counts[i], _picked[i] + "/" + _caps[i]);
            }
            KhiyarUi.SetText(_total, KhiyarLocale.T("sim.troops") + ": " + total);
        }

        static void Send()
        {
            if (KhiyarBoot.I == null) return;
            KhiyarBoot.I.SendMarch(_toX, _toY, _picked[0], _picked[1], _picked[2], _picked[3]);
            Show(false);
        }

        public static void Show(bool visible)
        {
            if (_root != null) _root.SetActive(visible);
        }
    }
}
