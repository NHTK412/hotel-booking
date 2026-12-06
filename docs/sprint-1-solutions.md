# Nhật Ký Giải Quyết Bug & Ý Tưởng Thiết Kế — Sprint 1 (Phase 0)

> Tài liệu này ghi lại bằng **ngôn ngữ đời thường, dễ hiểu** (không học thuật rườm rà) về nguyên nhân lỗi, ý tưởng sửa và kết quả thực tế cho toàn bộ 8 task của **Sprint 1 (`HBV2-5` → `HBV2-12`)**.

---

## 1. `[HBV2-6]` (`P0-02`) — Đồng bộ code bị thất lạc giữa các nhánh Git của FE & BE

### Vấn đề gặp phải là gì?
- **Ở Web FE (`hotel-booking-fe`):** Nhánh `master` và `develop` đang dừng ở commit khởi tạo ban đầu (`project init` — thiếu sạch thư mục `services/`, chạy `npm run build` là báo lỗi ngay). Trong khi đó, toàn bộ **36 commit** giao diện thật (trang Admin, trang Host, bản đồ Leaflet, quản lý nhân sự...) lại nằm lẻ loi bên nhánh `origin/feat/login-ui`.
- **Ở Backend (`hotel-booking-be`):** Có một nhánh cũ từ tháng 5 (`origin/feat/hotel-management-endpoints`) chưa gộp vào `develop`. Nếu gộp nguyên nhánh cũ vào thì bị xung đột hàng loạt vì cấu trúc thư mục Backend đã đổi mới, nhưng bỏ luôn thì lại mất mất API thống kê đơn theo tháng (`/bookings/host/{id}/monthly-report`) và bản vá lỗi xóa nhầm ảnh mới khi sửa loại phòng (`RoomTypeService.updateRoomType`).

### Ý tưởng giải quyết
- **Với Web FE:** Gộp thẳng nhánh `origin/feat/login-ui` (`da49fa9`) về nhánh sửa lỗi rồi kiểm tra lại toàn bộ đường dẫn `import` xem có chỗ nào viết sai chữ hoa/thường không (vì Windows không phân biệt hoa/thường nhưng lên Docker Linux sẽ gãy build ngay).
- **Với Backend:** Không gộp mù cả nhánh cũ để tránh đè hỏng code mới, mà **chắt lọc đúng 2 phần còn thiếu** mang sang nhánh mới:
  1. Bổ sung API `GET /bookings/host/{accommodationId}/monthly-report` + `BookingReportMonthDTO`.
  2. Sửa lại thứ tự xóa ảnh trong `RoomTypeService.updateRoomType` (chỉ xóa ảnh cũ khi người dùng thực sự đổi ảnh khác, không xóa nhầm ảnh vừa upload, và cập nhật đủ `description`, `capacity`, `bedroom`).
- Đưa sẵn bộ tài liệu hướng dẫn AI & thiết kế (`AGENTS.md`, `DESIGN.md`) vào cả 3 repo để các bước tiếp theo đi đúng một chuẩn.

### Kết quả kiểm tra
- Kiểm tra toàn bộ đường dẫn `import` trong `hotel-booking-fe/src`: **0 lỗi lệch hoa/thường**.
- Chạy `npm ci && npm run build` (Vite 8): **build thành công 100%**.
- Chạy bộ test Maven trên `hotel-booking-be`: **biên dịch và pass toàn bộ test**.


---

## 2. `[HBV2-5]` (`P0-01`) — Dọn sạch mật khẩu & khóa bí mật bị lộ trong code (Zero-Secret)

