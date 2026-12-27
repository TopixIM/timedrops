# Timedrops

基于 Calcit WASI HTTP + Unionid + Respo (Vite + COS CDN) 的轻量时间点滴记录应用。

- 源码浏览：<a href="https://repo.calcit-lang.org/calcit-viewer/?repo=TopixIM/timedrops" target="_blank" rel="noopener noreferrer">Calcit Viewer</a>

## 架构概览

- **后端（WASI HTTP Component）**：入口 `http`（`app.wasi.http/handle-request`），编译产物为 `build/program.wasm`。
  - 使用 Argon2id 密码哈希、AEAD 加密 HttpOnly Session Cookie + HS256 JWT，以及 `APP_INVITE_CODE` 注册邀请码门禁。
  - 所有 `/api/drops` 查询与变更均按当前认证用户严格隔离。
- **数据库（Unionid）**：Schema 与查询定义位于 `db/migrations/0001_initial.unid`、`db/schema.unid` 与 `db/queries/*.unid`。
  - `users`（`id`, `username`, `nickname`, `password_hash`, `created_at_ms`）
  - `drops`（`id`, `owner_username`, `text`, `dropped_at_ms`）
- **前端（Respo + Vite + COS CDN）**：入口 `web`（`app.wasi.web/main!`），通过 `js-ffi.ajax` 调用同源 API，静态资源发布至 `https://cos-sh.tiye.me/TopixIM/timedrops/`。

## API 接口

- `GET /health`
- `POST /api/auth/register` / `POST /api/auth/login` / `POST /api/auth/logout` / `GET /api/auth/me`
- `GET /api/drops`（按 `dropped_at_ms` 倒序返回当前用户的时间记录）
- `POST /api/drops`（`{text, dropped_at_ms?}`，未提供时间时默认使用当前毫秒时间戳）
- `PUT /api/drops/:id`（`{text}`）
- `DELETE /api/drops/:id`

## 开发与校验

```bash
caps --strict --ci --locked
yarn install --immutable
caps verify --toolchain

calcit calcit.cirru edit format
calcit calcit.cirru --entry http --check-only --all-defs --include-tests
calcit calcit.cirru --entry web --check-only --all-defs --include-tests
calcit calcit.cirru --entry http test app.wasi.config --require-match
calcit calcit.cirru --entry http test app.wasi.http --require-match

yarn build-wasi
VITE_BASE_URL=https://cos-sh.tiye.me/TopixIM/timedrops/ yarn compile-page
VITE_BASE_URL=https://cos-sh.tiye.me/TopixIM/timedrops/ yarn release-page
```

## License

MIT
