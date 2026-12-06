# 📘 Tài liệu Giải quyết Bug & Thiết kế — Sprint 3 (`P2`: BE High-Impact & Client Foundation)

> Ghi chép các bài toán nâng cấp cốt lõi từ Sprint 3 (`HBV2-20` → `HBV2-26`) và cách giải quyết theo văn phong thực tế, dễ hiểu để đội ngũ phát triển và vận hành nắm nhanh bản chất.

---

## 1. [P2-BE-01 / HBV2-20] Xây dựng Module Voucher / Promotion (Platform & Accommodation + Atomic Quota)

### Vấn đề thực tế
1. **Rủi ro âm/vượt lượt sử dụng (Overselling Voucher) khi chạy Flash Sale:** Nếu 15 khách hàng cùng bấm đặt phòng áp 1 mã khuyến mãi chỉ còn 3 lượt (`total_quota = 3`), cách kiểm tra `used_count < total_quota` thông thường trên tầng Java sẽ bị race condition khiến cả 10–15 đơn cùng lọt qua.
2. **Mất oan lượt khuyến mãi khi khách không thanh toán hoặc hủy phòng:** Khách tạo đơn giữ chỗ 15 phút rồi bỏ không thanh toán (`EXPIRED`), hoặc hủy phòng trước check-in (`CANCELED`), nhưng lượt voucher đã trừ không được hoàn lại.
3. **Phân quyền & xóa nhầm lịch sử:** Cần tách biệt rõ voucher toàn sàn (`PLATFORM` — chỉ Admin tạo/quản lý) và voucher riêng từng cơ sở (`ACCOMMODATION` — Manager chỉ thao tác được cơ sở mình phụ trách), đồng thời chặn xóa cứng/xóa mềm voucher đã có người dùng.

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Thiết kế 2 bảng tách bạch (Flyway `V8__vouchers_and_voucher_usages.sql`):**
  - `vouchers`: lưu cấu hình mã (`code UNIQUE`), phạm vi (`PLATFORM`/`ACCOMMODATION`), loại giảm (`PERCENTAGE` có trần `max_discount_amount` hoặc `FIXED_AMOUNT`), đơn tối thiểu `min_order_value`, `total_quota`, `used_count`, `max_usage_per_user`, khoảng hiệu lực `start_at`–`end_at`.
  - `voucher_usages`: gắn `UNIQUE (booking_id)` đảm bảo mỗi đơn tối đa 1 voucher (`MAX_VOUCHERS_PER_BOOKING = 1`), lưu trạng thái `APPLIED` / `RELEASED`.
- **Trừ quota nguyên tử trong cùng transaction đặt phòng:**
  - Khi khách đặt phòng có `voucherCode`, `BookingService.createBooking` gọi `VoucherService.redeemVoucherForBooking` sử dụng khóa bi quan `SELECT ... FOR UPDATE` (`findByCodeForUpdate`) ngay trên dòng `vouchers` của MySQL.
  - Mọi kiểm tra (trạng thái `ACTIVE`, thời hạn, phạm vi cơ sở, đơn tối thiểu, `used_count < total_quota`, giới hạn mỗi user) đều chạy dưới khóa dòng — hết lượt lập tức trả `409 Conflict` (`VOUCHER_EXHAUSTED`) và rollback toàn bộ đơn.
- **Tự động hoàn quota & phát Domain Event:**
  - Khi đơn hết hạn (`expirePendingBookings`) hoặc bị hủy (`BookingService.cancelBookingByCustomer`, `RefundService.executeCancellation`), hệ thống gọi `releaseVoucherForBooking` khóa dòng voucher, chuyển `voucher_usages` sang `RELEASED`, giảm `used_count` về đúng số thực tế và phát `VoucherReleasedEvent`.
  - Chặn xóa voucher đã có lượt dùng (`ALLOW_VOUCHER_DELETE_WITH_USAGE = false` → trả `409 VOUCHER_IN_USE`), khuyến nghị chuyển sang `INACTIVE`.
- **Kiểm chứng thực chiến (`VoucherMySqlConcurrencyIntegrationTest`):** 15 luồng đồng thời tranh `totalQuota = 3` trên MySQL 8 thật → đúng **3 đơn thành công** (`used_count = 3`), **12 luồng trả `409 VOUCHER_EXHAUSTED`**, hủy 1 đơn thì `used_count` tự động hoàn về **2**.

---

