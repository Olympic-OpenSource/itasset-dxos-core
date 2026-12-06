<!-- SPDX-License-Identifier: Apache-2.0 -->
# Hướng dẫn Đóng góp Mã nguồn (`CONTRIBUTING.md`)

Cảm ơn bạn đã quan tâm và đóng góp cho **ITAsset & FinOps DX-OS (OLP PMNM 2026)**. Dự án tuân thủ mô hình phát triển mã nguồn mở minh bạch, cấp phép **Apache License 2.0** và kiểm soát xung đột chặt chẽ trên 3 kho lưu trữ tách biệt.

## 1. Kiến trúc 3 Kho Lưu trữ & Phân quyền `CODEOWNERS`
- **`itasset-dxos-core` (Tầng Lõi Headless & Tài liệu chung):** PostgreSQL, Keycloak, Apache APISIX, MinIO, n8n, `/docs/`, `/qa/`, `README.md`, `CHANGELOG.md`.
- **`itasset-dxos-backend` (Tầng Logic, Plugins & Dữ liệu Mở):** FastAPI Core API, `plugin-iam-lifecycle`, `plugin-infra-provisioner`, `plugin-finops-ai`, `/data/`, `scripts/`.
- **`itasset-dxos-frontend` (Tầng Giao diện H-P-D-I, BI & Chat Bot):** React/Vite/Tailwind Web App, `/bi/metabase/`, `/integrations/chat-bot/`.

Mỗi thư mục chỉ có **một chủ sở hữu chính** được khai báo trong `.github/CODEOWNERS`. Không tự ý chỉnh sửa chéo vùng sở hữu; khi cần thay đổi liên tầng (thêm endpoint, biến môi trường hoặc sửa lỗi), hãy tạo **GitHub Issue** gắn đúng người phụ trách.

---

## 2. Quy chuẩn Bản quyền & Định dạng Tệp (Bắt buộc cho CI & PoF)

### 2.1. Tiêu đề `SPDX-License-Identifier: Apache-2.0`
Mọi tệp mã nguồn hoặc cấu hình tự viết mới hoặc chỉnh sửa (`.py`, `.sh`, `.ps1`, `.sql`, `.yml`, `.yaml`, `Dockerfile*`, `.ts`, `.tsx`, `.js`, `.jsx`, `.mjs`, `.cjs`, `.css`, `.vue`) **bắt buộc** có dòng tiêu đề bản quyền trong **3 dòng đầu tiên**:
- Python / Shell / PowerShell / YAML / Dockerfile: `# SPDX-License-Identifier: Apache-2.0`
- SQL: `-- SPDX-License-Identifier: Apache-2.0`
- TypeScript / JavaScript / CSS: `// SPDX-License-Identifier: Apache-2.0` hoặc `/* SPDX-License-Identifier: Apache-2.0 */`
- Markdown: `<!-- SPDX-License-Identifier: Apache-2.0 -->`

### 2.2. Mã hóa & Ký tự xuống dòng
- Tất cả tệp văn bản sử dụng **UTF-8 (không BOM)** và ký tự xuống dòng **Unix LF (`\n`)** theo cấu hình `.gitattributes`.
- Tuyệt đối không commit tệp `.env` chứa mật khẩu/token thật, `node_modules/`, `.venv/`, hay tệp dữ liệu/mô hình AI nhị phân nặng (`> 50 MB`, `*.gguf`, `pgdata/`).

---

## 3. Quy trình Nhánh Git & Pull Request (6 Bước)
1. **Đồng bộ `dev` đầu phiên:**
   ```bash
   git checkout dev
   git pull --ff-only origin dev
   ```
2. **Tạo nhánh riêng theo tiền tố nhiệm vụ:**
   - `feat/<tên>-<mô-tả>` (tính năng mới)
   - `fix/<tên>-<mô-tả>` (sửa lỗi)
   - `data/<tên>-<mô-tả>` (dữ liệu mở / RAG)
   - `docs/<tên>-<mô-tả>` (tài liệu / PoF / QA)
3. **Kiểm tra thay đổi trước khi commit:** chạy `git status && git diff --stat` để chắc chắn không lẫn tệp thừa.
4. **Kiểm tra tự động tại máy cá nhân:**
   - Kiểm tra header bản quyền: `bash scripts/check_spdx.sh`
   - Kiểm tra dữ liệu mở *(trong `itasset-dxos-backend`)*: `python scripts/audit_nv18_csv.py`
   - Chạy unit test *(nếu sửa code)*: `pytest -v` (Backend) hoặc `npm run test && npm run lint` (Frontend).
5. **Commit rõ nghĩa & gắn mã Issue:**
   ```bash
   git commit -m "docs(pof): add THIRD_PARTY_LICENSES.md and CONTRIBUTING.md (#23)"
   ```
6. **Mở Pull Request vào `dev`:** Không push trực tiếp lên `main` hoặc `dev`. PR chỉ được merge (khuyến nghị *Squash and Merge*) khi GitHub Actions CI xanh 100% và được `CODEOWNERS` phê duyệt.

---

## 4. Báo lỗi & Đề xuất Tính năng
Vui lòng mở **GitHub Issue** với đầy đủ:
- Mô tả ngắn gọn vấn đề và nhãn phù hợp (`bug`, `enhancement`, `documentation`, `security`).
- Các bước tái hiện, payload mẫu hoặc log lỗi (không kèm thông tin mật khẩu/token thật).

## 5. Thỏa thuận Đóng góp
Bằng việc gửi Pull Request tới dự án, bạn đồng ý rằng đóng góp của mình sẽ được phát hành theo các điều khoản của giấy phép **Apache License 2.0** (xem tệp [LICENSE](LICENSE)).
