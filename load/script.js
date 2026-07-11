// k6 load test for the checkout service.
//
//   k6 run load/script.js
//
// TODO: drive a mix of /checkout and /checkout/fail via http.post, and set
// `thresholds` asserting the SLOs — latency (p(99)<500) and availability
// (rate>0.99 on checks). See docs/SLO.md for the targets.
import http from "k6/http";
import { check, sleep } from "k6";

export const options = {
  // TODO: add stages and thresholds
};

export default function () {
  // TODO: post to the checkout endpoints, check responses, sleep between.
  sleep(1);
}
