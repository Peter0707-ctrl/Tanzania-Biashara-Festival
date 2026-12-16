import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PlatformBridge {
  static const MethodChannel _channel = MethodChannel('tz.co.biasharafestival/platform');

  static Future<String> savePngPass(Uint8List pngBytes, String fileName) async {
    try {
      final res = await _channel.invokeMethod<String>('savePngToGallery', {
        'bytes': pngBytes,
        'fileName': fileName,
      });
      if (res != null && res.isNotEmpty) {
        return res;
      }
    } catch (_) {
      // Fallback for non-Android hosts
    }
    final dir = await getApplicationDocumentsDirectory();
    final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final file = File('${dir.path}/$safeName');
    await file.writeAsBytes(pngBytes, flush: true);
    return file.path;
  }

  /// Stores sensitive data in Android Keystore AES-256-GCM.
  /// Fails closed on Android (never downgrades to plaintext SharedPreferences).
  static Future<void> secureSet(String key, String value) async {
    try {
      await _channel.invokeMethod<bool>('secureSet', {
        'key': key,
        'value': value,
      });
      return;
    } on MissingPluginException {
      if (Platform.isAndroid) {
        rethrow;
      }
      final prefs = await SharedPreferences.getInstance();
      if (value.isEmpty) {
        await prefs.remove('sec_fallback_$key');
      } else {
        await prefs.setString('sec_fallback_$key', value);
      }
    }
  }

  static Future<String?> secureGet(String key) async {
    try {
      final val = await _channel.invokeMethod<String?>('secureGet', {'key': key});
      if (val != null) return val;
      return null;
    } on MissingPluginException {
      if (Platform.isAndroid) {
        return null;
      }
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('sec_fallback_$key');
    }
  }

  static Future<String?> scanQrCode() async {
    return _channel.invokeMethod<String?>('scanQrCode');
  }

  /// Strictly sanitizes scanned QR payloads to defend against QR injection / spoofed URLs.
  static ({String? ref, String? pin}) parseTbfQrPayload(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[\x00-\x1F\x7F<>]'), '').trim();
    if (cleaned.isEmpty || cleaned.length > 512) return (ref: null, pin: null);

    String? rawRef;
    String? rawPin;
    final uri = Uri.tryParse(cleaned);
    if (uri != null && uri.hasScheme) {
      final host = uri.host.toLowerCase();
      final isTrustedHost = host == 'biasharafestival.co.tz' || host.endsWith('.biasharafestival.co.tz');
      if (uri.scheme.toLowerCase() != 'https' || !isTrustedHost) {
        return (ref: null, pin: null);
      }
      rawRef = uri.queryParameters['ref']?.trim().toUpperCase();
      rawPin = uri.queryParameters['pin']?.trim();
      if (uri.fragment.contains('?')) {
        final fragQuery = uri.fragment.split('?').last;
        final params = Uri.splitQueryString(fragQuery);
        rawRef ??= params['ref']?.trim().toUpperCase();
        rawPin ??= params['pin']?.trim();
      }
    } else {
      final match = RegExp(r'^TBF-[A-Z0-9-]{4,24}$', caseSensitive: false).firstMatch(cleaned);
      if (match != null) {
        rawRef = match.group(0)!.toUpperCase();
      }
    }

    final validRef = (rawRef != null && RegExp(r'^TBF-[A-Z0-9-]{4,24}$').hasMatch(rawRef)) ? rawRef : null;
    final validPin = (rawPin != null && RegExp(r'^\d{6}$').hasMatch(rawPin)) ? rawPin : null;
    return (ref: validRef, pin: validPin);
  }
}
