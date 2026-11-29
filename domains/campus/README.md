<!-- SPDX-FileCopyrightText: 2026 CarbonFarm OS contributors -->
<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# Miền Green Campus (`domains/campus`)

Miền nghiệp vụ mở rộng chứng minh khả năng tái sử dụng lõi DX-OS (`platform/`) cho nhiều cộng đồng xanh trên cùng một nền tảng mở (Keycloak SSO, APISIX Gateway, PostGraphile GraphQL, PostgreSQL RLS, Prefect Workflow).

- Dữ liệu nằm hoàn toàn trong schema `campus` (tách biệt với `carbon`, không trộn vào Farm MRV hay Scope 1/2).
- Bật GraphQL bằng cách thêm `campus` vào `GRAPHQL_SCHEMAS=nen_tang,carbon,campus` trong `.env`.
- Hệ số phát thải mặc định là fixture thử nghiệm (`la_fixture = true`, đơn vị `kgCO2e/km`), không phải chứng nhận hay tín chỉ carbon.
