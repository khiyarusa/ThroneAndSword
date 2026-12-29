// Throne and Sword — Unity client. Royal Court panel: the Rise-of-Kingdoms
// meta surfaces — quests, events, governor/alliance rankings, notifications,
// VIP and the city build/training queues with live countdown timers. Rows come
// from the authoritative SimSnapshot when connected; the bundled locale copy
// (quest.1..7, event.*, court.*) fills the same rows before the first sync so
// the panel is never empty.

using System;
using System.Collections.Generic;
using TMPro;
using UnityEngine;
using UnityEngine.UI;

namespace Khiyar
{
    public static class KhiyarCourtPanel
    {
        static KhiyarHud _hud;
        static bool _rtl;
        static GameObject _root;
        static readonly List<GameObject> _tabs = new List<GameObject>();
        static readonly List<Image> _tabButtons = new List<Image>();
        static int _activeTab;

        class Row
        {
            public GameObject go;
            public TextMeshProUGUI title, desc, extra;
            public Button button;
            public TextMeshProUGUI buttonLabel;
        }

        static readonly List<Row> QuestRows = new List<Row>();
        static readonly List<Row> EventRows = new List<Row>();
        static readonly List<Row> NotifRows = new List<Row>();
        static readonly List<Row> RankRows = new List<Row>();
        static readonly List<Row> AllyRankRows = new List<Row>();
        static readonly List<Row> ReportRows = new List<Row>();
        static readonly int[] QuestIds = new int[7];
        static readonly int[] EventIds = new int[4];
        static TextMeshProUGUI _vipLevel, _vipPoints, _vipNext, _vipPrivs, _cityBuild, _cityTrain;
        static Image _vipFill;
        static readonly float[] Timers = new float[8];    // event countdown seconds per row (0 = none)

        static readonly string[] TabKeys =
        {
            "court.tab.quests", "court.tab.events", "court.tab.rankings", "court.tab.notifications", "court.tab.vip", "city.title",
            "court.tab.reports",
        };

        static readonly string[] QuestKeys = { "quest.1", "quest.2", "quest.3", "quest.4", "quest.5", "quest.6", "quest.7" };
        static readonly string[] EventKeys = { "event.golden_gather", "event.muster", "event.royal_fair" };

