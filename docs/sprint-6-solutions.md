# 📘 Biên Bản Nghiệm Thu & Giải Pháp Thiết Kế — Sprint 6 (`P4`: Chuyển Đổi Cổng Thanh Toán ZaloPay → VNPay)

> Ghi chép đầy đủ quyết định kiến trúc, hạng mục triển khai, hợp đồng API và kết quả kiểm chứng tự động cho **Sprint 6 — Phase P4** (`HBV2-39` → `HBV2-45`) trên 3 nền tảng `hotel-booking-be`, `hotel-booking-app` và `hotel-booking-fe`.

---

## 1. Tổng Quan Sprint 6 & Các Quyết Định Kiến Trúc Đã Chốt (`/grill-me`)

| Hạng mục | Quyết định đã thống nhất |
| :--- | :--- |
| **Kiến trúc API (Extend-First)** | Tái sử dụng `POST /api/payments/create-order` (đổi provider mặc định sang `VNPAY`, mở rộng response thêm `payment_url` & `provider`, giữ `order_url` tương thích ngược), bổ sung `GET /api/payments/vnpay/ipn` và `GET /api/payments/vnpay/return`, giữ nguyên `GET /api/payments/bookings/{bookingId}/status`. |
| **Luồng Mobile App (Flutter)** | Mở trang thanh toán VNPay trực tiếp trong `WebViewScreen`, tự động chặn (`intercept`) `vnp_ReturnUrl` / `vnp_ResponseCode` để chuyển sang `PaymentResultScreen` polling trạng thái đơn và hiển thị QR Check-in Offline. |
| **Bảo vệ Late Webhook** | Trong phạm vi Sprint 6 (trước khi có hệ thống Ví nội bộ ở Sprint 7), giữ cơ chế `LatePaymentDetectedEvent` + `RefundService.createRefundRecord(..., 100%, "LATE_PAYMENT_AFTER_EXPIRY")`, tạo sẵn điểm nối để Sprint 7 cộng thẳng vào Ví Khách hàng. |
| **Dọn dẹp ZaloPay (Zero-Orphan)** | BE: giữ `ProviderEnum.ZALOPAY` + đánh dấu `@Deprecated` cho `ZaloPayGatewayAdapter` và `/zalopay/callback` (bảo toàn dữ liệu lịch sử & regression test); Mobile App & Web FE: chuyển 100% sang VNPay và xóa sạch các file/hàm gọi ZaloPay cũ. |
| **Nhánh Git** | Triển khai đồng bộ trên nhánh `feature/V2/develop-new-features` (đã đồng bộ với `develop`). |

---

## 2. [P4-01 / HBV2-39] Backend: VNPay Payment Strategy 2.1.0, IPN Idempotent & Late Webhook

### Bài toán
- Cổng thanh toán ZaloPay Sandbox đã hết hạn, không thể tiếp tục thanh toán trực tuyến cho luồng đặt phòng Online và chuẩn bị cho luồng quét mã VNPay QR tại quầy (Sprint 8).
- Cần thay thế bằng **VNPay 2.1.0** chuẩn bảo mật **HMAC-SHA512**, đảm bảo chống giả mạo chữ ký, chống IPN trùng lặp (race condition), đối chiếu tuyệt đối số tiền và bảo vệ **Late Webhook** khi đơn đã `EXPIRED`.

### Giải pháp đã triển khai (`hotel-booking-be`)
1. **Flyway Migration `V13` (`HBV2-40`):**
   - Tạo `src/main/resources/db/migration/V13__expand_payment_provider_and_order_url.sql`: mở rộng cột `payments.provider` thêm `WALLET`, `CASH` (`ENUM('PAYPAL','VNPAY','ZALOPAY','WALLET','CASH')`) và mở rộng `payments.order_url` lên `VARCHAR(2048)` để chứa đầy đủ URL VNPay kèm chữ ký 128 ký tự hex mà không bị cắt chuỗi.
   - Đồng bộ `ProviderEnum.java` (thêm `WALLET`, `CASH`; đánh dấu `@Deprecated` cho `ZALOPAY`) và `Payment.java`.
   - Tạo `VnPayProperties.java` (`@ConfigurationProperties("vnpay")`) và khai báo biến môi trường chuẩn Zero-Secret trong `application.properties.example`, `application-prod.properties`, `application-ci.properties`, cũng như `.env.example` và `docker-compose.yml` ở repo gốc.
