# 📘 Tài liệu Giải quyết Bug & Thiết kế — Sprint 2 (`P1`: MinIO, Anti-Overbooking, State Machine & Payment/Refund)

> Ghi chép các lỗi cốt lõi nghiệp vụ từ Sprint 2 và cách giải quyết theo ngôn ngữ dễ hiểu, trực diện để đội ngũ phát triển và vận hành nắm nhanh bản chất vấn đề.

---

## 1. [P1-01 / HBV2-13] Thay thế Cloudinary bằng MinIO Object Storage, Quản lý vòng đời ảnh & Sửa lỗi CRUD ảnh

### Vấn đề thực tế (Tại sao lại lỗi?)
1. **Ảnh bìa khách sạn tự biến mất sau 1 tiếng:** Cơ chế cũ lưu mọi ảnh mới tải lên vào bảng tạm `uploaded_file` với hạn 1 giờ, nhưng khi tạo mới khách sạn lại quên xóa ảnh khỏi bảng tạm — kết quả là cứ đúng 1 tiếng sau, tác vụ dọn rác tự động xóa luôn ảnh bìa của khách sạn vừa tạo!
2. **Đội lốt file độc hại khi upload:** API upload cũ nhận mọi loại file mà không kiểm tra dung lượng hay nội dung thật bên trong (Magic Bytes), cho phép kẻ xấu tải lên `.svg` chứa mã độc XSS hoặc file `.exe` đổi đuôi thành `.png`.
3. **Phụ thuộc dịch vụ ngoài & rác ảnh tĩnh:** Dự án cài `cloudinary-http44`, chứa hơn 30 ảnh rác trong `src/main/resources/static/images/` và gán cứng `"avt.png"` cho tài khoản mới.

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Chuyển 100% sang MinIO S3 tự chủ:** Gỡ bỏ hoàn toàn `cloudinary-http44` và xóa sạch `static/images/`, thay bằng `StorageService` + `MinioStorageServiceImpl` (`io.minio:minio`) chia 3 kho rõ ràng (`hotel-avatars`, `hotel-accommodations`, `hotel-public`).
- **Kiểm tra "chứng minh thư" thật của ảnh (`FileValidationUtil`):** Trước khi cho lưu vào MinIO, hệ thống kiểm tra đủ 4 lớp: dung lượng `<= 5 MB`, tên file không chứa `../`, đúng đuôi + `Content-Type` (`JPG/PNG/WebP`), và soi **Magic Bytes** (những byte đầu tiên của file) để chặn sạch file giả mạo với mã lỗi `400 INVALID_FILE_FORMAT`. Đồng thời giới hạn tối đa `8` ảnh xem trước cho mỗi loại phòng.
- **Vòng đời ảnh an toàn (`media_assets` — Flyway `V2`):**
  - Ảnh mới tải lên mang trạng thái `TEMPORARY`. Khi gắn vào User / Khách sạn / Loại phòng, trạng thái chuyển sang `ATTACHED` (bất khả xâm phạm).
  - Khi thay ảnh mới, ảnh cũ chuyển sang `PENDING_DELETE` (bỏ qua mọi ảnh mặc định trong `/defaults/`).
  - Tác vụ dọn dẹp (`cleanupOrphanMediaAssets`) chỉ xóa những ảnh `TEMPORARY` hoặc `PENDING_DELETE` quá **24 giờ** và **đối chiếu lại toàn bộ DB** xác nhận không còn bảng nào tham chiếu tới trước khi xóa thật trên MinIO.
- **Tự động ghép link đầy đủ:** Mọi API trả về `User`, `Accommodation`, `RoomType` đều tự động ghép `${MINIO_PUBLIC_URL}/{objectKey}`, đồng thời chuẩn hóa ảnh đại diện mặc định về `hotel-avatars/defaults/default-avatar.png`.


---

## 2. [P1-02 / HBV2-14] Chống Overbooking tuyệt đối bằng Khóa Bi Quan (`SELECT ... FOR UPDATE SKIP LOCKED`)

