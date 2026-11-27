# Lab 4 slow-feature local run

Run date: 2026-11-27

Setup: local Minikube, 6 GiB, `statistics-service` v3 canary with
`FEATURE_LIVE_TREND=true`.

## Point 5 — Decision

Accept the live-trend latency for the canary, set its `statistics_trend` p95
SLO to **75 ms**, and keep v3 on the canary rather than promoting it to stable.
The local gate measured p95 values of 64.41 ms under the original 100 ms limit,
31.52 ms under a 30 ms limit (gate failed), and 34.87 ms under the selected
75 ms limit (gate passed). The feature-off baseline passed at 9.05 ms under
30 ms and 7.75 ms under 75 ms. The feature-on gate runs had no failed HTTP
requests.

A separate two-minute smoke run through the normal Service, which balances
between stable and canary, measured `statistics_trend` p50 **9.11 ms** and p95
**30.52 ms**, with a 0% request failure rate. The low median alongside the
higher tail illustrates why p95 matters for a canary.

The earlier run that failed with HTTP errors used an invalid internal URL on
the canary; it was a configuration failure, not evidence of the slow feature
breaching its latency SLO. Formal error-budget approval was not assessed.

## Point 6 — Stretch

No additional feature knob was increased and no new slow feature was built.
The exercise tested the existing `FEATURE_LIVE_TREND` flag only; there are no
stretch results to report.
