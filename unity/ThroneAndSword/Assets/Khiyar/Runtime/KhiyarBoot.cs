// Throne and Sword — Unity client. Scene bootstrap (the only component placed
// in Main.unity): reads the launch arguments, loads the shared fa/en locale and
// the bundled 3D world, builds the real 3D city and world-map stages, the HUD
// with the commander / alliance screens, audio and the live link to the Rust
// server, then routes screen switches. Optionally starts the evidence capture.

using System;
using System.Collections;
using System.Collections.Generic;
using UnityEngine;

namespace Khiyar
{
    public class KhiyarBoot : MonoBehaviour
    {
        public static KhiyarBoot I;

        public KhiyarCityStage City;
        public KhiyarWorldMapStage Map;
        public KhiyarHud Hud;
        public KhiyarApi Api;
        public string Language { get; private set; } = "en";
        public string CaptureDir { get; private set; } = "";
        public string ServerAddress { get; private set; } = "";
        public bool ServerConnected { get; private set; }
        public string ServerStatus { get; private set; } = "";

        string _awaiting = "";
        string _user = "khiyar_unity";
        float _nextPoll;
        int _frameCount;
        float _fpsTimer;
        public float MeasuredFps { get; private set; }
        public float WorstFrameMs { get; private set; }
        public float AvgFrameMs { get; private set; }
        float _frameMsSum;
        int _frameSamples;
        readonly List<float> _frameMs = new List<float>(600);

        public static bool WeakProfile { get; private set; }
        public static string LanguageOverride = "";
        public static bool StartInMenu;
        public bool InMenu { get; private set; }
        KhiyarMenuPanel _menu;

        /// <summary>Weak-phone / strong-desktop render profile (budget: 60 fps weak phone).</summary>
        public static void ApplyQuality(string quality)
        {
            WeakProfile = quality == "weak";
            QualitySettings.shadows = WeakProfile ? ShadowQuality.HardOnly : ShadowQuality.All;
            QualitySettings.shadowResolution = WeakProfile ? ShadowResolution.Medium : ShadowResolution.High;
            QualitySettings.shadowDistance = WeakProfile ? 130f : 220f;
            QualitySettings.antiAliasing = WeakProfile ? 0 : 2;
            QualitySettings.pixelLightCount = WeakProfile ? 2 : 4;
            QualitySettings.anisotropicFiltering = WeakProfile ? AnisotropicFiltering.Disable : AnisotropicFiltering.Enable;
            QualitySettings.lodBias = WeakProfile ? 0.75f : 1.5f;
        }

        static string Arg(string[] args, string key, string fallback)
        {
            for (int i = 0; i < args.Length - 1; i++)
                if (args[i] == key) return args[i + 1];
            return fallback;
        }

        static KhiyarHud.ScreenKind ScreenFrom(string s)
        {
            switch ((s ?? "").ToLowerInvariant())
            {
                case "map": return KhiyarHud.ScreenKind.Map;
                case "commander": return KhiyarHud.ScreenKind.Commander;
                case "alliance": return KhiyarHud.ScreenKind.Alliance;
                default: return KhiyarHud.ScreenKind.City;
            }
        }

        void Awake()
        {
            I = this;
            Application.targetFrameRate = 60;
            QualitySettings.vSyncCount = 0;
            var args = Environment.GetCommandLineArgs();
            Language = string.IsNullOrEmpty(LanguageOverride) ? Arg(args, "-khiyarLang", "en") : LanguageOverride;
            ApplyQuality(Arg(args, "-khiyarQuality", "high"));
            string screen = Arg(args, "-khiyarScreen", "city");
            ServerAddress = Arg(args, "-khiyarServer", "");
            CaptureDir = Arg(args, "-khiyarCapture", "");
            _user = Arg(args, "-khiyarUser", "khiyar_unity");

            KhiyarLocale.Load(Language);
            KhiyarFonts.Reset();
            KhiyarMinimap.Reset();
            KhiyarWorld.Load();

            var stages = new GameObject("Stages");
            stages.transform.SetParent(transform, false);
            City = KhiyarCityStage.Build(stages.transform);
            Map = KhiyarWorldMapStage.Build(stages.transform);

            KhiyarAudio.Ensure(gameObject);

            var hudGo = new GameObject("Hud");
            hudGo.transform.SetParent(transform, false);
            Hud = hudGo.AddComponent<KhiyarHud>();
            Hud.OnScreenRequested = ShowScreen;
            Hud.OnIntent = SendIntent;
            Map.OnCitySelected = OnMapCitySelected;
            Hud.Init(ScreenFrom(screen));
            ShowScreen(ScreenFrom(screen));
            if (KhiyarWorld.I.marches.Count > 0)
            {
                var m0 = KhiyarWorld.I.marches[0];
                Hud.SetMarchChip(m0.infantry + " / " + m0.archer + " / " + m0.cavalry + " / " + m0.siege);
            }

            if (!string.IsNullOrEmpty(ServerAddress))
                StartCoroutine(ConnectServer());
            var menuGo = new GameObject("MenuOverlay");
            menuGo.transform.SetParent(transform, false);
            _menu = menuGo.AddComponent<KhiyarMenuPanel>();
            _menu.Build(this);
            bool hasScreenArg = Array.IndexOf(args, "-khiyarScreen") >= 0;
            if (string.IsNullOrEmpty(CaptureDir) && (StartInMenu || !hasScreenArg || screen == "menu"))
                OpenMenu();
            else
                _menu.SetVisible(false);

            if (!string.IsNullOrEmpty(CaptureDir))
            {
                var capture = gameObject.AddComponent<KhiyarCapture>();
                capture.Begin(CaptureDir, this);
            }
        }

