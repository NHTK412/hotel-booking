# AGENTS.md — Quy Chuẩn Vận Hành AI Agents Toàn Dự Án (`Hotel Booking v2.0`)

> **Phạm vi áp dụng:** Bắt buộc cho mọi AI Agent (Antigravity, Claude Code, Codex, Cursor, Gemini CLI) khi làm việc trên toàn bộ workspace đa repo **Hotel Booking v2.0** (`hotel-booking` root, `hotel-booking-be`, `hotel-booking-fe`, `hotel-booking-app`).
>
> **Thứ tự ưu tiên tài liệu:**
> 1. File **`AGENTS.md` ở thư mục gốc** này là **hiến pháp chung** về quy trình phê duyệt, Git, quản trị API, bảo mật và chất lượng.
> 2. Các quy chuẩn chi tiết theo từng nền tảng đọc thêm tại:
>    - Backend: [`hotel-booking-be/AGENTS.md`](hotel-booking-be/AGENTS.md)
>    - Web Portal: [`hotel-booking-fe/AGENTS.md`](hotel-booking-fe/AGENTS.md) & [`hotel-booking-fe/DESIGN.md`](hotel-booking-fe/DESIGN.md)
>    - Mobile App: [`hotel-booking-app/AGENTS.md`](hotel-booking-app/AGENTS.md)
>    - Quy chuẩn Git & PR: [`.agent/git-conventions/SKILL.md`](.agent/git-conventions/SKILL.md)

---

## 1. Cổng Phê Duyệt Bắt Buộc (Human-in-the-Loop Git Gate)

AI Agent **TUYỆT ĐỐI KHÔNG** tự ý thực hiện các thao tác ghi Git bên dưới khi chưa có sự đồng ý rõ ràng từ người dùng:

| Thao tác Git | Bắt buộc Agent phải trình bày trước khi chạy |
| :--- | :--- |
| **Tạo nhánh mới** | Mã `<task-id>` (hoặc `V2` / `SPRINT-<N>`), tên nhánh chuẩn `<type>/<task-id>/<short-desc>`, nhánh gốc (`develop`), và danh sách repo sẽ tạo. |
| **Commit (`git commit`)** | Danh sách file thay đổi (`git status -s`), kết quả build/test đã pass, và câu commit chuẩn Conventional Commits (`<type>(<scope>): <mô tả> #<task-id>`). |
| **Push (`git push`)** | Nhánh đích trên `origin` và các repo sẽ đẩy lên. |
| **Tạo Pull Request (PR)** | **Tiêu đề PR** (`[<TAG>] <Mô tả Tiếng Việt> #<TASK-ID>`) và **Mô tả PR** đúng template BE/FE trong [`.agent/git-conventions/SKILL.md`](.agent/git-conventions/SKILL.md). |
| **Merge / Xóa nhánh** | Thứ tự merge (3 repo con trước → repo root sau), chiến lược merge (`--no-ff` / Create a merge commit), và danh sách nhánh dự kiến xóa. |

### Luồng nhánh bắt buộc
```text
master ──▶ develop ──▶ feature/V2/develop-new-features (hoặc feature/<TASK-ID>/<slug>)
                                  │  (mọi thay đổi phát triển mới)
                                  ▼
                             PR + duyệt ──▶ merge vào develop ──▶ PR + duyệt ──▶ merge vào master
```
- **Cấm** commit trực tiếp lên `master` hoặc `develop` khi đang phát triển tính năng mới (trừ khi người dùng chỉ định trực tiếp).
- **Cấm** tạo git worktree tạm ngoài repo; luôn làm việc trực tiếp trên đúng 4 thư mục repo thật trong workspace.

---

## 2. Chính Sách Quản Trị Endpoint & Chống API Mồ Côi (BE ↔ FE ↔ App)

Mọi thay đổi liên quan đến REST API giữa `hotel-booking-be`, `hotel-booking-fe` và `hotel-booking-app` bắt buộc tuân thủ **Quy tắc 4 bước — Tái sử dụng & Mở rộng trước**:

1. **Rà soát API hiện có trước khi thiết kế:**
   - Trước khi đề xuất endpoint mới, Agent phải đọc controller/service hiện tại trên BE và service layer trên FE/App để kiểm tra xem có thể **tái sử dụng** hoặc **mở rộng tương thích ngược** (thêm query param tùy chọn hoặc thêm field vào response hiện có) hay không.
2. **Trình bày bảng đề xuất & xin duyệt trước khi sửa/thêm Endpoint:**
   - Khi cần thêm hoặc sửa hợp đồng API, Agent phải trình bày rõ bảng sau để người dùng duyệt trước khi viết code:
     | Thao tác | Method & Path | Lý do không tái sử dụng được API cũ | Consumer gọi thực tế (FE / App) | Breaking Change? |
     | :--- | :--- | :--- | :--- | :---: |
