// Throne and Sword — Unity client. Royal Academy panel: ten original research
// topics (economy production, training / march / gather speed, battle defence,
// attack and medicine), fed from snapshot.research. Start Research sends a real
// start_research intent; the active row shows its live countdown and offers a
// gem speed-up (speed_up {target:"research"}).

using System.Collections.Generic;
using TMPro;
using UnityEngine;
using UnityEngine.UI;

namespace Khiyar
{
    public static class KhiyarResearchPanel
    {
        static KhiyarHud _hud;
        static bool _rtl;
        static GameObject _root;
        static TextMeshProUGUI _gemsText;
        const int TechCount = 10;

        static readonly string[] TechKeys =
        {
            "agriculture", "logging", "masonry", "coinage", "quartermaster",
            "logistics", "gathering", "fortification", "weapon_mastery", "medicine",
        };
        static readonly int[] EconomyTech = { 0, 1, 2, 3, 4, 6 };
        static readonly int[] MilitaryTech = { 5, 7, 8, 9 };
        static readonly string[] TechIcons =
        {
            "ui/icon_food", "ui/icon_wood", "ui/icon_stone", "ui/icon_gold", "ui/reward_chest",
            "ui/skill_spear", "ui/icon_wood", "ui/skill_shield", "ui/skill_sword", "ui/skill_book",
        };

        static readonly TextMeshProUGUI[] _nameText = new TextMeshProUGUI[TechCount];
        static readonly TextMeshProUGUI[] _status = new TextMeshProUGUI[TechCount];
        static readonly TextMeshProUGUI[] _levelText = new TextMeshProUGUI[TechCount];
        static readonly TextMeshProUGUI[] _costText = new TextMeshProUGUI[TechCount];
        static readonly TextMeshProUGUI[] _buttonLabels = new TextMeshProUGUI[TechCount];
        static readonly GameObject[] _buttons = new GameObject[TechCount];
        static readonly int[] _level = new int[TechCount];
        static readonly int[] _maxLevel = new int[TechCount];
        static readonly bool[] _active = new bool[TechCount];
        static readonly float[] _remaining = new float[TechCount];
        static readonly int[] _costFood = new int[TechCount];
        static readonly int[] _costWood = new int[TechCount];
        static readonly int[] _costStone = new int[TechCount];
        static readonly int[] _costGold = new int[TechCount];
        static readonly int[] _reqKeep = new int[TechCount];

