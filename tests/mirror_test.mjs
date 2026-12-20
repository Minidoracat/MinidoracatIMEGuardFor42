// mirror/_worker.js 的白名單、腳本替換與轉址：node tests/mirror_test.mjs（Node 18 以上，不需要安裝任何套件）
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

// 用 data: 匯入：_worker.js 是 ES module，但 repo 沒有 package.json 標 "type": "module"
const src = await readFile(new URL("../mirror/_worker.js", import.meta.url), "utf8");
const worker = (await import("data:text/javascript," + encodeURIComponent(src))).default;
const real = await readFile(new URL("../install.ps1", import.meta.url), "utf8");

const GH = "https://github.com/Minidoracat/MinidoracatIMEGuardFor42";
const RAW = "https://raw.githubusercontent.com/Minidoracat/MinidoracatIMEGuardFor42/main";
const CONTENTS = "https://api.github.com/repos/Minidoracat/MinidoracatIMEGuardFor42/contents";
const T = "v42.23.0-0.3.2";
let calls = [];
let upstream = () => new Response("body");
let now = 1797446700000;
Date.now = () => now;
const store = new Map();
const pending = [];
globalThis.fetch = async (url, init) => { calls.push([String(url), init]); return upstream(String(url)); };
globalThis.caches = { default: {
  async match(k) {
    const hit = store.get(k.url);
    if (hit && now < hit.expires) return hit.response.clone();
  },
  async put(k, response) {
    const seconds = Number(response.headers.get("Cache-Control")?.match(/max-age=(\d+)/)?.[1]);
    store.set(k.url, { response, expires: now + seconds * 1000 });
  },
} };
const ask = async (path, method = "GET", host = "m.example", ua = "") => {
  calls = [];
  const r = await worker.fetch(new Request(`https://${host}${path}`, { method, headers: ua ? { "User-Agent": ua } : {} }), {}, { waitUntil: (p) => pending.push(p) });
  await Promise.all(pending.splice(0));
  return r;
};

// 白名單以外一律 404，而且不連上游（不能被當成通用代理）；檔名的版本必須等於 tag 尾段
for (const p of ["/x", "/install.ps1/", "/install.sh", "/scripts/install.ps1", "/README.md", "/Minidoracat/MinidoracatIMEGuardFor42/main/install.ps1",
  "/releases", `/releases/download/${T}/evil.exe`, `/releases/download/${T}/pz-ime-guard-0.3.1.exe`, `/releases/download/${T}/pz-ime-guard-0.3.2.exe.sig`,
  "/releases/download/v0.3.2/pz-ime-guard-0.3.2.exe", "/releases/download/latest/pz-ime-guard-0.3.2.exe", `/releases/download/${T}/..%2F..%2Fx`,
  `/releases/download/${T}/pz-ime-guard-0.3.2.exe/x`, "/releases/tag/v0.3.2", `/releases/tag/${T}-beta`, "/releases/tag/<script>",
  "//evil.example/install.ps1", "/https://evil.example/"]) {
  const r = await ask(p);
  assert.equal(r.status, 404, p);
  assert.equal(calls.length, 0, p);
}
assert.equal((await ask("/install.ps1", "POST")).status, 405);
assert.equal(calls.length, 0);

// 安裝檔對到固定的上游，串流轉發；查詢字串與請求標頭不轉發，HEAD 照樣用 HEAD 問
for (const name of ["pz-ime-guard-0.3.2.exe", "pz-ime-guard-0.3.2.exe.sha256"]) {
  for (const method of ["GET", "HEAD"]) {
    const r = await ask(`/releases/download/${T}/${name}?x=1`, method);
    assert.equal(r.status, 200, name);
    assert.deepEqual(calls.map((c) => c[0]), [`${GH}/releases/download/${T}/${name}`]);
    assert.equal(calls[0][1].method, method);
    assert.deepEqual(Object.keys(calls[0][1].headers), ["User-Agent"]);
  }
}
assert.equal(store.size, 0);

// 腳本每次直接取 main 上的完整檔（即使留有舊快取），只把鏡像那一行換成請求的網域
assert.equal(real.split("\n").filter((l) => l === '$Mirror = ""').length, 1, "install.ps1 要有恰好一行空的鏡像設定");
const stale = new Request("https://m.example/install.ps1");
await caches.default.put(stale, new Response("old", { headers: { "Cache-Control": "max-age=300" } }));
for (const [method, host] of [["GET", "m.example"], ["GET", "m.example"], ["HEAD", "b.example"]]) {
  now++;
  const body = `# ${now}\r\n${real.replaceAll("\n", "\r\n")}`; // CRLF 的檔也要能換
  upstream = () => new Response(body);
  const r = await ask("/install.ps1?t=old&x=1", method, host);
  assert.equal(r.status, 200);
  assert.equal(r.headers.get("Cache-Control"), "no-store");
  assert.equal(r.headers.get("Content-Type"), "text/plain; charset=utf-8");
  assert.equal(await r.text(), body.replace('$Mirror = ""', `$Mirror = "https://${host}"`));
  assert.deepEqual(calls.map(([url]) => url), [`${CONTENTS}/install.ps1?ref=main&t=${now}`]);
  assert.equal(calls[0][1].cache, "no-store");
  assert.equal(calls[0][1].headers.Accept, "application/vnd.github.raw+json");
}
// 根目錄：Windows PowerShell 5.1 與 pwsh 7 的 irm 拿到同一份腳本（文件的短指令 irm <網域> | iex）
for (const ua of ["Mozilla/5.0 (Windows NT; Windows NT 10.0; zh-TW) WindowsPowerShell/5.1.26100.7462",
  "Mozilla/5.0 (Windows NT 10.0; Microsoft Windows 10.0.26100; zh-TW) PowerShell/7.5.4"]) {
  upstream = () => new Response(real);
  const r = await ask("/", "GET", "m.example", ua);
  assert.equal(r.status, 200);
  assert.equal(await r.text(), real.replace('$Mirror = ""', '$Mirror = "https://m.example"'));
}
// Contents API 拒絕或限流時才退 Raw
for (const status of [403, 429]) {
  upstream = (url) => url.startsWith(CONTENTS) ? new Response(null, { status }) : new Response(real);
  const r = await ask("/install.ps1");
  assert.equal(r.status, 200);
  assert.equal(await r.text(), real.replace('$Mirror = ""', '$Mirror = "https://m.example"'));
  assert.deepEqual(calls.map(([url]) => url).slice(1), [`${RAW}/install.ps1`]);
  assert.equal(calls[1][1].cache, "no-store");
}
assert.equal(store.size, 1);
store.clear();

