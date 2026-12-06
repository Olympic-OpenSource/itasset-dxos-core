<!-- SPDX-License-Identifier: Apache-2.0 -->
# Kiến trúc Hệ thống — ITAsset & FinOps DX-OS (OLP PMNM 2026)

Tài liệu đặc tả kiến trúc **3 tầng tách biệt (DX-OS Open-Core)** và luồng dữ liệu xuyên suốt **4 không gian H-P-D-I** (*Human / Self-service — Process / Governance — Data / Ledger & BI — Intelligence / FinOps AI*).

---

## 1. Sơ đồ Tháp 3 Tầng DX-OS Open-Core

Hệ thống tách biệt thành 3 kho lưu trữ độc lập (`itasset-dxos-core`, `itasset-dxos-backend`, `itasset-dxos-frontend`) giao tiếp qua mạng Docker `dxos-net`, cổng Zero-Trust Apache APISIX và hợp đồng REST/Webhook JSON chuẩn hóa:

```mermaid
flowchart TB
    subgraph L2["Tầng 2: Giao diện H-P-D-I & BI (itasset-dxos-frontend)"]
        FE["Web App React 19 / Vite (:5173 / Nginx :80)\n[H] Self-service | [P] Approvals, Offboard & Audit | [D] Analytics | [I] FinOps AI"]
        BI["Metabase BI (:3002)\n4 Biểu đồ Chi phí & Zombie VM"]
        CHAT["Kênh Chat Phê duyệt\nTelegram Bot (NV-14)"]
    end

    subgraph L1["Tầng 1: Lõi Headless Open-Core (itasset-dxos-core)"]
        APISIX["Apache APISIX Gateway (:9080)\nStandalone | Chặn /internal/* (403) | Rate-limit | OIDC JWKS"]
        KC["Keycloak 25 IAM (:8080)\nRealm: itasset-core | OIDC PKCE S256 | 4 Roles"]
        PG["PostgreSQL 16 (:5432)\n8 Bảng + RLS (app_user) + RO (readonly_user) + Sổ cái SHA-256"]
        MINIO["MinIO S3 (:9000/:9001)\nBuckets: policies, finops-reports"]
        N8N["n8n Event Backbone (:5678)\n01_event_router | 02_alert_dispatcher"]
    end

    subgraph L3["Tầng 3: Logic, Plugins & Dữ liệu Mở (itasset-dxos-backend)"]
        BE["FastAPI Core API (:8000)\nPoka-yoke Guardrails (422) | Audit Writer | /data/ Open Datasets"]
        P1["Plugin 1: plugin-iam-lifecycle (:8001)\nKill-switch Keycloak + Gắn cờ ORPHANED"]
        P2["Plugin 2: plugin-infra-provisioner (:8002)\nCấp/Thu hồi Sandbox Docker theo TTL"]
        subgraph PROF["Profile cắm nóng: plugin-finops"]
            P3["Plugin 3: plugin-finops-ai (:8003)\nTính tiết kiệm + RAG + Thu hồi 1 chạm"]
            QDRANT["Qdrant Vector DB (:6333)\nKho quy chế ISO 27001 / FinOps"]
            OLLAMA["Ollama Local LLM (:11434)\nModel: qwen2.5:1.5b"]
        end
    end

    FE -->|"OIDC PKCE S256"| KC
    FE -->|"REST + Bearer JWT"| APISIX
    APISIX -->|"Verify JWKS"| KC
    APISIX -->|"/api/v1/*"| BE
    BI -->|"SQL readonly_user"| PG
    BE -->|"app_user (FORCE RLS)"| PG
    BE -->|"S3 API"| MINIO
    BE -->|"Webhook JSON"| N8N
    N8N -->|"hr.employee.offboarded"| P1
    N8N -->|"asset.provision.approved"| P2
    N8N -->|"Thẻ duyệt & Cảnh báo"| CHAT
    CHAT -->|"Callback /internal/*"| BE
    P1 -->|"Disable + Logout"| KC
    P1 -->|"Internal API"| BE
    P2 -->|"Docker Socket (managed-by=itasset-dxos)"| BE
    BE -.->|"Optional Hot-Plug Profile"| P3
    P3 --> QDRANT
    P3 --> OLLAMA
    P3 --> PG
```

---

## 2. Luồng Dữ liệu Xuyên suốt 4 Không gian H-P-D-I (End-to-End)

