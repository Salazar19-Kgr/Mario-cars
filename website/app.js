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
  valle:  { sky: ["#2a86e8", "#bfe4ff"], far: "#8d6a52", land: "#3fae3a", cap: "#ffffff", dot: "#ffffff", shape: "peaks", fall: 0 },
  fuego:  { sky: ["#f06a2a", "#ffd48a"], far: "#a9432a", land: "#d9963f", cap: "#d96a3a", dot: "#fff0c0", shape: "mesa",  fall: -0.5 },
  hielo:  { sky: ["#5aa9e6", "#e6f7ff"], far: "#7fa9c9", land: "#eef8ff", cap: "#ffffff", dot: "#ffffff", shape: "peaks", fall: 1 },
  bosque: { sky: ["#2f8f9d", "#c4f0c2"], far: "#1f6b3a", land: "#2e8b3d", cap: "#2b9a4a", dot: "#fff7a8", shape: "pines", fall: -0.2 },
  islas:  { sky: ["#1d6fd8", "#aee3ff"], far: "#7a5a3a", land: "#4fc04a", cap: "#4fc04a", dot: "#ffffff", shape: "isles", fall: 0 },
};
const canvas = $("#env"), ctx = canvas.getContext("2d");
let W, H, dots = [], env = ENV.valle, dist = 0, boost = 0, last = 0, flash = 0;
const rand = (i) => { const v = Math.sin(i * 91.7) * 43758.5; return v - Math.floor(v); };

function resize() {
  const scale = Math.min(devicePixelRatio || 1, 1.5);
  W = innerWidth; H = canvas.clientHeight || innerHeight;
  canvas.width = W * scale; canvas.height = H * scale;
  ctx.setTransform(scale, 0, 0, scale, 0, 0);
  dots = Array.from({ length: W < 700 ? 55 : 120 }, (_, i) => ({ x: rand(i), y: rand(i + 400), s: 1 + rand(i + 800) * 2.5 }));
  draw(0);
}

function poly(color, pts) {
  ctx.fillStyle = color; ctx.beginPath();
  pts.forEach(([x, y], i) => i ? ctx.lineTo(x, y) : ctx.moveTo(x, y));
  ctx.closePath(); ctx.fill();
}

function draw(dt) {
  const hz = H * 0.62;
  const g = ctx.createLinearGradient(0, 0, 0, hz);
  g.addColorStop(0, env.sky[0]); g.addColorStop(1, env.sky[1]);
  ctx.fillStyle = g; ctx.fillRect(0, 0, W, H);
  /* Cordillera con parallax */
  const step = 190, n = Math.ceil(W / step) + 3, loopW = n * step;
  for (let i = 0; i < n; i++) {
    const x = (((i * step - dist * 9) % loopW) + loopW) % loopW - step;
    const h = H * (0.13 + rand(i + 7) * 0.17);
    if (env.shape === "peaks") {
      poly(env.far, [[x - 80, hz], [x + 70, hz - h], [x + 220, hz]]);
      poly(env.cap, [[x + 25, hz - h * 0.7], [x + 70, hz - h], [x + 115, hz - h * 0.7], [x + 88, hz - h * 0.76], [x + 68, hz - h * 0.64], [x + 48, hz - h * 0.77]]);
    } else if (env.shape === "mesa") {
      poly(env.far, [[x, hz], [x + 30, hz - h], [x + 120, hz - h], [x + 160, hz]]);
      poly(env.cap, [[x + 30, hz - h], [x + 120, hz - h], [x + 128, hz - h + 16], [x + 24, hz - h + 16]]);
    } else if (env.shape === "pines") {
      for (let j = 0; j < 4; j++) {
        const px = x + j * 48, ph = h * (0.6 + rand(i * 4 + j) * 0.6);
        poly(j % 2 ? env.far : env.cap, [[px - 36, hz], [px, hz - ph], [px + 36, hz]]);
      }
    } else {
      const y = hz - h - 40 + Math.sin(dist * 0.6 + i) * 6;
      poly(env.far, [[x, y], [x + 120, y], [x + 62, y + 62]]);
      poly(env.cap, [[x - 6, y - 10], [x + 126, y - 10], [x + 120, y + 6], [x, y + 6]]);
    }
  }
  /* Suelo y pista */
  ctx.fillStyle = env.land; ctx.fillRect(0, hz, W, H - hz);
  poly("#41434c", [[W / 2 - 24, hz], [W / 2 + 24, hz], [W * 1.05, H], [-W * 0.05, H]]);
  for (let i = 0; i < 16; i++) {
    const k0 = (i / 16 + dist * 0.09) % 1, k1 = Math.min(1, k0 + 1 / 16);
    const at = (k, side) => { const q = k * k; return [W / 2 + side * (24 + (W * 0.55 - 24) * q), hz + (H - hz) * q]; };
    for (const side of [-1, 1]) {
      poly(i % 2 ? "#ffffff" : "#e02a1e", [at(k0, side), at(k0, side * 1.12), at(k1, side * 1.12), at(k1, side)]);
    }
    if (i % 2) poly("#ffffff", [at(k0, -0.015), at(k0, 0.015), at(k1, 0.015), at(k1, -0.015)]);
  }
  ctx.fillStyle = env.dot;
  for (const d of dots) {
    d.y = (d.y + env.fall * dt * 0.05 * d.s + 1) % 1;
    const x = (d.x * W + Math.sin(dist + d.x * 20) * 8 + W) % W;
    if (env.fall) ctx.fillRect(x, d.y * H, d.s, d.s);
  }
  ctx.fillStyle = "#06203e33"; ctx.fillRect(0, 0, W, H);
  if (flash > 0) { ctx.globalAlpha = flash * 0.6; ctx.fillStyle = "#fff"; ctx.fillRect(0, 0, W, H); ctx.globalAlpha = 1; }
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
