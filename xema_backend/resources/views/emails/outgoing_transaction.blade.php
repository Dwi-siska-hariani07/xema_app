<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Notifikasi Pengeluaran Xema</title>
</head>
<body style="margin:0; padding:0; background-color:#F6F1FA; font-family:Arial, Helvetica, sans-serif; color:#1C0823;">
    <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="padding:24px 12px;">
        <tr>
            <td align="center">
                <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="max-width:560px; background-color:#FFFFFF; border-radius:16px; overflow:hidden; box-shadow:0 6px 18px rgba(73,11,96,0.12);">
                    <tr>
                        <td style="background:linear-gradient(135deg,#CA31FF,#772096); padding:24px 28px; color:#FFFFFF;">
                            <div style="font-size:13px; letter-spacing:1px; text-transform:uppercase; opacity:0.9;">Xema Digital Wallet</div>
                            <h1 style="margin:6px 0 0; font-size:20px; font-weight:700;">Notifikasi Transaksi Pengeluaran</h1>
                        </td>
                    </tr>
                    <tr>
                        <td style="padding:24px 28px;">
                            <p style="margin:0 0 14px; font-size:14px; line-height:1.6;">
                                Halo <strong>{{ $user->name ?: $user->email }}</strong>,
                            </p>
                            <p style="margin:0 0 18px; font-size:14px; line-height:1.6; color:#4A3F55;">
                                Kami mencatat adanya transaksi pengeluaran yang telah <strong>berhasil</strong> diproses dari akun Xema Anda:
                            </p>

                            <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="background-color:#FAF0FE; border:1px solid #E5C7F7; border-radius:12px; padding:16px;">
                                <tr>
                                    <td style="padding:6px 0; font-size:13px; color:#6E5A7B;">Nomor Referensi</td>
                                    <td align="right" style="padding:6px 0; font-size:13px; font-weight:700; color:#1C0823;">{{ $transaction->reference_no }}</td>
                                </tr>
                                <tr>
                                    <td style="padding:6px 0; font-size:13px; color:#6E5A7B;">Jenis Layanan</td>
                                    <td align="right" style="padding:6px 0; font-size:13px; font-weight:700; color:#1C0823;">{{ \App\Mail\OutgoingTransactionNotificationMail::labelForType($transaction->type) }}</td>
                                </tr>
                                <tr>
                                    <td style="padding:6px 0; font-size:13px; color:#6E5A7B;">Rincian</td>
                                    <td align="right" style="padding:6px 0; font-size:13px; font-weight:700; color:#1C0823;">{{ $transaction->title }}</td>
                                </tr>
                                @if(!empty($transaction->target_number))
                                <tr>
                                    <td style="padding:6px 0; font-size:13px; color:#6E5A7B;">Tujuan</td>
                                    <td align="right" style="padding:6px 0; font-size:13px; font-weight:700; color:#1C0823;">{{ $transaction->target_number }}</td>
                                </tr>
                                @endif
                                @if(!empty($transaction->provider))
                                <tr>
                                    <td style="padding:6px 0; font-size:13px; color:#6E5A7B;">Penyedia / Mitra</td>
                                    <td align="right" style="padding:6px 0; font-size:13px; font-weight:700; color:#1C0823;">{{ $transaction->provider }}</td>
                                </tr>
                                @endif
                                <tr>
                                    <td style="padding:6px 0; font-size:13px; color:#6E5A7B;">Metode Pembayaran</td>
                                    <td align="right" style="padding:6px 0; font-size:13px; font-weight:700; color:#1C0823;">{{ $transaction->payment_method }}</td>
                                </tr>
                                <tr>
                                    <td style="padding:6px 0; font-size:13px; color:#6E5A7B;">Nominal</td>
                                    <td align="right" style="padding:6px 0; font-size:13px; font-weight:700; color:#1C0823;">Rp {{ number_format((int) $transaction->amount, 0, ',', '.') }}</td>
                                </tr>
                                <tr>
                                    <td style="padding:6px 0; font-size:13px; color:#6E5A7B;">Biaya Admin</td>
                                    <td align="right" style="padding:6px 0; font-size:13px; font-weight:700; color:#1C0823;">
                                        {{ (int) $transaction->admin_fee === 0 ? 'Gratis' : 'Rp ' . number_format((int) $transaction->admin_fee, 0, ',', '.') }}
                                    </td>
                                </tr>
                                <tr>
                                    <td colspan="2" style="padding:8px 0 4px;"><hr style="border:none; border-top:1px solid #DEC0F2; margin:0;"></td>
                                </tr>
                                <tr>
                                    <td style="padding:6px 0; font-size:14px; font-weight:700; color:#490B60;">Total Pengeluaran</td>
                                    <td align="right" style="padding:6px 0; font-size:16px; font-weight:700; color:#772096;">Rp {{ number_format((int) $transaction->total_amount, 0, ',', '.') }}</td>
                                </tr>
                                <tr>
                                    <td style="padding:4px 0 0; font-size:12px; color:#6E5A7B;">Waktu Transaksi</td>
                                    <td align="right" style="padding:4px 0 0; font-size:12px; color:#6E5A7B;">{{ optional($transaction->created_at)->timezone('Asia/Jakarta')->format('d M Y H:i:s') }} WIB</td>
                                </tr>
                            </table>

                            <p style="margin:18px 0 0; font-size:12px; line-height:1.6; color:#6E5A7B;">
                                Jika Anda tidak merasa melakukan transaksi ini, segera hubungi layanan bantuan Xema dan ubah PIN transaksi Anda.
                            </p>
                        </td>
                    </tr>
                </table>
            </td>
        </tr>
    </table>
</body>
</html>

