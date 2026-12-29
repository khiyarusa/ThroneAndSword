// Throne and Sword — Unity client. Kingdom / alliance chat panel: shows the
// recent messages from snapshot.chats (filtered by channel), switches between
// the kingdom and alliance channels and sends real send_chat intents using
// original preset phrases from the shared locale (the server validates length,
// membership and rate limits exactly as it does for the Godot client).
// Free-text keyboard entry uses a TMP_InputField; preset phrases still fill it.

using System.Collections.Generic;
using TMPro;
using UnityEngine;
using UnityEngine.UI;

namespace Khiyar
{
    public static class KhiyarChatPanel
    {
        static KhiyarHud _hud;
        static bool _rtl;
        static GameObject _root;
        static int _channel;          // 0 kingdom, 1 alliance
        static readonly List<TextMeshProUGUI> _lines = new List<TextMeshProUGUI>();
        static readonly List<string[]> _messages = new List<string[]>();
        static readonly List<string> _phrases = new List<string>();
        static readonly List<Image> _phraseButtons = new List<Image>();
        static readonly List<TextMeshProUGUI> _phraseLabels = new List<TextMeshProUGUI>();
        static TextMeshProUGUI _status;
        static TMP_InputField _input;
        static string _draftText = "";
        static bool _programmatic;
        static Image _kingdomTab, _allianceTab;

        static readonly string[] KingdomPhrases = { "chat.seed.kingdom.1", "chat.seed.kingdom.2", "chat.seed.kingdom.3" };
        static readonly string[] AlliancePhrases = { "chat.seed.alliance.1", "chat.seed.alliance.2" };

        public static void Build(KhiyarHud hud, RectTransform root, bool rtl)
        {
            _hud = hud;
            _rtl = rtl;
            _lines.Clear(); _messages.Clear(); _phrases.Clear(); _phraseButtons.Clear(); _phraseLabels.Clear();
            _root = KhiyarUi.Stretch("ChatScreen", root).gameObject;
            var bg = _root.AddComponent<Image>();
            bg.sprite = KhiyarUi.Solid(new Color(0.03f, 0.04f, 0.06f, 0.84f));
            bg.color = Color.white;
            bg.raycastTarget = true;

            var panel = KhiyarUi.PanelBox(_root.transform, "ChatPanel", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f), Vector2.zero,
                new Vector2(1040f, 720f), _rtl, new Color(0.06f, 0.075f, 0.10f, 0.96f), KhiyarUi.Gold, 18, 3, true);
            KhiyarUi.Label(panel.transform, "title", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(26f, -16f), new Vector2(500f, 34f),
                KhiyarLocale.T("hud.chat_title"), 26f, KhiyarUi.Gold, TextAlignmentOptions.Left, _rtl, true);
            KhiyarUi.Btn(panel.transform, "close", new Vector2(1f, 1f), new Vector2(1f, 1f), new Vector2(-18f, -14f), new Vector2(52f, 52f),
                "✕", 24f, BtnStyle.RoundDark, () => _hud.ClosePanels(), _rtl, out _);

            // channel tabs
            var kBtn = KhiyarUi.Btn(panel.transform, "KingdomTab", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(240f, -18f),
                new Vector2(220f, 46f), KhiyarLocale.T("ally.channel.kingdom"), 18f, BtnStyle.Gold, () => SwitchChannel(0), _rtl, out _);
            _kingdomTab = kBtn.GetComponent<Image>();
            var aBtn = KhiyarUi.Btn(panel.transform, "AllianceTab", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(470f, -18f),
                new Vector2(220f, 46f), KhiyarLocale.T("ally.channel.alliance"), 18f, BtnStyle.Panel, () => SwitchChannel(1), _rtl, out _);
            _allianceTab = aBtn.GetComponent<Image>();

            // message lines (10)
            for (int i = 0; i < 10; i++)
            {
                var line = KhiyarUi.Label(panel.transform, "Line" + i, new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(30f, -84f - i * 40f),
                    new Vector2(980f, 34f), "", 19f, KhiyarUi.TextMain, TextAlignmentOptions.Left, _rtl);
                _lines.Add(line);
            }

