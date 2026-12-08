# 📘 Biên Bản Nghiệm Thu & Giải Pháp Thiết Kế — Sprint 8 (`P4`: Đặt Phòng Tại Quầy Walk-in PMS-lite & Phản Hồi QR Nội Bộ Chống Đánh Giá Ảo)

> Ghi chép đầy đủ quyết định kiến trúc, hạng mục triển khai, hợp đồng API và kết quả kiểm chứng tự động cho **Sprint 8 — Phase P4** (`HBV2-55` → `HBV2-66`) — khép lại toàn bộ lộ trình **40/40 tasks (100%)** của **Hotel Booking v2.0**.

---

## 1. Tổng Quan Sprint 8 & Các Quyết Định Kiến Trúc Đã Chốt (`/grill-me`)

| Hạng mục | Quyết định đã thống nhất |
| :--- | :--- |
| **Luồng trạng thái Walk-in** | **Tiền mặt (`CASH`)**: có tùy chọn *"Nhận phòng ngay"* (mặc định bật → `CHECKED_IN` ngay, tắt → `CONFIRMED`); **Quét mã VNPay (`VNPAY`)**: tạo `WAITING_FOR_PAYMENT` (TTL 15 phút) + render mã QR VNPay tại quầy, tự động chuyển `CONFIRMED` sau khi IPN xác nhận. |
| **Hạch toán Ví & Hoa hồng Walk-in** | **Tiền mặt (`CASH`)**: chỉ ghi nhận sổ thu tiền mặt, **tuyệt đối không cộng Ví điện tử**. **VNPay QR (`VNPAY`)**: **miễn 0% hoa hồng sàn**, cộng thẳng 100% vào `available_balance` của Ví Cơ sở ngay sau IPN (`WALKIN_VNPAY_CREDIT`). |
| **Chống đánh giá ảo (Phương án A)** | Phản hồi sau trả phòng của đơn Walk-in lưu tách biệt hoàn toàn vào bảng `guest_feedbacks` (**0% trọng số lên sao công khai & thứ hạng tìm kiếm sàn**). Áp dụng **Minimum Stay Guard** mặc định `120 phút` (2 giờ, cấu hình được qua `feedback.min-stay-minutes`), mã QR ký **HMAC-SHA256**, `jti` **single-use** (`409 Conflict` nếu quét lại), **TTL 48 giờ**, và **chặn cứng Staff/Host/Admin tự gửi** (`403 Forbidden`). |
| **Hiển thị QR & Trang phản hồi** | Dùng trực tiếp component `<QRCode />` của Ant Design v6 cho cả QR VNPay tại quầy lẫn QR Phản hồi nội bộ sau Checkout, kết hợp trang công khai `/feedback?token=...` tối ưu giao diện điện thoại cho khách không cần đăng nhập. |

---

## 2. [P4-05 / HBV2-55] Backend: Đặt Phòng Tại Quầy (Walk-in PMS-lite) & Thanh Toán Tiền Mặt / VNPay QR

### Giải pháp đã triển khai (`hotel-booking-be`)
1. **Flyway Migration `V15` (`HBV2-56`):**
   - Tạo `src/main/resources/db/migration/V15__walkin_booking_and_private_feedback_qr.sql`:
     - Mở rộng bảng `bookings`: cho phép `user_id` & `customer_email` `NULL`, thêm `booking_source ENUM('ONLINE','WALK_IN') DEFAULT 'ONLINE'`, `created_by_user_id`, `actual_check_in_at`, `actual_check_out_at`.
     - Mở rộng `wallet_transactions.type` thêm `WALKIN_VNPAY_CREDIT`.
     - Tạo 2 bảng `feedback_qr_tokens` (`UNIQUE jti`, `UNIQUE booking_id`) và `guest_feedbacks` (`UNIQUE booking_id`, `CHECK rating BETWEEN 1 AND 5`).