        /// <summary>Living animated title menu over the orbiting 3D city.</summary>
        public void OpenMenu()
        {
            InMenu = true;
            StartInMenu = false;
            if (City != null && !City.gameObject.activeSelf) City.gameObject.SetActive(true);
            if (Map != null && Map.gameObject.activeSelf) Map.gameObject.SetActive(false);
            if (Hud != null) Hud.SetMenuMode(true);
            if (_menu != null) _menu.SetVisible(true);
            KhiyarAudio.PlayMusic("music_menu");
        }

        public void LeaveMenu(KhiyarHud.ScreenKind kind)
        {
            InMenu = false;
            if (_menu != null) _menu.SetVisible(false);
            if (Hud != null) Hud.SetMenuMode(false);
            ShowScreen(kind);
        }

        public void ToggleQualityProfile()
        {
            ApplyQuality(WeakProfile ? "high" : "weak");
            if (Hud != null) Hud.SetStatus(KhiyarLocale.T(WeakProfile ? "shell.quality_weak" : "shell.quality_balanced"));
        }

        public void ReloadWithLanguage(string lang)
        {
            LanguageOverride = lang;
            StartInMenu = true;
            UnityEngine.SceneManagement.SceneManager.LoadScene(UnityEngine.SceneManagement.SceneManager.GetActiveScene().buildIndex);
        }

        public void ShowScreen(KhiyarHud.ScreenKind kind)
        {
            Hud.ShowScreen(kind);
            bool mapScene = Hud.LastSceneScreen == KhiyarHud.ScreenKind.Map;
            if (Map.gameObject.activeSelf != mapScene) Map.gameObject.SetActive(mapScene);
            if (City.gameObject.activeSelf != !mapScene) City.gameObject.SetActive(!mapScene);
            if (mapScene)
            {
                if (kind == KhiyarHud.ScreenKind.Map) Map.FrameForCapture();
                else Map.ApplyCamera();
                KhiyarAudio.PlayMusic("music_map");
            }
            else
            {
                if (kind == KhiyarHud.ScreenKind.City) City.FrameForCapture();
                else City.ApplyCamera();
                KhiyarAudio.PlayMusic(kind == KhiyarHud.ScreenKind.City ? "music_city" : "music_menu");
            }
            if (kind == KhiyarHud.ScreenKind.City || kind == KhiyarHud.ScreenKind.Map)
                Hud.SetStatus(ServerConnected ? KhiyarLocale.T("city.live_connected") : KhiyarLocale.T("city.live_offline"));
        }

        /// <summary>World-map click: select a city; hostile camps/rival cities receive a march intent.</summary>
        void OnMapCitySelected(KhiyarCityInfo city)
        {
            if (city == null) return;
            Map.ShowSelection(new Vector3(city.x, Map.HeightAt(city.x, city.z), city.z));
            bool hostile = city.kind == "barbarian_camp";
            if (!hostile)
            {
                Hud.SetStatus(city.Name + (string.IsNullOrEmpty(city.Tag) ? "" : " — [" + city.Tag + "]"));
                return;
            }
            Hud.SetStatus(KhiyarLocale.T("map.send_march") + " · " + city.Name);
            if (Api == null || !ServerConnected)
            {
                Hud.SetStatus(KhiyarLocale.T("gate.login_first"));
                return;
            }
            int toX = Mathf.RoundToInt(city.x / 7.5f + 20f), toY = Mathf.RoundToInt(city.z / 7.5f + 20f);
            if (_garrisonInfantry + _garrisonArcher + _garrisonCavalry + _garrisonSiege <= 0)
            {
                Hud.SetStatus(KhiyarLocale.T("map.troop_low"));
                return;
            }
            KhiyarMarchPanel.Open(city.Name, toX, toY);
        }

        public int GarrisonInfantry => _garrisonInfantry;
        public int GarrisonArcher => _garrisonArcher;
        public int GarrisonCavalry => _garrisonCavalry;
        public int GarrisonSiege => _garrisonSiege;

        /// <summary>Send the governor's chosen army with a real start_march intent.</summary>
        public void SendMarch(int toX, int toY, int infantry, int archer, int cavalry, int siege)
        {
            if (Api == null || !ServerConnected)
            {
                Hud.SetStatus(KhiyarLocale.T("gate.login_first"));
                return;
            }
            if (infantry + archer + cavalry + siege <= 0)
            {
                Hud.SetStatus(KhiyarLocale.T("map.troop_low"));
                return;
            }
            SendIntent(new Dictionary<string, object>
            {
                { "type", "start_march" },
                { "from", new Dictionary<string, object> { { "x", KhiyarPanels.PlayerCityX }, { "y", KhiyarPanels.PlayerCityY } } },
                { "to", new Dictionary<string, object> { { "x", toX }, { "y", toY } } },
                { "troops", new Dictionary<string, object>
                    {
                        { "infantry", infantry }, { "archer", archer },
                        { "cavalry", cavalry }, { "siege", siege },
                    }
                },
            });
            Hud.SetStatus(KhiyarLocale.T("map.march_sent"));
        }