### Vấn đề gặp phải là gì?
- Nhiều thông tin nhạy cảm đang nằm phơi bày trực tiếp trong các file được đẩy lên GitHub:
  - **Backend:** `docker-compose.yml` và `.env.example` chứa mật khẩu ứng dụng Gmail thật, khóa bí mật Cloudinary, chuỗi ký JWT mặc định dễ đoán và link ngrok cá nhân; `FirebaseConfig` mở file JSON mà quên đóng luồng đọc (`FileInputStream`) và sẽ làm sập ứng dụng ngay lúc khởi động nếu thiếu file key.
  - **Web FE:** Commit thẳng file `.env` và `.env.development` vào Git.
  - **Mobile App:** Ghi cứng Google Maps API Key trong `AndroidManifest.xml`, commit `google-services.json` + `firebase_options.dart`, và dán cứng link ngrok / IP LAN `192.168.1.13` ở 4 chỗ khác nhau trong code Flutter.

### Ý tưởng giải quyết
- **Tách hoàn toàn "cấu hình mẫu" và "bí mật chạy máy cá nhân":**
  - Giữ các file thật (`.env`, `secrets/firebase-sa.json`, `android/local.properties`, `google-services.json`, `firebase_options.dart`) nằm yên trên ổ cứng máy dev để chạy không bị lỗi, nhưng dùng `git rm --cached` + `.gitignore` để **gỡ chúng khỏi Git vĩnh viễn**.
  - Đổi toàn bộ `.env.example`, `application.properties.example` và `docker-compose.yml` sang dùng biến môi trường và nhãn `<CHANGE_ME_...>`, đồng thời tự sinh lại khóa `JWT_SECRET_KEY` ngẫu nhiên chuẩn 384-bit mới cho máy local.
  - Ở `FirebaseConfig.java`: dùng `try-with-resources` tự đóng file an toàn, kèm cờ `firebase.enabled` và kiểm tra file tồn tại để môi trường test/CI không bị crash khi không có file Firebase.
  - Ở Android & Flutter: đọc `MAPS_API_KEY` từ `local.properties` truyền vào `AndroidManifest.xml` qua `manifestPlaceholders`, và gom toàn bộ URL API về một chỗ duy nhất `AppConfig.baseUrl` đọc từ `--dart-define=API_BASE_URL=...`.

### Kết quả kiểm tra
- Quét tự động toàn bộ file đang được Git theo dõi trên cả 3 repo: **0 mật khẩu Gmail, 0 secret Cloudinary, 0 Google Maps key, 0 link ngrok, 0 IP LAN cứng**.
- Backend pass **109/109** test; Web FE `npm run build` thành công.


---

## 3. `[HBV2-11]` (`P0-07`) — Sửa lỗi biến `403` thành `500`, chuẩn hóa khung báo lỗi & khóa chặt cấu hình Production

### Vấn đề gặp phải là gì?
- Khi một người dùng gọi vào API không đủ quyền (ví dụ Customer gọi API của Admin bị chặn bởi `@PreAuthorize`), Spring Security ném ra lỗi `AuthorizationDeniedException` hoặc `org.springframework.security.access.AccessDeniedException`. Nhưng `GlobalExceptionHandler` cũ lại chỉ bắt mỗi class `AccessDeniedException` tự viết của dự án, nên lỗi bị trôi tuột xuống hàm bắt lỗi chung `Exception.class` → **trả nhầm mã `500 Lỗi Server` kèm nguyên văn câu báo lỗi nội bộ ra ngoài**.
- Hai bộ chặn ở tầng filter (`CustomAuthenticationEntryPoint` và `CustomAccessDeniedHandler`) chỉ gán mã `401`/`403` mà trả body trắng trơn, làm Web/App khó đọc lý do lỗi.
- Cấu hình `SecurityConfig` mở toang CORS `*`, còn `application-prod.properties` vẫn bật `ddl-auto=update`, `show-sql=true` và mở công khai trang tài liệu Swagger UI trên môi trường thật.

