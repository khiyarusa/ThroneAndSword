// Throne and Sword — Unity client. Living animated title menu: a slow cinematic
// orbit over the real 3D city (citizens, banners, smoke), pulsing gold title,
// direct entry to every screen, and in-menu settings (quality profile, interface
// language, music). Uses the shared locale only; no new copy.

using TMPro;
using UnityEngine;
using UnityEngine.UI;

namespace Khiyar
{
    public class KhiyarMenuPanel : MonoBehaviour
    {
        public static KhiyarMenuPanel I;
        KhiyarBoot _boot;
        bool _rtl;
        RectTransform _root;
        TextMeshProUGUI _title, _qualityLabel, _musicLabel, _languageLabel;
        Image _divider;
        RectTransform _settings;
        Vector2 _settingsBase;

        public void Build(KhiyarBoot boot)
        {
            I = this;
            _boot = boot;
            _rtl = KhiyarLocale.Rtl;

            var go = new GameObject("MenuCanvas", typeof(RectTransform));
            go.transform.SetParent(transform, false);
            var canvas = go.AddComponent<Canvas>();
            canvas.renderMode = RenderMode.ScreenSpaceOverlay;
            canvas.sortingOrder = 200;
            var scaler = go.AddComponent<CanvasScaler>();
            scaler.uiScaleMode = CanvasScaler.ScaleMode.ScaleWithScreenSize;
            scaler.referenceResolution = new Vector2(1920f, 1080f);
            scaler.screenMatchMode = CanvasScaler.ScreenMatchMode.MatchWidthOrHeight;
            scaler.matchWidthOrHeight = 0.5f;
            go.AddComponent<GraphicRaycaster>();
            _root = go.GetComponent<RectTransform>();

            // dark royal veil over the live city
            var veil = KhiyarUi.Stretch("MenuVeil", _root);
            var veilImg = veil.gameObject.AddComponent<Image>();
            veilImg.sprite = KhiyarUi.Solid(new Color(0.03f, 0.04f, 0.065f, 0.50f));
            veilImg.color = Color.white;
            veilImg.raycastTarget = true;
            var band = KhiyarUi.Img(_root, "MenuBand", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f),
                new Vector2(0f, 0f), new Vector2(1500f, 600f),
                KhiyarUi.Rounded(64, 28, new Color(0.04f, 0.05f, 0.08f, 0.42f), new Color(0.97f, 0.79f, 0.36f, 0.22f), 2),
                Color.white, false, true);

