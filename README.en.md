<!-- SPDX-FileCopyrightText: 2026 CarbonFarm OS contributors -->
<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
[Tiếng Việt](README.md) | English

<div align="center">

<img src="docs/images/banner.png" alt="CarbonFarm OS – People can live with the forest thanks to carbon" width="100%">

# CarbonFarm OS

**A shared open-core multi-domain platform (DX-OS Open-Core) powering two isolated business domains: Farm MRV (mangrove carbon credits) and Green Campus (university Green Action Passport).**<br>
*"One open core · Multiple green communities — People can live with the forest thanks to carbon."*

<p>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0--or--later-blue" alt="License GPL-3.0-or-later"></a>
  <a href="https://github.com/carbonfarm-os/carbonfarm-os/actions/workflows/ci.yml"><img src="https://github.com/carbonfarm-os/carbonfarm-os/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="https://github.com/carbonfarm-os/carbonfarm-os/releases/latest"><img src="https://img.shields.io/github/v/release/carbonfarm-os/carbonfarm-os" alt="Latest release"></a>
</p>

<p>
  <a href="https://carbonfarm.dzfullstack.com"><b>Demo Farm MRV</b></a> ·
  <a href="https://carbonfarm.dzfullstack.com/campus"><b>Green Campus</b></a> ·
  <a href="https://carbonfarm.dzfullstack.com/kiem-chung"><b>Verify a credit</b></a> ·
  <a href="https://github.com/carbonfarm-os/carbonfarm-os/releases/latest"><b>Download APK</b></a> ·
  <a href="https://testflight.apple.com/join/1wwSv6e2"><b>iOS TestFlight</b></a> ·
  <a href="https://carbonfarm-os.github.io/carbonfarm-os/"><b>Documentation</b></a> (Vietnamese)
</p>

Team **DTU1** · Vietnam Open Source Software Olympiad (OLP PMNM) 2026 · Topic: DX-OS Open-Core

</div>

The user interface, documentation and sample data are in Vietnamese, because the platform is built for Vietnamese cooperatives and university green communities. This page is an English overview.

