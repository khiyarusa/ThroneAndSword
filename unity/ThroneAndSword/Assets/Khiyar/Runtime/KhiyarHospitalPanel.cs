// Throne and Sword — Unity client. Hospital panel: wounded troops from battle
// (snapshot.hospital.wounded) heal back to the garrison through a timed heal
// queue (heal_troops) that can be finished instantly with gems
// (speed_up {target:"heal"}). Capacity grows with the keep, VIP and medicine.

using System.Collections.Generic;
using TMPro;
using UnityEngine;
using UnityEngine.UI;

namespace Khiyar
{
    public static class KhiyarHospitalPanel
    {
        static KhiyarHud _hud;
        static bool _rtl;
        static GameObject _root;
        static readonly string[] ArmKeys = { "sim.troop_infantry", "sim.troop_archer", "sim.troop_cavalry", "sim.troop_siege" };
        static readonly string[] ArmIcons = { "ui/skill_sword", "ui/skill_bow", "ui/army_banner_turquoise", "ui/skill_spear" };
        static readonly TextMeshProUGUI[] _counts = new TextMeshProUGUI[4];
        static TextMeshProUGUI _capacity, _status;
        static GameObject _healBtn, _speedBtn;
        static TextMeshProUGUI _speedLabel;
        static int[] _wounded = new int[4];
        static int _capacityValue;
        static bool _healing;
        static int _healCount;
        static float _healRemaining;
        static float _healTotal;