### Ý tưởng giải quyết
- **Gắn "mã theo dõi cuộc gọi" (`TraceIdFilter`):** Mỗi request đi vào đều được cấp một mã `X-Trace-Id` gắn vào cả header lẫn JSON trả về. Khi có lỗi `500`, server chỉ ghi chi tiết lỗi kèm `traceId` vào file log nội bộ, còn trả về cho người dùng câu thông báo lịch sự chung — không bao giờ lộ câu lệnh SQL hay chi tiết code.
- **Nâng cấp `ApiResponse` & `GlobalExceptionHandler`:** Giữ tương thích 100% với code cũ nhưng bổ sung thêm `code`, `errors[]` (tự động che `***` nếu tên trường là `password`/`token`/`otp`), `traceId`, `timestamp`; bắt đầy đủ cả lỗi phân quyền của Spring Security để trả đúng **`403 ACCESS_DENIED`**, bổ sung sẵn mã **`429 RATE_LIMIT_EXCEEDED`** kèm header `Retry-After`, và cho 2 filter Security trả JSON chuẩn thay vì body rỗng.
- **Khóa cấu hình `prod` & CORS:** Chuyển CORS sang đọc danh sách tên miền cho phép từ biến `CORS_ALLOWED_ORIGINS` (bật `allowCredentials=true` để chuẩn bị cho `HttpOnly` Cookie), đồng thời tắt `show-sql`, tắt Swagger mặc định và đổi `ddl-auto=validate` ở `application-prod.properties`.

### Kết quả kiểm tra
- Viết mới bộ unit test `GlobalExceptionHandlerTest` (5 kịch bản: `403` Spring Security, `403` `@PreAuthorize`, `429 Retry-After`, ẩn chi tiết lỗi `500`, và JSON từ `401`/`403` Security handlers) → pass **114/114** test toàn Backend.


---

## 4. `[HBV2-7]` (`P0-03`) — Vá lỗ hổng chiếm tài khoản (Account Takeover) qua đăng nhập Google OAuth

### Vấn đề gặp phải là gì?
- **Ở Mobile App (`login_screen.dart`):** Sau khi đăng nhập Google qua Firebase, app lại gửi nhầm mã `user.uid` (chỉ là một dòng chữ ID thường) vào ô `idToken` thay vì lấy chuỗi token đã được Google/Firebase ký số (`user.getIdToken()`).
- **Ở Backend (`AuthService.oauthLogin`):** Để "chữa cháy" cho việc app gửi sai hoặc để tiện test local, code cũ viết thêm 2 nhánh dự phòng cực kỳ nguy hiểm: nếu kiểm tra chữ ký Firebase thất bại thì tự cắt chuỗi Base64 ra đọc mà **không thèm kiểm tra chữ ký**, hoặc lấy thẳng `email` + `sub` người dùng tự gõ trong gói tin gửi lên rồi nối vào tài khoản có sẵn. Hệ quả: kẻ xấu chỉ cần biết email của bất kỳ khách hàng nào là đăng nhập thẳng vào tài khoản người đó không cần mật khẩu!

### Ý tưởng giải quyết
- **Xóa sổ 100% đường đi tắt:** Xóa sạch hàm `parseIdTokenPayload` và xóa các trường `sub`/`email` tự khai trong `OauthLoginDTO` (bổ sung `@Valid` + `@NotBlank` cho `idToken`).
- **Tách riêng bộ kiểm tra vé thật (`FirebaseTokenVerifier`):** Mọi yêu cầu `/auth/oauth` bắt buộc phải đi qua `FirebaseAuth.getInstance().verifyIdToken(idToken, true)` (kiểm tra cả chữ ký thật của Google/Firebase lẫn trạng thái token có bị thu hồi chưa). Hễ vé giả, hết hạn hay gửi `uid` chay là trả lỗi **`401 Unauthorized`** ngay lập tức; đồng thời chỉ tự động nối vào tài khoản cũ nếu Firebase xác nhận `emailVerified == true`.
- **Sửa lại App Flutter:** Gọi đúng `await userCredential.user?.getIdToken()` để gửi vé JWT thật lên server.

### Kết quả kiểm tra
- Bổ sung unit test mô phỏng kẻ tấn công gửi JWT giả (`alg: none`) / `uid` chay và thử dùng email của Host/Admin → đều bị chặn đứng bằng `401` / `403`. Toàn bộ **116/116** test Backend pass 100%.


---

