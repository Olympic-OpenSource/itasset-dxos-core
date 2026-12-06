<!-- SPDX-License-Identifier: Apache-2.0 -->
# Giấy phép Phần mềm & Thư viện Bên thứ ba (`THIRD_PARTY_LICENSES.md`)

Tài liệu này liệt kê đầy đủ các phần mềm hạ tầng, container image, thư viện lập trình và mô hình trí tuệ nhân tạo bên thứ ba được sử dụng trong toàn bộ hệ sinh thái **ITAsset & FinOps DX-OS (OLP PMNM 2026)** gồm 3 kho mã nguồn (`itasset-dxos-core`, `itasset-dxos-backend`, `itasset-dxos-frontend`).

## Nguyên tắc Tuân thủ Mã nguồn mở (PoF-02 & PoF-05)
- Toàn bộ mã nguồn do đội thi tự viết được phát hành dưới giấy phép **Apache License 2.0** (`SPDX-License-Identifier: Apache-2.0`).
- Đội thi **không sao chép, nhúng trực tiếp hoặc chỉnh sửa mã nguồn gốc** của bất kỳ phần mềm bên thứ ba nào vào kho mã nguồn dự án.
- Các dịch vụ hạ tầng chạy dưới dạng **Docker image độc lập** (giao tiếp qua HTTP/REST, OIDC, S3 API, SQL, Webhook), còn các thư viện ứng dụng được cài đặt tự động qua `pip` (`requirements.txt`) và `npm` (`package-lock.json`).

---

## 1. Phần mềm Hạ tầng & Dịch vụ Container Độc lập (Tầng Core, BI & AI)

| Thành phần | Image / Phiên bản tham chiếu | Kho lưu trữ sử dụng | Hình thức sử dụng | Giấy phép gốc |
|---|---|---|---|---|
| **PostgreSQL** | `postgres:16-alpine` | `itasset-dxos-core` | Docker image độc lập (CSDL, RLS, trigger SHA-256) | **PostgreSQL License** (OSI-approved) |
| **Keycloak** | `quay.io/keycloak/keycloak:25.0` | `itasset-dxos-core` | Docker image độc lập (IAM / SSO OIDC, nạp cấu hình qua `realm-export.json`) | **Apache-2.0** |
| **Apache APISIX** | `apache/apisix:3.9.1-debian` | `itasset-dxos-core` | Docker image độc lập (Zero-Trust API Gateway Standalone) | **Apache-2.0** |
| **MinIO Server** *(bản fork cộng đồng `pgsty/minio`)* | `pgsty/minio:RELEASE.2026-08-04T00-00-00Z` | `itasset-dxos-core` | Docker image độc lập (Object Storage S3 API, đội thi không chỉnh sửa mã nguồn) | **AGPL-3.0** *(đã đối chiếu tệp LICENSE của kho `pgsty/minio`)* |
| **MinIO Client (`mc`)** *(bản fork `pgsty/mc`)* | `pgsty/mc:RELEASE.2026-11-12T00-00-00Z` | `itasset-dxos-core` | Docker image độc lập (Khởi tạo bucket `policies` & `finops-reports`) | **AGPL-3.0** *(đã đối chiếu tệp LICENSE của kho `pgsty/mc`)* |
| **n8n** | `n8nio/n8n:2.49.7` | `itasset-dxos-core` | Docker image độc lập (Event Backbone điều phối webhook nội bộ) | **Sustainable Use License (SUL)** *(Fair-code)* |
| **Python Runtime** | `python:3.12-slim` | `itasset-dxos-backend` | Base image độc lập chạy FastAPI Backend & các Plugin | **PSF-2.0** |
| **Node.js Runtime** | `node:22-alpine` | `itasset-dxos-frontend` | Base image giai đoạn build giao diện React/Vite | **MIT** |
| **Nginx** | `nginx:1.27-alpine` | `itasset-dxos-frontend` | Base image phục vụ tệp tĩnh SPA và sandbox demo (`nginx:alpine`) | **BSD-2-Clause** |
| **Metabase** *(OSS)* | `metabase/metabase:v0.50.33` *(Tầng BI `[D]`)* | `itasset-dxos-frontend` (`/bi/metabase/`) | Docker image độc lập kết nối read-only PostgreSQL (`readonly_user`) | **AGPL-3.0** *(Open Source Edition)* |
| **Qdrant** | `qdrant/qdrant:v1.13.4` *(Profile `plugin-finops`)* | `itasset-dxos-backend` | Docker image độc lập (Vector DB lưu trữ quy chế RAG) | **Apache-2.0** |
| **Ollama** | `ollama/ollama:0.5.13` *(Profile `plugin-finops`)* | `itasset-dxos-backend` | Docker image độc lập chạy suy luận LLM cục bộ (`qwen2.5:1.5b`) | **MIT** *(Model `qwen2.5:1.5b`: Apache-2.0)* |

> **Lưu ý ranh giới giấy phép đối với `AGPL-3.0` và `SUL`:** MinIO, Metabase OSS và n8n được triển khai nguyên bản dưới dạng container độc lập phục vụ vận hành nội bộ hệ thống qua giao diện mạng tiêu chuẩn (S3, SQL read-only, HTTP Webhook), không liên kết tĩnh hay sửa đổi mã nguồn gốc, và không phân phối lại dưới dạng dịch vụ thương mại đóng gói n8n.

---

## 2. Thư viện Python Backend & Plugins (`itasset-dxos-backend`)
Tất cả được cài đặt qua `pip` từ `requirements.txt` và `plugins/*/requirements.txt`, không lưu mã nguồn thư viện vào Git:

| Thư viện | Phiên bản | Thành phần sử dụng | Giấy phép |
|---|---|---|---|
| `fastapi` | `0.115.6` | Backend Core, `iam-lifecycle`, `infra-provisioner` | **MIT** |
| `uvicorn[standard]` | `0.32.1` | ASGI server cho FastAPI & Plugins | **BSD-3-Clause** |
| `pydantic` | `2.10.3` | Kiểm định schema Request/Response & Poka-yoke | **MIT** |
| `psycopg[binary]` | `3.2.3` | Driver kết nối PostgreSQL 16 (liên kết động qua pip) | **LGPL-3.0-or-later** |
| `httpx` | `0.28.1` | HTTP client gọi Keycloak Admin API & nội bộ giữa các service | **BSD-3-Clause** |
| `docker` *(Docker SDK for Python)* | `7.1.0` | `plugin-infra-provisioner` quản lý vòng đời container sandbox | **Apache-2.0** |
| `qdrant-client` | `1.13.3` | `plugin-finops-ai`, `scripts/ingest_policies.py` (Vector DB) | **Apache-2.0** |
| `fastembed` | `0.6.0` | Sinh embedding cục bộ cho RAG quy chế | **Apache-2.0** *(đã đối chiếu LICENSE của kho `qdrant/fastembed`; metadata PyPI của bản này ghi nhầm "Other/Proprietary")* |
| `minio` *(Python client)* | `7.2.15` | `scripts/ingest_policies.py` nạp quy chế vào bucket `policies` | **Apache-2.0** |
| `faker` | `33.1.0` | `scripts/seed_data.py` sinh nhân sự giả lập | **MIT** |

> Danh sách đầy đủ gồm cả phụ thuộc gián tiếp (kèm giấy phép theo metadata gói): xem `THIRD_PARTY_LICENSES.md` trong kho `itasset-dxos-backend`.

---

## 3. Thư viện JavaScript / TypeScript Frontend (`itasset-dxos-frontend`)
Tất cả được cài đặt qua `npm ci` từ `frontend/package.json` và `frontend/package-lock.json`, không commit `node_modules/` lên Git:

| Thư viện | Phiên bản (`package.json`) | Mục đích sử dụng | Giấy phép |
|---|---|---|---|
| `react` / `react-dom` | `^19.3.1` | Thư viện giao diện người dùng (UI) | **MIT** |
| `react-router-dom` | `^7.18.7` | Điều hướng 4 không gian H-P-D-I & ProtectedRoute | **MIT** |
| `keycloak-js` | `^26.2.5` | Xác thực SSO OIDC (Authorization Code + PKCE S256) | **Apache-2.0** |
| `axios` | `^1.21.1` | HTTP client đính kèm Bearer JWT gửi qua APISIX | **MIT** |
| `lucide-react` | `^1.85.0` | Bộ biểu tượng giao diện | **ISC** |
| `tailwindcss` / `@tailwindcss/vite` | `^4.3.5` | Hệ thống CSS tiện ích (Light Mode Enterprise SaaS) | **MIT** |
| `vite` / `@vitejs/plugin-react` | `^8.4.0` / `^6.3.0` | Công cụ đóng gói & dev server | **MIT** |
| `typescript` | `~7.0.2` | Kiểm tra kiểu tĩnh TypeScript | **Apache-2.0** |
| `vitest` / `@testing-library/react` / `@testing-library/jest-dom` | `^5.1.2` / `^16.3.3` / `^8.0.0` | Kiểm thử đơn vị giao diện & RBAC | **MIT** |
| `oxlint` / `jsdom` | `^1.94.0` / `^31.0.1` | Kiểm tra tĩnh mã nguồn & môi trường DOM test | **MIT** |

---

## 4. Bộ dữ liệu Mở & Tiêu chuẩn Tham chiếu
Danh sách đầy đủ thư viện npm (gồm phụ thuộc gián tiếp): xem `THIRD_PARTY_LICENSES.md` trong kho `itasset-dxos-frontend`.

Nguồn gốc và giấy phép của các bộ dữ liệu mở (`Azure Public Dataset v1` — CC-BY 4.0, `Vantage Cloud Pricing` — MIT, `Azure Retail Prices API`, bảng giá SaaS công khai) cùng các tài liệu quy chế (`NIST SP 800-53 AC-2` — Public Domain, `FinOps Framework` — CC-BY 4.0) được lập hồ sơ riêng tại `itasset-dxos-backend/data/DATA_LICENSES.md`.

---

## 5. Mô hình AI và dịch vụ bên ngoài (tùy chọn)

| Thành phần | Giấy phép | Ghi chú |
|---|---|---|
| Mô hình `qwen2.5:1.5b` (chạy cục bộ qua Ollama) | Apache-2.0 *(đã đối chiếu thẻ mô hình trên Hugging Face)* | Dùng khi bật `CHATBOT_USE_OLLAMA=true` |
| Mô hình embedding `BAAI/bge-small-en-v1.5` | MIT *(đã đối chiếu thẻ mô hình trên Hugging Face)* | `fastembed` tải về lần chạy đầu tiên — cần Internet hoặc cache sẵn |
| Groq API (`openai/gpt-oss-120b`) | Trọng số: Apache-2.0. **Điều khoản dịch vụ Groq: chưa xác minh** | **Tùy chọn, mặc định tắt**; chỉ bật khi đặt `GROQ_API_KEY` |