        public static void Build(KhiyarHud hud, RectTransform root, bool rtl)
        {
            _hud = hud;
            _rtl = rtl;
            _root = KhiyarUi.Stretch("HospitalScreen", root).gameObject;
            var bg = _root.AddComponent<Image>();
            bg.sprite = KhiyarUi.Solid(new Color(0.03f, 0.04f, 0.06f, 0.86f));
            bg.color = Color.white;
            bg.raycastTarget = true;

            KhiyarUi.PanelBox(_root.transform, "Header", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -16f),
                new Vector2(900f, 62f), _rtl, new Color(0.06f, 0.075f, 0.10f, 0.94f), KhiyarUi.Gold, 16, 3, true);
            KhiyarUi.Label(_root.transform, "Title", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -22f), new Vector2(860f, 34f),
                KhiyarLocale.T("hospital.title"), 28f, KhiyarUi.Gold, TextAlignmentOptions.Center, _rtl, true);
            KhiyarUi.Label(_root.transform, "Sub", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -54f), new Vector2(860f, 22f),
                KhiyarLocale.T("hospital.subtitle"), 15f, KhiyarUi.TextDim, TextAlignmentOptions.Center, _rtl);
            KhiyarUi.Btn(_root.transform, "Close", new Vector2(1f, 1f), new Vector2(1f, 1f), new Vector2(-26f, -24f), new Vector2(56f, 56f),
                "✕", 26f, BtnStyle.RoundDark, () => _hud.ClosePanels(), _rtl, out _);

            var panel = KhiyarUi.PanelBox(_root.transform, "HospitalPanel", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f),
                new Vector2(0f, -10f), new Vector2(1040f, 560f), _rtl, new Color(0.055f, 0.07f, 0.095f, 0.96f), KhiyarUi.Gold, 18, 3, true);
            KhiyarUi.Label(panel.transform, "WoundedTitle", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(28f, -20f),
                new Vector2(500f, 34f), KhiyarLocale.T("hospital.wounded"), 23f, KhiyarUi.Gold, TextAlignmentOptions.Left, _rtl, true);
            _capacity = KhiyarUi.Label(panel.transform, "Capacity", new Vector2(1f, 1f), new Vector2(1f, 1f), new Vector2(-28f, -20f),
                new Vector2(420f, 34f), "", 20f, KhiyarUi.TextDim, TextAlignmentOptions.Right, _rtl);

            for (int i = 0; i < 4; i++)
            {
                var cell = KhiyarUi.Img(panel.transform, "ArmCell" + i, new Vector2(0.5f, 1f), new Vector2(0.5f, 1f),
                    new Vector2(-375f + i * 250f, -92f), new Vector2(232f, 172f),
                    KhiyarUi.Rounded(36, 14, new Color(0.08f, 0.095f, 0.125f, 0.96f), new Color(KhiyarUi.GoldDim.r, KhiyarUi.GoldDim.g, KhiyarUi.GoldDim.b, 0.5f), 2),
                    Color.white, _rtl, true);
                var icon = KhiyarUi.Img(cell.transform, "icon", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -18f),
                    new Vector2(62f, 62f), KhiyarUi.TexSprite(ArmIcons[i]), Color.white, false);
                icon.preserveAspect = true;
                KhiyarUi.Label(cell.transform, "name", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f), new Vector2(0f, 6f),
                    new Vector2(214f, 28f), KhiyarLocale.T(ArmKeys[i]), 18f, KhiyarUi.TextDim, TextAlignmentOptions.Center, _rtl);
                _counts[i] = KhiyarUi.Label(cell.transform, "count", new Vector2(0.5f, 0f), new Vector2(0.5f, 0f), new Vector2(0f, 16f),
                    new Vector2(214f, 44f), "0", 30f, KhiyarUi.TextMain, TextAlignmentOptions.Center, false, true);
            }

            _status = KhiyarUi.Label(panel.transform, "Status", new Vector2(0.5f, 0f), new Vector2(0.5f, 0f), new Vector2(0f, 172f),
                new Vector2(960f, 36f), "", 21f, KhiyarUi.TextMain, TextAlignmentOptions.Center, _rtl);
            KhiyarUi.Label(panel.transform, "Hint", new Vector2(0.5f, 0f), new Vector2(0.5f, 0f), new Vector2(0f, 134f),
                new Vector2(960f, 26f), KhiyarLocale.T("research.tech.medicine.desc"), 14f, KhiyarUi.TextMuted, TextAlignmentOptions.Center, _rtl);

            var heal = KhiyarUi.Btn(panel.transform, "HealBtn", new Vector2(0.5f, 0f), new Vector2(0.5f, 0f), new Vector2(-170f, 40f),
                new Vector2(320f, 64f), KhiyarLocale.T("hospital.heal"), 22f, BtnStyle.Gold, () =>
                {
                    _hud.OnIntent?.Invoke(new Dictionary<string, object> { { "type", "heal_troops" } });
                }, _rtl, out _);
            _healBtn = heal.gameObject;
            var speed = KhiyarUi.Btn(panel.transform, "SpeedBtn", new Vector2(0.5f, 0f), new Vector2(0.5f, 0f), new Vector2(170f, 40f),
                new Vector2(320f, 64f), KhiyarLocale.T("hospital.speedup"), 22f, BtnStyle.Panel, () =>
                {
                    _hud.OnIntent?.Invoke(new Dictionary<string, object> { { "type", "speed_up" }, { "target", "heal" } });
                }, _rtl, out _speedLabel);
            _speedBtn = speed.gameObject;

            Show(false);
        }

        public static void Refresh(int[] wounded, int capacity, bool healing, int healCount, float healRemaining, float healTotal)
        {
            if (wounded != null)
                for (int i = 0; i < 4 && i < wounded.Length; i++) _wounded[i] = wounded[i];
            _capacityValue = capacity;
            _healing = healing;
            _healCount = healCount;
            _healRemaining = healRemaining;
            _healTotal = healTotal;
            Redraw();
        }

        static void Redraw()
        {
            int total = 0;
            for (int i = 0; i < 4; i++)
            {
                total += _wounded[i];
                if (_counts[i] != null) KhiyarUi.SetText(_counts[i], _wounded[i].ToString("N0", System.Globalization.CultureInfo.InvariantCulture));
            }
            if (_capacity != null)
                KhiyarUi.SetText(_capacity, KhiyarLocale.T("hospital.capacity") + ": " + total + " / " + _capacityValue);
            if (_status != null)
            {
                string st = _healing
                    ? KhiyarLocale.T("hospital.healing") + "  " + _healCount + "  ·  " + Mathf.CeilToInt(_healRemaining) + "s"
                    : total > 0 ? KhiyarLocale.T("hospital.wounded") + ": " + total : KhiyarLocale.T("hospital.none");
                KhiyarUi.SetText(_status, st);
            }
            if (_healBtn != null && _healBtn.activeSelf != (total > 0 && !_healing)) _healBtn.SetActive(total > 0 && !_healing);
            if (_speedBtn != null && _speedBtn.activeSelf != _healing) _speedBtn.SetActive(_healing);
        }

        public static void TickTimers(float dt)
        {
            if (_root == null || !_root.activeSelf || !_healing) return;
            _healRemaining = Mathf.Max(0f, _healRemaining - dt);
            if (_status != null)
                KhiyarUi.SetText(_status, KhiyarLocale.T("hospital.healing") + "  " + _healCount + "  ·  " + Mathf.CeilToInt(_healRemaining) + "s");
        }

        public static void Show(bool visible)
        {
            if (_root != null) _root.SetActive(visible);
            if (visible) Redraw();
        }
    }
}
