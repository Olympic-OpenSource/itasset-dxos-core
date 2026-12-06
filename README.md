<!-- SPDX-License-Identifier: Apache-2.0 -->

# ITAsset & FinOps DX-OS — Layer 1: Headless Open-Core

[![License](https://img.shields.io/badge/License-Apache--2.0-blue.svg)](LICENSE)
[![Architecture](https://img.shields.io/badge/Architecture-H--P--D--I-0ea5e9.svg)](#1-kiến-trúc-tổng-thể-lớp-1-h-p-d-i)
[![Docker Compose](https://img.shields.io/badge/Docker%20Compose-v2-2496ed.svg)](#4-hướng-dẫn-triển-khai--kiểm-chứng-nhanh-15-minute-judge-verification)
[![Core CI](https://img.shields.io/badge/Core%20CI-Validated-16a34a.svg)](#6-kiểm-định-cicd--vệ-sinh-mã-nguồn-quality-gates)

**`itasset-dxos-core`** là **Lớp 1 (Headless Open-Core)** đóng vai trò hạ tầng lõi độc lập về danh tính, cổng bảo mật API, sổ cái kiểm toán bất biến, lưu trữ đối tượng và điều phối sự kiện cho nền tảng quản trị tài sản CNTT & tối ưu chi phí doanh nghiệp **ITAsset & FinOps DX-OS** (OLP PMNM 2026).

### Bài toán & Mục tiêu (Shadow IT & Cloud Waste)
- **Shadow IT & Tài sản Vô chủ:** Nhân sự nghỉ việc hoặc dự án kết thúc để lại tài khoản SSO, máy ảo Cloud và bản quyền SaaS không được thu hồi kịp thời, gây rủi ro an ninh mạng và rò rỉ chi phí.
- **Cloud & SaaS Waste:** Máy chủ cấu hình dư thừa (`CPU < 5%` kéo dài 14 ngày) và ghế SaaS không sử dụng (`> 30 ngày`) làm đội chi phí vận hành.
- **Giải pháp DX-OS Open-Core (H-P-D-I):** Kết hợp khóa định danh tức thì (Keycloak Kill-switch), cấp phát theo hạn mức Poka-yoke & TTL, sổ cái SHA-256 bất biến, trực quan hóa BI và trợ lý FinOps AI chạy cục bộ (Ollama + Qdrant), hướng tới mục tiêu **tiết kiệm 25%–30% chi phí Cloud/SaaS** mà không phụ thuộc nhà cung cấp độc quyền.

### Mục đích cấp phép (Apache License 2.0)
Dự án được công bố công khai dưới giấy phép **Apache License 2.0** (chuẩn OSI) nhằm phục vụ cộng đồng, doanh nghiệp vừa và nhỏ và cơ quan nhà nước tự triển khai, kiểm toán bảo mật minh bạch, mở rộng plugin mà không bị khóa chặt (*vendor lock-in*). Toàn bộ tệp mã nguồn và cấu hình tự viết đều gắn tiêu đề `SPDX-License-Identifier: Apache-2.0`.

Trong kiến trúc mô-đun **3 kho lưu trữ tách biệt**:
1. **`itasset-dxos-core` (Lớp 1 — Kho này):** Hạ tầng nền headless gồm PostgreSQL 16 (Ledger SHA-256 + RLS), Keycloak 25, Apache APISIX 3.9, MinIO Object Storage và n8n Workflow Engine dùng chung mạng Docker `dxos-net`.
2. **`itasset-dxos-backend` (Lớp 3 — Domain API & Plugins):** FastAPI (`itasset-backend` cổng `8000`) cùng các plugin cắm/rút nóng (`plugin-iam-lifecycle` `:8001`, `plugin-infra-provisioner` `:8002`, `plugin-finops-ai` `:8003`, `qdrant` `:6333`, `ollama` `:11434`) và bộ dữ liệu mở `/data/`.
3. **`itasset-dxos-frontend` (Lớp 2 — Giao diện H-P-D-I & BI):** Cổng web React/TypeScript kết nối Keycloak PKCE S256, gọi API qua APISIX Gateway, cùng cấu hình Metabase BI và mẫu Bot phê duyệt Telegram.

### Tài liệu & Hồ sơ Pháp lý Dự án
- [Trang Tài liệu Dự án (GitHub Pages)](https://olympic-opensource.github.io/itasset-document/)
- [Kiến trúc Chi tiết & Sơ đồ Luồng Dữ liệu Mermaid (`docs/ARCHITECTURE.md`)](docs/ARCHITECTURE.md)
- [Lịch sử Thay đổi (`CHANGELOG.md`)](CHANGELOG.md)
- [Giấy phép Phần mềm & Thư viện Bên thứ ba (`THIRD_PARTY_LICENSES.md`)](THIRD_PARTY_LICENSES.md)
- [Hướng dẫn Đóng góp (`CONTRIBUTING.md`)](CONTRIBUTING.md)
- [Báo cáo Kiểm định SPDX Header (`qa/spdx_audit_report.md`)](qa/spdx_audit_report.md)

### Minh họa 4 Không gian H-P-D-I *(NV-17)*
Ảnh chụp màn hình giao diện thực tế được lưu tập trung tại [`docs/screenshots/`](docs/screenshots/):
- `[H]` Cổng Self-service tài sản & đơn xin cấp phát có chặn Poka-yoke ([`space-h-selfservice.png`](docs/screenshots/space-h-selfservice.png)).
- `[P]` Trung tâm Phê duyệt, Offboarding Kill-switch & Sổ cái SHA-256 ([`space-p-process.png`](docs/screenshots/space-p-process.png)).
- `[D]` Bảng điều khiển Phân tích Chi phí & Analytics ([`space-d-analytics.png`](docs/screenshots/space-d-analytics.png)).
- `[I]` Trợ lý FinOps AI cắm nóng & Thu hồi 1 chạm ([`space-i-finops-ai.png`](docs/screenshots/space-i-finops-ai.png)).

### Mục lục nhanh
- [1. Kiến trúc Tổng thể Lớp 1 (H-P-D-I)](#1-kiến-trúc-tổng-thể-lớp-1-h-p-d-i)
- [2. Danh mục Dịch vụ, Cổng, Named Volumes & Tài nguyên](#2-danh-mục-dịch-vụ-cổng-named-volumes--tài-nguyên)
- [3. Tài khoản Mẫu & Phân quyền RBAC](#3-tài-khoản-mẫu--phân-quyền-rbac)
- [4. Hướng dẫn Triển khai & Kiểm chứng Nhanh (15-Minute Judge Verification)](#4-hướng-dẫn-triển-khai--kiểm-chứng-nhanh-15-minute-judge-verification)
- [5. Cơ chế Bảo mật, Toàn vẹn Dữ liệu & Kiến trúc Phòng thủ](#5-cơ-chế-bảo-mật-toàn-vẹn-dữ-liệu--kiến-trúc-phòng-thủ)
- [6. Kiểm định CI/CD & Vệ sinh Mã nguồn (Quality Gates)](#6-kiểm-định-cicd--vệ-sinh-mã-nguồn-quality-gates)
- [7. Bản quyền Mở & Ranh giới Pháp lý PoF](#7-bản-quyền-mở--ranh-giới-pháp-lý-pof)
- [8. Đóng góp & Khắc phục sự cố nhanh (Troubleshooting)](#8-đóng-góp--khắc-phục-sự-cố-nhanh-troubleshooting)

---

## 1. Kiến trúc Tổng thể Lớp 1 (H-P-D-I)

```text
+-----------------------------------------------------------------------------+
|                        Client (Web UI / CLI / API Caller)                   |
+--------------------------------------+--------------------------------------+
                                       | HTTP + Bearer JWT (OIDC / PKCE S256)
                                       v
+-----------------------------------------------------------------------------+
|                 Apache APISIX API Gateway (:9080) [dxos-net]                |
|  - GET /health -> 200 {"status": "ok", "service": "itasset-apisix"}         |
|  - /api/v1/internal/* (priority 100, access) -> BLOCK HTTP 403              |
|  - /api/v1/* -> CORS + Limit-Count (100 req/60s, 429) + OIDC JWKS Bearer    |
+--------------------+-----------------------------------+--------------------+
                     | /api/v1/*                         | Discovery / JWKS
                     v                                   v
+--------------------------------------+   +----------------------------------+
|   Layer 3: Backend & Plugins         |   |      Keycloak IAM (:8080)        |
|   itasset-backend (:8000)            |   |  Realm: itasset-core             |
|   plugins (:8001, :8002, :8003)      |   |  frontend-web (Public PKCE S256) |
|                                      |   |  backend-service (Confidential)  |
+-----+----------------+-----------+---+   +----------------+-----------------+
      |                |           |                        |
      | S3 API         | Webhook   | app_user (RLS)         | schema keycloak
      v                v           +------------------------+
+-----------+ +-------------------------+                   v
| MinIO S3  | | n8n Automation (:5678)  |  +----------------------------------+
| API :9000 | | - 01_event_router       |  |  PostgreSQL 16 (:5432)           |
| UI  :9001 | |   -> plugins :8001/:8002|  |  - public: 8 tables + pgcrypto   |
| policies, | | - 02_alert_dispatcher   |  |  - SHA-256 Ledger (append-only)  |
| finops-   | |   -> Telegram (optional)|  |  - FORCE RLS (assets/requests)   |
| reports   | +-------------------------+  |  - keycloak schema (isolated)    |
+-----------+                              +----------------------------------+
```

### Cấu trúc thư mục thực tế của kho lưu trữ

```text
itasset-dxos-core/
├── .github/
│   ├── CODEOWNERS
│   └── workflows/
│       └── ci.yml                       # GitHub Actions Core CI
├── apisix/
│   ├── apisix.yaml                      # Định tuyến, chặn /internal/*, rate-limit, OIDC JWKS
│   └── config.yaml                      # Cấu hình Apache APISIX chế độ standalone
├── keycloak/
│   └── realm-export.json                # Realm itasset-core, 4 roles, 2 clients, 4 user mẫu
├── n8n/
│   ├── import-workflows.sh              # Tự động import & kích hoạt workflow khi khởi động
│   └── workflows/
│       ├── 01_dxos_event_router.json    # Định tuyến sự kiện Backend -> Plugins / Telegram
│       └── 02_dxos_alert_dispatcher.json# Điều phối cảnh báo bảo mật / FinOps
├── postgres/
│   ├── 01_schema.sql                    # pgcrypto, schema keycloak, 8 bảng nghiệp vụ
│   ├── 02_audit_trail.sql               # Khóa tuần tự + trigger băm chuỗi SHA-256 bất biến
│   └── 03_rls_and_roles.sql             # Tách role itasset_admin / app_user / readonly_user + RLS
├── scripts/
│   ├── check_spdx.sh                    # Kiểm tra header SPDX-License-Identifier: Apache-2.0
│   ├── start-all.sh                     # Khởi động/dừng 3 lớp trên Linux/macOS
│   ├── start-all.ps1                    # Khởi động/dừng 3 lớp trên Windows PowerShell
│   └── verify_core.ps1                  # Kịch bản kiểm chứng nhanh Core trên Windows
├── .env.example                         # Mẫu biến môi trường mặc định khớp docker-compose.yml
├── .gitattributes                       # Chuẩn hóa LF
├── docker-compose.yml                   # 6 service Lớp 1 + 3 Named Volumes trên mạng dxos-net
├── LICENSE                              # Apache License 2.0
└── README.md
```

---

## 2. Danh mục Dịch vụ, Cổng, Named Volumes & Tài nguyên

Tất cả container dùng chung bridge network `dxos-net` và **Docker Named Volumes** (không dùng host bind-mount cho dữ liệu ghi nhằm tránh lỗi quyền NTFS và lỗi PostgreSQL bỏ qua `initdb`):

| Service | Container Name | Docker Image (Pinned Tag) | Cổng Host | RAM Limit | Named Volume / Mount | Thông tin đăng nhập mặc định (`.env.example`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **`postgres`** | `itasset-postgres` | `postgres:16-alpine` | `5432` | `512M` | `pg_data` (`itasset_dxos_pg_data`) + `postgres/*.sql` (`:ro`) | DB: `itasset_dxos`<br>Admin: `itasset_admin` / `changeme_postgres_admin_password`<br>App (RLS): `app_user` / `changeme_postgres_app_password`<br>BI Read-only: `readonly_user` / `changeme_postgres_readonly_password` |
| **`keycloak`** | `itasset-keycloak` | `quay.io/keycloak/keycloak:25.0` | `8080` | `768M` | `./keycloak/realm-export.json` (`:ro`), lưu DB ở schema `keycloak` | Console: `admin` / `changeme_keycloak_admin_password` |
| **`apisix`** | `itasset-apisix` | `apache/apisix:3.9.1-debian` | `9080` | `256M` | `./apisix/config.yaml`, `./apisix/apisix.yaml` (`:ro`) | Gateway proxy cổng `9080` (chế độ standalone `enable_admin: false` trong `apisix/config.yaml`, không mở cổng Admin `9180` ra host) |
| **`minio`** | `itasset-minio` | `pgsty/minio:RELEASE.2026-08-04T00-00-00Z` | `9000` (API)<br>`9001` (UI) | `256M` | `minio_data` (`itasset_dxos_minio_data`) | `minioadmin` / `changeme_minio_root_password` |
| **`minio-init`** | `itasset-minio-init` | `pgsty/mc:RELEASE.2026-11-12T00-00-00Z` | — | `128M` | Khởi tạo 2 bucket `policies` & `finops-reports` rồi thoát (`Exit 0`) | Dùng `MINIO_ROOT_USER` / `MINIO_ROOT_PASSWORD` |
| **`n8n`** | `itasset-n8n` | `n8nio/n8n:2.49.7` | `5678` | `512M` | `n8n_data` (`itasset_dxos_n8n_data`) + `n8n/workflows` (`:ro`) | Basic Auth: `n8n_admin` / `changeme_n8n_password`<br>`N8N_ENCRYPTION_KEY=changeme_n8n_encryption_key` |

> **Lưu ý biến cấu hình trong `.env.example`:** Các biến `KEYCLOAK_DB_SCHEMA`, `TELEGRAM_BOT_TOKEN` và `TELEGRAM_CHAT_ID` đã được khai báo sẵn trong `.env.example` (để trống `TELEGRAM_BOT_TOKEN=` và `TELEGRAM_CHAT_ID=` khi chạy demo offline).

---

## 3. Tài khoản Mẫu & Phân quyền RBAC

Realm `itasset-core` được nhập tự động từ [`keycloak/realm-export.json`](keycloak/realm-export.json) với **4 vai trò** và **4 tài khoản mẫu** (không lưu thông tin phòng ban trong Keycloak — ánh xạ phòng ban được quản lý ở bảng `users` trong PostgreSQL):

| Username | Mật khẩu | Email | Họ tên hiển thị | Vai trò (`realmRoles`) | Phạm vi quyền trong hệ thống |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`staff01`** | `123456` | `staff01@itasset.local` | `Staff User` | `Staff` | Truy cập Self-Service `[H]`: xem tài sản của bản thân/phòng ban và gửi yêu cầu cấp phát tuân thủ Poka-yoke |
| **`lead01`** | `123456` | `lead01@itasset.local` | `Department Lead` | `Lead` | Toàn bộ quyền `[H]` + phê duyệt/từ chối yêu cầu trong phạm vi phòng ban tại `[P]` |
| **`admin01`** | `123456` | `admin01@itasset.local` | `IT Admin` | `IT_Admin` | Quản trị toàn cục tài sản, xử lý HR Offboarding (kill-switch), truy cập `[H]` và `[P]`, kích hoạt quét FinOps |
| **`finops01`** | `123456` | `finops01@itasset.local` | `FinOps Analyst` | `FinOps` | Truy cập Analytics `[D]` và FinOps AI `[I]`, kích hoạt quét tối ưu chi phí và thực thi thu hồi khuyến nghị |

### OIDC Clients trong `keycloak/realm-export.json`
- **`frontend-web`:** Public client (`publicClient: true`), bắt buộc **`PKCE S256`**, `redirectUris` gồm `http://localhost:5173/*` và `http://localhost:3000/*`, `webOrigins` gồm `http://localhost:5173`, `http://localhost:3000`, `+`.
- **`backend-service`:** Confidential client (`publicClient: false`, `serviceAccountsEnabled: true`), được APISIX sử dụng cho plugin `openid-connect` (`bearer_only: true`, `use_jwks: true`).

---

## 4. Hướng dẫn Triển khai & Kiểm chứng Nhanh (15-Minute Judge Verification)

### Yêu cầu môi trường
- **Docker Engine** `>= 24.0` và **Docker Compose v2** (`docker compose version`).
- **RAM khả dụng khuyến nghị:** tối thiểu `4 GB` cho riêng Lớp 1 (`~2.3 GB` giới hạn tổng các container Core), hoặc `8 GB+` nếu chạy kèm Lớp 3 + FinOps AI (`ollama` + `qdrant`).
- Hệ điều hành hỗ trợ: Linux, macOS (Bash) hoặc Windows (PowerShell 5.1+ / 7+).

### Cách 1: Khởi động toàn stack 1 chạm (khuyên dùng khi đặt 3 repo cùng thư mục cha)

**Trên Linux / macOS (`scripts/start-all.sh`):**

```bash
# 1. Khởi động cơ bản (Core + Backend + Frontend nếu có docker-compose.yml)
bash scripts/start-all.sh

# 2. Khởi động kèm profile plugin-finops (Qdrant + Ollama + plugin-finops-ai)
bash scripts/start-all.sh --with-finops

# 3. Tắt toàn bộ các lớp dịch vụ
bash scripts/start-all.sh down
```

**Trên Windows PowerShell (`scripts/start-all.ps1`):**

```powershell
# 1. Khởi động cơ bản (Core + Backend + Frontend nếu có docker-compose.yml)
.\scripts\start-all.ps1

# 2. Khởi động kèm profile plugin-finops
.\scripts\start-all.ps1 -WithFinOps

# 3. Tắt toàn bộ các lớp dịch vụ
.\scripts\start-all.ps1 -Down
```

### Cách 2: Chạy độc lập riêng Lớp 1 Core

```bash
cp .env.example .env && docker compose up -d
```

### Kiểm chứng nhanh sau khi khởi động

```bash
# 1. Kiểm tra trạng thái container (5 service chính đạt healthy, minio-init Exited 0)
docker compose ps

# 2. Kiểm tra APISIX Gateway /health (kỳ vọng HTTP 200 JSON)
curl -i http://localhost:9080/health
# Kết quả kỳ vọng: {"status":"ok","service":"itasset-apisix"}

# 3. Kiểm tra lớp chặn Internal API qua cổng công khai (kỳ vọng HTTP 403)
curl -i http://localhost:9080/api/v1/internal/requests/00000000-0000-0000-0000-000000000000/decision
# Kết quả kỳ vọng: HTTP/1.1 403 Forbidden
```

### Dựng lại sạch hoàn toàn từ đầu (Reset Named Volumes để kiểm thử InitDB)

```bash
docker compose down -v && docker compose up -d
```

---

## 5. Cơ chế Bảo mật, Toàn vẹn Dữ liệu & Kiến trúc Phòng thủ

1. **Sổ cái kiểm toán bất biến SHA-256 (`postgres/02_audit_trail.sql`):**
    - Trước mỗi lệnh `INSERT` vào `asset_audit_trail`, trigger `trg_audit_trail_compute_hash` gọi `pg_advisory_xact_lock(hashtext('asset_audit_trail_hash_chain'))` để khóa tuần tự các giao dịch đồng thời, chống phân nhánh chuỗi băm.
    - Hàm `fn_audit_trail_compute_hash()` nối chuỗi chuẩn (`prev_hash` mặc định `'GENESIS'`, `event_id`, `asset_id`, `actor_id`, `actor_username`, `action`, `entity_type`, `entity_id`, `payload`, `created_at` UTC) và tính `current_hash` bằng `ENCODE(DIGEST(..., 'sha256'), 'hex')` (`pgcrypto`).
    - Trigger `trg_audit_trail_immutable` (`BEFORE UPDATE OR DELETE`) chặn mọi thao tác sửa/xóa với mã lỗi `insufficient_privilege`.
2. **Cách ly dữ liệu đa tầng RLS Fail-Closed (`postgres/03_rls_and_roles.sql`):**
    - Tách 3 vai trò DB: `itasset_admin` (quản trị/migration), `app_user` (`NOSUPERUSER NOCREATEDB NOCREATEROLE NOBYPASSRLS`, chỉ được `SELECT, INSERT` trên `asset_audit_trail`), và `readonly_user` (chỉ đọc cho Metabase BI).
    - Bật `ENABLE ROW LEVEL SECURITY` và `FORCE ROW LEVEL SECURITY` trên `assets` và `asset_requests`. Phiên kết nối của `app_user` buộc phải nạp GUC `app.current_role` và `app.current_department_id`; nếu bỏ trống GUC sẽ mặc định từ chối trả về 0 dòng (**fail-closed**).
3. **Phòng thủ cửa ngõ API Gateway (`apisix/apisix.yaml`):**
    - Route `block-internal-api` đặt tại `/api/v1/internal/*` với **`priority: 100`** ở pha `access` trả về ngay **HTTP 403** để ngăn bên ngoài gọi trực tiếp các endpoint nội bộ của plugin.
    - Route `backend-api-v1` (`/api/v1/*`) áp đặt đồng thời `cors`, `limit-count` (**100 request / 60 giây** theo `remote_addr`, quá ngưỡng trả `429`), và `openid-connect` (`bearer_only: true`, `use_jwks: true` tới Keycloak).
4. **Điều phối sự kiện bất đồng bộ (`n8n/workflows/`):**
    - `01_dxos_event_router.json` (Webhook `POST /webhook/itasset-events`): định tuyến `asset.provision.approved` sang `plugin-infra-provisioner:8002`, `hr.employee.offboarded` sang `plugin-iam-lifecycle:8001`, và `asset.request.created` gửi thông báo Telegram (nếu cấu hình `TELEGRAM_BOT_TOKEN` & `TELEGRAM_CHAT_ID`).
    - `02_dxos_alert_dispatcher.json` (Webhook `POST /webhook/itasset-alerts`): chuyển cảnh báo tới Telegram khi có cấu hình env hoặc ghi nhận qua nhánh `NoOp Alert Logged` khi chạy offline.

---

## 6. Kiểm định CI/CD & Vệ sinh Mã nguồn (Quality Gates)

Workflow [`.github/workflows/ci.yml`](.github/workflows/ci.yml) tự động chạy khi push hoặc mở Pull Request vào `dev` / `main`:
- Kiểm tra header bản quyền `SPDX-License-Identifier: Apache-2.0` trên toàn bộ tệp mã nguồn và cấu hình.
- Tạo `.env` từ `.env.example` và xác thực cú pháp `docker compose config -q`.
- Kiểm tra hợp lệ JSON (`keycloak/realm-export.json`) và YAML (`apisix/config.yaml`, `apisix/apisix.yaml`, `docker-compose.yml`).
- Xác nhận đủ 5 tệp bắt buộc (`postgres/01_schema.sql`, `postgres/02_audit_trail.sql`, `postgres/03_rls_and_roles.sql`, `scripts/start-all.sh`, `scripts/start-all.ps1`) và kiểm tra cú pháp shell.

Chạy kiểm định cục bộ trước khi commit:

```bash
bash scripts/check_spdx.sh
docker compose config -q
bash -n scripts/start-all.sh
```

---

## 7. Bản quyền Mở & Ranh giới Pháp lý PoF

Toàn bộ mã nguồn, kịch bản SQL, cấu hình API Gateway/IAM, workflow JSON định nghĩa bởi đội ngũ và tệp điều phối trong kho lưu trữ `itasset-dxos-core` được phát hành dưới giấy phép **[Apache License 2.0](LICENSE)** (100% tệp nguồn/cấu hình gắn thẻ `SPDX-License-Identifier: Apache-2.0`).

### Minh bạch giấy phép thành phần bên thứ ba

| Thành phần | Image sử dụng | Giấy phép gốc | Ghi chú tích hợp |
| :--- | :--- | :--- | :--- |
| PostgreSQL 16 (+ `pgcrypto`) | `postgres:16-alpine` | PostgreSQL License | Chạy container chuẩn, không chỉnh sửa mã nguồn PostgreSQL |
| Keycloak 25 | `quay.io/keycloak/keycloak:25.0` | Apache License 2.0 | Chạy container chuẩn, cấu hình realm qua JSON |
| Apache APISIX 3.9 | `apache/apisix:3.9.1-debian` | Apache License 2.0 | Chạy container chuẩn, cấu hình route declarative |
| MinIO & MinIO Client (`mc`) | `pgsty/minio:RELEASE.2026-08-04T00-00-00Z`<br>`pgsty/mc:RELEASE.2026-11-12T00-00-00Z` | GNU AGPLv3 | Image build cộng đồng từ mã nguồn MinIO (do kho `minio/minio` & `minio/mc` trên Docker Hub đã ngừng phân phối công khai), tương tác qua S3 API / CLI |
| n8n Workflow Engine | `n8nio/n8n:2.49.7` | Sustainable Use License | Công cụ điều phối workflow bên ngoài qua HTTP webhook |

**Ranh giới pháp lý:** Các thành phần PostgreSQL, Keycloak, Apache APISIX dùng **Official / Upstream Docker Images nguyên bản**, riêng MinIO dùng image cộng đồng (`pgsty/minio` & `pgsty/mc`) thay thế sau khi kho Docker Hub chính thức của MinIO ngừng cung cấp public pull — không sửa đổi mã nguồn lõi bên thứ ba trong repo đội thi. Riêng `n8n` chỉ đóng vai trò công cụ điều phối workflow bên ngoài giao tiếp qua HTTP webhook — không nhúng, liên kết tĩnh hay đóng gói mã nguồn `n8n` vào sản phẩm cấp phép Apache-2.0 của đội thi.

---

## 8. Đóng góp & Khắc phục sự cố nhanh (Troubleshooting)

1. **Xung đột cổng Host (`5432`, `8080`, `9080`, `9000`, `9001`, `5678`):**
    - Nếu máy đã có PostgreSQL/service cục bộ chiếm cổng, mở `.env` và đổi các biến `POSTGRES_PORT`, `KEYCLOAK_PORT`, `APISIX_PORT`, `MINIO_API_PORT`, `MINIO_CONSOLE_PORT` hoặc `N8N_PORT` trước khi chạy `docker compose up -d`.
2. **PostgreSQL bỏ qua script `01_schema.sql`–`03_rls_and_roles.sql` hoặc đổi mật khẩu nhưng không đăng nhập được:**
    - Khi đổi mật khẩu trong `.env` sau lần khởi tạo đầu tiên, cần dừng stack và xóa Named Volume cũ (`docker compose down -v && docker compose up -d`) để `initdb` chạy lại sạch sẽ. Luôn nhớ tắt stack cũ (`docker compose down`) trước khi chuyển từ bind-mount cũ sang Named Volumes.
3. **Bảo mật khi triển khai ngoài môi trường demo:**
    - Thay toàn bộ các mật khẩu mẫu `changeme_*` và `N8N_ENCRYPTION_KEY` trong `.env` (không commit `.env` lên Git), đồng thời thay đổi `client_secret` của `backend-service` đồng bộ giữa Keycloak và `apisix/apisix.yaml`.
