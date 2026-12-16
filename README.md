# 云拾 · 网易云音乐搜索与下载 PWA

一个可安装、可离线打开应用外壳的网易云音乐下载 PWA。搜索并解析单曲、歌单、专辑与艺人，选择音质批量下载，把封面、歌词与曲目信息写入音频文件；歌词与封面也可以单独下载。

- **纯静态前端**：`pwa/` 目录只有 HTML、CSS、JavaScript、图标和一份 manifest，没有构建步骤，可直接部署到任何 HTTPS 静态托管。
- **自带 API 网关**：`api/core.js` 是一个零依赖的 CORS 网关，能跑在 Node.js 和 Cloudflare Workers 上；`server.mjs` 可以一条命令同时托管前端和 API。
- **可导入账号**：支持网易云音乐 App 扫码登录，也支持手动粘贴浏览器 Cookie。登录信息只保存在当前浏览器，网关不存储、不记录。
- **无损及以上只保存真正的 FLAC**：接口若只返回 MP3 或试听片段，任务会失败并说明原因，不生成假无损文件。

> 请仅下载你有权保存的音乐。会员权益、可下载音质与曲目可用性以网易云音乐官方为准；本项目与网易云音乐官方无关，不提供绕过版权保护的功能。

## 界面预览

![云拾桌面端](docs/preview-desktop.png)

| 移动端搜索 |
| --- |
| <img src="docs/preview-mobile.png" alt="云拾移动端" width="300"> |

## 功能

### 搜索与解析

- 搜索单曲、歌单、专辑、艺人，带分页和数量统计。
- 粘贴网易云分享链接时自动识别实体类型；也支持 `163cn.tv` 短链接（由 API 网关跟随跳转后解析）。
- 首页「解析一个链接」面板可以输入数字 ID，并手动指定它是单曲、歌单、专辑还是艺人。
- 艺人页面提供「热门 50 首」与「全部歌曲」两个视图；点击全部后会分页补全所有歌曲，下载全部时也会自动补齐后再加入队列。

### 账号

- **扫码登录**：通过网易云登录接口获取二维码，用网易云音乐 App 扫码并确认。
- **Cookie 导入**：粘贴 `MUSIC_U=...; __csrf=...`，验证后保存。只有 `MUSIC_U` 一段也可以自动识别。
- 在「设置 → 账号与会员」查看昵称、头像、用户 ID 和会员标识（由接口返回的 `vipType` 推导），可刷新状态或退出登录。
- Cookie 保存在 `localStorage`，每次请求放在 POST 请求体中发送到你所配置的 API 网关；自带网关只把它转发给网易云，不落盘、不写日志。

### 音质

| 选项 | 目标 | 说明 |
| --- | --- | --- |
| 标准 | MP3 | 约 128 kbps |
| 较高 | MP3 | 约 192 kbps |
| 极高 | MP3 | 约 320 kbps |
| 无损 | FLAC | CD 级无损；接口必须返回 `type: flac` |
| Hi-Res | FLAC | 高解析度无损 |
| 超清母带 | FLAC | 母带级音质 |

- 全局音质可以在顶部搜索栏、歌单/专辑/艺人页面以及设置中切换，三处保持同步。
- 无损、Hi-Res、超清母带请求会同时检查返回类型与 `freeTrialInfo`：返回 MP3 或试听片段时，任务直接失败，不会写入 `.flac` 假文件。
- 每首歌实际能取到的最高音质取决于账号的会员权益、歌曲版权与区域，不是所有歌都能取到所选音质。

### 批量下载

- 歌单、专辑、艺人支持逐首勾选、全选、下载所选；首页与搜索结果的歌曲行可单首下载。
- 队列支持并发 1–4、暂停/继续、取消、重试失败、清除已完成，以及刷新后恢复未完成任务。
- 下载进度包含阶段提示（解析音源、下载音频、获取歌词与封面、写入元数据、保存文件）和字节进度。
- 音频优先直连网易云 CDN。部分无损/FLAC 文件会由不返回 CORS 头的 CDN 节点（实测 `m704`、`m804`）提供，浏览器无法直接读取：应用会先用同一签名路径的备用 CDN 节点重试（`m801`、`m701` 等），全部失败时再由 API 网关的 `/audio` 路由流式中转，然后照常写入元数据。队列里的「备用 CDN」「API 中转」标记会说明实际走了哪条线路。音频地址过期时会报错，可重试。
- 若浏览器限制连续下载，可在设置中使用 File System Access API 选择本地文件夹（HTTPS / localhost 的 Chromium 桌面浏览器），或者允许站点「下载多个文件」。