        int _garrisonInfantry, _garrisonArcher, _garrisonCavalry, _garrisonSiege;
        float _buildRemain = -1f, _trainRemain = -1f;
        string _buildName = "", _trainName = "";
        readonly Dictionary<long, KhiyarMarchColumn> _serverMarches = new Dictionary<long, KhiyarMarchColumn>();
        readonly Dictionary<long, KhiyarBattleMarker> _serverBattles = new Dictionary<long, KhiyarBattleMarker>();

        /// <summary>Render snapshot.battles as live markers on the 3D map.</summary>
        void SyncServerBattles(List<object> battleViews)
        {
            if (Map == null || Map.BattleRoot == null) return;
            var seen = new HashSet<long>();
            foreach (object o in battleViews)
            {
                var b = MiniJson.Obj(o);
                long id = MiniJson.Long(b, "id");
                if (id <= 0) continue;
                seen.Add(id);
                Vector3 world = Map.TileToWorld((float)MiniJson.Num(b, "x", 20), (float)MiniJson.Num(b, "y", 20));
                world.y = Map.HeightAt(world.x, world.z);
                int attacker = MiniJson.Int(b, "attacker_total", 0);
                int defender = MiniJson.Int(b, "defender_total", 0);
                int round = MiniJson.Int(b, "round", 1);
                int maxRounds = MiniJson.Int(b, "max_rounds", 1);
                if (_serverBattles.TryGetValue(id, out var existing) && existing != null)
                {
                    existing.SetState(attacker, defender, round, maxRounds);
                }
                else
                {
                    _serverBattles[id] = KhiyarBattleMarker.Create(Map.BattleRoot, id, world, attacker, defender, round, maxRounds);
                }
            }
            var stale = new List<long>();
            foreach (var kv in _serverBattles) if (!seen.Contains(kv.Key)) stale.Add(kv.Key);
            foreach (long id in stale)
            {
                if (_serverBattles[id] != null) Destroy(_serverBattles[id].gameObject);
                _serverBattles.Remove(id);
            }
            if (battleViews.Count > 0 && Hud != null)
                Hud.SetStatus(KhiyarLocale.T("map.battle_active"));
        }

        /// <summary>Render the player's live marches from snapshot.marches on the 3D map.</summary>
        void SyncServerMarches(List<object> marchViews)
        {
            if (Map == null || Map.ServerMarchRoot == null) return;
            var seen = new HashSet<long>();
            foreach (object o in marchViews)
            {
                var m = MiniJson.Obj(o);
                long id = MiniJson.Long(m, "id");
                if (id <= 0) continue;
                seen.Add(id);
                var from = MiniJson.Obj(m.ContainsKey("from") ? m["from"] : null);
                var to = MiniJson.Obj(m.ContainsKey("to") ? m["to"] : null);
                Vector3 fromW = Map.TileToWorld((float)MiniJson.Num(from, "x", 20), (float)MiniJson.Num(from, "y", 20));
                Vector3 toW = Map.TileToWorld((float)MiniJson.Num(to, "x", 20), (float)MiniJson.Num(to, "y", 20));
                float progress = Mathf.Clamp01((float)MiniJson.Num(m, "progress_milli", 0) / 1000f);
                var troops = MiniJson.Obj(m.ContainsKey("troops") ? m["troops"] : null);
                if (_serverMarches.TryGetValue(id, out var existing) && existing != null)
                {
                    existing.SetProgress(progress);
                }
                else
                {
                    Color color = KhiyarWorld.I.AllianceColor(KhiyarWorld.PlayerAlliance);
                    _serverMarches[id] = KhiyarMarchColumn.CreateServerMarch(Map.ServerMarchRoot, id, fromW, toW, progress,
                        MiniJson.Int(troops, "infantry"), MiniJson.Int(troops, "archer"),
                        MiniJson.Int(troops, "cavalry"), MiniJson.Int(troops, "siege"),
                        MiniJson.Int(m, "commander", 1), color);
                }
                if (Hud != null)
                    Hud.SetMarchChip(MiniJson.Int(troops, "infantry") + " / " + MiniJson.Int(troops, "archer") + " / "
                                     + MiniJson.Int(troops, "cavalry") + " / " + MiniJson.Int(troops, "siege"));
            }
            var stale = new List<long>();
            foreach (var kv in _serverMarches) if (!seen.Contains(kv.Key)) stale.Add(kv.Key);
            foreach (long id in stale)
            {
                if (_serverMarches[id] != null) Destroy(_serverMarches[id].gameObject);
                _serverMarches.Remove(id);
            }
        }

        /// <summary>Send a gameplay intent to the authoritative Rust server.</summary>
        public void SendIntent(Dictionary<string, object> intent)
        {
            if (Api == null || !ServerConnected)
            {
                Hud.SetStatus(KhiyarLocale.T("gate.login_first"));
                return;
            }
            if (Api.Send(Api.IntentMessage(intent)))
                Hud.SetStatus(KhiyarLocale.T("gate.connecting"));
            else
                Hud.SetStatus(KhiyarLocale.T("gate.offline"));
        }

