// Throne and Sword — Unity client. HUD laid out to LAYOUT-SPEC (1920x1080):
// top-left portrait 96px + two-line name/power + VIP badge; top-centre five
// 180x44 resource cells (food, wood, stone, gold, gem) each with a + button;
// top-right 220x160 minimap with coordinates + search; right column 72px round
// buttons sp.16 (events, missions, alliance, email, bag); left column 72px
// buttons (commanders, items, research); bottom-left 640x56 chat bar;
// bottom-right 120x120 switch button + army buttons; centre-bottom left to the
// 3D scene. Persian mirrors the layout (RTL anchors + TMP right-to-left).

using System;
using System.Collections.Generic;
using TMPro;
using UnityEngine;
using UnityEngine.UI;

namespace Khiyar
{
    public class KhiyarHud : MonoBehaviour
    {
        public enum ScreenKind { City, Map, Commander, Alliance, Court, Chat, Research, Hospital }

        public static KhiyarHud I;

        public ScreenKind Current { get; private set; }
        public ScreenKind LastSceneScreen { get; private set; } = ScreenKind.City;
        public bool Rtl { get; private set; }
        public Canvas Canvas { get; private set; }

        RectTransform _root;
        GameObject _hudRoot;
        TextMeshProUGUI _playerName, _playerPower, _vipText, _coordsText, _chatText, _bigCaption, _marchChipText, _statusText, _timerText;
        Image _timerChip;
        string _timerValue = "";
        TextMeshProUGUI[] _resValue = new TextMeshProUGUI[5];
        Image _xpFill;
        Image _bigIcon;

        public readonly long[] Resources = { 74100, 96700, 112300, 128400, 8562 }; // food wood stone gold gem
        public long PlayerPower = 48250;
        public int VipLevel = 8;
        public string PlayerNameKey = "hud.player_name";
        public Action<ScreenKind> OnScreenRequested;
        public Action<Dictionary<string, object>> OnIntent;
        readonly System.Collections.Generic.List<TextMeshProUGUI> _dynamic = new System.Collections.Generic.List<TextMeshProUGUI>();

        public static readonly string[] ResourceKeys = { "sim.resource_food", "sim.resource_wood", "sim.resource_stone", "sim.resource_gold", "hud.gems" };
        public static readonly string[] ResourceIcons = { "ui/icon_food", "ui/icon_wood", "ui/icon_stone", "ui/icon_gold", null };

        public void Init(ScreenKind start)
        {
            I = this;
            Rtl = KhiyarLocale.Rtl;
            BuildCanvas();
            BuildHud();
            KhiyarPanels.Build(this, _root, Rtl, intent => OnIntent?.Invoke(intent));
            KhiyarCourtPanel.Build(this, _root, Rtl);
            KhiyarChatPanel.Build(this, _root, Rtl);
            KhiyarMarchPanel.Build(this, _root, Rtl);
            KhiyarResearchPanel.Build(this, _root, Rtl);
            KhiyarHospitalPanel.Build(this, _root, Rtl);
            ShowScreen(start);
        }

        void BuildCanvas()
        {
            var go = new GameObject("KhiyarCanvas", typeof(RectTransform));
            go.transform.SetParent(transform, false);
            Canvas = go.AddComponent<Canvas>();
            Canvas.renderMode = RenderMode.ScreenSpaceOverlay;
            Canvas.sortingOrder = 100;
            var scaler = go.AddComponent<CanvasScaler>();
            scaler.uiScaleMode = CanvasScaler.ScaleMode.ScaleWithScreenSize;
            scaler.referenceResolution = new Vector2(1920f, 1080f);
            scaler.screenMatchMode = CanvasScaler.ScreenMatchMode.MatchWidthOrHeight;
            scaler.matchWidthOrHeight = 0.5f;
            go.AddComponent<GraphicRaycaster>();
            _root = go.GetComponent<RectTransform>();
            var es = go.AddComponent<UnityEngine.EventSystems.EventSystem>();
            es.sendNavigationEvents = false;
            if (UnityEngine.Object.FindAnyObjectByType<UnityEngine.EventSystems.StandaloneInputModule>() == null)
                go.AddComponent<UnityEngine.EventSystems.StandaloneInputModule>();
        }

