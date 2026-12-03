// GymFlow Web Bridge: Google Identity Services (OAuth 2.0), Audio Chime, Vibrate & Exports
window.gymflowBridge = {
  /**
   * Requests an OAuth 2.0 access token from Google Identity Services
   * using the minimal `drive.file` scope (only files/folders created by GymFlow).
   */
  requestGoogleToken: function (clientId, scope, promptMode) {
    return new Promise(function (resolve, reject) {
      if (!clientId || !clientId.trim()) {
        reject("Falta configurar el Client ID de Google OAuth.");
        return;
      }
      if (
        typeof google === "undefined" ||
        !google.accounts ||
        !google.accounts.oauth2
      ) {
        reject(
          "No se pudo cargar Google Identity Services. Verifica tu conexión a internet."
        );
        return;
      }
      try {
        const tokenClient = google.accounts.oauth2.initTokenClient({
          client_id: clientId.trim(),
          scope: scope || "https://www.googleapis.com/auth/drive.file",
          callback: function (response) {
            if (response && response.access_token) {
              resolve(
                JSON.stringify({
                  accessToken: response.access_token,
                  expiresIn: response.expires_in || 3500,
                })
              );
            } else {
              reject(
                (response && response.error_description) ||
                  (response && response.error) ||
                  "Autorización cancelada."
              );
            }
          },
          error_callback: function (err) {
            reject(
              (err && err.message) ||
                (err && err.type) ||
                "No se pudo abrir la ventana de Google."
            );
          },
        });
        tokenClient.requestAccessToken({ prompt: promptMode || "" });
      } catch (e) {
        reject(String(e));
      }
    });
  },

  revokeGoogleToken: function (accessToken) {
    return new Promise(function (resolve) {
      try {
        if (
          accessToken &&
          typeof google !== "undefined" &&
          google.accounts &&
          google.accounts.oauth2
        ) {
          google.accounts.oauth2.revoke(accessToken, function () {
            resolve("ok");
          });
          return;
        }
      } catch (_) {}
      resolve("ok");
    });
  },

  /**
   * Plays a crisp double chime when the rest timer finishes (no external audio assets needed).
   */
  playRestFinishedChime: function () {
    try {
      const AudioCtx = window.AudioContext || window.webkitAudioContext;
      if (AudioCtx) {
        const ctx = new AudioCtx();
        const now = ctx.currentTime;
        const notes = [880, 1174.66];
        notes.forEach(function (freq, idx) {
          const osc = ctx.createOscillator();
          const gain = ctx.createGain();
          osc.type = "sine";
          osc.frequency.setValueAtTime(freq, now + idx * 0.16);
          gain.gain.setValueAtTime(0.001, now + idx * 0.16);
          gain.gain.exponentialRampToValueAtTime(0.22, now + idx * 0.16 + 0.02);
          gain.gain.exponentialRampToValueAtTime(0.001, now + idx * 0.16 + 0.28);
          osc.connect(gain);
          gain.connect(ctx.destination);
          osc.start(now + idx * 0.16);
          osc.stop(now + idx * 0.16 + 0.3);
        });
      }
    } catch (_) {}
    try {
      if (navigator && navigator.vibrate) {
        navigator.vibrate([160, 80, 220]);
      }
    } catch (_) {}
  },

  vibrateShort: function () {
    try {
      if (navigator && navigator.vibrate) {
        navigator.vibrate(25);
      }
    } catch (_) {}
  },

  openUrl: function (url) {
    try {
      window.open(url, "_blank", "noopener,noreferrer");
    } catch (_) {}
  },

  downloadTextFile: function (filename, content, mimeType) {
    try {
      const blob = new Blob([content], {
        type: mimeType || "text/plain;charset=utf-8",
      });
      const url = URL.createObjectURL(blob);
      const a = document.createElement("a");
      a.href = url;
      a.download = filename;
      document.body.appendChild(a);
      a.click();
      document.body.removeChild(a);
      setTimeout(function () {
        URL.revokeObjectURL(url);
      }, 1000);
    } catch (_) {}
  },
};
