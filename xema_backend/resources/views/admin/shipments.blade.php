@extends('admin.layouts.app')

@section('title', 'Ekspedisi & Maps')
@section('page_title', 'Ekspedisi &amp; Lokasi Google Maps')
@section('page_subtitle', 'Monitoring pengiriman kartu fisik &amp; logam mulia beserta koordinat GPS')

@section('content')
<div class="panel-card">
    <div class="panel-header">
        <div>
            <h6 class="fw-bold mb-0"><i class="bi bi-truck-front-fill me-2" style="color: #7B1FA2;"></i>Daftar Pengiriman (Shipments)</h6>
            <small class="text-muted">Menampilkan data kurir ekspedisi &amp; titik koordinat dari tabel <code>shipments</code></small>
        </div>
        <span class="badge badge-xema rounded-pill px-3 py-2">Integrasi Maps &amp; Ekspedisi</span>
    </div>

    <div class="table-responsive">
        <table class="table table-hover align-middle mb-0">
            <thead>
                <tr>
                    <th>Resi &amp; Kurir</th>
                    <th>Pemesan</th>
                    <th>Item &amp; Berat</th>
                    <th>Rute Pengiriman</th>
                    <th class="text-end">Ongkir &amp; ETD</th>
                    <th class="text-center">Google Maps</th>
                    <th class="text-center">Status</th>
                </tr>
            </thead>
            <tbody class="small">
                @forelse ($shipments as $s)
                    <tr>
                        <td>
                            <div class="mono-num fw-bold text-primary">{{ $s->tracking_number }}</div>
                            <span class="badge bg-dark-subtle text-dark mt-1">{{ strtoupper($s->courier) }} &bull; {{ $s->service }}</span>
                        </td>
                        <td class="fw-medium">{{ $s->user?->name ?? '-' }}</td>
                        <td>
                            <div class="fw-semibold text-dark">{{ $s->item_name }}</div>
                            <div class="text-muted mono-num" style="font-size: 0.74rem;">{{ $s->weight_gram }} gram</div>
                        </td>
                        <td>
                            <div class="fw-semibold">{{ $s->origin_city }} <i class="bi bi-arrow-right mx-1 text-muted"></i> {{ $s->destination_city }}</div>
                            <div class="text-muted" style="font-size: 0.76rem; max-width: 240px;">{{ $s->destination_address }}</div>
                        </td>
                        <td class="text-end mono-num">
                            <div class="fw-bold">Rp {{ number_format($s->shipping_cost, 0, ',', '.') }}</div>
                            <div class="text-muted" style="font-size: 0.74rem;">Estimasi: {{ $s->etd ?? '-' }}</div>
                        </td>
                        <td class="text-center">
                            @if ($s->latitude && $s->longitude)
                                <a href="https://maps.google.com/?q={{ $s->latitude }},{{ $s->longitude }}" target="_blank" class="btn btn-sm btn-outline-danger rounded-pill px-3">
                                    <i class="bi bi-geo-alt-fill me-1"></i> Lihat Peta
                                </a>
                                <div class="text-muted mono-num mt-1" style="font-size: 0.68rem;">{{ $s->latitude }}, {{ $s->longitude }}</div>
                            @else
                                <span class="text-muted">-</span>
                            @endif
                        </td>
                        <td class="text-center">
                            <span class="badge rounded-pill bg-primary-subtle text-primary px-3">
                                {{ strtoupper(str_replace('_', ' ', $s->status)) }}
                            </span>
                        </td>
                    </tr>
                @empty
                    <tr><td colspan="7" class="text-center py-5 text-muted">Belum ada data pengiriman.</td></tr>
                @endforelse
            </tbody>
        </table>
    </div>

    @if ($shipments->hasPages())
        <div class="p-3 border-top">{{ $shipments->links() }}</div>
    @endif
</div>
@endsection
