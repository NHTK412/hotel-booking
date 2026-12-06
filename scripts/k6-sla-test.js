import http from 'k6/http';
import { check, sleep } from 'k6';

/**
 * Hotel Booking v2.0 — k6 SLA Load Test (HBV2-37 / SRS 5.1)
 * Run: k6 run -e BASE_URL=http://localhost:8080/api scripts/k6-sla-test.js
 */
const BASE_URL = __ENV.BASE_URL || 'http://localhost:8080/api';

export const options = {
  stages: [
    { duration: '15s', target: 20 },
    { duration: '30s', target: 50 },
    { duration: '15s', target: 0 },
  ],
  thresholds: {
    http_req_failed: ['rate<0.01'],
    'http_req_duration{sla:redis_cache}': ['p(95)<=300'],
    'http_req_duration{sla:auth_query}': ['p(95)<=500'],
    'http_req_duration{sla:availability}': ['p(95)<=800'],
  },
};

export default function () {
  // 1. Redis-cached catalog endpoint (SLA p95 <= 300ms)
  const provincesRes = http.get(`${BASE_URL}/locations/provinces`, {
    tags: { sla: 'redis_cache' },
  });
  check(provincesRes, {
    'provinces 200': (r) => r.status === 200,
    'has X-Trace-Id': (r) => Boolean(r.headers['X-Trace-Id']),
  });

  // 2. Public query endpoint (SLA p95 <= 500ms)
  const vouchersRes = http.get(`${BASE_URL}/vouchers?page=0&size=10`, {
    tags: { sla: 'auth_query' },
  });
  check(vouchersRes, {
    'vouchers 200': (r) => r.status === 200,
  });

  // 3. Critical Path: Accommodation search / availability (SLA p95 <= 800ms)
  const searchRes = http.get(`${BASE_URL}/accommodations/search?page=0&size=10`, {
    tags: { sla: 'availability' },
  });
  check(searchRes, {
    'search 200': (r) => r.status === 200,
  });

  sleep(0.5);
}
