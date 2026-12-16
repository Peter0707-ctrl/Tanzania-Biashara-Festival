import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/i18n.dart';
import '../models/tbf_models.dart';
import '../services/platform_bridge.dart';
import '../services/tbf_api_client.dart';

class TbfStore extends ChangeNotifier {
  final TbfApiClient api;

  String _lang = 'en';
  bool _loading = true;
  String? _loadError;
  int _tabIndex = 0;

  List<TbfRegion> _regions = [];
  List<TbfBoothPackage> _packages = [];
  List<TbfBooking> _featuredBookings = [];
  List<Map<String, dynamic>> _activeHolds = [];
  List<TbfAnnouncement> _announcements = [];
  TbfDestination? _destination;
  int _sponsorsCount = 2;
  bool _selcomConfigured = true;

  String _selectedCity = 'Dar es Salaam';
  String _selectedZonePrefix = 'B';

  List<TbfBooking> _myBookings = [];
  String? _activeMyBookingId;
  TbfExhibitorProfile _profile = const TbfExhibitorProfile();
  bool _isAuthenticated = false;
  bool _isDemoSession = false;
  int _localFailedAttempts = 0;
  int _localLockedUntilMs = 0;
  final List<TbfCartItem> _cart = [];
  Timer? _pollTimer;
  String? _lastGatewayFeedback;

  TbfStore({TbfApiClient? apiClient}) : api = apiClient ?? TbfApiClient();

  String get lang => _lang;
  TbfStrings get str => TbfStrings(_lang);
  bool get isAuthenticated => _isAuthenticated;
  bool get isDemoSession => _isDemoSession;
  bool get hasCompletedOnboarding => _isAuthenticated;
  bool get isLoading => _loading;
  String? get loadError => _loadError;
  int get tabIndex => _tabIndex;

  List<TbfRegion> get regions => _regions;
  List<TbfBoothPackage> get packages => _packages;
  List<TbfBooking> get featuredBookings => _featuredBookings;
  List<TbfAnnouncement> get announcements => _announcements;
  TbfDestination? get destination => _destination;
  int get sponsorsCount => _sponsorsCount;
  bool get selcomConfigured => _selcomConfigured;

  String get selectedCity => _selectedCity;
  String get selectedZonePrefix => _selectedZonePrefix;
  List<TbfBooking> get myBookings => _myBookings;
  TbfBooking? get activeBooking {
    if (_myBookings.isEmpty) return null;
    if (_activeMyBookingId != null) {
      for (final b in _myBookings) {
        if (b.id == _activeMyBookingId) return b;
      }
    }
    return _myBookings.first;
  }

  bool get hasAnyTicket => _myBookings.isNotEmpty;
  TbfExhibitorProfile get profile => _profile;
  List<TbfCartItem> get cart => List.unmodifiable(_cart);
  String? get lastGatewayFeedback => _lastGatewayFeedback;

  int get totalOpenBooths {
    if (_regions.isEmpty) return 200;
    final current = _regions.firstWhere(
      (r) => r.name == _selectedCity,
      orElse: () => _regions.first,
    );
    return (current.totalBooths - current.bookedBooths).clamp(0, current.totalBooths);
  }

  TbfRegion? get currentRegion {
    if (_regions.isEmpty) return null;
    for (final r in _regions) {
      if (r.name == _selectedCity) return r;
    }
    return _regions.first;
  }

  Set<String> bookedOrHeldCodesForCity(String city) {
    final set = <String>{};
    for (final r in _regions) {
      if (r.name == city) {
        set.addAll(r.bookedCodes);
      }
    }
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    for (final h in _activeHolds) {
      final exp = (h['expiresAt'] as num?)?.toInt() ?? 0;
      if (exp <= nowMs) continue;
      final cities = (h['cities'] as List<dynamic>? ?? []).map((e) => e.toString());
      if (cities.contains(city)) {
        set.add((h['boothCode'] ?? '').toString().toUpperCase());
      }
    }
    return set;
  }

  TbfBoothPackage packageForPrefix(String prefix) {
    for (final p in _packages) {
      if (p.zonePrefix == prefix) return p;
    }
    final spec = kTbfZones.firstWhere(
      (z) => z.prefix == prefix,
      orElse: () => kTbfZones.first,
    );
    return TbfBoothPackage(
      id: spec.defaultPackageId,
      zonePrefix: spec.prefix,
      nameSw: spec.titleSw,
      nameEn: spec.titleEn,
      nameZh: spec.titleZh,
      sizeSw: '',
      sizeEn: '',
      sizeZh: '',
      price: spec.defaultPrice,
      badgeCount: 2,
    );
  }

