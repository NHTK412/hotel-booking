# [P2-FE-03C] Xây dựng Web Receptionist Portal (/reception/*): Lịch Check-in/out, Quét QR, No-Show & Responsive UX

| Thuộc tính | Giá trị |
| :--- | :--- |
| **Mã Task (Roadmap)** | `P2-FE-03C` |
| **Jira Key** | [HBV2-30](https://kira-dev-freelancer.atlassian.net/browse/HBV2-30) |
| **Epic** | [HBV2-3](https://kira-dev-freelancer.atlassian.net/browse/HBV2-3) |
| **Sprint** | Sprint 4 — P2: Multi-Role Web Portal & Mobile Customer Flows (04/01 – 17/01/2027) |
| **Loại / Ưu tiên / SP** | `Story` · `High` · `5 SP` |
| **Trạng thái** | `To Do` |
| **Thành phần (Repo)** | `hotel-booking-fe` |
| **Lỗi BA liên quan** | `BUG-FE-11`, `BUG-FE-14`, `BUG-FE-15` |
| **Nhánh Git đề xuất** | `feat/p2-fe-03c` (tách từ `develop`) |
| **Tài liệu chuẩn bắt buộc** | `hotel-booking-fe/AGENTS.md`, `hotel-booking-fe/DESIGN.md` |

---

## Mục tiêu & Hiện trạng
- **Tham chiếu:** `BUG-FE-11`, `BUG-FE-14`, `BUG-FE-15` (`BA/01-AUDIT-REPORT.md`), SRS Mục 2.3 & 2.7, Roadmap `P2-FE-03`.
- **Thực tế codebase:** Chưa có không gian làm việc riêng cho **`ROLE_RECEPTIONIST`**; nhiều màn hình vỡ responsive (modal cố định `width={1000}`), `Navigation` dùng `window.location.pathname` sai active menu, hotlink ảnh ngoài (`acihome.vn`), dùng prop AntD deprecated (`bodyStyle`/`bordered`).

## Yêu cầu triển khai
1. **Xây dựng `/reception/*` chuyên biệt cho Lễ tân:**
   - Bảng điều phối vận hành trong ngày: lọc danh sách sắp Check-in hôm nay, đang lưu trú (`CHECKED_IN`), sắp Check-out hôm nay, tìm theo mã đơn/tên khách/SĐT.
   - Modal **Xác nhận Check-in bằng mã QR / nhập mã token** gọi `POST /api/v1/bookings/check-in-by-qr`.
   - Thao tác **Check-in**, **Check-out** và đánh dấu **`NO_SHOW`** (hiển thị xác nhận sau `NO_SHOW_GRACE_HOURS = 6`).
   - **Ẩn và chặn hoàn toàn** các menu/route ngoài quyền: doanh thu, đổi giá, sửa thông tin KS, quản lý nhân sự, quản lý voucher.
2. **Hoàn thiện UX & Responsive toàn Web Portal:** Sửa active menu bằng `useLocation()`, thay `key={hotel.accommodationId}`, thay toàn bộ modal/drawer sang responsive, thay ảnh hotlink ngoài bằng asset nội bộ/MinIO, cập nhật chuẩn AntD v6 (`styles.body`, `variant`) và cập nhật branding/title `index.html`.

## Tiêu chí nghiệm thu (DoD)
- [ ] Đăng nhập tài khoản `ROLE_RECEPTIONIST` vào thẳng `/reception`, thực hiện Check-in QR, Check-out, `NO_SHOW` thành công và không truy cập được bất kỳ màn hình nào của Admin/Manager.
- [ ] Giao diện hiển thị sạch trên desktop, tablet và mobile; 0 cảnh báo AntD deprecated.
