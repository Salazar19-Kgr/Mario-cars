"use strict";
const still = matchMedia("(prefers-reduced-motion: reduce)").matches;
const $ = (s) => document.querySelector(s);

/* Descarga según el dispositivo: solo se ofrece el archivo que le sirve. */
const RELEASE = "https://github.com/Salazar19-Kgr/Mario-cars/releases/download/prueba/";
const ua = navigator.userAgent;
const target = /Android/i.test(ua) ? ["Android", "KrytonKartRacing.apk", "Descargar para Android"]
  : /Windows NT/i.test(ua) ? ["Windows", "KrytonKartRacing-Setup.exe", "Descargar para Windows"] : null;
if (target) {
  $("#device").textContent = "Estás en " + target[0] + ".";
  Object.assign($("#dl"), { href: RELEASE + target[1], textContent: target[2], hidden: false });
} else {
  $("#device").textContent = "El juego solo está disponible para Windows y Android. Abre esta página desde uno de ellos.";
}

/* Vídeo: sonido a petición y pausa fuera de pantalla. */
const video = $("#trailer"), sound = $("#sound");
sound.addEventListener("click", () => {
  video.muted = !video.muted;
  sound.textContent = video.muted ? "Activar sonido" : "Silenciar";
  video.play().catch(() => {});
});
if (still) { video.removeAttribute("autoplay"); video.pause(); video.controls = true; }
else new IntersectionObserver(([e]) => e.isIntersecting ? video.play().catch(() => {}) : video.pause()).observe(video);

/* Reflejo del cristal líquido siguiendo el dedo o el ratón. */
document.querySelectorAll(".glass").forEach((el) => el.addEventListener("pointermove", (e) => {
  const r = el.getBoundingClientRect();
  el.style.setProperty("--x", e.clientX - r.left + "px");
  el.style.setProperty("--y", e.clientY - r.top + "px");
}));
document.querySelectorAll(".pilot").forEach((card) => card.addEventListener("click", () =>
  card.setAttribute("aria-expanded", card.getAttribute("aria-expanded") !== "true")));

/* Entorno animado en canvas: cambia con el circuito y acelera al hacer scroll. */
const ENV = {
  neon:    { sky: ["#05061a", "#2a1060"], line: "#22e6ff", dot: "#a855ff", shape: "city",  fall: 0 },
  fuego:   { sky: ["#1a0503", "#8a2a08"], line: "#ffb020", dot: "#ff6a2e", shape: "dunes", fall: -1 },
  hielo:   { sky: ["#03122a", "#2a6a9a"], line: "#bdf3ff", dot: "#ffffff", shape: "peaks", fall: 1 },
  cristal: { sky: ["#03150f", "#2b1450"], line: "#42ffc0", dot: "#d36bff", shape: "gems",  fall: -0.3 },
  espacio: { sky: ["#010108", "#14104a"], line: "#fff27a", dot: "#ffffff", shape: "none",  fall: 0 },
};
const canvas = $("#env"), ctx = canvas.getContext("2d");
let W, H, dots = [], env = ENV.neon, dist = 0, boost = 0, last = 0, flash = 0;
const rand = (i) => { const v = Math.sin(i * 91.7) * 43758.5; return v - Math.floor(v); };

function resize() {
  const scale = Math.min(devicePixelRatio || 1, 1.5);
  W = innerWidth; H = canvas.clientHeight || innerHeight;
  canvas.width = W * scale; canvas.height = H * scale;
  ctx.setTransform(scale, 0, 0, scale, 0, 0);
  dots = Array.from({ length: W < 700 ? 55 : 120 }, (_, i) => ({ x: rand(i), y: rand(i + 400), s: 1 + rand(i + 800) * 2.5 }));
  draw(0);
}

