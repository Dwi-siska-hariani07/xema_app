import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xema_app/face_verification_screen.dart';

void main() {
  test('convertYuv420PlanesToNv21 converts strided 3-plane YUV420 to NV21', () {
    // Frame 4x2: Y has rowStride 6 (2 bytes padding per row), U & V have pixelStride 2, rowStride 4.
    final yBytes = Uint8List.fromList([
      10, 11, 12, 13, 99, 99,
      20, 21, 22, 23, 88, 88,
    ]);
    final uBytes = Uint8List.fromList([101, 255, 102, 255]);
    final vBytes = Uint8List.fromList([201, 255, 202, 255]);

    final nv21 = FaceVerificationScreen.convertYuv420PlanesToNv21(
      width: 4,
      height: 2,
      yBytes: yBytes,
      yRowStride: 6,
      uBytes: uBytes,
      uRowStride: 4,
      uPixelStride: 2,
      vBytes: vBytes,
      vRowStride: 4,
      vPixelStride: 2,
    );

    expect(nv21, isNotNull);
    expect(
      nv21,
      Uint8List.fromList([
        10, 11, 12, 13,
        20, 21, 22, 23,
        201, 101,
        202, 102,
      ]),
    );
  });

  test('convertYuv420PlanesToNv21 returns null cleanly on truncated buffer', () {
    final result = FaceVerificationScreen.convertYuv420PlanesToNv21(
      width: 4,
      height: 2,
      yBytes: Uint8List(3),
      yRowStride: 4,
      uBytes: Uint8List(2),
      uRowStride: 2,
      uPixelStride: 1,
      vBytes: Uint8List(2),
      vRowStride: 2,
      vPixelStride: 1,
    );
    expect(result, isNull);
  });

  testWidgets(
      'FaceVerificationScreen guideline renders and Demo fallback triggers callback',
      (WidgetTester tester) async {
    String? recordedMethod;
    var successCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: FaceVerificationScreen(
          isFromResetPassword: true,
          email: 'annisa@example.com',
          otp: '482913',
          camerasProvider: () async => [],
          livenessTimeout: const Duration(milliseconds: 50),
          scanningDuration: const Duration(milliseconds: 20),
          onSubmitVerification: (method) async {
            recordedMethod = method;
            return (
              ok: true,
              unreachable: false,
              message: 'Verifikasi wajah berhasil dicatat.',
            );
          },
          onSuccess: () => successCalled = true,
        ),
      ),
    );

    expect(find.text("Verify it's you"), findsOneWidget);
    expect(find.text('Panduan verifikasi wajah'), findsOneWidget);
    expect(find.text('Benar'), findsOneWidget);
    expect(find.text('Salah'), findsOneWidget);
    expect(find.text('Scan Face'), findsOneWidget);

    await tester.tap(find.text('Scan Face'));
    await tester.pumpAndSettle();

    expect(find.text('Lanjutkan Mode Demo'), findsOneWidget);

    await tester.tap(find.text('Lanjutkan Mode Demo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(recordedMethod, 'demo');
    expect(find.text('Verification Successfull'), findsOneWidget);
    expect(find.text('Lanjut Reset Password'), findsOneWidget);

    await tester.tap(find.text('Lanjut Reset Password'));
    await tester.pump();
    expect(successCalled, isTrue);
  });

  testWidgets(
      'FaceVerificationScreen stays on error view when server rejects OTP session',
      (WidgetTester tester) async {
    var successCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: FaceVerificationScreen(
          isFromResetPassword: true,
          email: 'annisa@example.com',
          otp: '000000',
          camerasProvider: () async => [],
          scanningDuration: const Duration(milliseconds: 20),
          onSubmitVerification: (_) async => (
            ok: false,
            unreachable: false,
            message: 'Kode OTP sudah kedaluwarsa atau tidak valid.',
          ),
          onSuccess: () => successCalled = true,
        ),
      ),
    );

    await tester.tap(find.text('Scan Face'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lanjutkan Mode Demo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(successCalled, isFalse);
    expect(find.text('Verification Successfull'), findsNothing);
    expect(
      find.text('Kode OTP sudah kedaluwarsa atau tidak valid.'),
      findsWidgets,
    );
  });
}
