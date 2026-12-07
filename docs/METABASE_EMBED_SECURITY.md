<!-- SPDX-License-Identifier: Apache-2.0 -->
# Bảo mật nhúng Metabase (Signed Embedding) qua APISIX

Tài liệu mô tả cách dashboard Metabase được nhúng vào trang `/analytics` của DX-OS mà vẫn giữ chính sách chống clickjacking.

## 1. Luồng nhúng

1. Frontend gọi `GET /api/v1/analytics/embedded-url` qua APISIX (route `backend-api-v1`, bắt buộc Keycloak Bearer JWT, không có token → 401).
2. Backend ký JWT HS256 (hạn 600 giây) bằng `METABASE_EMBEDDING_SECRET` và trả `iframe_url`, `expires_in`, `dashboard_id`. Secret không rời backend; backend **không gọi mạng** tới Metabase.
3. Trình duyệt mở `iframe_url` = `METABASE_PUBLIC_URL` + `/embed/dashboard/<token>`.

`METABASE_PUBLIC_URL` (biến của backend) cần trỏ tới **APISIX** (ví dụ local `http://localhost:9080`), không trỏ thẳng cổng Metabase, để các header bên dưới được áp dụng.

## 2. Header bảo mật — ai đặt, ở đâu

| Thành phần | Đường dẫn | Header | Nơi cấu hình |
|---|---|---|---|
| Metabase (tự đặt) | trang quản trị, `/api/*` | `X-Frame-Options: DENY`, `frame-ancestors 'none'` | Metabase, giữ nguyên |
| Metabase (tự đặt) | `/embed/*`, `/public/*` | `frame-ancestors *` (static embedding luôn cho phép mọi origin, không chỉnh được trong Admin) | — |
| APISIX route `metabase-embed` | `/embed/*` | `frame-ancestors` thu hẹp còn origin frontend DX-OS; các directive CSP khác của Metabase giữ nguyên | `apisix/apisix.yaml` |
| APISIX route `backend-api-v1` | `/api/v1/*` | CORS (origin, method, header, expose header) | `apisix/apisix.yaml` |
| Frontend DX-OS | mọi trang | `X-Frame-Options: SAMEORIGIN`, `Content-Security-Policy: frame-ancestors 'self'` | repo frontend: `vercel.json`, `frontend/vercel.json`, `frontend/nginx.conf` |

Không dùng `X-Frame-Options: ALLOW-FROM` (trình duyệt hiện đại bỏ qua) và không gửi `X-Frame-Options` trên trang embed vì header này không liệt kê được nhiều origin; trang embed dựa vào CSP `frame-ancestors`.

CORS chỉ do APISIX quản lý; backend FastAPI không có CORS middleware nên không có cấu hình trùng.

## 3. Route `metabase-embed`

Chỉ định tuyến các đường dẫn mà một dashboard nhúng cần, chỉ `GET`/`HEAD`:

- `/embed/*` — trang nhúng
- `/app/*` — JS/CSS/ảnh của Metabase
- `/api/embed/*` — dữ liệu card (xác thực bằng JWT ký sẵn trong URL)
- `/api/session/properties` — thiết lập giao diện

Không định tuyến: trang quản trị, `/public/*` (link chia sẻ công khai), các API khác của Metabase. Trên gateway các đường dẫn này trả 404.

## 4. Danh sách origin được phép

Origin frontend được khai báo ở **hai chỗ** trong `apisix/apisix.yaml`, phải giữ giống nhau:

- `backend-api-v1` → `plugins.cors.allow_origins`
- `metabase-embed` → biến `allowed` trong `serverless-post-function`

Mặc định local: `http://localhost:5173` (Vite dev), `http://localhost:3000` (container frontend). Khi deploy, thêm đúng domain frontend thật vào cả hai chỗ; không dùng `*`.

## 5. Cấu hình cần bật trong Metabase Admin

- **Static embedding** (Embedding → Static embedding): bật, và dùng cùng secret với `METABASE_EMBEDDING_SECRET` của backend.
- Dashboard cần nhúng: bật "Publish / Enable embedding" cho dashboard đó (ID khớp `METABASE_DEFAULT_DASHBOARD_ID`).
- Nên tắt **Public sharing** nếu không dùng (gateway đã không định tuyến `/public/*`, nhưng cổng Metabase trực tiếp vẫn phục vụ).
- Không publish cổng Metabase (`3000`/`3002`) ra Internet; chỉ để APISIX truy cập qua mạng `dxos-net`.

## 6. Cách kiểm tra

```bash
# Trang embed: frame-ancestors đã bị thu hẹp
curl -sI http://localhost:9080/embed/dashboard/x | grep -i content-security-policy

# Trang quản trị Metabase không đi qua gateway
curl -s -o /dev/null -w "%{http_code}\n" http://localhost:9080/admin/settings   # 404
curl -s -o /dev/null -w "%{http_code}\n" http://localhost:9080/public/dashboard/x # 404

# API vẫn yêu cầu token
curl -s -o /dev/null -w "%{http_code}\n" http://localhost:9080/api/v1/analytics/embedded-url  # 401

# CORS preflight: origin hợp lệ có Access-Control-Allow-Origin, origin lạ thì không
curl -si -X OPTIONS http://localhost:9080/api/v1/analytics/embedded-url \
  -H "Origin: http://localhost:5173" -H "Access-Control-Request-Method: GET" \
  -H "Access-Control-Request-Headers: authorization" | grep -i access-control
curl -si -X OPTIONS http://localhost:9080/api/v1/analytics/embedded-url \
  -H "Origin: https://evil.example" -H "Access-Control-Request-Method: GET" | grep -ci allow-origin  # 0
```

Trong trình duyệt: trang ở origin không có trong danh sách nhúng `iframe_url` sẽ bị chặn với lỗi console *"Framing ... violates the following Content Security Policy directive: frame-ancestors ..."*.