            // crown + title + tagline
            KhiyarUi.Img(_root, "MenuCrown", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -64f),
                new Vector2(84f, 84f), KhiyarUi.TexSprite("ui/crown"), KhiyarUi.Gold, false);
            _title = KhiyarUi.Label(_root, "MenuTitle", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f),
                new Vector2(0f, -150f), new Vector2(1300f, 120f), KhiyarLocale.T("game.title"), 92f,
                KhiyarUi.Gold, TextAlignmentOptions.Center, _rtl, true);
            _divider = KhiyarUi.Img(_root, "MenuDivider", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f),
                new Vector2(0f, -268f), new Vector2(520f, 4f),
                KhiyarUi.Solid(Color.white), KhiyarUi.Gold, false);
            KhiyarUi.Label(_root, "MenuTagline", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f),
                new Vector2(0f, -286f), new Vector2(1200f, 40f), KhiyarLocale.T("game.tagline"), 25f,
                KhiyarUi.TextDim, TextAlignmentOptions.Center, _rtl);

            // primary enter button + note
            KhiyarUi.Btn(_root, "MenuEnter", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -360f),
                new Vector2(560f, 82f), KhiyarLocale.T("shell.enter"), 29f, BtnStyle.Gold,
                () => _boot.LeaveMenu(KhiyarHud.ScreenKind.City), _rtl, out _,
                KhiyarUi.TexSprite("ui/crown"));
            KhiyarUi.Label(_root, "MenuEnterNote", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f),
                new Vector2(0f, -456f), new Vector2(1000f, 30f), KhiyarLocale.T("shell.enter_note"), 17f,
                KhiyarUi.TextMuted, TextAlignmentOptions.Center, _rtl);

            // direct entry row: every screen one click from the menu
            string[] captions =
            {
                KhiyarLocale.T("nav.city"), KhiyarLocale.T("nav.map"), KhiyarLocale.T("nav.commanders"),
                KhiyarLocale.T("nav.alliance"), KhiyarLocale.T("nav.court"), KhiyarLocale.T("hud.chat_title"),
            };
            KhiyarHud.ScreenKind[] kinds =
            {
                KhiyarHud.ScreenKind.City, KhiyarHud.ScreenKind.Map, KhiyarHud.ScreenKind.Commander,
                KhiyarHud.ScreenKind.Alliance, KhiyarHud.ScreenKind.Court, KhiyarHud.ScreenKind.Chat,
            };
            const float bw = 246f, gap = 12f;
            float total = bw * captions.Length + gap * (captions.Length - 1);
            float startX = -(total - bw) * 0.5f;
            for (int i = 0; i < captions.Length; i++)
            {
                var kind = kinds[i];
                KhiyarUi.Btn(_root, "MenuNav" + i, new Vector2(0.5f, 1f), new Vector2(0.5f, 1f),
                    new Vector2(startX + i * (bw + gap), -516f), new Vector2(bw, 58f), captions[i], 20f,
                    BtnStyle.Panel, () => _boot.LeaveMenu(kind), _rtl, out _); 
            }

            // footer
            KhiyarUi.Label(_root, "MenuFooter", new Vector2(0.5f, 0f), new Vector2(0.5f, 0f),
                new Vector2(0f, 26f), new Vector2(1300f, 28f), KhiyarLocale.T("shell.footer_note"), 17f,
                KhiyarUi.TextMuted, TextAlignmentOptions.Center, _rtl);
            KhiyarUi.Label(_root, "MenuTrack", new Vector2(0.5f, 0f), new Vector2(0.5f, 0f),
                new Vector2(0f, 58f), new Vector2(1300f, 28f), KhiyarLocale.T("audio.track.menu"), 16f,
                KhiyarUi.GoldDim, TextAlignmentOptions.Center, _rtl);

            // settings panel (right side)
            var panel = KhiyarUi.PanelBox(_root, "MenuSettings", new Vector2(1f, 0.5f), new Vector2(1f, 0.5f),
                new Vector2(-40f, -20f), new Vector2(500f, 600f), _rtl,
                new Color(0.055f, 0.07f, 0.10f, 0.92f), new Color(0.97f, 0.79f, 0.36f, 0.55f), 18, 2, true);
            _settings = panel.rectTransform;
            _settingsBase = _settings.anchoredPosition;
            KhiyarUi.Label(panel.transform, "SettingsTitle", new Vector2(0f, 1f), new Vector2(0f, 1f),
                new Vector2(26f, -22f), new Vector2(448f, 40f), KhiyarLocale.T("shell.settings_title"), 26f,
                KhiyarUi.Gold, TextAlignmentOptions.Left, _rtl, true);

            _qualityLabel = SettingRow(panel.transform, -86f, "shell.quality_title",
                KhiyarLocale.T(KhiyarBoot.WeakProfile ? "shell.quality_weak" : "shell.quality_balanced"), () =>
                {
                    _boot.ToggleQualityProfile();
                    KhiyarUi.SetText(_qualityLabel, KhiyarLocale.T(KhiyarBoot.WeakProfile ? "shell.quality_weak" : "shell.quality_balanced"));
                });
            KhiyarUi.Label(panel.transform, "QualityHint", new Vector2(0f, 1f), new Vector2(0f, 1f),
                new Vector2(26f, -158f), new Vector2(448f, 26f), KhiyarLocale.T("shell.quality_hint"), 15f,
                KhiyarUi.TextMuted, TextAlignmentOptions.Left, _rtl, false, true);

            _languageLabel = SettingRow(panel.transform, -204f, "shell.language_title",
                KhiyarLocale.T(KhiyarLocale.Language == "fa" ? "shell.lang_en" : "shell.lang_fa"), () =>
                {
                    _boot.ReloadWithLanguage(KhiyarLocale.Language == "fa" ? "en" : "fa");
                });

            _musicLabel = SettingRow(panel.transform, -266f, "shell.audio_title",
                KhiyarLocale.T(KhiyarAudio.MusicEnabled ? "shell.music_on" : "shell.music_off"), () =>
                {
                    KhiyarAudio.ToggleMusic();
                    if (KhiyarAudio.MusicEnabled) KhiyarAudio.PlayMusic("music_menu");
                    KhiyarUi.SetText(_musicLabel, KhiyarLocale.T(KhiyarAudio.MusicEnabled ? "shell.music_on" : "shell.music_off"));
                });

            KhiyarUi.Label(panel.transform, "AboutTitle", new Vector2(0f, 1f), new Vector2(0f, 1f),
                new Vector2(26f, -344f), new Vector2(448f, 30f), KhiyarLocale.T("shell.about_title"), 19f,
                KhiyarUi.TextMain, TextAlignmentOptions.Left, _rtl, true);
            KhiyarUi.Label(panel.transform, "AboutBody", new Vector2(0f, 1f), new Vector2(0f, 1f),
                new Vector2(26f, -380f), new Vector2(448f, 150f), KhiyarLocale.T("shell.about_body"), 16f,
                KhiyarUi.TextDim, TextAlignmentOptions.TopLeft, _rtl, false, true);
            KhiyarUi.Label(panel.transform, "Creator", new Vector2(0f, 1f), new Vector2(0f, 1f),
                new Vector2(26f, -540f), new Vector2(448f, 34f), KhiyarLocale.T("shell.creator_text"), 15f,
                KhiyarUi.GoldDim, TextAlignmentOptions.Left, _rtl, false, true);

            SetVisible(false);
        }

        TextMeshProUGUI SettingRow(Transform parent, float y, string titleKey, string value, System.Action onClick)
        {
            KhiyarUi.Label(parent, "RowTitle_" + titleKey, new Vector2(0f, 1f), new Vector2(0f, 1f),
                new Vector2(26f, y), new Vector2(210f, 44f), KhiyarLocale.T(titleKey), 19f,
                KhiyarUi.TextMain, TextAlignmentOptions.Left, _rtl, true);
            KhiyarUi.Btn(parent, "RowBtn_" + titleKey, new Vector2(0f, 1f), new Vector2(0f, 1f),
                new Vector2(244f, y), new Vector2(228f, 46f), value, 19f, BtnStyle.Panel,
                onClick, _rtl, out var label);
            return label;
        }

        public void SetVisible(bool visible)
        {
            if (_root != null && _root.gameObject.activeSelf != visible) _root.gameObject.SetActive(visible);
        }

        void Update()
        {
            if (_root == null || !_root.gameObject.activeSelf || _boot == null) return;
            float t = Time.unscaledTime;
            if (_boot.City != null && _boot.City.gameObject.activeSelf) _boot.City.MenuOrbit(t);
            if (_title != null)
            {
                float pulse = 0.5f + 0.5f * Mathf.Sin(t * 1.35f);
                _title.color = Color.Lerp(KhiyarUi.Gold, new Color(1f, 0.95f, 0.80f, 1f), pulse);
                float s = 1f + 0.012f * Mathf.Sin(t * 1.35f);
                _title.rectTransform.localScale = new Vector3(s, s, 1f);
            }
            if (_divider != null)
                _divider.color = new Color(1f, 1f, 1f, 0.55f + 0.35f * Mathf.Sin(t * 2.1f));
            if (_settings != null)
                _settings.anchoredPosition = _settingsBase + new Vector2(0f, Mathf.Sin(t * 0.8f) * 4f);
        }
    }
}
