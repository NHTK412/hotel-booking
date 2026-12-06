# 📘 Tài liệu Giải quyết Bug & Thiết kế — Sprint 4 (`P2`: Multi-Role Web Portal & Mobile Customer Flows)

> Ghi chép các hạng mục hoàn thiện Web Portal đa vai trò (Admin / Manager / Receptionist) và Mobile App Customer Flows (`HBV2-27` → `HBV2-33`) theo văn phong dễ hiểu, thực tế.

---

## 1. [P2-FE-02 / HBV2-27] Đồng bộ Web FE với API v2.0: Nối nút Booking, Phân trang & Upload MinIO

### Vấn đề thực tế
1. **Nút thao tác trên bảng Booking chỉ để trưng (`BUG-FE-07`):** `BookingTable.jsx` vẫn bắt trạng thái cũ `PENDING` (thay vì `CONFIRMED`), các nút Nhận phòng / Trả phòng / Hủy đơn không có `onClick`, thiếu đánh dấu `NO_SHOW` và modal xem chi tiết giá/voucher.
2. **Lỗi phân trang & Upload ảnh Cloudinary cũ (`BUG-FE-04`, `BUG-FE-08`):** Bảng Booking rơi về `totalPages` thay vì `totalElements`; `UploadFileService` gọi `/file-upload/cdn` cũ thay vì `/files/upload` (MinIO).
3. **Mất ảnh đại diện & rò rỉ bộ nhớ ObjectURL (`BUG-FE-09`, `BUG-FE-10`):** `UserInfo.jsx` gửi `avatarUrl: null` khi người dùng không đổi ảnh (làm xóa mất avatar cũ), tạo `URL.createObjectURL()` trực tiếp trong render mà không gọi `URL.revokeObjectURL()`, và còn `console.log` trong code production.

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Chuyển 100% upload sang MinIO (`UploadFileService.js`):** Gọi `POST /files/upload?category=...` và `/files/upload/multiple`, chuẩn hóa trả về `{ objectKey, url, filePath }`.
- **Nối trọn bộ thao tác Booking State Machine 7 trạng thái (`BookingService.js`, `BookingTable.jsx`, `BookingPage.jsx`):**
  - Cập nhật đủ 7 tab trạng thái (`WAITING_FOR_PAYMENT`, `CONFIRMED`, `CHECKED_IN`, `CHECKED_OUT`, `CANCELED`, `EXPIRED`, `NO_SHOW`) và tự reset `page = 0` khi đổi cơ sở lưu trú.
  - Gắn `Popconfirm` cho Check-in, Check-out, No-Show; modal Hủy đơn (bắt buộc nhập lý do + thông báo chính sách hoàn tiền 100% qua `POST /bookings/{id}/cancel-by-host`); modal Xem chi tiết hiển thị đầy đủ giá gốc, giảm giá, mã voucher và tổng thanh toán.
- **Sửa triệt để `UserInfo.jsx`:** Dùng `useEffect` tạo/thu hồi `URL.revokeObjectURL()`, chỉ upload lên MinIO (`category=avatars`) khi có ảnh mới, giữ nguyên `avatarUrl` cũ khi không đổi ảnh, chuẩn hóa giới tính `MALE`/`FEMALE`/`OTHER`.

---

## 2. [P2-FE-03A / HBV2-28] Hoàn thiện Web Admin Portal (`/admin/*`)

### Vấn đề thực tế
- Admin Portal v1.0 mới chỉ có quản lý KS, Host và Địa bàn cơ bản; thiếu toàn bộ phân hệ quản trị v2.0: Voucher toàn sàn, Đối soát hoàn tiền & cảnh báo Late Webhook, Kiểm duyệt đánh giá/phê duyệt KS, và tra cứu Audit Logs bất biến.

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Tạo `AdminV2Service.ts` kết nối trọn bộ API Admin v2.0** (`/admin/analytics/platform`, `/admin/accommodations/{id}/approval`, `/admin/accommodations/{id}/assign-host`, `/admin/reviews/{id}/moderation`, `/admin/audit-logs`, `/refunds`, `/vouchers/manage`).
- **Xây dựng 4 màn hình TypeScript + TanStack Query v5 mới dưới `/admin/*`:**
  - `/admin/vouchers` (`AdminVouchersPage.tsx`): CRUD Voucher toàn sàn (`PLATFORM`), bật/tắt trạng thái, xóa mềm có bắt lỗi `409 VOUCHER_IN_USE`.
  - `/admin/refunds` (`AdminRefundsPage.tsx`): Đối soát & phê duyệt hoàn tiền, gắn nhãn cảnh báo đỏ nổi bật cho giao dịch **Late Webhook**.
  - `/admin/reviews` (`AdminReviewsModerationPage.tsx`): Ẩn/khôi phục đánh giá vi phạm & phê duyệt/tạm khóa cơ sở lưu trú có lý do + tự động ghi Audit Log.
  - `/admin/audit-logs` (`AdminAuditLogsPage.tsx`): Tra cứu phân trang 0-based lọc theo `action`, `entityType` kèm Modal đối chiếu JSON `beforeState` vs `afterState` và `traceId`.
