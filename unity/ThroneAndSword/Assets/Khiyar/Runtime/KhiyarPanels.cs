// Throne and Sword — Unity client. Commander and alliance screens laid out to
// LAYOUT-SPEC:
//   Commander: big portrait on the left third, stars under it, name + level +
//   XP bar top-centre, four equal skill cards in a row, talent tree on the
//   right, six equipment slots in a row, big upgrade / talent / equipment
//   buttons at the bottom, commander roster strip along the bottom edge.
//   Alliance: six equal tabs on top (members, tech, territory, treasury, flags,
//   settings), emblem + name + power + leader on the left, member list with
//   rank and power in the centre, territory map + chest on the right, alliance
//   chat and big buttons at the bottom.

using System;
using TMPro;
using UnityEngine;
using UnityEngine.UI;

namespace Khiyar
{
    public static class KhiyarPanels
    {
        static KhiyarHud _hud;
        static bool _rtl;
        static GameObject _commanderRoot, _allianceRoot;
        static readonly string[] CommanderKeys = { "ardeshir", "shapur", "farrokh", "kianoush", "mahin", "arash", "daryush" };
        static readonly string[] MemberKeys = { "cmd.ardeshir.name", "cmd.shapur.name", "cmd.farrokh.name", "cmd.kianoush.name", "cmd.mahin.name", "cmd.arash.name", "cmd.daryush.name" };
        static readonly int[] MemberPower = { 12480500, 3250000, 2980000, 2740000, 2510000, 2180000, 1960000 };
        static readonly string[] MemberRoles = { "ally.role.leader", "ally.role.officer", "ally.role.officer", "ally.role.member", "ally.role.member", "ally.role.member", "ally.role.member" };
        static readonly string[] EquipIcons = { "ui/equip_helmet", "ui/equip_armor", "ui/equip_gloves", "ui/equip_boots", "ui/equip_necklace", "ui/equip_ring" };
        static readonly int[] EquipLevels = { 24, 22, 19, 18, 20, 16 };
        static readonly string[] SkillIcons = { "ui/skill_sword", "ui/skill_shield", "ui/skill_bow", "ui/skill_spear" };

        public static void Build(KhiyarHud hud, RectTransform root, bool rtl)
        {
            _hud = hud;
            _rtl = rtl;
            _commanderRoot = BuildCommander(root).gameObject;
            _allianceRoot = BuildAlliance(root).gameObject;
            _commanderRoot.SetActive(false);
            _allianceRoot.SetActive(false);
        }

        public static void Show(KhiyarHud.ScreenKind kind)
        {
            if (_commanderRoot != null) _commanderRoot.SetActive(kind == KhiyarHud.ScreenKind.Commander);
            if (_allianceRoot != null) _allianceRoot.SetActive(kind == KhiyarHud.ScreenKind.Alliance);
        }

        static Image Backdrop(Transform parent, string name)
        {
            var bg = KhiyarUi.Stretch(name, parent);
            var img = bg.gameObject.AddComponent<Image>();
            img.sprite = KhiyarUi.Solid(new Color(0.03f, 0.04f, 0.06f, 0.80f));
            img.color = Color.white;
            img.raycastTarget = true;
            return img;
        }

        static void CloseButton(Transform parent, string name)
        {
            var btn = KhiyarUi.Btn(parent, name, new Vector2(1f, 1f), new Vector2(1f, 1f), new Vector2(-28f, -24f), new Vector2(56f, 56f),
                "✕", 26f, BtnStyle.RoundDark, () => _hud.ClosePanels(), _rtl, out _);
            btn.name = name;
        }