        IEnumerator ConnectServer()
        {
            yield return null;
            string host = "127.0.0.1";
            int port = 7777;
            var parts = ServerAddress.Split(':');
            if (parts.Length > 0 && parts[0].Length > 0) host = parts[0];
            if (parts.Length > 1 && int.TryParse(parts[1], out int p)) port = p;
            Api = new KhiyarApi();
            Hud.SetStatus(KhiyarLocale.T("gate.connecting"));
            bool ok = false;
            yield return null;
            ok = Api.Connect(host, port);
            if (!ok)
            {
                ServerStatus = KhiyarLocale.T("gate.offline");
                Hud.SetStatus(ServerStatus);
                yield break;
            }
            Api.Send(Api.AuthMessage("register", _user, "KhiyarUnity_2026!"));
            _awaiting = "auth";
            _nextPoll = Time.unscaledTime + 6f;
        }

        void PollServer()
        {
            if (Api == null) return;
            while (Api.TryReceive(out var msg))
            {
                string type = MiniJson.Str(msg, "type");
                if (type == "sync_ok")
                {
                    Api.ApplySync(msg);
                    ApplySnapshot(MiniJson.Obj(msg.ContainsKey("snapshot") ? msg["snapshot"] : null));
                    _awaiting = "live";
                    ServerConnected = true;
                    ServerStatus = KhiyarLocale.T("gate.session_live");
                    continue;
                }
                if (type == "response")
                {
                    var resp = MiniJson.Obj(msg.ContainsKey("response") ? msg["response"] : null);
                    bool ok = MiniJson.Bool(resp, "ok");
                    bool replayed = MiniJson.Bool(resp, "replayed");
                    if (ok)
                    {
                        Hud.SetStatus(KhiyarLocale.T(replayed ? "gate.order_replayed" : "gate.order_accepted"));
                        Api.Send(Api.SyncMessage());     // refresh the HUD from the new snapshot
                    }
                    else
                    {
                        var err = MiniJson.Obj(resp.ContainsKey("error") ? resp["error"] : null);
                        string text = MiniJson.Str(err, KhiyarLocale.Rtl ? "fa" : "en", MiniJson.Str(err, "code", KhiyarLocale.T("gate.failed")));
                        Hud.SetStatus(text);
                    }
                    continue;
                }
                if (_awaiting == "auth")
                {
                    if (type == "auth_ok")
                    {
                        Api.ApplyAuth(msg, out _);
                        Api.Send(Api.SyncMessage());
                        _awaiting = "sync";
                    }
                    else if (type == "auth_error")
                    {
                        // account already exists -> log in with the same credentials
                        Api.Send(Api.AuthMessage("login", _user, "KhiyarUnity_2026!"));
                    }
                }
                else if (_awaiting == "sync" && (type == "error" || type == "auth_error"))
                {
                    _awaiting = "";
                    ServerStatus = KhiyarLocale.T("gate.failed");
                    Hud.SetStatus(ServerStatus);
                }
            }
            if (_awaiting != "" && Time.unscaledTime > _nextPoll)
            {
                _awaiting = "";
                ServerStatus = KhiyarLocale.T("gate.offline");
                Hud.SetStatus(ServerStatus);
            }
        }

