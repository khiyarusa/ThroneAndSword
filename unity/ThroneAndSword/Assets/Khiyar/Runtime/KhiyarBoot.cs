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
            Language = Arg(args, "-khiyarLang", "en");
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
            Hud.Init(ScreenFrom(screen));
            ShowScreen(ScreenFrom(screen));

            if (!string.IsNullOrEmpty(ServerAddress))
                StartCoroutine(ConnectServer());
            if (!string.IsNullOrEmpty(CaptureDir))
            {
                var capture = gameObject.AddComponent<KhiyarCapture>();
                capture.Begin(CaptureDir, this);
            }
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
                else if (_awaiting == "sync")
                {
                    if (type == "sync_ok")
                    {
                        Api.ApplySync(msg);
                        ApplySnapshot(MiniJson.Obj(msg.ContainsKey("snapshot") ? msg["snapshot"] : null));
                        _awaiting = "live";
                        ServerConnected = true;
                        ServerStatus = KhiyarLocale.T("gate.session_live");
                        Hud.SetStatus(ServerStatus);
                    }
                    else if (type == "error" || type == "auth_error")
                    {
                        _awaiting = "";
                        ServerStatus = KhiyarLocale.T("gate.failed");
                        Hud.SetStatus(ServerStatus);
                    }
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

            var vip = MiniJson.Obj(snap.ContainsKey("vip") ? snap["vip"] : null);
            if (vip.Count > 0) Hud.VipLevel = MiniJson.Int(vip, "level", Hud.VipLevel);

            var city = MiniJson.Obj(snap.ContainsKey("player_city") ? snap["player_city"] : null);
            if (city.Count > 0)
            {
                string cityName = MiniJson.Str(city, "name");
                string cityTag = MiniJson.Str(city, "alliance_tag");
                Hud.SetCoords((float)MiniJson.Num(city, "x", 0), (float)MiniJson.Num(city, "y", 0));
                if (!string.IsNullOrEmpty(cityName))
                    Hud.SetChat(cityName + (string.IsNullOrEmpty(cityTag) ? "" : " — [" + cityTag + "]"));
            }

            var chats = MiniJson.Arr(snap.ContainsKey("chats") ? snap["chats"] : null);
            if (chats.Count > 0)
            {
                var last = MiniJson.Obj(chats[chats.Count - 1]);
                string sender = MiniJson.Str(last, "sender_name");
                string text = MiniJson.Str(last, "text");
                if (!string.IsNullOrEmpty(text)) Hud.SetChat(sender + ": " + text);
            }

            var alliances = MiniJson.Arr(snap.ContainsKey("alliances") ? snap["alliances"] : null);
            if (alliances.Count > 0)
            {
                var mine = MiniJson.Obj(alliances[0]);
                string aname = MiniJson.Str(mine, "name");
                if (!string.IsNullOrEmpty(aname)) Hud.SetStatus(KhiyarLocale.T("gate.session_live") + " · " + aname);
            }
            Hud.RefreshResources();
        }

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

            // screen shortcuts (interactive play)
            if (Input.GetKeyDown(KeyCode.Alpha1)) ShowScreen(KhiyarHud.ScreenKind.City);
            if (Input.GetKeyDown(KeyCode.Alpha2)) ShowScreen(KhiyarHud.ScreenKind.Map);
            if (Input.GetKeyDown(KeyCode.Alpha3)) ShowScreen(KhiyarHud.ScreenKind.Commander);
            if (Input.GetKeyDown(KeyCode.Alpha4)) ShowScreen(KhiyarHud.ScreenKind.Alliance);
            if (Input.GetKeyDown(KeyCode.Escape)) Hud.ClosePanels();
            if (Input.GetKeyDown(KeyCode.Tab))
                ShowScreen(Hud.LastSceneScreen == KhiyarHud.ScreenKind.Map ? KhiyarHud.ScreenKind.City : KhiyarHud.ScreenKind.Map);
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
