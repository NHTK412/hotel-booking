# 📘 Tài liệu Giải quyết Bug & Thiết kế — Sprint 5 (`P3`: Testcontainers, FE/App Tests, Observability & CI/CD)

> Ghi chép các hạng mục kiểm thử tự động, giám sát hệ thống (Observability) và CI/CD hoàn thiện bản phát hành Hotel Booking v2.0 (`HBV2-34` → `HBV2-37`).

---

## 1. [P3-01 / HBV2-34] Backend Testcontainers Suite, 4 Kịch bản Concurrency/Webhook & JaCoCo

### Vấn đề thực tế
- Bộ test cũ bỏ qua `SecurityFilterChain` (dùng `standaloneSetup`), chưa có Testcontainers MySQL/Redis/MinIO để chạy tự động trên CI, chưa tích hợp báo cáo JaCoCo và còn thiếu kịch bản đa luồng `TC-CONC-03` (Duplicate IPN đồng thời).

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Tích hợp Testcontainers & JaCoCo (`pom.xml` + `AbstractTestcontainersIntegrationTest`):**
  - Thêm `org.testcontainers:junit-jupiter` & `mysql` (hỗ trợ dựng MySQL 8 + Redis 7 + MinIO bằng Docker với `@Testcontainers(disabledWithoutDocker = true)`).
  - Gắn `jacoco-maven-plugin:0.8.12` tự động sinh báo cáo độ phủ `target/site/jacoco/index.html` & `jacoco.xml` sau mỗi lần chạy test.
- **Full SecurityFilterChain Integration Test (`FullSecurityFilterChainIntegrationTest`):**
  - Dùng `MockMvcBuilders.webAppContextSetup(context).apply(springSecurity())` xác minh toàn bộ chuỗi filter bảo mật: public `/vouchers` trả `200`, thiếu JWT trả `401`, `CUSTOMER`/`HOST` vào `/admin/*` trả `403` (không trả `500`), `ADMIN` truy cập thành công `200`.
- **Hoàn thiện đủ 4/4 kịch bản Concurrency & Webhook:**
  - `TC-CONC-01` (30 threads tranh 1 phòng cuối), `TC-CONC-02` (10 threads đặt 5 phòng trống), `TC-CONC-03` (`ZaloPayDuplicateIpnConcurrencyTest` — 5 IPN đồng thời chỉ xử lý 1 lần + Late Webhook hoàn 100%), `TC-CONC-04` (15 threads tranh voucher quota = 3).
- **Kết quả:** **180 / 180 tests PASS**, JaCoCo phân tích đầy đủ 132 class.

---

## 2. [P3-02 / HBV2-35] Web FE Tests (Vitest + Playwright E2E) & Mobile App Tests (Flutter Unit/Widget)

### Vấn đề thực tế
- Web FE có 0% test tự động; Mobile App còn giữ file mẫu `test/widget_test.dart` bộ đếm mặc định gây fail khi chạy `flutter test`.

### Ý tưởng & Cách giải quyết (Dễ hiểu)
- **Web FE (`hotel-booking-fe`):**
  - Cài đặt **Vitest + React Testing Library + jsdom + Playwright** (`vitest.config.ts`, `playwright.config.ts`).
  - Viết 7 unit tests (`validationSchemas.test.ts` kiểm tra toàn bộ Zod schema đồng bộ BE, `apiAndAuthQueue.test.ts` kiểm tra Access Token in-memory, `X-Device-Id`, và `ErrorResponse` v2.0) — **7/7 PASS**.
  - Viết 2 Playwright E2E specs (`e2e/portal-rbac.spec.ts`) kiểm tra chặn truy cập chưa đăng nhập vào `/admin/dashboard` và `/reception`.
- **Mobile App (`hotel-booking-app`):**
  - Thay `test/widget_test.dart` mẫu bằng Widget test cho `SplashScreen` và unit test cho `NotificationItemModel.fromJson`, kết hợp với `test/core_models_test.dart` — **5/5 PASS**.

---

## 3. HBV2-36 (P3-03) — Observability: Actuator, Prometheus, JSON Structured Logging & PII Masking

### Bài toán
Backend trước đây còn sót `e.printStackTrace()` trong `MailService`, chưa bật Spring Boot Actuator / Micrometer Prometheus, và xuất log text thuần chưa gắn `traceId` hay che mờ thông tin nhạy cảm (email, SĐT, Bearer JWT, password, OTP).

