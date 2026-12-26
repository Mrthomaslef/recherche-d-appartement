// Page et contenu (chiffré) gardés sur le téléphone. Réseau d'abord. Remplace l'ancienne mémoire de l'app.
const CACHE = "appart-prive-86d3a6b42e75";
const FICHIERS = ["./", "manifest.json", "assets/icon.svg", "app.enc.bin?v=86d3a6b42e75", "data/embedded_data.js","data/listings.json"].filter(Boolean);
self.addEventListener("install", (e) => e.waitUntil(caches.open(CACHE)
  .then((c) => c.addAll(FICHIERS.map((u) => new Request(u, { cache: "reload" })))).then(() => self.skipWaiting())));
self.addEventListener("activate", (e) => e.waitUntil(caches.keys()
  .then((k) => Promise.all(k.filter((x) => x.startsWith("appart") && x !== CACHE).map((x) => caches.delete(x))))
  .then(() => self.clients.claim())));
self.addEventListener("fetch", (e) => {
  const u = new URL(e.request.url);
  if (e.request.method !== "GET" || u.origin !== location.origin) return;
  const cle = e.request.mode === "navigate" ? new URL("./", self.registration.scope).href : u.origin + u.pathname + (u.searchParams.has("t") ? "" : u.search);
  e.respondWith(fetch(e.request).then((r) => {
    if (r.ok) { const copie = r.clone(); e.waitUntil(caches.open(CACHE).then((c) => c.put(cle, copie))); }
    return r;
  }).catch(() => caches.open(CACHE).then((c) => c.match(cle)).then((r) => r || Response.error())));
});
