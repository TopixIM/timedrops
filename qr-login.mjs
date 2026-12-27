import { renderSVG } from "uqr";

const MODAL_ID = "topix-qr-login-modal";
const STYLE_ID = "topix-qr-login-style";

function ensureStyles() {
  if (document.getElementById(STYLE_ID)) return;
  const style = document.createElement("style");
  style.id = STYLE_ID;
  style.textContent = `
    .qr-modal-backdrop {
      position: fixed;
      inset: 0;
      z-index: 9999;
      background: rgba(15, 32, 48, 0.56);
      backdrop-filter: blur(6px);
      -webkit-backdrop-filter: blur(6px);
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 16px;
    }
    .qr-modal-card {
      width: 100%;
      max-width: 360px;
      background: var(--md-surface-container-low, #ffffff);
      color: var(--md-on-surface, #142230);
      border: 1px solid var(--md-outline-variant, rgba(20, 56, 92, 0.12));
      border-radius: var(--radius-lg, 24px);
      box-shadow: 0 12px 36px rgba(15, 32, 48, 0.22);
      padding: 22px 20px;
      display: flex;
      flex-direction: column;
      align-items: center;
      gap: 14px;
      text-align: center;
    }
    .qr-modal-title {
      font-size: 17px;
      font-weight: 700;
      margin: 0;
    }
    .qr-modal-sub {
      font-size: 13px;
      color: var(--md-on-surface-variant, #4e6378);
      margin: 0;
      line-height: 1.5;
    }
    .qr-svg-box {
      width: 228px;
      height: 228px;
      padding: 10px;
      border-radius: 16px;
      background: #ffffff;
      border: 1px solid var(--md-outline-variant, rgba(20, 56, 92, 0.12));
      display: flex;
      align-items: center;
      justify-content: center;
      position: relative;
      overflow: hidden;
    }
    .qr-svg-box svg {
      width: 100%;
      height: 100%;
      display: block;
    }
    .qr-svg-expired {
      opacity: 0.22;
      filter: blur(2px);
    }
    .qr-expired-badge {
      position: absolute;
      inset: 0;
      display: flex;
      align-items: center;
      justify-content: center;
      font-size: 14px;
      font-weight: 700;
      color: var(--md-danger, #c62828);
      background: rgba(255, 255, 255, 0.65);
    }
    .qr-video-wrap {
      width: 100%;
      aspect-ratio: 1 / 1;
      max-width: 280px;
      border-radius: 16px;
      overflow: hidden;
      background: #0f1b26;
      position: relative;
      display: flex;
      align-items: center;
      justify-content: center;
    }
    .qr-video-wrap video {
      width: 100%;
      height: 100%;
      object-fit: cover;
      display: block;
    }
    .qr-scan-frame {
      position: absolute;
      width: 68%;
      height: 68%;
      border: 2px solid rgba(180, 245, 229, 0.9);
      border-radius: 14px;
      box-shadow: 0 0 0 9999px rgba(0, 0, 0, 0.28);
      pointer-events: none;
    }
    .qr-status {
      font-size: 13px;
      font-weight: 600;
      color: var(--md-primary, #2780cf);
      min-height: 20px;
    }
    .qr-status.error {
      color: var(--md-danger, #c62828);
    }
    .qr-modal-actions {
      display: flex;
      gap: 10px;
      width: 100%;
      justify-content: center;
      flex-wrap: wrap;
    }
    .qr-btn {
      padding: 9px 18px;
      border-radius: 999px;
      border: 1px solid var(--md-outline, rgba(20, 56, 92, 0.18));
      background: var(--md-surface-container, #e8f3fa);
      color: var(--md-on-surface, #142230);
      font-size: 13.5px;
      font-weight: 600;
      cursor: pointer;
    }
    .qr-btn-primary {
      background: var(--md-primary, #2780cf);
      border-color: transparent;
      color: #ffffff;
    }
    .qr-btn:disabled {
      opacity: 0.55;
      cursor: not-allowed;
    }
    .qr-toast {
      position: fixed;
      top: 18px;
      left: 50%;
      transform: translateX(-50%);
      z-index: 10000;
      background: #142230;
      color: #ffffff;
      padding: 10px 18px;
      border-radius: 999px;
      font-size: 13.5px;
      font-weight: 600;
      box-shadow: 0 6px 20px rgba(15, 32, 48, 0.24);
    }
  `;
  document.head.appendChild(style);
}