  void setTab(int idx) {
    if (_tabIndex != idx) {
      _tabIndex = idx;
      notifyListeners();
    }
  }

  Future<void> setLanguage(String code) async {
    _lang = code;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('tbf_lang', code);
  }

  void setSelectedCity(String city) {
    _selectedCity = city;
    notifyListeners();
  }

  void setSelectedZone(String prefix) {
    _selectedZonePrefix = prefix;
    notifyListeners();
  }

  void selectActiveBooking(String id) {
    _activeMyBookingId = id;
    _lastGatewayFeedback = null;
    notifyListeners();
    _syncPolling();
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _lang = prefs.getString('tbf_lang') ?? 'en';
    final authToken = await PlatformBridge.secureGet('tbf_auth_session_v1');
    _isAuthenticated = authToken != null && authToken.isNotEmpty;
    _isDemoSession = authToken == 'sample-demo-session';
    String? profRaw = await PlatformBridge.secureGet('tbf_profile_v1');
    if (profRaw == null || profRaw.isEmpty) {
      final legacyProf = prefs.getString('tbf_profile_v1');
      if (legacyProf != null && legacyProf.isNotEmpty) {
        profRaw = legacyProf;
        try {
          await PlatformBridge.secureSet('tbf_profile_v1', legacyProf);
          await prefs.remove('tbf_profile_v1');
        } catch (_) {}
      }
    }
    if (profRaw != null && profRaw.isNotEmpty) {
      try {
        _profile = TbfExhibitorProfile.fromJson(jsonDecode(profRaw) as Map<String, dynamic>);
      } catch (_) {}
    }

    final savedBookingsRaw = await PlatformBridge.secureGet('tbf_saved_bookings_v1');
    final savedPinsRaw = await PlatformBridge.secureGet('tbf_saved_pins_v1');
    Map<String, String> pins = {};
    if (savedPinsRaw != null && savedPinsRaw.isNotEmpty) {
      try {
        final m = jsonDecode(savedPinsRaw) as Map<String, dynamic>;
        pins = m.map((k, v) => MapEntry(k, v.toString()));
      } catch (_) {}
    }
    if (savedBookingsRaw != null && savedBookingsRaw.isNotEmpty) {
      try {
        final list = jsonDecode(savedBookingsRaw) as List<dynamic>;
        _myBookings = list
            .whereType<Map<String, dynamic>>()
            .map((e) => TbfBooking.fromJson(e, localPin: pins[e['id']?.toString() ?? '']))
            .where((b) => !b.isCancelledOrExpired)
            .toList();
        if (_myBookings.isNotEmpty) {
          _activeMyBookingId = _myBookings.first.id;
        }
      } catch (_) {}
    }

    unawaited(refreshPublicData());
    if (_myBookings.isNotEmpty) {
      unawaited(refreshActiveBookingStatus());
    }
    _syncPolling();
  }

