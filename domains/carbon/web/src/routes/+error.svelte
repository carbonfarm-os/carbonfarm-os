<!-- SPDX-FileCopyrightText: 2026 CarbonFarm OS contributors -->
<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<script lang="ts">
	import { page } from '$app/state';
	import ThanhDieuHuong from '#lib/ThanhDieuHuong.svelte';
</script>

<svelte:head>
	<title>{page.status} · CarbonFarm OS</title>
</svelte:head>

<div class="trang-loi">
	<ThanhDieuHuong trang="farm" />
	<main class="khung-loi">
		<span class="ma-loi">{page.status}</span>
		<h1>{page.status === 404 ? 'Không tìm thấy trang này.' : 'Đã xảy ra sự cố tạm thời.'}</h1>
		<p>
			{#if page.status === 404}
				Đường dẫn bạn truy cập không tồn tại hoặc đã được di chuyển. Chọn một miền bên dưới để tiếp tục.
			{:else}
				Hệ thống chưa thể hiển thị trang lúc này. Vui lòng thử tải lại sau ít phút.
			{/if}
		</p>
		<div class="nut-loi">
			<a class="nut" href="/">← Về trang chủ Farm MRV</a>
			<a class="nut nhat" href="/campus">Mở Green Campus</a>
			<a class="nut nhat" href="/kiem-chung">Kiểm chứng sổ cái</a>
		</div>
	</main>
</div>

<style>
	.trang-loi { max-width: 1200px; margin: 0 auto; padding: 0 var(--le) 72px; }
	.khung-loi {
		max-width: 560px;
		margin: 72px auto 0;
		padding: 36px 28px;
		text-align: center;
		border-radius: var(--bo-the);
		border: 1px solid var(--ke);
		background: var(--tam);
		box-shadow: var(--bong-the);
		display: flex;
		flex-direction: column;
		align-items: center;
		gap: 12px;
	}
	.ma-loi {
		font: 700 2.5rem var(--mono);
		color: var(--teal);
		background: var(--teal-nhat);
		padding: 4px 18px;
		border-radius: 999px;
	}
	h1 { margin: 4px 0 0; font-size: 1.55rem; }
	p { margin: 0; color: var(--mo); max-width: 44ch; }
	.nut-loi { display: flex; flex-wrap: wrap; justify-content: center; gap: 10px; margin-top: 10px; }
</style>