### Vấn đề thực tế (Tại sao lại lỗi?)
1. **Hai khách cùng bấm đặt phòng cuối cùng nhưng cả hai đều lọt qua:** Code cũ tách làm 2 bước rời rạc: bước 1 hỏi xem phòng nào trống (`findRoomAvailableByRoomTypeId`), bước 2 mới lấy phòng đầu tiên ra khóa (`findByIdWithOptimisticLock`). Giữa 2 bước đó, 2 luồng cùng nhìn thấy "phòng 101 đang trống" và cùng lao vào đặt, gây bán trùng phòng (Double Booking).
2. **Gặp lỗi giả dù khách sạn còn nhiều phòng:** Nếu khách sạn có 5 phòng trống, 5 khách bấm đặt cùng lúc đều bị trỏ vào đúng `availableRooms.get(0)` (phòng 101) — 1 người đặt được còn 4 người kia bị báo lỗi hết phòng oan dù 4 phòng còn lại vẫn đang trống!
3. **Đặt nhầm phòng của khách sạn đã đóng cửa:** Câu truy vấn tìm phòng cũ quên lọc `accommodations.is_deleted = 0`.

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Tìm và khóa phòng ngay trong 1 nhịp duy nhất (`FOR UPDATE OF r SKIP LOCKED LIMIT 1`):**
  - Viết câu SQL trực tiếp trên MySQL 8 (`findFirstAvailableRoomForUpdateSkipLocked`) lọc đủ điều kiện: khách sạn đang mở (`a.is_deleted = 0`), loại phòng & phòng vật lý đều `ACTIVE` và chưa bị đặt trùng giờ.
  - Nhờ từ khóa **`SKIP LOCKED`**, nếu Luồng A đang khóa phòng 101 thì Luồng B đi tới sẽ **tự động nhảy cóc sang phòng 102** còn trống mà không phải chờ đợi hay báo lỗi oan!
  - Nếu hết sạch phòng, hệ thống trả ngay `409 Conflict` (`ROOM_NOT_AVAILABLE`); còn đặt thành công trả chuẩn `201 Created`.
- **Kiểm tra chéo lần 2 ngay trong `@Transactional(isolation = READ_COMMITTED)`:** Sau khi cầm khóa phòng, kiểm tra lại `existsOverlappingBooking` trước khi `INSERT` đơn đặt phòng để đảm bảo `ALLOW_OVERBOOKING = false` tuyệt đối.
- **Kiểm chứng thực chiến trên MySQL thật (`BookingMySqlConcurrencyIntegrationTest`):**
  - 30 luồng bắn đồng thời tranh 1 phòng cuối → đúng **1 thành công**, **29 báo `409`**, **0 Overbooking**.
  - 10 luồng bắn đồng thời đặt 5 phòng trống → **5 đơn lọt vào 5 phòng vật lý khác nhau**, **0 lỗi `409` giả**.


---

## 3. [P1-03 / HBV2-15] Chuẩn hóa giờ 14:00/12:00, Giữ chỗ 15 phút, ShedLock & Sửa lỗi Cron/Báo cáo

### Vấn đề thực tế (Tại sao lại lỗi?)
1. **Lưu ngược giờ nhận/trả phòng:** Khi tìm phòng trống, hệ thống kiểm tra từ `14:00` đến `12:00`, nhưng lúc lưu đơn đặt phòng lại ghi ngược thành `12:00` đến `14:00`! Hậu quả là khách A trả phòng 14:00 và khách B nhận phòng 12:00 bị đụng nhau 2 tiếng.
2. **Giữ chỗ thanh toán chỉ có 3 phút & Cron chạy đụng nhau:** Khách mới bấm đặt phòng chưa kịp mở ví ZaloPay đã bị hủy đơn sau 3 phút; đồng thời các tác vụ chạy ngầm (`@Scheduled`) chưa có khóa phân tán nên nếu chạy nhiều server cùng lúc sẽ gửi thông báo trùng lặp.
3. **Thông báo nhắc Check-in gửi nhầm cả đơn từ đời nào & dễ gãy giữa chừng:** Hàm nhắc lịch dùng điều kiện `< đầu ngày hôm nay` (nhắc nhầm cả đơn quá khứ), và chỉ cần 1 thiết bị lỗi FCM là dừng ngang vòng lặp, không gửi cho các khách còn lại.
4. **Thống kê đếm sai trạng thái & lỗi SQL `IN ()`:** `getTodayGuests` đếm khách `PENDING` thay vì khách đang ở `CHECKED_IN`; báo cáo số đêm/đơn cộng gộp cả đơn `CANCELED`/`WAITING_FOR_PAYMENT`; Host chưa quản lý cơ sở nào bị lỗi SQL khi truyền danh sách rỗng vào `IN (...)`.

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Thống nhất quy chuẩn thời gian (`BookingPolicyConstants`):**
  - Múi giờ chuẩn hệ thống `Asia/Ho_Chi_Minh`, nhận phòng **`14:00`**, trả phòng **`12:00`**, thời gian giữ chỗ **`15 phút`**, số đêm hợp lệ từ **1–30 đêm**, đặt trước tối đa **365 ngày**.