2. **WalkInBookingService & Tích hợp (`HBV2-57`, `HBV2-58`):**
   - Tạo `WalkInBookingService` + endpoint `POST /api/bookings/walk-in` (`ROLE_HOST`, `ROLE_MANAGER`, `ROLE_RECEPTIONIST`, `ROLE_ADMIN`) dùng chung khóa phòng `roomRepository.findFirstAvailableRoomForUpdateSkipLocked(...)` và `existsOverlappingBooking(...)` với luồng Online để chống overbooking tuyệt đối.
   - Ghi nhận `actualCheckInAt` và `actualCheckOutAt` trong `BookingService.updateBookingStatus`.
   - Cập nhật `WalletService.creditWalkInVnPayToAccommodationWallet` & `ZaloPayService.handleVnPayIpn`: phân nhánh tự động khi `bookingSource == WALK_IN` → cộng 100% (0% hoa hồng) thẳng vào `available_balance` Ví Cơ sở.

---

## 3. [P4-06 / HBV2-59] Backend: Mã QR Phản Hồi Nội Bộ Sau Checkout (Phương Án A)

### Giải pháp đã triển khai (`hotel-booking-be`)
- Tạo `FeedbackQrService` (`HMAC-SHA256` constant-time, `jti` single-use với khóa bi quan `findByJtiForUpdate`, TTL 48h, Minimum Stay `>= feedback.min-stay-minutes`, chặn cứng `ROLE_HOST`/`ROLE_ADMIN` tự gửi trả `403 Forbidden`).
- Tạo `FeedbackController`:
  - `GET /api/bookings/{bookingId}/feedback-qr`: cấp mã QR sau `CHECKED_OUT` đạt điều kiện lưu trú tối thiểu.
  - `GET /api/feedbacks/walk-in/verify?token=...` (công khai) & `POST /api/feedbacks/walk-in` (công khai, mở trong `SecurityConfig`).
  - `GET /api/host/feedbacks` & `GET /api/admin/feedbacks`: danh sách và điểm hài lòng nội bộ trung bình.
- Viết `WalkInAndFeedbackQrTest` (4 test cases) kiểm chứng đầy đủ luồng Walk-in `CASH`, Walk-in `VNPAY`, Minimum Stay Guard (`< 2h` bị từ chối), Single-use QR (`409`) và Chặn Staff tự gửi (`403`).

---

## 4. [P4-07 / HBV2-63] Web Portal: Giao Diện Lễ Tân Walk-in, QR VNPay, Trang `/feedback` & Bảng Phản Hồi Nội Bộ

### Giải pháp đã triển khai (`hotel-booking-fe`)
- Tạo `src/services/WalkInFeedbackService.ts` kết nối toàn bộ API Walk-in, Polling trạng thái VNPay và Phản hồi nội bộ.
- Nâng cấp `src/pages/reception/ReceptionDeskPage.tsx`:
  - Modal **Tạo đơn tại quầy (Walk-in)** chọn loại phòng, khoảng ngày, thông tin khách, phương thức **Tiền mặt (`CASH`)** (kèm checkbox *Nhận phòng ngay*) hoặc **Quét mã VNPay QR (`VNPAY`)**.
  - Modal **QR thanh toán VNPay tại quầy** dùng `<QRCode />` của AntD v6 + tự động polling mỗi 3 giây đến khi `paid = true`.
  - Nút **Mã QR Phản hồi** trên tab `CHECKED_OUT` mở Modal `<QRCode />` đường dẫn `/feedback?token=...` kèm nút Sao chép link & Mở trang phản hồi.
- Tạo trang công khai `src/pages/public/WalkInFeedbackPage.tsx` (`/feedback?token=...`) tối ưu cho điện thoại di động.
- Tạo `src/pages/manager/ManagerFeedbacksPage.tsx` (`/host/feedbacks`) và `src/pages/admin/AdminFeedbacksPage.tsx` (`/admin/feedbacks`) kèm banner phân tách rõ với Đánh giá công khai của sàn.

---

## 5. Kết Quả Kiểm Chứng Chất Lượng (Quality Gates)

| Thành phần | Lệnh kiểm chứng | Kết quả |
| :--- | :--- | :---: |
| **Backend (`hotel-booking-be`)** | `.\mvnw.cmd test` | **PASS** — `202 / 202` tests (Flyway `V1` → `V15`, 0 failures, 0 errors, JaCoCo 158 classes) |
| **Web Portal (`hotel-booking-fe`)** | `npx tsc --noEmit` · `npm run test` · `npm run build` | **PASS** — `0` lỗi TypeScript, `11 / 11` Vitest PASS, Vite production build sạch |
