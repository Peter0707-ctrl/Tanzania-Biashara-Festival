import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tbf_mobile/screens/home_tab.dart';
import 'package:tbf_mobile/screens/login_screen.dart';
import 'package:tbf_mobile/screens/main_shell.dart';
import 'package:tbf_mobile/screens/register_company_screen.dart';
import 'package:tbf_mobile/services/platform_bridge.dart';
import 'package:tbf_mobile/services/qr_matrix.dart';
import 'package:tbf_mobile/services/tbf_api_client.dart';
import 'package:tbf_mobile/state/tbf_store.dart';

MockClient _buildMockClient() {
  return MockClient((req) async {
    if (req.url.path == '/api/data') {
      return http.Response(
        jsonEncode({
          'regions': [
            {
              'id': 'dar',
              'name': 'Dar es Salaam',
              'totalBooths': 200,
              'bookedBooths': 1,
              'bookedCodes': ['B-01'],
            },
          ],
          'boothPackages': [
            {
              'id': 'standard-booth',
              'zonePrefix': 'B',
              'nameSw': 'Standard',
              'nameEn': 'Standard',
              'price': 350000,
              'badgeCount': 3,
            },
          ],
          'bookings': [],
          'activeHolds': [],
          'announcements': [],
          'sponsorsCount': 3,
          'botToken': 'mock-token',
        }),
        200,
      );
    }
    if (req.url.path == '/api/mobile/register') {
      return http.Response(
        jsonEncode({
          'token': 'tok-reg-1',
          'user': {
            'id': 'USR-001',
            'businessName': 'Kilimanjaro Traders Ltd',
            'contactPerson': 'Amina Juma',
            'phone': '255712345678',
            'email': 'amina@kilimanjaro.tz',
            'sector': 'Trade',
          },
          'bookings': [],
        }),
        201,
      );
    }
    if (req.url.path == '/api/mobile/login') {
      return http.Response(
        jsonEncode({
          'token': 'tok-login-1',
          'user': {
            'id': 'USR-001',
            'businessName': 'Kilimanjaro Traders Ltd',
            'contactPerson': 'Amina Juma',
            'phone': '255712345678',
            'email': 'amina@kilimanjaro.tz',
            'sector': 'Trade',
          },
          'bookings': [],
        }),
        200,
      );
    }
    return http.Response('{}', 200);
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final Map<String, String> secureVault = {};

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    secureVault.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('tz.co.biasharafestival/platform'),
      (call) async {
        final args = (call.arguments as Map?) ?? {};
        if (call.method == 'secureSet') {
          final k = args['key']?.toString() ?? '';
          final v = args['value']?.toString() ?? '';
          if (v.isEmpty) {
            secureVault.remove(k);
          } else {
            secureVault[k] = v;
          }
          return true;
        }
        if (call.method == 'secureGet') {
          return secureVault[args['key']?.toString() ?? ''];
        }
        return null;
      },
    );
  });

  test('Non-JSON 404 Not Found triggers Keystore PBKDF2 fallback without FormatException', () async {
    SharedPreferences.setMockInitialValues({});
    final fallbackClient = MockClient((req) async {
      if (req.url.path == '/api/data') {
        return http.Response(jsonEncode({'botToken': 'tok-1', 'regions': [], 'boothPackages': []}), 200);
      }
      if (req.url.path == '/api/mobile/register' || req.url.path == '/api/mobile/login') {
        return http.Response('404 Not Found', 404);
      }
      return http.Response('{}', 200);
    });
    final store = TbfStore(
      apiClient: TbfApiClient(baseUrl: 'https://biasharafestival.co.tz', client: fallbackClient),
    );
    await store.registerAccount(
      businessName: 'Peter Company',
      contactPerson: 'Peter Joh',
      phone: '0673190931',
      email: 'pj004028@gmail.com',
      password: 'Password123!',
    );
    expect(store.isAuthenticated, isFalse);
    expect(store.profile.businessName, 'Peter Company');

    await store.loginAccount(identifier: '0673190931', secret: 'Password123!');
    expect(store.isAuthenticated, isTrue);
    expect(store.profile.email, 'pj004028@gmail.com');

    await store.signOutExhibitor();
    expect(store.isAuthenticated, isFalse);
  });

  test('TbfQrMatrix & QR payload parser extract TBF ref and pin cleanly', () {
    final qr = TbfQrMatrix.encode('https://biasharafestival.co.tz/#verify?ref=TBF-BIZ-1234&booth=B-08');
    expect(qr.size, greaterThanOrEqualTo(25));
    expect(qr.modules[0][0], isTrue);
    expect(qr.modules[0][6], isTrue);
    expect(qr.modules[6][0], isTrue);
    expect(qr.modules[3][3], isTrue);
    expect(qr.modules[1][1], isFalse);
    expect(qr.modules[qr.size - 8][8], isTrue);

    final parsedUrl = PlatformBridge.parseTbfQrPayload(
      'https://biasharafestival.co.tz/#verify?ref=tbf-biz-1234&pin=482910',
    );
    expect(parsedUrl.ref, 'TBF-BIZ-1234');
    expect(parsedUrl.pin, '482910');

    final parsedCode = PlatformBridge.parseTbfQrPayload('TBF-SME-9901');
    expect(parsedCode.ref, 'TBF-SME-9901');

    // Security checks: reject untrusted phishing hosts & XSS payloads
    final spoofed = PlatformBridge.parseTbfQrPayload('https://evil.example.com/#verify?ref=TBF-BIZ-9999');
    expect(spoofed.ref, isNull);
    final xss = PlatformBridge.parseTbfQrPayload('<script>alert(1)</script>');
    expect(xss.ref, isNull);

    // Phone validation catches truncated 11-digit +255 numbers
    expect(TbfStore.isValidPhoneInput('+255712345678'), isTrue);
    expect(TbfStore.isValidPhoneInput('0712345678'), isTrue);
    expect(TbfStore.isValidPhoneInput('+25577304500'), isFalse);
  });

  test('Sample Demo Account logs in cleanly with 2 sample booth passes', () async {
    SharedPreferences.setMockInitialValues({});
    final store = TbfStore(
      apiClient: TbfApiClient(baseUrl: 'https://biasharafestival.co.tz', client: _buildMockClient()),
    );
    await store.loginAccount(
      identifier: TbfStore.sampleEmail,
      secret: TbfStore.samplePassword,
    );
    expect(store.isAuthenticated, isTrue);
    expect(store.profile.businessName, 'Kilimanjaro Agro Exports Ltd');
    expect(store.myBookings.length, 2);
    expect(store.myBookings.first.isPaid, isTrue);
  });

  test('Mandatory auth store flow: init unauthenticated -> register -> sign out -> login', () async {
    SharedPreferences.setMockInitialValues({});
    final store = TbfStore(
      apiClient: TbfApiClient(baseUrl: 'https://biasharafestival.co.tz', client: _buildMockClient()),
    );
    expect(store.isAuthenticated, isFalse);

    await store.registerAccount(
      businessName: 'Kilimanjaro Traders Ltd',
      contactPerson: 'Amina Juma',
      phone: '0712345678',
      email: 'amina@kilimanjaro.tz',
      password: 'Secret123',
    );
    expect(store.isAuthenticated, isFalse);
    expect(store.profile.businessName, 'Kilimanjaro Traders Ltd');

    await store.loginAccount(identifier: 'amina@kilimanjaro.tz', secret: 'Secret123');
    expect(store.isAuthenticated, isTrue);
    expect(store.profile.businessName, 'Kilimanjaro Traders Ltd');

    await store.signOutExhibitor();
    expect(store.isAuthenticated, isFalse);
  });

  testWidgets('LoginScreen & RegisterCompanyScreen render standalone auth views', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = TbfStore(
      apiClient: TbfApiClient(baseUrl: 'https://biasharafestival.co.tz', client: _buildMockClient()),
    );
    await tester.pumpWidget(MaterialApp(home: LoginScreen(store: store, fromLaunch: true, registeredNotice: 'Registered! Now login to continue.')));
    await tester.pump();
    expect(find.text('Sign In to Continue'), findsOneWidget);
    expect(find.text('Sign In  →'), findsOneWidget);
    expect(find.text('Registered! Now login to continue.'), findsWidgets);

    await tester.pumpWidget(MaterialApp(home: RegisterCompanyScreen(store: store)));
    await tester.pump();
    expect(find.text('Register Your Company'), findsOneWidget);
  });

  testWidgets('MainShell 3 tabs, Home layout (Upcoming Event, Book Now, Become a Sponsor, What\'s New), zh & 5-booth cart', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = TbfStore(
      apiClient: TbfApiClient(baseUrl: 'https://biasharafestival.co.tz', client: _buildMockClient()),
    );
    expect(store.lang, 'en');
    await store.refreshPublicData();

    await tester.pumpWidget(MaterialApp(home: MainShell(store: store)));
    await tester.pump();

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Ticket'), findsOneWidget);
    expect(find.text('Account'), findsOneWidget);

    expect(find.byType(HomeTab), findsOneWidget);
    expect(find.text('Upcoming Event'), findsOneWidget);
    expect(find.text('Book Now  →'), findsOneWidget);
    expect(find.text('Become a Sponsor'), findsOneWidget);
    expect(find.text("What's New"), findsOneWidget);
    expect(find.text('Reserve Your Exhibition Booth'), findsNothing);
    expect(find.text('Dar es Salaam • 199 open'), findsNothing);

    await store.setLanguage('zh');
    await tester.pump();
    expect(find.text('首页'), findsOneWidget);

    for (final code in ['B-02', 'B-03', 'B-04', 'B-05', 'B-06', 'B-07']) {
      store.toggleCartBooth(code);
    }
    expect(store.cart.length, 5);
  });
}