  Future<void> refreshPublicData() async {
    _loading = true;
    _loadError = null;
    notifyListeners();
    try {
      final data = await api.fetchPublicData();
      _applyPublicDb(data);
    } catch (e) {
      _loadError = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void _applyPublicDb(Map<String, dynamic> db) {
    if (db['regions'] is List) {
      _regions = (db['regions'] as List)
          .whereType<Map<String, dynamic>>()
          .map(TbfRegion.fromJson)
          .toList();
      if (_regions.isNotEmpty && !_regions.any((r) => r.name == _selectedCity)) {
        _selectedCity = _regions.first.name;
      }
    }
    if (db['boothPackages'] is List) {
      _packages = (db['boothPackages'] as List)
          .whereType<Map<String, dynamic>>()
          .map(TbfBoothPackage.fromJson)
          .toList();
    }
    if (db['bookings'] is List) {
      _featuredBookings = (db['bookings'] as List)
          .whereType<Map<String, dynamic>>()
          .map((e) => TbfBooking.fromJson(e))
          .toList();
    }
    if (db['activeHolds'] is List) {
      _activeHolds = (db['activeHolds'] as List)
          .whereType<Map<String, dynamic>>()
          .toList();
    }
    if (db['announcements'] is List) {
      _announcements = (db['announcements'] as List)
          .whereType<Map<String, dynamic>>()
          .map(TbfAnnouncement.fromJson)
          .toList();
    }
    if (db['destination'] is Map<String, dynamic>) {
      _destination = TbfDestination.fromJson(db['destination'] as Map<String, dynamic>);
    }
    if (db['sponsorsCount'] is num) {
      _sponsorsCount = (db['sponsorsCount'] as num).toInt();
    }
    _selcomConfigured = db['selcomConfigured'] != false;
  }

  static bool isValidPhoneInput(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('255')) {
      return digits.length == 12;
    }
    if (digits.startsWith('0')) {
      return digits.length == 10;
    }
    return digits.length >= 10 && digits.length <= 15;
  }

  Future<void> saveProfile(TbfExhibitorProfile newProfile) async {
    _profile = newProfile;
    notifyListeners();
    await PlatformBridge.secureSet('tbf_profile_v1', jsonEncode(newProfile.toJson()));
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('tbf_profile_v1');
  }

  /// Generates a random 16-byte CSPRNG salt + 10,000-round iterated HMAC-SHA256 hash.
  String _hashLocalSecret(String email, String password) {
    final rng = Random.secure();
    final saltBytes = List<int>.generate(16, (_) => rng.nextInt(256));
    final saltHex = saltBytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final derived = _deriveKeyStretched(saltHex, '${email.trim().toLowerCase()}|$password');
    return '$saltHex:$derived';
  }

  String _deriveKeyStretched(String saltHex, String material) {
    final key = utf8.encode(saltHex);
    List<int> block = Hmac(sha256, key).convert(utf8.encode(material)).bytes;
    for (var i = 1; i < 10000; i++) {
      block = Hmac(sha256, key).convert(block).bytes;
    }
    return block.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  bool _verifyLocalSecret(String email, String password, String storedHash) {
    final parts = storedHash.split(':');
    if (parts.length != 2) return false;
    final derived = _deriveKeyStretched(parts[0], '${email.trim().toLowerCase()}|$password');
    return _constantTimeEquals(derived, parts[1]);
  }

  Future<void> registerAccount({
    required String businessName,
    required String contactPerson,
    required String phone,
    required String email,
    required String password,
    String sector = 'Biashara & Huduma',
  }) async {
    Map<String, dynamic> res;
    try {
      res = await api.mobileRegister(
        businessName: businessName,
        contactPerson: contactPerson,
        phone: phone,
        email: email,
        password: password,
        sector: sector,
      );
    } on TbfApiException catch (e) {
      if (e.statusCode != 404) rethrow;
      // Local Keystore fallback if remote cPanel hasn't pulled /api/mobile/register yet
      final hash = _hashLocalSecret(email, password);
      await PlatformBridge.secureSet(
        'tbf_local_acct_v1',
        jsonEncode({
          'email': email.trim().toLowerCase(),
          'phone': phone.replaceAll(RegExp(r'\D'), ''),
          'hash': hash,
          'businessName': businessName.trim(),
          'contactPerson': contactPerson.trim(),
          'sector': sector,
        }),
      );
      res = {
        'token': 'local-${DateTime.now().millisecondsSinceEpoch}',
        'user': {
          'businessName': businessName.trim(),
          'contactPerson': contactPerson.trim(),
          'phone': phone.trim(),
          'email': email.trim().toLowerCase(),
          'sector': sector,
        },
        'bookings': [],
      };
    }

    final user = (res['user'] as Map<String, dynamic>?) ?? {};
    await saveProfile(TbfExhibitorProfile(
      businessName: (user['businessName'] ?? businessName).toString(),
      contactPerson: (user['contactPerson'] ?? contactPerson).toString(),
      phone: (user['phone'] ?? phone).toString(),
      email: (user['email'] ?? email).toString(),
      sector: (user['sector'] ?? sector).toString(),
    ));

    await PlatformBridge.secureSet('tbf_auth_session_v1', '');
    _isAuthenticated = false;
    _isDemoSession = false;
    _myBookings = [];
    notifyListeners();
  }

  static const String sampleEmail = 'demo@biasharafestival.co.tz';
  static const String samplePhone = '+255712000100';
  static const String samplePassword = 'Demo2026!';

  bool _matchesSampleAccount(String identifier, String secret) {
    final idLower = identifier.trim().toLowerCase();
    final digits = identifier.replaceAll(RegExp(r'\D'), '');
    final idOk = idLower == sampleEmail ||
        (digits.length >= 9 && digits.endsWith('712000100'));
    return idOk && secret == samplePassword;
  }

  Future<void> _activateSampleSession() async {
    await saveProfile(const TbfExhibitorProfile(
      businessName: 'Kilimanjaro Agro Exports Ltd',
      contactPerson: 'Amina Juma',
      phone: samplePhone,
      email: sampleEmail,
      sector: 'Agribusiness & Food Processing',
      tagline: 'Organic Tanzanian Coffee, Spices & Export Packaging',
    ));
    await PlatformBridge.secureSet('tbf_auth_session_v1', 'sample-demo-session');
    _isAuthenticated = true;
    _isDemoSession = true;
    _myBookings = [];
    final sampleBookings = [
      TbfBooking(
        id: 'TBF-BIZ-2026',
        businessName: 'Kilimanjaro Agro Exports Ltd',
        contactPerson: 'Amina Juma',
        phone: samplePhone,
        email: sampleEmail,
        cities: const ['Dar es Salaam'],
        sector: 'Agribusiness & Food Processing',
        packageId: 'standard-booth',
        packageName: 'Standard SME Exhibition Booth (3m x 3m)',
        boothCode: 'B-08',
        totalAmount: 350000,
        status: 'PAID',
        paymentMethod: 'M-Pesa / Selcom',
        tagline: 'Organic Tanzanian Coffee, Spices & Export Packaging',
        createdAt: DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
        paidAt: DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
        localPin: '482910',
      ),
      TbfBooking(
        id: 'TBF-SME-2026',
        businessName: 'Savannah Pure Honey Co',
        contactPerson: 'Amina Juma',
        phone: samplePhone,
        email: sampleEmail,
        cities: const ['Arusha'],
        sector: 'Cosmetics, Fashion & Crafts',
        packageId: 'sme-desk',
        packageName: 'SME Mini Trade Desk',
        boothCode: 'SME-14',
        totalAmount: 150000,
        status: 'PAID',
        paymentMethod: 'Selcom Pay',
        tagline: 'Raw Forest Honey & Natural Beeswax Products',
        createdAt: DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
        paidAt: DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
        localPin: '482910',
      ),
    ];
    _upsertBookings(sampleBookings, overridePin: '482910');
  }

  Future<void> loginAccount({
    required String identifier,
    required String secret,
    String? ref,
  }) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (_localLockedUntilMs > nowMs) {
      final waitSec = ((_localLockedUntilMs - nowMs) / 1000).ceil();
      throw TbfApiException('Too many failed attempts. Wait ${waitSec}s before trying again.', statusCode: 429);
    }
    final idTrim = identifier.trim();
    if (_matchesSampleAccount(idTrim, secret)) {
      _localFailedAttempts = 0;
      await _activateSampleSession();
      return;
    }
    Map<String, dynamic> res;
    try {
      res = await api.mobileLogin(
        identifier: idTrim,
        secret: secret,
        ref: ref,
      );
      _localFailedAttempts = 0;
      _isDemoSession = false;
    } on TbfApiException catch (e) {
      if (e.statusCode != 404) {
        if (e.statusCode == 401) {
          _localFailedAttempts++;
          if (_localFailedAttempts >= 5) {
            _localLockedUntilMs = DateTime.now().millisecondsSinceEpoch + 60000;
            _localFailedAttempts = 0;
          }
        }
        rethrow;
      }
      // Fallback 1: check local registered Keystore account
      final localRaw = await PlatformBridge.secureGet('tbf_local_acct_v1');
      if (localRaw != null && localRaw.isNotEmpty) {
        final m = jsonDecode(localRaw) as Map<String, dynamic>;
        final savedEmail = (m['email'] ?? '').toString();
        final savedPhone = (m['phone'] ?? '').toString();
        final inDigits = idTrim.replaceAll(RegExp(r'\D'), '');
        final matchesId = (idTrim.toLowerCase() == savedEmail) ||
            (inDigits.length >= 9 && savedPhone.endsWith(inDigits.substring(inDigits.length - 9)));
        if (matchesId && _verifyLocalSecret(savedEmail, secret, (m['hash'] ?? '').toString())) {
          _localFailedAttempts = 0;
          _isDemoSession = false;
          await saveProfile(TbfExhibitorProfile(
            businessName: (m['businessName'] ?? '').toString(),
            contactPerson: (m['contactPerson'] ?? '').toString(),
            phone: savedPhone,
            email: savedEmail,
            sector: (m['sector'] ?? 'Biashara & Huduma').toString(),
          ));
          await PlatformBridge.secureSet('tbf_auth_session_v1', 'local-${DateTime.now().millisecondsSinceEpoch}');
          _isAuthenticated = true;
          notifyListeners();
          return;
        }
      }
      // Fallback 2: check existing Booking Email/Phone + 6-digit PIN on remote server
      final isEmail = idTrim.contains('@');
      res = await api.emailOrPhoneLogin(
        email: isEmail ? idTrim : null,
        phone: isEmail ? null : idTrim,
        ref: ref,
        pin: secret.trim(),
      );
      _isDemoSession = false;
    }

    final user = res['user'] as Map<String, dynamic>?;
    final list = <TbfBooking>[];
    if (res['bookings'] is List) {
      for (final raw in (res['bookings'] as List)) {
        if (raw is Map<String, dynamic>) {
          list.add(TbfBooking.fromJson(raw, localPin: RegExp(r'^\d{6}$').hasMatch(secret.trim()) ? secret.trim() : null));
        }
      }
    } else if (res['booking'] is Map<String, dynamic>) {
      list.add(TbfBooking.fromJson(res['booking'] as Map<String, dynamic>, localPin: secret.trim()));
    }

    if (user != null) {
      await saveProfile(TbfExhibitorProfile(
        businessName: (user['businessName'] ?? _profile.businessName).toString(),
        contactPerson: (user['contactPerson'] ?? _profile.contactPerson).toString(),
        phone: (user['phone'] ?? _profile.phone).toString(),
        email: (user['email'] ?? _profile.email).toString(),
        sector: (user['sector'] ?? _profile.sector).toString(),
      ));
    } else if (list.isNotEmpty) {
      final first = list.first;
      await saveProfile(TbfExhibitorProfile(
        contactPerson: first.contactPerson != '-' ? first.contactPerson : _profile.contactPerson,
        phone: first.phone != '-' && !first.phone.contains('*') ? first.phone : _profile.phone,
        email: first.email != '-' && !first.email.contains('*') ? first.email : _profile.email,
        businessName: first.businessName,
        sector: first.sector,
        tagline: first.tagline,
      ));
    }

    final tok = (res['token'] ?? 'auth-ok').toString();
    await PlatformBridge.secureSet('tbf_auth_session_v1', tok);
    _isAuthenticated = true;
    _isDemoSession = false;
    _myBookings = [];
    if (list.isNotEmpty) {
      _upsertBookings(list, overridePin: RegExp(r'^\d{6}$').hasMatch(secret.trim()) ? secret.trim() : null);
    } else {
      notifyListeners();
    }
  }

  Future<void> _persistBookings() async {
    final jsonList = _myBookings.map((b) => b.toJson()).toList();
    final pins = <String, String>{};
    for (final b in _myBookings) {
      if (b.localPin != null && b.localPin!.isNotEmpty) {
        pins[b.id] = b.localPin!;
      }
    }
    await PlatformBridge.secureSet('tbf_saved_bookings_v1', jsonEncode(jsonList));
    await PlatformBridge.secureSet('tbf_saved_pins_v1', jsonEncode(pins));
  }

  void _upsertBookings(List<TbfBooking> incoming, {String? overridePin}) {
    for (final item in incoming) {
      final pin = overridePin ?? item.localPin ?? _existingPinFor(item.id);
      final withPin = item.copyWith(localPin: pin);
      final idx = _myBookings.indexWhere((x) => x.id == item.id);
      if (idx >= 0) {
        _myBookings[idx] = withPin;
      } else {
        _myBookings.insert(0, withPin);
      }
    }
    if (incoming.isNotEmpty) {
      _activeMyBookingId = incoming.first.id;
    }
    notifyListeners();
    unawaited(_persistBookings());
    _syncPolling();
  }

  String? _existingPinFor(String bookingId) {
    for (final b in _myBookings) {
      if (b.id == bookingId) return b.localPin;
    }
    return null;
  }

  void toggleCartBooth(String boothCode) {
    final code = boothCode.toUpperCase();
    final existingIdx = _cart.indexWhere((x) => x.boothCode == code);
    if (existingIdx >= 0) {
      _cart.removeAt(existingIdx);
      notifyListeners();
      return;
    }
    if (_cart.length >= 5) {
      return;
    }
    final prefix = code.split('-').first;
    final pkg = packageForPrefix(prefix);
    _cart.add(TbfCartItem(
      boothCode: code,
      packageId: pkg.id,
      packageName: pkg.localizedName(_lang),
      unitPrice: pkg.price,
      businessName: _profile.businessName.isNotEmpty ? _profile.businessName : '',
      sector: _profile.sector.isNotEmpty ? _profile.sector : kTbfSectors.first,
      tagline: _profile.tagline.isNotEmpty
          ? _profile.tagline
          : 'Bidhaa na huduma bora kwa wateja na wawekezaji mikoani.',
    ));
    notifyListeners();
  }

  void updateCartItem(int index, {String? businessName, String? sector, String? tagline}) {
    if (index < 0 || index >= _cart.length) return;
    _cart[index] = _cart[index].copyWith(
      businessName: businessName,
      sector: sector,
      tagline: tagline,
    );
    notifyListeners();
  }

  void removeCartItem(String boothCode) {
    _cart.removeWhere((x) => x.boothCode == boothCode.toUpperCase());
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    notifyListeners();
  }

  Future<Map<String, dynamic>> submitBookingsCheckout({
    required List<TbfCartItem> items,
    required String contactPerson,
    required String phone,
    required String email,
    required List<String> cities,
    required String paymentMethod,
    required String clientRequestId,
  }) async {
    await saveProfile(TbfExhibitorProfile(
      contactPerson: contactPerson,
      phone: phone,
      email: email,
      businessName: items.isNotEmpty ? items.first.businessName : _profile.businessName,
      sector: items.isNotEmpty ? items.first.sector : _profile.sector,
      tagline: items.isNotEmpty ? items.first.tagline : _profile.tagline,
    ));

    String? reuseRef;
    String? reusePin;
    for (final existing in _myBookings) {
      if (existing.localPin != null && existing.localPin!.length == 6) {
        reuseRef = existing.id;
        reusePin = existing.localPin;
        break;
      }
    }

    Map<String, dynamic> res;
    if (items.length == 1) {
      final item = items.first;
      res = await api.createBooking(
        businessName: item.businessName,
        contactPerson: contactPerson,
        phone: phone,
        email: email,
        boothCode: item.boothCode,
        cities: cities,
        sector: item.sector,
        packageId: item.packageId,
        packageName: item.packageName,
        tagline: item.tagline,
        paymentMethod: paymentMethod,
        clientRequestId: clientRequestId,
        reusePinRef: reuseRef,
        reusePin: reusePin,
      );
    } else {
      try {
        res = await api.createBatchBooking(
          items: items
              .map((e) => {
                    'boothCode': e.boothCode,
                    'businessName': e.businessName,
                    'sector': e.sector,
                    'packageId': e.packageId,
                    'packageName': e.packageName,
                    'tagline': e.tagline,
                  })
              .toList(),
          contactPerson: contactPerson,
          phone: phone,
          email: email,
          cities: cities,
          paymentMethod: paymentMethod,
          clientRequestId: clientRequestId,
          reusePinRef: reuseRef,
          reusePin: reusePin,
        );
      } on TbfApiException catch (e) {
        if (e.statusCode != 404) rethrow;
        final seqBookings = <Map<String, dynamic>>[];
        Map<String, dynamic> lastRes = {};
        String? firstPin = reusePin;
        String? firstRef = reuseRef;
        for (var i = 0; i < items.length; i++) {
          final item = items[i];
          final single = await api.createBooking(
            businessName: item.businessName,
            contactPerson: contactPerson,
            phone: phone,
            email: email,
            boothCode: item.boothCode,
            cities: cities,
            sector: item.sector,
            packageId: item.packageId,
            packageName: item.packageName,
            tagline: item.tagline,
            paymentMethod: paymentMethod,
            clientRequestId: '$clientRequestId-$i',
            reusePinRef: firstRef,
            reusePin: firstPin,
          );
          lastRes = single;
          if (single['booking'] is Map<String, dynamic>) {
            final bk = single['booking'] as Map<String, dynamic>;
            seqBookings.add(bk);
            firstRef ??= bk['id']?.toString();
          }
          if (single['accessPin'] != null && firstPin == null) {
            firstPin = single['accessPin']?.toString();
          }
        }
        res = {
          ...lastRes,
          'bookings': seqBookings,
          'accessPin': ?firstPin,
        };
      }
    }

    if (res['db'] is Map<String, dynamic>) {
      _applyPublicDb(res['db'] as Map<String, dynamic>);
    }
    final pin = res['accessPin']?.toString();
    final created = <TbfBooking>[];
    if (res['bookings'] is List) {
      for (final raw in (res['bookings'] as List)) {
        if (raw is Map<String, dynamic>) {
          created.add(TbfBooking.fromJson(raw, localPin: pin));
        }
      }
    } else if (res['booking'] is Map<String, dynamic>) {
      created.add(TbfBooking.fromJson(res['booking'] as Map<String, dynamic>, localPin: pin));
    }
    _cart.clear();
    _upsertBookings(created, overridePin: pin);
    return res;
  }

  Future<void> signInWithPin({
    required String emailOrPhone,
    required String pin,
    String? ref,
  }) async {
    final trimmed = emailOrPhone.trim();
    final isEmail = trimmed.contains('@');
    final res = await api.emailOrPhoneLogin(
      email: isEmail ? trimmed : null,
      phone: isEmail ? null : trimmed,
      ref: ref,
      pin: pin.trim(),
    );
    final list = <TbfBooking>[];
    if (res['bookings'] is List) {
      for (final raw in (res['bookings'] as List)) {
        if (raw is Map<String, dynamic>) {
          list.add(TbfBooking.fromJson(raw, localPin: pin.trim()));
        }
      }
    } else if (res['booking'] is Map<String, dynamic>) {
      list.add(TbfBooking.fromJson(res['booking'] as Map<String, dynamic>, localPin: pin.trim()));
    }
    if (list.isNotEmpty) {
      final first = list.first;
      await saveProfile(TbfExhibitorProfile(
        contactPerson: first.contactPerson != '-' ? first.contactPerson : _profile.contactPerson,
        phone: first.phone != '-' && !first.phone.contains('*') ? first.phone : _profile.phone,
        email: first.email != '-' && !first.email.contains('*') ? first.email : _profile.email,
        businessName: first.businessName,
        sector: first.sector,
        tagline: first.tagline,
      ));
      _upsertBookings(list, overridePin: pin.trim());
    }
  }

  Future<void> lookupByRef({
    required String ref,
    required String emailOrPhone,
    required String pin,
  }) async {
    final trimmed = emailOrPhone.trim();
    final isEmail = trimmed.contains('@');
    final res = await api.lookupBooking(
      ref: ref,
      email: isEmail ? trimmed : null,
      phone: isEmail ? null : trimmed,
      pin: pin.trim(),
    );
    if (res['db'] is Map<String, dynamic>) {
      _applyPublicDb(res['db'] as Map<String, dynamic>);
    }
    final list = <TbfBooking>[];
    if (res['bookings'] is List) {
      for (final raw in (res['bookings'] as List)) {
        if (raw is Map<String, dynamic>) {
          list.add(TbfBooking.fromJson(raw, localPin: pin.trim()));
        }
      }
    } else if (res['booking'] is Map<String, dynamic>) {
      list.add(TbfBooking.fromJson(res['booking'] as Map<String, dynamic>, localPin: pin.trim()));
    }
    _upsertBookings(list, overridePin: pin.trim());
  }

  Future<void> refreshActiveBookingStatus() async {
    final b = activeBooking;
    if (b == null) return;
    final contact = b.email.contains('@') && !b.email.contains('*')
        ? b.email
        : (!b.phone.contains('*') && b.phone.length >= 9 ? b.phone : _profile.email.isNotEmpty ? _profile.email : _profile.phone);
    if (contact.isEmpty) return;
    try {
      final res = await api.lookupBooking(
        ref: b.id,
        email: contact.contains('@') ? contact : null,
        phone: contact.contains('@') ? null : contact,
        pin: b.localPin,
      );
      if (res['db'] is Map<String, dynamic>) {
        _applyPublicDb(res['db'] as Map<String, dynamic>);
      }
      final outcome = (res['livePaymentStatus'] ?? '').toString().toUpperCase().trim();
      final gwMsg = (res['gatewayMessage'] ?? '').toString().trim();
      final lowerGw = gwMsg.toLowerCase();
      if (outcome == 'PAID') {
        _lastGatewayFeedback = null;
      } else if (outcome == 'INSUFFICIENT_FUNDS') {
        _lastGatewayFeedback = str.tr(
          'Muamala umefeli: Salio halitoshi kwenye laini yako ya simu.',
          'Transaction failed: Insufficient funds on your mobile wallet.',
          '交易失败：您的移动钱包余额不足。',
        );
      } else if (outcome == 'CANCELLED') {
        _lastGatewayFeedback = str.tr(
          'Muamala umefeli: Ombi la malipo lilikatishwa.',
          'Transaction failed: Payment request was cancelled.',
          '交易失败：支付请求已取消。',
        );
      } else if (outcome == 'FAILED') {
        _lastGatewayFeedback = str.tr(
          'Muamala umefeli: Malipo hayajakamilika au muda umeisha.',
          'Transaction failed: Payment declined or timed out.',
          '交易失败：付款被拒绝或已超时。',
        );
      } else if (gwMsg.isNotEmpty &&
          !lowerGw.contains('order fetch') &&
          !lowerGw.contains('pending')) {
        _lastGatewayFeedback = gwMsg;
      } else {
        _lastGatewayFeedback = null;
      }
      final updated = <TbfBooking>[];
      if (res['bookings'] is List) {
        for (final raw in (res['bookings'] as List)) {
          if (raw is Map<String, dynamic>) {
            updated.add(TbfBooking.fromJson(raw, localPin: b.localPin));
          }
        }
      } else if (res['booking'] is Map<String, dynamic>) {
        updated.add(TbfBooking.fromJson(res['booking'] as Map<String, dynamic>, localPin: b.localPin));
      }
      if (updated.isNotEmpty) {
        _upsertBookings(updated, overridePin: b.localPin);
      }
    } catch (_) {}
  }

  Future<void> cancelBooking(TbfBooking b) async {
    final contact = b.email.contains('@') && !b.email.contains('*') ? b.email : b.phone;
    final res = await api.manageBooking(
      action: 'cancel',
      ref: b.id,
      contact: contact,
      pin: b.localPin,
      manageToken: b.manageToken,
    );
    if (res['db'] is Map<String, dynamic>) {
      _applyPublicDb(res['db'] as Map<String, dynamic>);
    }
    _myBookings.removeWhere((x) => x.id == b.id);
    _activeMyBookingId = _myBookings.isNotEmpty ? _myBookings.first.id : null;
    notifyListeners();
    await _persistBookings();
    _syncPolling();
  }

  Future<void> dismissBooking(String bookingId) async {
    _myBookings.removeWhere((x) => x.id == bookingId);
    _activeMyBookingId = _myBookings.isNotEmpty ? _myBookings.first.id : null;
    _lastGatewayFeedback = null;
    notifyListeners();
    await _persistBookings();
    _syncPolling();
  }

  Future<void> signOutExhibitor() async {
    _myBookings = [];
    _activeMyBookingId = null;
    _lastGatewayFeedback = null;
    _isAuthenticated = false;
    _isDemoSession = false;
    _pollTimer?.cancel();
    notifyListeners();
    await PlatformBridge.secureSet('tbf_saved_bookings_v1', '');
    await PlatformBridge.secureSet('tbf_saved_pins_v1', '');
    await PlatformBridge.secureSet('tbf_auth_session_v1', '');
  }

  Future<void> clearAllUserData() async {
    await signOutExhibitor();
    _profile = const TbfExhibitorProfile();
    _cart.clear();
    notifyListeners();
    await PlatformBridge.secureSet('tbf_local_acct_v1', '');
    await PlatformBridge.secureSet('tbf_profile_v1', '');
    await PlatformBridge.secureSet('tbf_device_cookie_v1', '');
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('tbf_profile_v1');
    await prefs.remove('tbf_onboarding_done');
    await prefs.remove('tbf_device_cookie');
  }

  void _syncPolling() {
    _pollTimer?.cancel();
    final hasUnpaid = _myBookings.any((b) => b.isAwaitingPayment);
    if (hasUnpaid) {
      _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
        unawaited(refreshActiveBookingStatus());
      });
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }
}