## 2. [P2-BE-02 / HBV2-21] Xây dựng Module Notification History (DB + FCM + API Read/Unread)

### Vấn đề thực tế
1. **Thông báo "bốc hơi" nếu người dùng tắt mạng hoặc lỡ tay vuốt mất:** Phiên bản v1.0 chỉ gọi `FcmService.sendNotification` trực tiếp mà không lưu DB. Nếu máy tắt nguồn, mất mạng hoặc người dùng bấm bỏ qua banner, toàn bộ thông báo đặt phòng/thanh toán/hoàn tiền biến mất hoàn toàn, không thể xem lại.
2. **Nguy cơ IDOR khi đánh dấu đã đọc:** Nếu API `PATCH /notifications/{id}/read` không kiểm tra chủ sở hữu, người dùng khác có thể đoán ID và đánh dấu đã đọc thông báo của người khác.
3. **Lỗi FCM làm nghẽn luồng chính:** Gửi FCM đồng bộ ngay trong transaction đặt phòng/thanh toán vừa chậm vừa có nguy cơ fail khi Firebase bị nghẽn tạm thời.

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Lưu lịch sử bền vững trong DB (Flyway `V9__notifications_table.sql`):**
  - Tạo bảng `notifications` kèm composite index `idx_notifications_user_unread (user_id, is_read, created_at)` giúp truy vấn hộp thư và đếm số chưa đọc cực nhanh.
- **Lắng nghe sự kiện tự động & Đẩy FCM bất đồng bộ có Retry (`NotificationEventListener` + `NotificationService`):**
  - Tự động lưu lịch sử cho toàn bộ sự kiện quan trọng: `BookingCreatedEvent`, `PaymentSucceededEvent` (`BOOKING_CONFIRMED`), `BookingExpiredEvent`, `BookingCanceledEvent`, `RefundRequestedEvent`, `RefundCompletedEvent`, `LatePaymentDetectedEvent`, và `CHECKIN_REMINDER` từ lịch nhắc 08:00 sáng.
  - Sau khi lưu DB thành công, phát `NotificationDispatchedEvent` chạy `@Async` để gửi FCM tới tất cả thiết bị của user, tự động thử lại tối đa **3 lần** (`NOTIFICATION_RETRY_LIMIT = 3`, `FEATURE_FCM_PUSH_ENABLED = true`). Kể cả khi FCM hỏng hoàn toàn, lịch sử thông báo trong DB vẫn nguyên vẹn.
- **Bộ API Hộp thư chống IDOR (`NotificationController` — `/notifications`):**
  - `GET /notifications` (phân trang `PagedResponse`, lọc `isRead`), `GET /notifications/unread-count`, `PATCH /notifications/{id}/read` (so khớp `notification.user.id == currentUser.id`, lệch trả `403 AccessDeniedException`), `PATCH /notifications/read-all`.

---

## 3. [P2-BE-03 / HBV2-22] Xây dựng Immutable Audit Log & Chuẩn hóa Soft Delete (`deleted_at`/`deleted_by`)

### Vấn đề thực tế
1. **Không có dấu vết truy cứu các thao tác nhạy cảm:** Khi Admin duyệt hoàn tiền, khóa/xóa tài khoản, hoặc Host thay đổi trạng thái đơn/xóa phòng, hệ thống không ghi lại ai làm, làm lúc nào, trước và sau thay đổi ra sao (`before_state` / `after_state`), và gắn với `trace_id` nào.
2. **Xóa mềm thiếu kiểm soát dữ liệu liên kết:** Các bảng chính mới chỉ có cờ `is_deleted`, chưa lưu thời điểm (`deleted_at`) và người thực hiện (`deleted_by`); đồng thời cho phép xóa mềm khách sạn/loại phòng/phòng ngay cả khi đang có đơn đặt phòng hoạt động (`WAITING_FOR_PAYMENT`, `CONFIRMED`, `CHECKED_IN`).

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Bảng `audit_logs` bất biến (append-only) qua Flyway `V10__audit_logs_and_soft_delete_columns.sql`:**
  - Entity `AuditLog` gắn `@Immutable` cùng `@PreUpdate`/`@PreRemove` ném `UnsupportedOperationException`.
  - `AuditLogRepository` kế thừa trực tiếp `Repository<AuditLog, Long>` (không dùng `JpaRepository`) nên không hề tồn tại hàm `delete`/`deleteById` ở tầng code.
  - `AuditLogService.record(...)` tự động bắt `traceId` từ MDC / header `X-Trace-Id`, IP client từ request, serialize `before_state` & `after_state` sang JSON, lưu DB và phát `AuditLogRecordedEvent`.
  - `AdminAuditLogController` (`GET /admin/audit-logs`, chỉ `ROLE_ADMIN`) cho phép tra cứu phân trang lọc theo `actorId`, `action`, `entityType`, khoảng thời gian `from`–`to`.