## 5. `[HBV2-8]` (`P0-04`) — Nâng OTP lên 6 chữ số, chặn thử sai liên tục (Redis Rate Limit) & bảo mật luồng Đặt lại mật khẩu

### Vấn đề gặp phải là gì?
- **Mã OTP quá ngắn và không có rào chắn:** OTP cũ chỉ có 4 chữ số (`0000`–`9999`) và không giới hạn số lần đoán sai hay tốc độ gửi request → kẻ xấu có thể viết script thử vài giây là trúng mã OTP của cả Admin hoặc Chủ khách sạn.
- **Cấp nhầm "chìa khóa vạn năng" ngay bước OTP:** Hàm `/verify-otp` cũ trả thẳng cặp `accessToken` + `refreshToken` đầy đủ quyền (mà không kiểm tra tài khoản đã bị khóa/xóa chưa).
- **Lộ mật khẩu mới trên thanh địa chỉ URL:** API `POST /auth/reset-password` truyền `newPassword` qua query param (`?newPassword=...`), khiến mật khẩu mới bị lưu nguyên văn vào nhật ký máy chủ / lịch sử proxy; bên Flutter thì màn `ResetPasswordScreen` bị copy-paste nhầm từ màn Đăng ký (`"Tạo tài khoản mới"`, `"ĐĂNG KÝ"`) và bị `GoRouter` chặn đá văng về màn Login.

### Ý tưởng giải quyết
- **OTP 6 số + tự hủy sau 5 lần sai + Redis Rate Limit (`AuthRateLimiter`):**
  - Nâng OTP lên **6 chữ số** (`000000`–`999999`, hạn 5 phút), chặn bấm gửi lại trong 60 giây (`otp:cooldown`), giới hạn tối đa 10 yêu cầu/phút/IP cho các API `/auth/*` (quá ngưỡng trả **`429` + header `Retry-After`**), và khóa tạm đăng nhập 15 phút nếu nhập sai mật khẩu 5 lần liên tiếp.
  - Đếm số lần nhập sai OTP trên Redis: tới lần sai thứ 5 là **xóa hủy mã OTP ngay lập tức**, bắt phải xin mã mới.
- **Dùng "vé đổi mật khẩu 1 lần" (`resetToken`) & JSON Body:**
  - Khi nhập đúng OTP, server **không cấp Access Token** nữa mà chỉ cấp 1 mã `resetToken` sống 5 phút dùng đúng 1 lần duy nhất cho việc đặt lại mật khẩu.
  - `POST /auth/reset-password` bắt buộc nhận **JSON Body** `{ resetToken, newPassword }` (kiểm tra mật khẩu >= 8 ký tự, có chữ hoa + chữ thường + số). Đổi xong là tự động xóa `resetToken` và thu hồi toàn bộ phiên đăng nhập cũ của tài khoản đó.
- **Làm lại màn OTP 6 ô & Đặt lại mật khẩu trên Flutter:** Sửa đúng tiêu đề/nút bấm theo `DESIGN.md`, mở whitelist `/reset-password` trên `GoRouter` và truyền `resetToken` an toàn.

### Kết quả kiểm tra
- Bổ sung 6 bài unit & integration test mới (từ chối OTP 4 số, hủy OTP ở lần sai thứ 5, trả `429 Retry-After`, không cấp Access Token ở `verify-otp`, bắt buộc mật khẩu mạnh qua JSON Body và thu hồi phiên cũ) → pass toàn bộ test trên Backend & `flutter analyze` sạch lỗi trên các file đã sửa.


---

## 6. [P0-05 / HBV2-9] Quản lý phiên đăng nhập đa thiết bị, Refresh Token tự xoay vòng & Đăng xuất thật sự

