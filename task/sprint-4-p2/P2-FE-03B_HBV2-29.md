# [P2-FE-03B] Hoàn thiện Web Host/Manager Portal (/manager/*): KPI Dashboard, CRUD KS/Phòng/Nhân sự, Voucher & Review

| Thuộc tính | Giá trị |
| :--- | :--- |
| **Mã Task (Roadmap)** | `P2-FE-03B` |
| **Jira Key** | [HBV2-29](https://kira-dev-freelancer.atlassian.net/browse/HBV2-29) |
| **Epic** | [HBV2-3](https://kira-dev-freelancer.atlassian.net/browse/HBV2-3) |
| **Sprint** | Sprint 4 — P2: Multi-Role Web Portal & Mobile Customer Flows (04/01 – 17/01/2027) |
| **Loại / Ưu tiên / SP** | `Story` · `High` · `8 SP` |
| **Trạng thái** | `To Do` |
| **Thành phần (Repo)** | `hotel-booking-fe` |
| **Lỗi BA liên quan** | `BUG-FE-09`, `BUG-FE-11`, `BUG-FE-14` |
| **Nhánh Git đề xuất** | `feat/p2-fe-03b` (tách từ `develop`) |
| **Tài liệu chuẩn bắt buộc** | `hotel-booking-fe/AGENTS.md`, `hotel-booking-fe/DESIGN.md` |

---

## Mục tiêu & Hiện trạng
- **Tham chiếu:** `BUG-FE-09`, `BUG-FE-11`, `BUG-FE-14` (`BA/01-AUDIT-REPORT.md`), Roadmap `P2-FE-03`.
- **Thực tế codebase (`da49fa9`):** Đã có khung Host Dashboard, quản lý loại phòng/phòng, nhân sự cơ bản nhưng Dashboard chưa reload đầy đủ theo bộ lọc năm/tháng, thiếu quản lý Voucher KS, thiếu theo dõi Refund/Review & Notification Center.

## Yêu cầu triển khai
1. **Permission Guard (`/manager/*`):** Chỉ cho phép `ROLE_HOST` có vai trò `ROLE_MANAGER` (`status == ACTIVE`) trên cơ sở đang chọn; tự động đồng bộ `accommodationId` qua queryKey TanStack Query.
2. **KPI Dashboard nâng cao:** Bộ lọc Khách sạn / Năm / Tháng (bỏ hardcode năm `2026`); thẻ KPI (doanh thu ngày/tháng, khách đang ở `CHECKED_IN`, check-in hôm nay, tỷ lệ hủy) + biểu đồ doanh thu 12 tháng & cơ cấu theo loại phòng.
3. **Quản lý KS, Loại phòng & Phòng vật lý:** Form RHF+Zod (ảnh MinIO, `discountPercent` 0–100%, tiện ích, số lượng phòng, trạng thái `ACTIVE`/`INACTIVE`, xóa mềm/khôi phục có xử lý lỗi `409 DELETE_CONFLICT_LINKED_DATA`).
4. **Nhân sự, Voucher & Vận hành:** CRUD nhân viên Lễ tân (`ROLE_RECEPTIONIST`), CRUD **Voucher cấp cơ sở (`ACCOMMODATION`)**, xem danh sách đánh giá khách hàng, xem yêu cầu Hoàn tiền thuộc cơ sở và Hộp thư Thông báo.

## Tiêu chí nghiệm thu (DoD)
- [ ] Đổi khách sạn hoặc đổi năm/tháng trên Dashboard lập tức tải lại KPI và biểu đồ chính xác.
- [ ] Manager quản lý trọn vẹn phòng, giá, lễ tân và voucher trong đúng phạm vi cơ sở được giao.