        /// <summary>Feed the HUD from the authoritative Rust SimSnapshot.</summary>
        void ApplySnapshot(Dictionary<string, object> snap)
        {
            if (snap == null || snap.Count == 0) return;
            long[] resources = { 0, 0, 0, 0, 0 };
            bool[] seen = new bool[5];
            foreach (object o in MiniJson.Arr(snap.ContainsKey("resources") ? snap["resources"] : null))
            {
                var r = MiniJson.Obj(o);
                string kind = MiniJson.Str(r, "kind");
                long amount = MiniJson.Long(r, "amount");
                switch (kind)
                {
                    case "food": resources[0] = amount; seen[0] = true; break;
                    case "wood": resources[1] = amount; seen[1] = true; break;
                    case "stone": resources[2] = amount; seen[2] = true; break;
                    case "gold": resources[3] = amount; seen[3] = true; break;
                }
            }
            for (int i = 0; i < 4; i++) if (seen[i]) Hud.Resources[i] = resources[i];
            if (snap.ContainsKey("gems"))
            {
                long gems = MiniJson.Long(snap, "gems");
                Hud.Resources[4] = gems;
                KhiyarResearchPanel.SetGems(gems);
            }

            var vip = MiniJson.Obj(snap.ContainsKey("vip") ? snap["vip"] : null);
            if (vip.Count > 0) Hud.VipLevel = MiniJson.Int(vip, "level", Hud.VipLevel);

            var city = MiniJson.Obj(snap.ContainsKey("player_city") ? snap["player_city"] : null);
            if (city.Count > 0)
            {
                string cityName = MiniJson.Str(city, "name");
                string cityTag = MiniJson.Str(city, "alliance_tag");
                Hud.SetCoords((float)MiniJson.Num(city, "x", 0), (float)MiniJson.Num(city, "y", 0));
                KhiyarPanels.PlayerCityX = MiniJson.Int(city, "x", KhiyarPanels.PlayerCityX);
                KhiyarPanels.PlayerCityY = MiniJson.Int(city, "y", KhiyarPanels.PlayerCityY);
                if (!string.IsNullOrEmpty(cityName))
                    Hud.SetChat(cityName + (string.IsNullOrEmpty(cityTag) ? "" : " — [" + cityTag + "]"));
            }

            var garrison = MiniJson.Obj(snap.ContainsKey("garrison") ? snap["garrison"] : null);
            if (garrison.Count > 0)
            {
                _garrisonInfantry = MiniJson.Int(garrison, "infantry");
                _garrisonArcher = MiniJson.Int(garrison, "archer");
                _garrisonCavalry = MiniJson.Int(garrison, "cavalry");
                _garrisonSiege = MiniJson.Int(garrison, "siege");
            }

            ApplyCourtSnapshot(snap);
            SyncServerMarches(MiniJson.Arr(snap.ContainsKey("marches") ? snap["marches"] : null));
            SyncServerBattles(MiniJson.Arr(snap.ContainsKey("battles") ? snap["battles"] : null));

            var chats = MiniJson.Arr(snap.ContainsKey("chats") ? snap["chats"] : null);
            if (chats.Count > 0)
            {
                var last = MiniJson.Obj(chats[chats.Count - 1]);
                string sender = MiniJson.Str(last, "sender_name");
                string text = MiniJson.Str(last, "text");
                if (!string.IsNullOrEmpty(text)) Hud.SetChat(sender + ": " + text);
                var rows = new List<string[]>();
                foreach (object co in chats)
                {
                    var cm = MiniJson.Obj(co);
                    string ch = MiniJson.Str(cm, "channel", "kingdom");
                    rows.Add(new[] { ch, MiniJson.Str(cm, "sender_name"), MiniJson.Str(cm, "text") });
                }
                KhiyarChatPanel.Refresh(rows);
            }

            // commander roster -> commander screen
            var cmds = MiniJson.Arr(snap.ContainsKey("commanders") ? snap["commanders"] : null);
            if (cmds.Count > 0)
            {
                int count = Mathf.Min(cmds.Count, 8);
                var ids = new int[count];
                int selected = -1;
                for (int i = 0; i < count; i++)
                {
                    var c = MiniJson.Obj(cmds[i]);
                    ids[i] = MiniJson.Int(c, "id", i + 1);
                    if (MiniJson.Bool(c, "active")) selected = ids[i];
                }
                if (selected < 0) selected = ids[0];
                KhiyarPanels.CommanderIds = ids;
                KhiyarPanels.SelectedCommanderId = selected;
                var rosterNames = new string[count];
                var rosterLevels = new int[count];
                for (int i = 0; i < count; i++)
                {
                    var c = MiniJson.Obj(cmds[i]);
                    rosterNames[i] = CommanderName(MiniJson.Str(c, "template", ""));
                    rosterLevels[i] = MiniJson.Int(c, "level", 1);
                }
                KhiyarPanels.RefreshRoster(rosterNames, rosterLevels);
                foreach (object o in cmds)
                {
                    var d = MiniJson.Obj(o);
                    if (MiniJson.Int(d, "id", -1) != selected) continue;
                    KhiyarPanels.CommanderLevel = MiniJson.Int(d, "level", KhiyarPanels.CommanderLevel);
                    KhiyarPanels.CommanderStars = MiniJson.Int(d, "stars", KhiyarPanels.CommanderStars);
                    KhiyarPanels.CommanderTalentPoints = MiniJson.Int(d, "talent_points", KhiyarPanels.CommanderTalentPoints);
                    var skills = MiniJson.Arr(d.ContainsKey("skill_levels") ? d["skill_levels"] : null);
                    var sl = new int[4];
                    for (int k = 0; k < 4 && k < skills.Count; k++) sl[k] = (int)ToLong(skills[k]);
                    KhiyarPanels.SkillLevels = sl;
                    var talents = MiniJson.Arr(d.ContainsKey("talents_unlocked") ? d["talents_unlocked"] : null);
                    var tl = new bool[4];
                    for (int k = 0; k < 4 && k < talents.Count; k++) tl[k] = talents[k] is bool b && b;
                    KhiyarPanels.TalentsUnlocked = tl;
                    break;
                }
                KhiyarPanels.RefreshCommander();
            }

            // player's alliance -> alliance screen
            int myAllianceId = MiniJson.Int(snap, "my_alliance_id", -1);
            var alliances = MiniJson.Arr(snap.ContainsKey("alliances") ? snap["alliances"] : null);
            if (alliances.Count > 0)
            {
                var mine = MiniJson.Obj(alliances[0]);
                foreach (object o in alliances)
                {
                    var a = MiniJson.Obj(o);
                    if (MiniJson.Int(a, "id", -2) == myAllianceId) { mine = a; break; }
                }
                string aname = MiniJson.Str(mine, "name");
                long treasury = MiniJson.Long(mine, "treasury");
                int memberCount = MiniJson.Int(mine, "member_count", 0);
                var contribs = MiniJson.Arr(mine.ContainsKey("contributions") ? mine["contributions"] : null);
                long contribution = 0;
                foreach (object o in contribs) { long v = ToLong(o); if (v > contribution) contribution = v; }
                KhiyarPanels.RefreshAlliance(aname, MiniJson.Long(mine, "total_power"), MiniJson.Str(mine, "leader_name"), memberCount, contribution);
                var helps = MiniJson.Arr(mine.ContainsKey("help_requests") ? mine["help_requests"] : null);
                KhiyarPanels.HelpRequestId = helps.Count > 0 ? MiniJson.Long(MiniJson.Obj(helps[0]), "id") : 0;
                var rows = new List<string[]>();
                foreach (object o in MiniJson.Arr(mine.ContainsKey("members") ? mine["members"] : null))
                {
                    var mem = MiniJson.Obj(o);
                    string roleKey = "ally.role." + MiniJson.Str(mem, "role", "member");
                    rows.Add(new[]
                    {
                        MiniJson.Str(mem, "name", ""),
                        KhiyarLocale.T(roleKey),
                        KhiyarUi.FormatResourceOrNumber(MiniJson.Long(mem, "power")),
                    });
                }
                if (rows.Count > 0) KhiyarPanels.RefreshAllianceMembers(rows);
                if (!string.IsNullOrEmpty(aname) && string.IsNullOrEmpty(HudStatusExtra)) Hud.SetStatus(KhiyarLocale.T("gate.session_live"));
            }
            Hud.RefreshResources();
        }