        static void Header(Transform parent, string titleKey, string subtitleKey)
        {
            KhiyarUi.PanelBox(parent, "Header", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -18f), new Vector2(820f, 64f), _rtl,
                new Color(0.06f, 0.075f, 0.10f, 0.92f), KhiyarUi.Gold, 16, 3, true);
            KhiyarUi.Label(parent, "HeaderTitle", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -24f), new Vector2(800f, 34f),
                KhiyarLocale.T(titleKey), 28f, KhiyarUi.Gold, TextAlignmentOptions.Center, _rtl, true);
            if (!string.IsNullOrEmpty(subtitleKey))
                KhiyarUi.Label(parent, "HeaderSub", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -56f), new Vector2(800f, 22f),
                    KhiyarLocale.T(subtitleKey), 15f, KhiyarUi.TextDim, TextAlignmentOptions.Center, _rtl);
        }

        // ---------------------------------------------------------------- commander
        static RectTransform BuildCommander(RectTransform root)
        {
            var rt = KhiyarUi.Stretch("CommanderScreen", root);
            Backdrop(rt, "CommanderDim");
            Header(rt, "cmd.title", "cmd.subtitle");
            CloseButton(rt, "CommanderClose");

            // left third: big portrait, stars below, name + title
            var frame = KhiyarUi.PanelBox(rt, "PortraitFrame", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(56f, -108f),
                new Vector2(452f, 560f), _rtl, new Color(0.05f, 0.065f, 0.09f, 0.94f), KhiyarUi.Gold, 18, 4);
            var art = KhiyarUi.Img(frame.transform, "HeroArt", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f), new Vector2(0f, 4f),
                new Vector2(436f, 544f), KhiyarUi.TexSprite("portraits/hero_1"), Color.white, false);
            art.preserveAspect = false;
            var namePlate = KhiyarUi.Img(rt, "NamePlate", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(56f, -668f),
                new Vector2(452f, 82f), KhiyarUi.Rounded(40, 14, new Color(0.06f, 0.075f, 0.10f, 0.94f), KhiyarUi.Gold, 3), Color.white, _rtl, true);
            KhiyarUi.Label(namePlate.transform, "HeroName", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f), new Vector2(0f, 16f),
                new Vector2(430f, 34f), KhiyarLocale.T("cmd.ardeshir.name"), 28f, KhiyarUi.TextMain, TextAlignmentOptions.Center, _rtl, true);
            KhiyarUi.Label(namePlate.transform, "HeroTitle", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f), new Vector2(0f, -14f),
                new Vector2(430f, 24f), KhiyarLocale.T("cmd.ardeshir.title"), 16f, KhiyarUi.Gold, TextAlignmentOptions.Center, _rtl);
            // five stars under the portrait
            for (int i = 0; i < 5; i++)
            {
                var star = KhiyarUi.Img(rt, "HeroStar" + i, new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(76f + i * 86f, -762f),
                    new Vector2(70f, 64f), KhiyarUi.TexSprite("ui/commander_star"), i < 4 ? Color.white : new Color(1f, 1f, 1f, 0.25f), false);
                star.preserveAspect = true;
            }

            // top-centre: name, level badge, XP bar
            KhiyarUi.Label(rt, "TopName", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(556f, -64f), new Vector2(620f, 44f),
                KhiyarLocale.T("cmd.ardeshir.name") + "  <color=#f7c95c>Lv 32</color>", 32f, KhiyarUi.TextMain, TextAlignmentOptions.Left, _rtl, true);
            var xp = KhiyarUi.Bar(rt, "CmdXp", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(556f, -116f), new Vector2(640f, 22f),
                0.62f, KhiyarUi.Teal, _rtl, out _);
            KhiyarUi.Label(xp.transform, "CmdXpText", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f), Vector2.zero, new Vector2(600f, 20f),
                KhiyarLocale.T("cmd.xp") + " 62%", 14f, KhiyarUi.TextMain, TextAlignmentOptions.Center, _rtl);

            // four equal skill cards
            KhiyarUi.Label(rt, "SkillsTitle", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(556f, -158f), new Vector2(400f, 26f),
                KhiyarLocale.T("cmd.skills_title"), 19f, KhiyarUi.Gold, TextAlignmentOptions.Left, _rtl, true);
            for (int i = 0; i < 4; i++)
            {
                var card = KhiyarUi.Img(rt, "SkillCard" + i, new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(556f + i * 216f, -192f),
                    new Vector2(204f, 196f), KhiyarUi.Rounded(40, 14, new Color(0.07f, 0.085f, 0.115f, 0.94f), KhiyarUi.GoldDim, 3), Color.white, _rtl, true);
                var crt = card.rectTransform;
                var icon = KhiyarUi.Img(crt, "icon", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -12f), new Vector2(58f, 58f),
                    KhiyarUi.TexSprite(SkillIcons[i]), Color.white, false);
                icon.preserveAspect = true;
                KhiyarUi.Label(crt, "name", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -76f), new Vector2(190f, 24f),
                    KhiyarLocale.T("cmd.skill.ardeshir." + i + ".name"), 16f, KhiyarUi.TextMain, TextAlignmentOptions.Center, _rtl, true);
                KhiyarUi.Label(crt, "desc", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -102f), new Vector2(188f, 78f),
                    KhiyarLocale.T("cmd.skill.ardeshir." + i + ".desc"), 12f, KhiyarUi.TextDim, TextAlignmentOptions.Top, _rtl, false, true);
                for (int p = 0; p <= i; p++)
                    KhiyarUi.Img(crt, "pip" + p, new Vector2(0.5f, 0f), new Vector2(0.5f, 0f), new Vector2((p - i * 0.5f) * 16f, 10f),
                        new Vector2(11f, 11f), KhiyarUi.Circle(16, KhiyarUi.Teal, new Color(1f, 1f, 1f, 0.45f), 1), Color.white, false);
            }

            // six equipment slots in a row
            KhiyarUi.Label(rt, "EquipTitle", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(556f, -402f), new Vector2(400f, 26f),
                KhiyarLocale.T("cmd.equipment"), 19f, KhiyarUi.Gold, TextAlignmentOptions.Left, _rtl, true);
            for (int i = 0; i < 6; i++)
            {
                var slot = KhiyarUi.Img(rt, "EquipSlot" + i, new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(556f + i * 100f, -436f),
                    new Vector2(88f, 88f), KhiyarUi.Rounded(32, 12, new Color(0.08f, 0.095f, 0.125f, 0.96f), KhiyarUi.GoldDim, 3), Color.white, _rtl, true);
                var icon = KhiyarUi.Img(slot.transform, "icon", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f), new Vector2(0f, 6f), new Vector2(54f, 54f),
                    KhiyarUi.TexSprite(EquipIcons[i]), Color.white, false);
                icon.preserveAspect = true;
                KhiyarUi.Label(slot.transform, "lvl", new Vector2(0.5f, 0f), new Vector2(0.5f, 0f), new Vector2(0f, 4f), new Vector2(84f, 18f),
                    "Lv " + EquipLevels[i], 12f, KhiyarUi.Gold, TextAlignmentOptions.Center, false);
            }

            // talent tree on the right
            var tree = KhiyarUi.PanelBox(rt, "TalentTree", new Vector2(1f, 1f), new Vector2(1f, 1f), new Vector2(-44f, -190f), new Vector2(620f, 520f), _rtl,
                new Color(0.06f, 0.075f, 0.10f, 0.94f), KhiyarUi.GoldDim, 16, 3);
            KhiyarUi.Label(tree.transform, "title", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(20f, -14f), new Vector2(560f, 30f),
                KhiyarLocale.T("cmd.talents_title") + "  ·  " + KhiyarLocale.T("cmd.talent_points") + " 3", 20f, KhiyarUi.Gold, TextAlignmentOptions.Left, _rtl, true);
            for (int i = 0; i < 4; i++)
            {
                float ty = -60f - i * 112f;
                var node = KhiyarUi.Img(tree.transform, "node" + i, new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(22f, ty), new Vector2(72f, 72f),
                    KhiyarUi.Circle(72, new Color(0.10f, 0.13f, 0.17f, 1f), i < 2 ? KhiyarUi.Teal : KhiyarUi.GoldDim, 4), Color.white, _rtl);
                var nicon = KhiyarUi.Img(node.transform, "icon", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f), Vector2.zero, new Vector2(42f, 42f),
                    KhiyarUi.TexSprite(SkillIcons[i]), Color.white, false);
                nicon.preserveAspect = true;
                KhiyarUi.Label(tree.transform, "tname" + i, new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(108f, ty - 4f), new Vector2(480f, 26f),
                    KhiyarLocale.T("cmd.talent." + i + ".name"), 18f, KhiyarUi.TextMain, TextAlignmentOptions.Left, _rtl, true);
                KhiyarUi.Label(tree.transform, "tdesc" + i, new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(108f, ty - 32f), new Vector2(480f, 40f),
                    KhiyarLocale.T("cmd.talent." + i + ".desc"), 13f, KhiyarUi.TextDim, TextAlignmentOptions.TopLeft, _rtl, false, true);
                if (i < 3)
                    KhiyarUi.Img(tree.transform, "link" + i, new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(56f, ty - 76f), new Vector2(4f, 38f),
                        KhiyarUi.Solid(new Color(KhiyarUi.GoldDim.r, KhiyarUi.GoldDim.g, KhiyarUi.GoldDim.b, 0.8f)), Color.white, _rtl);
            }

            // bottom big buttons: upgrade / talent / equipment
            string[] btnKeys = { "cmd.upgrade", "cmd.talents_title", "cmd.equipment" };
            for (int i = 0; i < 3; i++)
            {
                int idx = i;
                KhiyarUi.Btn(rt, "CmdBigBtn" + i, new Vector2(0f, 0f), new Vector2(0f, 0f), new Vector2(556f + i * 264f, 132f),
                    new Vector2(248f, 64f), KhiyarLocale.T(btnKeys[i]), 22f, i == 0 ? BtnStyle.Gold : BtnStyle.Panel,
                    () => KhiyarAudio.Play(idx == 0 ? "sfx_skill" : "sfx_click"), _rtl, out _);
            }

            // roster strip along the bottom edge
            var strip = KhiyarUi.PanelBox(rt, "RosterStrip", new Vector2(0f, 0f), new Vector2(0f, 0f), new Vector2(44f, 18f), new Vector2(1832f, 104f), _rtl,
                new Color(0.05f, 0.065f, 0.09f, 0.92f), KhiyarUi.GoldDim, 14, 2);
            for (int i = 0; i < CommanderKeys.Length; i++)
            {
                var c = KhiyarUi.Img(strip.transform, "RosterCard" + i, new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(14f + i * 258f, 0f),
                    new Vector2(248f, 84f), KhiyarUi.Rounded(32, 12, i == 0 ? new Color(0.16f, 0.14f, 0.08f, 0.95f) : new Color(0.08f, 0.095f, 0.125f, 0.95f),
                        i == 0 ? KhiyarUi.Gold : new Color(KhiyarUi.GoldDim.r, KhiyarUi.GoldDim.g, KhiyarUi.GoldDim.b, 0.6f), 2), Color.white, _rtl, true);
                KhiyarUi.Portrait(c.transform, "pic", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(12f, 0f), 64f,
                    "portraits/commander_" + (i + 1), false, i == 0 ? KhiyarUi.Gold : KhiyarUi.GoldDim);
                KhiyarUi.Label(c.transform, "n", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(88f, 14f), new Vector2(150f, 24f),
                    KhiyarLocale.T("cmd." + CommanderKeys[i] + ".name"), 18f, KhiyarUi.TextMain, TextAlignmentOptions.Left, _rtl, true);
                KhiyarUi.Label(c.transform, "l", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(88f, -12f), new Vector2(150f, 20f),
                    "Lv " + (32 - i * 3), 14f, KhiyarUi.Gold, TextAlignmentOptions.Left, _rtl);
            }
            return rt;
        }

        // ---------------------------------------------------------------- alliance
        static RectTransform BuildAlliance(RectTransform root)
        {
            var rt = KhiyarUi.Stretch("AllianceScreen", root);
            Backdrop(rt, "AllianceDim");
            Header(rt, "ally.title", "ally.subtitle");
            CloseButton(rt, "AllianceClose");

            // six equal top tabs
            string[] tabKeys = { "ally.members_title", "ally.tech_title", "map.title", "ally.treasury", "ally.flag_title", "shell.settings" };
            float tabW = 246f, tabGap = 8f;
            float tabsTotal = tabKeys.Length * tabW + (tabKeys.Length - 1) * tabGap;
            float tabStart = (1920f - tabsTotal) * 0.5f;
            for (int i = 0; i < tabKeys.Length; i++)
            {
                int idx = i;
                var tab = KhiyarUi.Btn(rt, "AllyTab" + i, new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(tabStart + i * (tabW + tabGap), -100f),
                    new Vector2(tabW, 54f), KhiyarLocale.T(tabKeys[i]), 19f, i == 0 ? BtnStyle.Gold : BtnStyle.Panel,
                    () => KhiyarAudio.Play("sfx_click"), _rtl, out _);
                tab.name = "AllyTab" + i;
            }

            // left: emblem, name, power, leader, members, buttons
            var left = KhiyarUi.PanelBox(rt, "AllianceLeft", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(40f, -170f), new Vector2(400f, 700f), _rtl,
                new Color(0.06f, 0.075f, 0.10f, 0.94f), KhiyarUi.Gold, 16, 3);
            var emblem = KhiyarUi.Img(left.transform, "Emblem", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -26f), new Vector2(166f, 166f),
                KhiyarUi.Circle(166, new Color(0.10f, 0.13f, 0.17f, 1f), KhiyarUi.Gold, 6), Color.white, false);
            var eart = KhiyarUi.Img(emblem.transform, "EmblemArt", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f), Vector2.zero, new Vector2(112f, 112f),
                KhiyarUi.TexSprite("ui/alliance_emblem"), Color.white, false);
            eart.preserveAspect = true;
            KhiyarUi.Label(left.transform, "AllianceName", new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -204f), new Vector2(360f, 40f),
                KhiyarLocale.T("alliance.sun_shield.name"), 34f, KhiyarUi.Gold, TextAlignmentOptions.Center, _rtl, true);
            string[] statKeys = { "ally.power", "ally.leader", "ally.members" };
            string[] statVals = { "12,480,500", KhiyarLocale.T("cmd.ardeshir.name"), "48 / 50" };
            for (int i = 0; i < 3; i++)
            {
                var row = KhiyarUi.Img(left.transform, "StatRow" + i, new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -262f - i * 58f),
                    new Vector2(352f, 48f), KhiyarUi.Rounded(32, 12, new Color(0.085f, 0.10f, 0.13f, 0.95f), new Color(KhiyarUi.GoldDim.r, KhiyarUi.GoldDim.g, KhiyarUi.GoldDim.b, 0.5f), 2),
                    Color.white, _rtl, true);
                KhiyarUi.Label(row.transform, "k", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(16f, 0f), new Vector2(150f, 26f),
                    KhiyarLocale.T(statKeys[i]), 16f, KhiyarUi.TextDim, TextAlignmentOptions.Left, _rtl);
                KhiyarUi.Label(row.transform, "v", new Vector2(1f, 0.5f), new Vector2(1f, 0.5f), new Vector2(-16f, 0f), new Vector2(180f, 26f),
                    statVals[i], 18f, KhiyarUi.TextMain, TextAlignmentOptions.Right, _rtl, true);
            }
            KhiyarUi.Btn(left.transform, "LeaveBtn", new Vector2(0.5f, 0f), new Vector2(0.5f, 0f), new Vector2(0f, 16f), new Vector2(240f, 54f),
                KhiyarLocale.T("ally.leave"), 19f, BtnStyle.Panel, () => KhiyarAudio.Play("sfx_click"), _rtl, out _);
            KhiyarUi.Label(left.transform, "Hint", new Vector2(0.5f, 0f), new Vector2(0.5f, 0f), new Vector2(0f, 78f), new Vector2(360f, 44f),
                KhiyarLocale.T("ally.hint"), 13f, KhiyarUi.TextMuted, TextAlignmentOptions.Center, _rtl, false, true);

            // centre: member list with rank and power
            var centre = KhiyarUi.PanelBox(rt, "AllianceMembers", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(460f, -170f), new Vector2(740f, 700f), _rtl,
                new Color(0.06f, 0.075f, 0.10f, 0.94f), KhiyarUi.GoldDim, 16, 3);
            KhiyarUi.Label(centre.transform, "title", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(22f, -16f), new Vector2(660f, 30f),
                KhiyarLocale.T("ally.members_title"), 22f, KhiyarUi.Gold, TextAlignmentOptions.Left, _rtl, true);
            for (int i = 0; i < 7; i++)
            {
                var row = KhiyarUi.Img(centre.transform, "Member" + i, new Vector2(0.5f, 1f), new Vector2(0.5f, 1f), new Vector2(0f, -62f - i * 86f),
                    new Vector2(696f, 78f), KhiyarUi.Rounded(32, 12, i == 0 ? new Color(0.14f, 0.125f, 0.075f, 0.95f) : new Color(0.085f, 0.10f, 0.13f, 0.95f),
                        i == 0 ? KhiyarUi.Gold : new Color(KhiyarUi.GoldDim.r, KhiyarUi.GoldDim.g, KhiyarUi.GoldDim.b, 0.45f), 2), Color.white, _rtl, true);
                var rrt = row.rectTransform;
                // rank badge
                var badge = KhiyarUi.Img(rrt, "rank", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(14f, 0f), new Vector2(46f, 46f),
                    KhiyarUi.Circle(46, new Color(0.10f, 0.12f, 0.16f, 1f), i == 0 ? KhiyarUi.Gold : (i < 3 ? KhiyarUi.Teal : KhiyarUi.GoldDim), 3), Color.white, false);
                KhiyarUi.Label(badge.transform, "r", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f), Vector2.zero, new Vector2(44f, 30f), (i + 1).ToString(), 20f,
                    i == 0 ? KhiyarUi.Gold : KhiyarUi.TextMain, TextAlignmentOptions.Center, false, true);
                KhiyarUi.Portrait(rrt, "portrait", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(72f, 0f), 56f,
                    "portraits/commander_" + (i + 1), false, i == 0 ? KhiyarUi.Gold : KhiyarUi.GoldDim);
                KhiyarUi.Label(rrt, "name", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(144f, 14f), new Vector2(300f, 28f),
                    KhiyarLocale.T(MemberKeys[i]), 20f, KhiyarUi.TextMain, TextAlignmentOptions.Left, _rtl, true);
                KhiyarUi.Label(rrt, "role", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(144f, -14f), new Vector2(300f, 22f),
                    KhiyarLocale.T(MemberRoles[i]), 14f, i == 0 ? KhiyarUi.Gold : KhiyarUi.TextDim, TextAlignmentOptions.Left, _rtl);
                KhiyarUi.Label(rrt, "power", new Vector2(1f, 0.5f), new Vector2(1f, 0.5f), new Vector2(-20f, 0f), new Vector2(220f, 28f),
                    KhiyarUi.FormatResourceOrNumber(MemberPower[i]), 19f, KhiyarUi.Gold, TextAlignmentOptions.Right, _rtl, true);
            }

            // right: territory map + chest
            var right = KhiyarUi.PanelBox(rt, "AllianceTerritory", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(1220f, -170f), new Vector2(660f, 396f), _rtl,
                new Color(0.06f, 0.075f, 0.10f, 0.94f), KhiyarUi.GoldDim, 16, 3);
            KhiyarUi.Label(right.transform, "title", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(22f, -16f), new Vector2(600f, 30f),
                KhiyarLocale.T("map.title"), 22f, KhiyarUi.Gold, TextAlignmentOptions.Left, _rtl, true);
            var tmap = KhiyarUi.Img(right.transform, "map", new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f), new Vector2(0f, -16f), new Vector2(620f, 314f),
                KhiyarMinimap.Build(), Color.white, false);
            tmap.preserveAspect = true;
            var chest = KhiyarUi.PanelBox(rt, "AllianceChest", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(1220f, -584f), new Vector2(660f, 286f), _rtl,
                new Color(0.06f, 0.075f, 0.10f, 0.94f), KhiyarUi.GoldDim, 16, 3);
            KhiyarUi.Label(chest.transform, "title", new Vector2(0f, 1f), new Vector2(0f, 1f), new Vector2(22f, -16f), new Vector2(600f, 30f),
                KhiyarLocale.T("ally.treasury"), 22f, KhiyarUi.Gold, TextAlignmentOptions.Left, _rtl, true);
            var chestArt = KhiyarUi.Img(chest.transform, "art", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(36f, 4f), new Vector2(150f, 150f),
                KhiyarUi.TexSprite("ui/reward_chest"), Color.white, false);
            chestArt.preserveAspect = true;
            KhiyarUi.Label(chest.transform, "donated", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(210f, 34f), new Vector2(420f, 30f),
                KhiyarLocale.T("ally.contribution") + ": 186,400", 20f, KhiyarUi.TextMain, TextAlignmentOptions.Left, _rtl, true);
            KhiyarUi.Label(chest.transform, "rate", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(210f, -2f), new Vector2(420f, 26f),
                KhiyarLocale.T("ally.flags_count") + ": 14", 16f, KhiyarUi.TextDim, TextAlignmentOptions.Left, _rtl);
            KhiyarUi.Btn(chest.transform, "donate", new Vector2(0f, 0f), new Vector2(0f, 0f), new Vector2(210f, 20f), new Vector2(200f, 52f),
                KhiyarLocale.T("ally.donate"), 20f, BtnStyle.Gold, () => KhiyarAudio.Play("sfx_coin"), _rtl, out _);

            // bottom: alliance chat + big buttons
            var chat = KhiyarUi.Img(rt, "AllyChat", new Vector2(0f, 0f), new Vector2(0f, 0f), new Vector2(40f, 20f), new Vector2(900f, 58f),
                KhiyarUi.Rounded(40, 16, new Color(0.05f, 0.065f, 0.09f, 0.90f), new Color(KhiyarUi.GoldDim.r, KhiyarUi.GoldDim.g, KhiyarUi.GoldDim.b, 0.7f), 2),
                Color.white, _rtl, true);
            KhiyarUi.Label(chat.transform, "channel", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(18f, 0f), new Vector2(150f, 24f),
                KhiyarLocale.T("ally.channel.alliance"), 16f, KhiyarUi.Teal, TextAlignmentOptions.Left, _rtl, true);
            KhiyarUi.Label(chat.transform, "text", new Vector2(0f, 0.5f), new Vector2(0f, 0.5f), new Vector2(170f, 0f), new Vector2(710f, 40f),
                KhiyarLocale.T("ally.demo_alliance_message"), 16f, KhiyarUi.TextMain, TextAlignmentOptions.Left, _rtl);
            KhiyarUi.Btn(rt, "AllyTechBtn", new Vector2(0f, 0f), new Vector2(0f, 0f), new Vector2(964f, 20f), new Vector2(236f, 58f),
                KhiyarLocale.T("ally.tech_upgrade"), 20f, BtnStyle.Gold, () => KhiyarAudio.Play("sfx_skill"), _rtl, out _);
            KhiyarUi.Btn(rt, "AllyFlagsBtn", new Vector2(0f, 0f), new Vector2(0f, 0f), new Vector2(1216f, 20f), new Vector2(236f, 58f),
                KhiyarLocale.T("ally.flag_plant"), 20f, BtnStyle.Panel, () => KhiyarAudio.Play("sfx_click"), _rtl, out _);
            KhiyarUi.Btn(rt, "AllyHelpBtn", new Vector2(0f, 0f), new Vector2(0f, 0f), new Vector2(1468f, 20f), new Vector2(236f, 58f),
                KhiyarLocale.T("ally.help_btn"), 20f, BtnStyle.Panel, () => KhiyarAudio.Play("sfx_click"), _rtl, out _);
            return rt;
        }
    }
}
