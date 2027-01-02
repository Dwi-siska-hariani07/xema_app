import 'package:flutter_test/flutter_test.dart';
import 'package:xema_app/core/api_service.dart';
import 'package:xema_app/core/wallet_service.dart';

void main() {
  test('ApiService shows local popup only for new unread notifications after baseline', () async {
    WalletService.reset();
    ApiService.resetNotificationTracking();
    final shown = <({String title, String body})>[];
    ApiService.debugLocalNotificationHandler = ({
      required String title,
      required String body,
    }) async {
      shown.add((title: title, body: body));
    };
    addTearDown(() {
      ApiService.debugLocalNotificationHandler = null;
      ApiService.resetNotificationTracking();
      WalletService.reset();
    });

    // Baseline load at login/restore does not spam old unread items.
    final baselineEmitted = await ApiService.applyNotificationsResponse([
      {
        'id': 1,
        'title': 'Notifikasi Lama',
        'body': 'Sudah ada sebelumnya',
        'created_at': '2027-01-01T10:00:00Z',
        'type': 'transaction',
        'is_read': false,
      },
    ]);
    expect(baselineEmitted, 0);
    expect(shown, isEmpty);

    // New transaction notification arriving afterwards pops up once.
    final newEmitted = await ApiService.applyNotificationsResponse([
      {
        'id': 2,
        'title': 'Pembelian emas berhasil',
        'body': 'Pembelian 0,2173 g emas (Rp 500.000) berhasil.',
        'created_at': '2027-01-02T09:00:00Z',
        'type': 'transaction',
        'is_read': false,
      },
      {
        'id': 1,
        'title': 'Notifikasi Lama',
        'body': 'Sudah ada sebelumnya',
        'created_at': '2027-01-01T10:00:00Z',
        'type': 'transaction',
        'is_read': false,
      },
    ]);
    expect(newEmitted, 1);
    expect(shown.length, 1);
    expect(shown.first.title, 'Pembelian emas berhasil');

    // Refreshing the same list again does not duplicate the popup.
    final repeatEmitted = await ApiService.applyNotificationsResponse([
      {
        'id': 2,
        'title': 'Pembelian emas berhasil',
        'body': 'Pembelian 0,2173 g emas (Rp 500.000) berhasil.',
        'created_at': '2027-01-02T09:00:00Z',
        'type': 'transaction',
        'is_read': false,
      },
    ]);
    expect(repeatEmitted, 0);
    expect(shown.length, 1);
  });
}