- **Khóa phân tán ShedLock (`V3__shedlock_table.sql` + `ShedLockConfig`):**
  - Tạo bảng `shedlock` trên MySQL và gắn `@SchedulerLock` cho toàn bộ 3 cron job (`expirePendingBookings`, `notificationForTodayCheckIns`, `cleanupOrphanMediaAssets`) để đảm bảo chỉ đúng 1 máy chủ thực thi tại một thời điểm.
- **Sửa sạch các lỗi Cron & Báo cáo:**
  - Hàm nhắc Check-in 08:00 sáng chỉ quét đúng khoảng `[00:00 hôm nay, 00:00 ngày mai)` theo giờ Việt Nam và bọc `try/catch` từng đơn riêng lẻ.
  - `getTodayGuests` đếm đúng `CHECKED_IN`; các báo cáo tổng đơn/tổng đêm loại bỏ đơn hủy/chờ thanh toán; chặn danh sách rỗng trước câu `IN (...)`.


---

## 4. [P1-04 / HBV2-16] Khóa chặt Booking State Machine (7 trạng thái) & Payment State Machine

### Vấn đề thực tế (Tại sao lại lỗi?)
1. **Nhảy cóc trạng thái tự do gây doanh thu ảo:** Code cũ không có bảng luật chuyển đổi trạng thái. Host có thể chuyển thẳng đơn đã hủy (`CANCELED`) sang `CHECKED_OUT` để tạo doanh thu ảo, hoặc cho khách `CHECKED_IN` dù đơn còn đang `WAITING_FOR_PAYMENT` (chưa trả tiền).
2. **Trạng thái `PENDING` mơ hồ & thiếu trạng thái hết hạn / vắng mặt:** Đơn hết hạn 15 phút trước đây bị đánh dấu là `CANCELED` (lẫn với đơn khách chủ động hủy), chưa phân biệt `EXPIRED` (hết hạn giữ chỗ) và `NO_SHOW` (khách đặt rồi không đến nhận phòng), cũng chưa có `REFUND_PENDING` / `REFUNDED` cho thanh toán.

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Migration dữ liệu sạch (`V4__booking_and_payment_state_machine.sql`):** Tự động chuyển toàn bộ đơn `PENDING` cũ sang `CONFIRMED`, đồng thời cập nhật cột trạng thái của `bookings` lên chuẩn **7 trạng thái** (`WAITING_FOR_PAYMENT`, `CONFIRMED`, `CHECKED_IN`, `CHECKED_OUT`, `EXPIRED`, `CANCELED`, `NO_SHOW`) và `payments` lên **5 trạng thái** (`PENDING`, `SUCCESS`, `FAILED`, `REFUND_PENDING`, `REFUNDED`).
- **Luật giao thông một chiều (`BookingStateMachine` & `PaymentStateMachine`):**
  - `WAITING_FOR_PAYMENT` → chỉ đi được sang `CONFIRMED`, `EXPIRED` (khi cron quét quá 15p), hoặc `CANCELED`.
  - `CONFIRMED` → chỉ đi được sang `CHECKED_IN`, `CANCELED`, hoặc `NO_SHOW` (chỉ được đánh dấu `NO_SHOW` sau giờ Check-in tiêu chuẩn **6 tiếng**).
  - `CHECKED_IN` → chỉ đi được sang `CHECKED_OUT`.
  - Các trạng thái kết thúc (`CHECKED_OUT`, `EXPIRED`, `CANCELED`, `NO_SHOW`) bị **khóa cứng vĩnh viễn**; mọi thao tác đi ngược hoặc nhảy cóc đều bị chặn ngay với `409 Conflict` (`INVALID_STATE_TRANSITION`).