// 網域不是一般主機名就不送（它會寫進被執行的腳本與下載頁的指令）
for (const host of ["$(x).example", "a`id`b.example"]) {
  for (const p of ["/install.ps1", `/releases/tag/${T}`]) {
    assert.equal((await ask(p, "GET", host)).status, 400, host + p);
    assert.equal(calls.length, 0, host + p);
  }
}
// 缺鏡像設定、鏡像那一行已被填過或腳本被截斷時，都不送給玩家執行
for (const body of ['$Mirror = "x"\n# MinidoracatIMEGuardFor42 install.ps1 EOF', '$Mirror = ""\r\nb', real.slice(0, real.length - 20)]) {
  upstream = () => new Response(body);
  const r = await ask("/install.ps1");
  assert.equal(r.status, 502);
  assert.equal(r.headers.get("Cache-Control"), "no-store");
}

// 上游 404 照回 404，其他錯誤回 502，都不快取，也不把上游的內容與 cookie 帶出來
upstream = () => new Response("<html>github</html>", { status: 404, headers: { "Set-Cookie": "a=b" } });
let r = await ask(`/releases/download/${T}/pz-ime-guard-0.3.2.exe`);
assert.equal(r.status, 404);
assert.equal(r.headers.get("Set-Cookie"), null);
assert.ok(!(await r.text()).includes("github"));
assert.equal((await ask("/install.ps1")).status, 404);
upstream = () => new Response("rate limited", { status: 500 });
assert.equal((await ask("/install.ps1")).status, 502);
assert.equal(store.size, 0);

// /releases/latest：照 GitHub 的轉址回自己的 /releases/tag/<tag>，快取 30 秒；上游給的不是工具版的 tag 就 502、不快取
for (const loc of [`${GH}/releases`, `${GH}/releases/tag/v0.3.2`, `${GH}/releases/tag/${T}"><script>`, "https://evil.example/", null]) {
  upstream = () => new Response(null, { status: 302, headers: loc ? { Location: loc } : {} });
  assert.equal((await ask("/releases/latest")).status, 502, String(loc));
}
assert.equal(store.size, 0);
let tag = T;
upstream = () => new Response(null, { status: 302, headers: { Location: `${GH}/releases/tag/${tag}` } });
r = await ask("/releases/latest", "HEAD");
assert.equal(r.status, 302);
assert.equal(r.headers.get("Location"), `/releases/tag/${T}`);
assert.equal(r.headers.get("Cache-Control"), "public, max-age=30");
assert.equal(calls[0][1].method, "HEAD");
assert.equal(calls[0][1].redirect, "manual");
assert.equal(calls[0][1].cache, "no-store");
tag = "v42.23.1-0.3.3";
now += 29999;
assert.equal((await ask("/releases/latest?x=1")).headers.get("Location"), `/releases/tag/${T}`);
assert.equal(calls.length, 0);
now++;
assert.equal((await ask("/releases/latest")).headers.get("Location"), "/releases/tag/v42.23.1-0.3.3");
assert.equal(calls.length, 1);
// 瀏覽器開根目錄轉到下載頁
for (const ua of ["", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/141.0 Safari/537.36"]) {
  r = await ask("/", "GET", "m.example", ua);
  assert.equal(r.status, 302);
  assert.equal(r.headers.get("Location"), "/releases/latest");
}

// 下載頁：一行指令用請求的網域，兩個連結指向同一版的 exe 與 .sha256，不連上游
r = await ask(`/releases/tag/${T}`, "GET", "imeguard.example");
assert.equal(r.status, 200);
assert.equal(calls.length, 0);
const html = await r.text();
assert.ok(html.includes("irm https://imeguard.example | iex"));
assert.deepEqual([...html.matchAll(/href="([^"]+)"/g)].map((x) => x[1]),
  [`/releases/download/${T}/pz-ime-guard-0.3.2.exe`, `/releases/download/${T}/pz-ime-guard-0.3.2.exe.sha256`]);

console.log("ok");
