<!-- SPDX-FileCopyrightText: 2026 CarbonFarm OS contributors -->
<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!--
	Miền Green Campus trên cùng lõi DX-OS (Keycloak SSO + APISIX + PostGraphile GraphQL + PostgreSQL RLS + Prefect).
	Dữ liệu nằm hoàn toàn trong schema `campus`, tách biệt với miền Farm MRV (`carbon`).
-->
<script lang="ts">
	import { onMount } from 'svelte';
	import { batDauDangNhap, dangXuat, nguoiDung, tokenHienTai } from '#lib/dang-nhap.ts';
	import { goiGraphql, LoiNghiepVu } from '#lib/graphql.ts';

	type VaiTro = {
		don_vi_id: string;
		ma_don_vi: string;
		ten_don_vi: string;
		ho_ten: string;
		vai_tro: 'thanh_vien' | 'nguoi_duyet';
	};
	type ChienDich = {
		rowId: string;
		ma: string;
		ten: string;
		moTa: string;
		tuNgay: string;
		denNgay: string;
		trangThai: string;
	};
	type HeSo = {
		rowId: string;
		ma: string;
		ten: string;
		heSoKgCo2eKm: string;
		donViDo: string;
		phienBan: string;
		nguon: string;
		laFixture: boolean;
	};
	type HoatDong = {
		rowId: string;
		chienDichId: string;
		nguoiGuiTen: string;
		ngayThucHien: string;
		phuongTienThucTe: string;
		phuongTienThayThe: string | null;
		quangDuongKm: string;
		nguonDuLieu: string;
		phienBanPhuongPhap: string;
		avoidedKg: string | null;
		trangThai: 'cho_duyet' | 'da_duyet' | 'tu_choi';
		lyDoTuChoi: string | null;
		flowRunId: string | null;
		workflowTrangThai: string;
		taoLuc: string;
		laCuaToi: boolean;
	};
	type TongHop = {
		ma_don_vi?: string;
		ten_don_vi?: string;
		so_hoat_dong_duyet: number;
		so_cho_duyet: number;
		so_tu_choi: number;
		so_co_uoc_tinh: number;
		so_thieu_baseline: number;
		tong_avoided_kg: number;
		tong_diem_xanh: number;
	};

	const TAI_KHOAN_CAMPUS = [
		{ ten: 'xavien-mau-1', nhan: 'Sinh viên Mẫu Một (Đơn vị A)', vai: 'Gửi hành động xanh, xem hộ chiếu xanh' },
		{ ten: 'canbo-htx-mau', nhan: 'Cán bộ duyệt Mẫu A (Đơn vị A)', vai: 'Duyệt / từ chối hoạt động của Đơn vị A' },
		{ ten: 'xavien-mau-2', nhan: 'Sinh viên Mẫu Hai (Đơn vị B)', vai: 'Đối chứng phân tách dữ liệu tenant B' },
		{ ten: 'canbo-htx-mau-2', nhan: 'Cán bộ duyệt Mẫu B (Đơn vị B)', vai: 'Duyệt / từ chối hoạt động của Đơn vị B' }
	] as const;

	const TRUY_VAN_CAMPUS = `{
		campusVaiTroCuaToi
		campusTongHopDonVi
		campusHoChieuCuaToi
		allCampusChienDiches { nodes { rowId ma ten moTa tuNgay denNgay trangThai } }
		allCampusHeSoPhatThais { nodes { rowId ma ten heSoKgCo2eKm donViDo phienBan nguon laFixture } }
		allCampusHoatDongs {
			nodes {
				rowId chienDichId nguoiGuiTen ngayThucHien phuongTienThucTe phuongTienThayThe
				quangDuongKm nguonDuLieu phienBanPhuongPhap avoidedKg trangThai lyDoTuChoi
				flowRunId workflowTrangThai taoLuc laCuaToi
			}
		}
	}`;

	const GUI_HOAT_DONG = `mutation(
		$cd: UUID, $ngay: Date, $thucTe: String, $thayThe: String, $km: BigFloat, $khoa: String
	) {
		campusGuiHoatDong(input: {
			chienDichId: $cd
			ngayThucHien: $ngay
			phuongTienThucTe: $thucTe
			phuongTienThayThe: $thayThe
			quangDuongKm: $km
			khoaTrung: $khoa
		}) { result }
	}`;

	const DUYET_HOAT_DONG = `mutation($id: UUID, $chapNhan: Boolean, $lyDo: String, $khoa: String) {
		campusDuyetHoatDongFn(input: {
			hoatDongId: $id
			chapNhan: $chapNhan
			lyDo: $lyDo
			khoaTrung: $khoa
		}) { result }
	}`;

	const token = tokenHienTai();
	const nd = token ? nguoiDung(token) : null;
	const homNay = new Date().toISOString().slice(0, 10);

	let dangTai = $state(false);
	let loiTai = $state('');
	let tab = $state<'gui' | 'ho-chieu' | 'duyet'>('gui');

	let vaiTro = $state<VaiTro | null>(null);
	let tongHop = $state<TongHop | null>(null);
	let hoChieu = $state<TongHop | null>(null);
	let chienDich = $state<ChienDich[]>([]);
	let heSo = $state<HeSo[]>([]);
	let hoatDong = $state<HoatDong[]>([]);

	let form = $state({
		chienDichId: '',
		ngayThucHien: homNay,
		phuongTienThucTe: 'xe_dap',
		phuongTienThayThe: 'xe_may',
		quangDuongKm: '5'
	});
	let khoaGui = $state(taoKhoa());
	let dangGui = $state(false);
	let loiGui = $state('');
	let thanhCongGui = $state('');

	let lyDoMap = $state<Record<string, string>>({});
	let dangDuyetId = $state<string | null>(null);
	let loiDuyet = $state('');
	let thanhCongDuyet = $state('');

	function taoKhoa() {
		return typeof crypto !== 'undefined' && 'randomUUID' in crypto
			? crypto.randomUUID()
			: `k-${Date.now()}-${Math.random().toString(16).slice(2)}`;
	}

	const hsMap = $derived(Object.fromEntries(heSo.map((h) => [h.ma, h])));
	const cdMap = $derived(Object.fromEntries(chienDich.map((c) => [c.rowId, c])));
	const uocTinh = $derived.by(() => {
		const km = Number(form.quangDuongKm);
		const thuc = hsMap[form.phuongTienThucTe];
		if (!thuc || !Number.isFinite(km) || km <= 0) return { hopLe: false, giaTri: null as number | null, lyDo: 'Nhập quãng đường hợp lệ (> 0 km).' };
		if (!form.phuongTienThayThe) return { hopLe: true, giaTri: null as number | null, lyDo: 'Chưa đủ điều kiện ước tính (thiếu phương tiện thay thế / baseline).' };
		const tt = hsMap[form.phuongTienThayThe];
		if (!tt) return { hopLe: false, giaTri: null as number | null, lyDo: 'Chọn phương tiện thay thế hợp lệ.' };
		const val = km * (Number(tt.heSoKgCo2eKm) - Number(thuc.heSoKgCo2eKm));
		return { hopLe: true, giaTri: Math.round(val * 10000) / 10000, lyDo: '' };
	});

	const dsChoDuyet = $derived(hoatDong.filter((h) => h.trangThai === 'cho_duyet'));
	const dsSapXep = $derived([...hoatDong].sort((a, b) => b.taoLuc.localeCompare(a.taoLuc)));

	function dinhDangSo(v: number | string | null | undefined, n = 2) {
		if (v === null || v === undefined || v === '') return '–';
		const num = Number(v);
		if (!Number.isFinite(num)) return '–';
		const dau = num > 0 ? '+' : '';
		return `${dau}${num.toLocaleString('vi-VN', { minimumFractionDigits: n, maximumFractionDigits: n })}`;
	}

	function nhanTrangThai(t: HoatDong['trangThai']) {
		if (t === 'da_duyet') return 'Đã duyệt';
		if (t === 'tu_choi') return 'Từ chối';
		return 'Chờ duyệt';
	}

	async function taiDuLieu() {
		if (!token) return;
		dangTai = true;
		loiTai = '';
		try {
			const d = await goiGraphql<{
				campusVaiTroCuaToi: VaiTro | null;
				campusTongHopDonVi: TongHop | null;
				campusHoChieuCuaToi: TongHop | null;
				allCampusChienDiches: { nodes: ChienDich[] };
				allCampusHeSoPhatThais: { nodes: HeSo[] };
				allCampusHoatDongs: { nodes: HoatDong[] };
			}>(token, TRUY_VAN_CAMPUS);
			vaiTro = d.campusVaiTroCuaToi;
			tongHop = d.campusTongHopDonVi;
			hoChieu = d.campusHoChieuCuaToi;
			chienDich = d.allCampusChienDiches?.nodes ?? [];
			heSo = d.allCampusHeSoPhatThais?.nodes ?? [];
			hoatDong = d.allCampusHoatDongs?.nodes ?? [];
			if (!form.chienDichId) {
				const mo = chienDich.find((c) => c.trangThai === 'dang_mo');
				if (mo) form.chienDichId = mo.rowId;
			}
		} catch (e) {
			loiTai = e instanceof Error ? e.message : 'Không tải được dữ liệu Green Campus.';
		} finally {
			dangTai = false;
		}
	}

	async function guiHoatDong(e: SubmitEvent) {
		e.preventDefault();
		if (!token) return;
		loiGui = '';
		thanhCongGui = '';
		const km = Number(form.quangDuongKm);
		if (!form.chienDichId) {
			loiGui = 'Vui lòng chọn chiến dịch.';
			return;
		}
		if (!Number.isFinite(km) || km <= 0 || km > 500) {
			loiGui = 'Quãng đường phải lớn hơn 0 và không vượt 500 km.';
			return;
		}
		dangGui = true;
		try {
			const res = await goiGraphql<{ campusGuiHoatDong: { result: string } }>(token, GUI_HOAT_DONG, {
				cd: form.chienDichId,
				ngay: form.ngayThucHien,
				thucTe: form.phuongTienThucTe,
				thayThe: form.phuongTienThayThe || null,
				km,
				khoa: khoaGui
			});
			thanhCongGui = `Đã gửi hoạt động (${res.campusGuiHoatDong.result.slice(0, 8)}…) ở trạng thái Chờ duyệt.`;
			khoaGui = taoKhoa();
			await taiDuLieu();
		} catch (err) {
			loiGui = err instanceof LoiNghiepVu ? `${err.message} (${err.ma})` : err instanceof Error ? err.message : 'Gửi thất bại.';
		} finally {
			dangGui = false;
		}
	}

	async function xuLyDuyet(id: string, chapNhan: boolean) {
		if (!token) return;
		loiDuyet = '';
		thanhCongDuyet = '';
		const lyDo = (lyDoMap[id] ?? '').trim();
		if (!chapNhan && !lyDo) {
			loiDuyet = 'Vui lòng nhập lý do trước khi từ chối.';
			return;
		}
		dangDuyetId = id;
		try {
			await goiGraphql(token, DUYET_HOAT_DONG, {
				id,
				chapNhan,
				lyDo: lyDo || null,
				khoa: taoKhoa()
			});
			thanhCongDuyet = chapNhan ? 'Đã duyệt hoạt động và cộng +10 điểm xanh.' : 'Đã từ chối hoạt động kèm lý do.';
			await taiDuLieu();
		} catch (err) {
			loiDuyet = err instanceof LoiNghiepVu ? `${err.message} (${err.ma})` : err instanceof Error ? err.message : 'Không xử lý được.';
		} finally {
			dangDuyetId = null;
		}
	}

	onMount(() => {
		if (token) void taiDuLieu();
	});