### 元数据与歌词、封面

- **MP3**：重写 ID3v2.3，写入标题（TIT2）、艺人（TPE1）、专辑（TALB）、专辑艺人（TPE2）、年份（TYER）、音轨（TRCK）、碟号（TPOS）、歌词（USLT，带翻译时写入合并歌词）与正面封面（APIC）。
- **FLAC**：重写 Vorbis Comment 与 PICTURE 元数据块，写入 TITLE、ARTIST、ALBUM、ALBUMARTIST、TRACKNUMBER、DISCNUMBER、DATE、LYRICS 等字段；替换旧封面并嵌入新封面。**音频帧按字节原样复制**。
- 可在设置中分别关闭内嵌封面、内嵌歌词，或开启「另存 `.lrc`」「另存封面图片」「歌词包含翻译」。
- API 返回非 MP3/FLAC 容器时保存原始音频，并在队列提示可用单独的歌词/封面文件补齐；不会把标签强塞进不支持的容器。
- **独立工具「歌词与封面」**：输入单曲链接/ID，或歌单、专辑、艺人链接，解析后勾选保存 `.lrc` 与封面图片。歌曲列表右侧也有歌词和封面快捷按钮。
- 单独保存的歌词与封面使用与音频相同的文件名模板与保存目录策略。

## 快速开始（本地）

需要 Node.js 18 或更高版本。运行时**不需要安装任何 npm 依赖**。

```bash
node server.mjs
# 打开 http://localhost:8787
```

**Windows 一键启动**：直接双击根目录的 [start.bat](start.bat)。它会自动查找 Node.js；如果系统 `node` 不在 PATH 中，会回退使用 DeepSeek Harness 自带的 Node 运行时，然后打开浏览器。服务已经在运行时，双击只会打开页面，不会重复启动。

如果必须手动执行命令而系统又识别不了 `node`，可以在 PowerShell 中直接使用自带运行时的完整路径：

```powershell
& "$env:USERPROFILE\.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\node\bin\node.exe" server.mjs
```

也可以安装 Node.js 18+ 并把安装目录加入系统 PATH，之后就能直接使用 `node server.mjs`。

`server.mjs` 同时提供静态前端与 `/api` 网关。应用会自动探测同源 `/api/health` 并连接，不需要填写 API 地址。手机局域网预览可以用 `HOST=0.0.0.0 node server.mjs`，但 PWA 安装与 Service Worker 需要 HTTPS（localhost 除外）。

## 部署

部署说明在应用内也有：`pwa/guide.html`（设置页右上角「部署与使用说明」）。

### 方案 A：Cloudflare Worker 全栈（推荐）

根目录的 `wrangler.toml` 把 `pwa/` 作为静态资源、`api/worker.js` 作为 `/api/*` 网关一起部署：

```bash
npm install -g wrangler
wrangler login
wrangler deploy
```

访问 Wrangler 输出的 `https://<name>.<subdomain>.workers.dev`。应用会自动连接同源 `/api`，也可以绑定自定义域名。静态资源与 API 同源，不需要额外 CORS 配置。

只部署 API：

```bash
wrangler deploy -c wrangler.api.toml
```

得到 `https://<name>.<subdomain>.workers.dev`，将它填入应用「设置 → API 网关」或 `pwa/config.js` 的 `apiBase`。

### 方案 B：任意 HTTPS 静态托管 + 独立 API

