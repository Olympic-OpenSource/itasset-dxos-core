<!-- SPDX-License-Identifier: Apache-2.0 -->

# itasset-dxos-core — Lớp 1: Hạ tầng lõi Headless Open-Core

[![License](https://img.shields.io/badge/License-Apache--2.0-blue.svg)](LICENSE)
[![Docker Compose](https://img.shields.io/badge/Docker%20Compose-v2-2496ed.svg)](#4-hướng-dẫn-triển-khai--kiểm-thử-building-from-source)
[![Core CI](https://img.shields.io/badge/CI-GitHub%20Actions-16a34a.svg)](#45-kiểm-định-cicd-cục-bộ)

## 1. Tổng quan & Vai trò nghiệp vụ

`itasset-dxos-core` là **Lớp 1** trong kiến trúc 3 tầng của hệ thống **ITAsset & FinOps DX-OS** (OLP PMNM 2026). Kho này cung cấp hạ tầng dùng chung, không chứa logic nghiệp vụ:

| Năng lực hạ tầng | Thành phần | Bài toán nghiệp vụ được giải quyết |
| :--- | :--- | :--- |
| Định danh tập trung (IAM) | Keycloak 25 (realm `itasset-core`) | Cấp phát và thu hồi định danh theo vòng đời nhân sự; xác thực OIDC Authorization Code + PKCE S256 |
| Cổng API | Apache APISIX 3.9 (standalone) | Xác thực JWT (JWKS), giới hạn tốc độ, chặn truy cập công khai vào API nội bộ |
| Lưu trữ quan hệ & kiểm toán | PostgreSQL 16 + `pgcrypto` | Dữ liệu ITAM (tài sản, yêu cầu, telemetry, giá cloud), phân quyền dữ liệu theo đơn vị (RLS), sổ cái kiểm toán SHA-256 bất biến |
| Lưu trữ đối tượng | MinIO (S3 API) | Kho tài liệu quy chế (`policies`) và báo cáo FinOps (`finops-reports`) |
| Điều phối sự kiện | n8n 2.49.7 | Chuyển sự kiện nghiệp vụ tới plugin (cấp phát sandbox, khóa định danh) và cảnh báo Telegram (tùy chọn) |

### Vị trí trong hệ sinh thái

| Lớp | Repository | Vai trò |
| :--- | :--- | :--- |
| Lớp 1 | **`itasset-dxos-core`** (kho này) | Hạ tầng lõi: IAM, API Gateway, CSDL, lưu trữ đối tượng, workflow |
| Lớp 2 | [`itasset-dxos-frontend`](https://github.com/Olympic-OpenSource/itasset-dxos-frontend) | Cổng web H-P-D-I (React), Metabase BI, mẫu bot phê duyệt Telegram |
| Lớp 3 | [`itasset-dxos-backend`](https://github.com/Olympic-OpenSource/itasset-dxos-backend) | FastAPI nghiệp vụ, plugin IAM / Infra / FinOps AI, bộ dữ liệu mở |
| Tài liệu | [`itasset-document`](https://github.com/Olympic-OpenSource/itasset-document) | Hồ sơ kỹ thuật MkDocs, xuất bản trên GitHub Pages |

Cả 4 thành phần dùng chung mạng Docker bridge `dxos-net`; các kho Lớp 2 và Lớp 3 khai báo mạng này với `external: true`, do đó **cần khởi chạy Core trước**.

### Tài liệu & hồ sơ trong kho

- [Kiến trúc chi tiết & sơ đồ luồng dữ liệu (`docs/ARCHITECTURE.md`)](docs/ARCHITECTURE.md)
- [Lịch sử thay đổi (`CHANGELOG.md`)](CHANGELOG.md) · [Hướng dẫn đóng góp (`CONTRIBUTING.md`)](CONTRIBUTING.md)
- [Giấy phép thành phần bên thứ ba (`THIRD_PARTY_LICENSES.md`)](THIRD_PARTY_LICENSES.md)
- [Báo cáo kiểm tra SPDX (`qa/spdx_audit_report.md`)](qa/spdx_audit_report.md) *(ảnh chụp tại thời điểm kiểm tra, ghi trong báo cáo)*
- Ảnh chụp 4 không gian giao diện trong [`docs/screenshots/`](docs/screenshots/): `space-h-selfservice.png`, `space-p-process.png`, `space-d-analytics.png`, `space-i-finops-ai.png`
- [Trang tài liệu dự án (GitHub Pages)](https://olympic-opensource.github.io/itasset-document/)

## 2. Kiến trúc & Công nghệ sử dụng

### 2.1. Sơ đồ thành phần

```mermaid
flowchart TB
    CLIENT["Client: Web UI / API caller"]

    subgraph NET["Mạng Docker dxos-net"]
        APISIX["APISIX Gateway :9080\n/health | /api/v1/internal/* -> 403 | /api/v1/* -> JWT + rate limit"]
        KC["Keycloak :8080\nrealm itasset-core"]
        PG[("PostgreSQL 16 :5432\n8 bảng nghiệp vụ + schema keycloak")]
        MINIO["MinIO :9000 / :9001\nbucket policies, finops-reports"]
        N8N["n8n :5678\n01_dxos_event_router\n02_dxos_alert_dispatcher"]
        L3["Lớp 3: itasset-backend :8000\nvà plugin :8001 :8002 :8003"]
    end

    CLIENT -->|"HTTP + Bearer JWT"| APISIX
    APISIX -->|"OIDC discovery + JWKS"| KC
    APISIX -->|"/api/v1/*"| L3
    KC -->|"schema keycloak"| PG
    L3 -->|"app_user + RLS"| PG
    L3 -->|"S3 API"| MINIO
    L3 -->|"Webhook sự kiện"| N8N
    N8N -->|"hr.employee.offboarded"| L3
    N8N -->|"asset.provision.approved"| L3
```

### 2.2. Danh mục dịch vụ (`docker-compose.yml`)

Tất cả container chạy trên mạng `dxos-net` và dùng Docker Named Volumes cho dữ liệu ghi.

| Service | Container | Image | Cổng host | RAM tối đa | Volume / Mount |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `postgres` | `itasset-postgres` | `postgres:16-alpine` | `5432` | 512M | `itasset_dxos_pg_data`; `postgres/*.sql` (ro, chạy `initdb`) |
| `keycloak` | `itasset-keycloak` | `quay.io/keycloak/keycloak:25.0` (`start-dev --import-realm`) | `8080` | 768M | `keycloak/realm-export.json` (ro); lưu trong schema `keycloak` |
| `apisix` | `itasset-apisix` | `apache/apisix:3.9.1-debian` | `9080` | 256M | `apisix/config.yaml`, `apisix/apisix.yaml` (ro) |
| `minio` | `itasset-minio` | `pgsty/minio:RELEASE.2026-08-04T00-00-00Z` | `9000` (API), `9001` (console) | 256M | `itasset_dxos_minio_data` |
| `minio-init` | `itasset-minio-init` | `pgsty/mc:RELEASE.2026-11-12T00-00-00Z` | — | 128M | Tạo bucket `policies`, `finops-reports` rồi thoát (`Exit 0`) |
| `n8n` | `itasset-n8n` | `n8nio/n8n:2.49.7` | `5678` | 512M | `itasset_dxos_n8n_data`; `n8n/workflows` (ro) |

> [!NOTE]
> Cổng host có thể đổi qua `POSTGRES_PORT`, `KEYCLOAK_PORT`, `APISIX_PORT`, `MINIO_API_PORT`, `MINIO_CONSOLE_PORT`, `N8N_PORT`. Các biến `N8N_*` không có trong `.env.example`; `docker-compose.yml` cung cấp giá trị mặc định (`n8n_admin` / `changeme_n8n_password`, `N8N_ENCRYPTION_KEY=changeme_n8n_encryption_key`).
> `APISIX_ADMIN_PORT` và `APISIX_ADMIN_KEY` có trong `.env.example` nhưng **không được sử dụng**: APISIX chạy chế độ standalone với `enable_admin: false`.

### 2.3. Keycloak: realm `itasset-core`

Realm được nhập tự động từ [`keycloak/realm-export.json`](keycloak/realm-export.json) (`sslRequired: external`).

| Thành phần | Cấu hình |
| :--- | :--- |
| Realm roles | `Staff`, `Lead`, `IT_Admin`, `FinOps` |
| Client `frontend-web` | Public client, Authorization Code + **PKCE S256**; `redirectUris`: `http://localhost:5173/*`, `http://localhost:3000/*`; `webOrigins`: `http://localhost:5173`, `http://localhost:3000`, `+` |
| Client `backend-service` | Confidential client, service account bật; APISIX dùng cho plugin `openid-connect` (`bearer_only: true`, `use_jwks: true`) |

Tài khoản mẫu (mật khẩu `123456`). Thông tin phòng ban không lưu trong Keycloak mà ở bảng `users` của PostgreSQL.

| Username | Vai trò | Phạm vi sử dụng chính |
| :--- | :--- | :--- |
| `staff01` | `Staff` | Không gian `[H]`: xem tài sản, gửi yêu cầu cấp phát có kiểm soát Poka-yoke |
| `lead01` | `Lead` | `[H]` + `[P]`: phê duyệt / từ chối yêu cầu trong phạm vi phòng ban |
| `admin01` | `IT_Admin` | `[H]`, `[P]`, `[I]`: quản trị tài sản, offboarding, kích hoạt quét FinOps |
| `finops01` | `FinOps` | `[D]` Analytics và `[I]` FinOps AI: quét lãng phí, thực thi khuyến nghị |

### 2.4. Apache APISIX: định tuyến (`apisix/apisix.yaml`)

| Route | Đường dẫn | Hành vi |
| :--- | :--- | :--- |
| `health-check` | `/health` | Trả `200 {"status":"ok","service":"itasset-apisix"}` |
| `block-internal-api` | `/api/v1/internal/*` (`priority: 100`) | Trả `403` ở pha `access`, ngăn gọi trực tiếp endpoint nội bộ của plugin |
| `backend-api-v1` | `/api/v1/*` | Upstream `itasset-backend:8000`; `cors` (origin `http://localhost:5173`, `http://localhost:3000`); `limit-count` 100 yêu cầu / 60 giây theo `remote_addr` (quá ngưỡng trả `429`); `openid-connect` (`bearer_only`, JWKS) |
| `metabase-embed` | `/embed/*`, `/app/*`, `/api/embed/*`, `/api/session/properties` (chỉ `GET`, `HEAD`) | Upstream `itasset-metabase:3000` cho dashboard Metabase nhúng; thu hẹp `frame-ancestors *` của Metabase về origin frontend DX-OS; trang quản trị và `/public/*` không được định tuyến. Chi tiết: [`docs/METABASE_EMBED_SECURITY.md`](docs/METABASE_EMBED_SECURITY.md) |

### 2.5. PostgreSQL: mô hình dữ liệu, kiểm toán và phân quyền

Schema `public` gồm 8 bảng (`postgres/01_schema.sql`): `departments`, `users`, `assets`, `asset_requests`, `telemetry_metrics`, `cloud_pricing`, `finops_recommendations`, `asset_audit_trail`; schema `keycloak` tách riêng cho Keycloak.

| Cơ chế | Hiện thực (`postgres/`) |
| :--- | :--- |
| Sổ cái SHA-256 | `02_audit_trail.sql`: trigger tính `current_hash` từ `prev_hash` (mặc định `'GENESIS'`) và các trường sự kiện bằng `DIGEST(..., 'sha256')`, tuần tự hóa bằng `pg_advisory_xact_lock` |
| Bất biến | Trigger `BEFORE UPDATE OR DELETE` trên `asset_audit_trail` từ chối thao tác với `insufficient_privilege` |
| Phân tách vai trò DB | `03_rls_and_roles.sql`: `app_user` (không superuser, không `BYPASSRLS`, chỉ `SELECT, INSERT` trên `asset_audit_trail`) và `readonly_user` (chỉ đọc, dành cho Metabase) |
| RLS fail-closed | `FORCE ROW LEVEL SECURITY` trên `assets`, `asset_requests`; chính sách dựa trên GUC `app.current_role`, `app.current_department_id`. `IT_Admin`, `FinOps`, `System` xem toàn bộ; `Staff`, `Lead` chỉ xem phòng ban của mình; thiếu GUC thì trả 0 dòng |

### 2.6. n8n: workflow (`n8n/workflows/`)

| Workflow | Webhook | Định tuyến |
| :--- | :--- | :--- |
| `01_dxos_event_router` | `POST /webhook/itasset-events` | `asset.provision.approved` → `plugin-infra-provisioner:8002`; `hr.employee.offboarded` → `plugin-iam-lifecycle:8001`; `asset.request.created` → Telegram (khi có `TELEGRAM_BOT_TOKEN` và `TELEGRAM_CHAT_ID`) |
| `02_dxos_alert_dispatcher` | `POST /webhook/itasset-alerts` | Gửi cảnh báo qua Telegram khi đã cấu hình, nếu không ghi nhận qua nhánh `NoOp Alert Logged` |

`n8n/import-workflows.sh` được dùng làm entrypoint: nhập và kích hoạt toàn bộ workflow JSON trước khi chạy `n8n start`.

## 3. Cấu trúc thư mục

```text
itasset-dxos-core/
├── .github/
│   ├── CODEOWNERS
│   └── workflows/ci.yml           # Core CI: Secret Scan (Gitleaks) + Validate Core Infrastructure
├── apisix/
│   ├── apisix.yaml                # Route, chặn /internal/*, CORS, rate limit, OIDC JWKS
│   └── config.yaml                # APISIX standalone (enable_admin: false)
├── docs/
│   ├── ARCHITECTURE.md            # Kiến trúc & sơ đồ luồng
│   └── screenshots/               # Ảnh 4 không gian H-P-D-I
├── keycloak/
│   └── realm-export.json          # Realm itasset-core: 4 role, 2 client, 4 user mẫu
├── n8n/
│   ├── import-workflows.sh        # Entrypoint: import + publish workflow rồi n8n start
│   └── workflows/                 # 01_dxos_event_router.json, 02_dxos_alert_dispatcher.json
├── postgres/
│   ├── 01_schema.sql              # pgcrypto, schema keycloak, 8 bảng
│   ├── 02_audit_trail.sql         # Hash chain SHA-256 + trigger bất biến
│   └── 03_rls_and_roles.sql       # Role DB + FORCE RLS
├── qa/spdx_audit_report.md        # Báo cáo kiểm tra SPDX
├── scripts/
│   ├── check_spdx.sh              # Kiểm tra header SPDX-License-Identifier: Apache-2.0
│   ├── start-all.sh               # Khởi động / dừng Core → Backend → Frontend (Linux, macOS)
│   ├── start-all.ps1              # Tương đương trên Windows PowerShell
│   └── verify_core.ps1            # Kiểm chứng nhanh Core (Windows)
├── .env.example                   # Biến môi trường mẫu
├── .gitattributes
├── CHANGELOG.md
├── CONTRIBUTING.md
├── THIRD_PARTY_LICENSES.md
├── docker-compose.yml             # 6 service + 3 Named Volumes trên dxos-net
├── LICENSE                        # Apache License 2.0
└── README.md
```

## 4. Hướng dẫn triển khai & Kiểm thử (Building From Source)

### 4.1. Yêu cầu môi trường

- Docker Engine `>= 24.0` và Docker Compose v2.
- RAM: tối thiểu 4 GB cho riêng Core (tổng giới hạn container khoảng 2,4 GB); 8 GB trở lên nếu chạy kèm Backend và profile `plugin-finops` (Qdrant + Ollama).
- Linux, macOS (Bash) hoặc Windows (PowerShell 5.1+).

### 4.2. Khởi chạy riêng Core

```bash
cp .env.example .env
docker compose up -d
```

> [!WARNING]
> Thay toàn bộ giá trị `changeme_*` (mật khẩu PostgreSQL, Keycloak, MinIO, `N8N_ENCRYPTION_KEY`, `KEYCLOAK_CLIENT_SECRET`) trước khi triển khai ngoài môi trường thử nghiệm. Không commit tệp `.env`. Khi đổi `client_secret` của `backend-service`, cập nhật đồng bộ ở Keycloak và `apisix/apisix.yaml`.

### 4.3. Khởi chạy toàn hệ thống (Core → Backend → Frontend)

`start-all` yêu cầu 3 kho `itasset-dxos-core`, `itasset-dxos-backend`, `itasset-dxos-frontend` nằm cùng thư mục cha. Script tự tạo `.env` từ `.env.example` nếu chưa có và chạy `docker compose up -d` lần lượt ở từng kho.

```bash
bash scripts/start-all.sh                 # Core + Backend + Frontend
bash scripts/start-all.sh --with-finops   # thêm profile plugin-finops (Qdrant, Ollama, plugin-finops-ai)
bash scripts/start-all.sh down            # dừng toàn bộ
```

```powershell
.\scripts\start-all.ps1                   # Core + Backend + Frontend
.\scripts\start-all.ps1 -WithFinOps       # thêm profile plugin-finops
.\scripts\start-all.ps1 -Down             # dừng toàn bộ
```

### 4.4. Kiểm tra Healthcheck sau khi khởi động

```bash
# 5 service healthy (postgres, keycloak, apisix, minio, n8n); minio-init Exited (0)
docker compose ps

# Gateway: kỳ vọng HTTP 200
curl -i http://localhost:9080/health

# Chặn API nội bộ: kỳ vọng HTTP 403
curl -i http://localhost:9080/api/v1/internal/requests/00000000-0000-0000-0000-000000000000/decision

# Keycloak OIDC discovery: kỳ vọng HTTP 200
curl -i http://localhost:8080/realms/itasset-core/.well-known/openid-configuration
```

Trên Windows có thể chạy `scripts/verify_core.ps1` (tham số `-GatewayBaseUrl`, mặc định `http://localhost:9080`).

Dựng lại từ đầu (xóa Named Volumes để `initdb` chạy lại): `docker compose down -v && docker compose up -d`.

### 4.5. Kiểm định CI/CD cục bộ

Workflow [`.github/workflows/ci.yml`](.github/workflows/ci.yml) chạy khi push hoặc Pull Request vào `dev`, `main` (quyền `contents: read`, hủy lượt chạy cũ trên nhánh không phải `main`):

| Job | Nội dung kiểm tra |
| :--- | :--- |
| `Secret Scan (Gitleaks)` | Quét rò rỉ khóa bí mật trong mã nguồn |
| `Validate Core Infrastructure` | Header SPDX; `docker compose config -q`; cú pháp JSON (`keycloak/realm-export.json`, `n8n/workflows/*.json`) và YAML (`apisix/*.yaml`, `docker-compose.yml`); sự hiện diện của 3 tệp SQL và script khởi động; `bash -n` |

```bash
bash scripts/check_spdx.sh
docker compose config -q
bash -n scripts/start-all.sh
```

### 4.6. Xử lý sự cố thường gặp

| Hiện tượng | Nguyên nhân | Cách xử lý |
| :--- | :--- | :--- |
| Container không bind được cổng | Cổng `5432`, `8080`, `9080`, `9000`, `9001`, `5678` đã bị chiếm | Đổi biến cổng tương ứng trong `.env` |
| Đổi mật khẩu PostgreSQL nhưng không đăng nhập được, hoặc script SQL không chạy lại | `initdb` chỉ chạy khi volume rỗng | `docker compose down -v && docker compose up -d` |
| API qua APISIX trả `502` sau khi Backend được tạo lại | APISIX lưu địa chỉ upstream cũ | `docker restart itasset-apisix` |

## 5. Liên kết hệ sinh thái & Giấy phép

### 5.1. Liên kết

| Repository | Liên kết |
| :--- | :--- |
| Core (Lớp 1) | https://github.com/Olympic-OpenSource/itasset-dxos-core |
| Backend (Lớp 3) | https://github.com/Olympic-OpenSource/itasset-dxos-backend |
| Frontend (Lớp 2) | https://github.com/Olympic-OpenSource/itasset-dxos-frontend |
| Tài liệu | https://github.com/Olympic-OpenSource/itasset-document · https://olympic-opensource.github.io/itasset-document/ |

### 5.2. Giấy phép

Mã nguồn, script SQL, cấu hình APISIX / Keycloak và workflow n8n do đội phát triển được phát hành theo [Apache License 2.0](LICENSE); các tệp nguồn và cấu hình mang header `SPDX-License-Identifier: Apache-2.0`. Các thành phần bên thứ ba chạy dưới dạng container nguyên bản:

| Thành phần | Image | Giấy phép gốc | Ghi chú |
| :--- | :--- | :--- | :--- |
| PostgreSQL 16 (`pgcrypto`) | `postgres:16-alpine` | PostgreSQL License | Không sửa đổi mã nguồn |
| Keycloak 25 | `quay.io/keycloak/keycloak:25.0` | Apache License 2.0 | Cấu hình qua realm JSON |
| Apache APISIX 3.9 | `apache/apisix:3.9.1-debian` | Apache License 2.0 | Cấu hình declarative |
| MinIO / MinIO Client | `pgsty/minio`, `pgsty/mc` | GNU AGPLv3 | Image cộng đồng build từ mã nguồn MinIO; tương tác qua S3 API và CLI |
| n8n | `n8nio/n8n:2.49.7` | Sustainable Use License | Công cụ ngoài, giao tiếp qua HTTP webhook; không nhúng vào sản phẩm Apache-2.0 |

Chi tiết tại [`THIRD_PARTY_LICENSES.md`](THIRD_PARTY_LICENSES.md).

### Định hướng phát triển (Roadmap)

Các hạng mục dưới đây **chưa có trên nhánh `main`**:

- Giao diện đăng nhập Keycloak tùy biến (theme) và cấu hình `KC_HOSTNAME` / redirect URI cho môi trường triển khai thực tế (HTTPS, tên miền).
- Reverse proxy HTTPS phía trước Frontend, Keycloak và APISIX cho triển khai trên máy chủ công khai.
- Chuyển Keycloak từ `start-dev` sang chế độ production.
