import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'platform_bridge.dart';

class TbfApiException implements Exception {
  final String message;
  final int statusCode;
  final String? errorCode;
  const TbfApiException(this.message, {this.statusCode = 400, this.errorCode});

  @override
  String toString() => message;
}

class TbfApiClient {
  static const String defaultBaseUrl = String.fromEnvironment(
    'TBF_API_BASE',
    defaultValue: 'https://biasharafestival.co.tz',
  );

  final String baseUrl;
  final http.Client _http;
  String? _deviceCookie;
  String? _botToken;
  int _botTokenIssuedAtMs = 0;

  TbfApiClient({String? baseUrl, http.Client? client})
      : baseUrl = (baseUrl ?? defaultBaseUrl).replaceAll(RegExp(r'/+$'), ''),
        _http = client ?? http.Client() {
    final uri = Uri.tryParse(this.baseUrl);
    final host = uri?.host.toLowerCase() ?? '';
    final isLocal = host == 'localhost' || host == '127.0.0.1';
    if (uri == null || (!isLocal && uri.scheme.toLowerCase() != 'https')) {
      throw ArgumentError('TbfApiClient requires HTTPS baseUrl');
    }
  }

  Future<void> _ensureCookieLoaded() async {
    if (_deviceCookie != null) return;
    final sec = await PlatformBridge.secureGet('tbf_device_cookie_v1');
    if (sec != null && sec.isNotEmpty) {
      _deviceCookie = sec;
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final legacy = prefs.getString('tbf_device_cookie');
    if (legacy != null && legacy.isNotEmpty) {
      _deviceCookie = legacy;
      await PlatformBridge.secureSet('tbf_device_cookie_v1', legacy);
      await prefs.remove('tbf_device_cookie');
    }
  }

  Future<void> _captureSetCookie(http.Response res) async {
    final rawSet = res.headers['set-cookie'];
    if (rawSet == null || rawSet.isEmpty) return;
    final match = RegExp(r'tbf_device_id=([^;\s,]+)').firstMatch(rawSet);
    if (match != null) {
      final val = 'tbf_device_id=${match.group(1)}';
      if (val != _deviceCookie) {
        _deviceCookie = val;
        await PlatformBridge.secureSet('tbf_device_cookie_v1', val);
      }
    }
  }

  Future<Map<String, String>> _headers({bool jsonBody = false}) async {
    await _ensureCookieLoaded();
    return {
      'Accept': 'application/json',
      'User-Agent': 'TBF-Mobile/1.0 (Flutter; Android/iOS)',
      if (jsonBody) 'Content-Type': 'application/json; charset=utf-8',
      if (_deviceCookie != null && _deviceCookie!.isNotEmpty) 'Cookie': _deviceCookie!,
    };
  }

  Future<Map<String, dynamic>> _get(String path) async {
    final uri = Uri.parse('$baseUrl$path');
    final res = await _http
        .get(uri, headers: await _headers())
        .timeout(const Duration(seconds: 20));
    await _captureSetCookie(res);
    return _decodeResponse(res);
  }

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body, {String method = 'POST'}) async {
    final uri = Uri.parse('$baseUrl$path');
    final hdrs = await _headers(jsonBody: true);
    final encoded = jsonEncode(body);
    final http.Response res;
    if (method == 'DELETE') {
      final req = http.Request('DELETE', uri)
        ..headers.addAll(hdrs)
        ..body = encoded;
      final streamed = await _http.send(req).timeout(const Duration(seconds: 20));
      res = await http.Response.fromStream(streamed);
    } else {
      res = await _http
          .post(uri, headers: hdrs, body: encoded)
          .timeout(const Duration(seconds: 25));
    }
    await _captureSetCookie(res);
    return _decodeResponse(res);
  }