- Tích hợp đầy đủ vào `AdminNavigation.jsx` và `router.jsx` dưới `RoleBasedRoute` (`ROLE_ADMIN`).

---

## 3. [P2-FE-03B / HBV2-29] Hoàn thiện Web Host/Manager Portal (`/host/*`)

### Vấn đề thực tế
- Manager chưa có giao diện quản lý Voucher cấp cơ sở (`ACCOMMODATION`), chưa có màn hình theo dõi yêu cầu hoàn tiền thuộc cơ sở mình phụ trách và chưa có Hộp thư Thông báo (Notification Center).

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Tái sử dụng chuẩn component TypeScript + TanStack Query v5:**
  - `/host/vouchers` (`ManagerVouchersPage.tsx`): Tái sử dụng `AdminVouchersPage` ở chế độ `scopeMode="ACCOMMODATION"`, tự gắn `accommodationId` của cơ sở đang chọn.
  - `/host/refunds` (`ManagerRefundsPage.tsx`): Theo dõi yêu cầu hoàn tiền theo đúng `accommodationId` của Manager.
  - `/host/notifications` (`ManagerNotificationsPage.tsx`): Hộp thư thông báo kết nối `/notifications`, hiển thị badge đếm chưa đọc, lọc chưa đọc, đánh dấu đã đọc từng mục hoặc toàn bộ.
- Cập nhật `Navigation.jsx` và `router.jsx` đồng bộ menu Manager (ẩn các mục này với Receptionist).

---

## 4. [P2-FE-03C / HBV2-30] Xây dựng Web Receptionist Portal (`/reception/*`) & Quét QR Check-in

### Vấn đề thực tế
- Lễ tân (`ROLE_RECEPTIONIST`) chưa có màn hình vận hành riêng biệt, vẫn thấy menu Dashboard/Rooms của Quản lý, chưa có modal xác thực mã QR Check-in ký HMAC-SHA256, và tiêu đề ứng dụng trong `index.html` vẫn để mặc định `hotel-booking-fe`.

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Xây dựng Bàn Lễ Tân chuyên biệt (`/reception` — `ReceptionDeskPage.tsx`):**
  - Tìm kiếm nhanh theo mã đơn, tên khách hoặc SĐT; 4 tab vận hành `CONFIRMED`, `CHECKED_IN`, `CHECKED_OUT`, `NO_SHOW`.
  - **Modal Quét / Nhập mã QR Check-in** gọi `POST /bookings/check-in-by-qr`, báo lỗi rõ ràng nếu mã giả mạo, hết hạn 24h hoặc sai cơ sở.
  - Thao tác trực tiếp Check-in, Check-out, No-Show có `Popconfirm`; ẩn hoàn toàn doanh thu, giá phòng, nhân sự, voucher và nút hủy đơn.
- **Siết chặt điều hướng theo vai trò (`Navigation.jsx`):** Lễ tân cố truy cập `/host/dashboard`, `/host/staff`, `/host/vouchers`, `/host/refunds`, `/host/rooms` sẽ tự động chuyển về `/reception`.
- Cập nhật responsive modal (`width="min(520px, 92vw)"`), AntD v6 `styles.body`, và tiêu đề thương hiệu trong `index.html`.

---

## 5. [P2-APP-02 / HBV2-31] Đồng bộ Contract v2.0 trên Mobile: Ảnh MinIO, Upload Avatar & Xóa Hardcode

