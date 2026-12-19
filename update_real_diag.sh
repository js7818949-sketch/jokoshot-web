#!/bin/sh
TARGET="$HOME/jokoshot-web/index.html"
[ -f "$TARGET" ] || { echo "index.html tidak ditemukan"; exit 1; }

python3 - "$TARGET" <<'PY'
import sys, re

path = sys.argv[1]
with open(path, "r", encoding="utf-8", errors="ignore") as f:
    html = f.read()

start_marker = "/* Cek Jaringan & Spektrum Lampu LED Bergerak Nyata */"
end_marker = "/* Modal Verifikasi & Chat */"

s_idx = html.find(start_marker)
e_idx = html.find(end_marker)
if s_idx == -1 or e_idx == -1:
    print("Penanda blok diagnostik tidak ditemukan.")
    sys.exit(1)

new_block = """/* Cek Jaringan & Spektrum Lampu LED Bergerak Nyata */
      const specTracks = {
        conn: document.getElementById("trackConnType"),
        speed: document.getElementById("trackSpeed"),
        dns: document.getElementById("trackDns"),
        loc: document.getElementById("trackLoc"),
        sys: document.getElementById("trackSys")
      };
      const specState = {
        conn: { pct: 50, lvl: "warn" },
        speed: { pct: 25, lvl: "warn" },
        dns: { pct: 70, lvl: "ok" },
        loc: { pct: 50, lvl: "warn" },
        sys: { pct: 75, lvl: "ok" }
      };
      const ledBank = {};
      Object.keys(specTracks).forEach(function(k) {
        const tr = specTracks[k];
        if (!tr) return;
        tr.innerHTML = "";
        const segs = [];
        for (let i = 0; i < 24; i++) {
          const sp = document.createElement("span");
          sp.className = "led-seg ok";
          tr.appendChild(sp);
          segs.push(sp);
        }
        ledBank[k] = segs;
      });

      function setSpec(key, pct, lvl) {
        if (!specState[key]) return;
        specState[key].pct = Math.max(8, Math.min(100, Number(pct) || 15));
        specState[key].lvl = lvl || "warn";
      }

      function tickLed(now) {
        const t = now * 0.0068;
        Object.keys(ledBank).forEach(function(k, idx) {
          const st = specState[k];
          const segs = ledBank[k];
          const litCount = Math.max(2, Math.round((st.pct / 100) * segs.length));
          for (let i = 0; i < segs.length; i++) {
            const wave = Math.sin(t + i * 0.55 + idx * 1.3);
            const pulse = 0.5 + 0.5 * Math.abs(Math.cos(t * 1.45 - i * 0.35 + idx));
            const lit = i < litCount;
            const h = lit ? Math.max(22, Math.min(100, Math.round((35 + pulse * 65) * (0.75 + 0.25 * wave)))) : 16;
            const el = segs[i];
            el.style.height = h + "%";
            el.className = "led-seg " + (lit ? st.lvl : "dim");
          }
        });
        requestAnimationFrame(tickLed);
      }
      requestAnimationFrame(tickLed);

      async function scanDeviceInfo() {
        const nav = navigator || {};
        const scr = window.screen || {};
        let tz = "Tidak terdeteksi";
        try { tz = Intl.DateTimeFormat().resolvedOptions().timeZone || tz; } catch (_) {}
        const cores = nav.hardwareConcurrency ? (nav.hardwareConcurrency + " Core") : "Tidak diekspos browser";
        const mem = nav.deviceMemory ? (nav.deviceMemory + " GB") : "Tidak diekspos browser";
        const scrRes = (scr.width && scr.height) ? (scr.width + "x" + scr.height) : "N/A";
        const vpRes = window.innerWidth + "x" + window.innerHeight;
        const dpr = window.devicePixelRatio || 1;
        const touchPts = (typeof nav.maxTouchPoints === "number") ? nav.maxTouchPoints : 0;
        const lang = nav.language || "-";

        let osLabel = nav.platform || "Perangkat";
        let modelInfo = "";
        if (nav.userAgentData && typeof nav.userAgentData.getHighEntropyValues === "function") {
          try {
            const hi = await nav.userAgentData.getHighEntropyValues(["platform", "platformVersion", "model", "architecture"]);
            if (hi.platform) osLabel = hi.platform + (hi.platformVersion ? (" " + hi.platformVersion) : "");
            if (hi.model) modelInfo = " • Model: " + hi.model;
            if (hi.architecture) modelInfo += " (" + hi.architecture + ")";
          } catch (_) {}
        }

        let batText = "Baterai: N/A";
        let batPct = 75;
        let batLvl = "ok";
        if (typeof nav.getBattery === "function") {
          try {
            const bat = await nav.getBattery();
            batPct = Math.round((bat.level || 0) * 100);
            batText = "Baterai: " + batPct + "%" + (bat.charging ? " (Mengisi Daya)" : " (Baterai)");
            batLvl = batPct <= 20 ? "bad" : (batPct <= 45 ? "warn" : "ok");
          } catch (_) {}
        }

        document.getElementById("valSys").textContent = osLabel + " • " + cores;
        document.getElementById("descSys").textContent =
          batText + " | RAM: " + mem + " | Layar: " + scrRes + " (VP " + vpRes + " @" + dpr + "x)" +
          " | Sentuh: " + touchPts + " | Bahasa: " + lang + " | Zona: " + tz + modelInfo;
        setSpec("sys", batPct, batLvl);
      }

      function scanLocationInfo(forceGps) {
        let tz = "Tidak terdeteksi";
        try { tz = Intl.DateTimeFormat().resolvedOptions().timeZone || tz; } catch (_) {}
        const locStr = (navigator.languages && navigator.languages.length) ? navigator.languages.join(", ") : (navigator.language || "-");
        document.getElementById("valLoc").textContent = tz;
        document.getElementById("descLoc").textContent =
          "Zona Waktu: " + tz + " • Locale: " + locStr +
          (forceGps ? " • Meminta koordinat GPS..." : " • Ketuk Ambil Lokasi GPS untuk koordinat asli perangkat");
        setSpec("loc", 50, "warn");

        if (!navigator.geolocation) {
          document.getElementById("valLoc").textContent = "Geolocation N/A";
          document.getElementById("descLoc").textContent = "Browser tidak mendukung Geolocation API • Zona: " + tz;
          setSpec("loc", 20, "bad");
          return;
        }

        if (forceGps) {
          navigator.geolocation.getCurrentPosition(function(pos) {
            const lat = pos.coords.latitude.toFixed(6);
            const lon = pos.coords.longitude.toFixed(6);
            const acc = Math.round(pos.coords.accuracy || 0);
            const alt = (typeof pos.coords.altitude === "number" && pos.coords.altitude !== null) ? (" • Alt: " + Math.round(pos.coords.altitude) + " m") : "";
            const spd = (typeof pos.coords.speed === "number" && pos.coords.speed !== null) ? (" • Spd: " + (pos.coords.speed * 3.6).toFixed(1) + " km/j") : "";
            document.getElementById("valLoc").textContent = lat + ", " + lon;
            document.getElementById("descLoc").textContent = "Akurasi ±" + acc + " m" + alt + spd + " • Zona: " + tz;
            const lvl = acc <= 50 ? "ok" : (acc <= 300 ? "warn" : "bad");
            setSpec("loc", acc <= 50 ? 95 : (acc <= 300 ? 65 : 30), lvl);
          }, function(err) {
            const reason = (err && err.code === 1) ? "Izin lokasi ditolak di browser/setelan" : ((err && err.message) ? err.message : "Lokasi tidak tersedia");
            document.getElementById("valLoc").textContent = "GPS Belum Aktif";
            document.getElementById("descLoc").textContent = reason + " • Zona: " + tz;
            setSpec("loc", 22, "bad");
          }, { enableHighAccuracy: true, timeout: 10000, maximumAge: 0 });
        }
      }

      async function runFullDiag() {
        await scanDeviceInfo();
        scanLocationInfo(false);

        const conn = navigator.connection || navigator.mozConnection || navigator.webkitConnection || {};
        const online = Boolean(navigator.onLine);
        const rawType = conn.type ? String(conn.type).toUpperCase() : "";
        const effType = conn.effectiveType ? String(conn.effectiveType).toUpperCase() : "";
        const dlMbps = (typeof conn.downlink === "number" && conn.downlink > 0) ? Number(conn.downlink) : null;
        const rttMs = (typeof conn.rtt === "number" && conn.rtt > 0) ? Number(conn.rtt) : null;
        const saveData = Boolean(conn.saveData);

        if (!online) {
          document.getElementById("netBadge").textContent = "OFFLINE / DROP";
          document.getElementById("valConnType").textContent = "TERPUTUS (OFFLINE)";
          document.getElementById("descConnType").textContent = "Perangkat sedang offline atau koneksi terputus.";
          setSpec("conn", 12, "bad");
          document.getElementById("valSpeed").textContent = "0.00 Mbps";
          document.getElementById("descSpeed").textContent = "Tidak dapat melakukan uji transfer data saat offline.";
          setSpec("speed", 10, "bad");
          document.getElementById("valDns").textContent = "Gagal";
          document.getElementById("descDns").textContent = "DNS & server tidak terjangkau saat offline.";
          setSpec("dns", 10, "bad");
          return;
        }

        const modeLabel = rawType || effType || "ONLINE (API TERBATAS)";
        let sigLvl = "ok", sigPct = 80;
        if (effType === "SLOW-2G" || effType === "2G" || (dlMbps !== null && dlMbps < 0.7) || (rttMs !== null && rttMs > 900)) {
          sigLvl = "bad"; sigPct = 24;
        } else if (effType === "3G" || (dlMbps !== null && dlMbps < 3) || (rttMs !== null && rttMs > 350)) {
          sigLvl = "warn"; sigPct = 54;
        }

        const extraNet = [
          effType ? ("Kelas: " + effType) : null,
          dlMbps !== null ? ("Est. DL: " + dlMbps + " Mbps") : null,
          rttMs !== null ? ("Net RTT: " + rttMs + " ms") : null,
          saveData ? "Data Saver: ON" : null
        ].filter(Boolean);

        document.getElementById("valConnType").textContent = modeLabel + (dlMbps !== null ? (" • " + dlMbps + " Mbps") : "");
        document.getElementById("descConnType").textContent =
          (extraNet.length ? (extraNet.join(" | ") + " | ") : "Atribut detail jaringan dibatasi browser | ") +
          "Protokol: " + location.protocol;
        setSpec("conn", sigPct, sigLvl);

        /* Tes Kecepatan & Ping Real-Time */
        const p0 = performance.now();
        let pingMs = null;
        try {
          await fetch(location.origin + "/?_ping=" + Date.now(), { method: "HEAD", cache: "no-store" });
          pingMs = Math.max(1, Math.round(performance.now() - p0));
        } catch (_) {
          try {
            await fetch(location.origin + "/?_ping=" + Date.now(), { mode: "no-cors", cache: "no-store" });
            pingMs = Math.max(1, Math.round(performance.now() - p0));
          } catch (__) {}
        }

        const t0 = performance.now();
        let dlText = "Gagal", dlDesc = "Uji unduh gagal.", spdLvl = "bad", spdPct = 15, measuredMbps = 0;
        try {
          const resp = await fetch("https://earthquake.usgs.gov/earthquakes/feed/v1.0/summary/all_hour.geojson?_=" + Date.now(), { cache: "no-store" });
          const buf = await resp.arrayBuffer();
          const elapsed = Math.max(1, Math.round(performance.now() - t0));
          const kb = (buf.byteLength / 1024).toFixed(1);
          measuredMbps = ((buf.byteLength * 8) / (elapsed / 1000)) / 1000000;
          dlText = measuredMbps.toFixed(2) + " Mbps";
          dlDesc = "Unduh " + kb + " KB dalam " + elapsed + " ms" + (pingMs !== null ? (" • Ping: " + pingMs + " ms") : "");
          if (measuredMbps < 0.5 || (pingMs !== null && pingMs > 1200)) {
            spdLvl = "bad"; spdPct = 24;
          } else if (measuredMbps < 3.0 || (pingMs !== null && pingMs > 450)) {
            spdLvl = "warn"; spdPct = 56;
          } else {
            spdLvl = "ok"; spdPct = 88;
          }
        } catch (_) {
          if (pingMs !== null) {
            dlText = "Ping " + pingMs + " ms";
            dlDesc = "Uji transfer eksternal diblokir/timeout; ping lokal " + pingMs + " ms.";
            spdLvl = pingMs > 1000 ? "bad" : (pingMs > 350 ? "warn" : "ok");
            spdPct = pingMs > 1000 ? 25 : (pingMs > 350 ? 55 : 82);
          } else {
            dlDesc = "Koneksi terputus atau timeout saat uji kecepatan.";
          }
        }
        document.getElementById("valSpeed").textContent = dlText;
        document.getElementById("descSpeed").textContent = dlDesc;
        setSpec("speed", spdPct, spdLvl);

        /* Tes DNS & Server */
        const d0 = performance.now();
        let dnsMs = 0, dnsOk = false, resolvedIp = "";
        try {
          const dr = await fetch("https://cloudflare-dns.com/dns-query?name=jokoshot.my.id&type=A", {
            headers: { accept: "application/dns-json" },
            cache: "no-store"
          });
          dnsMs = Math.max(1, Math.round(performance.now() - d0));
          if (dr.ok) {
            dnsOk = true;
            const dj = await dr.json();
            if (Array.isArray(dj.Answer) && dj.Answer.length) {
              resolvedIp = dj.Answer.map(function(a) { return a.data; }).filter(Boolean).slice(0, 2).join(", ");
            }
          }
        } catch (_) {
          dnsMs = Math.max(1, Math.round(performance.now() - d0));
        }
        const dnsLvl = !dnsOk ? "warn" : (dnsMs > 700 ? "bad" : (dnsMs > 250 ? "warn" : "ok"));
        const dnsPct = !dnsOk ? 40 : (dnsMs > 700 ? 25 : (dnsMs > 250 ? 60 : 90));
        document.getElementById("valDns").textContent = dnsOk ? ("DoH OK • " + dnsMs + " ms") : "Terbatas • " + dnsMs + " ms";
        document.getElementById("descDns").textContent =
          "Host: " + location.hostname + (resolvedIp ? (" (" + resolvedIp + ")") : "") + " • Waktu Respon: " + dnsMs + " ms";
        setSpec("dns", dnsPct, dnsLvl);

        const anyBad = (sigLvl === "bad" || spdLvl === "bad" || dnsLvl === "bad");
        const anyWarn = (sigLvl === "warn" || spdLvl === "warn" || dnsLvl === "warn");
        document.getElementById("netBadge").textContent = anyBad ? "SINYAL RENDAH" : (anyWarn ? "STABIL / SEDANG" : "OPTIMAL");
      }

      document.getElementById("runNetBtn").addEventListener("click", runFullDiag);
      document.getElementById("reqLocBtn").addEventListener("click", function() { scanLocationInfo(true); });
      window.addEventListener("online", runFullDiag);
      window.addEventListener("offline", runFullDiag);
      runFullDiag();

      """

html = html[:s_idx] + new_block + html[e_idx:]
with open(path, "w", encoding="utf-8") as f:
    f.write(html)
print("OK: Blok diagnostik diperbarui dengan data nyata.")
PY

surge . jokoshot.my.id