### Giải pháp đã triển khai (`hotel-booking-be`, merge `35b889d`)
- **Actuator & Prometheus (`pom.xml`, `SecurityConfig.java`):**
  - Bổ sung `spring-boot-starter-actuator` và `micrometer-registry-prometheus`.
  - Mở công khai `/actuator/health` và `/actuator/health/**` (phục vụ liveness/readiness probe của Docker/K8s), đồng thời khóa chặt `/actuator/**` (bao gồm `/actuator/metrics`, `/actuator/prometheus`, `/actuator/info`) chỉ cho `ROLE_ADMIN`.
- **JSON Structured Logging & PII Masking:**
  - Tạo `PiiMaskingUtil` + `PiiMaskingMessageConverter` tự động che mờ email (`ng***@gmail.com`), SĐT Việt Nam 10 số (`090****567`), `Bearer ***`, `password`/`secret`/`token` và `otp`.
  - Tạo `src/main/resources/logback-spring.xml` xuất JSON 1 dòng chuẩn (`timestamp`, `level`, `service`, `traceId` từ MDC của `TraceIdFilter`, `thread`, `logger`, `message` qua `%maskedMsg`).
  - Xóa bỏ `e.printStackTrace()` trong `MailService.java`, thay bằng `log.error(...)` của SLF4J.
- **Kiểm chứng (`ObservabilityAndPiiMaskingTest.java`):**
  - 3 test case verify mask PII (email/SĐT/JWT/password/OTP), vòng đời `X-Trace-Id` + MDC trong `TraceIdFilter`, và RBAC Actuator (`403` cho `ROLE_CUSTOMER`, `200` cho `ROLE_ADMIN`). Toàn bộ `183/183` test BE PASS.

---

## 4. HBV2-37 (P3-04) — GitHub Actions CI/CD, Dockerfile Nginx FE & Kiểm định SLA / Backup RTO-RPO

### Bài toán
Cả 3 repo chưa có GitHub Actions CI/CD tự động quét secret và chạy test/build; Web FE chưa có `Dockerfile` Nginx production; chưa có file `docker-compose.yml` tổng thể chạy toàn bộ stack bằng 1 lệnh và chưa có script kiểm định SLA / backup-restore MySQL.

### Giải pháp đã triển khai
- **Web Portal Nginx Dockerfile & CI (`hotel-booking-fe`, merge `aec6e4b`):**
  - Tạo Multi-stage `Dockerfile` (`node:22-alpine` build -> `nginx:1.27-alpine`), `nginx.conf` (bật gzip, SPA `try_files $uri $uri/ /index.html`, cache 1 năm cho `/assets/`, security headers `X-Content-Type-Options`, `X-Frame-Options`, `Referrer-Policy`, `Permissions-Policy`, endpoint `/health`) và `.dockerignore`.
  - Tạo `.github/workflows/ci-frontend.yml`: Gitleaks secret scan -> `npm ci --legacy-peer-deps` -> `tsc --noEmit` -> `npm run test` (Vitest) -> `npm run build` -> `docker build`.
- **Backend CI & Healthcheck (`hotel-booking-be`, merge `c3c4c3f`):**
  - Tạo `.github/workflows/ci-backend.yml`: Gitleaks -> Java 21 Temurin -> `./mvnw verify -B` (Testcontainers + JaCoCo) -> upload JaCoCo artifact -> `docker build`.
  - Đồng bộ cấu hình Actuator vào `application-prod.properties` / `application.properties.example` và cập nhật healthcheck Docker Compose sang `/api/actuator/health`.
- **Mobile CI (`hotel-booking-app`, merge `03cdd99`):**
  - Tạo `.github/workflows/ci-mobile.yml`: Gitleaks -> Flutter stable -> `flutter pub get` -> `flutter analyze` -> `flutter test`.
- **Full-Stack Docker Compose, SLA k6, Backup RTO/RPO & README (root superproject):**
  - Tạo `docker-compose.yml` + `.env.example` ở thư mục gốc khởi chạy đầy đủ `MySQL 8 + Redis 7 + MinIO + MinIO-init + Backend + Frontend Nginx` bằng 1 lệnh `docker compose up -d --build`.
  - Tạo `scripts/k6-sla-test.js` kiểm định ngưỡng SLA SRS 5.1 (`redis_cache p95 <= 300ms`, `auth_query p95 <= 500ms`, `availability p95 <= 800ms`).
  - Tạo `scripts/backup-mysql.ps1`, `scripts/restore-mysql.ps1` (nén zip + xác thực SHA-256 + đo RTO thực tế) cùng tài liệu vận hành `docs/ops-sla-backup-rto-rpo.md` và cập nhật `README.md` chuẩn v2.0.