        /// <summary>Feed the Royal Court panel (quests, events, rankings, notifications, VIP, queues).</summary>
        void ApplyCourtSnapshot(Dictionary<string, object> snap)
        {
            // quests
            var quests = new List<string[]>();
            foreach (object o in MiniJson.Arr(snap.ContainsKey("quests") ? snap["quests"] : null))
            {
                var q = MiniJson.Obj(o);
                bool completed = MiniJson.Bool(q, "completed");
                bool claimed = MiniJson.Bool(q, "claimed");
                string titleKey = MiniJson.Str(q, "title_key");
                string descKey = MiniJson.Str(q, "desc_key");
                string title = KhiyarLocale.T(titleKey, titleKey);
                string desc = KhiyarLocale.T(descKey, descKey) + "  " + MiniJson.Long(q, "progress") + "/" + MiniJson.Long(q, "target");
                string state = claimed ? KhiyarLocale.T("court.claimed")
                    : completed ? KhiyarLocale.T("court.claim") : KhiyarLocale.T("court.in_progress");
                quests.Add(new[] { MiniJson.Int(q, "id").ToString(), title, desc, state, completed && !claimed ? "1" : "0" });
            }
            if (quests.Count > 0) KhiyarCourtPanel.RefreshQuests(quests);

            // events
            var events = new List<string[]>();
            foreach (object o in MiniJson.Arr(snap.ContainsKey("events") ? snap["events"] : null))
            {
                var e = MiniJson.Obj(o);
                string kind = MiniJson.Str(e, "kind");
                string nameKey = "event." + kind + ".name";
                string descKey = "event." + kind + ".desc";
                string name = KhiyarLocale.T(nameKey, nameKey);
                string desc = KhiyarLocale.T(descKey, descKey);
                bool completed = MiniJson.Bool(e, "completed");
                bool claimed = MiniJson.Bool(e, "claimed");
                bool active = MiniJson.Bool(e, "active");
                float remainingSeconds = (float)(MiniJson.Num(e, "remaining_ticks") * 0.25);
                string state = claimed ? KhiyarLocale.T("court.claimed")
                    : completed ? KhiyarLocale.T("court.claim")
                    : (active ? KhiyarLocale.T("court.events.active") : KhiyarLocale.T("court.events.upcoming"));
                events.Add(new[] { MiniJson.Int(e, "id").ToString(), name, desc, state, completed && !claimed && active ? "1" : "0",
                    remainingSeconds.ToString(System.Globalization.CultureInfo.InvariantCulture) });
            }
            if (events.Count > 0) KhiyarCourtPanel.RefreshEvents(events);

            // rankings
            var gov = new List<string[]>();
            foreach (object o in MiniJson.Arr(snap.ContainsKey("governor_rankings") ? snap["governor_rankings"] : null))
            {
                var r = MiniJson.Obj(o);
                gov.Add(new[]
                {
                    MiniJson.Int(r, "rank").ToString(),
                    MiniJson.Str(r, "name") + " [" + MiniJson.Str(r, "alliance_tag") + "]",
                    KhiyarUi.FormatResourceOrNumber(MiniJson.Long(r, "power")),
                });
            }
            var alli = new List<string[]>();
            foreach (object o in MiniJson.Arr(snap.ContainsKey("alliance_rankings") ? snap["alliance_rankings"] : null))
            {
                var r = MiniJson.Obj(o);
                alli.Add(new[]
                {
                    MiniJson.Int(r, "rank").ToString(),
                    MiniJson.Str(r, "name") + " [" + MiniJson.Str(r, "tag") + "]",
                    KhiyarUi.FormatResourceOrNumber(MiniJson.Long(r, "power")),
                });
            }
            if (gov.Count > 0 || alli.Count > 0) KhiyarCourtPanel.RefreshRankings(gov, alli);

            // notifications
            var notes = new List<string>();
            foreach (object o in MiniJson.Arr(snap.ContainsKey("notifications") ? snap["notifications"] : null))
            {
                var n = MiniJson.Obj(o);
                string key = MiniJson.Str(n, "text_key");
                string text = KhiyarLocale.T(key, key);
                long arg = MiniJson.Long(n, "arg");
                notes.Add(arg > 0 ? text + " " + arg : text);
            }
            if (notes.Count > 0) KhiyarCourtPanel.RefreshNotifications(notes);

            // VIP progress
            var vip = MiniJson.Obj(snap.ContainsKey("vip") ? snap["vip"] : null);
            if (vip.Count > 0)
            {
                long points = MiniJson.Long(vip, "points");
                long next = MiniJson.Long(vip, "next_threshold");
                float progress = next > 0 ? Mathf.Clamp01(points / (float)next) : 1f;
                KhiyarCourtPanel.RefreshVip(MiniJson.Int(vip, "level", Hud.VipLevel), points, next, progress);
            }

            // city queues (+ live countdown seeds for the HUD timer chip)
            string buildLine = KhiyarLocale.T("city.queue_empty");
            _buildRemain = -1f; _buildName = "";
            var buildQueue = MiniJson.Arr(snap.ContainsKey("build_queue") ? snap["build_queue"] : null);
            if (buildQueue.Count > 0)
            {
                var bq = MiniJson.Obj(buildQueue[0]);
                string building = MiniJson.Str(bq, "building");
                buildLine = KhiyarLocale.T("sim.building." + building, building) + "  ->  " + KhiyarLocale.T("sim.level") + " " + MiniJson.Int(bq, "target_level");
                _buildName = KhiyarLocale.T("sim.building." + building, building) + " -> " + KhiyarLocale.T("sim.level") + " " + MiniJson.Int(bq, "target_level");
                if (bq.ContainsKey("remaining_ticks"))
                {
                    _buildRemain = (float)(MiniJson.Num(bq, "remaining_ticks") * 0.25);
                    buildLine += "   " + _buildRemain.ToString("0") + "s";
                }
            }
            string trainLine = KhiyarLocale.T("city.training_empty");
            _trainRemain = -1f; _trainName = "";
            var trainQueue = MiniJson.Arr(snap.ContainsKey("training_queue") ? snap["training_queue"] : null);
            if (trainQueue.Count > 0)
            {
                var tq = MiniJson.Obj(trainQueue[0]);
                string arm = MiniJson.Str(tq, "arm");
                _trainName = KhiyarLocale.T("arm." + arm, arm) + " x" + MiniJson.Int(tq, "count");
                trainLine = _trainName;
                if (tq.ContainsKey("remaining_ticks"))
                {
                    _trainRemain = (float)(MiniJson.Num(tq, "remaining_ticks") * 0.25);
                    trainLine += "   " + _trainRemain.ToString("0") + "s";
                }
            }
            KhiyarCourtPanel.RefreshCity(buildLine, trainLine);
            RefreshTimerChip();

            // battle reports (newest first, six rows)
            var reportRows = new List<string[]>();
            foreach (object o in MiniJson.Arr(snap.ContainsKey("battle_reports") ? snap["battle_reports"] : null))
            {
                var r = MiniJson.Obj(o);
                bool victory = MiniJson.Bool(r, "victory");
                var cidRaw = r.ContainsKey("city_id") ? r["city_id"] : null;
                string target = (cidRaw is double || cidRaw is long || cidRaw is int)
                    ? KhiyarLocale.T("map.rival_city") + " #" + ToLong(cidRaw)
                    : KhiyarLocale.T("map.feature.barbarian_camp") + " #" + MiniJson.Int(r, "camp_id");
                reportRows.Add(new[]
                {
                    victory ? "1" : "0",
                    target,
                    MiniJson.Int(r, "rounds").ToString(),
                    MiniJson.Int(r, "attacker_losses") + " / " + MiniJson.Int(r, "defender_losses"),
                    KhiyarLocale.T("court.report.loot") + ": " + MiniJson.Long(r, "loot_food") + " / " + MiniJson.Long(r, "loot_gold"),
                });
            }
            reportRows.Reverse();
            if (reportRows.Count > 6) reportRows.RemoveRange(6, reportRows.Count - 6);
            KhiyarCourtPanel.RefreshReports(reportRows);

            // academy research
            var researchRows = new List<int[]>();
            foreach (object o in MiniJson.Arr(snap.ContainsKey("research") ? snap["research"] : null))
            {
                var r = MiniJson.Obj(o);
                researchRows.Add(new[]
                {
                    MiniJson.Int(r, "id"),
                    MiniJson.Int(r, "level"),
                    MiniJson.Int(r, "max_level", 5),
                    MiniJson.Bool(r, "active") ? 1 : 0,
                    Mathf.RoundToInt((float)(MiniJson.Num(r, "remaining_ticks") * 0.25)),
                    MiniJson.Int(r, "cost_food"),
                    MiniJson.Int(r, "cost_wood"),
                    MiniJson.Int(r, "cost_stone"),
                    MiniJson.Int(r, "cost_gold"),
                    MiniJson.Int(r, "required_keep", 1),
                });
            }
            if (researchRows.Count > 0) KhiyarResearchPanel.Refresh(researchRows);

            // hospital
            if (snap.ContainsKey("hospital"))
            {
                var h = MiniJson.Obj(snap["hospital"]);
                var w = MiniJson.Obj(h.ContainsKey("wounded") ? h["wounded"] : null);
                KhiyarHospitalPanel.Refresh(
                    new[] { MiniJson.Int(w, "infantry"), MiniJson.Int(w, "archer"), MiniJson.Int(w, "cavalry"), MiniJson.Int(w, "siege") },
                    MiniJson.Int(h, "capacity"),
                    MiniJson.Bool(h, "healing"),
                    MiniJson.Int(h, "heal_count"),
                    (float)(MiniJson.Num(h, "heal_remaining_ticks") * 0.25),
                    (float)(MiniJson.Num(h, "heal_total_ticks") * 0.25));
            }

            // diplomacy pacts
            var pactIds = new List<long>();
            var pactLines = new List<string>();
            foreach (object o in MiniJson.Arr(snap.ContainsKey("diplomacy") ? snap["diplomacy"] : null))
            {
                var d = MiniJson.Obj(o);
                pactIds.Add(MiniJson.Long(d, "id"));
                string pname = KhiyarLocale.T(MiniJson.Str(d, "name_key"), MiniJson.Str(d, "tag"));
                string pkind = MiniJson.Str(d, "kind") == "trade" ? KhiyarLocale.T("diplo.trade") : KhiyarLocale.T("diplo.military");
                string pstate = MiniJson.Bool(d, "active")
                    ? KhiyarLocale.T("diplo.active")
                    : KhiyarLocale.T("diplo.pending") + " " + Mathf.CeilToInt((float)(MiniJson.Num(d, "remaining_ticks") * 0.25)) + "s";
                pactLines.Add(pname + " · " + pkind + " · " + pstate);
            }
            if (pactIds.Count == 0)
            {
                int myAid = MiniJson.Int(snap, "my_alliance_id", -1);
                foreach (object o in MiniJson.Arr(snap.ContainsKey("alliances") ? snap["alliances"] : null))
                {
                    var a = MiniJson.Obj(o);
                    int aid = MiniJson.Int(a, "id", -1);
                    if (aid > 0 && aid != myAid) { KhiyarPanels.PactTargetAllianceId = aid; break; }
                }
            }
            KhiyarPanels.RefreshDiplomacy(string.Join("\n", pactLines), pactIds);
        }

