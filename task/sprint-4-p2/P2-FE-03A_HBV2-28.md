# [P2-FE-03A] Hoàn thiện Web Admin Portal (/admin/*): Duyệt KS, Voucher toàn sàn, Đối soát Refund & Audit Logs

| Thuộc tính | Giá trị |
| :--- | :--- |
| **Mã Task (Roadmap)** | `P2-FE-03A` |
| **Jira Key** | [HBV2-28](https://kira-dev-freelancer.atlassian.net/browse/HBV2-28) |
| **Epic** | [HBV2-3](https://kira-dev-freelancer.atlassian.net/browse/HBV2-3) |
| **Sprint** | Sprint 4 — P2: Multi-Role Web Portal & Mobile Customer Flows (04/01 – 17/01/2027) |
| **Loại / Ưu tiên / SP** | `Story` · `High` · `8 SP` |
| **Trạng thái** | `To Do` |
| **Thành phần (Repo)** | `hotel-booking-fe` |
| **Lỗi BA liên quan** | `BUG-FE-11` |
| **Nhánh Git đề xuất** | `feat/p2-fe-03a` (tách từ `develop`) |
| **Tài liệu chuẩn bắt buộc** | `hotel-booking-fe/AGENTS.md`, `hotel-booking-fe/DESIGN.md` |

---

## Mục tiêu & Hiện trạng
- **Tham chiếu:** `BUG-FE-11` (`BA/01-AUDIT-REPORT.md`), SRS Mục 2.7 & 3.x, Roadmap `P2-FE-03`.
- **Thực tế codebase (`da49fa9`):** Đã có khung Admin layout, CRUD Accommodation + Leaflet map, Locations, Host/Staff management ở mức v1.0 (JSX + Cloudinary). Cần nâng cấp lên TypeScript/TanStack Query/MinIO và bổ sung các phân hệ quản trị mới của v2.0.

## Yêu cầu triển khai
1. **Route & Permission Guard (`/admin/*`)** chỉ cho phép `ROLE_ADMIN`; trang `403 Forbidden` chuẩn thay vì redirect `/user-dashboard` (404).
2. **Duyệt & Quản lý Cơ sở lưu trú:** Tích hợp quy trình duyệt/khóa/khôi phục KS (`/api/v1/admin/accommodations/{id}/approval`), gán Host vào nhiều KS, giữ tích hợp bản đồ Leaflet và chuyển ảnh sang MinIO.
3. **Quản lý User & Host:** Danh sách phân trang, khóa/mở khóa/xóa mềm/khôi phục tài khoản kèm cảnh báo thu hồi phiên.
4. **Phân hệ v2.0 mới cho Admin:**
   - Quản lý **Voucher toàn sàn (`PLATFORM`)** (CRUD, quota, trạng thái).
   - Màn hình **Đối soát & Phê duyệt Hoàn tiền (`Refunds`)** — nổi bật cảnh báo **Late Webhook** (`REFUND_PENDING` -> `REFUNDED`).
   - Màn hình **Kiểm duyệt Đánh giá (`Review Moderation`)**.
   - Màn hình tra cứu **Immutable Audit Logs** (lọc theo actor, action, entity, thời gian, xem diff `before_state`/`after_state`).
   - Dashboard tổng quan toàn sàn (`ANALYTICS.VIEW_PLATFORM`).

## Tiêu chí nghiệm thu (DoD)
- [ ] Admin thao tác trọn vẹn 6 phân hệ trên `/admin/*` với dữ liệu thật từ Backend v2.0.
- [ ] `ROLE_HOST`/`ROLE_RECEPTIONIST` truy cập `/admin/*` bị chặn bởi `PermissionGuard`.