- **Chuẩn hóa Soft Delete & Chặn xóa khi còn đơn hoạt động:**
  - Bổ sung `deleted_at` và `deleted_by` cho `accommodations`, `room_types`, `rooms`, `users`, `accommodation_staff` (tự xóa sạch khi restore).
  - Bổ sung 3 truy vấn kiểm tra đơn hoạt động trong `BookingRepository` và chặn xóa mềm trả **`409 Conflict` (`DELETE_CONFLICT_LINKED_DATA`)** tại `AccommodationService` (`ALLOW_DELETE_ACCOMMODATION_WITH_BOOKING = false`) và `RoomTypeService` (`ALLOW_DELETE_ROOMTYPE_WITH_ACTIVE_BOOKING = false`, `ALLOW_DELETE_ROOM_WITH_ACTIVE_BOOKING = false`).

---

## 4. [P2-BE-04 / HBV2-23] Kích hoạt Redis Caching & Spring Internal Domain Events (`@TransactionalEventListener` + `@Async`)

### Vấn đề thực tế
1. **Cấu hình Redis Cache bị "chết" (`BUG-BE-22`):** `RedisConfig` khai báo `RedisCacheManager` nhưng thiếu `@EnableCaching` và chưa gắn `@Cacheable`/`@CacheEvict`, khiến mọi lượt đọc danh mục địa điểm, khách sạn, loại phòng đều đâm thẳng vào MySQL.
2. **Gửi Email/FCM đồng bộ & mất `traceId` khi chạy nền (`BUG-BE-24`):** Nếu không có `@EnableAsync` và `TaskDecorator`, tác vụ gửi email/FCM sẽ làm chậm hoặc kéo dài transaction chính, đồng thời khi nhảy sang worker thread thì `MDC traceId` bị mất trắng, không thể truy vết log theo request gốc.

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Kích hoạt Redis Cache thật với TTL phân tầng (`RedisConfig`):**
  - Bật `@EnableCaching`, tách 3 vùng cache rõ ràng: `locations` (**60 phút**), `accommodations` (**15 phút**), `roomTypes` (**15 phút**), tắt cache giá trị `null`.
  - Gắn `@Cacheable` trên `LocationService`, `AccommodationService.getAccommodationById` (cho public catalog), `RoomTypeService.getRoomTypeById` và `@CacheEvict` tự động khi cập nhật/xóa/khôi phục.
  - Cài `CacheErrorHandler` chịu lỗi: nếu Redis tạm ngắt kết nối, hệ thống ghi log cảnh báo và tự rơi về đọc DB thay vì ném lỗi 500.
- **Async Executor có giới hạn & giữ nguyên `traceId` (`AsyncConfig` + `MdcTaskDecorator`):**
  - Bật `@EnableAsync` với `ThreadPoolTaskExecutor` (`core=4`, `max=12`, `queue=200`, `CallerRunsPolicy`) và `MdcTaskDecorator` sao chép toàn bộ `MDC` từ request thread sang worker thread rồi dọn sạch ở `finally`.
  - Bổ sung `OtpRequestedEvent`, `PasswordResetCompletedEvent`, `AuthEventListener` và nâng cấp `PaymentNotificationListener` với cơ chế thử lại tối đa **3 lần** (`NOTIFICATION_RETRY_LIMIT = 3`), đảm bảo lỗi SMTP không bao giờ làm rollback transaction chính.

---

## 5. [P2-BE-05 / HBV2-24] Hoàn thiện API Admin Approval/Multi-Host, Payment Status Polling & Signed QR HMAC