        public static void Build(KhiyarHud hud, RectTransform root, bool rtl)
        {
            _hud = hud;
            _rtl = rtl;
            for (int i = 0; i < TechCount; i++)
            {
                _level[i] = 0; _maxLevel[i] = 5; _active[i] = false; _remaining[i] = 0f;
                _costFood[i] = 100; _costWood[i] = 100; _costStone[i] = 80; _costGold[i] = 50; _reqKeep[i] = 1;
            }
            _root = KhiyarUi.Stretch("ResearchScreen", root).gameObject;
            var bg = _root.AddComponent<Image>();
            bg.sprite = KhiyarUi.Solid(new Color(0.03f, 0.04f, 0.06f, 0.86f));
            bg.color = Color.white;
            bg.raycastTarget = true;

            KhiyarUi.PanelBox(_root.transform, "Header", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -16f),
                new Vector2(900f, 62f), _rtl, new Color(0.06f, 0.075f, 0.10f, 0.94f), KhiyarUi.Gold, 16, 3, true);
            KhiyarUi.Label(_root.transform, "Title", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -22f), new Vector2(860f, 34f),
                KhiyarLocale.T("research.title"), 28f, KhiyarUi.Gold, TextAlignmentOptions.Center, _rtl, true);
            KhiyarUi.Label(_root.transform, "Sub", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -54f), new Vector2(860f, 22f),
                KhiyarLocale.T("research.subtitle"), 15f, KhiyarUi.TextDim, TextAlignmentOptions.Center, _rtl);
            _gemsText = KhiyarUi.Label(_root.transform, "Gems", new Vector2(1f, 1f), new Vector2(1f, 1f), new Vector2(-104f, -30f),
                new Vector2(320f, 34f), KhiyarLocale.T("research.gems") + ": —", 20f, KhiyarUi.Gold, TextAlignmentOptions.Right, _rtl, true);
            KhiyarUi.Btn(_root.transform, "Close", new Vector2(1f, 1f), new Vector2(1f, 1f), new Vector2(-26f, -24f), new Vector2(56f, 56f),
                "✕", 26f, BtnStyle.RoundDark, () => _hud.ClosePanels(), _rtl, out _);

            var body = KhiyarUi.PanelBox(_root.transform, "Body", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -92f),
                new Vector2(1640f, 946f), _rtl, new Color(0.05f, 0.065f, 0.09f, 0.92f), KhiyarUi.GoldDim, 16, 3);

            BuildBranch(body.transform, "research.branch.economy", EconomyTech, -402f);
            BuildBranch(body.transform, "research.branch.military", MilitaryTech, 402f);

            Show(false);
        }

        static void BuildBranch(Transform body, string branchKey, int[] techs, float colX)
        {
            KhiyarUi.Label(body, "Branch_" + branchKey, new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(colX, -12f),
                new Vector2(780f, 34f), KhiyarLocale.T(branchKey), 23f, KhiyarUi.Gold, TextAlignmentOptions.Center, _rtl, true);
            for (int r = 0; r < techs.Length; r++)
            {
                int tech = techs[r];
                float y = -56f - r * 118f;
                var card = KhiyarUi.Img(body, "Tech" + tech, new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(colX, y),
                    new Vector2(778f, 110f), KhiyarUi.Rounded(36, 14, new Color(0.075f, 0.09f, 0.125f, 0.96f),
                        new Color(KhiyarUi.GoldDim.r, KhiyarUi.GoldDim.g, KhiyarUi.GoldDim.b, 0.55f), 2), Color.white, _rtl, true);
                var crt = card.rectTransform;
                var icon = KhiyarUi.Img(crt, "icon", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(16f, 6f), new Vector2(54f, 54f),
                    KhiyarUi.TexSprite(TechIcons[tech]), Color.white, false);
                icon.preserveAspect = true;
                _nameText[tech] = KhiyarUi.Label(crt, "name", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(84f, -10f),
                    new Vector2(400f, 30f), KhiyarLocale.T("research.tech." + TechKeys[tech]), 21f, KhiyarUi.TextMain,
                    TextAlignmentOptions.Left, _rtl, true);
                KhiyarUi.Label(crt, "desc", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(84f, -42f),
                    new Vector2(470f, 26f), KhiyarLocale.T("research.tech." + TechKeys[tech] + ".desc"), 14f, KhiyarUi.TextDim,
                    TextAlignmentOptions.Left, _rtl);
                _costText[tech] = KhiyarUi.Label(crt, "cost", new Vector2(0f, 0f), new Vector2(0f, 0f), new Vector2(84f, 12f),
                    new Vector2(470f, 24f), "", 13f, KhiyarUi.TextMuted, TextAlignmentOptions.Left, _rtl);
                _levelText[tech] = KhiyarUi.Label(crt, "lvl", new Vector2(1f, 1f), new Vector2(1f, 1f), new Vector2(-16f, -12f),
                    new Vector2(200f, 30f), "Lv 0/5", 19f, KhiyarUi.Gold, TextAlignmentOptions.Right, _rtl, true);
                _status[tech] = KhiyarUi.Label(crt, "status", new Vector2(1f, 0f), new Vector2(1f, 0f), new Vector2(-214f, 16f),
                    new Vector2(300f, 26f), "", 14f, KhiyarUi.TextDim, TextAlignmentOptions.Right, _rtl);
                int id = tech;
                var btn = KhiyarUi.Btn(crt, "act", new Vector2(1f, 0f), new Vector2(1f, 0f), new Vector2(-14f, 12f),
                    new Vector2(190f, 48f), KhiyarLocale.T("research.start"), 18f, BtnStyle.Gold, () => OnAction(id), _rtl,
                    out var lbl);
                _buttonLabels[tech] = lbl;
                _buttons[tech] = btn.gameObject;
            }
        }

        static void OnAction(int tech)
        {
            if (_hud.OnIntent == null) return;
            if (_active[tech])
            {
                _hud.OnIntent(new Dictionary<string, object> { { "type", "speed_up" }, { "target", "research" } });
            }
            else
            {
                _hud.OnIntent(new Dictionary<string, object> { { "type", "start_research" }, { "tech", tech } });
            }
        }

        /// <summary>Rows indexed by tech id: {id, level, max, active(0/1), remainingSec, food, wood, stone, gold, requiredKeep}.</summary>
        public static void Refresh(List<int[]> rows)
        {
            if (rows == null) return;
            foreach (var r in rows)
            {
                if (r == null || r.Length < 10 || r[0] < 0 || r[0] >= TechCount) continue;
                int i = r[0];
                _level[i] = r[1];
                _maxLevel[i] = r[2];
                _active[i] = r[3] != 0;
                _remaining[i] = r[4];
                _costFood[i] = Mathf.Max(0, r[5]);
                _costWood[i] = Mathf.Max(0, r[6]);
                _costStone[i] = Mathf.Max(0, r[7]);
                _costGold[i] = Mathf.Max(0, r[8]);
                _reqKeep[i] = r[9];
                Redraw(i);
            }
        }

        static void Redraw(int i)
        {
            bool max = _level[i] >= _maxLevel[i];
            if (_levelText[i] != null) KhiyarUi.SetText(_levelText[i], "Lv " + _level[i] + "/" + _maxLevel[i]);
            if (_costText[i] != null)
            {
                string cost = max ? "" : KhiyarLocale.T("city.cost") + ": " + _costFood[i] + " / " + _costWood[i] + " / " + _costStone[i] + " / " + _costGold[i];
                KhiyarUi.SetText(_costText[i], cost);
            }
            if (_status[i] != null)
            {
                string st = _active[i]
                    ? KhiyarLocale.T("research.active") + "  " + Mathf.CeilToInt(_remaining[i]) + "s"
                    : max ? KhiyarLocale.T("research.max") : KhiyarLocale.T("research.keep_need") + " " + _reqKeep[i];
                KhiyarUi.SetText(_status[i], st);
            }
            if (_buttons[i] != null && _buttons[i].activeSelf == max) _buttons[i].SetActive(!max);
            if (_buttonLabels[i] != null)
                KhiyarUi.SetText(_buttonLabels[i], KhiyarLocale.T(_active[i] ? "research.speedup" : "research.start"));
        }

        public static void TickTimers(float dt)
        {
            if (_root == null || !_root.activeSelf) return;
            for (int i = 0; i < TechCount; i++)
            {
                if (!_active[i]) continue;
                _remaining[i] = Mathf.Max(0f, _remaining[i] - dt);
                if (_status[i] != null)
                    KhiyarUi.SetText(_status[i], KhiyarLocale.T("research.active") + "  " + Mathf.CeilToInt(_remaining[i]) + "s");
            }
        }

        public static void SetGems(long gems)
        {
            if (_gemsText != null) KhiyarUi.SetText(_gemsText, KhiyarLocale.T("research.gems") + ": " + KhiyarUi.FormatResourceOrNumber(gems));
        }

        public static void Show(bool visible)
        {
            if (_root != null) _root.SetActive(visible);
        }
    }
}
