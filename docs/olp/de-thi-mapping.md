<!-- SPDX-FileCopyrightText: 2026 CarbonFarm OS contributors -->
<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# Đối chiếu đề thi OLP PMNM 2026

Trạng thái: ☐ chưa làm · ◐ đang làm · ☑ xong (ghi đường dẫn làm bằng chứng). Cập nhật mới nhất: **07/12/2026 (`v0.11.0`)**.

## A. Yêu cầu bắt buộc
| # | Yêu cầu | Cách đáp ứng | Bằng chứng | Trạng thái |
|---|---|---|---|---|
| A1 | Lõi Tầng 1 headless, không UI cho người dùng cuối (UI quản trị được phép, BTC #1393) | `platform/`: chỉ API và UI quản trị nội bộ, hoàn toàn không chứa nghiệp vụ của miền nào | `platform/README.md`, `compose/platform.yaml` | ☑ |
| A2 | Identity / SSO | Keycloak 26.8.1, realm tổng quát `dxos` (OIDC + PKCE), OTP bắt buộc với vai `quan_tri` | `platform/keycloak/realm-dxos.json`, `tests/e2e/platform.hurl` (#6) | ☑ |
| A3 | API Gateway | Apache APISIX 3.19.0 standalone, kiểm JWT bằng JWKS của Keycloak (`plugin_configs.kiem-jwt`); riêng `/kiem-chung/api` công khai có giới hạn 60 req/phút/IP | `platform/apisix/apisix.yaml`, `tests/e2e/platform.hurl` (#6) | ☑ |
| A4 | Dữ liệu có cấu trúc | PostgreSQL 17 + PostGIS; PostGraphile v5 tự sinh GraphQL, vai realm → role PostgreSQL, phân quyền bằng RLS (bảng mẫu `nen_tang.ghi_chu_mau`) | `platform/postgraphile/`, `platform/postgres/110_postgraphile.sh`, `tests/e2e/graphql.hurl` (#7) | ☑ |
| A5 | Dữ liệu phi cấu trúc | Versity S3 Gateway 1.10.0 (nội bộ) + danh mục STAC (pgSTAC + stac-fastapi, Transactions) + TiTiler 2.4.0 tile COG | `compose/platform.yaml`, `tests/e2e/luu-tru.hurl` (#8) | ☑ |
| A6 | Workflow engine | Prefect 3.9.0 (CSDL PostgreSQL), API qua gateway `/workflow`; flow mẫu tổng quát PAUSED chờ duyệt → resume → COMPLETED; chạy thực tế cho cả `mrv-lo-dat/carbon` và `campus-hoat-dong/campus` | `platform/prefect/flows/xu_ly_co_duyet.py`, `domains/carbon/mrv/mrv/campus_flow.py`, `tests/e2e/workflow.hurl` (#9) | ☑ |
| A7 | ≥1 ứng dụng Tầng 2 có giao diện theo H-P-D-I, chỉ gọi lõi qua gateway | **Hai miền nghiệp vụ độc lập** trên cùng Tầng 1: `domains/carbon/` (**Farm MRV**: web SvelteKit + MapLibre, app Flutter 3 thẻ Android APK & iOS TestFlight, dashboard Metabase) và `domains/campus/` (**Green Campus**: web `/campus` + thẻ Campus đồng bộ trên app di động) | `domains/carbon/web/`, `domains/carbon/di-dong/`, `domains/campus/`, `tests/e2e/web.hurl`, `tests/e2e/campus.hurl` | ☑ |
| A8 | Tầng 1 độc lập nghiệp vụ (BTC #1396, #1423) | Ranh giới ở `docs/architecture.md` §1; kiểm chứng trực tiếp bằng cách cắm thêm miền `domains/campus/` (và miền mẫu thủy sản `examples/mien-mau-thuy-san/`) dùng nguyên Tầng 1 mà không sửa mã `platform/` | `docs/architecture.md`, `docs/viet-mien.md`, `domains/campus/`, `examples/mien-mau-thuy-san/` | ☑ |

## B. H-P-D-I (Tầng 2 — áp dụng trên cả 2 miền)
| Không gian | Nội dung & Bằng chứng | Trạng thái |
|---|---|---|
| [H] Con người | Keycloak SSO + phân quyền PostgreSQL RLS trên cả hai miền (*Cán bộ HTX / Xã viên* ở Farm MRV; *Thành viên / Người duyệt đơn vị* ở Green Campus), web SvelteKit + MapLibre (`/` và `/campus`), app di động Flutter 3 thẻ (**Hợp tác xã · Campus · Kiểm chứng** — Android APK & iOS TestFlight) và cổng kiểm chứng công khai `/kiem-chung` (`domains/carbon/web/`, `domains/carbon/di-dong/`, `tests/e2e/carbon-rls.hurl`, `tests/e2e/campus.hurl`). | ☑ |
| [P] Quy trình | **Farm MRV:** đăng ký lô → đo MRV Sentinel-2 → duyệt → cấp tín chỉ (TT 11/2026/TT-BNNMT) → bán 2 cán bộ duyệt; Poka-yoke trong PostgreSQL (`UC001–UC033`: chặn hình sai, diện tích ngoài 0,05–500 ha, lệch khai báo >10 %, lô chồng lấn, từ chối thiếu lý do, tự duyệt lệnh bán). **Green Campus:** gửi hành trình → Prefect `campus-hoat-dong/campus` → duyệt chéo 2 người cùng đơn vị → cộng `+10 điểm xanh`; Poka-yoke trong PostgreSQL (`UCP01–UCP08`: chặn ngày/km sai, tự duyệt `UCP04`, từ chối thiếu lý do `UCP05`, khóa sửa sau chốt `UCP06`, idempotency conflict `UCP08`, khóa `pg_advisory_xact_lock` chống race). | ☑ |
| [D] Dữ liệu | **Farm MRV:** bản đồ Sentinel-2 Cloudless/OSM + lớp NDVI TiTiler, phả hệ MRV đầy đủ (cảnh ảnh, ngày chụp, mây SCL, phiên bản phương pháp + SHA-256 tham số), sổ cái Dolt băm SHA-256 chuẩn hóa JSON tất định, trang kiểm chứng công khai `/kiem-chung`, dashboard Metabase OSS chỉ-đọc `carbon_bao_cao` (ADR 0003, 0005, 0007). **Green Campus:** schema `campus` tách biệt hoàn toàn với `carbon`, `ENABLE + FORCE RLS` cách ly đơn vị (`CAMPUS-CNTT` / `CAMPUS-MT`), công thức `avoided_kg` trung thực (giữ dấu âm & `NULL`), Hộ chiếu Xanh, tổng hợp đơn vị và xuất CSV (`domains/campus/db/migrations/001_campus.sql`, `tests/tich-hop/`). | ☑ |
| [I] Trí tuệ số | Chủ động để sau MVP theo nguyên lý tiến hóa tuyến tính của mô hình H-P-D-I (chuẩn hóa `[H]`, `[P]`, `[D]` sạch trước khi bổ sung AI/RAG giải thích kết quả MRV; mọi đề xuất của AI sau này đều có người duyệt). | ☐ *(để sau MVP)* |

## C. Sáu tiêu chí PoF (50 điểm)
| # | Tiêu chí | Cách đáp ứng & Bằng chứng | Trạng thái |
|---|---|---|---|
| 1 | Quản lý mã nguồn trên Internet | Kho công khai https://github.com/carbonfarm-os/carbonfarm-os; bảo vệ nhánh `main` (yêu cầu PR + review CODEOWNERS + CI xanh); 3 thành viên (`Minhthuan12`, `Nhvuu918`, `tamdoannguyen06-cmyk`) commit và duyệt chéo bằng tài khoản riêng | ☑ |
| 2 | Giấy phép OSI | `LICENSE` GNU GPL-3.0-or-later; header SPDX 2 dòng trên mọi tệp mã (`scripts/spdx.py check` chạy trong CI); `DEPENDENCIES.md` (ghi phiên bản, nguồn, ngày đọc giấy phép), `NOTICE` (ghi công đầy đủ), SBOM CycloneDX mỗi Release; `README.md` giải thích rõ lý do chọn GPL-3.0 và ranh giới dịch vụ riêng | ☑ |
| 3 | Release `.tar.gz` trước hạn | Tự động qua `release-please` (ADR 0004): đã phát hành tới **`v0.11.0`** kèm đủ 4 tệp `carbonfarm-os-0.11.0.tar.gz`, `carbonfarm-0.11.0.apk`, `SHA256SUMS` và `sbom.cdx.json` | ☑ |
| 4 | Build từ mã nguồn | `task up` từ máy sạch, cấu hình qua `.env.example`, OpenBao sinh bí mật tự động, có Dev Container (`pixi.toml`); đã chạy thực tế trên macOS Apple Silicon và máy chủ Ubuntu | ☑ |
| 5 | Thư viện, gói đính kèm | Không vendor, không sửa mã thư viện bên thứ ba; khóa phiên bản bằng `pixi.toml`, `package-lock.json`, `pubspec.lock`, `requirements.txt` và ghim tag Docker image trong `compose/*.yaml` | ☑ |
| 6 | Tài liệu, giao tiếp | `README.md` (tiếng Việt) + `README.en.md` (tiếng Anh), trang tài liệu Starlight https://carbonfarm-os.github.io/carbonfarm-os/ (ADR 0008), `CHANGELOG.md` tự sinh, Issue Forms, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, 9 ADR (`docs/adr/0001–0009`) | ☑ |

## D. Cộng đồng & Mở rộng
- [x] Demo công khai hoạt động ổn định trên Internet: Web Farm MRV (https://carbonfarm.dzfullstack.com), Green Campus (https://carbonfarm.dzfullstack.com/campus), Kiểm chứng công khai (https://carbonfarm.dzfullstack.com/kiem-chung), Android APK (`v0.11.0`) và iOS TestFlight (https://testflight.apple.com/join/1wwSv6e2). Tiếp tục đón nhận phản hồi dùng thử công khai (`#54`, `#152`).
- [x] Kênh trao đổi cộng đồng: GitHub Issues (mẫu Báo lỗi / Phản hồi dùng thử / Việc cần làm) và GitHub Discussions.
- [x] Connector mô phỏng có hợp đồng OpenAPI để đối tác thật thay thế không sửa lõi: Registry theo TT 11/2026/TT-BNNMT, Buyer, Bank (#35, `connectors/`, ADR 0006).
- [x] Công bố đặc tả phương pháp luận MRV công khai (`methodology/v0.1-rung-ngap-man-ipcc-tier1.md`, `docs/phuong-phap-luan.md`) và hướng dẫn cắm–rút miền mới (`docs/viet-mien.md`, `examples/mien-mau-thuy-san/`, `domains/campus/`).
