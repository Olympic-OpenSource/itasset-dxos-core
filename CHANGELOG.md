<!-- SPDX-License-Identifier: Apache-2.0 -->
# Changelog

Tất cả các thay đổi đáng chú ý của hệ thống **ITAsset & FinOps DX-OS (OLP PMNM 2026)** qua 3 kho lưu trữ (`itasset-dxos-core`, `itasset-dxos-backend`, `itasset-dxos-frontend`) được ghi nhận theo chuẩn [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) và quy tắc [Semantic Versioning](https://semver.org/).

## [1.2.0] - 2026-12-09

### Security Hardening & DX-OS 4 Technical Principles
- **WAF biên mạng & Bảo mật APISIX (`apisix/apisix.yaml`):** Bật plugin `uri-blocker` chặn SQLi/XSS/Path Traversal (`HTTP 403`), `response-rewrite` gắn Security Headers (`X-Content-Type-Options`, `Referrer-Policy`, `X-DXOS-Edge-WAF`), mở tuyến Zero-Trust `/ngsi-ld/v1/*` chuẩn ETSI NGSI-LD 1.8 và bổ sung origin `https://itasset.hou.edu.vn` vào CORS/CSP.
- **Khóa cổng nội bộ (P0-4) & Xác thực n8n → Plugin:** Ràng buộc các cổng nội bộ (`postgres:5432`, `minio:9000/9001`, `n8n:5678`) về `127.0.0.1` (`CORE_INTERNAL_BIND_HOST`), bổ sung header `X-DXOS-Webhook-Secret` riêng theo từng service (`IAM_WEBHOOK_SECRET`, `PROVISIONER_WEBHOOK_SECRET`) trong `n8n/workflows/01_dxos_event_router.json`.
- **Hồ dữ liệu lạnh & Kiểm dịch mã độc:** Khởi tạo thêm bucket `invoices` và `datalake-cold` trong `minio-init`; bổ sung dịch vụ tùy chọn `clamav/clamav:1.4` (`profiles: ["security-av"]`, GPL-2.0 độc lập qua TCP 3310) và tài liệu hóa đầy đủ trong `THIRD_PARTY_LICENSES.md`.
- **GitOps CI (`.github/workflows/gitops-verify.yml`):** Tự động kiểm định cấu hình hạ tầng khai báo (`docker-compose.yml`, `apisix.yaml`, `realm-export.json`, `n8n/workflows/*.json`, DDL Core v1.0.0 và SPDX headers).

## [1.1.0] - 2026-12-08

### Added & Changed
- **Bảo mật nhúng Metabase BI trên Apache APISIX (`apisix/apisix.yaml`):** Bổ sung route `metabase-embed` chỉ mở 4 đường dẫn đọc cần thiết (`/embed/*`, `/app/*`, `/api/embed/*`, `/api/session/properties`, phương thức `GET`/`HEAD`) và bộ lọc `serverless-post-function` (`header_filter`) thu hẹp `Content-Security-Policy: frame-ancestors *` của Metabase về đúng danh sách origin Frontend hợp lệ (`http://localhost:5173`, `http://localhost:3000`, `https://103.82.27.179.nip.io`).
- **Mở rộng CORS Production (`apisix/apisix.yaml`):** Bổ sung origin `https://103.82.27.179.nip.io` vào `allow_origins` của tuyến `backend-api-v1`.
- **Tài liệu & Tuân thủ Mã nguồn mở:** Bổ sung [`docs/METABASE_EMBED_SECURITY.md`](docs/METABASE_EMBED_SECURITY.md), đồng bộ `PyJWT 2.10.1` vào [`THIRD_PARTY_LICENSES.md`](THIRD_PARTY_LICENSES.md) và cập nhật báo cáo kiểm tra SPDX toàn hệ thống (**140/140** tệp đạt chuẩn `Apache-2.0`).
- **Bảo toàn Core `v1.0.0`:** Toàn bộ tệp `postgres/` (`01_schema.sql`, `02_audit_trail.sql`, `03_rls_and_roles.sql`), chính sách `FORCE RLS`, sổ cái SHA-256 và tag `v1.0.0` được giữ nguyên vẹn 100%.

## [1.0.0] - 2026-12-06

### Added & Changed
- **Hạ tầng Lớp 1 hoàn chỉnh trên mạng `dxos-net`:** PostgreSQL 16 (`postgres:16-alpine`), Keycloak 25 (`quay.io/keycloak/keycloak:25.0`), Apache APISIX 3.9 (`apache/apisix:3.9.1-debian` chế độ standalone), MinIO (`pgsty/minio` & `pgsty/mc`) và n8n 2.49.7 (`01_dxos_event_router`, `02_dxos_alert_dispatcher`) dùng Docker Named Volumes.
- **Bảo mật dữ liệu & kiểm toán bất biến:** PostgreSQL Row-Level Security fail-closed (`FORCE ROW LEVEL SECURITY` trên `assets`, `asset_requests`), phân tách role `itasset_admin`, `app_user` và `readonly_user` (cho Metabase BI); sổ cái kiểm toán chuỗi băm SHA-256 chống sửa/xóa (`02_audit_trail.sql`).
- **Tự động hóa & Giao diện SSO:** Kịch bản điều phối đa nền tảng `scripts/start-all.sh` / `scripts/start-all.ps1`, kiểm chứng `scripts/verify_core.ps1`, và theme đăng nhập Keycloak `itasset-dxos`.
- **CI/CD & Tuân thủ Apache-2.0:** Workflow GitHub Actions kiểm tra Gitleaks, `scripts/check_spdx.sh` (`SPDX-License-Identifier: Apache-2.0`), `docker compose config -q`, cú pháp JSON/YAML/Shell và chuẩn hóa `README.md`.

## [Unreleased] — Tài liệu PoF & Tổng hợp Kiểm định (Ngày 3–4)

### Added (`itasset-dxos-core` — Nhánh `docs/trung-pof-licenses` & `docs/trung-readme-arch`)
- Thêm [`THIRD_PARTY_LICENSES.md`](THIRD_PARTY_LICENSES.md) liệt kê đầy đủ container image (`PostgreSQL 16`, `Keycloak 25.0`, `Apache APISIX 3.9.1`, `MinIO`, `n8n 2.49.7`, `Metabase`, `Qdrant`, `Ollama`), thư viện Python (`pip`) và thư viện Frontend (`npm`) kèm phiên bản, hình thức dùng độc lập và giấy phép.
- Thêm [`CONTRIBUTING.md`](CONTRIBUTING.md) quy chuẩn 3 kho lưu trữ, `CODEOWNERS`, header `SPDX-License-Identifier: Apache-2.0`, Unix LF và quy trình Pull Request.
- Thêm [`qa/spdx_audit_report.md`](qa/spdx_audit_report.md) ghi nhận kết quả kiểm tra **76/76** tệp nguồn/cấu hình trên cả 3 kho (0 tệp thiếu SPDX header).
- Thêm [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) với sơ đồ tháp 3 tầng DX-OS Open-Core và luồng dữ liệu H-P-D-I bằng Mermaid.
- Thêm `CHANGELOG.md` và cập nhật [`README.md`](README.md) bổ sung bài toán Shadow IT / Cloud Waste, mục đích cấp phép Apache 2.0 và liên kết tài liệu PoF.

### Added (`itasset-dxos-backend` — Nhánh `data/trung-policies-rag` & `docs/trung-data-licenses`)
- Bổ sung 3 tài liệu RAG song ngữ có cấu trúc Heading cho Qdrant tại `data/policies/`:
  - `iso27001_a926_access_revocation.md` (ISO/IEC 27001 A.9.2.6 & quy trình Kill-switch).
  - `finops_budget_policy.md` (giới hạn ngân sách phòng ban, CPU `< 5% / 14 ngày`, SaaS `> 30 ngày`).
  - `shadow_it_guidelines.md` (4 dấu hiệu Shadow IT & quy trình xử lý H-P-D-I).
- Hoàn thiện `data/DATA_LICENSES.md` tổng hợp nguồn gốc, URL sống, giấy phép (`CC-BY 4.0`, `MIT`, `Public Domain`), quy tắc ánh xạ 7 SKU Azure và cam kết `0 PII`.

---

## [0.3.0] — Ngày 2–3: Tích hợp Dữ liệu Mở, Hardening & Cổng H-P-D-I

### Added & Changed (`itasset-dxos-core` — `dev` / PR #5, #6, #7)
- Bổ sung workflow `n8n` tự động import khi khởi động (`n8n/import-workflows.sh`, `01_dxos_event_router.json`, `02_dxos_alert_dispatcher.json`).
- Chuyển sang Named Volumes (`itasset_dxos_pg_data`, `itasset_dxos_minio_data`, `itasset_dxos_n8n_data`), chuyển sang `pgsty/minio` & `pgsty/mc`, đồng bộ `.env.example` và bổ sung README kỹ thuật Lớp 1.

### Added & Changed (`itasset-dxos-backend` — `origin/dev` / PR #4, #5)
- Hoàn thiện bộ dữ liệu mở đã làm sạch tại `data/processed/`:
  - `server_traces_sample.csv` (100 VM thật từ Azure Public Dataset v1 CC-BY 4.0, 5.892 dòng chuẩn RFC3339, 20 Zombie VM `< 5% CPU`).
  - `cloud_pricing.csv` (2.756 dòng AWS từ Vantage MIT + 41 dòng Azure từ Azure Retail Prices API, khớp 100/100 VM).
  - `saas_catalog.csv` (10 phần mềm SaaS phổ biến chuẩn DoD).
- Bổ sung 3 tài liệu quy chế NIST/FinOps (`nist_sp800_53_ac2.md`, `finops_idle_resources_policy.md`, `saas_license_governance.md`) cùng `scripts/fetch_and_prepare_open_data.py` và `scripts/audit_nv18_csv.py`.

### Added & Changed (`itasset-dxos-frontend` — `feat/ui-selfservice` / PR #7)
- Hoàn thiện cổng `[H]` Self-service (`MyAssets`, `RequestForm` kiểm tra TTL `<= 14`, CPU `<= 4`, RAM `<= 4096`), cổng `[P]` (`Approvals`, `StaffOffboard`, `AuditLedger` xác minh chuỗi băm SHA-256).
- Thêm hướng dẫn & mẫu thẻ duyệt/cảnh báo Telegram Bot tại `integrations/chat-bot/` (`bot_setup_guide.md`, `message_templates.json`).
- Bổ sung unit test Vitest cho validation TTL/Reject/Offboard/Audit verify và đồng bộ `check_spdx.sh`.

---

## [0.2.0] — Ngày 1–2: Lõi Headless Open-Core, Backend Poka-yoke & SSO Frontend

### Added (`itasset-dxos-core` — PR #2, #3)
- Dựng stack Lớp 1 trong `docker-compose.yml`: PostgreSQL 16 (`01_schema.sql`, `02_audit_trail.sql` SHA-256 + `pg_advisory_xact_lock`, `03_rls_and_roles.sql` `FORCE RLS`), Keycloak 25 (`realm-export.json` với 4 vai trò `Staff`, `Lead`, `IT_Admin`, `FinOps`), Apache APISIX 3.9 standalone (`block-internal-api` 403, `limit-count`, OIDC JWKS), MinIO và n8n.
- Thêm `scripts/start-all.sh`, `scripts/start-all.ps1`, `scripts/verify_core.ps1`, `scripts/check_spdx.sh` và GitHub Actions CI (`.github/workflows/ci.yml`).

### Added (`itasset-dxos-backend` — PR #2, #3)
- Xây dựng FastAPI Core API (`app/main.py`, `app/auth.py`) với luật chặn Poka-yoke (`422`), RLS context, sổ cái SHA-256, `/api/v1/users`, `/api/v1/assets`, `/api/v1/requests`, `/api/v1/hr/offboard/{user_id}`, `/api/v1/audit/verify`, `/api/v1/internal/*` (`X-Internal-Token`), và fallback offline cho FinOps.
- Xây dựng 2 microservice plugin độc lập: `plugins/iam-lifecycle` (`:8001`) và `plugins/infra-provisioner` (`:8002`).
- Thêm kiểm thử đơn vị Pytest (`tests/test_api_poka_yoke.py`), `docs/mock_responses.json` và GitHub Actions CI.

### Added (`itasset-dxos-frontend` — PR #2, #3)
- Khởi tạo ứng dụng React 19 + TypeScript + Vite + Tailwind CSS v4, tích hợp Keycloak SSO (`PKCE S256`), `ProtectedRoute` phân quyền RBAC và Axios API client.
- Thiết lập Vitest, Oxlint, `.gitattributes` (LF), `CODEOWNERS` và CI kiểm tra `SPDX-License-Identifier: Apache-2.0`.

---

## [0.1.0] — Ngày 1: Khởi tạo 3 Kho Lưu trữ Monorepo / Multi-repo
- Khởi tạo `itasset-dxos-core`, `itasset-dxos-backend`, `itasset-dxos-frontend` với giấy phép **Apache License 2.0** (`LICENSE`), `.gitignore`, `.env.example` và `.github/CODEOWNERS`.