### Vấn đề thực tế (Tại sao lại lỗi?)
1. **Đăng nhập điện thoại thì máy tính bị văng ra:** Trước đây hệ thống chỉ chừa đúng 1 "chỗ chứa" Refresh Token duy nhất cho mỗi người dùng trên Redis (`RT_USER::<userId>`). Hễ đăng nhập trên điện thoại là chìa khóa trên máy tính bị ghi đè mất.
2. **Bấm Đăng xuất hoặc bị Admin khóa nick mà vẫn dùng tiếp được:** Nút Đăng xuất cũ chỉ xóa token ở máy khách chứ không báo cho máy chủ hủy vé; đồng thời bộ lọc `JwtAuthFilter` chỉ nhìn hạn sử dụng trên JWT mà không kiểm tra xem vé đó đã bị thu hồi hay tài khoản đã bị Admin khóa chưa.
3. **Đổi email trong trang cá nhân làm hỏng luôn tài khoản:** API sửa hồ sơ cho phép ghi đè cột `email` trên bảng `User`, nhưng tên đăng nhập thật nằm ở bảng `UserAuthProvider` lại không đổi theo, khiến người dùng không biết đường nào đăng nhập lại.
4. **Lưu chìa khóa ở nơi dễ mất trộm:** Web lưu thẳng token vào `localStorage` (dễ bị đánh cắp nếu dính mã độc XSS), còn App lưu ở `SharedPreferences` không mã hóa và in token ra màn hình log.

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Mỗi thiết bị một chìa khóa riêng (tối đa 5 thiết bị/người):**
  - Tạo `SessionTokenManager` lưu Refresh Token (đã băm SHA-256 thay vì lưu trần) theo từng cặp `userId + deviceId` (tối đa 5 thiết bị hoạt động cùng lúc; nếu vượt quá sẽ tự động thu hồi thiết bị cũ nhất).
  - Áp dụng **xoay vòng vé kèm phát hiện dùng lại (Reuse Detection)**: mỗi lần đổi vé mới thì vé cũ hết hiệu lực nhưng hệ thống vẫn nhớ "dòng họ vé" (`tokenFamily`). Nếu kẻ gian lấy trộm vé cũ đem dùng lại, hệ thống phát hiện ngay có bất thường và hủy toàn bộ nhánh vé đó để bảo vệ tài khoản.
- **Đăng xuất thật & Khóa tài khoản có hiệu lực tức thì:**
  - Mỗi Access Token (15 phút) nay có thêm mã định danh riêng `jti`. Khi bấm Đăng xuất (`/auth/logout`), hệ thống xóa Refresh Token của thiết bị đó và đưa `jti` vào "danh sách đen" (`bl:{jti}`) trên Redis cho đến khi hết hạn tự nhiên.
  - Khi đổi mật khẩu, bấm `/auth/logout-all`, hoặc khi Admin khóa/xóa tài khoản, hệ thống thu hồi sạch mọi thiết bị và đóng dấu mốc thu hồi `revoked_after:{userId}` để chặn ngay các Access Token cũ tại `JwtAuthFilter`.
  - Khóa cứng không cho sửa `email` ở API cập nhật hồ sơ cá nhân (`PUT /users/me`).
- **Cất chìa khóa an toàn trên cả Web lẫn App:**
  - **Web (`hotel-booking-fe`):** Giữ Access Token trong bộ nhớ RAM (`AxiosConfig.js`) và nhận Refresh Token qua `HttpOnly Cookie` (`hb_refresh_token`) do trình duyệt tự bảo vệ, kèm cơ chế tự khôi phục phiên mượt mà khi F5 trang.
  - **Mobile (`hotel-booking-app`):** Cất cả Access Token và Refresh Token vào két sắt mã hóa `flutter_secure_storage` (`EncryptedSharedPreferences`), tự động xoay vòng ngầm qua `AuthInterceptor` (`QueuedInterceptor`) và dọn sạch token cũ ở `SharedPreferences`.


---

## 7. [P0-06 / HBV2-10] Vá toàn bộ lỗ hổng xem/sửa trộm dữ liệu (IDOR) & Phân quyền chặt 4 vai trò