---

## 5. [P1-05 / HBV2-17] Chính sách hủy phòng theo bậc (`TieredRefundPolicy`) & Module Hoàn tiền

### Vấn đề thực tế (Tại sao lại lỗi?)
- Hệ thống cũ chỉ có 1 nút hủy đơn chung chung, không tính số tiền hoàn lại, không có bảng lưu lịch sử hoàn tiền (`refunds`), và cũng chưa phân biệt trường hợp khách tự hủy sát giờ vs. chủ khách sạn chủ động hủy đơn.

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Tạo bảng `refunds` (`V5__refunds_table.sql`) & Bộ tính hoàn tiền `TieredRefundPolicy`:**
  - Đơn chưa thanh toán (`WAITING_FOR_PAYMENT`): hủy miễn phí (0%), giải phóng phòng giữ chỗ ngay.
  - Khách tự hủy đơn đã thanh toán (`CONFIRMED`):
    - Hủy trước giờ nhận phòng **`>= 48 giờ`**: hoàn **100%**.
    - Hủy từ **`24 giờ` đến `< 48 giờ`**: hoàn **50%** (tính bằng `BigDecimal` làm tròn `HALF_UP`).
    - Hủy sát giờ **`< 24 giờ`**: hoàn **0%** (API `/cancel-preview` báo trước rõ ràng; nếu `confirmZeroRefund=false` hệ thống chặn `400 CONFIRMATION_REQUIRED`).
  - Chủ khách sạn / Admin hủy đơn (`POST /bookings/{id}/cancel-by-host`): **bắt buộc nhập lý do** và luôn hoàn **100%** để bảo vệ quyền lợi khách hàng.
  - Đơn đã nhận phòng (`CHECKED_IN`), trả phòng (`CHECKED_OUT`), hết hạn (`EXPIRED`) hoặc `NO_SHOW`: bị chặn `409 INVALID_STATE_TRANSITION`.
- **Quy trình đối soát hoàn tiền:** Tạo bản ghi `Refund` (`PENDING`), chuyển giao dịch sang `REFUND_PENDING`, phát sự kiện `BookingCanceledEvent` / `RefundRequestedEvent`, và cung cấp API `GET /refunds` + `PATCH /refunds/{id}/approve` cho Admin duyệt hoàn tất (`COMPLETED` / `REFUNDED`).


---

## 6. [P1-06 / HBV2-18] Payment Strategy Pattern, ZaloPay Idempotency & Bảo vệ Late Webhook

### Vấn đề thực tế (Tại sao lại lỗi?)
1. **Khách bấm thanh toán nhiều lần tạo ra nhiều giao dịch rác & gọi thư viện HTTP cũ:** `ZaloPayService` dùng `CloseableHttpClient` không có timeout/retry, lại gọi thẳng `MailService.sendEmail` ngay trong `@Transactional` (nếu Gmail chậm là treo luôn giao dịch DB).
2. **Webhook bị gửi trùng hoặc trễ (Late Webhook) gây Double Booking:** Khi ZaloPay gọi lại Webhook lúc đơn đã quá 15 phút (`EXPIRED`), code cũ vẫn ép đơn quay lại thành `CONFIRMED`, dù phòng đó có thể đã được bán cho người khác! Đồng thời chưa đối chiếu số tiền thực nhận với giá đơn hàng (`finalPrice`).

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Kiến trúc Payment Strategy (`PaymentGatewayAdapter` + `PaymentGatewayFactory` + `ZaloPayGatewayAdapter`):**
  - Tách riêng phần giao tiếp cổng thanh toán ra `ZaloPayGatewayAdapter`, sử dụng Spring **`RestClient`** có timeout **`5 giây`** và tự động thử lại tối đa **`3 lần`** (`503 PAYMENT_GATEWAY_UNAVAILABLE` nếu cổng lỗi). Sau này thêm VNPay/Stripe chỉ cần cắm thêm Adapter mới.
