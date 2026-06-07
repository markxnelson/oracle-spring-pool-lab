import http from 'k6/http';
import { check, sleep } from 'k6';
import { Counter } from 'k6/metrics';

const targetUrl = __ENV.TARGET_URL || 'http://localhost:8080';
const endpoint = __ENV.ENDPOINT || '/query-with-delay';
const delayMs = __ENV.DELAY_MS || '1500';

export const options = {
  vus: Number(__ENV.VUS || 12),
  duration: __ENV.DURATION || '30s',
};

const successes = new Counter('pool_lab_success_200');
const controlledTimeouts = new Counter('pool_lab_controlled_503');
const unexpectedStatuses = new Counter('pool_lab_unexpected_status');

export default function () {
  const url = `${targetUrl}${endpoint}?ms=${delayMs}`;
  const response = http.get(url);

  check(response, {
    'status is 200 or controlled 503': (r) => r.status === 200 || r.status === 503,
    'response is JSON': (r) => String(r.headers['Content-Type'] || '').includes('application/json'),
  });

  if (response.status === 200) {
    successes.add(1);
  } else if (response.status === 503) {
    controlledTimeouts.add(1);
  } else {
    unexpectedStatuses.add(1);
  }

  sleep(0.1);
}