        Button IconRound(Transform parent, string name, Vector2 anchor, Vector2 pivot, Vector2 pos, float size, string iconRes,
            Action onClick, bool badge = false, BtnStyle style = BtnStyle.Round)
        {
            var btn = KhiyarUi.Btn(parent, name, anchor, pivot, pos, new Vector2(size, size), "", 0, style, onClick, Rtl, out _);
            var icon = KhiyarUi.Img(btn.transform, name + "_icon", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f), Vector2.zero,
                new Vector2(size * 0.58f, size * 0.58f), KhiyarUi.TexSprite(iconRes), Color.white, false);
            icon.preserveAspect = true;
            if (badge)
            {
                KhiyarUi.Img(btn.transform, name + "_badge", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f),
                    new Vector2(size * 0.34f, size * 0.34f), new Vector2(size * 0.26f, size * 0.26f),
                    KhiyarUi.Circle(32, KhiyarUi.Crimson, new Color(1f, 0.9f, 0.85f, 1f), 3), Color.white, false);
            }
            return btn;
        }

        void BuildHud()
        {
            _hudRoot = KhiyarUi.Stretch("HUD", _root).gameObject;

            // ---- top-left: portrait 96px + name/power + VIP ----------------
            var portrait = KhiyarUi.Portrait(_hudRoot.transform, "PlayerPortrait", new Vector2(0f, 1f), new Vector2(0f, 1f),
                new Vector2(26f, -22f), 96f, "portraits/hero_2", Rtl);
            _playerName = KhiyarUi.Label(_hudRoot.transform, "PlayerName", new Vector2(0f, 1f), new Vector2(0f, 1f),
                new Vector2(136f, -30f), new Vector2(360f, 34f), KhiyarLocale.T("hud.player_name"), 24f,
                KhiyarUi.TextMain, TextAlignmentOptions.Left, Rtl, true);
            _playerPower = KhiyarUi.Label(_hudRoot.transform, "PlayerPower", new Vector2(0f, 1f), new Vector2(0f, 1f),
                new Vector2(136f, -62f), new Vector2(360f, 26f), KhiyarLocale.T("hud.power") + ": 48,250", 17f,
                KhiyarUi.Gold, TextAlignmentOptions.Left, Rtl);
            var xpRt = KhiyarUi.Bar(_hudRoot.transform, "XpBar", new Vector2(0f, 1f), new Vector2(0f, 1f),
                new Vector2(136f, -90f), new Vector2(250f, 12f), 0.62f, KhiyarUi.Teal, Rtl, out _xpFill);
            _xpFill = xpRt.Find("fill").GetComponent<Image>();

            var vip = KhiyarUi.Img(_hudRoot.transform, "VipBadge", new Vector2(0f, 1f), new Vector2(0f, 1f),
                new Vector2(26f, -126f), new Vector2(100f, 26f),
                KhiyarUi.Rounded(40, 12, new Color(0.36f, 0.20f, 0.62f, 0.95f), KhiyarUi.Gold, 2), Color.white, Rtl, true);
            _vipText = KhiyarUi.Label(vip.transform, "VipText", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f), Vector2.zero,
                new Vector2(98f, 24f), "VIP " + VipLevel, 15f, KhiyarUi.Gold, TextAlignmentOptions.Center, Rtl, true);

            // ---- top-centre: five resource cells 180x44 --------------------
            const float cellW = 180f, cellH = 44f, gap = 8f;
            float totalW = cellW * 5f + gap * 4f;
            float startX = -totalW * 0.5f + cellW * 0.5f;
            for (int i = 0; i < 5; i++)
            {
                float cx = startX + i * (cellW + gap);
                var cell = KhiyarUi.Img(_hudRoot.transform, "ResCell" + i, new Vector2(0.5f, 1f), new Vector2(0.5f, 1f),
                    new Vector2(cx, -18f), new Vector2(cellW, cellH),
                    KhiyarUi.Rounded(40, 14, new Color(0.055f, 0.07f, 0.095f, 0.90f), new Color(KhiyarUi.GoldDim.r, KhiyarUi.GoldDim.g, KhiyarUi.GoldDim.b, 0.75f), 2),
                    Color.white, false, true);
                var cellRt = cell.rectTransform;
                Image icon;
                if (ResourceIcons[i] != null)
                {
                    icon = KhiyarUi.Img(cellRt, "icon", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(10f, 0f),
                        new Vector2(32f, 32f), KhiyarUi.TexSprite(ResourceIcons[i]), Color.white, false);
                    icon.preserveAspect = true;
                }
                else
                {
                    icon = KhiyarUi.Img(cellRt, "icon", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(11f, 0f),
                        new Vector2(30f, 30f), KhiyarUi.Gem(64, new Color(0.30f, 0.62f, 0.98f, 1f), new Color(0.72f, 0.9f, 1f, 1f)),
                        Color.white, false);
                }
                _resValue[i] = KhiyarUi.Label(cellRt, "value", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(50f, 0f),
                    new Vector2(88f, 30f), FormatResource(Resources[i]), 19f, KhiyarUi.TextMain, TextAlignmentOptions.Left, false, true);
                var plus = KhiyarUi.Btn(cellRt, "plus", new Vector2(1f, 0.5f), new Vector2(1f, 0.5f), new Vector2(-6f, 0f),
                    new Vector2(30f, 30f), "+", 22f, BtnStyle.Gold, () => KhiyarAudio.Play("sfx_coin"), false, out _);
                _resValue[i].color = KhiyarUi.TextMain;
            }

            // ---- top-right: minimap 220x160 + coordinates + search ---------
            var mapFrame = KhiyarUi.Img(_hudRoot.transform, "MinimapFrame", new Vector2(1f, 1f), new Vector2(1f, 1f),
                new Vector2(-20f, -16f), new Vector2(232f, 172f),
                KhiyarUi.Rounded(40, 14, new Color(0.05f, 0.065f, 0.09f, 0.92f), KhiyarUi.Gold, 3), Color.white, Rtl, true);
            var mini = KhiyarUi.Img(mapFrame.transform, "Minimap", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f), Vector2.zero,
                new Vector2(220f, 160f), KhiyarMinimap.Build(), Color.white, false);
            mini.preserveAspect = false;
            _coordsText = KhiyarUi.Label(_hudRoot.transform, "Coords", new Vector2(1f, 1f), new Vector2(1f, 1f),
                new Vector2(-20f, -194f), new Vector2(232f, 24f), KhiyarLocale.T("map.coords") + ": 20, 20", 15f,
                KhiyarUi.TextDim, TextAlignmentOptions.Right, Rtl);
            IconRound(_hudRoot.transform, "SearchButton", new Vector2(1f, 1f), new Vector2(1f, 1f), new Vector2(-262f, -22f), 62f,
                "ui/minimap_frame", () => { }, false, BtnStyle.RoundDark);

            // ---- right column: 5 round buttons 72px, spacing 16 ------------
            string[] rightIcons = { "ui/crown", "ui/trophy", "ui/alliance_emblem", "ui/mail_icon", "ui/reward_chest" };
            float y = -218f;
            for (int i = 0; i < rightIcons.Length; i++)
            {
                int idx = i;
                IconRound(_hudRoot.transform, "RightBtn" + i, new Vector2(1f, 1f), new Vector2(1f, 1f), new Vector2(-32f, y), 72f,
                    rightIcons[i], () => OnRightButton(idx), idx == 0 || idx == 4);
                y -= 72f + 16f;
            }

            // ---- left column: commanders, items, research ------------------
            y = -190f;
            string[] leftRealIcons = { "portraits/hero_1", "ui/equip_helmet", "ui/skill_book" };
            for (int i = 0; i < leftRealIcons.Length; i++)
            {
                int idx = i;
                IconRound(_hudRoot.transform, "LeftBtn" + i, new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(38f, y), 72f,
                    leftRealIcons[i], () => OnLeftButton(idx), idx == 0);
                y -= 72f + 16f;
            }

            // ---- bottom-left: chat bar 640x56 ------------------------------
            var chat = KhiyarUi.Img(_hudRoot.transform, "ChatBar", new Vector2(0f, 0f), new Vector2(0f, 0f),
                new Vector2(24f, 20f), new Vector2(640f, 56f),
                KhiyarUi.Rounded(40, 16, new Color(0.05f, 0.065f, 0.09f, 0.90f), new Color(KhiyarUi.GoldDim.r, KhiyarUi.GoldDim.g, KhiyarUi.GoldDim.b, 0.7f), 2),
                Color.white, Rtl, true);
            chat.raycastTarget = true;
            var chatBtn = chat.gameObject.AddComponent<Button>();
            chatBtn.targetGraphic = chat;
            chatBtn.onClick.AddListener(() =>
            {
                KhiyarAudio.Play("sfx_panel_open");
                OnScreenRequested?.Invoke(ScreenKind.Chat);
            });
            KhiyarUi.Img(chat.transform, "ChatIcon", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(12f, 0f),
                new Vector2(38f, 38f), KhiyarUi.TexSprite("ui/mail_icon"), Color.white, false);
            KhiyarUi.Portrait(chat.transform, "ChatAvatar", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(70f, 0f), 40f,
                "ui/equip_helmet", false, KhiyarUi.Teal);
            _chatText = KhiyarUi.Label(chat.transform, "ChatText", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(104f, 0f),
                new Vector2(520f, 40f), KhiyarLocale.T("hud.chat_preview"), 17f, KhiyarUi.TextMain, TextAlignmentOptions.Left, Rtl);

            // ---- bottom-right: big 120x120 switch button + army buttons ----
            var big = KhiyarUi.Btn(_hudRoot.transform, "BigSwitch", new Vector2(1f, 0f), new Vector2(1f, 0f), new Vector2(-28f, 22f),
                new Vector2(120f, 120f), "", 0, BtnStyle.Round, () => OnBigButton(), Rtl, out _);
            _bigIcon = KhiyarUi.Img(big.transform, "BigIcon", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f), new Vector2(0f, 8f),
                new Vector2(62f, 62f), KhiyarUi.TexSprite("ui/skill_sword"), Color.white, false);
            _bigIcon.preserveAspect = true;
            _bigCaption = KhiyarUi.Label(big.transform, "BigCaption", new Vector2(0.5f, 0f), new Vector2(0.5f, 0f), new Vector2(0f, 14f),
                new Vector2(112f, 24f), KhiyarLocale.T("nav.city"), 15f, KhiyarUi.Gold, TextAlignmentOptions.Center, Rtl, true);

            string[] armyIcons = { "ui/skill_sword", "ui/skill_bow", "ui/skill_shield" };
            for (int i = 0; i < armyIcons.Length; i++)
            {
                int idx = i;
                IconRound(_hudRoot.transform, "ArmyBtn" + i, new Vector2(1f, 0f), new Vector2(1f, 0f),
                    new Vector2(-166f, 28f + i * 62f), 54f, armyIcons[i], () => OnArmyButton(idx), false, BtnStyle.RoundDark);
            }

            // ---- march chip (map screen) above the switch button -----------
            var chip = KhiyarUi.Img(_hudRoot.transform, "MarchChip", new Vector2(1f, 0f), new Vector2(1f, 0f), new Vector2(-166f, 216f),
                new Vector2(280f, 76f), KhiyarUi.Rounded(40, 14, new Color(0.05f, 0.065f, 0.09f, 0.88f), new Color(KhiyarUi.GoldDim.r, KhiyarUi.GoldDim.g, KhiyarUi.GoldDim.b, 0.7f), 2),
                Color.white, Rtl, true);
            _marchChipText = KhiyarUi.Label(chip.transform, "MarchText", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f), new Vector2(0f, 10f),
                new Vector2(264f, 30f), "", 16f, KhiyarUi.TextMain, TextAlignmentOptions.Center, Rtl);
            KhiyarUi.Label(chip.transform, "MarchTitle", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f), new Vector2(0f, -16f),
                new Vector2(264f, 24f), KhiyarLocale.T("sim.marches_title"), 15f, KhiyarUi.Gold, TextAlignmentOptions.Center, Rtl, true);
            chip.gameObject.name = "MarchChip";

            // live timer chip (build / training queue countdown from the server snapshot)
            _timerChip = KhiyarUi.Img(_hudRoot.transform, "TimerChip", new Vector2(1f, 0f), new Vector2(1f, 0f), new Vector2(-166f, 138f),
                new Vector2(280f, 44f), KhiyarUi.Rounded(32, 12, new Color(0.05f, 0.065f, 0.09f, 0.88f), new Color(KhiyarUi.Teal.r, KhiyarUi.Teal.g, KhiyarUi.Teal.b, 0.7f), 2),
                Color.white, Rtl, true);
            _timerText = KhiyarUi.Label(_timerChip.transform, "TimerText", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f), Vector2.zero,
                new Vector2(268f, 36f), "", 16f, KhiyarUi.TextMain, TextAlignmentOptions.Center, Rtl);
            _timerChip.gameObject.SetActive(false);
            _statusText = KhiyarUi.Label(_hudRoot.transform, "StatusLine", new Vector2(0.5f, 0f), new Vector2(0.5f, 0f), new Vector2(0f, 22f),
                new Vector2(600f, 24f), "", 15f, KhiyarUi.TextDim, TextAlignmentOptions.Center, Rtl);
        }

        public void OpenCourt(int tab)
        {
            OnScreenRequested?.Invoke(ScreenKind.Court);
            KhiyarCourtPanel.OpenTab(tab);
        }

        void OnRightButton(int idx)
        {
            switch (idx)
            {
                case 0: OpenCourt(1); break;   // events (royal missions)
                case 1: OpenCourt(0); break;   // quests
                case 2: OnScreenRequested?.Invoke(ScreenKind.Alliance); break;
                case 3: OpenCourt(3); break;   // mail -> notifications
                case 4: OpenCourt(5); break;   // bag -> city queues
                default: KhiyarAudio.Play("sfx_panel_open"); break;
            }
        }

        void OnLeftButton(int idx)
        {
            if (idx == 0) OnScreenRequested?.Invoke(ScreenKind.Commander);
            else if (idx == 1) OnScreenRequested?.Invoke(ScreenKind.Hospital);
            else OnScreenRequested?.Invoke(ScreenKind.Research);
        }

        void OnBigButton()
        {
            var next = Current == ScreenKind.Map ? ScreenKind.City : ScreenKind.Map;
            OnScreenRequested?.Invoke(next);
        }

        void OnArmyButton(int idx)
        {
            KhiyarAudio.Play("sfx_click");
        }

        public static string FormatResource(long value)
        {
            if (value >= 1000000) return (value / 1000000f).ToString("0.0", System.Globalization.CultureInfo.InvariantCulture) + "M";
            if (value >= 10000) return (value / 1000f).ToString("0.0", System.Globalization.CultureInfo.InvariantCulture) + "K";
            return value.ToString("N0", System.Globalization.CultureInfo.InvariantCulture);
        }

        public void RefreshResources()
        {
            for (int i = 0; i < 5; i++)
            {
                if (_resValue[i] != null) KhiyarUi.SetText(_resValue[i], FormatResource(Resources[i]));
            }
            if (_playerName != null) KhiyarUi.SetText(_playerName, KhiyarLocale.T(PlayerNameKey));
            if (_playerPower != null) KhiyarUi.SetText(_playerPower, KhiyarLocale.T("hud.power") + ": " + PlayerPower.ToString("N0", System.Globalization.CultureInfo.InvariantCulture));
        }

        public void SetCoords(float x, float z)
        {
            if (_coordsText != null)
                KhiyarUi.SetText(_coordsText, KhiyarLocale.T("map.coords") + ": " + Mathf.RoundToInt(x) + ", " + Mathf.RoundToInt(z));
        }

        public void SetChat(string message)
        {
            if (_chatText != null) KhiyarUi.SetText(_chatText, message);
        }

        public void SetStatus(string message)
        {
            if (_statusText != null) KhiyarUi.SetText(_statusText, message);
        }

        public void SetMenuMode(bool menu)
        {
            if (_hudRoot != null)
                _hudRoot.SetActive(!menu && (Current == ScreenKind.City || Current == ScreenKind.Map));
            if (menu) KhiyarPanels.HideAll();
        }

        public void ClosePanels()
        {
            KhiyarAudio.Play("sfx_panel_close");
            ShowScreen(LastSceneScreen);
        }

        public void ShowScreen(ScreenKind kind)
        {
            Current = kind;
            if (kind == ScreenKind.City || kind == ScreenKind.Map) LastSceneScreen = kind;
            if (_hudRoot != null) _hudRoot.SetActive(kind == ScreenKind.City || kind == ScreenKind.Map);
            KhiyarPanels.Show(kind);
            if (_bigCaption != null)
                KhiyarUi.SetText(_bigCaption, KhiyarLocale.T(kind == ScreenKind.Map ? "nav.city" : "nav.map"));
            if (_bigIcon != null)
                _bigIcon.sprite = KhiyarUi.TexSprite(kind == ScreenKind.Map ? "ui/skill_sword" : "ui/skill_book");
            var chip = _marchChipText != null ? _marchChipText.transform.parent.gameObject : null;
            if (chip != null) chip.SetActive(kind == ScreenKind.Map);
            SetTimerChip(_timerValue);
            RefreshResources();
        }

        void Update()
        {
            // gentle pulse on the VIP badge and status line (keeps the HUD alive)
            if (_vipText != null)
            {
                float pulse = 0.86f + 0.14f * Mathf.Sin(Time.unscaledTime * 2.4f);
                _vipText.color = new Color(KhiyarUi.Gold.r * pulse, KhiyarUi.Gold.g * pulse, KhiyarUi.Gold.b * pulse, 1f);
            }
        }

        public void SetMarchChip(string text)
        {
            if (_marchChipText != null) KhiyarUi.SetText(_marchChipText, text);
        }

        public void SetTimerChip(string text)
        {
            _timerValue = text ?? "";
            bool show = _timerValue.Length > 0 && (Current == ScreenKind.City || Current == ScreenKind.Map);
            if (_timerChip != null && _timerChip.gameObject.activeSelf != show) _timerChip.gameObject.SetActive(show);
            if (_timerText != null && show) KhiyarUi.SetText(_timerText, _timerValue);
        }
    }
}