- **Chống tạo đơn trùng (Idempotency) & Chống xử lý trùng IPN:**
  - Hỗ trợ `idempotencyKey` trong cửa sổ **60 phút** + ràng buộc `UNIQUE(provider, provider_trans_id)` ở Flyway `V6`.
  - Khi nhận Webhook IPN, khóa bản ghi thanh toán (`FOR UPDATE`), kiểm tra chữ ký MAC và **đối chiếu tuyệt đối `amount == booking.finalPrice`**. Nếu IPN gửi lặp lại thì trả `return_code = 1` ngay, không gửi trùng email (email được gửi bất đồng bộ sau khi DB commit qua `@TransactionalEventListener(AFTER_COMMIT)`).
- **Bảo vệ Late Webhook tuyệt đối:** Nếu đơn đặt phòng đã `EXPIRED` hoặc `CANCELED` mà tiền mới về, hệ thống **tuyệt đối không mở lại phòng**, mà chuyển giao dịch sang `REFUND_PENDING`, tự động tạo bản ghi hoàn tiền **100%** (`LATE_PAYMENT_AFTER_EXPIRY`) và phát sự kiện cảnh báo.


---

## 7. [P1-07 / HBV2-19] Chuẩn hóa Tiền tệ (`BigDecimal`), Giảm giá `0–100%`, Phân trang chuẩn (`PagedResponse`) & Tối ưu Query

### Vấn đề thực tế (Tại sao lại lỗi?)
1. **Giảm giá vượt 100% gây giá âm & sai số dấu phẩy động:** Ô `discount` trước đây không chặn trần `100%`, nếu nhập `200000` (tưởng nhầm là tiền VNĐ) sẽ tính ra giá phòng âm! Tính tiền bằng `Double` cũng dễ bị sai số làm tròn.
2. **Truyền `size=10000` gây tràn bộ nhớ & phân trang thiếu metadata:** Các API danh sách trước đây trả về mảng trần `List<T>` (không biết tổng số trang `totalPages`, `hasNext`), lại không giới hạn kích thước trang tối đa.
3. **Tìm phòng bỏ qua toàn quốc & tìm gần đây thiếu 8 ô xung quanh:** Khi khách không chọn tỉnh/quận (`locationId == null`), câu JPQL cũ vẫn ép `l.locationId = null` nên trả về rỗng `[]`; tính năng tìm gần đây (`nearby`) chỉ quét đúng 1 ô GeoHash nên nếu khách sạn nằm sát mép ô bên cạnh sẽ bị sót.
4. **N+1 Query & Typo:** Nhiều quan hệ `@ManyToOne` mặc định tải `EAGER` gây chậm truy vấn, đồng thời trường `localtion` trong `RoomTypeDetailDTO` bị sai chính tả.

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Chặn giảm giá `0–100%` & Tính tiền bằng `BigDecimal` (`V7`):**
  - Chặn ngay từ DTO (`@DecimalMin("0.0") @DecimalMax("100.0")`), service `patchRoomType` (`400 VALIDATION_ERROR`) và ràng buộc `CHECK` trong MySQL (`V7__bigdecimal_discount_and_indexes.sql`).
  - Tính `originalPrice`, `discountAmount`, `finalPrice` bằng `BigDecimal` làm tròn `HALF_UP`, đảm bảo `finalPrice >= 0`.
- **Phân trang chuẩn `PagedResponse<T>` & Trần `MAX_PAGE_SIZE = 50` (`PaginationUtil`):**
  - Tự động kẹp `page >= 0` và `size <= 50` (truyền `size=10000` tự động giới hạn về `50`), bổ sung endpoint `/paged` trả đủ `content`, `page`, `size`, `totalElements`, `totalPages`, `hasNext`.
- **Tối ưu truy vấn & GeoHash 9 ô:**
  - Sửa `RoomTypeRepository.findAvailableRoomTypes` hỗ trợ `(:locationId IS NULL OR l.locationId = :locationId)`.
  - Nâng cấp `findNearbyAccommodations` quét đủ **9 ô GeoHash** (ô trung tâm + 8 ô hàng xóm) bằng `GeoHash.neighbours(prefix)`.
  - Chuyển các quan hệ `@ManyToOne` chính sang `FetchType.LAZY`, bổ sung composite index (`V7`) và thêm trường `location` chuẩn chính tả song song `localtion`.
