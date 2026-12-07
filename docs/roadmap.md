<!-- SPDX-FileCopyrightText: 2026 CarbonFarm OS contributors -->
<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# Lộ trình · Roadmap (30/10 – 10/12/2026)

Mỗi dòng là hạng mục gắn với issue/PR trên GitHub. Phân vai (`CODEOWNERS`):
- **V1** – nền tảng Tầng 1, DevOps, bảo mật, phát hành (`Minhthuan12`, trưởng nhóm)
- **V2** – dữ liệu, ảnh vệ tinh, MRV, sổ cái, app di động (`Nhvuu918`)
- **V3** – web GIS, Green Campus, dashboard, connector (`tamdoannguyen06-cmyk`)

**Tiến độ cập nhật 07/12/2026 (`v0.11.0`):** Đã hoàn tất toàn bộ Sprint 1–5 gồm lõi Tầng 1 headless, miền Farm MRV (Sentinel-2, IPCC Tier 1, Dolt SHA-256, `/kiem-chung`, Metabase), miền mở rộng **Green Campus** (`domains/campus/`), app di động Flutter 3 thẻ (Android APK `0.11.0` + iOS TestFlight), trang tài liệu Starlight và bản demo công khai https://carbonfarm.dzfullstack.com. Cả 3 thành viên đã commit, mở PR và duyệt chéo bằng tài khoản riêng.

## Sprint 1 · 30/10–08/11 · Chốt stack, lõi Tầng 1 chạy được → v0.1.0
- [x] V1 · Dựng repo trên GitHub: bảo vệ `main`, bật Issues, Projects, Discussions (#5)
- [x] V1 · Lõi Tầng 1: Keycloak realm nền tảng + OTP vai quản trị, APISIX kiểm JWT, OpenBao giữ bí mật (#6)
- [x] V1 · PostgreSQL + PostGIS + PostGraphile v5 (RLS theo claim JWT), qua gateway (#7)
- [x] V2 · Lưu trữ đối tượng Versity S3 + pgSTAC + stac-fastapi + TiTiler, qua gateway (#8)
- [x] V2 · Prefect 3 server + worker, flow mẫu tổng quát (không nghiệp vụ), qua gateway (#9)
- [x] V1 · Valkey (event bus) + Dolt (sổ cái) chạy trong compose (#10)
- [x] Mọi người · Viết ADR cho quyết định kiến trúc (0002 stack + giấy phép, 0003 sổ cái Dolt, 0004 trunk-based) (#12)
- [x] V3 · Khung SvelteKit + MapLibre, đăng nhập Keycloak (PKCE) (#11)
- [x] V1 · `task smoke` (Hurl) phủ toàn bộ Tầng 1; release-please ra **v0.1.0** (#14)

## Sprint 2 · 09–15/11 · Đăng ký lô đất, pipeline MRV → v0.2.0
- [x] V2 · Schema miền carbon trong `domains/carbon/` (hợp tác xã, xã viên, lô đất), dữ liệu giả, RLS theo vai (#22)
- [x] V3 · Vẽ và đăng ký lô đất trên bản đồ; Poka-yoke chồng lấn (`UC005`) và diện tích (`UC004`) trong CSDL (#23)
- [x] V2 · `methodology/`: đặc tả phương pháp v0.1 (NDVI × hệ số IPCC Tier 1, có trích dẫn) (#24)
- [x] V2 · Flow MRV: tìm Sentinel-2 qua STAC, cắt theo lô, tính NDVI/SCL, lưu COG + item STAC, ghi phả hệ (#25)
- [x] V3 · Xem ảnh vệ tinh và kết quả MRV của lô trên bản đồ (TiTiler) (#26)
- [x] V1 · Ra **v0.2.0** (#27)

## Sprint 3 · 16–22/11 · Duyệt, ví, sổ cái, connector, demo công khai → v0.3.0
- [x] V2 · Duyệt MRV (flow dừng chờ cán bộ), ghi kết quả + phả hệ vào Dolt (#25)
- [x] V3 · Connector mock Registry (theo TT 11/2026/TT-BNNMT), Buyer, Bank, mỗi cái có OpenAPI (#35)
- [x] V2 · Ví tín chỉ, cấp và chuyển nhượng 2 cán bộ duyệt ghi vào Dolt; trang kiểm chứng `/kiem-chung` (#36, #37, #38)
- [x] V3 · Dashboard hợp tác xã trên Metabase OSS (#39)
- [x] V1 · Demo công khai trên VPS + HTTPS: https://carbonfarm.dzfullstack.com (#40)
- [x] V1 · Ra **v0.3.0** (#41)

## Sprint 4 · 23–29/11 · Tài liệu, App di động Flutter, hoàn thiện UI & kiểm thử → v0.4.0 – v0.9.0
- [x] V3 · Trang tài liệu Starlight (README, kiến trúc, ADR, phương pháp MRV): https://carbonfarm-os.github.io/carbonfarm-os/ (#53)
- [x] V2 · App di động Flutter (forui, OIDC PKCE, quét QR `flutter_zxing`), build Android APK trong Release và iOS TestFlight (#101, #108, #144)
- [x] V1 · Mẫu phản hồi và hướng dẫn dùng thử (#55); hoàn thiện phương pháp luận JSON chuẩn hóa SHA-256 (#120); kiểm thử E2E toàn luồng trên bản demo công khai (#112)
- [x] Mọi người · Tiếp nhận phản hồi dùng thử và cập nhật lộ trình cộng đồng (#54, #152 — tiếp tục mở cho cộng đồng)

## Sprint 5 · 30/11–07/12 · Mở rộng đa miền Green Campus & hoàn thiện bản nộp → v0.10.0 – v0.11.0
- [x] V1/V3 · Bổ sung miền nghiệp vụ thứ hai **Green Campus** (`domains/campus/`): schema `campus` tách biệt `carbon`, `FORCE RLS` đa đơn vị (`CAMPUS-CNTT` / `CAMPUS-MT`), công thức `avoided_kg` trung thực, Prefect flow `campus-hoat-dong`, web `/campus`, kiểm thử C01–C13 & `campus.hurl` (#126–#138)
- [x] V3 · Nâng cấp toàn diện UI/UX bản đồ Sentinel-2/OSM toàn Việt Nam, bảng điều khiển và đồng bộ app di động 3 thẻ (**Hợp tác xã · Campus · Kiểm chứng**) (#132, #139–#148)
- [x] V1 · Hoàn thiện README đa miền (VN/EN), ảnh giao diện Green Campus, kiểm tra SPDX/CI xanh và phát hành **`v0.11.0`** kèm `tar.gz`, `carbonfarm-0.11.0.apk`, `SHA256SUMS` và `sbom.cdx.json` (#145, #149–#151)

## 08–10/12 · Chung kết & Lộ trình sau MVP
- [ ] Mọi người · Luyện trình bày chung kết 10/12 (sáng 15 phút mở kho mã + demo không slide; chiều 5 phút Pitching + 5 phút Q&A)
- [ ] Lộ trình sau MVP: nâng mức xác thực hành trình xanh Green Campus bảo toàn quyền riêng tư (#152), mở rộng phương pháp MRV cho lúa giảm phát thải, kết nối Registry quốc gia qua hợp đồng OpenAPI và bổ sung `[I]` trợ lý giải thích MRV có người duyệt.