  Map<String, dynamic> _decodeResponse(http.Response res) {
    Map<String, dynamic> parsed = {};
    if (res.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) {
          parsed = decoded;
        }
      } catch (_) {
        if (res.statusCode >= 400) {
          throw TbfApiException(
            'Server returned ${res.statusCode}',
            statusCode: res.statusCode,
          );
        }
        throw TbfApiException(
          'Unexpected non-JSON response from server',
          statusCode: res.statusCode,
        );
      }
    }
    if (res.statusCode == 403) {
      _botToken = null;
      _botTokenIssuedAtMs = 0;
    }
    if (res.statusCode >= 400 || parsed['success'] == false) {
      final msg = (parsed['error'] ?? parsed['message'] ?? 'Request failed (${res.statusCode})').toString();
      throw TbfApiException(
        msg,
        statusCode: res.statusCode,
        errorCode: parsed['errorCode']?.toString(),
      );
    }
    return parsed;
  }

  Future<String> _requireBotToken() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (_botToken == null || (now - _botTokenIssuedAtMs) > 4 * 3600 * 1000) {
      final res = await _get('/api/bot-token');
      _botToken = res['botToken']?.toString();
      _botTokenIssuedAtMs = DateTime.now().millisecondsSinceEpoch;
    }
    final age = DateTime.now().millisecondsSinceEpoch - _botTokenIssuedAtMs;
    if (age < 900) {
      await Future.delayed(Duration(milliseconds: 920 - age));
    }
    return _botToken ?? '';
  }

  Future<Map<String, dynamic>> fetchPublicData() async {
    final res = await _get('/api/data');
    if (res['botToken'] != null) {
      _botToken = res['botToken'].toString();
      _botTokenIssuedAtMs = DateTime.now().millisecondsSinceEpoch;
    }
    return res;
  }

  Future<Map<String, dynamic>> holdBooth({
    required String boothCode,
    required List<String> cities,
    String? holdToken,
  }) async {
    return _post('/api/bookings/hold', {
      'boothCode': boothCode,
      'cities': cities,
      if (holdToken != null && holdToken.isNotEmpty) 'holdToken': holdToken,
    });
  }

  Future<void> releaseHold(String holdToken) async {
    if (holdToken.isEmpty) return;
    try {
      await _post('/api/bookings/hold', {'holdToken': holdToken}, method: 'DELETE');
    } catch (_) {}
  }

  Future<Map<String, dynamic>> createBooking({
    required String businessName,
    required String contactPerson,
    required String phone,
    required String email,
    required String boothCode,
    required List<String> cities,
    required String sector,
    required String packageId,
    required String packageName,
    required String tagline,
    required String paymentMethod,
    required String clientRequestId,
    String? holdToken,
    String? reusePinRef,
    String? reusePin,
  }) async {
    final token = await _requireBotToken();
    return _post('/api/bookings', {
      'businessName': businessName,
      'contactPerson': contactPerson,
      'phone': phone,
      'email': email,
      'boothCode': boothCode,
      'cities': cities,
      'sector': sector,
      'packageId': packageId,
      'packageName': packageName,
      'tagline': tagline,
      'paymentMethod': paymentMethod,
      'clientRequestId': clientRequestId,
      '_tbfBotToken': token,
      if (holdToken != null && holdToken.isNotEmpty) 'holdToken': holdToken,
      if (reusePinRef != null && reusePinRef.isNotEmpty) 'reusePinRef': reusePinRef,
      if (reusePin != null && reusePin.isNotEmpty) 'reusePin': reusePin,
    });
  }

  Future<Map<String, dynamic>> createBatchBooking({
    required List<Map<String, dynamic>> items,
    required String contactPerson,
    required String phone,
    required String email,
    required List<String> cities,
    required String paymentMethod,
    required String clientRequestId,
    String? holdToken,
    String? reusePinRef,
    String? reusePin,
  }) async {
    final token = await _requireBotToken();
    return _post('/api/bookings/batch', {
      'items': items,
      'contactPerson': contactPerson,
      'phone': phone,
      'email': email,
      'cities': cities,
      'paymentMethod': paymentMethod,
      'clientRequestId': clientRequestId,
      '_tbfBotToken': token,
      if (holdToken != null && holdToken.isNotEmpty) 'holdToken': holdToken,
      if (reusePinRef != null && reusePinRef.isNotEmpty) 'reusePinRef': reusePinRef,
      if (reusePin != null && reusePin.isNotEmpty) 'reusePin': reusePin,
    });
  }

  Future<Map<String, dynamic>> lookupBooking({
    required String ref,
    String? email,
    String? phone,
    String? pin,
  }) async {
    return _post('/api/bookings/lookup', {
      'ref': ref.trim().toUpperCase(),
      if (email != null && email.trim().isNotEmpty) 'email': email.trim().toLowerCase(),
      if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      if (pin != null && pin.trim().isNotEmpty) 'pin': pin.trim(),
    });
  }

  Future<Map<String, dynamic>> mobileRegister({
    required String businessName,
    required String contactPerson,
    required String phone,
    required String email,
    required String password,
    String sector = 'Biashara & Huduma',
  }) async {
    final token = await _requireBotToken();
    return _post('/api/mobile/register', {
      'businessName': businessName.trim(),
      'contactPerson': contactPerson.trim(),
      'phone': phone.trim(),
      'email': email.trim().toLowerCase(),
      'password': password,
      'sector': sector,
      '_tbfBotToken': token,
    });
  }

  Future<Map<String, dynamic>> mobileLogin({
    required String identifier,
    required String secret,
    String? ref,
  }) async {
    return _post('/api/mobile/login', {
      'identifier': identifier.trim(),
      'password': secret,
      if (ref != null && ref.trim().isNotEmpty) 'ref': ref.trim().toUpperCase(),
    });
  }

  Future<Map<String, dynamic>> emailOrPhoneLogin({
    String? email,
    String? phone,
    String? ref,
    required String pin,
  }) async {
    return _post('/api/bookings/email-login', {
      if (email != null && email.trim().isNotEmpty) 'email': email.trim().toLowerCase(),
      if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      if (ref != null && ref.trim().isNotEmpty) 'ref': ref.trim().toUpperCase(),
      'pin': pin.trim(),
    });
  }

  Future<Map<String, dynamic>> retrySelcomPush({
    required String bookingId,
    required String phone,
    String? pin,
    String? manageToken,
  }) async {
    return _post('/api/bookings/selcom-push', {
      'bookingId': bookingId,
      'phone': phone,
      if (pin != null && pin.isNotEmpty) 'pin': pin,
      if (manageToken != null && manageToken.isNotEmpty) 'manageToken': manageToken,
    });
  }

  Future<Map<String, dynamic>> manageBooking({
    required String action,
    required String ref,
    required String contact,
    String? pin,
    String? manageToken,
    String? newBoothCode,
  }) async {
    final isEmail = contact.contains('@');
    return _post('/api/bookings/manage', {
      'action': action,
      'ref': ref,
      if (isEmail) 'email': contact.trim().toLowerCase() else 'phone': contact.trim(),
      if (pin != null && pin.isNotEmpty) 'pin': pin,
      if (manageToken != null && manageToken.isNotEmpty) 'manageToken': manageToken,
      if (newBoothCode != null && newBoothCode.isNotEmpty) 'newBoothCode': newBoothCode,
    });
  }

  Future<Map<String, dynamic>> submitSponsor({
    required String organization,
    required String contactName,
    required String phone,
    required String email,
    required String tier,
    required String targetRegions,
  }) async {
    final token = await _requireBotToken();
    return _post('/api/sponsors', {
      'organization': organization,
      'contactName': contactName,
      'phone': phone,
      'email': email,
      'tier': tier,
      'targetRegions': targetRegions,
      '_tbfBotToken': token,
    });
  }

  Future<Map<String, dynamic>> submitContactMessage({
    required String name,
    required String phone,
    required String email,
    required String type,
    required String message,
  }) async {
    final token = await _requireBotToken();
    return _post('/api/contact-messages', {
      'name': name,
      'phone': phone,
      'email': email,
      'type': type,
      'message': message,
      '_tbfBotToken': token,
    });
  }

  Future<Map<String, dynamic>> subscribeNewsletter({
    required String email,
    String? name,
    String? region,
  }) async {
    final token = await _requireBotToken();
    return _post('/api/newsletter/subscribe', {
      'email': email,
      if (name != null && name.isNotEmpty) 'name': name,
      if (region != null && region.isNotEmpty) 'region': region,
      '_tbfBotToken': token,
    });
  }
}