## Table of contents
1. [Problem](#problem)
2. [Solution](#solution)
3. [Screenshots](#screenshots)
4. [System architecture](#system-architecture)
5. [Features by user](#features-by-user)
6. [Public credit verification](#public-credit-verification)
7. [Connectors](#connectors)
8. [Project structure](#project-structure)
9. [Technology](#technology)
10. [Installation](#installation)
11. [Demo](#demo)
12. [Documentation](#documentation)
13. [Contributing](#contributing)
14. [License](#license)
15. [Contact](#contact)
16. [Authors](#authors)

## Problem
Community-scale green digital transformation needs a shared open-core platform instead of rebuilding identity, access control, approval workflows and data ledgers from scratch for every initiative. CarbonFarm OS addresses two real-world domains on the same core:
- **Agriculture & Forestry (Farm MRV):** A **carbon credit** certifies one tonne of CO₂e reduced or removed. Farmers, forest owners and coastal communities who plant and protect forests, especially mangroves, produce those credits; to be issued credits they must go through **MRV** (measurement, reporting and verification).
- **University / Community (Green Campus):** recording daily green commuting actions by students and staff through a transparent, peer-approved workflow that stays strictly separated from commercial carbon credits.

### What needs solving
1. **Smallholders have no digital MRV.** Measuring biomass by hand is slow, needs hired experts and is hard to repeat. A household holding a few hectares of mangrove can hardly prepare an issuance file on its own.
2. **Existing tools are not built for Vietnam.** The large agricultural carbon platforms (Agreena, Nori, Indigo Ag) are closed source, target the US/EU, have no Vietnamese and do not cover mangroves.
3. **Carbon figures are hard to verify.** Buyers and regulators need to know which satellite scene, which method and which reviewer stand behind a credit, and to whom it was sold. A spreadsheet sent by email cannot answer that.
4. **Errors start at data entry.** Overlapping plots, declared areas that do not match the map, one person creating and approving their own sale: these must be blocked by the system itself, not caught in a later audit.
5. **Campus green-action tracking lacks rigor and separation.** University green-commute initiatives often rely on ad-hoc spreadsheets with no server-side emissions formula, no anti-self-approval workflow, and risk conflating internal student reward points with commercial carbon credits.

*Examples from the demo (fake data):*
- **Farm MRV:** a mangrove cooperative in Đất Mũi (Cà Mau) has plots of ~8.87 ha each; an officer requests a Sentinel-2 MRV period (~15.85 t CO₂e), approves it to the Dolt ledger, issues 15 credits via the mock Registry, and anyone can verify the serial publicly.
- **Green Campus:** a student in Unit A (`CAMPUS-CNTT`) logs a 5 km bike ride replacing a motorbike; PostgreSQL computes `+0.50 kgCO₂e` (preserving negative values and `NULL` when baseline is missing), a peer reviewer in the same unit cross-approves it, and **+10 green points** are added to the student's Green Passport.

### Users
| User | Domain | Needs |
|---|---|---|
| Cooperative officer | Farm MRV | Manage members' plots, request and review MRV, issue and sell credits, track revenue on web & mobile |
| Member (smallholder) | Farm MRV | Register and view their own plots; see MRV results and issued credits |
| Student / Member | Green Campus | Log daily green commutes, accumulate Green Passport points, view history and export CSV on web & mobile |
| Unit reviewer (Faculty/School) | Green Campus | Cross-approve or reject (with reason) green actions within their tenant unit (anti-self-approval & RLS isolation) |
| Credit buyer (company, fund) | Farm MRV | Buy credits with verifiable lineage (mock connector in MVP) |
| Public verifier | Public | Verify any credit serial or Dolt commit without an account via web or QR scan |
| Developer | DX-OS Core | Reuse Tier 1 to plug in new business domains or swap mock connectors without editing core services |

## Solution
CarbonFarm OS implements a **three-tier DX-OS Open-Core architecture**: one shared **Tier 1 headless core** (Keycloak SSO, Apache APISIX, OpenBao, PostgreSQL + PostGIS, PostGraphile v5, Prefect 3, Valkey, Dolt), **two independent Tier 2 business domains**, and **Tier 3 ecosystem extensions** via OpenAPI connectors (`connectors/`) and plug-in domain templates (`examples/`):

1. **Farm MRV (`domains/carbon/`, `carbon` schema):** digitises mangrove cooperatives — plot registration, Sentinel-2 satellite MRV, officer review, Dolt ledger commits, Registry issuance, and two-person sale approval:
   - **register plot → Sentinel-2 MRV → review & Dolt commit → issue credits → two-officer sale → public verification**
2. **Green Campus (`domains/campus/`, `campus` schema):** digitises a **Green Action Passport** for universities — server-side `avoided_kg = km × (baseline − actual)` (preserving negatives and `NULL`), Prefect 3 workflow tracking, two-person cross-approval, and **+10 green points**, **completely isolated from commercial Farm MRV credits**:
   - **log green trip → Prefect workflow → peer cross-approval (anti-self-approval) → +10 points & Green Passport update**

### Three tiers and the H-P-D-I space
- **Tier 1 – `platform/` (headless):** generic core services with no domain logic (Keycloak, APISIX, OpenBao, PostgreSQL + PostGIS + PostGraphile v5, Versity S3 + STAC + TiTiler, Prefect 3, Valkey, Dolt).
- **Tier 2 – Two independent domains on the same core:**
  - **`domains/carbon/` (Farm MRV):** `carbon` schema, Python MRV engine, GIS web app, Flutter mobile app (3 tabs), and Metabase dashboard.
  - **`domains/campus/` (Green Campus):** isolated `campus` schema, PostgreSQL FORCE RLS multi-tenant isolation (`CAMPUS-CNTT` / `CAMPUS-MT`), Prefect `campus-hoat-dong` flow, `/campus` web portal, and synced **Campus** tab in the mobile app.
- **Tier 3 – `connectors/` & ecosystem extensibility:** Registry, buyer and bank are OpenAPI connectors replaceable by real systems without changing the core; new business domains plug in via [`docs/viet-mien.md`](docs/viet-mien.md) and [`examples/mien-mau-thuy-san/`](examples/mien-mau-thuy-san/).
- **H-P-D-I mapping across both domains:**
  - **[H] Human:** Keycloak SSO + PostgreSQL RLS role separation (*Cooperative officers / Members* in Farm MRV; *Students / Unit reviewers* in Green Campus), SvelteKit web app, 3-tab Flutter mobile app, and public verification portal `/kiem-chung`.
  - **[P] Process:** Farm MRV (*plot registration → measurement → review → issuance → sale*) and Green Campus (*log trip → Prefect → cross-approval → +10 points*) with database-enforced Poka-yoke constraints (`UC0xx`, `UCP0x`) and four-eyes approval.
  - **[D] Data:** Sentinel-2/NDVI GIS maps, MRV lineage & Dolt SHA-256 ledger, Metabase dashboard (Farm MRV); Green Passport, activity log, unit aggregates & CSV export (Green Campus).
  - **[I] Intelligence:** deferred until after the MVP following the H-P-D-I linear evolution principle (standardising `[H]`, `[P]`, and `[D]` first before adding AI/RAG forecasting; future AI suggestions still require human review).

### Highlights
| Highlight | Detail |
|---|---|
| Shared core, multi-domain reuse | Both **Farm MRV** (`domains/carbon/`) and **Green Campus** (`domains/campus/`) run on the exact same Tier 1 core (Keycloak, APISIX, PostGraphile, PostgreSQL, Prefect, OpenBao) without modifying `platform/` |
| Multi-domain & multi-tenant RLS isolation | `carbon` and `campus` schemas are strictly separated (campus green points never mix with commercial credits); PostgreSQL **FORCE RLS** isolates cooperatives and campus units (`CAMPUS-CNTT` vs `CAMPUS-MT`) |
| Plug-in extensibility | New domains plug into Tier 1 without core edits (see sample aquaculture domain in [`examples/`](examples/) and [`docs/viet-mien.md`](docs/viet-mien.md)) |
| Open, reproducible data | Public Sentinel-2 STAC imagery processed with GDAL/rasterio; public MRV formulas in [`methodology/`](methodology/) and honest server-side `avoided_kg` math (keeps negatives and `NULL` when baseline is missing) |
| Full lineage & Dolt ledger | Every MRV result records its scene, acquisition date, cloud cover, method version and reviewer; every MRV, issuance and sale writes a hashed Dolt commit verified by SHA-256 on lookup |
| Database error-proofing & four-eyes approval | Rejects overlapping plots (`UC005`), declared areas > 10 % off the map (`UC004`), rejections without a reason (`UC015` / `UCP05`), self-approved sales (`UC031`), self-approved green actions (`UCP04`), post-decision edits (`UCP06`), and conflicting idempotency keys (`UCP08`) |
| Public verification | The `/kiem-chung` page and mobile app verify serials or QR codes without an account |
| Web + Mobile parity (Android & iOS) | SvelteKit + MapLibre web app and Flutter mobile app (Android APK & iOS TestFlight) with all 3 tabs: **Hợp tác xã · Campus · Kiểm chứng** |
| Fully open source | GPL-3.0-or-later; every third-party component is OSI-licensed or runs as a separate service from its original image |

## Screenshots
<table>
  <tr>
    <td width="50%"><img src="docs/images/demo/01-trang-chu.webp" alt="CarbonFarm OS public home page"><br>1. Public home page: the flow and sample account cards</td>
    <td width="50%"><img src="docs/images/demo/02-dang-ky-lo-chong-lan.webp" alt="Plot registration rejected for overlap"><br>2. Plot registration (officer): the database rejects an overlapping boundary (UC005)</td>
  </tr>
  <tr>
    <td><img src="docs/images/demo/03-duyet-mrv-cap-tin-chi.webp" alt="MRV approval and issuance of 15 credits"><br>3. MRV review (officer): written to the ledger, 15 credits issued, wallet at 25</td>
    <td><img src="docs/images/demo/04-ban-hai-can-bo-duyet.webp" alt="Selling 3 credits, approved by a second officer"><br>4. Selling 3 credits: a second officer approves, wallet at 22</td>
  </tr>
  <tr>
    <td><img src="docs/images/demo/05-kiem-chung.webp" alt="Credit verification on the ledger: intact"><br>5. Public verification (no account): the Dolt ledger reports "Toàn vẹn." (intact)</td>
    <td><img src="docs/images/demo/06-dashboard.webp" alt="Cooperative dashboard on Metabase"><br>6. Cooperative dashboard (Metabase OSS): credits, revenue, measurements</td>
  </tr>
</table>

Screenshots use fake data; the background contains modified Copernicus Sentinel data (2026). To run the demo flow yourself (Vietnamese): [`docs/demo/huong-dan-demo.md`](docs/demo/huong-dan-demo.md).

**Green Campus domain (`/campus` — Green Action Passport):** shares the same Keycloak SSO, APISIX, PostGraphile, PostgreSQL FORCE RLS and Prefect 3 core while keeping its data completely isolated from Farm MRV.

<table>
  <tr>
    <td width="50%"><img src="docs/images/campus/00-tong-quan.png" alt="Green Campus overview and Unit A/B sample account cards"><br>1. Green Campus overview: Green Passport card, 4-step workflow and Unit A / Unit B sample accounts</td>
    <td width="50%"><img src="docs/images/campus/01-ghi-nhan.png" alt="Green trip submission and avoided_kg formula"><br>2. Log a green trip: choose actual & baseline transport modes, honest server-side <code>avoided_kg</code> estimation (keeps negatives and NULL)</td>
  </tr>
  <tr>
    <td><img src="docs/images/campus/02-ho-chieu.png" alt="Green Passport, unit summary and activity log"><br>3. Green Passport & Unit summary: personal points, avoided CO₂, status filters, CSV export and Prefect Run ID</td>
    <td><img src="docs/images/campus/03-phe-duyet.png" alt="Unit reviewer cross-approval queue"><br>4. Approval queue (Unit reviewer): cross-approve for +10 points or reject with a mandatory reason (anti-self-approval)</td>
  </tr>
</table>

**Mobile app (Flutter — Android & iOS):** **three tabs** synced with the web app: **Hợp tác xã** (Cooperative: credit wallet, plot list, satellite MRV periods), **Campus** (Green Passport, green-action logging, history filters and +10 pt cross-approval) and **Kiểm chứng** (Verify: type a serial or scan a QR code without login). Screen details (Vietnamese): [`domains/carbon/di-dong/README.md`](domains/carbon/di-dong/README.md).

<table>
  <tr>
    <td width="25%"><img src="docs/images/di-dong/01-mo-dau.webp" alt="App start screen"><br>1. Start screen, not signed in</td>
    <td width="25%"><img src="docs/images/di-dong/02-dang-nhap-keycloak.webp" alt="Keycloak sign-in page in Vietnamese"><br>2. Keycloak sign-in in Vietnamese</td>
    <td width="25%"><img src="docs/images/di-dong/03-vi-tin-chi.webp" alt="Cooperative credit wallet"><br>3. Credit wallet: issued, sold, held</td>
    <td width="25%"><img src="docs/images/di-dong/04-danh-sach-lo.webp" alt="Plot list"><br>4. Plot list</td>
  </tr>
  <tr>
    <td width="25%"><img src="docs/images/di-dong/05-chi-tiet-lo.webp" alt="Plot details and carbon measurement periods"><br>5. Plot details and measurement periods</td>
    <td width="25%"><img src="docs/images/di-dong/06-kiem-chung-hop-le.webp" alt="Valid serial verification"><br>6. Serial verification: "Toàn vẹn." (intact)</td>
    <td width="25%"><img src="docs/images/di-dong/07-kiem-chung-seri-sai.webp" alt="Fake serial verification"><br>7. Fake serial: "Không có bản ghi." (no record)</td>
    <td width="25%"><img src="docs/images/di-dong/08-quet-qr.webp" alt="QR scanner screen"><br>8. QR code scanner</td>
  </tr>
</table>

<p align="center"><img src="docs/images/di-dong/demo-app.gif" alt="Mobile app flow: sign-in, credit wallet, plots, verification" width="300"><br>App flow on the iOS Simulator: sign-in → wallet → plots → verification (fake data, played at 1.5× speed)</p>

## System architecture
```mermaid
flowchart TB
  subgraph USERS["End Users"]
    U1["Cooperative Officers · Members · Public Verifiers"]
    U2["Students / Members · Unit Reviewers"]
  end

  subgraph T2["Tier 2 · Two Independent Business Domains (Isolated Schemas & Data)"]
    subgraph CARBON["domains/carbon/ · Farm MRV (carbon schema)"]
      C_UI["GIS Web · Mobile Cooperative & Verify Tabs · Metabase"]
      C_LOG["Sentinel-2 MRV Engine · UC0xx Constraints · Ledger Verifier"]
    end
    subgraph CAMPUS["domains/campus/ · Green Campus (campus schema)"]
      G_UI["Web /campus · Mobile Campus Tab"]
      G_LOG["Server-side avoided_kg · FORCE RLS · UCP01–UCP08"]
    end
  end

  subgraph CN["Tier 3 · connectors/ & Extensions (OpenAPI)"]
    CONN["Registry · Buyer · Bank"]
  end

  subgraph T1["Tier 1 · Shared Headless Open-Core (platform/)"]
    GW["Apache APISIX · API Gateway (JWT JWKS)"]
    CORE["Keycloak SSO · OpenBao · PostgreSQL + PostGIS · PostGraphile v5"]
    FLOW["Prefect 3 · Valkey · Versity S3 + STAC + TiTiler · Dolt"]
  end

  U1 --> CARBON
  U2 --> CAMPUS
  CARBON & CAMPUS --> GW
  CARBON --> CONN
  GW --> CORE & FLOW
```

<details>
<summary>Original Farm MRV architecture illustration (v0.5)</summary>

![CarbonFarm OS original architecture illustration (v0.5)](docs/images/kien-truc.webp)

</details>

| Layer | Components |
|---|---|
| Users | Web (SvelteKit), mobile app (Flutter), public verification page, Metabase dashboard |
| Gateway | APISIX: validates Keycloak JWTs via JWKS; only `/kiem-chung/api` is public and rate-limited |
| Tier 1 | Keycloak, OpenBao, PostgreSQL + PostGIS + PostGraphile, Versity S3 + STAC + TiTiler, Prefect, Valkey, Dolt |
| Tier 2 | Two independent domains: `domains/carbon/` (`carbon` schema, UC0xx constraints, Python MRV engine, ledger verification service) and `domains/campus/` (`campus` schema, per-unit FORCE RLS, Prefect `campus-hoat-dong` flow) |
| Tier 3 | `connectors/`: OpenAPI Registry, Buyer and Bank connectors (FastAPI); plug-in domain templates (`examples/`) |

**Main processing flow — Farm MRV domain:**
1. An officer draws a plot on the map. The web app calls GraphQL `/graphql`; PostgreSQL checks geometry, area, overlap and permissions (RLS) before writing.
2. The officer requests a measurement period. Prefect runs the MRV flow: find Sentinel-2 scenes via STAC, compute NDVI, estimate CO₂e per [`methodology/`](methodology/), store COGs on S3, then wait for review.
3. An approved result is written to the Dolt ledger. When the officer requests issuance, the MRV engine calls the Registry connector for a serial range, writes the ledger, then fills the cooperative wallet.
4. A sale order is approved by a second officer. The Buyer connector accepts it, the Registry transfers ownership and the Bank connector credits the payment. The transaction is written to the ledger and deducted from the wallet.
5. Anyone can look up a serial or commit at `/kiem-chung`: the ledger is read, SHA-256 is recomputed and the record chain is shown.

**Main processing flow — Green Campus domain:**
1. A member signs in via Keycloak SSO (OIDC PKCE), selects a campaign, actual transport mode, baseline mode and distance on `/campus` (web) or the **Campus** tab (mobile).
2. PostGraphile calls `campusGuiHoatDong` in the `campus` schema: PostgreSQL computes `avoided_kg = km × (baseline − actual)` in `numeric` (preserving negative values and `NULL` when baseline is missing), enforces idempotency (`khoaTrung`, returning `UCP08` on payload conflict) and saves the record as `cho_duyet` (no points yet).
3. The Prefect bridge runs deployment `campus-hoat-dong/campus`, records `flow_run_id` and syncs `workflow_trang_thai` (`cho_chay` → `da_ghi_nhan`, then `da_chot` after review) without blocking a worker indefinitely.
4. A different reviewer in the same tenant unit (isolated via PostgreSQL FORCE RLS; anti-self-approval `UCP04`, mandatory rejection reason `UCP05`, post-decision lock `UCP06`) approves or rejects via `campusDuyetHoatDongFn` (protected by `pg_advisory_xact_lock` against races).
5. Approved actions credit **+10 green points** to the Green Passport (`campus.su_kien_diem`, `UNIQUE(hoat_dong_id)`), update unit totals and enable CSV export — completely separated from commercial credits in the `carbon` schema.

Details (Vietnamese): [`docs/architecture.md`](docs/architecture.md). Architecture decisions: [`docs/adr/`](docs/adr/).

## Features by user
**Cooperative officer** (sample accounts `canbo-htx-mau`, `canbo-htx-mau-2`)
- Draw plot boundaries over Sentinel-2 imagery. The database rejects:
  - invalid shapes (UC001, UC002);
  - areas outside 0.05–500 ha (UC003);
  - declared areas more than 10 % off the drawing (UC004);
  - overlaps with an active plot (UC005).
- Request a measurement period. The MRV engine finds Sentinel-2 scenes, computes NDVI and CO₂e and shows an NDVI layer on the map.
- Approve or reject MRV results; a rejection needs a reason. Approved results go to the Dolt ledger with a commit hash.
- Request issuance into the cooperative wallet through the (mock) Registry connector, receiving a serial range per Circular 11/2026/TT-BNNMT.
- Create a sale order for a buyer; a second officer approves it.
- View the cooperative dashboard: credits issued, sold and held, revenue, measurements.
- In the mobile app (3 tabs: **Hợp tác xã · Campus · Kiểm chứng**):
  - **Hợp tác xã:** sign in with Keycloak SSO, view the credit wallet (issued, sold, held), plot list, plot details and satellite MRV periods (drawing new plots, reviewing MRV and creating sale orders are performed on the full GIS web app).
  - **Campus:** full parity with `/campus` (Green Passport, green-trip logging, history filters, +10 pt cross-approval).
  - **Kiểm chứng:** scan QR codes or enter a serial to verify the public ledger without logging in.

**Students & Green Campus reviewers** (`xavien-mau-1`, `canbo-htx-mau`, `xavien-mau-2`, `canbo-htx-mau-2`)
- Runs on the same DX-OS Tier 1 core (Keycloak SSO, APISIX, PostGraphile v5, PostgreSQL FORCE RLS, Prefect 3), storing data in the `campus` schema **completely isolated** from commercial Farm MRV credits (`carbon`).
- **Members:** pick a campaign, log daily green commutes (actual mode, baseline, distance in km), get server-side `avoided_kg = km × (baseline − actual)` (kept `NULL` if baseline is omitted, never coerced to 0), view their Green Passport and export CSV on the web.
- **Unit reviewers:** cross-approve or reject (with a mandatory reason) activities from members in the same unit to award **+10 green points**; self-approval is blocked (`UCP04`) and tenants (`CAMPUS-CNTT` / `CAMPUS-MT`) are isolated via PostgreSQL RLS.
- Supported across both web ([`/campus`](https://carbonfarm.dzfullstack.com/campus)) and mobile (**Campus** tab). Details (Vietnamese): [`docs/campus.md`](docs/campus.md).

**Member** (`xavien-mau-1`, `xavien-mau-2`)
- Sees and edits only their own plots (row-level security in PostgreSQL). Registering a plot for someone else is rejected (UC006).

**Public verifier** (no account)
- Look up a serial number or commit hash on the web at `/kiem-chung` or in the app (typed or scanned). See [Public credit verification](#public-credit-verification).

**Administrator**
- Admin UIs of Keycloak, OpenBao, Prefect and Metabase, only reachable on the host running the system.

**Developer**
- Add a new business domain without changing Tier 1: [`docs/viet-mien.md`](docs/viet-mien.md), sample domain [`examples/mien-mau-thuy-san/`](examples/mien-mau-thuy-san/).
- Replace a mock connector with a real system using the same OpenAPI contract (see [Connectors](#connectors)).

## Public credit verification
The page https://carbonfarm.dzfullstack.com/kiem-chung and the "Kiểm chứng" tab of the mobile app call the same read-only API `/kiem-chung/api`. It needs no login and is limited to 60 requests per minute per IP address.
- **By serial number** (for example `MCK-DM01-26-0000000001`): shows the current owner according to the ledger and the chain of records: satellite measurement approved by an officer → Registry issuance → sale and ownership transfer.
- **By Dolt commit hash:** shows the records in that commit.
- For each record the SHA-256 of the original JSON is recomputed and compared with the hash stored in the ledger. The verdict is "Toàn vẹn." (intact) or "Có bản ghi không khớp." (a record does not match). Personal identifiers in records are hidden.
- An unissued or fake serial returns "Không có bản ghi." (no record).
- A QR code may hold a serial number or a link `.../kiem-chung?q=<serial>`; the app reads both.

Why Dolt for the ledger: [ADR 0003](docs/adr/0003-so-cai-co-phien-ban-bang-dolt.md).

## Connectors
The MVP has no real partners yet, so three external systems are mocked in [`connectors/`](connectors/). Each connector has its own OpenAPI contract and fake data, and handles no real money.

| Connector | Mocks | Used at |
|---|---|---|
| Registry (`connectors/registry/`) | The national credit registry, domestic codes and serial ranges per Circular 11/2026/TT-BNNMT | Issuance, ownership transfer on sale |
| Buyer (`connectors/buyer/`) | Credit buyers: buyer list, maximum unit price, order acceptance | Selling credits |
| Bank (`connectors/bank/`) | A bank crediting the sale proceeds | After a sale |

To connect a real system, write a new connector with the same contract; neither Tier 1 nor the domain database changes. Details: [`connectors/README.md`](connectors/README.md), [ADR 0006](docs/adr/0006-connector-mock-va-hop-dong-openapi.md).

## Project structure
```text
carbonfarm-os/
├── platform/              # Tier 1, no business logic: apisix, keycloak, openbao, postgres, postgraphile, prefect, dolt
├── domains/carbon/        # Tier 2 – carbon domain
│   ├── db/                #   migrations, error-proofing constraints, fake data
│   ├── mrv/               #   Python MRV engine (Sentinel-2 → NDVI → CO₂e), ledger verification service
│   ├── web/               #   SvelteKit + MapLibre web app
│   ├── di-dong/           #   Flutter mobile app (Android + iOS)
│   ├── dashboard/         #   Metabase dashboard setup script
│   ├── keycloak/          #   sample users and the mobile app client
│   └── gateway/           #   APISIX routes of the domain
├── domains/campus/        # Tier 2 – Green Campus domain (campus schema, FORCE RLS, Prefect flow, isolated from Farm MRV)
├── connectors/            # Mock Registry, Buyer, Bank, one openapi.yaml each
├── methodology/           # Versioned carbon estimation method with citations
├── compose.yaml           # Docker Compose entry point, includes compose/*.yaml
├── compose/               # platform.yaml, carbon.yaml, connectors.yaml
├── tests/                 # e2e/*.hurl (end-to-end), tich-hop/ (Python integration)
├── examples/              # aquaculture sample domain (plug-in example)
├── docs/                  # architecture, proposal, ADRs, trial guide, deployment, demo script
├── docs-site/             # Starlight documentation site
├── scripts/spdx.py        # checks and adds SPDX headers
└── Taskfile.yml           # go-task commands
```

## Technology
Every service runs from its original image with a pinned version. Versions, sources and the date each license was read: [`DEPENDENCIES.md`](DEPENDENCIES.md); third-party attributions: [`NOTICE`](NOTICE).

| Layer | Component | Role | License |
|---|---|---|---|
| Tier 1 · Identity | Keycloak 26.8.1 | Single sign-on (OIDC, PKCE), realm `dxos` | Apache-2.0 |
| Tier 1 · Gateway | Apache APISIX 3.19.0 | API gateway, JWT validation via JWKS | Apache-2.0 |
| Tier 1 · Secrets | OpenBao 2.7.2 | Generates and keeps service passwords | MPL-2.0 |
| Tier 1 · Data | PostgreSQL 17 + PostGIS + pgSTAC | Structured and spatial data, STAC catalogue | PostgreSQL License / GPL-2.0-or-later / MIT |
| Tier 1 · API | PostGraphile 5.1.5 | GraphQL generated from PostgreSQL, permissions via RLS | MIT |
| Tier 1 · Storage | Versity S3 Gateway 1.10.0, stac-fastapi-pgstac 7.2.0, TiTiler 2.4.0 | COG imagery, STAC catalogue, map tiles | Apache-2.0 / MIT / MIT |
| Tier 1 · Workflow | Prefect 3.9.0 | MRV flow with a review step and `campus-hoat-dong` flow for Green Campus | Apache-2.0 |
| Tier 1 · Events | Valkey 9.1.3 | Event bus (Streams) | BSD-3-Clause |
| Tier 1 · Ledger | Dolt 2.6.1 | Versioned ledger, every write is a hashed commit | Apache-2.0 |
| Tier 2 · MRV | Python: rasterio + GDAL, numpy, psycopg, PyMySQL, boto3 | Carbon estimation, ledger writes | Project code GPL-3.0-or-later; libraries BSD-3-Clause, LGPL-3.0, MIT, Apache-2.0 |
| Tier 2 · Web | SvelteKit 3 + Svelte 5 + MapLibre GL JS 6 | End-user interface, maps | MIT / BSD-3-Clause |
| Tier 2 · Mobile | Flutter 3.50 (Dart), flutter_appauth, flutter_zxing | Android + iOS app, OIDC sign-in, QR scanning | BSD-3-Clause / BSD-3-Clause / MIT |
| Tier 2 · Dashboard | Metabase OSS 0.64.3 | Cooperative dashboard (separate service, original image, unmodified) | AGPL-3.0 |
| Connectors | FastAPI + uvicorn + pydantic | Mock Registry, Buyer, Bank | MIT / BSD-3-Clause / MIT |
| Data | Sentinel-2 L2A (STAC Earth Search) | Open satellite imagery | Copernicus Sentinel open data |

**Development tools:** go-task, pixi, Hurl, pre-commit, ruff, yamllint, release-please, Syft (CycloneDX SBOM), Starlight (documentation site).

**Deliberately not used:** immudb (Business Source License), MinIO (repository archived), Google Earth Engine (proprietary service; the team chose STAC + GDAL for reproducibility), `metabase-enterprise`, `mobile_scanner` (its Android build pulls in a closed SDK).

## Installation
### Requirements
| Component | Requirement | Notes |
|---|---|---|
| Docker Engine + Docker Compose | Compose v2 with `include:` support (2.20+) | Runs all services |
| go-task | 3.x | Runs the commands in [`Taskfile.yml`](Taskfile.yml) |
| RAM | About 3.9 GB measured with the whole stack running (v0.5.0, `docker stats`) | Metabase about 1.8 GB, Keycloak about 0.8 GB; turn off Metabase if short on RAM |
| Disk | Images total about 10.4 GB (arm64 dev machine) | Plus space for data volumes |
| Internet | Required | MRV downloads Sentinel-2 imagery from Earth Search |
| Python + GDAL (dev machines only) | `pixi install` or the Dev Container | Not needed just to run the stack |
| Mobile app (optional) | Flutter 3.50; Xcode 27 for iOS; Android SDK + JDK 21 for Android | See the [app README](domains/carbon/di-dong/README.md) |

**Operating systems actually used:** macOS on Apple Silicon (dev machines) and Ubuntu (demo server). Windows has not been tried.

### Run on one machine
```bash
cp .env.example .env      # dev configuration
task up                   # start all services (Docker Compose)
task smoke                # end-to-end checks with Hurl
```

After start-up:

| Address | Content |
|---|---|
| http://localhost:9080/ | Web: home page, officer sign-in, plot map, MRV, wallet and sale orders |
| http://localhost:9080/campus | Green Campus: Green Passport, green-trip logging and peer cross-approval |
| http://localhost:9080/kiem-chung | Look up a credit on the ledger, no account needed |
| http://127.0.0.1:3001/ | Cooperative dashboard (Metabase OSS) |

- **Sample user passwords** (`canbo-htx-mau`, `canbo-htx-mau-2`, `xavien-mau-1`…) are generated by OpenBao at start-up. Read one with `docker compose exec keycloak cat /run/bimat/mk-<name>`, for example `mk-canbo-htx-mau`.
- **OpenBao unseal key:** on first run OpenBao writes it to `.data/openbao/` (outside git). **Keep that file safe; without it OpenBao data cannot be unsealed.**
- **Guided trial:** [`docs/thu-nghiem.md`](docs/thu-nghiem.md).
- **Other commands:**
  - `task check`: SPDX + compose, run before every PR;
  - `task test`: tests that need no running stack;
  - `task lint`;
  - `task license`: add SPDX headers;
  - `task tai-lieu`: build the documentation site.

### Mobile app
The Flutter mobile app (Android + iOS) points to the public demo `https://carbonfarm.dzfullstack.com` by default and includes **3 tabs**: **Hợp tác xã** (credit wallet, plots, satellite MRV periods), **Campus** (Green Passport, green-trip submission, history filter and cross-approval +10 points synced with `/campus`), and **Kiểm chứng** (QR scan / public ledger verification without login).

- **Android (APK):** download `carbonfarm-0.11.0.apk` (with `SHA256SUMS`) from the [latest GitHub Release](https://github.com/carbonfarm-os/carbonfarm-os/releases/latest).
- **iOS (TestFlight Public Beta):** install on iPhone/iPad via the approved [TestFlight Public Link](https://testflight.apple.com/join/1wwSv6e2).
- **Build it yourself:**

  ```bash
  cd domains/carbon/di-dong
  flutter pub get
  flutter run --dart-define=API_URL=http://localhost:9080   # local stack; omit --dart-define to use the demo
  flutter build apk --release                               # or: flutter build ios --release --no-codesign
  ```

### Stop and remove data
```bash
task down                 # stop services, keep data volumes
docker compose down -v    # stop and delete all volumes (entered data is lost)
```

Deploying on a server with HTTPS (Vietnamese): [`docs/trien-khai.md`](docs/trien-khai.md).

## Demo
All public deployments (fake sample data):

| Surface | URL | Notes |
|---|---|---|
| **Web · Farm MRV** | https://carbonfarm.dzfullstack.com | Sentinel-2/OSM plot map, MRV, credit wallet, sale orders |
| **Web · Green Campus** | https://carbonfarm.dzfullstack.com/campus | Green Passport, green actions, +10 pt cross-approval (`campus` schema) |
| **Public verification** | https://carbonfarm.dzfullstack.com/kiem-chung | Dolt ledger serial/commit lookup, no account required |
| **Android App (APK)** | https://github.com/carbonfarm-os/carbonfarm-os/releases/latest | `carbonfarm-0.11.0.apk` + `SHA256SUMS` (3 tabs: Cooperative, Campus, Verify) |
| **iOS App (TestFlight)** | https://testflight.apple.com/join/1wwSv6e2 | Approved Public Beta via Apple TestFlight |
| **Documentation** | https://carbonfarm-os.github.io/carbonfarm-os/ | Searchable Starlight docs (Vietnamese) |

- **Trial accounts and suggested tasks:** [`docs/thu-nghiem.md`](docs/thu-nghiem.md) and [`docs/campus.md`](docs/campus.md) (Vietnamese).
- **Feedback after a trial:** the "Phản hồi dùng thử" (trial feedback) issue form on [GitHub Issues](https://github.com/carbonfarm-os/carbonfarm-os/issues/new/choose).

## Documentation
Documentation site (searchable, Vietnamese): https://carbonfarm-os.github.io/carbonfarm-os/

| Document | Content |
|---|---|
| [`CHANGELOG.md`](CHANGELOG.md) | Changes per version (generated by release-please) |
| [`CONTRIBUTING.md`](CONTRIBUTING.md) | Contribution workflow, dev environment |
| [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md) | Code of conduct |
| [`docs/de-xuat.md`](docs/de-xuat.md) | Proposal: problem, MVP scope |
| [`docs/architecture.md`](docs/architecture.md) | Three-tier architecture, diagrams |
| [`docs/adr/`](docs/adr/) | Architecture decision records (ADR 0001–0009) |
| [`methodology/`](methodology/) | Versioned carbon estimation method |
| [`connectors/README.md`](connectors/README.md) | Mock connectors and OpenAPI contracts (API) |
| [`platform/README.md`](platform/README.md) | Tier 1: platform services |
| [`domains/carbon/README.md`](domains/carbon/README.md) | Tier 2: carbon domain (Farm MRV) |
| [`domains/campus/README.md`](domains/campus/README.md) | Tier 2: Green Campus extension domain (isolated from Farm data) |
| [`docs/campus.md`](docs/campus.md) | Green Campus guide (`/campus`), fixture formula, plug-in instructions |
| [`domains/carbon/di-dong/README.md`](domains/carbon/di-dong/README.md) | Mobile app: run, test, build |
| [`docs/thu-nghiem.md`](docs/thu-nghiem.md) | Six-task trial guide |
| [`docs/trien-khai.md`](docs/trien-khai.md) | Public demo deployment |
| [`docs/viet-mien.md`](docs/viet-mien.md) | Writing a new business domain (plug-in) |
| [`docs/demo/huong-dan-demo.md`](docs/demo/huong-dan-demo.md) | Demo guide: data preparation, step-by-step flow, expected results |
| [`docs/roadmap.md`](docs/roadmap.md) | Roadmap |

## Contributing
1. **Open an issue** with one of the forms ("Báo lỗi" bug report, "Phản hồi dùng thử" trial feedback, "Việc cần làm" task).
2. **Create a short-lived branch** from `main`, named `<type>/<issue-number>-<name>`.
3. **Commit** with Conventional Commits, described in Vietnamese, ending with `(#issue-number)`.
4. **Open a PR** to `main`. CI must be green and a code owner other than the author must approve (see [`CODEOWNERS`](.github/CODEOWNERS)); PRs are squash-merged.
5. **Releases:** release-please generates the CHANGELOG, the `vX.Y.Z` tag and a GitHub Release with `.tar.gz`, `SHA256SUMS` and an SBOM.

Details: [`CONTRIBUTING.md`](CONTRIBUTING.md).
- Starter tasks: the [`good first issue`](https://github.com/carbonfarm-os/carbonfarm-os/labels/good%20first%20issue) label.
- Questions: [Discussions](https://github.com/carbonfarm-os/carbonfarm-os/discussions).

## License
The source code is released under the **GNU General Public License v3.0 or later** (GPL-3.0-or-later); full text in [`LICENSE`](LICENSE).

> This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.

- **Why GPL:** copyleft makes every distributed modification of the MRV platform publish its source code. Carbon figures therefore stay verifiable, and improvements return to the community.
- **SPDX in every file:** each source file carries two lines, `SPDX-FileCopyrightText: 2026 CarbonFarm OS contributors` and `SPDX-License-Identifier: GPL-3.0-or-later`. Check with `task check`, add with `task license`. Files that cannot carry comments (JSON, images, files generated by Flutter/Xcode) are declared in [`NOTICE`](NOTICE).
- **Third-party components:** OSI licenses compatible with GPL-3.0 are preferred. Other copyleft or non-OSI components (for example Metabase OSS, AGPL-3.0) run only as separate services from their original images: not embedded, not modified. Full list: [`DEPENDENCIES.md`](DEPENDENCIES.md).

## Contact
| Channel | Use for |
|---|---|
| [GitHub Issues](https://github.com/carbonfarm-os/carbonfarm-os/issues) | Bug reports, feature requests, trial feedback |
| [GitHub Discussions](https://github.com/carbonfarm-os/carbonfarm-os/discussions) | Questions and discussion |
| [Repository](https://github.com/carbonfarm-os/carbonfarm-os) | Source code, releases, CI |
| [Demo](https://carbonfarm.dzfullstack.com) | Try it with fake data |

## Authors
Team **DTU1** · Vietnam Open Source Software Olympiad 2026.

| Member (GitHub) | Role | Responsible for (per [`CODEOWNERS`](.github/CODEOWNERS)) |
|---|---|---|
| [`Minhthuan12`](https://github.com/Minhthuan12) | Team lead, V1 | Tier 1 platform (`platform/`, `compose/`), DevOps, CI, security |
| [`Nhvuu918`](https://github.com/Nhvuu918) | V2 | Data, satellite imagery, MRV, ledger, mobile app (`domains/carbon/`, `methodology/`, `connectors/`) |
| [`tamdoannguyen06-cmyk`](https://github.com/tamdoannguyen06-cmyk) | V3 | Web, maps, dashboard (`domains/carbon/web/`, `domains/carbon/dashboard/`) |