</script>

<svelte:head>
	<title>Green Campus · CarbonFarm OS</title>
</svelte:head>

<div class="trang">
	<header class="dau">
		<a class="ten" href="/">
			<img src="/nen/logo-transparent.png" alt="Logo CarbonFarm OS" width="32" height="32" />
			<span>CarbonFarm OS</span>
			<span class="nhan-mien">Green Campus</span>
		</a>
		<nav class="dieu-huong">
			<a href="/">Farm MRV</a>
			<a href="/kiem-chung">Kiểm chứng sổ cái</a>
			{#if nd}
				<span class="nguoi-dung">{nd.ten}</span>
				<button class="nut-chu" onclick={dangXuat}>Đăng xuất</button>
			{:else}
				<button class="nut" onclick={() => batDauDangNhap()}>Đăng nhập</button>
			{/if}
		</nav>
	</header>

	<main class="noi-dung">
		<section class="banner">
			<div>
				<p class="eyebrow">Một lõi mở · Nhiều cộng đồng xanh</p>
				<h1>Green Campus — Hộ chiếu hành động xanh</h1>
				<p class="mo-ta">
					Miền mở rộng chạy trên cùng hạ tầng DX-OS (Keycloak SSO, APISIX, PostGraphile GraphQL, PostgreSQL RLS, Prefect).
					Dữ liệu nằm hoàn toàn trong schema <code>campus</code>, <strong>tách biệt với Farm MRV và không quy đổi tín chỉ hay khấu trừ Scope 1/2</strong>.
				</p>
			</div>
			{#if vaiTro}
				<div class="the-don-vi">
					<span class="nhan-nho">Đơn vị của bạn (xác thực server-side)</span>
					<strong>{vaiTro.ten_don_vi}</strong>
					<div class="dong-tag">
						<span class="tag">{vaiTro.ma_don_vi}</span>
						<span class="tag vai">{vaiTro.vai_tro === 'nguoi_duyet' ? 'Người duyệt' : 'Thành viên'}</span>
					</div>
				</div>
			{/if}
		</section>

		{#if !token}
			<section class="khoi-dang-nhap">
				<h2>Đăng nhập để trải nghiệm Green Campus (dữ liệu mẫu)</h2>
				<p>
					Chọn một tài khoản mẫu quyền thấp bên dưới để kiểm chứng luồng gửi hành động, duyệt bởi người khác và phân tách dữ liệu Đơn vị A / Đơn vị B:
				</p>
				<div class="luoi-tk">
					{#each TAI_KHOAN_CAMPUS as tk}
						<div class="the-tk">
							<strong>{tk.nhan}</strong>
							<code>{tk.ten}</code>
							<p>{tk.vai}</p>
							<button class="nut nho" onclick={() => batDauDangNhap(tk.ten)}>Đăng nhập tài khoản này</button>
						</div>
					{/each}
				</div>
			</section>
		{:else if dangTai && !vaiTro}
			<p class="thong-bao" role="status">Đang tải dữ liệu Green Campus từ GraphQL…</p>
		{:else if loiTai}
			<div class="canh-bao-loi" role="alert">
				<strong>Không tải được dữ liệu:</strong> {loiTai}
				<button class="nut nhat nho" onclick={taiDuLieu}>Thử lại</button>
			</div>
		{:else if !vaiTro}
			<div class="canh-bao-loi" role="alert">
				Tài khoản hiện tại chưa được gắn vào đơn vị Green Campus nào (kiểm tra membership trong <code>campus.thanh_vien</code>).
			</div>
		{:else}
			<div class="thanh-tab" role="tablist" aria-label="Chức năng Green Campus">
				<button role="tab" aria-selected={tab === 'gui'} class:chon={tab === 'gui'} onclick={() => (tab = 'gui')}>
					Ghi nhận hành động
				</button>
				<button role="tab" aria-selected={tab === 'ho-chieu'} class:chon={tab === 'ho-chieu'} onclick={() => (tab = 'ho-chieu')}>
					Hộ chiếu & Tổng hợp đơn vị
				</button>
				{#if vaiTro.vai_tro === 'nguoi_duyet'}
					<button role="tab" aria-selected={tab === 'duyet'} class:chon={tab === 'duyet'} onclick={() => (tab = 'duyet')}>
						Phê duyệt ({dsChoDuyet.length})
					</button>
				{/if}
				<button class="nut-lam-moi" onclick={taiDuLieu} disabled={dangTai}>
					{dangTai ? 'Đang tải…' : 'Làm mới'}
				</button>
			</div>

			{#if tab === 'gui'}
				<section class="khoi-hai-cot">
					<form class="the-form" onsubmit={guiHoatDong}>
						<h2>Ghi nhận hành trình xanh</h2>
						<label>
							<span>Chiến dịch đơn vị</span>
							<select bind:value={form.chienDichId} required>
								{#each chienDich.filter((c) => c.trangThai === 'dang_mo') as c}
									<option value={c.rowId}>{c.ten} ({c.ma})</option>
								{/each}
							</select>
						</label>

						<div class="hang-2">
							<label>
								<span>Ngày thực hiện</span>
								<input type="date" bind:value={form.ngayThucHien} max={homNay} required />
							</label>
							<label>
								<span>Quãng đường (km)</span>
								<input type="number" step="0.1" min="0.1" max="500" bind:value={form.quangDuongKm} required />
							</label>
						</div>

						<div class="hang-2">
							<label>
								<span>Phương tiện thực tế</span>
								<select bind:value={form.phuongTienThucTe}>
									{#each heSo as h}
										<option value={h.ma}>{h.ten} ({Number(h.heSoKgCo2eKm).toFixed(2)} {h.donViDo})</option>
									{/each}
								</select>
							</label>
							<label>
								<span>Phương tiện thay thế (baseline)</span>
								<select bind:value={form.phuongTienThayThe}>
									<option value="">— Không có baseline (chưa đủ điều kiện ước tính) —</option>
									{#each heSo as h}
										<option value={h.ma}>{h.ten} ({Number(h.heSoKgCo2eKm).toFixed(2)} {h.donViDo})</option>
									{/each}
								</select>
							</label>
						</div>

						<div class="hop-uoc-tinh" class:am={uocTinh.giaTri !== null && uocTinh.giaTri < 0}>
							<span class="nhan-nho">Ước tính trước khi gửi (hệ số fixture kgCO2e/km)</span>
							{#if uocTinh.giaTri !== null}
								<strong>{dinhDangSo(uocTinh.giaTri, 2)} kgCO₂e</strong>
								{#if uocTinh.giaTri < 0}
									<small>Lưu ý: phương tiện thực tế có hệ số cao hơn baseline — hệ thống giữ nguyên giá trị âm, không cắt về 0.</small>
								{/if}
							{:else}
								<p>{uocTinh.lyDo}</p>
							{/if}
						</div>

						{#if loiGui}<p class="loi-form" role="alert">{loiGui}</p>{/if}
						{#if thanhCongGui}<p class="ok-form" role="status">{thanhCongGui}</p>{/if}

						<div class="hang-nut">
							<button class="nut" type="submit" disabled={dangGui}>
								{dangGui ? 'Đang gửi…' : 'Gửi hoạt động chờ duyệt'}
							</button>
							<span class="ghi-chu-nho">Khóa chống trùng: <code>{khoaGui.slice(0, 8)}…</code></span>
						</div>
					</form>

					<aside class="the-huong-dan">
						<h3>Quy tắc tính & kiểm soát</h3>
						<ul>
							<li>Công thức server-side: <code>avoided_kg = km × (baseline − actual)</code> tính bằng số thập phân chính xác (<code>numeric</code>).</li>
							<li>Hoạt động ở trạng thái <b>Chờ duyệt</b> hoặc <b>Từ chối</b> chưa đóng góp vào tổng đơn vị và chưa cộng điểm xanh.</li>
							<li>Người duyệt phải thuộc cùng đơn vị và khác người gửi (chặn tự duyệt ở máy chủ).</li>
							<li><b>Điểm xanh:</b> +10 điểm cho mỗi hoạt động hợp lệ đã duyệt — độc lập hoàn toàn với <code>kgCO₂e</code>, không quy đổi tiền hay tín chỉ.</li>
							<li>Không thu GPS thô, ảnh hay dữ liệu cá nhân không cần thiết.</li>
						</ul>
					</aside>
				</section>
			{/if}

			{#if tab === 'ho-chieu'}
				<section class="luoi-chi-so">
					<div class="the-so">
						<span>Hộ chiếu của tôi · Đã duyệt</span>
						<strong>{hoChieu?.so_hoat_dong_duyet ?? 0} hoạt động</strong>
						<small>Chờ duyệt: {hoChieu?.so_cho_duyet ?? 0} · Từ chối: {hoChieu?.so_tu_choi ?? 0}</small>
					</div>
					<div class="the-so">
						<span>Hộ chiếu của tôi · Điểm xanh</span>
						<strong>{hoChieu?.tong_diem_xanh ?? 0} điểm</strong>
						<small>Độc lập với kgCO₂e (10đ/hoạt động đã duyệt)</small>
					</div>
					<div class="the-so">
						<span>Tổng đơn vị ({tongHop?.ma_don_vi ?? ''}) · Đã duyệt</span>
						<strong>{dinhDangSo(tongHop?.tong_avoided_kg, 2)} kgCO₂e</strong>
						<small>{tongHop?.so_hoat_dong_duyet ?? 0} hồ sơ duyệt · Thiếu baseline: {tongHop?.so_thieu_baseline ?? 0}</small>
					</div>
					<div class="the-so">
						<span>Tổng đơn vị · Điểm xanh</span>
						<strong>{tongHop?.tong_diem_xanh ?? 0} điểm</strong>
						<small>Tách biệt hoàn toàn với Farm MRV & Scope 1/2</small>
					</div>
				</section>

				<section class="the-bang">
					<h2>Nhật ký hoạt động của đơn vị ({dsSapXep.length})</h2>
					{#if dsSapXep.length === 0}
						<p class="trong">Chưa có hoạt động xanh nào trong đơn vị này.</p>
					{:else}
						<div class="cuon-bang">
							<table>
								<thead>
									<tr>
										<th>Ngày</th>
										<th>Người gửi</th>
										<th>Chiến dịch</th>
										<th>Hành trình</th>
										<th>Ước tính CO₂e</th>
										<th>Trạng thái</th>
										<th>Prefect run</th>
									</tr>
								</thead>
								<tbody>
									{#each dsSapXep as h}
										<tr>
											<td>{h.ngayThucHien}</td>
											<td>{h.nguoiGuiTen} {#if h.laCuaToi}<span class="tag-nho">Bạn</span>{/if}</td>
											<td>{cdMap[h.chienDichId]?.ma ?? '–'}</td>
											<td>
												{hsMap[h.phuongTienThucTe]?.ten ?? h.phuongTienThucTe}
												{#if h.phuongTienThayThe}
													<small>thay {hsMap[h.phuongTienThayThe]?.ten ?? h.phuongTienThayThe}</small>
												{:else}
													<small>không có baseline</small>
												{/if}
												· <b>{Number(h.quangDuongKm).toFixed(1)} km</b>
											</td>
											<td>
												{#if h.avoidedKg === null}
													<span class="thieu-base">Chưa đủ ĐK ước tính</span>
												{:else}
													<strong class:so-am={Number(h.avoidedKg) < 0}>{dinhDangSo(h.avoidedKg, 2)} kg</strong>
												{/if}
											</td>
											<td>
												<span class="tt tt-{h.trangThai}">{nhanTrangThai(h.trangThai)}</span>
												{#if h.lyDoTuChoi}<small class="ly-do">{h.lyDoTuChoi}</small>{/if}
											</td>
											<td>
												{#if h.flowRunId}
													<code>{h.flowRunId.slice(0, 8)}</code>
													<small>{h.workflowTrangThai}</small>
												{:else}
													<small>{h.workflowTrangThai}</small>
												{/if}
											</td>
										</tr>
									{/each}
								</tbody>
							</table>
						</div>
					{/if}
				</section>
			{/if}

			{#if tab === 'duyet' && vaiTro.vai_tro === 'nguoi_duyet'}
				<section class="the-bang">
					<h2>Hàng chờ phê duyệt ({dsChoDuyet.length})</h2>
					{#if loiDuyet}<p class="loi-form" role="alert">{loiDuyet}</p>{/if}
					{#if thanhCongDuyet}<p class="ok-form" role="status">{thanhCongDuyet}</p>{/if}
					{#if dsChoDuyet.length === 0}
						<p class="trong">Không có hoạt động nào đang chờ duyệt trong đơn vị của bạn.</p>
					{:else}
						<div class="ds-duyet">
							{#each dsChoDuyet as h}
								<article class="muc-duyet">
									<div>
										<strong>{h.nguoiGuiTen}</strong> · <span>{h.ngayThucHien}</span>
										<p>
											{hsMap[h.phuongTienThucTe]?.ten ?? h.phuongTienThucTe}
											({Number(h.quangDuongKm).toFixed(1)} km)
											{#if h.phuongTienThayThe}
												thay cho {hsMap[h.phuongTienThayThe]?.ten ?? h.phuongTienThayThe}
												→ <b>{dinhDangSo(h.avoidedKg, 2)} kgCO₂e</b>
											{:else}
												→ <em>Thiếu baseline (chưa đủ điều kiện ước tính)</em>
											{/if}
										</p>
									</div>
									{#if h.laCuaToi}
										<p class="tu-duyet">Hoạt động do chính bạn gửi — không thể tự duyệt (chặn cả server-side).</p>
									{:else}
										<div class="hanh-dong-duyet">
											<input
												type="text"
												placeholder="Lý do (bắt buộc nếu từ chối)…"
												value={lyDoMap[h.rowId] ?? ''}
												oninput={(e) => (lyDoMap[h.rowId] = (e.currentTarget as HTMLInputElement).value)}
											/>
											<button
												class="nut nho"
												disabled={dangDuyetId === h.rowId}
												onclick={() => xuLyDuyet(h.rowId, true)}
											>
												{dangDuyetId === h.rowId ? 'Đang xử lý…' : 'Duyệt (+10đ)'}
											</button>
											<button
												class="nut-do nho"
												disabled={dangDuyetId === h.rowId}
												onclick={() => xuLyDuyet(h.rowId, false)}
											>
												Từ chối
											</button>
										</div>
									{/if}
								</article>
							{/each}
						</div>
					{/if}
				</section>
			{/if}
		{/if}
	</main>
</div>

<style>
	.trang { max-width: 1120px; margin: 0 auto; padding: 0 20px 64px; color: #16241f; }
	.dau { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: center; gap: 12px; padding: 14px 0; border-bottom: 1px solid #d7e2dd; }
	.ten { display: inline-flex; align-items: center; gap: 10px; font: 700 1.15rem 'Source Serif 4', Georgia, serif; color: #0f2620; text-decoration: none; }
	.nhan-mien { font: 600 0.78rem 'Inter', sans-serif; padding: 3px 10px; border-radius: 999px; background: #e1f4ee; color: #0b5d4c; }
	.dieu-huong { display: flex; flex-wrap: wrap; align-items: center; gap: 14px; font-size: 0.92rem; }
	.dieu-huong a { color: #2b4940; text-decoration: none; font-weight: 500; }
	.dieu-huong a:hover { color: #0b5d4c; }
	.nguoi-dung { font-weight: 600; color: #0b5d4c; }
	.nut-chu { background: none; border: none; color: #475569; cursor: pointer; font: inherit; }
	.banner { display: flex; flex-wrap: wrap; justify-content: space-between; gap: 20px; padding: 24px 0 20px; border-bottom: 1px solid #e2ebe7; }
	.banner > div:first-child { flex: 1 1 520px; }
	.eyebrow { margin: 0 0 6px; font-size: 0.8rem; font-weight: 700; text-transform: uppercase; letter-spacing: 0.06em; color: #0b5d4c; }
	h1 { margin: 0 0 8px; font: 700 clamp(1.45rem, 2.6vw, 2rem) 'Source Serif 4', Georgia, serif; }
	.mo-ta { margin: 0; color: #3d544c; line-height: 1.55; max-width: 68ch; }
	.the-don-vi { flex: 0 1 300px; padding: 14px 16px; border: 1px solid #cfe3db; border-radius: 12px; background: #f2faf7; display: flex; flex-direction: column; gap: 6px; }
	.nhan-nho { font-size: 0.76rem; color: #4b655c; font-weight: 600; }
	.dong-tag { display: flex; gap: 6px; flex-wrap: wrap; }
	.tag { font-size: 0.76rem; padding: 2px 8px; border-radius: 999px; background: #fff; border: 1px solid #bfd7ce; font-weight: 600; }
	.tag.vai { background: #0b5d4c; color: #fff; border-color: #0b5d4c; }
	.khoi-dang-nhap { margin-top: 24px; padding: 20px; border: 1px solid #d7e2dd; border-radius: 14px; background: #fff; }
	.luoi-tk { display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); gap: 14px; margin-top: 14px; }
	.the-tk { padding: 14px; border: 1px solid #dce6e2; border-radius: 10px; display: flex; flex-direction: column; gap: 6px; background: #fafcfb; }
	.the-tk p { margin: 0; font-size: 0.86rem; color: #486158; flex: 1; }
	.thanh-tab { display: flex; flex-wrap: wrap; gap: 8px; margin: 20px 0 16px; align-items: center; }
	.thanh-tab button[role='tab'] { padding: 9px 16px; border-radius: 999px; border: 1px solid #cbd9d3; background: #fff; color: #243b34; font-weight: 600; cursor: pointer; }
	.thanh-tab button[role='tab'].chon { background: #0b5d4c; color: #fff; border-color: #0b5d4c; }
	.nut-lam-moi { margin-left: auto; padding: 8px 12px; border-radius: 8px; border: 1px solid #cbd9d3; background: #fff; cursor: pointer; }
	.khoi-hai-cot { display: grid; grid-template-columns: minmax(0, 1.35fr) minmax(260px, 0.85fr); gap: 20px; align-items: start; }
	@media (max-width: 820px) { .khoi-hai-cot { grid-template-columns: 1fr; } }
	.the-form, .the-huong-dan, .the-bang { padding: 20px; border: 1px solid #d7e2dd; border-radius: 14px; background: #fff; }
	.the-form { display: flex; flex-direction: column; gap: 14px; }
	.the-form h2, .the-bang h2 { margin: 0 0 6px; font-size: 1.15rem; }
	.the-form label { display: flex; flex-direction: column; gap: 5px; font-size: 0.9rem; font-weight: 600; color: #263e36; }
	.the-form input, .the-form select { padding: 9px 11px; border: 1px solid #c2d4cd; border-radius: 8px; font: inherit; background: #fff; }
	.hang-2 { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; }
	@media (max-width: 560px) { .hang-2 { grid-template-columns: 1fr; } }
	.hop-uoc-tinh { padding: 12px 14px; border-radius: 10px; background: #f2faf7; border: 1px dashed #77b8a6; display: flex; flex-direction: column; gap: 4px; }
	.hop-uoc-tinh.am { background: #fef7f2; border-color: #e09a6c; }
	.hop-uoc-tinh strong { font-size: 1.3rem; color: #0b5d4c; }
	.hop-uoc-tinh.am strong { color: #b45309; }
	.hop-uoc-tinh p, .hop-uoc-tinh small { margin: 0; font-size: 0.85rem; color: #475569; }
	.hang-nut { display: flex; flex-wrap: wrap; align-items: center; gap: 12px; }
	.ghi-chu-nho { font-size: 0.8rem; color: #64748b; }
	.nut { padding: 10px 18px; border: none; border-radius: 8px; background: #0b5d4c; color: #fff; font-weight: 600; cursor: pointer; }
	.nut.nho, .nut-do.nho { padding: 7px 12px; font-size: 0.86rem; }
	.nut.nhat { background: #e8f3ef; color: #0b5d4c; }
	.nut:disabled { opacity: 0.6; cursor: not-allowed; }
	.nut-do { padding: 10px 16px; border: 1px solid #dc2626; border-radius: 8px; background: #fff; color: #b91c1c; font-weight: 600; cursor: pointer; }
	.the-huong-dan h3 { margin: 0 0 10px; font-size: 1rem; }
	.the-huong-dan ul { margin: 0; padding-left: 18px; display: flex; flex-direction: column; gap: 8px; font-size: 0.88rem; color: #3d544c; line-height: 1.5; }
	.luoi-chi-so { display: grid; grid-template-columns: repeat(auto-fit, minmax(210px, 1fr)); gap: 14px; margin-bottom: 18px; }
	.the-so { padding: 16px; border: 1px solid #d7e2dd; border-radius: 12px; background: #fff; display: flex; flex-direction: column; gap: 4px; }
	.the-so span { font-size: 0.82rem; color: #4b655c; font-weight: 600; }
	.the-so strong { font-size: 1.35rem; color: #0b5d4c; }
	.the-so small { font-size: 0.78rem; color: #64748b; }
	.cuon-bang { overflow-x: auto; }
	table { width: 100%; border-collapse: collapse; font-size: 0.88rem; }
	th, td { padding: 10px 8px; border-bottom: 1px solid #e7efec; text-align: left; vertical-align: top; }
	th { font-size: 0.78rem; text-transform: uppercase; letter-spacing: 0.04em; color: #526d63; }
	td small { display: block; color: #64748b; font-size: 0.78rem; }
	.tag-nho { font-size: 0.7rem; padding: 1px 6px; border-radius: 999px; background: #e1f4ee; color: #0b5d4c; margin-left: 4px; }
	.thieu-base { font-size: 0.8rem; color: #92400e; background: #fef3c7; padding: 2px 7px; border-radius: 6px; }
	.so-am { color: #b45309; }
	.tt { display: inline-block; padding: 2px 8px; border-radius: 999px; font-size: 0.78rem; font-weight: 600; }
	.tt-da_duyet { background: #dcfce7; color: #166534; }
	.tt-cho_duyet { background: #fef3c7; color: #92400e; }
	.tt-tu_choi { background: #fee2e2; color: #991b1b; }
	.ds-duyet { display: flex; flex-direction: column; gap: 12px; }
	.muc-duyet { padding: 14px; border: 1px solid #dce6e2; border-radius: 10px; display: flex; flex-direction: column; gap: 10px; }
	.muc-duyet p { margin: 4px 0 0; font-size: 0.9rem; }
	.hanh-dong-duyet { display: flex; flex-wrap: wrap; gap: 8px; align-items: center; }
	.hanh-dong-duyet input { flex: 1 1 220px; padding: 7px 10px; border: 1px solid #c2d4cd; border-radius: 8px; font: inherit; }
	.tu-duyet { margin: 0; font-size: 0.85rem; color: #92400e; }
	.loi-form, .canh-bao-loi { margin: 8px 0; padding: 10px 12px; border-radius: 8px; background: #fef2f2; color: #991b1b; border: 1px solid #fecaca; font-size: 0.9rem; }
	.ok-form { margin: 8px 0; padding: 10px 12px; border-radius: 8px; background: #ecfdf5; color: #065f46; border: 1px solid #a7f3d0; font-size: 0.9rem; }
	.thong-bao, .trong { color: #4b655c; margin: 16px 0; }
</style>