3. **Cấm tuyệt đối Endpoint mồ côi (Zero-Orphan Policy):**
   - Không tạo bất kỳ endpoint nào ở BE nếu chưa có consumer cụ thể ở Web FE hoặc Mobile App (hoặc đã xác định rõ sẽ nối ngay trong cùng đợt triển khai).
   - Không để lại hàm gọi API chết trong `src/services/` (FE) hoặc `lib/data/` (App) mà không có màn hình sử dụng.
4. **Dọn dẹp khi thay thế API cũ:**
   - Khi thay thế một luồng API cũ bằng API mới, phải kiểm tra toàn bộ FE & App để cập nhật đồng bộ, sau đó **xóa bỏ hoặc đánh dấu `@Deprecated`** kèm ghi chú rõ ràng — không để tồn tại song song nhiều endpoint trùng chức năng gây rác.

---

## 3. Bảo Mật (Zero-Secret) & Quy Chuẩn Dữ Liệu Mẫu (Mock Data)

- **Zero-Secret Policy:**
  - Tuyệt đối không commit file `.env`, `application.properties` chứa mật khẩu thật, `firebase-sa.json`, private key (`*.pem`, `*.key`) hay bất kỳ token/credential thật nào vào Git.
  - Mọi biến môi trường mới đều phải khai báo giá trị mẫu an toàn trong `.env.example` / `application.properties.example` và xác nhận `.env` nằm trong `.gitignore`.
- **Mock / Seed Data có điều kiện & Idempotent:**
  - Mọi dữ liệu mẫu phục vụ demo/dev (tài khoản mẫu, khách sạn, phòng, booking, voucher...) **bắt buộc** chỉ chạy khi cờ môi trường **`MOCK_DATA=true`** (mặc định `false` trên production).
  - Bắt buộc có bước kiểm tra **chống trùng lặp (idempotency guard)** (VD: `repository.count() > 0` hoặc `existsBy...`) để khi restart ứng dụng/container không bao giờ insert trùng dữ liệu.

---

## 4. Cổng Kiểm Chứng Chất Lượng Trước Khi Xin Duyệt Commit

Trước khi trình bày đề xuất commit hoặc tạo PR, Agent **bắt buộc** chạy kiểm chứng thực tế trên repo bị ảnh hưởng và báo rõ kết quả pass/fail:

| Thành phần | Lệnh kiểm chứng bắt buộc |
| :--- | :--- |
| **Backend (`hotel-booking-be`)** | `.\mvnw.cmd test` (pass 100%, không lỗi compile/context) |
| **Web Portal (`hotel-booking-fe`)** | `npx tsc --noEmit` (0 lỗi) · `npm run test` (pass 100%) · `npm run build` (build sạch) |
| **Mobile App (`hotel-booking-app`)** | `flutter analyze --no-fatal-infos --no-fatal-warnings` (0 errors) · `flutter test` (pass 100%) |

---

## 5. Ngôn Ngữ UX Thuần Việt & Vệ Sinh Mã Nguồn

- **Giao diện & Thông báo hướng người dùng thuần Việt:**
  - Mọi tiêu đề, nhãn vai trò, nút bấm, thông báo lỗi hướng tới người dùng cuối (Admin, Quản lý cơ sở, Nhân viên lễ tân, Khách hàng) phải viết **tiếng Việt tự nhiên, rõ ràng**.
  - **Không** để lộ thuật ngữ kỹ thuật nội bộ (như `HttpOnly`, `RBAC`, `Audit Log`, `JWT`, stacktrace, tên class Java) lên giao diện người dùng.
- **Vệ sinh mã nguồn:**
  - Cấm để lại `console.log`, `console.error` debug thừa, `System.out.println`, `e.printStackTrace()`, dead code hay file tạm.
  - Không hotlink ảnh từ URL bên ngoài dễ gãy vào giao diện tĩnh của Web Portal — ưu tiên lưu cục bộ trong `src/assets/` hoặc lưu qua MinIO.
  - Mọi sửa đổi UI trên Web Portal phải bám sát `DESIGN.md` (dùng token `@theme`, không hardcode hex trong component, chuẩn Ant Design v6 — không dùng prop deprecated như `bodyStyle`, `bordered`, `Alert message`).

---

## 6. Quy Chuẩn Công Cụ & Đồng Bộ Jira / Tài Liệu

- **Jira CLI (`twg`):** Khi tương tác với Jira của dự án (`HBV2`), **luôn truyền tường minh `--site kira-dev-freelancer.atlassian.net`**; tuyệt đối **không** thay đổi cấu hình profile mặc định của `twg`.
- **Shell trên Windows:** Môi trường terminal là Windows PowerShell 5.1 — không dùng toán tử bash `&&`/`||`, dùng `;` kèm `$ErrorActionPreference = "Stop"`.
- **Tài liệu & Submodule:** Khi hoàn tất đợt nâng cấp lớn, đề xuất cập nhật tài liệu liên quan (`README.md`, `docs/`, `task/CHECKLIST.md`) và đồng bộ con trỏ submodule ở repo gốc theo đúng thứ tự.