            // free-text input (TMP_InputField) + quick phrases
            var inputRt = KhiyarUi.Node("ChatInput", panel.transform, new Vector2(0f, 0f), new Vector2(0f, 0f),
                new Vector2(30f, 96f), new Vector2(860f, 44f), _rtl);
            var inputBg = inputRt.gameObject.AddComponent<Image>();
            inputBg.sprite = KhiyarUi.Rounded(32, 10, new Color(0.035f, 0.045f, 0.065f, 0.95f),
                new Color(KhiyarUi.GoldDim.r, KhiyarUi.GoldDim.g, KhiyarUi.GoldDim.b, 0.65f), 2);
            inputBg.type = Image.Type.Sliced;
            inputBg.raycastTarget = true;
            var textArea = KhiyarUi.Stretch("TextArea", inputRt, 14, 5, 14, 5);
            textArea.gameObject.AddComponent<RectMask2D>();
            var inputText = KhiyarUi.Label(textArea, "Text", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), Vector2.zero,
                new Vector2(830f, 34f), "", 19f, KhiyarUi.TextMain, TextAlignmentOptions.Left, false);
            inputText.overflowMode = TextOverflowModes.Truncate;
            _input = inputRt.gameObject.AddComponent<TMP_InputField>();
            _input.textViewport = textArea;
            _input.textComponent = inputText;
            _input.fontAsset = KhiyarFonts.Body;
            _input.pointSize = 19;
            _input.characterLimit = 200;
            _input.lineType = TMP_InputField.LineType.SingleLine;
            _input.onValueChanged.AddListener(v => { if (!_programmatic) _draftText = v ?? ""; });
            _input.onSubmit.AddListener(_ => SendDraft());
            for (int i = 0; i < 3; i++)
            {
                int idx = i;
                var btn = KhiyarUi.Btn(panel.transform, "Phrase" + i, new Vector2(0f, 0f), new Vector2(0f, 0f), new Vector2(30f + i * 330f, 28f),
                    new Vector2(320f, 56f), "", 15f, BtnStyle.Panel, () => PickPhrase(idx), _rtl, out var lbl);
                _phraseButtons.Add(btn.GetComponent<Image>());
                _phraseLabels.Add(lbl);
            }
            KhiyarUi.Btn(panel.transform, "Send", new Vector2(1f, 0f), new Vector2(1f, 0f), new Vector2(-24f, 28f), new Vector2(160f, 56f),
                KhiyarLocale.T("ally.send"), 20f, BtnStyle.Gold, SendDraft, _rtl, out _);
            _status = KhiyarUi.Label(panel.transform, "status", new Vector2(0.5f, 0f), new Vector2(0.5f, 0f), new Vector2(0f, 4f), new Vector2(700f, 22f),
                "", 14f, KhiyarUi.TextDim, TextAlignmentOptions.Center, _rtl);

            RefreshPhrases();
            Show(false);
        }

        public static void Show(bool visible)
        {
            if (_root != null) _root.SetActive(visible);
        }

        static void SwitchChannel(int channel)
        {
            _channel = channel;
            RefreshPhrases();
            Redraw();
        }

        static void RefreshPhrases()
        {
            string[] keys = _channel == 0 ? KingdomPhrases : AlliancePhrases;
            _phrases.Clear();
            for (int i = 0; i < _phraseButtons.Count; i++)
            {
                bool has = i < keys.Length;
                _phraseButtons[i].gameObject.SetActive(has);
                if (!has) continue;
                string text = KhiyarLocale.T(keys[i]);
                _phrases.Add(text);
                if (_phraseLabels[i] != null) KhiyarUi.SetText(_phraseLabels[i], text);
            }
        }

        static void PickPhrase(int idx)
        {
            if (idx < 0 || idx >= _phrases.Count) return;
            _draftText = _phrases[idx];
            if (_input != null)
            {
                _programmatic = true;
                _input.text = _rtl ? KhiyarPersianShaper.Visual(_draftText) : _draftText;
                _programmatic = false;
            }
            KhiyarUi.SetText(_status, "");
        }

        static void SendDraft()
        {
            string text = (_draftText ?? "").Trim();
            if (text.Length == 0 && _input != null && !string.IsNullOrEmpty(_input.text))
                text = KhiyarLocale.Rtl ? "" : _input.text.Trim();
            if (text.Length == 0)
            {
                KhiyarUi.SetText(_status, KhiyarLocale.T("ally.empty_message"));
                return;
            }
            if (_hud.OnIntent == null)
            {
                KhiyarUi.SetText(_status, KhiyarLocale.T("gate.login_first"));
                return;
            }
            _hud.OnIntent(new Dictionary<string, object>
            {
                { "type", "send_chat" },
                { "channel", _channel == 0 ? "kingdom" : "alliance" },
                { "text", text },
            });
            _draftText = "";
            if (_input != null)
            {
                _programmatic = true;
                _input.text = "";
                _programmatic = false;
            }
            KhiyarUi.SetText(_status, KhiyarLocale.T("ally.action_ok"));
        }

        /// <summary>Replace the message list from snapshot.chats: rows of {channel, sender, text}.</summary>
        public static void Refresh(List<string[]> messages)
        {
            _messages.Clear();
            if (messages != null) _messages.AddRange(messages);
            Redraw();
        }

        static void Redraw()
        {
            string want = _channel == 0 ? "kingdom" : "alliance";
            var visible = new List<string>();
            foreach (var m in _messages)
            {
                if (m == null || m.Length < 3) continue;
                if (m[0] != want) continue;
                visible.Add(m[1] + ": " + m[2]);
            }
            int start = Mathf.Max(0, visible.Count - _lines.Count);
            for (int i = 0; i < _lines.Count; i++)
            {
                int src = start + i;
                KhiyarUi.SetText(_lines[i], src < visible.Count ? visible[src] : "");
            }
            if (_kingdomTab != null)
                _kingdomTab.sprite = ActiveTabSprite(_channel == 0);
            if (_allianceTab != null)
                _allianceTab.sprite = ActiveTabSprite(_channel == 1);
        }

        static Sprite ActiveTabSprite(bool active)
        {
            return active
                ? KhiyarUi.Rounded(48, 12, new Color(0.92f, 0.72f, 0.30f, 1f), new Color(1f, 0.92f, 0.66f, 1f), 3)
                : KhiyarUi.Rounded(48, 12, KhiyarUi.Panel, new Color(KhiyarUi.GoldDim.r, KhiyarUi.GoldDim.g, KhiyarUi.GoldDim.b, 0.7f), 3);
        }
    }
}
