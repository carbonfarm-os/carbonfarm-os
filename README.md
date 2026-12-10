<!-- SPDX-FileCopyrightText: 2026 CarbonFarm OS contributors -->
<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
Tiếng Việt | [English](README.en.md)

<div align="center">

<img src="docs/images/banner.png" alt="CarbonFarm OS – Người dân sống được với rừng nhờ carbon" width="100%">

# CarbonFarm OS

**Nền tảng lõi nguồn mở đa miền (DX-OS Open-Core) dùng chung cho hai miền nghiệp vụ độc lập: Farm MRV (tín chỉ carbon rừng ngập mặn) và Green Campus (Hộ chiếu hành động xanh trường học).**<br>
*"Một lõi mở · Nhiều cộng đồng xanh — Người dân sống được với rừng nhờ carbon."*

<p>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0--or--later-blue" alt="Giấy phép GPL-3.0-or-later"></a>
  <a href="https://github.com/carbonfarm-os/carbonfarm-os/actions/workflows/ci.yml"><img src="https://github.com/carbonfarm-os/carbonfarm-os/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="https://github.com/carbonfarm-os/carbonfarm-os/releases/latest"><img src="https://img.shields.io/github/v/release/carbonfarm-os/carbonfarm-os" alt="Bản phát hành mới nhất"></a>
</p>

<p>
  <a href="https://carbonfarm.dzfullstack.com"><b>Demo Farm MRV</b></a> ·
  <a href="https://carbonfarm.dzfullstack.com/campus"><b>Green Campus</b></a> ·
  <a href="https://carbonfarm.dzfullstack.com/kiem-chung"><b>Kiểm chứng tín chỉ</b></a> ·
  <a href="https://github.com/carbonfarm-os/carbonfarm-os/releases/latest"><b>Tải APK Android</b></a> ·
  <a href="https://testflight.apple.com/join/1wwSv6e2"><b>iOS TestFlight</b></a> ·
  <a href="https://carbonfarm-os.github.io/carbonfarm-os/"><b>Tài liệu</b></a>
</p>

Đội **DTU1** · OLP Phần mềm nguồn mở 2026 · Đề tài DX-OS Open-Core

</div>