### Vấn đề thực tế
1. **Thiếu luồng quản trị chuẩn cho Admin:** Hệ thống chưa có trạng thái phê duyệt cơ sở (`PENDING`/`APPROVED`/`REJECTED`/`SUSPENDED`), chưa có API gán thêm cơ sở cho Host hiện có kèm Audit Log, chưa kiểm duyệt ẩn đánh giá vi phạm và chưa có KPI tổng quan toàn sàn.
2. **Mobile App không có cách xác minh kết quả thanh toán an toàn sau WebView ZaloPay:** App cần gọi API polling trạng thái thanh toán của đơn đặt phòng thay vì tin vào tham số trả về từ URL phía client.
3. **Mã QR Check-in cũ dễ bị giả mạo (`BUG-APP-03`):** Dùng chuỗi thô `booking_{id}` gọi qua `qrserver.com` khiến bất kỳ ai cũng tự tạo QR check-in giả cho đơn của người khác.

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Mở rộng Schema (Flyway `V11__approval_status_and_review_moderation.sql`):** Thêm `approval_status`/`approval_reason` trên `accommodations` và `is_hidden`/`moderation_reason`/`moderated_by`/`moderated_at` trên `reviews`.
- **Bộ API Quản trị (`AdminOperationsController` — `/admin/*`, chỉ `ROLE_ADMIN`):**
  - `PATCH /admin/accommodations/{id}/approval`: duyệt/từ chối/tạm khóa (bắt buộc lý do khi `REJECTED`/`SUSPENDED`) + tự động ghi `AuditLog` + evict cache.
  - `POST /admin/accommodations/{id}/assign-host`: gán tài khoản `ROLE_HOST` hiện có vào cơ sở mới, chặn trùng `409 HOST_ALREADY_ASSIGNED` + ghi `AuditLog`.
  - `PATCH /admin/reviews/{id}/moderation`: ẩn/khôi phục review vi phạm + ghi `AuditLog`.
  - `GET /admin/analytics/platform`: tổng hợp KPI người dùng, cơ sở, đơn đặt phòng và doanh thu toàn sàn.
- **Payment Status Polling (`PaymentStatusController` — `GET /payments/bookings/{bookingId}/status`):**
  - Chống IDOR chặt chẽ (chỉ chủ đơn, Admin hoặc Manager của cơ sở mới xem được), trả về `bookingStatus`, `paid`, `paymentStatus`, `appTransId` và tự động đính kèm `checkInQrToken` nếu đơn đã `CONFIRMED`.
- **Signed Check-in QR (`CheckInQrService` + `CheckInQrController`):**
  - Ký payload `bookingId:accommodationId:expiresAt` bằng **HMAC-SHA256** (`CHECKIN_QR_HMAC_TTL_HOURS = 24`) và so khớp chữ ký thời gian hằng (`MessageDigest.isEqual`).
  - `POST /bookings/check-in-by-qr` từ chối mọi token giả mạo (`400 QR_TOKEN_INVALID`), hết hạn (`400 QR_TOKEN_EXPIRED`), hoặc lễ tân khác cơ sở (`403 AccessDenied`), đồng thời chuyển đơn hợp lệ `CONFIRMED → CHECKED_IN` kèm ghi `AuditLog`.

---

## 6. [P2-FE-01 / HBV2-25] Migrate Web FE sang TypeScript Strict, TanStack Query v5, RHF/Zod & Auth Queue

### Vấn đề thực tế
1. **Codebase JavaScript thuần dễ phát sinh lỗi runtime:** Không có TypeScript strict kiểm tra kiểu dữ liệu ở build-time, không có `ErrorBoundary` nên một lỗi render nhỏ cũng làm trắng toàn trang.
2. **Fetch dữ liệu thủ công bằng `useEffect` trong `GlobalContext`:** Dễ bị race condition, không có cơ chế cache/invalidate chuẩn, không tự động dọn cache khi đăng xuất.
3. **Thiếu chuẩn validation form đồng bộ Backend:** Các form tạo phòng/khách sạn/nhân sự/voucher chưa có schema validation tập trung dùng chung.

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Thiết lập TypeScript Strict + ESLint + Prettier:**
  - Cấu hình `tsconfig.json` (`strict: true`, `strictNullChecks: true`, `forceConsistentCasingInFileNames: true`, `allowJs: true` để hỗ trợ migrate an toàn từng phần), `.prettierrc`, và `eslint.config.js` dùng `typescript-eslint` + cảnh báo `console.log`.
  - Bọc toàn ứng dụng bằng `<StrictMode>` + `<GlobalErrorBoundary>` (hiển thị trang khôi phục thân thiện thay vì màn hình trắng) + `<QueryClientProvider>`.