### Vấn đề thực tế (Tại sao lại lỗi?)
1. **Đổi số ID trên đường dẫn là xem hoặc phá được dữ liệu của người khác (lỗi IDOR):**
   - API `GET /users/{userId}` mở toang cho bất kỳ ai xem họ tên, SĐT, địa chỉ, ngày sinh của người khác chỉ bằng cách đoán số `1, 2, 3...`.
   - API tạo thanh toán ZaloPay (`POST /zalopay/create-order`) không kiểm tra đơn đặt phòng đó có phải của người đang bấm thanh toán hay không, và cũng không kiểm tra đơn đã hết hạn giữ chỗ chưa.
   - API làm mới thông báo đẩy (`/devices/refresh`) tìm thiết bị chỉ theo chuỗi loại máy mà không gắn với chủ tài khoản, vừa cho phép ghi đè thông báo sang máy người khác vừa dễ nổ lỗi `500` khi có 2 máy trùng tên.
2. **Nhân viên nghỉ việc hoặc Lễ tân vẫn làm được việc của Quản lý:**
   - Khi kiểm tra quyền nhân sự khách sạn, code cũ quên kiểm tra trạng thái `status == ACTIVE` (nhân viên bị khóa `INACTIVE` vẫn thao tác được).
   - Lễ tân (`ROLE_RECEPTIONIST`) được gộp chung quyền `ROLE_HOST` với Quản lý (`ROLE_MANAGER`), nên Lễ tân cũng tự ý sửa được giá phòng, xóa phòng, sửa thông tin khách sạn và xem toàn bộ báo cáo doanh thu!
3. **Lộ dữ liệu đã xóa mềm ra ngoài công khai:** Khách vãng lai có thể truyền thêm `?includeDeleted=true` hoặc `?isDeleted=true` để dò danh sách các khách sạn và phòng đã bị khóa/xóa.

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Ai là chủ người nấy mới được đụng vào (Chặn đứng IDOR):**
  - Khóa `GET /users/{userId}` chỉ cho phép **Admin** hoặc **chính chủ tài khoản** (`userId == principal.userId`).
  - Tại `ZaloPayService.createOrder`: kiểm tra bắt buộc người gọi là chủ đơn đặt phòng; nếu đơn đã quá giờ giữ chỗ (`expiredAt`) thì tự động chuyển đơn sang `CANCELED` và báo lỗi `409 Conflict` ngay.
  - Tại `DeviceService`: gắn chặt mọi thao tác đăng ký, làm mới (`/devices/refresh`) và hủy đăng ký (`DELETE /devices/{deviceId}`) với cặp `(currentUserId, deviceType)`, chặn `403` nếu cố tình truyền `userId` giả mạo hoặc đụng vào thiết bị của người khác.
- **Tách bạch rõ ràng 4 vai trò qua `AccommodationAccessValidator`:**
  - Mọi kiểm tra quyền nhân sự nay bắt buộc thỏa đồng thời: tài khoản đang hoạt động + bản ghi nhân sự `status == ACTIVE` + chưa nghỉ việc (`isDeleted == false`). Khi khóa hoặc cho nhân viên nghỉ việc, hệ thống cũng thu hồi ngay phiên đăng nhập của nhân viên đó.
  - **Lễ tân (`ROLE_RECEPTIONIST`):** chỉ được xem lịch đặt phòng của cơ sở mình trực, xem số khách/lượt nhận phòng hôm nay và bấm **Check-in / Check-out** (chặn `403` tuyệt đối nếu tự ý sửa khách sạn, đổi giá phòng, thêm/xóa phòng, quản lý nhân sự, hủy đơn hoặc xem bất kỳ API doanh thu nào).
- **Thu hẹp cửa công khai ở `SecurityConfig` & Khóa cờ xem thùng rác:**
  - Chỉ mở `permitAll()` đúng phương thức `GET` cho các trang tra cứu công khai; chặn `403` ngay nếu khách vãng lai hoặc khách hàng truyền `includeDeleted=true` / `isDeleted=true`.
  - Bổ sung bộ test `RbacAndIdorSecurityTest` kiểm chứng toàn bộ kịch bản IDOR & RBAC → **128/128 bài test pass 100%**.


