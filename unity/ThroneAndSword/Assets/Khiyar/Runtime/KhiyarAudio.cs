// Throne and Sword — Unity client. Music and UI sound: plays the project's
// original generated WAVs (city / map / menu themes + interface sounds).

using UnityEngine;

namespace Khiyar
{
    public static class KhiyarAudio
    {
        static AudioSource _music;
        static AudioSource _sfx;
        static string _currentTrack = "";
        public static bool MusicEnabled = true;

        public static void Ensure(GameObject host)
        {
            if (_music != null && _sfx != null) return;
            _music = host.AddComponent<AudioSource>();
            _music.loop = true;
            _music.playOnAwake = false;
            _music.spatialBlend = 0f;
            _music.volume = 0.45f;
            _music.priority = 0;
            _sfx = host.AddComponent<AudioSource>();
            _sfx.loop = false;
            _sfx.playOnAwake = false;
            _sfx.spatialBlend = 0f;
            _sfx.volume = 0.6f;
            _sfx.priority = 32;
        }

        public static void PlayMusic(string clipName)
        {
            if (_music == null || !MusicEnabled) return;
            if (_currentTrack == clipName && _music.isPlaying) return;
            var clip = Resources.Load<AudioClip>("audio/" + clipName);
            if (clip == null) return;
            _currentTrack = clipName;
            _music.clip = clip;
            _music.Play();
        }

        public static void Play(string clipName, float volume = 0.6f)
        {
            if (_sfx == null) return;
            var clip = Resources.Load<AudioClip>("audio/" + clipName);
            if (clip == null) return;
            _sfx.PlayOneShot(clip, volume);
        }

        public static void StopMusic()
        {
            if (_music != null) _music.Stop();
            _currentTrack = "";
        }

        public static void ToggleMusic()
        {
            MusicEnabled = !MusicEnabled;
            if (!MusicEnabled) StopMusic();
            else _currentTrack = "";
        }
    }
}