function showToast(message, durationMs = 3600) {
  ensureStyles();
  const el = document.createElement("div");
  el.className = "qr-toast";
  el.textContent = message;
  document.body.appendChild(el);
  window.setTimeout(() => {
    el.remove();
  }, durationMs);
}

function closeExistingModal() {
  const prev = document.getElementById(MODAL_ID);
  if (prev && typeof prev.__cleanup === "function") {
    prev.__cleanup();
  }
  if (prev) prev.remove();
}

async function exchangeQrToken(token) {
  const resp = await fetch("/api/auth/qr-exchange", {
    method: "POST",
    credentials: "same-origin",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ token }),
  });
  let data = null;
  try {
    data = await resp.json();
  } catch {
    data = null;
  }
  if (!resp.ok || !data?.ok) {
    const msg = data?.error || data?.message || "二维码无效或已过期，请刷新后重试";
    throw new Error(msg);
  }
  return data;
}

function extractQrToken(rawValue) {
  const text = String(rawValue || "").trim();
  if (!text) return null;
  try {
    const parsed = new URL(text);
    const param = parsed.searchParams.get("qr_login");
    if (param && param.trim()) return param.trim();
  } catch {
    // Not a full URL; check if it's a raw <nonce>.<ciphertext> token
  }
  if (/^[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$/.test(text)) {
    return text;
  }
  return null;
}

export async function consumeQrLoginFromUrl() {
  try {
    const url = new URL(window.location.href);
    const token = url.searchParams.get("qr_login");
    if (!token || !token.trim()) return false;

    url.searchParams.delete("qr_login");
    const cleanUrl = url.pathname + (url.search ? url.search : "") + (url.hash ? url.hash : "");
    window.history.replaceState(null, "", cleanUrl);

    await exchangeQrToken(token.trim());
    return true;
  } catch (err) {
    console.error("[qr-login] exchange failed:", err);
    showToast(err instanceof Error ? err.message : "扫码登录失败，请刷新二维码重试");
    return false;
  }
}

async function openShowQrLoginModal() {
  ensureStyles();
  closeExistingModal();

  const backdrop = document.createElement("div");
  backdrop.id = MODAL_ID;
  backdrop.className = "qr-modal-backdrop";

  const card = document.createElement("div");
  card.className = "qr-modal-card";
  card.innerHTML = `
    <h3 class="qr-modal-title">手机扫码登录</h3>
    <p class="qr-modal-sub">使用手机浏览器内“扫码登录”或系统相机扫描下方二维码，即可同步当前账号登录。</p>
    <div class="qr-svg-box" data-role="qr-box">正在生成二维码...</div>
    <div class="qr-status" data-role="status">加载中...</div>
    <div class="qr-modal-actions">
      <button type="button" class="qr-btn qr-btn-primary" data-role="refresh">刷新二维码</button>
      <button type="button" class="qr-btn" data-role="close">关闭</button>
    </div>
  `;
  backdrop.appendChild(card);
  document.body.appendChild(backdrop);

  const qrBox = card.querySelector('[data-role="qr-box"]');
  const statusEl = card.querySelector('[data-role="status"]');
  const refreshBtn = card.querySelector('[data-role="refresh"]');
  const closeBtn = card.querySelector('[data-role="close"]');

  let timerId = null;
  let closed = false;

  const stopTimer = () => {
    if (timerId !== null) {
      window.clearInterval(timerId);
      timerId = null;
    }
  };

  const onKeyDown = (ev) => {
    if (ev.key === "Escape") closeModal();
  };

  const closeModal = () => {
    if (closed) return;
    closed = true;
    stopTimer();
    window.removeEventListener("keydown", onKeyDown);
    backdrop.remove();
  };

  backdrop.__cleanup = closeModal;
  window.addEventListener("keydown", onKeyDown);
  backdrop.addEventListener("click", (ev) => {
    if (ev.target === backdrop) closeModal();
  });
  closeBtn.addEventListener("click", closeModal);

  const loadQrCode = async () => {
    stopTimer();
    refreshBtn.disabled = true;
    statusEl.className = "qr-status";
    statusEl.textContent = "正在生成登录二维码...";
    qrBox.textContent = "生成中...";

    try {
      const resp = await fetch("/api/auth/qr-token", {
        method: "POST",
        credentials: "same-origin",
      });
      const data = await resp.json().catch(() => null);
      if (closed) return;
      if (!resp.ok || !data?.ok || !data?.token) {
        throw new Error(data?.error || data?.message || "获取登录二维码失败");
      }

      const loginUrl = `${window.location.origin}${window.location.pathname}?qr_login=${encodeURIComponent(data.token)}`;
      const svg = renderSVG(loginUrl, { border: 2 });
      qrBox.innerHTML = svg;

      const ttlSec = typeof data.expires_in === "number" && data.expires_in > 0 ? Math.floor(data.expires_in) : 120;
      const expireAt = Date.now() + ttlSec * 1000;

      const updateCountdown = () => {
        if (closed) return;
        const left = Math.max(0, Math.ceil((expireAt - Date.now()) / 1000));
        if (left <= 0) {
          stopTimer();
          const svgEl = qrBox.querySelector("svg");
          if (svgEl) svgEl.classList.add("qr-svg-expired");
          if (!qrBox.querySelector(".qr-expired-badge")) {
            const badge = document.createElement("div");
            badge.className = "qr-expired-badge";
            badge.textContent = "二维码已过期";
            qrBox.appendChild(badge);
          }
          statusEl.className = "qr-status error";
          statusEl.textContent = "二维码已过期，请点击刷新";
        } else {
          statusEl.className = "qr-status";
          statusEl.textContent = `有效期剩余 ${left} 秒`;
        }
      };

      updateCountdown();
      timerId = window.setInterval(updateCountdown, 1000);
    } catch (err) {
      if (closed) return;
      qrBox.textContent = "生成失败";
      statusEl.className = "qr-status error";
      statusEl.textContent = err instanceof Error ? err.message : "获取二维码失败";
    } finally {
      if (!closed) refreshBtn.disabled = false;
    }
  };

  refreshBtn.addEventListener("click", loadQrCode);
  await loadQrCode();
}

async function openScanQrLoginModal() {
  ensureStyles();
  closeExistingModal();

  const backdrop = document.createElement("div");
  backdrop.id = MODAL_ID;
  backdrop.className = "qr-modal-backdrop";

  const card = document.createElement("div");
  card.className = "qr-modal-card";
  card.innerHTML = `
    <h3 class="qr-modal-title">扫码登录</h3>
    <p class="qr-modal-sub" data-role="sub">请将手机后置摄像头对准电脑端“手机扫码登录”二维码。</p>
    <div class="qr-video-wrap" data-role="video-wrap" style="display:none;">
      <video playsinline autoplay muted data-role="video"></video>
      <div class="qr-scan-frame"></div>
    </div>
    <div class="qr-status" data-role="status">正在检查相机扫码能力...</div>
    <div class="qr-modal-actions">
      <button type="button" class="qr-btn" data-role="close">关闭</button>
    </div>
  `;
  backdrop.appendChild(card);
  document.body.appendChild(backdrop);

  const subEl = card.querySelector('[data-role="sub"]');
  const videoWrap = card.querySelector('[data-role="video-wrap"]');
  const videoEl = card.querySelector('[data-role="video"]');
  const statusEl = card.querySelector('[data-role="status"]');
  const closeBtn = card.querySelector('[data-role="close"]');

  let stream = null;
  let rafId = null;
  let closed = false;
  let exchanging = false;

  const stopCamera = () => {
    if (rafId !== null) {
      window.cancelAnimationFrame(rafId);
      rafId = null;
    }
    if (stream) {
      for (const track of stream.getTracks()) {
        track.stop();
      }
      stream = null;
    }
  };

  const onKeyDown = (ev) => {
    if (ev.key === "Escape") closeModal();
  };

  const closeModal = () => {
    if (closed) return;
    closed = true;
    stopCamera();
    window.removeEventListener("keydown", onKeyDown);
    backdrop.remove();
  };

  backdrop.__cleanup = closeModal;
  window.addEventListener("keydown", onKeyDown);
  backdrop.addEventListener("click", (ev) => {
    if (ev.target === backdrop) closeModal();
  });
  closeBtn.addEventListener("click", closeModal);

  const hasDetector = typeof window.BarcodeDetector === "function";
  const hasMedia = Boolean(navigator.mediaDevices && typeof navigator.mediaDevices.getUserMedia === "function");

  if (!hasDetector || !hasMedia) {
    subEl.textContent = "当前浏览器不支持网页内直接扫码（如 iOS Safari 或非 HTTPS 环境）。请直接使用手机系统相机扫描电脑端二维码，打开链接即可自动完成登录。";
    statusEl.className = "qr-status";
    statusEl.textContent = "提示：系统相机扫码支持自动跳转登录";
    return;
  }

  let detector;
  try {
    detector = new window.BarcodeDetector({ formats: ["qr_code"] });
  } catch {
    subEl.textContent = "当前浏览器暂不支持 QR 码识别。请直接使用手机系统相机扫描电脑端二维码，打开链接即可自动完成登录。";
    statusEl.className = "qr-status";
    statusEl.textContent = "提示：系统相机扫码支持自动跳转登录";
    return;
  }

  try {
    statusEl.textContent = "正在打开后置摄像头...";
    stream = await navigator.mediaDevices.getUserMedia({
      video: { facingMode: { ideal: "environment" } },
      audio: false,
    });
    if (closed) {
      stopCamera();
      return;
    }
    videoEl.srcObject = stream;
    videoWrap.style.display = "flex";
    await videoEl.play();
    statusEl.textContent = "正在识别二维码...";

    const scanLoop = async () => {
      if (closed || exchanging) return;
      if (videoEl.readyState >= 2) {
        try {
          const codes = await detector.detect(videoEl);
          for (const code of codes) {
            const token = extractQrToken(code.rawValue);
            if (token) {
              exchanging = true;
              stopCamera();
              statusEl.className = "qr-status";
              statusEl.textContent = "识别成功，正在登录...";
              try {
                await exchangeQrToken(token);
                statusEl.textContent = "登录成功，正在进入...";
                window.location.reload();
              } catch (err) {
                exchanging = false;
                statusEl.className = "qr-status error";
                statusEl.textContent = err instanceof Error ? err.message : "二维码无效或已过期";
              }
              return;
            }
          }
        } catch {
          // Ignore transient frame decode errors
        }
      }
      if (!closed && !exchanging) {
        rafId = window.requestAnimationFrame(scanLoop);
      }
    };

    rafId = window.requestAnimationFrame(scanLoop);
  } catch (err) {
    stopCamera();
    statusEl.className = "qr-status error";
    statusEl.textContent = "无法访问摄像头，请检查相机权限，或直接使用手机系统相机扫码打开链接登录。";
    console.warn("[qr-login] camera open failed:", err);
  }
}

export function installQrLoginHelpers() {
  window.__topixShowQrLogin = () => {
    void openShowQrLoginModal();
  };
  window.__topixScanQrLogin = () => {
    void openScanQrLoginModal();
  };
}