        public static void Build(KhiyarHud hud, RectTransform root, bool rtl)
        {
            _hud = hud;
            _rtl = rtl;
            QuestRows.Clear(); EventRows.Clear(); NotifRows.Clear(); RankRows.Clear(); AllyRankRows.Clear(); ReportRows.Clear();
            _tabs.Clear(); _tabButtons.Clear();
            _root = KhiyarUi.Stretch("CourtScreen", root).gameObject;
            var bg = _root.AddComponent<Image>();
            bg.sprite = KhiyarUi.Solid(new Color(0.03f, 0.04f, 0.06f, 0.84f));
            bg.color = Color.white;
            bg.raycastTarget = true;

            KhiyarUi.PanelBox(_root.transform, "Header", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -18f),
                new Vector2(900f, 62f), _rtl, new Color(0.06f, 0.075f, 0.10f, 0.94f), KhiyarUi.Gold, 16, 3, true);
            KhiyarUi.Label(_root.transform, "Title", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -24f), new Vector2(860f, 34f),
                KhiyarLocale.T("court.title"), 28f, KhiyarUi.Gold, TextAlignmentOptions.Center, _rtl, true);
            KhiyarUi.Label(_root.transform, "Sub", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -56f), new Vector2(860f, 22f),
                KhiyarLocale.T("court.subtitle"), 15f, KhiyarUi.TextDim, TextAlignmentOptions.Center, _rtl);
            KhiyarUi.Btn(_root.transform, "Close", new Vector2(1f, 1f), new Vector2(1f, 1f), new Vector2(-28f, -24f), new Vector2(56f, 56f),
                "✕", 26f, BtnStyle.RoundDark, () => _hud.ClosePanels(), _rtl, out _);

            // tabs
            float tabW = 244f, gap = 8f;
            float total = TabKeys.Length * tabW + (TabKeys.Length - 1) * gap;
            float startX = -total * 0.5f + tabW * 0.5f;
            for (int i = 0; i < TabKeys.Length; i++)
            {
                int idx = i;
                var btn = KhiyarUi.Btn(_root.transform, "CourtTab" + i, new Vector2(0.5f, 1f), new Vector2(0.5f, 1f),
                    new Vector2(startX + i * (tabW + gap), -98f), new Vector2(tabW, 52f), KhiyarLocale.T(TabKeys[i]), 19f,
                    BtnStyle.Panel, () => ShowTab(idx), _rtl, out _);
                _tabButtons.Add(btn.GetComponent<Image>());
            }

            var content = KhiyarUi.PanelBox(_root.transform, "Content", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -162f),
                new Vector2(1560f, 700f), _rtl, new Color(0.055f, 0.07f, 0.095f, 0.93f), KhiyarUi.GoldDim, 16, 3);

            // ---- tab 0: quests ------------------------------------------------
            var quests = MakeTab(content.transform, 0);
            KhiyarUi.Label(quests, "head", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(24f, -14f), new Vector2(700f, 28f),
                KhiyarLocale.T("court.tab.quests"), 21f, KhiyarUi.Gold, TextAlignmentOptions.Left, _rtl, true);
            for (int i = 0; i < 6; i++)
            {
                var row = MakeRow(quests, i, 6, 80f, out _);
                int idx = i;
                row.button.onClick.AddListener(() =>
                {
                    KhiyarAudio.Play("sfx_click");
                    if (_hud.OnIntent != null && QuestIds[idx] > 0)
                    {
                        _hud.OnIntent(new Dictionary<string, object> { { "type", "claim_quest" }, { "quest", QuestIds[idx] } });
                    }
                });
                QuestRows.Add(row);
            }

            // ---- tab 1: events ------------------------------------------------
            var events = MakeTab(content.transform, 1);
            KhiyarUi.Label(events, "head", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(24f, -14f), new Vector2(700f, 28f),
                KhiyarLocale.T("court.tab.events"), 21f, KhiyarUi.Gold, TextAlignmentOptions.Left, _rtl, true);
            for (int i = 0; i < 4; i++)
            {
                var row = MakeRow(events, i, 4, 118f, out _);
                int idx = i;
                row.button.onClick.AddListener(() =>
                {
                    KhiyarAudio.Play("sfx_click");
                    if (_hud.OnIntent != null && EventIds[idx] > 0)
                    {
                        _hud.OnIntent(new Dictionary<string, object> { { "type", "claim_event" }, { "event", EventIds[idx] } });
                    }
                });
                EventRows.Add(row);
            }

            // ---- tab 2: rankings (governors | alliances) -----------------------
            var rankings = MakeTab(content.transform, 2);
            KhiyarUi.Label(rankings, "headG", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(24f, -14f), new Vector2(700f, 28f),
                KhiyarLocale.T("court.rank.governors"), 21f, KhiyarUi.Gold, TextAlignmentOptions.Left, _rtl, true);
            KhiyarUi.Label(rankings, "headA", new Vector2(1f, 1f), new Vector2(1f, 1f), new Vector2(-24f, -14f), new Vector2(700f, 28f),
                KhiyarLocale.T("court.rank.alliances"), 21f, KhiyarUi.Gold, TextAlignmentOptions.Right, _rtl, true);
            for (int i = 0; i < 6; i++)
            {
                RankRows.Add(MakeRankRow(rankings, i, 0f, 740f, 84f));
                AllyRankRows.Add(MakeRankRow(rankings, i, 780f, 740f, 84f));
            }

            // ---- tab 3: notifications ------------------------------------------
            var notifs = MakeTab(content.transform, 3);
            KhiyarUi.Label(notifs, "head", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(24f, -14f), new Vector2(700f, 28f),
                KhiyarLocale.T("court.tab.notifications"), 21f, KhiyarUi.Gold, TextAlignmentOptions.Left, _rtl, true);
            for (int i = 0; i < 7; i++)
            {
                var row = MakeRow(notifs, i, 7, 80f, out _);
                row.button.gameObject.SetActive(false);
                row.extra.gameObject.SetActive(false);
                NotifRows.Add(row);
            }

            // ---- tab 4: VIP ------------------------------------------------------
            var vip = MakeTab(content.transform, 4);
            KhiyarUi.Label(vip, "head", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(24f, -14f), new Vector2(700f, 28f),
                KhiyarLocale.T("court.tab.vip"), 21f, KhiyarUi.Gold, TextAlignmentOptions.Left, _rtl, true);
            var badge = KhiyarUi.Img(vip, "VipBadge", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(30f, -64f), new Vector2(170f, 170f),
                KhiyarUi.Circle(170, new Color(0.12f, 0.09f, 0.22f, 1f), KhiyarUi.Gold, 7), Color.white, false);
            _vipLevel = KhiyarUi.Label(badge.transform, "lvl", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f), new Vector2(0f, 8f), new Vector2(160f, 40f),
                "VIP " + _hud.VipLevel, 30f, KhiyarUi.Gold, TextAlignmentOptions.Center, false, true);
            KhiyarUi.Label(badge.transform, "cap", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f), new Vector2(0f, -30f), new Vector2(160f, 24f),
                KhiyarLocale.T("hud.vip"), 16f, KhiyarUi.TextDim, TextAlignmentOptions.Center, false);
            KhiyarUi.Label(vip, "pointsLabel", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(240f, -74f), new Vector2(420f, 28f),
                KhiyarLocale.T("court.vip.points"), 19f, KhiyarUi.TextDim, TextAlignmentOptions.Left, _rtl);
            _vipPoints = KhiyarUi.Label(vip, "points", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(240f, -104f), new Vector2(420f, 36f),
                "0", 30f, KhiyarUi.TextMain, TextAlignmentOptions.Left, _rtl, true);
            var vbar = KhiyarUi.Bar(vip, "VipBar", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(240f, -152f), new Vector2(700f, 24f),
                0.4f, KhiyarUi.Gold, _rtl, out _vipFill);
            _vipFill = vbar.Find("fill").GetComponent<Image>();
            _vipNext = KhiyarUi.Label(vip, "next", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(240f, -186f), new Vector2(720f, 24f),
                "", 16f, KhiyarUi.TextDim, TextAlignmentOptions.Left, _rtl);
            _vipPrivs = KhiyarUi.Label(vip, "privs", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(240f, -228f), new Vector2(760f, 200f),
                "", 18f, KhiyarUi.TextMain, TextAlignmentOptions.TopLeft, _rtl, false, true);
            KhiyarUi.Label(vip, "hint", new Vector2(0f, 0f), new Vector2(0f, 0f), new Vector2(240f, 70f), new Vector2(760f, 60f),
                KhiyarLocale.T("court.vip.next"), 15f, KhiyarUi.TextMuted, TextAlignmentOptions.BottomLeft, _rtl, false, true);

            // ---- tab 5: city queues / timers -----------------------------------
            var city = MakeTab(content.transform, 5);
            KhiyarUi.Label(city, "head", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(24f, -14f), new Vector2(700f, 28f),
                KhiyarLocale.T("city.title"), 21f, KhiyarUi.Gold, TextAlignmentOptions.Left, _rtl, true);
            var buildRow = KhiyarUi.Img(city, "BuildRow", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -66f), new Vector2(1500f, 96f),
                KhiyarUi.Rounded(32, 14, new Color(0.085f, 0.10f, 0.13f, 0.95f), new Color(KhiyarUi.GoldDim.r, KhiyarUi.GoldDim.g, KhiyarUi.GoldDim.b, 0.5f), 2),
                Color.white, _rtl, true);
            KhiyarUi.Label(buildRow.transform, "label", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(22f, 0f), new Vector2(300f, 30f),
                KhiyarLocale.T("city.build_queue"), 20f, KhiyarUi.Gold, TextAlignmentOptions.Left, _rtl, true);
            _cityBuild = KhiyarUi.Label(buildRow.transform, "value", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(330f, 0f), new Vector2(900f, 34f),
                "", 20f, KhiyarUi.TextMain, TextAlignmentOptions.Left, _rtl);
            var trainRow = KhiyarUi.Img(city, "TrainRow", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -176f), new Vector2(1500f, 96f),
                KhiyarUi.Rounded(32, 14, new Color(0.085f, 0.10f, 0.13f, 0.95f), new Color(KhiyarUi.GoldDim.r, KhiyarUi.GoldDim.g, KhiyarUi.GoldDim.b, 0.5f), 2),
                Color.white, _rtl, true);
            KhiyarUi.Label(trainRow.transform, "label", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(22f, 0f), new Vector2(300f, 30f),
                KhiyarLocale.T("city.training_queue"), 20f, KhiyarUi.Gold, TextAlignmentOptions.Left, _rtl, true);
            _cityTrain = KhiyarUi.Label(trainRow.transform, "value", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(330f, 0f), new Vector2(900f, 34f),
                "", 20f, KhiyarUi.TextMain, TextAlignmentOptions.Left, _rtl);

            string[] actions = { "start_upgrade", "train_troops" };
            string[] actionLabels = { KhiyarLocale.T("city.upgrade_button"), KhiyarLocale.T("city.train_btn") };
            for (int i = 0; i < actions.Length; i++)
            {
                string kind = actions[i];
                var btn = KhiyarUi.Btn(city, "CityAction" + i, new Vector2(0f, 0f), new Vector2(0f, 0f), new Vector2(60f + i * 340f, 40f),
                    new Vector2(320f, 60f), actionLabels[i], 20f, i == 0 ? BtnStyle.Gold : BtnStyle.Panel, () =>
                    {
                        if (_hud.OnIntent == null) return;
                        if (kind == "start_upgrade")
                            _hud.OnIntent(new Dictionary<string, object> { { "type", "start_upgrade" }, { "building", "keep" } });
                        else
                            _hud.OnIntent(new Dictionary<string, object> { { "type", "train_troops" }, { "arm", "infantry" }, { "count", 20 } });
                    }, _rtl, out _);
                btn.name = "CityAction" + i;
            }

            // gem speed-ups for the active build and training timers
            KhiyarUi.Btn(city, "CitySpeed0", new Vector2(0f, 0f), new Vector2(0f, 0f), new Vector2(760f, 40f), new Vector2(300f, 60f),
                KhiyarLocale.T("speedup.finish"), 20f, BtnStyle.Panel,
                () => _hud.OnIntent?.Invoke(new Dictionary<string, object> { { "type", "speed_up" }, { "target", "build" } }), _rtl, out _);
            KhiyarUi.Btn(city, "CitySpeed1", new Vector2(0f, 0f), new Vector2(0f, 0f), new Vector2(1100f, 40f), new Vector2(300f, 60f),
                KhiyarLocale.T("speedup.finish"), 20f, BtnStyle.Panel,
                () => _hud.OnIntent?.Invoke(new Dictionary<string, object> { { "type", "speed_up" }, { "target", "train" } }), _rtl, out _);

            // ---- tab 6: battle reports -----------------------------------------
            var reports = MakeTab(content.transform, 6);
            KhiyarUi.Label(reports, "head", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(24f, -14f), new Vector2(700f, 28f),
                KhiyarLocale.T("court.tab.reports"), 21f, KhiyarUi.Gold, TextAlignmentOptions.Left, _rtl, true);
            for (int i = 0; i < 6; i++)
            {
                var row = MakeRow(reports, i, 6, 92f, out _);
                row.button.gameObject.SetActive(false);
                ReportRows.Add(row);
            }

            // seed with the bundled locale copy until the first snapshot arrives
            SeedFromLocale();
            ShowTab(0);
            _root.SetActive(false);
        }

        static RectTransform MakeTab(Transform content, int index)
        {
            var tab = KhiyarUi.Stretch("CourtTabContent" + index, content, 0, 0, 0, 0);
            _tabs.Add(tab.gameObject);
            return tab;
        }

        static Row MakeRow(Transform parent, int index, int count, float height, out float unused)
        {
            unused = 0f;
            float y = -46f - index * (height + 10f);
            var row = new Row();
            var img = KhiyarUi.Img(parent, "Row" + index, new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, y),
                new Vector2(1500f, height), KhiyarUi.Rounded(32, 14, new Color(0.085f, 0.10f, 0.13f, 0.95f),
                    new Color(KhiyarUi.GoldDim.r, KhiyarUi.GoldDim.g, KhiyarUi.GoldDim.b, 0.45f), 2), Color.white, _rtl, true);
            row.go = img.gameObject;
            row.title = KhiyarUi.Label(img.transform, "title", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(24f, height * 0.22f),
                new Vector2(980f, 30f), "", 21f, KhiyarUi.TextMain, TextAlignmentOptions.Left, _rtl, true);
            row.desc = KhiyarUi.Label(img.transform, "desc", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(24f, -height * 0.2f),
                new Vector2(980f, 26f), "", 15f, KhiyarUi.TextDim, TextAlignmentOptions.Left, _rtl);
            row.extra = KhiyarUi.Label(img.transform, "extra", new Vector2(1f, 0.5f), new Vector2(1f, 0.5f), new Vector2(-190f, 0f),
                new Vector2(260f, 30f), "", 18f, KhiyarUi.Gold, TextAlignmentOptions.Right, _rtl, true);
            var btn = KhiyarUi.Btn(img.transform, "claim", new Vector2(1f, 0.5f), new Vector2(1f, 0.5f), new Vector2(-20f, 0f),
                new Vector2(150f, 50f), KhiyarLocale.T("court.claim"), 18f, BtnStyle.Gold, null, _rtl, out row.buttonLabel);
            row.button = btn;
            return row;
        }

        static Row MakeRankRow(Transform parent, int index, float xOffset, float width, float height)
        {
            var row = new Row();
            var img = KhiyarUi.Img(parent, "RankRow" + index + "_" + (int)xOffset, new Vector2(0.5f, 1f), new Vector2(0.5f, 1f),
                new Vector2(xOffset, -52f - index * (height + 8f)), new Vector2(width, height),
                KhiyarUi.Rounded(32, 14, new Color(0.085f, 0.10f, 0.13f, 0.95f), new Color(KhiyarUi.GoldDim.r, KhiyarUi.GoldDim.g, KhiyarUi.GoldDim.b, 0.45f), 2),
                Color.white, _rtl, true);
            row.go = img.gameObject;
            row.title = KhiyarUi.Label(img.transform, "rank", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(22f, 0f), new Vector2(70f, 32f),
                "", 22f, KhiyarUi.Gold, TextAlignmentOptions.Left, false, true);
            row.desc = KhiyarUi.Label(img.transform, "name", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(96f, 0f), new Vector2(380f, 30f),
                "", 20f, KhiyarUi.TextMain, TextAlignmentOptions.Left, _rtl, true);
            row.extra = KhiyarUi.Label(img.transform, "power", new Vector2(1f, 0.5f), new Vector2(1f, 0.5f), new Vector2(-22f, 0f), new Vector2(220f, 30f),
                "", 19f, KhiyarUi.Gold, TextAlignmentOptions.Right, _rtl, true);
            row.button = null;
            return row;
        }

        static void SeedFromLocale()
        {
            for (int i = 0; i < QuestRows.Count; i++)
            {
                string key = QuestKeys[i];
                KhiyarUi.SetText(QuestRows[i].title, KhiyarLocale.T(key + ".title"));
                KhiyarUi.SetText(QuestRows[i].desc, KhiyarLocale.T(key + ".desc"));
                KhiyarUi.SetText(QuestRows[i].extra, i < 2 ? KhiyarLocale.T("court.claim") : KhiyarLocale.T("court.in_progress"));
                QuestRows[i].button.gameObject.SetActive(i < 2);
            }
            for (int i = 0; i < EventRows.Count; i++)
            {
                string key = EventKeys[i % EventKeys.Length];
                KhiyarUi.SetText(EventRows[i].title, KhiyarLocale.T(key + ".name"));
                KhiyarUi.SetText(EventRows[i].desc, KhiyarLocale.T(key + ".desc"));
                KhiyarUi.SetText(EventRows[i].extra, KhiyarLocale.T("court.events.active"));
                EventRows[i].button.gameObject.SetActive(i == 0);
            }
            for (int i = 0; i < NotifRows.Count; i++)
            {
                string[] keys = { "notify.event_started", "notify.help_received", "notify.quest_claimed", "notify.alliance_donation", "notify.building_upgraded", "notify.training_done", "notify.battle_won" };
                KhiyarUi.SetText(NotifRows[i].title, KhiyarLocale.T(keys[i % keys.Length]));
                KhiyarUi.SetText(NotifRows[i].desc, KhiyarLocale.T("court.notifications"));
            }
            string[] names = { "hud.player_name", "cmd.ardeshir.name", "cmd.shapur.name", "cmd.farrokh.name", "cmd.kianoush.name", "cmd.mahin.name" };
            int[] powers = { 482500, 412300, 388100, 356700, 331200, 298400 };
            for (int i = 0; i < RankRows.Count; i++)
            {
                KhiyarUi.SetText(RankRows[i].title, (i + 1).ToString());
                KhiyarUi.SetText(RankRows[i].desc, KhiyarLocale.T(names[i % names.Length]));
                KhiyarUi.SetText(RankRows[i].extra, powers[i % powers.Length].ToString("N0", System.Globalization.CultureInfo.InvariantCulture));
            }
            string[] allyKeys = { "alliance.sun_shield.name", "alliance.lions.name", "alliance.eagles.name", "alliance.crown.name", "alliance.star.name", "ally.no_alliance" };
            for (int i = 0; i < AllyRankRows.Count; i++)
            {
                KhiyarUi.SetText(AllyRankRows[i].title, (i + 1).ToString());
                KhiyarUi.SetText(AllyRankRows[i].desc, KhiyarLocale.T(allyKeys[i % allyKeys.Length]));
                KhiyarUi.SetText(AllyRankRows[i].extra, (12480500 - i * 1350000).ToString("N0", System.Globalization.CultureInfo.InvariantCulture));
            }
            KhiyarUi.SetText(_vipPoints, "0");
            KhiyarUi.SetText(_vipNext, "");
            KhiyarUi.SetText(_vipPrivs, KhiyarLocale.T("court.vip.priv_prod") + "\\n" + KhiyarLocale.T("court.vip.priv_build") + "\\n"
                + KhiyarLocale.T("court.vip.priv_march") + "\\n" + KhiyarLocale.T("court.vip.priv_gather"));
            KhiyarUi.SetText(_cityBuild, KhiyarLocale.T("city.queue_empty"));
            KhiyarUi.SetText(_cityTrain, KhiyarLocale.T("city.training_empty"));
        }

        public static void Show(bool visible)
        {
            if (_root != null) _root.SetActive(visible);
        }

        public static void OpenTab(int index)
        {
            if (_root != null) _root.SetActive(true);
            ShowTab(Mathf.Clamp(index, 0, TabKeys.Length - 1));
        }

        static void ShowTab(int index)
        {
            _activeTab = index;
            for (int i = 0; i < _tabs.Count; i++)
            {
                if (_tabs[i] != null) _tabs[i].SetActive(i == index);
                if (i < _tabButtons.Count && _tabButtons[i] != null)
                {
                    _tabButtons[i].sprite = KhiyarUi.Rounded(48, 12, i == index ? new Color(0.92f, 0.72f, 0.30f, 1f) : KhiyarUi.Panel,
                        i == index ? new Color(1f, 0.92f, 0.66f, 1f) : new Color(KhiyarUi.GoldDim.r, KhiyarUi.GoldDim.g, KhiyarUi.GoldDim.b, 0.7f), 3);
                }
            }
        }

        // ---- snapshot binding -------------------------------------------------
        public static void RefreshQuests(List<string[]> rows)
        {
            for (int i = 0; i < QuestRows.Count; i++)
            {
                var row = QuestRows[i];
                if (i < rows.Count && rows[i] != null)
                {
                    QuestIds[i] = int.TryParse(rows[i][0], out int id) ? id : 0;
                    KhiyarUi.SetText(row.title, rows[i][1]);
                    KhiyarUi.SetText(row.desc, rows[i][2]);
                    KhiyarUi.SetText(row.extra, rows[i][3]);
                    row.button.gameObject.SetActive(rows[i][4] == "1");
                }
                else
                {
                    QuestIds[i] = 0;
                    KhiyarUi.SetText(row.title, "");
                    KhiyarUi.SetText(row.desc, "");
                    KhiyarUi.SetText(row.extra, "");
                    row.button.gameObject.SetActive(false);
                }
            }
        }

        public static void RefreshEvents(List<string[]> rows)
        {
            for (int i = 0; i < EventRows.Count; i++)
            {
                var row = EventRows[i];
                if (i < rows.Count && rows[i] != null)
                {
                    EventIds[i] = int.TryParse(rows[i][0], out int id) ? id : 0;
                    KhiyarUi.SetText(row.title, rows[i][1]);
                    KhiyarUi.SetText(row.desc, rows[i][2]);
                    KhiyarUi.SetText(row.extra, rows[i][3]);
                    row.button.gameObject.SetActive(rows[i][4] == "1");
                    Timers[i] = float.TryParse(rows[i][5], System.Globalization.NumberStyles.Float, System.Globalization.CultureInfo.InvariantCulture, out float rem) ? rem : 0f;
                }
                else
                {
                    Timers[i] = 0f;
                    EventIds[i] = 0;
                    KhiyarUi.SetText(row.title, "");
                    KhiyarUi.SetText(row.desc, "");
                    KhiyarUi.SetText(row.extra, "");
                    row.button.gameObject.SetActive(false);
                }
            }
        }

        public static void RefreshRankings(List<string[]> governors, List<string[]> alliances)
        {
            for (int i = 0; i < RankRows.Count; i++)
            {
                if (i < governors.Count && governors[i] != null)
                {
                    KhiyarUi.SetText(RankRows[i].title, governors[i][0]);
                    KhiyarUi.SetText(RankRows[i].desc, governors[i][1]);
                    KhiyarUi.SetText(RankRows[i].extra, governors[i][2]);
                }
                else
                {
                    KhiyarUi.SetText(RankRows[i].title, "");
                    KhiyarUi.SetText(RankRows[i].desc, "");
                    KhiyarUi.SetText(RankRows[i].extra, "");
                }
                if (i < alliances.Count && alliances[i] != null)
                {
                    KhiyarUi.SetText(AllyRankRows[i].title, alliances[i][0]);
                    KhiyarUi.SetText(AllyRankRows[i].desc, alliances[i][1]);
                    KhiyarUi.SetText(AllyRankRows[i].extra, alliances[i][2]);
                }
                else
                {
                    KhiyarUi.SetText(AllyRankRows[i].title, "");
                    KhiyarUi.SetText(AllyRankRows[i].desc, "");
                    KhiyarUi.SetText(AllyRankRows[i].extra, "");
                }
            }
        }

        public static void RefreshNotifications(List<string> lines)
        {
            for (int i = 0; i < NotifRows.Count; i++)
            {
                bool has = i < lines.Count && lines[i] != null;
                KhiyarUi.SetText(NotifRows[i].title, has ? lines[i] : "");
                KhiyarUi.SetText(NotifRows[i].desc, has ? KhiyarLocale.T("court.tab.notifications") : "");
            }
        }

        /// <summary>Battle reports: rows of {victory(0/1), target, rounds, losses, lootLabel}.</summary>
        public static void RefreshReports(List<string[]> rows)
        {
            for (int i = 0; i < ReportRows.Count; i++)
            {
                var row = ReportRows[i];
                bool has = rows != null && i < rows.Count;
                row.go.SetActive(has);
                if (!has) continue;
                var r = rows[i];
                bool victory = r.Length > 0 && r[0] == "1";
                KhiyarUi.SetText(row.title, (victory ? KhiyarLocale.T("court.report.victory") : KhiyarLocale.T("court.report.defeat")) + " · " + (r.Length > 1 ? r[1] : ""));
                string desc = r.Length > 2 ? KhiyarLocale.T("court.report.rounds") + ": " + r[2] : "";
                if (r.Length > 3) desc += "   ·   " + KhiyarLocale.T("court.report.losses") + ": " + r[3];
                KhiyarUi.SetText(row.desc, desc);
                KhiyarUi.SetText(row.extra, r.Length > 4 ? r[4] : "");
                row.extra.color = victory ? KhiyarUi.Gold : KhiyarUi.TextDim;
            }
        }

        public static void RefreshVip(int level, long points, long nextThreshold, float progress01)
        {
            KhiyarUi.SetText(_vipLevel, "VIP " + level);
            KhiyarUi.SetText(_vipPoints, points.ToString("N0", System.Globalization.CultureInfo.InvariantCulture));
            string next = nextThreshold > 0
                ? KhiyarLocale.T("court.vip.next") + ": " + nextThreshold.ToString("N0", System.Globalization.CultureInfo.InvariantCulture)
                : KhiyarLocale.T("court.vip.level") + " " + level;
            KhiyarUi.SetText(_vipNext, next);
            if (_vipFill != null)
            {
                var rt = _vipFill.rectTransform;
                float parentW = ((RectTransform)rt.parent).sizeDelta.x;
                rt.sizeDelta = new Vector2(Mathf.Max(4f, (parentW - 4f) * Mathf.Clamp01(progress01)), rt.sizeDelta.y);
            }
        }

        public static void RefreshCity(string buildLine, string trainLine)
        {
            KhiyarUi.SetText(_cityBuild, buildLine);
            KhiyarUi.SetText(_cityTrain, trainLine);
        }

        /// <summary>Called every frame by the boot loop to tick the event countdowns.</summary>
        public static void TickTimers(float dt)
        {
            for (int i = 0; i < EventRows.Count && i < 4; i++)
            {
                if (Timers[i] <= 0f) continue;
                Timers[i] = Mathf.Max(0f, Timers[i] - dt);
                int seconds = Mathf.CeilToInt(Timers[i]);
                KhiyarUi.SetText(EventRows[i].extra, KhiyarLocale.T("court.events.remaining") + " "
                    + (seconds / 60).ToString("00") + ":" + (seconds % 60).ToString("00"));
            }
        }
    }
}
