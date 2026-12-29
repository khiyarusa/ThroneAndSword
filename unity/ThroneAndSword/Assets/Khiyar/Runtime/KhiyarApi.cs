// Throne and Sword — Unity client. Live link to the existing Rust game server
// (server/src/net.rs protocol): newline-delimited JSON over TCP — register /
// login -> token, intent -> response, sync -> SimSnapshot. The Unity client
// reuses the server's authoritative simulation instead of duplicating rules.

using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.IO;
using System.Net.Sockets;
using System.Text;
using System.Threading;
using UnityEngine;

namespace Khiyar
{
    public class KhiyarApi
    {
        TcpClient _client;
        NetworkStream _stream;
        Thread _reader;
        volatile bool _running;
        readonly ConcurrentQueue<Dictionary<string, object>> _inbox = new ConcurrentQueue<Dictionary<string, object>>();
        readonly object _sendLock = new object();
        readonly StringBuilder _line = new StringBuilder(4096);

        public bool Connected => _client != null && _client.Connected;
        public string Token { get; private set; } = "";
        public long PlayerId { get; private set; }
        public ulong Tick { get; private set; }
        public string StateHash { get; private set; } = "";

        public bool Connect(string host, int port, int timeoutMs = 2000)
        {
            try
            {
                _client = new TcpClient();
                var result = _client.BeginConnect(host, port, null, null);
                if (!result.AsyncWaitHandle.WaitOne(timeoutMs)) { Close(); return false; }
                _client.EndConnect(result);
                _client.NoDelay = true;
                _stream = _client.GetStream();
                _running = true;
                _reader = new Thread(ReadLoop) { IsBackground = true, Name = "KhiyarApiReader" };
                _reader.Start();
                return true;
            }
            catch (Exception e)
            {
                Debug.LogWarning("[Khiyar] server connect failed: " + e.Message);
                Close();
                return false;
            }
        }

        void ReadLoop()
        {
            var buffer = new byte[8192];
            try
            {
                while (_running && _stream != null)
                {
                    int read = _stream.Read(buffer, 0, buffer.Length);
                    if (read <= 0) break;
                    lock (_line)
                    {
                        _line.Append(Encoding.UTF8.GetString(buffer, 0, read));
                        int nl;
                        while ((nl = _line.ToString().IndexOf('\n')) >= 0)
                        {
                            string raw = _line.ToString(0, nl).Trim();
                            _line.Remove(0, nl + 1);
                            if (raw.Length == 0) continue;
                            var parsed = MiniJson.Parse(raw) as Dictionary<string, object>;
                            if (parsed != null) _inbox.Enqueue(parsed);
                        }
                    }
                }
            }
            catch (Exception)
            {
                // connection dropped — the HUD falls back to bundled data
            }
            _running = false;
        }

        public bool Send(Dictionary<string, object> message)
        {
            if (_stream == null) return false;
            try
            {
                byte[] bytes = Encoding.UTF8.GetBytes(MiniJson.Stringify(message) + "\n");
                lock (_sendLock) { _stream.Write(bytes, 0, bytes.Length); }
                return true;
            }
            catch (Exception)
            {
                return false;
            }
        }

        public bool TryReceive(out Dictionary<string, object> message)
        {
            return _inbox.TryDequeue(out message);
        }

        public void Close()
        {
            _running = false;
            try { _stream?.Close(); } catch (Exception) { }
            try { _client?.Close(); } catch (Exception) { }
            _stream = null;
            _client = null;
        }

        // ---- protocol helpers ----------------------------------------------
        static string RequestId()
        {
            return "unity_" + DateTimeOffset.UtcNow.ToUnixTimeMilliseconds() + "_" + Guid.NewGuid().ToString("N").Substring(0, 8);
        }

        public Dictionary<string, object> AuthMessage(string kind, string username, string password)
        {
            return new Dictionary<string, object> { { "type", kind }, { "username", username }, { "password", password } };
        }

        public Dictionary<string, object> IntentMessage(Dictionary<string, object> intent)
        {
            return new Dictionary<string, object>
            {
                { "type", "intent" }, { "token", Token }, { "protocol_version", 1 },
                { "request_id", RequestId() }, { "intent", intent },
            };
        }

        public Dictionary<string, object> SyncMessage()
        {
            return new Dictionary<string, object> { { "type", "sync" }, { "token", Token }, { "protocol_version", 1 } };
        }

        /// <summary>Apply an auth_ok reply; returns false and fills the error key on failure.</summary>
        public bool ApplyAuth(Dictionary<string, object> reply, out string errorKey)
        {
            errorKey = "";
            string type = MiniJson.Str(reply, "type");
            if (type == "auth_ok")
            {
                Token = MiniJson.Str(reply, "token");
                PlayerId = MiniJson.Long(reply, "player_id");
                return true;
            }
            var err = MiniJson.Obj(reply.ContainsKey("error") ? reply["error"] : null);
            errorKey = MiniJson.Str(err, KhiyarLocale.Rtl ? "fa" : "en", MiniJson.Str(err, "code", "failed"));
            return false;
        }

        public void ApplySync(Dictionary<string, object> reply)
        {
            var snap = MiniJson.Obj(reply.ContainsKey("snapshot") ? reply["snapshot"] : null);
            if (snap.Count == 0) return;
            Tick = (ulong)MiniJson.Long(snap, "tick");
            StateHash = MiniJson.Str(snap, "state_hash");
        }
    }
}
