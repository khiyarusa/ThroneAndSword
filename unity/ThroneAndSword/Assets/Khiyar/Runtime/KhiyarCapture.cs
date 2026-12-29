// Throne and Sword — Unity client. Evidence capture agent: when the player is
// launched with `-khiyarCapture <dir>` it walks the four screens, writes PNG
// screenshots, records motion frame sequences for the GIFs and writes a numeric
// performance report (fps, frame times, memory, renderer/UI counts), then quits.
// The same binary serves both languages: `-khiyarLang fa|en`.

using System.Collections;
using System.Collections.Generic;
using System.IO;
using Unity.Profiling;
using UnityEngine;
using UnityEngine.Profiling;

namespace Khiyar
{
    public class KhiyarCapture : MonoBehaviour
    {
        string _dir;
        KhiyarBoot _boot;
        readonly List<string> _shots = new List<string>();

        public void Begin(string dir, KhiyarBoot boot)
        {
            _dir = dir;
            _boot = boot;
            StartCoroutine(Sequence());
        }

        IEnumerator Sequence()
        {
            Directory.CreateDirectory(_dir);
            string lang = _boot.Language;
            // let the first frames settle (shaders, particles, TMP atlases)
            yield return new WaitForSecondsRealtime(1.6f);

            yield return MenuShot(lang + "_menu");
            yield return Shot(KhiyarHud.ScreenKind.City, lang + "_city");
            yield return Shot(KhiyarHud.ScreenKind.Map, lang + "_map");
            yield return Shot(KhiyarHud.ScreenKind.Commander, lang + "_commander");
            yield return Shot(KhiyarHud.ScreenKind.Alliance, lang + "_alliance");
            yield return Shot(KhiyarHud.ScreenKind.Court, lang + "_court");
            yield return Shot(KhiyarHud.ScreenKind.Chat, lang + "_chat");
            yield return Shot(KhiyarHud.ScreenKind.Research, lang + "_research");
            yield return Shot(KhiyarHud.ScreenKind.Hospital, lang + "_hospital");

            // motion frames: living menu orbit, city life, then the map march (GIF assembly)
            yield return MotionMenu("frames_menu", 12, 0.12f);
            yield return Motion(KhiyarHud.ScreenKind.City, "frames_city", 16, 0.09f);
            yield return Motion(KhiyarHud.ScreenKind.Map, "frames_map", 16, 0.09f);

            WritePerf(lang);
            Debug.Log("KHIYAR_CAPTURE_DONE " + lang + " shots=" + _shots.Count);
            yield return null;
            Application.Quit(0);
        }

        IEnumerator Shot(KhiyarHud.ScreenKind screen, string name)
        {
            _boot.ShowScreen(screen);
            yield return new WaitForSecondsRealtime(0.7f);
            yield return new WaitForEndOfFrame();
            string path = Path.Combine(_dir, name + ".png");
            var tex = ScreenCapture.CaptureScreenshotAsTexture();
            File.WriteAllBytes(path, tex.EncodeToPNG());
            Destroy(tex);
            _shots.Add(name + ".png");
            yield return null;
        }

        IEnumerator MenuShot(string name)
        {
            _boot.OpenMenu();
            yield return new WaitForSecondsRealtime(1.0f);
            yield return new WaitForEndOfFrame();
            var tex = ScreenCapture.CaptureScreenshotAsTexture();
            File.WriteAllBytes(Path.Combine(_dir, name + ".png"), tex.EncodeToPNG());
            Destroy(tex);
            _shots.Add(name + ".png");
            _boot.LeaveMenu(KhiyarHud.ScreenKind.City);
            yield return null;
        }

        IEnumerator MotionMenu(string folder, int frames, float interval)
        {
            _boot.OpenMenu();
            yield return new WaitForSecondsRealtime(0.8f);
            string fdir = Path.Combine(_dir, folder);
            Directory.CreateDirectory(fdir);
            for (int i = 0; i < frames; i++)
            {
                yield return new WaitForEndOfFrame();
                var tex = ScreenCapture.CaptureScreenshotAsTexture();
                File.WriteAllBytes(Path.Combine(fdir, "frame_" + i.ToString("000") + ".png"), tex.EncodeToPNG());
                Destroy(tex);
                yield return new WaitForSecondsRealtime(interval);
            }
            _boot.LeaveMenu(KhiyarHud.ScreenKind.City);
            yield return null;
        }

