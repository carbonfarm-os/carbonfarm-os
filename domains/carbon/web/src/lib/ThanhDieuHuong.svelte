<!-- SPDX-FileCopyrightText: 2026 CarbonFarm OS contributors -->
<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- Thanh điều hướng dùng chung cho các trang công khai và miền mở rộng (Farm MRV | Green Campus | Kiểm chứng sổ cái). -->
<script lang="ts">
	import { batDauDangNhap, dangXuat } from './dang-nhap.ts';

	let {
		trang = 'farm',
		nguoiDungTen = null,
		vaiNhan = '',
		hrefKiemChung = '/kiem-chung',
		hienDangNhap = true
	}: {
		trang?: 'farm' | 'campus' | 'kiem-chung' | 'loi';
		nguoiDungTen?: string | null;
		vaiNhan?: string;
		hrefKiemChung?: string;
		hienDangNhap?: boolean;
	} = $props();
</script>

<header class="thanh-tren">
	<a class="thuong-hieu" href="/">
		<img class="logo-img" src="/nen/logo-transparent.png" alt="Logo CarbonFarm OS" width="34" height="34" />
		<div class="thuong-hieu-chu">
			<strong>CarbonFarm OS</strong>
			<span>DX-OS Open-Core</span>
		</div>
	</a>

	<nav class="bo-chuyen-mien" aria-label="Chuyển miền nền tảng">
		<a href="/" class:dang-o={trang === 'farm'}>
			<svg viewBox="0 0 20 20" width="15" height="15" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
				<path d="M10 17V9M10 9C10 5.5 7 3.5 3.5 3.5c0 3.5 2 6.5 6.5 5.5ZM10 11c0-3 2.5-5 6.5-5 0 3.5-2 6-6.5 5Z" stroke-linecap="round" stroke-linejoin="round" />
			</svg>
			<span>Farm MRV</span>
		</a>
		<a href="/campus" class:dang-o={trang === 'campus'}>
			<svg viewBox="0 0 20 20" width="15" height="15" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
				<path d="M2.5 7.5 10 4l7.5 3.5L10 11 2.5 7.5Z" stroke-linejoin="round" />
				<path d="M5.5 9.2v4.3c0 1.2 2 2.2 4.5 2.2s4.5-1 4.5-2.2V9.2" stroke-linecap="round" />
			</svg>
			<span>Green Campus</span>
		</a>
		<a href={hrefKiemChung} class:dang-o={trang === 'kiem-chung'}>
			<svg viewBox="0 0 20 20" width="15" height="15" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
				<path d="M10 2.5 16 5v4.8c0 3.8-2.6 6.6-6 7.7-3.4-1.1-6-3.9-6-7.7V5l6-2.5Z" stroke-linejoin="round" />
				<path d="m7.3 10.2 1.8 1.8 3.6-3.8" stroke-linecap="round" stroke-linejoin="round" />
			</svg>
			<span>Kiểm chứng<span class="an-nho"> sổ cái</span></span>
		</a>
	</nav>

	<div class="goc-phai">
		{#if nguoiDungTen}
			<div class="the-nguoi">
				<span class="avt">{nguoiDungTen.trim().charAt(0).toLocaleUpperCase('vi')}</span>
				<div class="ten-vai">
					<strong>{nguoiDungTen}</strong>
					{#if vaiNhan}<small>{vaiNhan}</small>{/if}
				</div>
			</div>
			<button type="button" class="nut-thoat" onclick={dangXuat}>Đăng xuất</button>
		{:else if hienDangNhap}
			<button type="button" class="nut nho" onclick={() => batDauDangNhap()}>Đăng nhập</button>
		{/if}
	</div>
</header>

<style>
	.thanh-tren {
		position: sticky;
		top: 0;
		z-index: 30;
		display: flex;
		flex-wrap: wrap;
		align-items: center;
		justify-content: space-between;
		gap: 12px 18px;
		min-height: 70px;
		padding: 10px 0;
		border-bottom: 1px solid var(--ke);
		background: rgb(246 249 247 / 0.88);
		backdrop-filter: blur(14px);
	}
	.thuong-hieu {
		display: inline-flex;
		align-items: center;
		gap: 10px;
		text-decoration: none;
		color: var(--muc);
	}
	.logo-img {
		display: block;
		width: 34px;
		height: 34px;
		object-fit: contain;
		filter: drop-shadow(0 2px 6px rgb(11 99 81 / 0.18));
	}
	.thuong-hieu-chu {
		display: flex;
		flex-direction: column;
		line-height: 1.1;
	}
	.thuong-hieu-chu strong {
		font: 700 1.1rem var(--serif);
		letter-spacing: -0.02em;
	}
	.thuong-hieu-chu span {
		font-size: 0.7rem;
		font-weight: 600;
		letter-spacing: 0.05em;
		text-transform: uppercase;
		color: var(--mo);
	}
	.bo-chuyen-mien {
		display: inline-flex;
		align-items: center;
		gap: 4px;
		padding: 4px;
		border-radius: 999px;
		border: 1px solid var(--ke);
		background: var(--nen-phu);
	}
	.bo-chuyen-mien a {
		display: inline-flex;
		align-items: center;
		gap: 6px;
		padding: 7px 14px;
		border-radius: 999px;
		font-size: 0.86rem;
		font-weight: 600;
		color: var(--mo);
		text-decoration: none;
		transition: background 0.16s var(--de), color 0.16s var(--de), box-shadow 0.16s var(--de);
	}
	.bo-chuyen-mien a:hover {
		color: var(--muc);
	}
	.bo-chuyen-mien a.dang-o {
		background: var(--tam);
		color: var(--teal-dam);
		box-shadow: 0 1px 3px rgb(10 31 25 / 0.1);
	}
	.goc-phai {
		display: inline-flex;
		align-items: center;
		gap: 10px;
	}
	.the-nguoi {
		display: inline-flex;
		align-items: center;
		gap: 8px;
		padding: 4px 10px 4px 5px;
		border-radius: 999px;
		border: 1px solid var(--ke);
		background: var(--tam);
	}
	.avt {
		display: grid;
		place-items: center;
		width: 28px;
		height: 28px;
		border-radius: 50%;
		background: linear-gradient(135deg, var(--teal), var(--teal-dam));
		color: #fff;
		font-size: 0.8rem;
		font-weight: 700;
	}
	.ten-vai {
		display: flex;
		flex-direction: column;
		line-height: 1.15;
	}
	.ten-vai strong {
		font-size: 0.82rem;
		color: var(--muc);
	}
	.ten-vai small {
		font-size: 0.7rem;
		color: var(--mo);
	}
	.nut-thoat {
		padding: 7px 12px;
		border-radius: 999px;
		border: 1px solid var(--ke);
		background: transparent;
		color: var(--mo);
		font: 600 0.82rem var(--sans);
		cursor: pointer;
	}
	.nut-thoat:hover {
		border-color: var(--teal-vien);
		color: var(--muc);
		background: var(--tam);
	}
	@media (max-width: 780px) {
		.bo-chuyen-mien {
			order: 3;
			width: 100%;
			justify-content: space-between;
		}
		.bo-chuyen-mien a {
			flex: 1;
			justify-content: center;
			padding: 7px 8px;
			font-size: 0.8rem;
			white-space: nowrap;
		}
	}
	@media (max-width: 460px) {
		.bo-chuyen-mien a {
			padding: 7px 6px;
			font-size: 0.75rem;
			gap: 4px;
		}
		.bo-chuyen-mien .an-nho {
			display: none;
		}
	}
</style>
