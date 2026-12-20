// pz-ime-guard 鏡像：給連不上 GitHub 的地區（中國大陸）。Cloudflare Pages 專案 imeguard（advanced mode），
// 網址 https://imeguard.pages.dev，文件寫的指令是 irm https://imeguard.pages.dev | iex。只轉發本 repo 的 install.ps1 與 Releases 的
// pz-ime-guard-<版本>.exe 和 .sha256，網址形狀和 github.com 相同（/releases/latest 轉址到 /releases/tag/<tag>），
// install.ps1 讀 GitHub 的寫法可以直接用。白名單以外一律 404、不連上游：不能被當成通用代理。
// 改完跑 node tests/mirror_test.mjs，再由維護者手動部署（部署金鑰不放 GitHub）：
//   npx wrangler pages deploy mirror --project-name imeguard --branch main
const GH = "https://github.com/Minidoracat/MinidoracatIMEGuardFor42";
const RAW = "https://raw.githubusercontent.com/Minidoracat/MinidoracatIMEGuardFor42/main";
const CONTENTS = "https://api.github.com/repos/Minidoracat/MinidoracatIMEGuardFor42/contents";
const UA = { "User-Agent": "pz-ime-guard-mirror" };
// tag 是 v<PZ 版本>-<工具版本>（release.yml 只在尾段等於 Cargo 版本時建 Release），附件檔名帶的是工具版本
const TAG = "v\\d{1,4}\\.\\d{1,4}\\.\\d{1,4}-(\\d{1,4}\\.\\d{1,4}\\.\\d{1,4})";
const PAGE = new RegExp(`^/releases/tag/(${TAG})$`);
const ASSET = new RegExp(`^/releases/download/(${TAG})/(pz-ime-guard-\\2\\.exe(?:\\.sha256)?)$`);
const LATEST = new RegExp(`/releases/tag/(${TAG})$`);
const MARKER = "\n# MinidoracatIMEGuardFor42 install.ps1 EOF";
const MIRROR_LINE = /^\$Mirror = ""(?=\r?$)/m; // CRLF 也認

const text = (status, body) => new Response(body, { status, headers: { "Content-Type": "text/plain; charset=utf-8" } });

// 上游的內容原樣串流出去；上游的錯誤頁與 cookie 不帶出來
async function relay(url, method) {
  const up = await fetch(url, { method, headers: UA });
  if (!up.ok) return text(up.status === 404 ? 404 : 502, "upstream " + up.status);
  const res = new Response(up.body, up);
  res.headers.delete("Set-Cookie");
  res.headers.set("X-Content-Type-Options", "nosniff");
  return res;
}

// 每次取 main 上的完整腳本，把空的鏡像那一行換成送出這份腳本的網域：玩家連得到哪個網域就用哪個
async function script(origin) {
  // Raw 可能忽略查詢字串而給快取；只在 Contents API 拒絕或限流時用它
  let up = await fetch(`${CONTENTS}/install.ps1?ref=main&t=${Date.now()}`, {
    headers: { ...UA, Accept: "application/vnd.github.raw+json" }, cache: "no-store",
  });
  if (up.status === 403 || up.status === 429) up = await fetch(`${RAW}/install.ps1`, { headers: UA, cache: "no-store" });
  if (up.status !== 200) return text(up.status === 404 ? 404 : 502, "upstream " + up.status);
  const body = await up.text();
  if (!body.trimEnd().endsWith(MARKER)) return text(502, "incomplete installer");
  // 找不到那一行時不送：那份腳本只會連 GitHub，在連不上的地方一定失敗
  if (!MIRROR_LINE.test(body)) return text(502, "mirror line missing");
  return new Response(body.replace(MIRROR_LINE, () => `$Mirror = "${origin}"`), {
    headers: { "Content-Type": "text/plain; charset=utf-8", "X-Content-Type-Options": "nosniff" },
  });
}

// GitHub 的 /releases/latest 轉址到 …/releases/tag/<tag>：照樣轉到自己的 /releases/tag/<tag>（相對網址，換網域不必改）
async function latest(request, ctx) {
  // 同網域的 HEAD、GET 與不同查詢字串共用一份，快取 30 秒
  const key = new Request(new URL("/releases/latest", request.url));
  const hit = await caches.default.match(key);
  if (hit) return hit;
  const up = await fetch(GH + "/releases/latest", { method: "HEAD", redirect: "manual", headers: UA, cache: "no-store" });
  const m = LATEST.exec(up.headers.get("Location") ?? "");
  if (up.status !== 302 || !m) return text(502, "upstream " + up.status);
  const res = new Response(null, { status: 302, headers: { Location: "/releases/tag/" + m[1], "Cache-Control": "public, max-age=30" } });
  ctx.waitUntil(caches.default.put(key, res.clone()));
  return res;
}

// 下載頁（工具簡中介面的「有新版」開這裡）：一行安裝指令在前，手動下載在後；不連上游
function page(tag, version, origin) {
  const file = `pz-ime-guard-${version}.exe`;
  const html = `<!doctype html><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><title>pz-ime-guard ${version}</title>`
    + `<body style="font:16px/1.8 system-ui,sans-serif;margin:2em;max-width:46em"><h1>pz-ime-guard ${version}</h1>`
    + `<p>Minidoracat IME Guard 的配套工具。在 PowerShell（不需要管理员）粘贴下面这一行，会自动下载、校验 SHA-256 并安装或更新：</p>`
    + `<pre style="padding:.6em;border:1px solid #8888;overflow-x:auto">irm ${origin} | iex</pre>`
    + `<p>手动下载：<a href="/releases/download/${tag}/${file}">${file}</a> · <a href="/releases/download/${tag}/${file}.sha256">${file}.sha256</a><br>`
    + `手动下载的 exe 第一次运行会出现 SmartScreen 提示，点「更多信息 → 仍要运行」。</p>`;
  return new Response(html, { headers: { "Content-Type": "text/html; charset=utf-8", "X-Content-Type-Options": "nosniff" } });
}

export default {
  async fetch(request, env, ctx) {
    if (request.method !== "GET" && request.method !== "HEAD") return new Response("Method Not Allowed", { status: 405, headers: { Allow: "GET, HEAD" } });
    const url = new URL(request.url);
    const path = url.pathname;
    let m;
    // 根目錄：PowerShell 的 irm（5.1 與 7 的 User-Agent 都帶 PowerShell/）拿腳本，讓指令短到 irm <網域> | iex；瀏覽器轉到下載頁
    const wantsScript = path === "/install.ps1" || (path === "/" && /PowerShell\//.test(request.headers.get("User-Agent") ?? ""));
    if (path === "/" && !wantsScript) return new Response(null, { status: 302, headers: { Location: "/releases/latest" } });
    if (path === "/releases/latest") return latest(request, ctx);
    if ((m = ASSET.exec(path))) return relay(`${GH}/releases/download/${m[1]}/${m[3]}`, request.method);
    const tag = PAGE.exec(path);
    if (!wantsScript && !tag) return text(404, "Not Found");
    // 網域會寫進被執行的腳本與頁面上的指令：只收一般主機名，固定 https、不帶埠號
    if (!/^[a-z0-9.-]+$/.test(url.hostname)) return text(400, "Bad Host");
    const origin = "https://" + url.hostname;
    if (tag) return page(tag[1], tag[2], origin);
    const res = await script(origin);
    res.headers.set("Cache-Control", "no-store");
    return res;
  },
};
