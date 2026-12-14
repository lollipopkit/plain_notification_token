import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plain_notification_token/plain_notification_token.dart';

void main() {
  const MethodChannel channel = MethodChannel('plain_notification_token');
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  group('PlainNotificationToken', () {
    group('In Android', () {
      final String fcmToken = 'jfhwe9hopw:klNGbipbihigIGigighigIGrdUIOgh86VuOi';

      setUp(() {
        messenger.setMockMethodCallHandler(channel, (MethodCall methodCall) async {
          switch (methodCall.method) {
            case 'getToken':
              return fcmToken;
          }
          return null;
        });
      });

      tearDown(() {
        messenger.setMockMethodCallHandler(channel, null);
      });

      test('can get token', () async {
        final pnt = ApnsToken();
        final actual = await pnt.getToken();
        expect(actual, equals(fcmToken));
      });
    });

    group('In iOS', () {
      final String apnsToken = '89369abc76a0e86fa60c75d64a52b696629d766f070ba6';

      setUp(() {
        messenger.setMockMethodCallHandler(channel, (MethodCall methodCall) async {
          switch (methodCall.method) {
            case 'getToken':
              return apnsToken;
          }
          return null;
        });
      });

      tearDown(() {
        messenger.setMockMethodCallHandler(channel, null);
      });

      test('can get token', () async {
        final pnt = ApnsToken();
        final actual = await pnt.getToken();
        expect(actual, equals(apnsToken));
      });

      test('requestPermission invokes channel on iOS and skips non-iOS', () async {
        final calls = <MethodCall>[];
        messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
          calls.add(call);
          return null;
        });

        final pnt = ApnsToken();
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        try {
          await pnt.requestPermission(
            const IosNotificationSettings(alert: true, badge: false, sound: true),
          );
          expect(calls, hasLength(1));
          expect(calls.single.method, 'requestPermission');
          expect(calls.single.arguments, {
            'alert': true,
            'badge': false,
            'sound': true,
          });
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }

        calls.clear();
        for (final platform in const [
          TargetPlatform.android,
          TargetPlatform.macOS,
          TargetPlatform.linux,
          TargetPlatform.windows,
        ]) {
          debugDefaultTargetPlatformOverride = platform;
          try {
            await pnt.requestPermission();
          } finally {
            debugDefaultTargetPlatformOverride = null;
          }
        }
        expect(calls, isEmpty);
      });

      test('handles onToken and onIosSettingsRegistered callbacks', () async {
        final pnt = ApnsToken();
        final tokenFuture = pnt.onTokenRefresh.first;
        final settingsFuture = pnt.onIosSettingsRegistered.first;

        const codec = StandardMethodCodec();
        await messenger.handlePlatformMessage(
          channel.name,
          codec.encodeMethodCall(const MethodCall('onToken', 'tok-123')),
          (_) {},
        );
        await messenger.handlePlatformMessage(
          channel.name,
          codec.encodeMethodCall(const MethodCall('onIosSettingsRegistered', {
            'alert': true,
            'badge': false,
            'sound': true,
          })),
          (_) {},
        );

        expect(await tokenFuture, 'tok-123');
        expect(
          (await settingsFuture).toMap(),
          const IosNotificationSettings(alert: true, badge: false, sound: true)
              .toMap(),
        );
      });
    });
  });

  group('IosNotificationSettings', () {
    test('can serialize to map', () {
      final from =
          IosNotificationSettings(alert: true, badge: true, sound: false);
      expect(
          from.toMap(),
          equals({
            'alert': true,
            'badge': true,
            'sound': false,
          }));
    });
  });
}