        static string CommanderName(string template)
        {
            if (string.IsNullOrEmpty(template)) return "";
            string key = "cmd." + template.ToLowerInvariant() + ".name";
            string name = KhiyarLocale.T(key);
            return name == key ? template : name;
        }

        static long ToLong(object o)
        {
            if (o is double d) return (long)d;
            if (o is long l) return l;
            if (o is int i) return i;
            return 0;
        }

        string HudStatusExtra => "";

        void Update()
        {
            _frameCount++;
            float dt = Time.unscaledDeltaTime;
            if (dt > 0f)
            {
                _fpsTimer += dt;
                _frameMsSum += dt * 1000f;
                _frameSamples++;
                if (_frameMs.Count < 600) _frameMs.Add(dt * 1000f);
            }
            if (_fpsTimer >= 0.5f)
            {
                MeasuredFps = _frameCount / _fpsTimer;
                _frameCount = 0;
                _fpsTimer = 0f;
            }
            if (Api != null) PollServer();
            KhiyarCourtPanel.TickTimers(Time.deltaTime);
            KhiyarResearchPanel.TickTimers(Time.deltaTime);
            KhiyarHospitalPanel.TickTimers(Time.deltaTime);
            if (_buildRemain > 0f) _buildRemain = Mathf.Max(0f, _buildRemain - Time.deltaTime);
            if (_trainRemain > 0f) _trainRemain = Mathf.Max(0f, _trainRemain - Time.deltaTime);
            RefreshTimerChip();

            // screen shortcuts (interactive play, not while the title menu owns the screen)
            if (InMenu) return;
            if (Input.GetKeyDown(KeyCode.Alpha1)) ShowScreen(KhiyarHud.ScreenKind.City);
            if (Input.GetKeyDown(KeyCode.Alpha2)) ShowScreen(KhiyarHud.ScreenKind.Map);
            if (Input.GetKeyDown(KeyCode.Alpha3)) ShowScreen(KhiyarHud.ScreenKind.Commander);
            if (Input.GetKeyDown(KeyCode.Alpha4)) ShowScreen(KhiyarHud.ScreenKind.Alliance);
            if (Input.GetKeyDown(KeyCode.Alpha5)) ShowScreen(KhiyarHud.ScreenKind.Court);
            if (Input.GetKeyDown(KeyCode.Alpha6)) ShowScreen(KhiyarHud.ScreenKind.Chat);
            if (Input.GetKeyDown(KeyCode.Alpha7)) ShowScreen(KhiyarHud.ScreenKind.Research);
            if (Input.GetKeyDown(KeyCode.Alpha8)) ShowScreen(KhiyarHud.ScreenKind.Hospital);
            if (Input.GetKeyDown(KeyCode.Escape)) Hud.ClosePanels();
            if (Input.GetKeyDown(KeyCode.Tab))
                ShowScreen(Hud.LastSceneScreen == KhiyarHud.ScreenKind.Map ? KhiyarHud.ScreenKind.City : KhiyarHud.ScreenKind.Map);
        }

        void RefreshTimerChip()
        {
            if (Hud == null) return;
            string line = "";
            if (_buildRemain > 0f) line = KhiyarLocale.T("city.build_queue") + ": " + _buildName + "  " + Mathf.CeilToInt(_buildRemain) + "s";
            else if (_trainRemain > 0f) line = KhiyarLocale.T("city.training_queue") + ": " + _trainName + "  " + Mathf.CeilToInt(_trainRemain) + "s";
            Hud.SetTimerChip(line);
        }

        public void FinalizePerf()
        {
            AvgFrameMs = _frameSamples > 0 ? _frameMsSum / _frameSamples : 0f;
            WorstFrameMs = 0f;
            foreach (float f in _frameMs) if (f > WorstFrameMs) WorstFrameMs = f;
        }

        void OnApplicationQuit()
        {
            Api?.Close();
        }
    }
}