### Vấn đề thực tế
- 9 màn hình Mobile nối cứng `${AppConfig.baseUrl}images/$fileName` làm vỡ ảnh khi BE trả về full URL từ MinIO; `profile_screen.dart` gọi `POST file-upload/image` bị `404`; `filter_hotel_screen.dart` dùng fallback `assets/images/anh.avif` không tồn tại; `home_screen.dart` ép cứng đổi `"Bình Dương"` thành `"Hồ Chí Minh"`.

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Tạo `MediaUrlResolver` (`lib/core/utils/media_url_resolver.dart`):** Tự nhận diện full URL `http://`/`https://` từ MinIO để render trực tiếp, đồng thời có hàm `isSuccessStatusCode(200..299)` chấp nhận cả `201 Created`.
- **Thay thế trên toàn bộ 9 màn hình** (`home`, `favorite`, `filter`, `hotel_list`, `map`, `profile`, `review_detail`, `room_detail`, `search_hotel`), chuyển upload avatar sang `POST files/upload?category=avatars`, thay ảnh fallback lỗi `.avif` bằng `assets/images/logo.png`, xóa hardcode `"Bình Dương"`.
- Bổ sung unit test cho `MediaUrlResolver` trong `test/core_models_test.dart`.

---

## 6. [P2-APP-03 / HBV2-32] Luồng Booking, Áp Voucher, ZaloPay Polling, Hủy Hoàn Tiền & QR Offline

### Vấn đề thực tế
- Mobile App thiếu màn hình xác minh kết quả thanh toán thực từ Backend sau ZaloPay, thiếu giao diện áp mã Voucher, thiếu hộp thoại hủy phòng theo bậc hoàn tiền (48h/24h/<24h), và tạo mã QR phụ thuộc dịch vụ ngoài `qrserver.com`.

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Màn hình `PaymentResultScreen` (`/payment-result/:bookingId`):** Polling `GET /payments/bookings/{id}/status` mỗi 2 giây (tối đa 10 lần) để hiển thị chính xác `Thành công` / `Đang xử lý` / `Thất bại` và render ngay mã QR Check-in offline.
- **Mã QR Check-in Offline (`OfflineQrDialog` dùng `qr_flutter`):** Sinh QR trực tiếp trên máy từ `checkInQrToken` ký HMAC-SHA256 của Backend, không cần kết nối `qrserver.com`.
- **Hộp thoại hủy phòng theo bậc (`CancelBookingDialog`):** Gọi `GET /bookings/{id}/cancel-preview` hiển thị rõ tỷ lệ hoàn (`100%`/`50%`/`0%`), bắt buộc tích xác nhận khi `< 24h` (0%) trước khi gọi `PATCH /bookings/{id}/cancel`.
- **Áp mã Voucher (`VoucherInputWidget`):** Gọi `POST /vouchers/validate` kiểm tra điều kiện và hiển thị số tiền giảm trước khi đặt phòng.

---

## 7. [P2-APP-04 / HBV2-33] Notification Center, Đăng Xuất Sạch & Dọn Rác Mã Nguồn

### Vấn đề thực tế
- Ứng dụng chưa có màn hình Hộp thư Thông báo lịch sử từ DB; hàm `AppState.logOut()` chưa gọi `FirebaseAuth.instance.signOut()` và `GoogleSignIn().signOut()` khiến dễ dính phiên Google cũ khi đổi tài khoản; tồn tại tệp rác (`data_location.csv`, `cls`) ở thư mục gốc.

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Xây dựng Hộp thư Thông báo (`NotificationCenterScreen` — `/notifications`):** Kết nối `NotificationRepository` (`/notifications`, `/notifications/{id}/read`, `/notifications/read-all`), hỗ trợ lọc chưa đọc, pull-to-refresh, đánh dấu đọc tất cả và bấm vào thông báo Booking mở thẳng lịch sử đặt phòng.
- **Đăng xuất sạch đa nhà cung cấp (`AppState.logOut`):** Thu hồi refresh token phía BE, xóa `FlutterSecureStorage`, gọi `FirebaseAuth.instance.signOut()` + `GoogleSignIn().signOut()`, xóa sạch cache FCM và `SharedPreferences` cũ.
- Dọn tệp rác và xác nhận `flutter test` pass + `flutter analyze` đạt **0 errors**.