```mermaid
sequenceDiagram
    autonumber
    participant U as Nhân sự / Lead / Admin [H/P]
    participant FE as Web Frontend (React)
    participant KC as Keycloak IAM (:8080)
    participant GW as Apache APISIX (:9080)
    participant BE as FastAPI Backend (:8000)
    participant DB as PostgreSQL 16 (SHA-256 + RLS)
    participant N8N as n8n / Plugins (:5678 / :8001-:8003)

    Note over U,KC: B1 — [H] Đăng nhập SSO OIDC PKCE S256
    U->>FE: Truy cập cổng H-P-D-I
    FE->>KC: Redirect đăng nhập OIDC PKCE
    KC-->>FE: Trả JWT (sub, preferred_username, roles)

    Note over FE,N8N: B2 & B3 — [H -> P] Gửi đơn & Kiểm tra Poka-yoke
    U->>FE: Tạo đơn xin Sandbox / SaaS
    FE->>GW: POST /api/v1/requests + Bearer JWT
    GW->>BE: Chuyển tiếp sau khi xác thực JWKS & Rate-limit
    BE->>BE: Kiểm tra Poka-yoke (CPU<=4, RAM<=4096, TTL<=14, Budget)
    BE->>DB: INSERT asset_requests (PENDING) + asset_audit_trail (SHA-256)
    BE->>N8N: Phát event asset.request.created

    Note over U,N8N: B4 — [P] Phê duyệt & Cấp phát Sandbox Docker
    U->>GW: POST /api/v1/requests/{id}/decision (APPROVE)
    GW->>BE: Cập nhật APPROVED + Ghi sổ cái SHA-256
    BE->>N8N: Phát event asset.provision.approved
    N8N->>N8N: plugin-infra-provisioner tạo container (0.5 CPU / 256MB / TTL)

    Note over U,N8N: B5 — [P] Kill-switch Offboarding (ISO/IEC 27001 A.9.2.6)
    U->>GW: POST /api/v1/hr/offboard/{user_id} (IT_Admin)
    GW->>BE: Ghi sổ cái HR_OFFBOARD_INITIATED
    BE->>N8N: Phát event hr.employee.offboarded
    N8N->>KC: plugin-iam-lifecycle khóa user & thu hồi mọi phiên OIDC
    N8N->>BE: Gắn cờ ORPHANED cho toàn bộ tài sản của nhân sự

    Note over U,N8N: B6 & B7 & B8 — [D -> I] Kiểm toán SHA-256 & Cắm nóng FinOps AI
    U->>GW: GET /api/v1/audit/verify
    GW->>BE: Kiểm chứng toàn chuỗi prev_hash -> current_hash
    U->>GW: GET /api/v1/finops/recommendations (khi bật profile plugin-finops)
    BE->>N8N: plugin-finops-ai đối chiếu telemetry + cloud_pricing + Qdrant RAG + Ollama
    U->>GW: POST /api/v1/finops/execute/{rec_id} (Human-in-the-loop thu hồi)
```

---

## 3. Phân quyền Cơ sở Dữ liệu & Chống Xung đột (Data Boundaries)

| Thành phần / Bảng PostgreSQL | Tài khoản DB | Quyền truy cập | Cơ chế bảo vệ |
|---|---|---|---|
| `users`, `departments` | `app_user` | Chỉ qua Backend API & seed | Frontend không truy cập trực tiếp DB |
| `assets`, `asset_requests` | `app_user` | `SELECT / INSERT / UPDATE` | **FORCE RLS** (`app.current_role`, `app.current_department_id`) — fail-closed nếu thiếu GUC |
| `asset_audit_trail` | `app_user` | **CHỈ `SELECT` & `INSERT`** | Trigger `trg_audit_trail_immutable` chặn cứng `UPDATE / DELETE`; `pg_advisory_xact_lock` chống phân nhánh hash SHA-256 |
| Toàn bộ bảng phân tích BI | `readonly_user` | **CHỈ `SELECT`** | Dành riêng cho Metabase `[D]` |
| `keycloak.*` | `itasset_admin` | Schema tách riêng `keycloak` | Cách ly hoàn toàn bảng định danh khỏi schema nghiệp vụ `public` |
| Vector collection `itasset_policies` | Qdrant nội bộ | Đọc bởi `plugin-finops-ai` | Dữ liệu nguồn từ `itasset-dxos-backend/data/policies/*.md` |

---

## 4. Quy tắc Quản trị Monorepo / Multi-repo (`CODEOWNERS`)

- **`itasset-dxos-core` (Lớp 1 & Tài liệu chung):** Thuộc trách nhiệm hạ tầng của Core Owner (`* @Matthew-dz`), riêng `/docs/`, `/qa/`, `/README.md`, `/CHANGELOG.md` thuộc `@Palaleatac` (Trung).
- **`itasset-dxos-backend` (Lớp 3 & Dữ liệu Mở):** Logic Python/Plugins thuộc `@Matthew-dz`; `/data/`, `/README.md`, `/CHANGELOG.md` thuộc `@Palaleatac` (Trung).
- **`itasset-dxos-frontend` (Lớp 2 & BI/Chat):** Toàn bộ UI, `/bi/metabase/`, `/integrations/chat-bot/` thuộc `@khoacuoiia` (Khoa).