---

## 8. [P0-08 / HBV2-12] Quản lý phiên bản Database bằng Flyway (`V1`) & Đóng gói trọn bộ 5 dịch vụ Docker Compose

### Vấn đề thực tế (Tại sao lại lỗi?)
1. **Không có lịch sử nâng cấp cơ sở dữ liệu (thiếu Flyway):** Trước đây hệ thống giao phó hoàn toàn việc tự tạo/sửa bảng cho Hibernate (`ddl-auto=update`). Trên môi trường thật (Production), cách này rất nguy hiểm vì dễ lệch cấu trúc bảng giữa các máy và không kiểm soát được các đợt nâng cấp tiếp theo.
2. **Docker Compose thiếu dịch vụ lưu trữ ảnh (MinIO) & nổ lỗi khi khởi động Backend:**
   - File `docker-compose.yml` cũ chỉ có 3 dịch vụ (`mysql`, `redis`, `backend`), chưa có kho lưu trữ ảnh S3 nội bộ (MinIO) để chuẩn bị thay thế Cloudinary ở Sprint 2.
   - Container `backend` trước đây không gắn thư mục chứa khóa Firebase (`./secrets`) từ máy chủ vào và file `.dockerignore` chưa chặn file cấu hình cá nhân `application.properties`, dễ làm lộ cấu hình máy dev vào trong image hoặc làm sập ứng dụng ngay lúc khởi động.
   - Ngoài ra, kho ảnh chính thức cũ `minio/minio` trên Docker Hub và Quay.io đã khóa tải công khai từ cuối 2025 (gây lỗi `pull access denied`).

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Đóng khung cấu trúc nền bằng Flyway (`V1__baseline.sql`):**
  - Tích hợp `spring-boot-starter-flyway` + `flyway-mysql` và viết bản thiết kế chuẩn `V1__baseline.sql` bao trọn toàn bộ 12 bảng thực thể chính cùng 3 bảng phụ trợ/liên kết, khớp 100% kiểu dữ liệu (`BIT(1)`, `ENUM`, khóa ngoại, chỉ mục) với Hibernate trên MySQL 8.0.
  - Bật `ddl-auto=validate` cho môi trường `prod`/Docker: nghĩa là Flyway là người duy nhất được xây bảng, còn Hibernate chỉ đóng vai giám sát kiểm tra xem bảng đã khớp 100% với code Java chưa (lệch 1 cột cũng báo ngay chứ không tự ý sửa bừa). Đồng thời bật `baseline-on-migrate=true` để máy dev đang có sẵn dữ liệu cũ vẫn chạy mượt không bị xung đột.
- **Hoàn thiện cụm 5 container tự động hóa hoàn toàn (`docker-compose.yml`):**
  1. `mysql` (`mysql:8.0`) kèm kiểm tra sức khỏe tự động (`healthcheck`).
  2. `redis` (`redis:7-alpine`) kèm `healthcheck`.
  3. `minio` (sử dụng image thay thế tương thích công khai `pgsty/minio:latest` do `minio/minio` đã ngừng mở pull miễn phí) mở cổng API `:9000` và trang quản trị `:9001`, kèm `healthcheck` `/minio/health/live`.
  4. `minio-init` (`pgsty/mc:latest`): container chạy một lần tự động tạo sẵn 3 kho chứa (`hotel-avatars`, `hotel-accommodations`, `hotel-public`), mở quyền đọc ảnh công khai (`download`) và chép sẵn ảnh đại diện mặc định lên `hotel-avatars/defaults/default-avatar.png`.
  5. `backend`: chỉ khởi động sau khi cả MySQL, Redis, MinIO đều `healthy` và `minio-init` tạo bucket xong; gắn an toàn thư mục `./secrets:/app/secrets:ro` ở chế độ chỉ đọc, chặn sạch `secrets/` và `application.properties` trong `.dockerignore`, và gắn `healthcheck` kiểm tra trực tiếp API thực tế.
