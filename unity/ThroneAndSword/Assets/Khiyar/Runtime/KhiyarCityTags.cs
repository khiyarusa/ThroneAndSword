// Throne and Sword — Unity client. World-space billboard nameplates above the
// 3D cities on the map: city name, alliance tag (alliance colour) and level.

using System.Collections.Generic;
using TMPro;
using UnityEngine;
using UnityEngine.UI;

namespace Khiyar
{
    public class KhiyarCityTags : MonoBehaviour
    {
        class Tag
        {
            public RectTransform rt;
            public Vector3 worldPos;
        }

        readonly List<Tag> _tags = new List<Tag>();
        Camera _cam;
        GameObject _canvasGo;

        /// <summary>Distance culling for the billboard nameplates.</summary>
        public void SetVisible(bool visible)
        {
            if (_canvasGo != null && _canvasGo.activeSelf != visible) _canvasGo.SetActive(visible);
        }

        public static KhiyarCityTags Attach(GameObject host, Transform parent, Camera cam)
        {
            var tags = host.AddComponent<KhiyarCityTags>();
            tags._cam = cam;
            tags.Build(parent);
            return tags;
        }

        void Build(Transform parent)
        {
            bool rtl = KhiyarLocale.Rtl;
            var canvasGo = new GameObject("CityTagsCanvas", typeof(RectTransform));
            _canvasGo = canvasGo;
            canvasGo.transform.SetParent(parent, false);
            var canvas = canvasGo.AddComponent<Canvas>();
            canvas.renderMode = RenderMode.WorldSpace;
            canvas.sortingOrder = 20;
            canvasGo.transform.localScale = Vector3.one * 0.033f;
            var world = KhiyarWorld.I;
            if (world == null) return;

            foreach (var city in world.cities)
            {
                if (city.kind != "player_city" && city.kind != "royal_city") continue;
                bool royal = city.kind == "royal_city";
                Color accent = royal ? new Color(0.98f, 0.82f, 0.40f, 1f)
                    : (city.alliance >= 0 ? world.AllianceColor(city.alliance) : new Color(0.85f, 0.85f, 0.85f));
                float width = royal ? 300f : 264f, height = royal ? 104f : 92f;
                var tagRt = KhiyarUi.Node("Tag_" + city.id, canvasGo.transform, new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f), Vector2.zero,
                    new Vector2(width, height), rtl);
                tagRt.anchorMin = tagRt.anchorMax = new Vector2(0.5f, 0.5f);
                var plate = tagRt.gameObject.AddComponent<Image>();
                plate.sprite = KhiyarUi.Rounded(48, 16, new Color(0.055f, 0.07f, 0.095f, 0.88f), accent, 4);
                plate.type = Image.Type.Sliced;
                plate.raycastTarget = false;
                // coloured pip (alliance crest dot)
                var pip = KhiyarUi.Img(tagRt, "pip", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(16f, 0f), new Vector2(30f, 30f),
                    KhiyarUi.Circle(48, accent, new Color(1f, 1f, 1f, 0.75f), 4), Color.white, rtl);
                KhiyarUi.Label(tagRt, "name", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(58f, 13f), new Vector2(width - 132f, 40f),
                    city.Name, 34f, KhiyarUi.TextMain, TextAlignmentOptions.Left, rtl, true);
                string sub = royal
                    ? KhiyarLocale.T("map.feature.royal_city")
                    : (string.IsNullOrEmpty(city.Tag) ? KhiyarLocale.T("map.feature.player_city") : city.Tag);
                KhiyarUi.Label(tagRt, "tag", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(58f, -21f), new Vector2(width - 132f, 30f),
                    sub, 25f, accent, TextAlignmentOptions.Left, rtl);
                KhiyarUi.Label(tagRt, "lvl", new Vector2(1f, 0.5f), new Vector2(1f, 0.5f), new Vector2(-16f, 0f), new Vector2(70f, 44f),
                    "Lv " + city.level, 27f, KhiyarUi.Gold, TextAlignmentOptions.Right, rtl, true);

                float y = world.Height(city.x, city.z) + (royal ? 13f : 9.5f + city.level * 0.35f);
                _tags.Add(new Tag { rt = tagRt, worldPos = new Vector3(city.x, y, city.z) });
            }
        }

        void LateUpdate()
        {
            if (_cam == null) return;
            Quaternion camRot = _cam.transform.rotation;
            foreach (var tag in _tags)
            {
                if (tag.rt == null) continue;
                tag.rt.position = tag.worldPos;
                tag.rt.rotation = camRot;
            }
        }
    }
}