- **Chuẩn hóa API & TanStack Query v5:**
  - Tạo `src/types/api.ts` (`ApiResponse`, `ErrorResponse`, `PagedResponse`, `extractErrorMessage`), `src/lib/queryClient.ts`, `src/hooks/useAuthQueries.ts` (`useCurrentUser`, `useMyAccommodations`).
  - Migrate `AxiosConfig.ts` (giữ Access Token in-memory, `withCredentials: true`, header `X-Client-Platform: WEB` + `X-Device-Id`, Refresh Token Request Queue chống gọi trùng `/auth/refresh-token` khi nhiều request cùng trả `401`) và `GlobalContext.tsx` (dùng TanStack Query, gọi `queryClient.clear()` khi logout).
- **Zod Validation Schemas (`src/schemas/validationSchemas.ts`):** Đồng bộ toàn bộ rule với Backend (`loginSchema`, `roomTypeSchema` giá > 0 & giảm giá 0–100%, `accommodationSchema`, `staffSchema` định dạng SĐT Việt Nam, `voucherSchema`).
- **Kiểm chứng:** `npx tsc --noEmit` và `npm run build` đều xanh 0 lỗi.

---

## 7. [P2-APP-01 / HBV2-26] Refactor Flutter sang Feature-first, Riverpod + `get_it`, Dio Singleton Queue & Cấu hình iOS/Android

### Vấn đề thực tế
1. **Khởi tạo `GoRouter` ngay trong `Widget.build()` và nháy màn Login khi mở app (`BUG-APP-09`):** Mỗi lần `MyApp` rebuild là `GoRouter` bị tạo mới lại; đồng thời khi app đang đọc token từ `FlutterSecureStorage`, màn Login bị nháy lên trước khi chuyển sang Home.
2. **Parse JSON & Enum thiếu an toàn (`BUG-APP-11`):** Khi Backend nâng cấp thêm trạng thái mới (7 trạng thái Booking, 5 trạng thái Payment) hoặc trả giá trị `null`/int thay vì double, app dễ crash do ép kiểu trực tiếp.
3. **Thiếu cấu hình iOS & Android signing chuẩn (`BUG-APP-01`, `BUG-APP-14`):** `ios/Runner/Info.plist` chưa khai báo quyền Location/Photo/Camera, URL scheme `hotelbooking` và `LSApplicationQueriesSchemes` cho ZaloPay; Android `release` build ký cứng bằng `debug` keystore; log HTTP chưa che `Authorization` header.

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Kiến trúc Feature-first + DI (`get_it`) + Riverpod:**
  - Cài đặt `flutter_riverpod`, `get_it`, `connectivity_plus`; đăng ký singleton qua `lib/core/di/service_locator.dart` (`SecureTokenStorage`, `ApiClient`, `Dio`, `Connectivity`, `AppState`, `AppRouter`).
  - Tổ chức sẵn lớp repository & Riverpod providers dưới `lib/features/{auth,voucher,notification,payment}/` dùng chung 1 `Dio` singleton.
- **Nâng cấp `ApiClient` & Interceptor an toàn:**
  - Ghép chuỗi 3 interceptor trên 1 `Dio` singleton: `ConnectivityInterceptor` (chặn gọi mạng khi offline) → `AuthInterceptor` (`QueuedInterceptor` tự refresh token từ `FlutterSecureStorage` khi gặp `401`) → `SafeLoggingInterceptor` (chỉ log ở `kDebugMode` và luôn che `Authorization: Bearer ***`).
- **Null-safe Models & Enums (`lib/core/models/`):**
  - `BookingStatusEnum` (đủ 7 trạng thái + `unknown`), `PaymentStatusEnum` (đủ 5 trạng thái + `unknown`), `safeAsDouble`/`safeAsInt`/`safeAsString`/`safeAsBool`, `PagedResponse<T>`, `ApiError` — kiểm chứng bằng `test/core_models_test.dart` (3/3 pass).
- **Chống nháy màn Login & Cấu hình nền tảng:**
  - Khởi tạo `late final GoRouter router` 1 lần duy nhất trong `AppRouter`, thêm màn `/splash` (`SplashScreen`) đợi `AppState.initialized == true` rồi mới điều hướng.
  - Bổ sung đầy đủ quyền & URL schemes (`hotelbooking`, `zalopay`, `zalo`, `GMSApiKey`) vào `ios/Runner/Info.plist` và hỗ trợ `key.properties` cho Android release signing trong `android/app/build.gradle.kts`.
  - Gỡ import `firebase_options.dart` (file secret đã gitignore từ Sprint 1) để `flutter analyze` đạt **0 errors**.