        IEnumerator Motion(KhiyarHud.ScreenKind screen, string folder, int frames, float interval)
        {
            _boot.ShowScreen(screen);
            yield return new WaitForSecondsRealtime(0.5f);
            string fdir = Path.Combine(_dir, folder);
            Directory.CreateDirectory(fdir);
            for (int i = 0; i < frames; i++)
            {
                yield return new WaitForEndOfFrame();
                var tex = ScreenCapture.CaptureScreenshotAsTexture();
                File.WriteAllBytes(Path.Combine(fdir, "frame_" + i.ToString("000") + ".png"), tex.EncodeToPNG());
                Destroy(tex);
                yield return new WaitForSecondsRealtime(interval);
            }
        }

        static long TryRecordDrawCalls()
        {
            try
            {
                using (var recorder = ProfilerRecorder.StartNew(ProfilerCategory.Render, "Draw Calls Count"))
                {
                    if (recorder.Valid) return recorder.LastValue;
                }
            }
            catch (System.Exception) { }
            return -1;
        }

        static double TextureMemoryEstimateMb()
        {
            double bytes = 0;
            foreach (var tex in Resources.FindObjectsOfTypeAll<Texture2D>())
            {
                if (tex == null) continue;
                bytes += (double)tex.width * tex.height * 4.0 * 1.333;   // RGBA32 + mips
            }
            return System.Math.Round(bytes / 1048576.0, 1);
        }

        void WritePerf(string lang)
        {
            _boot.FinalizePerf();
            int meshRenderers = Object.FindObjectsByType<MeshRenderer>(FindObjectsSortMode.None).Length;
            int uiGraphics = Object.FindObjectsByType<UnityEngine.UI.Graphic>(FindObjectsSortMode.None).Length;
            var root = new Dictionary<string, object>
            {
                { "language", lang },
                { "quality_profile", KhiyarBoot.WeakProfile ? "weak" : "high" },
                { "draw_calls_profiler", TryRecordDrawCalls() },
                { "draw_call_proxy_mesh_renderers", meshRenderers },
                { "texture_memory_mb_estimate", TextureMemoryEstimateMb() },
                { "engine", "Unity " + Application.unityVersion },
                { "renderPipeline", "Built-in (Standard PBR + custom shaders)" },
                { "screen", Screen.width + "x" + Screen.height },
                { "fps_avg", System.Math.Round(_boot.MeasuredFps, 1) },
                { "frame_ms_avg", System.Math.Round(_boot.AvgFrameMs, 2) },
                { "frame_ms_worst", System.Math.Round(_boot.WorstFrameMs, 2) },
                { "memory_total_allocated_mb", System.Math.Round(Profiler.GetTotalAllocatedMemoryLong() / 1048576f, 1) },
                { "memory_total_reserved_mb", System.Math.Round(Profiler.GetTotalReservedMemoryLong() / 1048576f, 1) },
                { "memory_mono_mb", System.Math.Round(Profiler.GetMonoUsedSizeLong() / 1048576f, 1) },
                { "mesh_renderers_active", meshRenderers },
                { "particle_systems", Object.FindObjectsByType<ParticleSystem>(FindObjectsSortMode.None).Length },
                { "ui_graphics", uiGraphics },
                { "city_walkers", _boot.City != null && _boot.City.GetComponent<KhiyarCitizens>() != null ? _boot.City.GetComponent<KhiyarCitizens>().Walkers : 0 },
                { "map_marches", _boot.Map != null ? _boot.Map.MarchCount : 0 },
                { "cities", KhiyarWorld.I != null ? KhiyarWorld.I.cities.Count : 0 },
                { "alliances", KhiyarWorld.I != null ? KhiyarWorld.I.alliances.Count : 0 },
                { "server_connected", _boot.ServerConnected },
                { "shots", _shots },
            };
            File.WriteAllText(Path.Combine(_dir, "perf_" + lang + ".json"), MiniJson.Stringify(root));
        }
    }
}
