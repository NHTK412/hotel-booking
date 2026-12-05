# [P2-APP-03] Chuẩn hóa Luồng Booking, Áp Voucher, ZaloPay Deep Link/Polling, Hủy phòng hoàn tiền & QR Offline

| Thuộc tính | Giá trị |
| :--- | :--- |
| **Mã Task (Roadmap)** | `P2-APP-03` |
| **Jira Key** | [HBV2-32](https://kira-dev-freelancer.atlassian.net/browse/HBV2-32) |
| **Epic** | [HBV2-3](https://kira-dev-freelancer.atlassian.net/browse/HBV2-3) |
| **Sprint** | Sprint 4 — P2: Multi-Role Web Portal & Mobile Customer Flows (04/01 – 17/01/2027) |
| **Loại / Ưu tiên / SP** | `Story` · `Highest` · `8 SP` |
| **Trạng thái** | `To Do` |
| **Thành phần (Repo)** | `hotel-booking-app` |
| **Lỗi BA liên quan** | `BUG-APP-03`, `BUG-APP-10`, `BUG-APP-15` |
| **Nhánh Git đề xuất** | `feat/p2-app-03` (tách từ `develop`) |
| **Tài liệu chuẩn bắt buộc** | `hotel-booking-app/AGENTS.md`, `hotel-booking-app/DESIGN.md` |

---

## Hiện trạng & Lỗi liên quan
- **Mã lỗi:** `BUG-APP-03`, `BUG-APP-10`, `BUG-APP-15` (`BA/01-AUDIT-REPORT.md`), Roadmap `P2-APP-03`.
- **Thực tế codebase (`bd6a5f7`):**
  - Bấm "THANH TOÁN NGAY" nhiều lần tạo trùng Booking khóa phòng; WebView bấm Back đẩy thẳng về `/calendar_detail` mà không kiểm tra trạng thái thanh toán; thiếu deep link `hotelbooking://`.
  - `RoomTypeDetail.getFinalPrice()` có bug `discount == 1` -> giảm 100% (= 0đ!) và ẩn dấu `-` tiền giảm giá.
  - `CalendarScreen` chỉ lọc `PENDING` (10 đơn đầu, không bấm xem chi tiết được); không cho hủy đơn đã thanh toán; QR phụ thuộc bên thứ ba `qrserver.com`.

## Yêu cầu triển khai
1. **Booking & Voucher:** Hiển thị bảng phân rã giá `BigDecimal` trực tiếp từ Backend (`originalPrice`, `discountPercent`, `roomDiscountAmount`, `voucherDiscountAmount`, `finalPrice`); bổ sung ô nhập/chọn **Voucher** kèm kiểm tra điều kiện; tách bước tạo Booking và tạo Payment (gửi `idempotencyKey`, khóa nút chống double-tap, hiển thị đếm ngược giữ phòng 15 phút).
2. **ZaloPay Deep Link & Verification:** Cấu hình Deep Link `hotelbooking://payment-result` vào `GoRouter` (`app_links`); xây dựng màn **`PaymentResultScreen`** polling `GET /api/v1/payments/bookings/{id}/status` hiển thị chính xác `Thành công` / `Đang xử lý` / `Thất bại` (dùng asset `assets/images/zalopay.png` nội bộ).
3. **Lịch sử Đơn đặt, Hủy phòng & QR Offline:**
   - Hiển thị đủ 7 trạng thái `BookingStatusEnum` trên `Calendar` & `CalendarDetail` (phân trang `hasNext`, pull-to-refresh, bấm mở chi tiết).
   - Hỗ trợ hủy đơn `WAITING_FOR_PAYMENT` và `CONFIRMED` kèm hộp thoại xác nhận hiển thị rõ tỷ lệ hoàn tiền theo bậc (`100%` >= 48h, `50%` 24–48h, `0%` < 24h) và theo dõi trạng thái `REFUND_PENDING`/`REFUNDED`.
   - Sinh mã QR Check-in **offline** bằng **`qr_flutter`** từ `checkInQrToken` do BE ký HMAC.

## Tiêu chí nghiệm thu (DoD)
- [ ] Bấm thanh toán lặp không sinh trùng đơn; quay về từ ZaloPay hiển thị đúng trạng thái thực từ BE.
- [ ] Áp mã Voucher, hủy đơn `CONFIRMED` thấy mức hoàn tiền đúng, và mã QR hiển thị không cần Internet tới dịch vụ ngoài.
