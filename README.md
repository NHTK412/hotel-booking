# 🏨 Hotel Booking v2.0 — Multi-Platform Hospitality Booking & Operations Suite

Hệ sinh thái đặt phòng khách sạn đa nền tảng gồm **Backend REST API (Spring Boot 4 / Java 21)**, **Multi-Role Web Portal (React 19 / TypeScript / Vite 8 / Ant Design 6)** và **Mobile Customer App (Flutter / Dart / Riverpod)** — được nâng cấp toàn diện theo chuẩn Production qua 5 Sprint (33/33 tasks hoàn thành).

---

## Kiến trúc & Công nghệ chính

| Thành phần | Repo | Stack & Điểm nhấn kỹ thuật |
| :--- | :--- | :--- |
| **Backend API** | [`hotel-booking-be`](hotel-booking-be) | Spring Boot 4.0.0, Java 21, Hibernate 7, MySQL 8 (Flyway `V1`–`V11`), Redis 7 Cache & Rate Limit, MinIO Object Storage, ShedLock, ZaloPay Payment Strategy, Firebase Auth/FCM, Spring Actuator + Prometheus + JSON Structured Log & PII Masking, Testcontainers + JaCoCo (`183/183` tests pass). |
| **Web Portal** | [`hotel-booking-fe`](hotel-booking-fe) | React 19, TypeScript (`strict`), Vite 8, TanStack Query v5, Zod, Ant Design 6, 3 Portal theo RBAC (`Admin`, `Manager/Host`, `Receptionist` + HMAC QR Check-in), Vitest + RTL + Playwright E2E, Multi-stage Nginx Alpine Dockerfile. |
| **Mobile App** | [`hotel-booking-app`](hotel-booking-app) | Flutter / Dart 3.10, Riverpod + `get_it`, `GoRouter`, Dio Interceptor + Refresh Queue, MinIO `MediaUrlResolver`, Voucher, ZaloPay Deep Link & Status Polling, Offline QR Check-in, Tiered Refund Cancel, FCM & Notification Center. |

---

## Điểm nhấn Production Engineering (v2.0)

- **Zero-Secret & Security Hardening:** Xác thực Firebase ID Token, OTP 6 số + Redis Rate Limit, Multi-device JWT Refresh Rotation + Blacklist Logout, RBAC 4 vai trò + chống IDOR toàn diện, Gitleaks CI scan.
- **Anti-Overbooking & Financial Integrity:** `SELECT ... FOR UPDATE SKIP LOCKED`, giữ phòng 15 phút có ShedLock chống trùng cron, Booking 7-state & Payment 5-state Machine, `BigDecimal` chuẩn tiền tệ, ZaloPay Idempotency + Late Webhook Protection, Tiered Refund Policy, Voucher Atomic Quota.
- **Observability & CI/CD:** Spring Boot Actuator (`/actuator/health`, `/actuator/metrics`, `/actuator/prometheus`), `X-Trace-Id` MDC end-to-end, JSON Logback + PII Masking (email, SĐT VN, JWT, password, OTP), GitHub Actions CI cho cả 3 repo, k6 SLA test & MySQL Backup/Restore RTO-RPO scripts.

---

## Khởi chạy toàn bộ hệ thống (1 lệnh Docker Compose)

```bash
cp .env.example .env
# Cập nhật mật khẩu và JWT_SECRET_KEY trong file .env
docker compose up -d --build
```

Sau khi khởi chạy:
- **Web Portal (Nginx):** `http://localhost:3000`
- **Backend API & Healthcheck:** `http://localhost:8080/api/actuator/health`
- **MinIO Console:** `http://localhost:9001`

---

## Tài liệu dự án
- Checklist tiến độ 33/33 tasks: [task/CHECKLIST.md](task/CHECKLIST.md)
- Báo cáo kỹ thuật theo từng Sprint: [docs/sprint-3-solutions.md](docs/sprint-3-solutions.md), [docs/sprint-4-solutions.md](docs/sprint-4-solutions.md), [docs/sprint-5-solutions.md](docs/sprint-5-solutions.md)
- Tài liệu vận hành SLA & Backup RTO/RPO: [docs/ops-sla-backup-rto-rpo.md](docs/ops-sla-backup-rto-rpo.md)