2. **VNPay Payment Strategy & Controllers (`HBV2-41`):**
   - Tạo `VnPayGatewayAdapter.java` (`implements PaymentGatewayAdapter`):
     - Build đầy đủ tham số chuẩn VNPay 2.1.0 (`vnp_Version`, `vnp_Command`, `vnp_TmnCode`, `vnp_Amount = amountVnd * 100`, `vnp_CurrCode=VND`, `vnp_TxnRef`, `vnp_OrderInfo` đã chuẩn hóa ASCII, `vnp_OrderType`, `vnp_Locale`, `vnp_ReturnUrl`, `vnp_IpAddr`, `vnp_CreateDate`, `vnp_ExpireDate` theo múi giờ `Asia/Ho_Chi_Minh`).
     - Ký và kiểm chứng chữ ký **HMAC-SHA512** bằng so sánh **constant-time** (`MessageDigest.isEqual`) chống timing attack.
   - Cập nhật `PaymentGatewayFactory`, `CreateOrderRequest`, `ZaloPayResponseDTO`, `ZaloPayService`:
     - Đổi provider mặc định sang `ProviderEnum.VNPAY`, truyền `clientIp` từ `HttpServletRequest` (hỗ trợ `X-Forwarded-For`).
     - Triển khai `handleVnPayIpn(Map<String, String>)` với khóa bi quan `findByProviderAndProviderTransIdForUpdate` và đủ 5 mã phản hồi chuẩn VNPay:
       - `97` (`Invalid Checksum`): sai chữ ký HMAC-SHA512.
       - `01` (`Order not Found`): không tìm thấy giao dịch.
       - `02` (`Order already confirmed`): IPN trùng lặp (Idempotent — không xử lý lại, không gửi trùng email).
       - `04` (`Invalid Amount`): sai lệch số tiền (`vnp_Amount != booking.finalPrice * 100`) → chuyển `Payment -> FAILED`.
       - `00` (`Confirm Success`): xác nhận `Payment -> SUCCESS` & `Booking -> CONFIRMED` + bắn `PaymentSucceededEvent`; hoặc xử lý **Late Webhook** (nếu đơn `EXPIRED`/`CANCELED` → `Payment -> REFUND_PENDING`, tạo bản ghi hoàn 100%, bắn `LatePaymentDetectedEvent`, không mở lại phòng); hoặc ghi nhận `FAILED` nếu khách hủy trên cổng.
     - Triển khai `verifyVnPayReturn(Map<String, String>)` chỉ đọc để xác thực chữ ký Return URL (không thay đổi trạng thái DB tại Return URL).
   - Tạo `VnPayController.java` (`GET /payments/vnpay/ipn`, `GET /payments/vnpay/return`), mở `permitAll()` trong `SecurityConfig.java`, bổ sung trường `provider` vào `PaymentStatusController.java`.
3. **Kiểm thử tự động (`HBV2-42`):**
   - Tạo `VnPayPaymentServiceTest.java` (8 test cases) kiểm chứng: tạo URL VNPay 2.1.0, sai chữ ký (`97`), không thấy đơn (`01`), thanh toán hợp lệ (`00`), IPN trùng lặp (`02`), sai số tiền (`04`), Late Webhook hoàn 100% (`00`), và xác thực Return URL.

---

## 3. [P4-02 / HBV2-43] Client (Mobile App & Web FE): Chuyển Luồng VNPay & Dọn Dẹp ZaloPay

### Giải pháp đã triển khai
1. **Mobile App (`hotel-booking-app` — `HBV2-44`):**
   - Tạo bộ Payment chuẩn mới: `CreatePaymentOrderRequest`, `PaymentOrderResponse` (parse null-safe, ưu tiên `payment_url` fallback `order_url`), `PaymentService` (`POST payments/create-order`), `PaymentRepository`.
   - Cập nhật `WebViewScreen`: đổi tiêu đề thành *"Thanh toán VNPay"*, tự động chặn `vnp_ReturnUrl` (`/payments/vnpay/return` hoặc `vnp_ResponseCode`) và điều hướng sang `PaymentResultScreen(bookingId)` để polling trạng thái & hiển thị QR Check-in; gỡ bỏ toàn bộ scheme `zalopay://` / `vn.com.vng.zalopay`.
   - Cập nhật `PaymentScreen` (đổi thẻ phương thức sang **VNPay** — bỏ hotlink ảnh ZaloPay cũ, xóa `print()` debug thừa), `CalendarDetailScreen` (thanh toán lại đơn chờ), và `PaymentResultScreen` (nhãn xác nhận VNPay).
   - Xóa sạch 4 file ZaloPay cũ mồ côi (`zalopay_request.dart`, `zalopay_response.dart`, `zalopay_repository.dart`, `zalopay_service.dart`).
   - Bổ sung unit test cho `CreatePaymentOrderRequest` & `PaymentOrderResponse` trong `test/core_models_test.dart`.
2. **Web Portal (`hotel-booking-fe` — `HBV2-45`):**
   - Xác minh không còn bất kỳ service/endpoint gọi ZaloPay mồ côi nào trong `src/`.
   - Bổ sung `PAYMENT_PROVIDER_CONFIG` (`VNPAY` → *VNPay*, `WALLET` → *Ví nội bộ*, `CASH` → *Tiền mặt*, `ZALOPAY` → *ZaloPay (Cũ)*) trong `src/config/themeConfig.js` và type `PaymentProvider` trong `src/types/api.ts`.

---

## 4. Kết Quả Kiểm Chứng Chất Lượng (Quality Gates)

| Thành phần | Lệnh kiểm chứng | Kết quả |
| :--- | :--- | :---: |
| **Backend (`hotel-booking-be`)** | `.\mvnw.cmd test` | **PASS** — `193 / 193` tests (0 failures, 0 errors, Flyway `V1` → `V13` trên MySQL, JaCoCo 138 classes) |
| **Mobile App (`hotel-booking-app`)** | `flutter analyze --no-fatal-infos --no-fatal-warnings` & `flutter test` | **PASS** — `0 errors`, `6 / 6` tests PASS |
| **Web Portal (`hotel-booking-fe`)** | `npx tsc --noEmit` · `npm run test` · `npm run build` | **PASS** — `0` lỗi TypeScript, `11 / 11` Vitest PASS, Vite production build sạch (`3.46s`) |
| **Zero-Secret Check** | Rà soát file cấu hình mới | **PASS** — Toàn bộ key VNPay nạp từ biến môi trường; `application-ci.properties` dùng placeholder low-entropy an toàn cho Gitleaks |