1. 把 `pwa/` 目录整体上传到 GitHub Pages、Cloudflare Pages、Netlify、Vercel 等。所有路径都是相对的，支持部署在子路径（如 `https://user.github.io/yunshi/`）。
2. 部署一个 API 网关：
   - 使用本项目的 Cloudflare Worker（`wrangler deploy -c wrangler.api.toml`）；
   - 使用本项目的 `node server.mjs` 放在带 HTTPS 的服务器/反向代理后；
   - 或自行部署通用的 [NeteaseCloudMusicApi](https://github.com/Binaryify/NeteaseCloudMusicApi) 兼容服务（本项目网关的路由与其兼容）。
3. 在应用「设置 → API 网关」填入网关地址并点击「测试并保存」，或部署前编辑 `pwa/config.js`：

```js
window.YUNSHI_CONFIG = {
  apiBase: 'https://yunshi-api.example.workers.dev',
  defaultQuality: 'lossless',
}
```

::: warning
不要把登录 Cookie 发给不可信的公共网关。导入 Cookie 后，网关可以看到它。请优先使用自己部署的 API。
:::

### 方案 C：自己的服务器

`node server.mjs` 作为常驻进程（systemd / PM2），前面用 Nginx 或 Caddy 做 HTTPS 反向代理。页面与 API 同源，前端会自动连接 `/api`。

### PWA 安装要求

- 必须通过 HTTPS 或 `localhost` 访问，Service Worker 才会注册。
- 桌面 Chrome / Edge 地址栏会出现安装按钮；移动端使用浏览器菜单中的「安装应用 / 添加到主屏幕」；iPhone Safari 使用「分享 → 添加到主屏幕」。
- Service Worker 只缓存应用外壳（HTML、CSS、JS、图标、指南），不缓存 API 响应、音频与封面。离线时应用壳可打开，但搜索与下载需要网络。
- 图片、音频与 API 使用不同源；因此可能需要在静态托管上允许这些外部资源（默认没有 CSP 限制）。`pwa/_headers` 为 Netlify / Cloudflare Pages 提供了 Service Worker 的 `no-cache` 配置。

## API 网关

`api/core.js` 只依赖全局 `fetch`、`Request`、`Response`、`URLSearchParams` 和 `AbortSignal.timeout`，因此同时可用于 Node.js 18+ 与 Cloudflare Workers。

- 兼容路径前缀：`/api/xxx` 或 `/xxx`。
- CORS：`Access-Control-Allow-Origin: *`；允许 `Content-Type` 与 `X-Netease-Cookie` 请求头。
- 认证 Cookie 通过 POST JSON 请求体的 `cookie` 字段传递（兼容通用 NCMAPI 的 `cookie` 参数）；不会写入 URL，也不记录日志。
- 对网易云上游主要使用不带加密的网页接口，并设置桌面 UA 与 Referer；当无损及以上请求只返回 MP3、没有地址或带登录 Cookie 时的普通地址不够理想，会再用 eapi 加密接口重试/升级。eapi 的 AES-128-ECB 与 MD5 由 `api/crypto.js` 用 WebCrypto + 纯 JS MD5 实现，因此 Node 与 Workers 共用同一套代码。

支持的路由：

| 路由 | 作用 |
| --- | --- |
| `GET /health` | 网关健康检查，返回 `{ ok: true, service: "yunshi-api" }` |
| `POST /cloudsearch`（别名 `/search`） | 搜索 |
| `POST /song/detail` | 批量歌曲详情 |
| `POST /playlist/detail` | 歌单详情 |
| `POST /playlist/track/all` | 歌单全部歌曲（带 offset/limit） |
| `POST /album` | 专辑详情 |
| `POST /artists` | 艺人信息与热门歌曲 |
| `POST /artist/top/song` / `/artist/songs` | 艺人热门 / 全部歌曲分页 |
| `POST /song/url/v1` | 播放地址（音质 `level`） |
| `POST /song/download/url/v1` | 客户端下载地址；失败时回退到播放地址 |
| `POST /song/url` | 旧版码率接口 |
| `POST /lyric/new`（别名 `/lyric`） | 歌词与翻译 |
| `POST /login/qr/key`、`/qr/create`、`/qr/check` | 扫码登录 |
| `POST /user/account`（别名 `/login/status`） | 账号信息 |
| `GET /audio?url=...` | 仅在直连与备用 CDN 节点都失败时，流式中转网易云 CDN 音频（仅允许网易云相关域名，避免成为开放代理） |
| `POST /resolve` | 解析 `163cn.tv` 短链（仅允许网易云相关域名） |

网关不会保存任何会话或任务。音频优先由浏览器直接向网易云 CDN 发起；只有部分 CORS 受限的 CDN 节点才会使用 `/audio` 中转，因此正常情况下不消耗网关带宽。

## 目录结构

```text
.
├─ pwa/                       # 可直接部署的静态 PWA
│  ├─ index.html
│  ├─ styles.css
│  ├─ config.js               # 部署前可配置的 API 地址
│  ├─ manifest.webmanifest
│  ├─ sw.js                   # 应用外壳缓存
│  ├─ guide.html              # 应用内使用/部署说明
│  ├─ README.md               # 面向 PWA 包使用者的独立说明
│  ├─ js/
│  │  ├─ app.js               # 视图、路由、登录、设置与事件
│  │  ├─ api.js               # NCMAPI 兼容客户端与音质校验
│  │  ├─ queue.js             # 下载队列
│  │  ├─ tags.js              # MP3 / FLAC 标签写入
│  │  ├─ files.js             # 浏览器下载与文件夹保存
│  │  ├─ util.js              # 解析、格式化、链接识别
│  │  └─ icons.js             # 内联 SVG 图标
│  ├─ vendor/qrcode.js        # qrcode-generator（MIT）
│  ├─ icons/                  # 生成的 PWA 图标
│  ├─ _headers / .nojekyll
├─ api/
│  ├─ core.js                 # 零依赖 CORS 网关
│  └─ worker.js               # Cloudflare Worker 入口
├─ server.mjs                 # 本地/自托管 Node 服务器
├─ start.bat                  # Windows 一键启动（自动查找 Node 并打开页面）
├─ wrangler.toml              # 全栈部署（静态资源 + /api）
├─ wrangler.api.toml          # 仅 API 部署
├─ tools/
│  ├─ generate_icons.py       # PWA 图标生成脚本
│  └─ build_release.py        # 打包发布 zip
├─ docs/                      # README 使用的界面预览图
├─ dist/                      # 发布 zip（由 tools/build_release.py 生成）
├─ tests/                     # 单元测试与冒烟测试
└─ README.md
```

## 发布包

运行：

```bash
python tools/build_release.py
```

会生成两个 zip：

- `dist/yunshi-pwa-1.0.1.zip`：只包含 `pwa/` 的内容（文件位于 zip 根目录），用于上传到静态托管。
- `dist/yunshi-fullstack-1.0.1.zip`：完整项目（PWA、API 网关、Node 服务器、部署配置、文档与测试），用于自托管或作为源码包。

静态 PWA 包不包含 API 网关；部署后仍需按上面的方式配置一个 API 地址（或在部署前修改包内 `config.js`）。

## 测试

```bash
# 标签写入、工具函数、eapi 加密与 CDN 回退单元测试
node --test tests/tags.test.mjs tests/util.test.mjs tests/crypto.test.mjs tests/audio.test.mjs

# 需要先运行 node server.mjs；会访问真实网易云接口
node tests/api-smoke.mjs
```

- 标签测试通过 `ffprobe` 验证输出文件的标题、艺人、专辑、歌词与封面流，并逐字节比较 FLAC 音频帧；需要系统 PATH 中有 `ffmpeg` / `ffprobe`。
- 仓库自带一个小型 `tests/fixtures/sample.mp3`、`sample.flac` 与 `cover.jpg`。
- 开发期间还使用 Edge + Playwright 做过搜索、歌单/专辑/艺人解析、下载队列、歌词/封面单独保存、二维码渲染、移动端布局和离线外壳测试；这些浏览器测试脚本没有包含在运行依赖中。

## 已知限制

- 纯静态托管必须额外配置一个 API 网关；这是浏览器跨域规则与网易云接口要求决定的，无法只靠静态文件绕过。
- 会员音质依赖账号权益与网易云实际返回；Hi-Res 与超清母带并非每首歌都有。
- 艺人「全部歌曲」接口返回的数量可能与艺人资料的 `musicSize` 不完全一致；界面会以实际加载到的列表为准，并显示实际数量。
- 浏览器对同一域名下的连续下载有拦截策略；批量下载请允许站点下载多个文件，或使用支持文件夹保存的 Chromium 浏览器。
- 以 File System Access API 选择的文件夹句柄不会跨页面刷新持久化，刷新后需要重新选择（未选择时自动回退为浏览器下载）。
- 扫码登录依赖你配置的 API 网关实现 `/login/qr/*` 路由；自带的 Node 网关与云拾 Worker 均已实现，通用 NCMAPI 也兼容。
- 下载音频时优先直连网易云 CDN。部分 FLAC 节点不返回 CORS 头，会自动改用同路径备用节点或经你的 API 网关 `/audio` 中转；使用 Cloudflare Worker 中转大文件时受 Worker 自身的请求时长/套餐限制，慢网络或超大文件建议使用 `server.mjs` 自托管。请确保你使用的 API 网关已更新到带 `/audio` 路由的版本。
- 备用 CDN 节点依赖网易云当前对同一签名路径的跨节点支持；若未来失效，会自动回退到 API 中转。

## 第三方与许可

- 二维码渲染使用 [qrcode-generator](https://github.com/kazuhikoarase/qrcode-generator)（MIT），许可证随附于 `pwa/vendor/qrcode.LICENSE.txt`。
- 本项目仅用于个人学习与备份你有权保存的音乐，不提供绕过付费/版权保护的能力。