## Mục lục
1. [Ý tưởng bài toán](#ý-tưởng-bài-toán)
2. [Giải pháp](#giải-pháp)
3. [Giao diện ứng dụng](#giao-diện-ứng-dụng)
4. [Kiến trúc hệ thống](#kiến-trúc-hệ-thống)
5. [Tính năng chính theo đối tượng](#tính-năng-chính-theo-đối-tượng)
6. [Kiểm chứng tín chỉ công khai](#kiểm-chứng-tín-chỉ-công-khai)
7. [Kết nối (connectors)](#kết-nối-connectors)
8. [Cấu trúc dự án](#cấu-trúc-dự-án)
9. [Công nghệ sử dụng](#công-nghệ-sử-dụng)
10. [Cài đặt](#cài-đặt)
11. [Demo](#demo)
12. [Tài liệu](#tài-liệu)
13. [Đóng góp](#đóng-góp)
14. [Giấy phép](#giấy-phép)
15. [Liên hệ](#liên-hệ)
16. [Tác giả](#tác-giả)

## Ý tưởng bài toán
Chuyển đổi số xanh ở cấp cộng đồng cần một nền tảng lõi mở dùng chung, thay vì mỗi sáng kiến phải dựng lại từ đầu định danh, phân quyền, quy trình duyệt và sổ dữ liệu. CarbonFarm OS giải quyết đồng thời hai bài toán thực tế trên cùng một lõi:
- **Nông – lâm nghiệp (Farm MRV):** **Tín chỉ carbon** chứng nhận 1 tấn CO₂e được giảm hoặc hấp thụ. Nông dân, chủ rừng, cộng đồng ven biển trồng và giữ rừng (nhất là rừng ngập mặn) là những người tạo ra tín chỉ; muốn được cấp tín chỉ, họ phải qua **MRV** (đo lường, báo cáo, xác minh).
- **Trường học / cộng đồng (Green Campus):** ghi nhận hành động di chuyển xanh hàng ngày của sinh viên và cán bộ theo quy trình minh bạch, có duyệt chéo và tách biệt hoàn toàn với tín chỉ carbon thương mại.

### Vấn đề cần giải quyết
1. **Nông dân nhỏ thiếu MRV số hóa.** Đo sinh khối bằng tay tốn công, phải thuê chuyên gia và khó lặp lại. Một hộ giữ vài hecta rừng ngập mặn khó tự làm hồ sơ để được cấp tín chỉ.
2. **Công cụ hiện có không dành cho Việt Nam.** Các nền tảng carbon nông nghiệp lớn trên thế giới (Agreena, Nori, Indigo Ag) đều đóng nguồn, nhắm thị trường Mỹ/EU, không có tiếng Việt và không làm rừng ngập mặn.
3. **Con số carbon khó kiểm chứng.** Người mua và cơ quan quản lý cần biết một tín chỉ lấy từ cảnh ảnh nào, theo phương pháp nào, ai duyệt, đã bán cho ai. Một bảng tính gửi qua email thì không cho biết những điều đó.
4. **Dễ sai từ khâu nhập liệu.** Lô đất vẽ chồng lên lô khác, diện tích khai báo lệch bản đồ, một người tự tạo rồi tự duyệt lệnh bán: các lỗi này phải được chặn ngay trong hệ thống, không đợi kiểm tra cuối kỳ.
5. **Ghi nhận hành động xanh tại trường học thiếu minh bạch và khó kiểm chứng.** Các phong trào đi xe đạp, đi bộ, xe buýt tại đại học/trường học thường dừng ở biểu mẫu rời rạc: không tính được lượng phát thải tránh được (`avoided_kg`) một cách trung thực (dễ tự làm đẹp số liệu bằng cách cắt số âm về 0 hoặc gán 0 khi thiếu phương tiện đối chứng), thiếu cơ chế duyệt chéo chống tự duyệt, và dễ bị đánh đồng với tín chỉ carbon thương mại.

*Ví dụ trong bản demo (dữ liệu giả):*
- **Miền Farm MRV:** hợp tác xã rừng ngập mặn ở Đất Mũi (Cà Mau) có các lô rừng khoảng 8,87 ha. Cán bộ yêu cầu đo một kỳ; hệ thống lấy ảnh Sentinel-2, tính ra khoảng 15,85 t CO₂e cho Lô Đất Mũi 2 ([cách tính](methodology/v0.1-rung-ngap-man-ipcc-tier1.md)). Cán bộ duyệt kết quả, Registry mô phỏng cấp 15 tín chỉ vào ví; ai cũng tra được số sê-ri trên sổ cái Dolt.
- **Miền Green Campus:** sinh viên Khoa CNTT (`CAMPUS-CNTT`) ghi nhận hành trình đi xe đạp 5 km thay xe máy xăng; máy chủ tự tính `+0,50 kgCO₂e` (giữ nguyên giá trị âm nếu đi phương tiện phát thải cao hơn, giữ `NULL` nếu thiếu baseline). Người duyệt cùng đơn vị phê duyệt chéo → cộng **+10 điểm xanh** vào Hộ chiếu Xanh và ghi nhận luồng Prefect.

### Đối tượng người dùng
| Đối tượng | Miền | Nhu cầu |
|---|---|---|
| Cán bộ hợp tác xã | Farm MRV | Quản lý lô đất của xã viên, yêu cầu đo và duyệt MRV, cấp và bán tín chỉ, theo dõi doanh thu trên web & app di động |
| Xã viên (nông dân nhỏ) | Farm MRV | Đăng ký và xem lô đất của mình; biết lô đã được đo chưa, đã cấp bao nhiêu tín chỉ |
| Sinh viên / Thành viên | Green Campus | Ghi nhận hành trình di chuyển xanh hàng ngày, tích lũy điểm xanh vào Hộ chiếu Xanh, theo dõi lịch sử và xuất CSV trên web & app di động |
| Người duyệt đơn vị (Khoa/Trường) | Green Campus | Phê duyệt hoặc từ chối (kèm lý do) hành động xanh của thành viên trong đơn vị, giám sát tổng hợp CO₂ tránh phát thải (chặn tự duyệt, cách ly dữ liệu theo đơn vị) |
| Người mua tín chỉ (doanh nghiệp, quỹ) | Farm MRV | Mua tín chỉ có nguồn gốc rõ ràng (trong bản MVP là connector mô phỏng) |
| Người tra cứu công khai (cơ quan quản lý, báo chí, người mua) | Công khai | Kiểm chứng một tín chỉ trên sổ cái mà không cần tài khoản, gõ sê-ri hoặc quét QR |
| Người phát triển | Lõi DX-OS | Tái sử dụng Tầng 1 để cắm thêm miền nghiệp vụ mới hoặc thay connector mô phỏng bằng hệ thống thật mà không sửa lõi |

## Giải pháp
CarbonFarm OS áp dụng kiến trúc **DX-OS Open-Core ba tầng**: xây dựng **một lõi Tầng 1 dùng chung** (Keycloak SSO, Apache APISIX, OpenBao, PostgreSQL + PostGIS, PostGraphile v5, Prefect 3, Valkey, Dolt), cắm song song **hai miền nghiệp vụ độc lập** ở Tầng 2, và mở rộng hệ sinh thái ở Tầng 3 qua các connector chuẩn OpenAPI (`connectors/`) cùng mẫu cắm–rút miền mới (`examples/`):

1. **Miền Farm MRV (`domains/carbon/`, lược đồ `carbon`):** số hóa hợp tác xã rừng ngập mặn — quản lý xã viên, lô đất, ước lượng carbon từ ảnh vệ tinh Sentinel-2 theo phương pháp có phiên bản, duyệt MRV, ghi sổ cái Dolt bất biến, cấp tín chỉ và bán theo nguyên tắc 2 người:
   - **đăng ký lô đất → ước lượng carbon từ ảnh Sentinel-2 → duyệt MRV → cấp tín chỉ vào ví → bán (2 cán bộ duyệt) → kiểm chứng công khai trên sổ cái**
2. **Miền Green Campus (`domains/campus/`, lược đồ `campus`):** số hóa **Hộ chiếu hành động xanh** cho cộng đồng trường học — ghi nhận di chuyển xanh, tính `avoided_kg = km × (baseline − actual)` phía máy chủ (giữ dấu âm, giữ `NULL` khi thiếu baseline), điều phối bằng Prefect 3, duyệt chéo 2 người và cộng **+10 điểm xanh** độc lập, **tách biệt hoàn toàn với tín chỉ thương mại Farm MRV**:
   - **ghi nhận hành trình xanh → Prefect điều phối → duyệt chéo 2 người cùng đơn vị (chặn tự duyệt) → cộng +10 điểm & cập nhật Hộ chiếu Xanh**

Bản MVP dùng **dữ liệu mẫu giả** cho cả hợp tác xã và đơn vị trường học. Đề xuất đầy đủ: [`docs/de-xuat.md`](docs/de-xuat.md) và [`docs/campus.md`](docs/campus.md).

### Mô hình ba tầng và không gian H-P-D-I
- **Tầng 1 – `platform/` (headless):** dịch vụ lõi tổng quát, không chứa nghiệp vụ riêng của miền nào. Gồm đăng nhập một lần (Keycloak), API Gateway (APISIX), quản lý bí mật (OpenBao), dữ liệu có cấu trúc & không gian (PostgreSQL + PostGIS + PostGraphile v5), lưu trữ ảnh (Versity S3 + STAC + TiTiler), điều phối quy trình (Prefect 3), event bus (Valkey) và sổ cái có phiên bản (Dolt).
- **Tầng 2 – Hai miền nghiệp vụ độc lập cắm trên cùng Tầng 1:**
  - **`domains/carbon/` (Farm MRV):** cơ sở dữ liệu `carbon`, MRV engine Python, web GIS, app di động Flutter (3 thẻ) và dashboard Metabase.
  - **`domains/campus/` (Green Campus):** cơ sở dữ liệu `campus` (tách biệt hoàn toàn với `carbon`), FORCE RLS cách ly nhiều đơn vị (`CAMPUS-CNTT` / `CAMPUS-MT`), Prefect flow `campus-hoat-dong`, giao diện web `/campus` và thẻ **Campus** đồng bộ trên app di động.
- **Tầng 3 – `connectors/` & hệ sinh thái mở rộng:** Registry, người mua, ngân hàng là các connector chuẩn OpenAPI, thay bằng hệ thống thật mà không sửa lõi; thêm miền nghiệp vụ mới theo chuẩn cắm–rút tại [`docs/viet-mien.md`](docs/viet-mien.md) và miền mẫu [`examples/mien-mau-thuy-san/`](examples/mien-mau-thuy-san/).
- **Ánh xạ không gian H-P-D-I trên cả hai miền:**
  - **[H] Con người (Human):** đăng nhập một lần Keycloak SSO + phân quyền PostgreSQL RLS (*Cán bộ HTX / Xã viên* ở Farm MRV; *Thành viên / Người duyệt đơn vị* ở Green Campus), web SvelteKit, app di động Flutter 3 thẻ và cổng kiểm chứng công khai `/kiem-chung`.
  - **[P] Quy trình (Process):** quy trình Farm MRV (*đăng ký lô → đo → duyệt → cấp → bán*) và quy trình Green Campus (*gửi hành trình → Prefect → duyệt chéo → cộng điểm*) với rào chắn Poka-yoke chống sai ngay trong PostgreSQL (`UC0xx`, `UCP0x`) và duyệt chéo hai người.
  - **[D] Dữ liệu (Data):** bản đồ GIS Sentinel-2/NDVI, phả hệ MRV & sổ cái Dolt băm SHA-256, dashboard Metabase (Farm MRV); Hộ chiếu Xanh, nhật ký hoạt động, tổng hợp theo đơn vị và xuất CSV (Green Campus).
  - **[I] Trí tuệ số (Intelligence):** để sau MVP theo nguyên lý tiến hóa tuyến tính của mô hình H-P-D-I (chuẩn hóa `[H]`, `[P]`, `[D]` trước khi bổ sung AI/RAG dự báo; mọi đề xuất của AI sau này vẫn có người duyệt).

### Điểm nổi bật
| Điểm nổi bật | Cụ thể |
|---|---|
| Kiến trúc đa miền & tái sử dụng lõi | Hai miền **Farm MRV** (`domains/carbon/`) và **Green Campus** (`domains/campus/`) dùng chung toàn bộ Tầng 1 (Keycloak, APISIX, PostGraphile, PostgreSQL, Prefect, OpenBao) mà không sửa mã lõi |
| Cách ly dữ liệu đa miền & đa đơn vị (RLS) | Lược đồ `carbon` và `campus` tách biệt hoàn toàn (điểm xanh trường học không trộn vào tín chỉ thương mại); PostgreSQL **FORCE RLS** cách ly dữ liệu giữa các hợp tác xã và giữa các đơn vị (`CAMPUS-CNTT` vs `CAMPUS-MT`) |
| Mở rộng cắm–rút không sửa lõi | Thêm miền mới chỉ cần thêm schema SQL, flow Prefect và giao diện mà không chạm `platform/` (có thêm miền mẫu thủy sản trong [`examples/`](examples/) và hướng dẫn [`docs/viet-mien.md`](docs/viet-mien.md)) |
| Dữ liệu mở, tái lập được | Ảnh Sentinel-2 từ danh mục STAC công khai, xử lý bằng GDAL/rasterio; công thức MRV trong [`methodology/`](methodology/) và công thức `avoided_kg` Green Campus đều công khai, không làm đẹp số liệu (giữ dấu âm, giữ `NULL` khi thiếu baseline) |
| Mỗi con số truy được nguồn & sổ cái Dolt | Kết quả MRV lưu cảnh ảnh, ngày chụp, tỷ lệ mây, phiên bản phương pháp, người duyệt; mỗi bước ghi commit Dolt có mã băm và kiểm lại SHA-256 khi tra cứu |
| Chống sai & duyệt chéo hai người ngay trong CSDL | Chặn lô chồng lấn (`UC005`), lệch diện tích > 10 % (`UC004`), từ chối không lý do (`UC015` / `UCP05`), tự duyệt lệnh bán (`UC031`), tự duyệt hành động xanh (`UCP04`), sửa sau khi chốt (`UCP06`) và trùng khóa idempotency khác nội dung (`UCP08`) |
| Kiểm chứng công khai | Trang `/kiem-chung` và app di động tra sê-ri / quét QR không cần tài khoản |
| Đồng bộ Web & App di động (Android + iOS) | Web SvelteKit + MapLibre; app Flutter (Android APK & iOS TestFlight) có đủ 3 thẻ **Hợp tác xã · Campus · Kiểm chứng** |
| Nguồn mở trọn vẹn | GPL-3.0-or-later; mọi thành phần bên thứ ba có giấy phép OSI hoặc chạy như dịch vụ riêng bằng image gốc |

## Giao diện ứng dụng
<table>
  <tr>
    <td width="50%"><img src="docs/images/demo/01-trang-chu.webp" alt="Trang chủ công khai của CarbonFarm OS"><br>1. Trang chủ công khai: giới thiệu luồng và thẻ tài khoản mẫu</td>
    <td width="50%"><img src="docs/images/demo/02-dang-ky-lo-chong-lan.webp" alt="Đăng ký lô bị từ chối vì ranh giới chồng lấn"><br>2. Đăng ký lô (cán bộ HTX): cơ sở dữ liệu từ chối ranh giới chồng lấn (UC005)</td>
  </tr>
  <tr>
    <td><img src="docs/images/demo/03-duyet-mrv-cap-tin-chi.webp" alt="Duyệt kết quả MRV và cấp 15 tín chỉ"><br>3. Duyệt MRV (cán bộ HTX): ghi sổ cái, cấp 15 tín chỉ, ví lên 25</td>
    <td><img src="docs/images/demo/04-ban-hai-can-bo-duyet.webp" alt="Bán 3 tín chỉ, cán bộ thứ hai duyệt"><br>4. Bán 3 tín chỉ: cán bộ thứ hai duyệt chéo, ví còn 22</td>
  </tr>
  <tr>
    <td><img src="docs/images/demo/05-kiem-chung.webp" alt="Kiểm chứng tín chỉ trên sổ cái: Toàn vẹn"><br>5. Kiểm chứng công khai (không cần tài khoản): sổ cái Dolt báo "Toàn vẹn."</td>
    <td><img src="docs/images/demo/06-dashboard.webp" alt="Dashboard hợp tác xã trên Metabase"><br>6. Dashboard hợp tác xã (Metabase OSS): tín chỉ, doanh thu, kết quả đo</td>
  </tr>
</table>

Ảnh dùng dữ liệu giả; ảnh nền chứa dữ liệu Copernicus Sentinel đã qua xử lý (2026). Chạy lại luồng demo trên máy mình: [`docs/demo/huong-dan-demo.md`](docs/demo/huong-dan-demo.md).

**Miền Green Campus (`/campus` — Hộ chiếu hành động xanh):** dùng chung lõi đăng nhập Keycloak, APISIX, PostGraphile, PostgreSQL FORCE RLS và Prefect 3 nhưng tách biệt hoàn toàn dữ liệu với Farm MRV.

<table>
  <tr>
    <td width="50%"><img src="docs/images/campus/00-tong-quan.png" alt="Trang tổng quan Green Campus và thẻ tài khoản mẫu Đơn vị A/B"><br>1. Tổng quan Green Campus: thẻ Hộ chiếu Xanh, quy trình 4 bước và tài khoản mẫu hai đơn vị (Đơn vị A / Đơn vị B)</td>
    <td width="50%"><img src="docs/images/campus/01-ghi-nhan.png" alt="Màn hình ghi nhận hành trình xanh và công thức avoided_kg"><br>2. Ghi nhận hành trình xanh: chọn phương tiện thực tế & baseline, tự ước lượng <code>avoided_kg</code> trung thực (giữ dấu âm, giữ NULL)</td>
  </tr>
  <tr>
    <td><img src="docs/images/campus/02-ho-chieu.png" alt="Hộ chiếu Xanh, tổng hợp đơn vị và nhật ký hoạt động"><br>3. Hộ chiếu & Tổng hợp đơn vị: điểm xanh cá nhân, CO₂ tránh phát thải, lọc trạng thái, xuất CSV và mã Prefect Run</td>
    <td><img src="docs/images/campus/03-phe-duyet.png" alt="Hàng chờ phê duyệt chéo của Người duyệt đơn vị"><br>4. Hàng chờ Phê duyệt (Người duyệt đơn vị): duyệt chéo cộng +10 điểm hoặc từ chối kèm lý do, chặn tự duyệt</td>
  </tr>
</table>

**App di động (Flutter — Android & iOS):** có **ba thẻ** đồng bộ với web: thẻ **Hợp tác xã** (ví tín chỉ, danh sách lô rừng, chi tiết kỳ đo vệ tinh), thẻ **Campus** (Hộ chiếu Xanh, gửi hành động xanh, lọc lịch sử và duyệt chéo +10 điểm) và thẻ **Kiểm chứng** (gõ sê-ri hoặc quét QR công khai không cần đăng nhập). Mô tả chi tiết: [`domains/carbon/di-dong/README.md`](domains/carbon/di-dong/README.md).

<table>
  <tr>
    <td width="25%"><img src="docs/images/di-dong/01-mo-dau.webp" alt="Màn mở đầu của app"><br>1. Màn mở đầu, chưa đăng nhập</td>
    <td width="25%"><img src="docs/images/di-dong/02-dang-nhap-keycloak.webp" alt="Trang đăng nhập Keycloak tiếng Việt"><br>2. Đăng nhập Keycloak tiếng Việt</td>
    <td width="25%"><img src="docs/images/di-dong/03-vi-tin-chi.webp" alt="Ví tín chỉ của hợp tác xã"><br>3. Ví tín chỉ: đã cấp, đã bán, trong ví</td>
    <td width="25%"><img src="docs/images/di-dong/04-danh-sach-lo.webp" alt="Danh sách lô đất"><br>4. Danh sách lô đất</td>
  </tr>
  <tr>
    <td width="25%"><img src="docs/images/di-dong/05-chi-tiet-lo.webp" alt="Chi tiết lô và các kỳ đo carbon"><br>5. Chi tiết lô và các kỳ đo</td>
    <td width="25%"><img src="docs/images/di-dong/06-kiem-chung-hop-le.webp" alt="Kiểm chứng sê-ri hợp lệ"><br>6. Kiểm chứng sê-ri: "Toàn vẹn."</td>
    <td width="25%"><img src="docs/images/di-dong/07-kiem-chung-seri-sai.webp" alt="Kiểm chứng sê-ri giả"><br>7. Sê-ri giả: "Không có bản ghi."</td>
    <td width="25%"><img src="docs/images/di-dong/08-quet-qr.webp" alt="Màn quét mã QR"><br>8. Quét mã QR</td>
  </tr>
</table>

<p align="center"><img src="docs/images/di-dong/demo-app.gif" alt="Luồng app di động: đăng nhập, ví tín chỉ, lô đất, kiểm chứng" width="300"><br>Luồng app trên iOS Simulator: đăng nhập → ví → lô → kiểm chứng (dữ liệu giả, chạy nhanh 1,5 lần)</p>

## Kiến trúc hệ thống
```mermaid
flowchart TB
  subgraph USERS["Người dùng cuối"]
    U1["Cán bộ HTX · Xã viên · Người tra cứu"]
    U2["Sinh viên / Thành viên · Người duyệt đơn vị"]
  end

  subgraph T2["Tầng 2 · Hai miền nghiệp vụ độc lập (tách biệt schema & dữ liệu)"]
    subgraph CARBON["domains/carbon/ · Farm MRV (schema carbon)"]
      C_UI["Web GIS · App thẻ Hợp tác xã & Kiểm chứng · Metabase"]
      C_LOG["MRV Engine Sentinel-2 · Ràng buộc UC0xx · Dịch vụ kiểm chứng"]
    end
    subgraph CAMPUS["domains/campus/ · Green Campus (schema campus)"]
      G_UI["Web /campus · App thẻ Campus"]
      G_LOG["Tính avoided_kg server-side · FORCE RLS · UCP01–UCP08"]
    end
  end

  subgraph CN["Tầng 3 · connectors/ & Mở rộng (OpenAPI)"]
    CONN["Registry · Buyer · Bank"]
  end

  subgraph T1["Tầng 1 · Lõi mở headless dùng chung (platform/)"]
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
<summary>Sơ đồ minh họa kiến trúc gốc của miền Farm MRV (v0.5)</summary>

![Sơ đồ minh họa kiến trúc gốc của CarbonFarm OS (v0.5)](docs/images/kien-truc.webp)

</details>

| Lớp | Thành phần |
|---|---|
| Người dùng | Web (SvelteKit), app di động (Flutter), trang kiểm chứng công khai, dashboard Metabase |
| Gateway | APISIX: kiểm JWT của Keycloak bằng JWKS; riêng `/kiem-chung/api` công khai, giới hạn tần suất |
| Tầng 1 | Keycloak, OpenBao, PostgreSQL + PostGIS + PostGraphile, Versity S3 + STAC + TiTiler, Prefect, Valkey, Dolt |
| Tầng 2 | Hai miền độc lập: `domains/carbon/` (lược đồ `carbon`, ràng buộc UC0xx, MRV engine Python, dịch vụ kiểm chứng sổ cái) và `domains/campus/` (lược đồ `campus`, FORCE RLS theo đơn vị, Prefect flow `campus-hoat-dong`) |
| Tầng 3 | `connectors/`: Registry, Buyer, Bank chuẩn OpenAPI (FastAPI); chuẩn cắm–rút miền mới (`examples/`) |

**Luồng xử lý chính — Miền Farm MRV:**
1. Cán bộ vẽ lô trên bản đồ. Web gọi GraphQL `/graphql`, PostgreSQL kiểm hình học, diện tích, chồng lấn và quyền (RLS) rồi mới ghi.
2. Cán bộ yêu cầu đo một kỳ. Prefect chạy flow MRV: tìm cảnh Sentinel-2 qua STAC, tính NDVI, ước lượng CO₂e theo [`methodology/`](methodology/), lưu COG lên S3, rồi chờ cán bộ duyệt.
3. Kết quả được duyệt thì ghi sổ cái Dolt. Cán bộ đề nghị cấp, MRV engine gọi Registry Connector để nhận dải sê-ri, ghi sổ cái, rồi ghi vào ví hợp tác xã.
4. Lệnh bán được cán bộ thứ hai duyệt. Buyer Connector nhận đơn, Registry chuyển quyền sở hữu, Bank Connector ghi có. Giao dịch được ghi sổ cái và trừ khỏi ví.
5. Ai cũng tra được sê-ri hoặc commit qua `/kiem-chung`: hệ thống đọc sổ cái, tính lại SHA-256, hiện chuỗi bản ghi.

**Luồng xử lý chính — Miền Green Campus:**
1. Thành viên đăng nhập qua Keycloak SSO (OIDC PKCE), chọn chiến dịch, phương tiện thực tế, phương tiện thay thế (baseline) và quãng đường trên web `/campus` hoặc thẻ **Campus** trên app di động.
2. PostGraphile gọi hàm `campusGuiHoatDong` vào lược đồ `campus`: PostgreSQL tự tính `avoided_kg = km × (baseline − actual)` bằng kiểu `numeric` (giữ dấu âm, giữ `NULL` khi thiếu baseline), kiểm khóa chống trùng (`khoaTrung`, trả `UCP08` nếu trùng khóa nhưng khác nội dung) và lưu ở trạng thái `cho_duyet` (chưa cộng điểm).
3. Cầu nối Prefect chạy deployment `campus-hoat-dong/campus`, gắn `flow_run_id` và cập nhật `workflow_trang_thai` (`cho_chay` → `da_ghi_nhan`, rồi `da_chot` sau khi duyệt/từ chối) mà không giữ worker chờ vô hạn.
4. Người duyệt khác trong cùng đơn vị (được cách ly theo tenant bởi PostgreSQL FORCE RLS; chặn tự duyệt `UCP04`, bắt buộc lý do khi từ chối `UCP05`, khóa sửa sau chốt `UCP06`) phê duyệt hoặc từ chối qua `campusDuyetHoatDongFn` (khóa `pg_advisory_xact_lock` chống race condition).
5. Hoạt động được duyệt sẽ cộng **+10 điểm xanh** vào Hộ chiếu Xanh (`campus.su_kien_diem`, `UNIQUE(hoat_dong_id)`), cập nhật tổng hợp đơn vị và cho phép xuất CSV — tách biệt hoàn toàn với tín chỉ thương mại ở lược đồ `carbon`.

Chi tiết: [`docs/architecture.md`](docs/architecture.md). Các quyết định kiến trúc: [`docs/adr/`](docs/adr/).

## Tính năng chính theo đối tượng
**Cán bộ hợp tác xã** (tài khoản mẫu `canbo-htx-mau`, `canbo-htx-mau-2`)
- Vẽ ranh giới lô trên ảnh Sentinel-2. Cơ sở dữ liệu từ chối các trường hợp:
  - hình sai (UC001, UC002);
  - diện tích ngoài 0,05–500 ha (UC003);
  - diện tích khai lệch hình vẽ quá 10 % (UC004);
  - lô chồng lấn lô đang hoạt động (UC005).
- Yêu cầu đo một kỳ. MRV engine tìm cảnh Sentinel-2, tính NDVI và CO₂e, hiện lớp NDVI trên bản đồ.
- Duyệt hoặc từ chối kết quả MRV; từ chối phải có lý do. Kết quả được duyệt ghi vào sổ cái Dolt, có mã commit.
- Đề nghị cấp tín chỉ vào ví hợp tác xã qua Registry Connector (mô phỏng), nhận dải số sê-ri theo Thông tư 11/2026/TT-BNNMT.
- Tạo lệnh bán cho người mua; cán bộ thứ hai duyệt.
- Xem dashboard hợp tác xã: tín chỉ đã cấp, đã bán, còn trong ví, doanh thu, kết quả đo.
- Trên app di động (3 thẻ **Hợp tác xã · Campus · Kiểm chứng**):
  - **Hợp tác xã:** đăng nhập Keycloak SSO, xem ví tín chỉ (đã cấp, đã bán, trong ví), danh sách lô đất, chi tiết lô và các kỳ đo vệ tinh (việc vẽ lô mới, duyệt MRV và tạo lệnh bán thực hiện trên web có bản đồ GIS đầy đủ).
  - **Campus:** đồng bộ đầy đủ với web `/campus` (Hộ chiếu Xanh, gửi hành động xanh, lọc lịch sử, duyệt chéo +10 điểm).
  - **Kiểm chứng:** quét QR hoặc nhập sê-ri tra cứu sổ cái công khai không cần đăng nhập.

**Sinh viên & Cán bộ Green Campus** (`xavien-mau-1`, `canbo-htx-mau`, `xavien-mau-2`, `canbo-htx-mau-2`)
- Chạy trên cùng lõi Tầng 1 DX-OS (Keycloak SSO, APISIX, PostGraphile v5, PostgreSQL FORCE RLS, Prefect 3), dữ liệu nằm trong lược đồ `campus` **tách biệt hoàn toàn** với tín chỉ thương mại Farm MRV (`carbon`).
- **Thành viên:** chọn chiến dịch, ghi nhận hành trình di chuyển xanh (phương tiện thực tế, baseline, quãng đường km), hệ thống tự tính `avoided_kg = km × (baseline − actual)` (giữ trống nếu thiếu baseline, không gán 0), xem Hộ chiếu Xanh (hạng Đồng/Bạc/Vàng, điểm xanh) và xuất CSV trên web.
- **Người duyệt:** duyệt chéo hoặc từ chối (kèm lý do) hoạt động của thành viên cùng đơn vị để cộng **+10 điểm xanh**; hệ thống chặn tự duyệt và cách ly dữ liệu giữa các đơn vị (tenant A/B) bằng PostgreSQL RLS.
- Hỗ trợ đầy đủ trên cả web ([`/campus`](https://carbonfarm.dzfullstack.com/campus)) và app di động (thẻ **Campus**). Chi tiết: [`docs/campus.md`](docs/campus.md).

**Xã viên** (`xavien-mau-1`, `xavien-mau-2`)
- Chỉ thấy và sửa lô của mình (phân quyền theo dòng trong PostgreSQL). Đăng ký lô cho người khác bị từ chối (UC006).

**Người tra cứu công khai** (không cần tài khoản)
- Tra số sê-ri hoặc mã commit trên web `/kiem-chung` hoặc trên app (gõ tay, quét QR). Xem mục [Kiểm chứng tín chỉ công khai](#kiểm-chứng-tín-chỉ-công-khai).

**Quản trị viên**
- UI quản trị của Keycloak, OpenBao, Prefect và Metabase, chỉ mở trên máy chạy hệ thống.

**Người phát triển**
- Thêm miền nghiệp vụ mới mà không sửa Tầng 1: [`docs/viet-mien.md`](docs/viet-mien.md), miền mẫu [`examples/mien-mau-thuy-san/`](examples/mien-mau-thuy-san/).
- Thay connector mô phỏng bằng hệ thống thật theo cùng hợp đồng OpenAPI (mục [Kết nối](#kết-nối-connectors)).

## Kiểm chứng tín chỉ công khai
Trang https://carbonfarm.dzfullstack.com/kiem-chung và thẻ "Kiểm chứng" trên app di động đều gọi cùng API chỉ đọc `/kiem-chung/api`. API này không cần đăng nhập và bị giới hạn 60 yêu cầu/phút cho mỗi địa chỉ IP.
- **Tra theo số sê-ri** (ví dụ dạng `MCK-DM01-26-0000000001`): hiện chủ sở hữu hiện tại theo sổ cái và chuỗi bản ghi nối tiếp: đo từ vệ tinh và cán bộ duyệt → Registry cấp → bán, chuyển quyền sở hữu.
- **Tra theo mã commit Dolt:** hiện các bản ghi trong commit đó.
- Với mỗi bản ghi, hệ thống tính lại SHA-256 từ JSON gốc và so với mã băm lưu trong sổ cái. Kết luận là "Toàn vẹn." hoặc "Có bản ghi không khớp.". Định danh người dùng trong bản ghi đã được ẩn.
- Sê-ri chưa được cấp hoặc sê-ri giả: báo "Không có bản ghi.".
- Mã QR có thể chứa số sê-ri hoặc đường link `.../kiem-chung?q=<sê-ri>`; app đọc được cả hai.

Lý do chọn Dolt làm sổ cái: [ADR 0003](docs/adr/0003-so-cai-co-phien-ban-bang-dolt.md).

## Kết nối (connectors)
Bản MVP chưa có đối tác thật, nên ba hệ thống bên ngoài được mô phỏng trong [`connectors/`](connectors/). Mỗi connector có hợp đồng OpenAPI riêng, dữ liệu giả, không xử lý tiền thật.

| Connector | Mô phỏng | Dùng ở bước |
|---|---|---|
| Registry (`connectors/registry/`) | Hệ thống đăng ký tín chỉ quốc gia, mã trong nước và dải sê-ri theo Thông tư 11/2026/TT-BNNMT | Cấp tín chỉ, chuyển quyền sở hữu khi bán |
| Buyer (`connectors/buyer/`) | Người mua tín chỉ: danh sách người mua, đơn giá tối đa, nhận đơn | Bán tín chỉ |
| Bank (`connectors/bank/`) | Ngân hàng ghi có tiền bán tín chỉ | Sau khi bán |

Muốn nối hệ thống thật thì viết connector mới theo cùng hợp đồng, không sửa Tầng 1 hay cơ sở dữ liệu miền. Chi tiết: [`connectors/README.md`](connectors/README.md), [ADR 0006](docs/adr/0006-connector-mock-va-hop-dong-openapi.md).

## Cấu trúc dự án
```text
carbonfarm-os/
├── platform/              # Tầng 1, không nghiệp vụ: apisix, keycloak, openbao, postgres, postgraphile, prefect, dolt
├── domains/carbon/        # Tầng 2 – miền carbon
│   ├── db/                #   migration, ràng buộc chống sai, dữ liệu giả
│   ├── mrv/               #   MRV engine Python (Sentinel-2 → NDVI → CO₂e), dịch vụ kiểm chứng sổ cái
│   ├── web/               #   web SvelteKit + MapLibre
│   ├── di-dong/           #   app di động Flutter (Android + iOS)
│   ├── dashboard/         #   script dựng dashboard Metabase
│   ├── keycloak/          #   người dùng mẫu và client app di động của miền
│   └── gateway/           #   route APISIX của miền
├── domains/campus/        # Tầng 2 – miền mở rộng Green Campus (schema campus, RLS, Prefect flow, tách biệt Farm MRV)
├── connectors/            # Registry, Buyer, Bank mô phỏng, mỗi cái một openapi.yaml
├── methodology/           # Phương pháp ước lượng carbon có phiên bản, kèm trích dẫn
├── compose.yaml           # Điểm vào Docker Compose, ghép compose/*.yaml bằng include
├── compose/               # platform.yaml, carbon.yaml, connectors.yaml
├── tests/                 # e2e/*.hurl (đầu-cuối), tich-hop/ (Python)
├── examples/              # miền mẫu thủy sản (ví dụ cắm–rút)
├── docs/                  # kiến trúc, đề xuất, ADR, dùng thử, triển khai, kịch bản demo
├── docs-site/             # trang tài liệu Starlight
├── scripts/spdx.py        # kiểm và thêm header SPDX
└── Taskfile.yml           # lệnh go-task
```

## Công nghệ sử dụng
Mọi dịch vụ chạy bằng image gốc, có ghim phiên bản. Phiên bản, nguồn và ngày đọc giấy phép của từng thành phần: [`DEPENDENCIES.md`](DEPENDENCIES.md); ghi công thành phần bên thứ ba: [`NOTICE`](NOTICE).

| Lớp | Thành phần | Vai trò | Giấy phép |
|---|---|---|---|
| Tầng 1 · Định danh | Keycloak 26.8.1 | Đăng nhập một lần (OIDC, PKCE), realm `dxos` | Apache-2.0 |
| Tầng 1 · Gateway | Apache APISIX 3.19.0 | API Gateway, kiểm JWT bằng JWKS | Apache-2.0 |
| Tầng 1 · Bí mật | OpenBao 2.7.2 | Sinh và giữ mật khẩu dịch vụ | MPL-2.0 |
| Tầng 1 · Dữ liệu | PostgreSQL 17 + PostGIS + pgSTAC | Dữ liệu có cấu trúc, không gian, danh mục STAC | PostgreSQL License / GPL-2.0-or-later / MIT |
| Tầng 1 · API | PostGraphile 5.1.5 | API GraphQL tự sinh từ PostgreSQL, quyền bằng RLS | MIT |
| Tầng 1 · Lưu trữ | Versity S3 Gateway 1.10.0, stac-fastapi-pgstac 7.2.0, TiTiler 2.4.0 | Ảnh COG, danh mục STAC, tile bản đồ | Apache-2.0 / MIT / MIT |
| Tầng 1 · Workflow | Prefect 3.9.0 | Flow MRV có bước chờ duyệt và flow `campus-hoat-dong` cho Green Campus | Apache-2.0 |
| Tầng 1 · Sự kiện | Valkey 9.1.3 | Event bus (Streams) | BSD-3-Clause |
| Tầng 1 · Sổ cái | Dolt 2.6.1 | Sổ cái có phiên bản, mỗi lần ghi là một commit có mã băm | Apache-2.0 |
| Tầng 2 · MRV | Python: rasterio + GDAL, numpy, psycopg, PyMySQL, boto3 | Ước lượng carbon, ghi sổ cái | Mã dự án GPL-3.0-or-later; thư viện BSD-3-Clause, LGPL-3.0, MIT, Apache-2.0 |
| Tầng 2 · Web | SvelteKit 3 + Svelte 5 + MapLibre GL JS 6 | Giao diện người dùng cuối, bản đồ | MIT / BSD-3-Clause |
| Tầng 2 · Di động | Flutter 3.50 (Dart), flutter_appauth, flutter_zxing | App Android + iOS, đăng nhập OIDC, quét QR | BSD-3-Clause / BSD-3-Clause / MIT |
| Tầng 2 · Dashboard | Metabase OSS 0.64.3 | Dashboard hợp tác xã (dịch vụ riêng, image gốc, không sửa) | AGPL-3.0 |
| Connector | FastAPI + uvicorn + pydantic | Registry, Buyer, Bank mô phỏng | MIT / BSD-3-Clause / MIT |
| Dữ liệu | Sentinel-2 L2A (STAC Earth Search) | Ảnh vệ tinh mở | Dữ liệu mở Copernicus Sentinel |

**Công cụ phát triển:** go-task, pixi, Hurl, pre-commit, ruff, yamllint, release-please, Syft (SBOM CycloneDX), Starlight (trang tài liệu).

**Đội chủ động không dùng:** immudb (Business Source License), MinIO (repo đã lưu trữ), Google Earth Engine (dịch vụ độc quyền; đội chọn STAC + GDAL để tái lập được), `metabase-enterprise`, `mobile_scanner` (bản Android kéo theo SDK đóng).

## Cài đặt
### Yêu cầu
| Thành phần | Yêu cầu | Ghi chú |
|---|---|---|
| Docker Engine + Docker Compose | Compose v2 hỗ trợ `include:` (từ 2.20) | Chạy toàn bộ dịch vụ |
| go-task | 3.x | Chạy lệnh trong [`Taskfile.yml`](Taskfile.yml) |
| RAM | Đo được khoảng 3,9 GB khi cả stack chạy (v0.5.0, `docker stats`) | Metabase khoảng 1,8 GB, Keycloak khoảng 0,8 GB; thiếu RAM thì tắt Metabase |
| Ổ đĩa | Các image cộng lại khoảng 10,4 GB (máy dev arm64) | Cộng thêm chỗ cho volume dữ liệu |
| Internet | Cần | MRV tải ảnh Sentinel-2 từ Earth Search |
| Python + GDAL (chỉ máy dev) | `pixi install` hoặc Dev Container | Không cần nếu chỉ chạy stack |
| App di động (tùy chọn) | Flutter 3.50; Xcode 27 cho iOS; Android SDK + JDK 21 cho Android | Xem [README app](domains/carbon/di-dong/README.md) |

**Hệ điều hành đã chạy thật:** macOS trên Apple Silicon (máy dev) và Ubuntu (máy chủ demo). Windows chưa thử.

### Chạy trên một máy
```bash
cp .env.example .env      # cấu hình máy dev
task up                   # chạy toàn bộ dịch vụ (Docker Compose)
task smoke                # kiểm thử đầu-cuối bằng Hurl
```

Sau khi chạy:

| Địa chỉ | Nội dung |
|---|---|
| http://localhost:9080/ | Web: trang chủ, đăng nhập cán bộ, bản đồ lô đất, MRV, ví và lệnh bán |
| http://localhost:9080/campus | Green Campus: Hộ chiếu Xanh, gửi hành động xanh và phê duyệt chéo |
| http://localhost:9080/kiem-chung | Tra tín chỉ trên sổ cái, không cần tài khoản |
| http://127.0.0.1:3001/ | Dashboard hợp tác xã (Metabase OSS) |

- **Mật khẩu người dùng mẫu** (`canbo-htx-mau`, `canbo-htx-mau-2`, `xavien-mau-1`…) do OpenBao sinh khi dựng. Lấy bằng `docker compose exec keycloak cat /run/bimat/mk-<tên>`, ví dụ `mk-canbo-htx-mau`.
- **Khóa mở OpenBao:** lần chạy đầu, OpenBao ghi khóa vào `.data/openbao/` (ngoài git). **Giữ kín tệp này; mất là không mở được dữ liệu OpenBao.**
- **Dùng thử theo kịch bản:** [`docs/thu-nghiem.md`](docs/thu-nghiem.md).
- **Lệnh khác:**
  - `task check`: SPDX + compose, chạy trước mọi PR;
  - `task test`: kiểm thử không cần stack chạy;
  - `task lint`;
  - `task license`: thêm header SPDX;
  - `task tai-lieu`: build trang tài liệu.

### App di động
App di động Flutter (Android + iOS) mặc định kết nối tới bản demo công khai `https://carbonfarm.dzfullstack.com` và có đầy đủ **3 thẻ**: **Hợp tác xã** (ví tín chỉ, lô đất, kỳ đo), **Campus** (Hộ chiếu Xanh, gửi hành động xanh, duyệt chéo +10 điểm đồng bộ với web) và **Kiểm chứng** (quét QR / tra cứu sổ cái không cần đăng nhập).

- **Android (APK):** tải trực tiếp tệp `carbonfarm-0.11.0.apk` (kèm `SHA256SUMS`) tại [GitHub Release mới nhất](https://github.com/carbonfarm-os/carbonfarm-os/releases/latest).
- **iOS (TestFlight Public Beta):** cài trực tiếp trên iPhone/iPad qua [TestFlight Public Link](https://testflight.apple.com/join/1wwSv6e2) (đã được Apple duyệt).
- **Tự build:**

  ```bash
  cd domains/carbon/di-dong
  flutter pub get
  flutter run --dart-define=API_URL=http://localhost:9080   # nối stack cục bộ; bỏ --dart-define để dùng bản demo
  flutter build apk --release                               # hoặc: flutter build ios --release --no-codesign
  ```

### Dừng và xóa dữ liệu
```bash
task down                 # dừng dịch vụ, giữ volume dữ liệu
docker compose down -v    # dừng và xóa toàn bộ volume (mất dữ liệu đã nhập)
```

Triển khai trên máy chủ có HTTPS: [`docs/trien-khai.md`](docs/trien-khai.md).

## Demo
Tất cả các môi trường triển khai công khai (dữ liệu mẫu giả):

| Hạng mục | Địa chỉ | Ghi chú |
|---|---|---|
| **Web · Farm MRV** | https://carbonfarm.dzfullstack.com | Bản đồ lô rừng Sentinel-2/OSM, MRV, ví tín chỉ, lệnh bán |
| **Web · Green Campus** | https://carbonfarm.dzfullstack.com/campus | Hộ chiếu Xanh, gửi hành động xanh, duyệt chéo +10 điểm (schema `campus`) |
| **Kiểm chứng công khai** | https://carbonfarm.dzfullstack.com/kiem-chung | Tra cứu sê-ri / commit sổ cái Dolt, không cần tài khoản |
| **App Android (APK)** | https://github.com/carbonfarm-os/carbonfarm-os/releases/latest | Tệp `carbonfarm-0.11.0.apk` kèm `SHA256SUMS` (3 thẻ: Hợp tác xã, Campus, Kiểm chứng) |
| **App iOS (TestFlight)** | https://testflight.apple.com/join/1wwSv6e2 | Bản Public Beta đã duyệt, cài qua ứng dụng TestFlight của Apple |
| **Trang tài liệu** | https://carbonfarm-os.github.io/carbonfarm-os/ | Tài liệu Starlight có tìm kiếm |

- **Tài khoản thử và các nhiệm vụ gợi ý:** [`docs/thu-nghiem.md`](docs/thu-nghiem.md) và [`docs/campus.md`](docs/campus.md).
- **Góp ý sau khi dùng thử:** mẫu issue "Phản hồi dùng thử" trên [GitHub Issues](https://github.com/carbonfarm-os/carbonfarm-os/issues/new/choose).

## Tài liệu
Trang tài liệu (có tìm kiếm): https://carbonfarm-os.github.io/carbonfarm-os/

| Tài liệu | Nội dung |
|---|---|
| [`CHANGELOG.md`](CHANGELOG.md) | Thay đổi theo phiên bản (release-please sinh tự động) |
| [`CONTRIBUTING.md`](CONTRIBUTING.md) | Quy trình đóng góp, môi trường dev |
| [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md) | Quy tắc ứng xử |
| [`docs/de-xuat.md`](docs/de-xuat.md) | Đề xuất: bài toán, phạm vi MVP |
| [`docs/architecture.md`](docs/architecture.md) | Kiến trúc ba tầng, sơ đồ |
| [`docs/adr/`](docs/adr/) | Các quyết định kiến trúc (ADR 0001–0009) |
| [`methodology/`](methodology/) | Phương pháp ước lượng carbon có phiên bản |
| [`connectors/README.md`](connectors/README.md) | Connector mô phỏng và hợp đồng OpenAPI (API) |
| [`platform/README.md`](platform/README.md) | Tầng 1: các dịch vụ nền tảng |
| [`domains/carbon/README.md`](domains/carbon/README.md) | Tầng 2: miền carbon (Farm MRV) |
| [`domains/campus/README.md`](domains/campus/README.md) | Tầng 2: miền mở rộng Green Campus (tách biệt dữ liệu Farm) |
| [`docs/campus.md`](docs/campus.md) | Hướng dẫn dùng thử Green Campus (`/campus`), công thức fixture, cắm–rút |
| [`domains/carbon/di-dong/README.md`](domains/carbon/di-dong/README.md) | App di động: chạy, kiểm thử, build |
| [`docs/thu-nghiem.md`](docs/thu-nghiem.md) | Hướng dẫn dùng thử theo sáu nhiệm vụ |
| [`docs/trien-khai.md`](docs/trien-khai.md) | Triển khai demo công khai |
| [`docs/viet-mien.md`](docs/viet-mien.md) | Viết một miền nghiệp vụ mới (cắm–rút) |
| [`docs/demo/huong-dan-demo.md`](docs/demo/huong-dan-demo.md) | Hướng dẫn chạy lại demo: chuẩn bị dữ liệu, luồng từng bước, kết quả mong đợi |
| [`docs/roadmap.md`](docs/roadmap.md) | Lộ trình |

## Đóng góp
1. **Mở issue** bằng mẫu có sẵn ("Báo lỗi", "Phản hồi dùng thử", "Việc cần làm").
2. **Tạo nhánh ngắn** từ `main`, đặt tên `<loại>/<số-issue>-<tên>`.
3. **Commit** theo Conventional Commits, mô tả tiếng Việt, kèm `(#số-issue)`.
4. **Mở PR** về `main`. CI phải xanh; chủ vùng mã khác người viết duyệt (theo [`CODEOWNERS`](.github/CODEOWNERS)); merge kiểu squash.
5. **Phát hành:** release-please tự sinh CHANGELOG, tag `vX.Y.Z` và GitHub Release kèm `.tar.gz`, `SHA256SUMS`, SBOM.

Chi tiết: [`CONTRIBUTING.md`](CONTRIBUTING.md).
- Việc cho người mới: nhãn [`good first issue`](https://github.com/carbonfarm-os/carbonfarm-os/labels/good%20first%20issue).
- Hỏi đáp: [Discussions](https://github.com/carbonfarm-os/carbonfarm-os/discussions).

## Giấy phép
Mã nguồn phát hành theo **GNU General Public License v3.0 hoặc mới hơn** (GPL-3.0-or-later), toàn văn trong [`LICENSE`](LICENSE).

> This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.

- **Vì sao chọn GPL:** copyleft buộc mọi bản sửa đổi của nền tảng MRV khi phân phối phải công khai mã nguồn. Nhờ vậy con số carbon tính ra luôn kiểm chứng được, và cộng đồng nhận lại phần cải tiến.
- **SPDX trong từng tệp:** mỗi tệp mã có hai dòng `SPDX-FileCopyrightText: 2026 CarbonFarm OS contributors` và `SPDX-License-Identifier: GPL-3.0-or-later`. Kiểm bằng `task check`, thêm bằng `task license`. Tệp không chú thích được (JSON, ảnh, tệp do Flutter/Xcode sinh) được khai ở [`NOTICE`](NOTICE).
- **Thành phần bên thứ ba:** ưu tiên giấy phép OSI tương thích GPL-3.0. Thành phần copyleft khác hoặc không OSI (ví dụ Metabase OSS, AGPL-3.0) chỉ chạy như dịch vụ riêng bằng image gốc, không nhúng, không sửa mã. Danh sách đầy đủ: [`DEPENDENCIES.md`](DEPENDENCIES.md).

## Liên hệ
| Kênh | Dùng cho |
|---|---|
| [GitHub Issues](https://github.com/carbonfarm-os/carbonfarm-os/issues) | Báo lỗi, đề xuất tính năng, phản hồi dùng thử |
| [GitHub Discussions](https://github.com/carbonfarm-os/carbonfarm-os/discussions) | Hỏi đáp, trao đổi |
| [Kho mã](https://github.com/carbonfarm-os/carbonfarm-os) | Mã nguồn, Release, CI |
| [Demo](https://carbonfarm.dzfullstack.com) | Dùng thử với dữ liệu giả |

## Tác giả
Đội **DTU1** · OLP Phần mềm nguồn mở 2026.

| Thành viên (GitHub) | Vai | Phụ trách (theo [`CODEOWNERS`](.github/CODEOWNERS)) |
|---|---|---|
| [`Minhthuan12`](https://github.com/Minhthuan12) | Trưởng nhóm, V1 | Nền tảng Tầng 1 (`platform/`, `compose/`), DevOps, CI, bảo mật |
| [`Nhvuu918`](https://github.com/Nhvuu918) | V2 | Dữ liệu, ảnh vệ tinh, MRV, sổ cái, app di động (`domains/carbon/`, `methodology/`, `connectors/`) |
| [`tamdoannguyen06-cmyk`](https://github.com/tamdoannguyen06-cmyk) | V3 | Web, bản đồ, dashboard (`domains/carbon/web/`, `domains/carbon/dashboard/`) |
