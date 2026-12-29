// Throne and Sword — Unity client. Editor build entry points.
// Batch usage (needs an activated Unity licence):
//   Unity -batchmode -nographics -quit -projectPath unity/ThroneAndSword \
//         -executeMethod Khiyar.EditorTools.KhiyarBuild.BuildLinuxBatch -logFile build.log
// Menu: Khiyar / Ensure Main Scene, Khiyar / Build Linux Player.

using System;
using System.IO;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;

namespace Khiyar.EditorTools
{
    public static class KhiyarBuild
    {
        public const string ScenePath = "Assets/Scenes/Main.unity";
        public const string LinuxOutput = "Build/Linux/ThroneAndSword.x86_64";

        [MenuItem("Khiyar/Ensure Main Scene")]
        public static void EnsureMainScene()
        {
            var scene = EditorSceneManager.GetActiveScene();
            if (File.Exists(ScenePath) && scene.path == ScenePath && scene.GetRootGameObjects().Length > 0)
            {
                RegisterScene();
                return;
            }
            Directory.CreateDirectory("Assets/Scenes");
            scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
            var go = new GameObject("KhiyarBoot");
            go.AddComponent<KhiyarBoot>();
            EditorSceneManager.SaveScene(scene, ScenePath);
            AssetDatabase.SaveAssets();
            RegisterScene();
            Debug.Log("KHIYAR_SCENE created " + ScenePath);
        }

        static void RegisterScene()
        {
            var scenes = new System.Collections.Generic.List<EditorBuildSettingsScene>(EditorBuildSettings.scenes);
            bool found = false;
            foreach (var s in scenes) if (s.path == ScenePath) { s.enabled = true; found = true; }
            if (!found) scenes.Insert(0, new EditorBuildSettingsScene(ScenePath, true));
            EditorBuildSettings.scenes = scenes.ToArray();
        }

        static void ConfigurePlayer()
        {
            PlayerSettings.companyName = "Khiyar";
            PlayerSettings.productName = "ThroneAndSword";
            PlayerSettings.defaultScreenWidth = 1920;
            PlayerSettings.defaultScreenHeight = 1080;
            PlayerSettings.fullScreenMode = FullScreenMode.Windowed;
            PlayerSettings.defaultIsNativeResolution = false;
            PlayerSettings.resizableWindow = true;
            PlayerSettings.runInBackground = true;
            PlayerSettings.SetScriptingBackend(UnityEditor.Build.NamedBuildTarget.Standalone, ScriptingImplementation.Mono2x);
            // OpenGL Core first so the player also runs on software GL (llvmpipe) capture hosts
            PlayerSettings.SetUseDefaultGraphicsAPIs(BuildTarget.StandaloneLinux64, false);
            PlayerSettings.SetGraphicsAPIs(BuildTarget.StandaloneLinux64,
                new[] { GraphicsDeviceType.OpenGLCore, GraphicsDeviceType.Vulkan });
            QualitySettings.shadowDistance = 220f;
            QualitySettings.shadows = ShadowQuality.All;
            QualitySettings.antiAliasing = 2;
        }

        [MenuItem("Khiyar/Build Linux Player")]
        public static void BuildLinux()
        {
            BuildLinuxBatch();
        }

        public static void BuildLinuxBatch()
        {
            int exitCode = 0;
            try
            {
                EnsureMainScene();
                ConfigurePlayer();
                Directory.CreateDirectory(Path.GetDirectoryName(LinuxOutput) ?? "Build/Linux");
                var options = new BuildPlayerOptions
                {
                    scenes = new[] { ScenePath },
                    locationPathName = LinuxOutput,
                    target = BuildTarget.StandaloneLinux64,
                    options = BuildOptions.None,
                };
                var report = BuildPipeline.BuildPlayer(options);
                var summary = report.summary;
                Debug.Log($"KHIYAR_BUILD result={summary.result} bytes={summary.totalSize} seconds={summary.totalTime.TotalSeconds:0.0} errors={summary.totalErrors}");
                if (summary.result != UnityEditor.Build.Reporting.BuildResult.Succeeded)
                {
                    Debug.LogError("KHIYAR_BUILD failed");
                    exitCode = 1;
                }
                else
                {
                    Debug.Log("KHIYAR_BUILD_OK " + LinuxOutput);
                }
            }
            catch (Exception e)
            {
                Debug.LogError("KHIYAR_BUILD exception: " + e);
                exitCode = 1;
            }
            if (Application.isBatchMode) EditorApplication.Exit(exitCode);
        }
    }
}
