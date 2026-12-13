# Engine Receipt: Live Spark Cortex Musical Score (`conductor-score`)

- **Source:** `om/engine/cortex_score.om` (Pure Seeded Omega `OM-2`, native loopback TCP HTTP/1.1 client, zero curl/C/Python scaffolding)
- **Binary:** `bin/conductor-score`
- **Compiler Pin:** `/home/drakestapleton/omega-mv/seed/out/omc` (`sha256: 6ac2b1e7bd9b37f8800a0199960f9cb8170707d9fc58f51f3f00125a2d070173`)
- **Static Audit (`omega-inspector scan --strict`):** `CLEAN` (`rc: 0`, `functions: 44`, `max_regs: 10`, `reg_warn: 0`, `reg_over: 0`, `param_over6: 0`, `decl_after_fn: 0`, `eager_bounds: 0`, `unbounded_while: 0`, `call_cycles: 0`).
- **Live Server:** Pure-OM-2 Spark Cortex (`127.0.0.1:18080`, `GET /health` -> `{"runtime":"native-arm64-omega","service":"cortex-rs","space":"atlas-memory","status":"ok","version":"0.1.0"}`)
- **Space:** `omega-conductor-score` (`spaceId: 7e15f340-4de4-43da-b654-0ebb009fe652`)

## What Was Registered Live on `:18080`

1. **9-Class Computational Necessity Taxonomy** (`score-taxonomy-9class` + 9 individual class entities `tax-{essential,redundant,identity,dormant,conditional,cooperative,interfering,reconstructible,unknown}`).
2. **Parent Spine Semantic ID** (`semid-spine-ck02` for parent `ck.bin`, `OLLMCK02`, `sha256: f9d54a025c6c8bbf80d95060726c781c0d273d049bb533269bd1b3a8f1dada3a`, `base_hash=8689643349590638861`, `380,003,448 B`).
3. **All 17 Specialist Semantic IDs** (`semid-sp-00` through `semid-sp-16`) with all 8 required schema fields:
   `mathematical_meaning`, `required_capabilities`, `compatible_specialists`, `activation_signature`, `interference_edges`, `byte_cost`, `verification_requirements`, `historical_performance`.
   - **Ordinal 14 (`semid-sp-14`, `merged_rh_ns_orth.sp`):** Tagged `Identity,Dormant` with exact provenance (`ollm spmerge MODE=2` TIES-vs-`growpro` origin bug: `osp_init0` hardcoded `grow` instead of `growpro`, inflating `odl2 ~= 0.02316`, trimming 100% of `Wo/W2/gf-gf_parent` to zero while preserving trained `g1/Wq/Wk/Wv/g2/W1` `F=1536` ReLU features), linked via `classified_as -> tax-identity`, `classified_as -> tax-dormant`, and `identity_alias_of -> semid-spine-ck02`.
4. **20 Graph Claims** (`cl-par-00..16`, `cl-class-id-14`, `cl-class-dorm-14`, `cl-alias-par-14`).

## Live Verification Commands & Results

```sh
atlas-vault run CORTEX_TOKEN -- sh -c '
  ~/workspace/omega-conductor/bin/conductor-score init &&
  ~/workspace/omega-conductor/bin/conductor-score verify &&
  ~/workspace/omega-conductor/bin/conductor-score supersede-test
'
```

- `init`: `CORTEX_SCORE_INIT_OK ok=48 err=0` (48/48 HTTP 201 writes).
- `verify`: `CORTEX_SCORE_VERIFY_OK ok=28 err=0`:
  - `GET /api/cortex/get`: 19/19 HTTP 200 (`score-taxonomy-9class`, `semid-spine-ck02`, `semid-sp-00..16`).
  - `POST /api/cortex/search`: 6/6 live domain queries hit expected Semantic IDs (`Identity`, `merged_rh_ns_orth`, `navier_stokes`, `yang_mills`, `semid-sp-03` proof domain, `semid-sp-07` kernel domain).
  - `POST /api/cortex/recall`: 2/2 live recall checks hit expected Semantic IDs (`merged_rh_ns_orth`, `yang_mills`).
  - **Negative Control (`NEG_CONTROL_ZERO_HITS`):** query `zebra_xylophone_nonexistent_999` returned HTTP 200 with `"results":[]` (0 matches).
- `supersede-test`: `CORTEX_SCORE_SUPERSEDE_OK ok=7 err=0`:
  - Upserted `semid-sched-v1` (17 packs, 49 loads, `1,218,075,648 B`), `semid-sched-v2` (16 active + parent alias, 46 loads, `1,175,580,672 B`), and claim `claim-sup-sched-v2-over-v1` (`semid-sched-v2 supersedes semid-sched-v1`).
  - Verified default `/api/cortex/search` and `/api/cortex/recall` return `semid-sched-v2` and hide `semid-sched-v1`.
  - Verified `include_superseded: true` on `/api/cortex/search` and `/api/cortex/recall` returns both `semid-sched-v1` and `semid-sched-v2`.
- **Independent `curl --noproxy '*'` spot-check:** Confirmed `GET /api/cortex/get?id=semid-sp-14&space=omega-conductor-score`, `POST /api/cortex/search` (`0.24 ms`, returning only `semid-sched-v2`), and `POST /api/cortex/recall` returning `semid-sp-14`.