function draw(dt) {
  const hz = H * 0.6;
  const g = ctx.createLinearGradient(0, 0, 0, hz);
  g.addColorStop(0, env.sky[0]); g.addColorStop(1, env.sky[1]);
  ctx.fillStyle = g; ctx.fillRect(0, 0, W, H);
  ctx.fillStyle = env.dot;
  for (const d of dots) {
    d.y = (d.y + env.fall * dt * 0.05 * d.s + 1) % 1;
    const x = (d.x * W + (env.fall ? Math.sin(dist + d.x * 20) * 8 : -dist * d.s * 8)) % W;
    ctx.globalAlpha = 0.25 + d.s / 6;
    ctx.fillRect((x + W) % W, d.y * (env.shape === "none" ? H : hz), d.s, d.s);
  }
  ctx.globalAlpha = 1;
  if (env.shape !== "none") {
    ctx.fillStyle = "#04050ecc"; ctx.strokeStyle = env.line;
    const n = 14, step = W / n + 14;
    for (let i = 0; i <= n; i++) {
      const x = ((i * step - dist * 14) % (step * (n + 1)) + step * (n + 1)) % (step * (n + 1)) - step;
      const h = 30 + rand(i + 7) * H * 0.2;
      ctx.beginPath(); ctx.moveTo(x, hz);
      if (env.shape === "city") ctx.rect(x, hz - h, step * 0.7, h);
      else if (env.shape === "dunes") ctx.quadraticCurveTo(x + step, hz - h, x + step * 2, hz);
      else if (env.shape === "peaks") ctx.lineTo(x + step * 0.7, hz - h), ctx.lineTo(x + step * 1.4, hz);
      else { ctx.lineTo(x + 8, hz - h * 0.7); ctx.lineTo(x + 24, hz - h); ctx.lineTo(x + 40, hz); }
      ctx.closePath(); ctx.fill(); ctx.globalAlpha = 0.45; ctx.stroke(); ctx.globalAlpha = 1;
    }
    ctx.fillStyle = "#04050e"; ctx.fillRect(0, hz, W, H - hz);
    ctx.strokeStyle = env.line; ctx.globalAlpha = 0.3; ctx.beginPath();
    for (let i = -10; i <= 10; i++) { ctx.moveTo(W / 2 + i * 12, hz); ctx.lineTo(W / 2 + i * W * 0.2, H); }
    for (let i = 0; i < 12; i++) {
      const k = (i / 12 + dist * 0.08) % 1, y = hz + (H - hz) * k * k;
      ctx.moveTo(0, y); ctx.lineTo(W, y);
    }
    ctx.stroke(); ctx.globalAlpha = 1;
  }
  ctx.fillStyle = "#04050e66"; ctx.fillRect(0, 0, W, H);
  if (flash > 0) { ctx.globalAlpha = flash * 0.5; ctx.fillStyle = env.line; ctx.fillRect(0, 0, W, H); ctx.globalAlpha = 1; }
}

/* Recorrido horizontal ligado al scroll vertical. */
const rail = $("#circuitos"), track = $("#worlds"), bar = $("#progress");
function moveRail() {
  if (still) return;
  const r = rail.getBoundingClientRect();
  const p = Math.min(1, Math.max(0, -r.top / (r.height - innerHeight)));
  track.style.transform = `translate3d(${-p * Math.max(0, track.scrollWidth - track.parentElement.clientWidth + 40)}px,0,0)`;
  bar.style.transform = `scaleX(${p})`;
}
/* Con teclado, lleva el scroll hasta la tarjeta enfocada. */
const worlds = [...document.querySelectorAll(".world")];
worlds.forEach((card, i) => {
  card.addEventListener("focus", () => {
    if (still || !card.matches(":focus-visible")) return;
    scrollTo({ top: rail.offsetTop + (rail.offsetHeight - innerHeight) * (i / (worlds.length - 1)) });
  });
  card.addEventListener("click", () => {
    env = ENV[card.dataset.env]; document.body.dataset.env = card.dataset.env; flash = still ? 0 : 1;
    worlds.forEach((c) => c.setAttribute("aria-pressed", c === card));
    if (still) draw(0);
  });
});

let lastY = scrollY;
addEventListener("scroll", () => { boost = Math.min(14, boost + Math.abs(scrollY - lastY) * 0.05); lastY = scrollY; moveRail(); }, { passive: true });
addEventListener("resize", () => { if (innerWidth !== W) resize(); moveRail(); });
function loop(now) {
  const dt = Math.min(0.05, (now - last) / 1000 || 0); last = now;
  dist += dt * (1 + boost); boost *= 0.92; flash = Math.max(0, flash - dt * 2.5);
  draw(dt);
  requestAnimationFrame(loop);
}
resize(); moveRail();
if (!still) requestAnimationFrame(loop);
