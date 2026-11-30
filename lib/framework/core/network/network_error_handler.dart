import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:kawula_pos/framework/core/exceptions/api_exception.dart';
import 'package:kawula_pos/framework/core/network/platform_network_exception.dart';
import 'package:kawula_pos/framework/core/network/timeout_http_client.dart';

enum NetworkErrorKind {
  requestOutcomeUnknown,
  responseTimeout,
  timeout,
  platformNetwork,
  clientFailure,
  httpResponse,
  other,
}

NetworkErrorKind classifyNetworkError(Object error) {
  if (error is RequestOutcomeUnknownException) {
    return NetworkErrorKind.requestOutcomeUnknown;
  }
  if (error is NetworkResponseTimeoutException) {
    return NetworkErrorKind.responseTimeout;
  }
  if (error is TimeoutException) return NetworkErrorKind.timeout;
  if (isPlatformNetworkException(error)) {
    return NetworkErrorKind.platformNetwork;
  }
  if (error is http.ClientException) return NetworkErrorKind.clientFailure;
  if (error is ApiException) return NetworkErrorKind.httpResponse;
  return NetworkErrorKind.other;
}

bool canUseCacheForNetworkError(Object error, {required bool readOnlyRequest}) {
  return switch (classifyNetworkError(error)) {
    NetworkErrorKind.responseTimeout ||
    NetworkErrorKind.timeout ||
    NetworkErrorKind.platformNetwork => true,
    NetworkErrorKind.clientFailure => readOnlyRequest,
    NetworkErrorKind.requestOutcomeUnknown ||
    NetworkErrorKind.httpResponse ||
    NetworkErrorKind.other => false,
  };
}

String userFacingErrorMessage(Object error) {
  if (error is RequestOutcomeUnknownException) {
    return error.message;
  }
  if (error is NetworkResponseTimeoutException || error is TimeoutException) {
    return 'Koneksi terlalu lama. Silakan coba lagi.';
  }
  if (error is SocketException) {
    return 'Tidak ada koneksi internet. Periksa jaringan kamu.';
  }
  if (error is HandshakeException) {
    return 'Server sedang tidak dapat dihubungi. Coba beberapa saat lagi.';
  }
  if (error is http.ClientException) {
    return 'Server sedang tidak dapat dihubungi. Coba beberapa saat lagi.';
  }
  if (error is ApiException) {
    return _apiErrorMessage(error);
  }
  if (error is FormatException) {
    return 'Data yang diterima tidak valid. Muat ulang lalu coba lagi.';
  }

  return _messageFromText(error is String ? error : error.toString());
}

String _apiErrorMessage(ApiException error) {
  final message = error.message.trim();
  final safeMessage = _safeMessage(message);
  final lowerMessage = message.toLowerCase();
  final statusCode = error.statusCode;

  if (_isPinRejection(lowerMessage)) {
    return 'PIN yang dimasukkan salah. Silakan coba lagi.';
  }

  if (statusCode == null) {
    return safeMessage ?? 'Terjadi kesalahan. Silakan coba lagi.';
  }

  return switch (statusCode) {
    400 => safeMessage ?? 'Data yang dikirim belum benar. Periksa kembali.',
    401 =>
      _isCredentialRejection(lowerMessage)
          ? 'Email atau kata sandi tidak sesuai.'
          : 'Sesi kamu telah berakhir. Silakan login kembali.',
    403 => 'Kamu tidak memiliki akses untuk melakukan tindakan ini.',
    404 => 'Data yang diminta tidak ditemukan.',
    408 || 504 => 'Koneksi terlalu lama. Silakan coba lagi.',
    409 => safeMessage ?? 'Data sudah berubah. Muat ulang lalu coba lagi.',
    422 => safeMessage ?? 'Periksa kembali data yang dimasukkan.',
    429 => 'Terlalu banyak permintaan. Silakan coba beberapa saat lagi.',
    >= 500 => 'Server sedang tidak dapat dihubungi. Coba beberapa saat lagi.',
    _ => safeMessage ?? 'Terjadi kesalahan. Silakan coba lagi.',
  };
}

String? _safeMessage(String message) {
  final trimmed = message.trim();
  final knownMessage = _knownBusinessMessage(trimmed);
  if (knownMessage != null) return knownMessage;
  if (trimmed.isEmpty || _looksTechnical(trimmed)) return null;
  return trimmed;
}

String _messageFromText(String message) {
  final normalized = message.toLowerCase();
  final knownMessage = _knownBusinessMessage(message);
  if (knownMessage != null) return knownMessage;
  if (normalized.startsWith('bad state:')) {
    return 'Terjadi kesalahan teknis. Silakan coba lagi.';
  }
  if (normalized.contains('timeout') || normalized.contains('timed out')) {
    return 'Koneksi terlalu lama. Silakan coba lagi.';
  }
  if (normalized.contains('socketexception') ||
      normalized.contains('network is unreachable') ||
      normalized.contains('no address associated') ||
      normalized.contains('failed host lookup')) {
    return 'Tidak ada koneksi internet. Periksa jaringan kamu.';
  }
  if (normalized.contains('clientexception') ||
      normalized.contains('handshakeexception')) {
    return 'Server sedang tidak dapat dihubungi. Coba beberapa saat lagi.';
  }
  if (normalized.contains('permission') ||
      normalized.contains('photo_access_denied') ||
      normalized.contains('camera_access_denied')) {
    return 'Izinkan akses foto di pengaturan perangkat, lalu coba lagi.';
  }
  if (normalized.contains('sqlite') ||
      normalized.contains('drift') ||
      normalized.contains('databaseexception') ||
      normalized.contains('sqlstate') ||
      normalized.contains('pdoexception')) {
    return 'Data offline tidak dapat diakses. Silakan coba lagi.';
  }
  if (normalized.contains('formatexception')) {
    return 'Data yang diterima tidak valid. Muat ulang lalu coba lagi.';
  }
  if (normalized.contains('unauthorized')) {
    return 'Sesi kamu telah berakhir. Silakan login kembali.';
  }
  if (normalized.contains('forbidden')) {
    return 'Kamu tidak memiliki akses untuk melakukan tindakan ini.';
  }
  if (normalized.contains('not found')) {
    return 'Data yang diminta tidak ditemukan.';
  }
  if (normalized.contains('internal server error') ||
      normalized.contains('server error') ||
      normalized.contains('service unavailable') ||
      normalized.contains('connection refused') ||
      normalized.contains('connection reset')) {
    return 'Server sedang tidak dapat dihubungi. Coba beberapa saat lagi.';
  }
  return _safeMessage(message) ?? 'Terjadi kesalahan. Silakan coba lagi.';
}

String? _knownBusinessMessage(String message) {
  if (message.isEmpty) return null;
  final normalized = message.toLowerCase();
  if (_isPinRejection(normalized)) {
    return 'PIN yang dimasukkan salah. Silakan coba lagi.';
  }
  if (normalized.contains('sesi') &&
      (normalized.contains('berakhir') ||
          normalized.contains('kedaluwarsa') ||
          normalized.contains('expired'))) {
    return 'Sesi kamu telah berakhir. Silakan login kembali.';
  }
  if (normalized.contains('invalid input') ||
      normalized.contains('validation failed')) {
    return 'Data yang dikirim belum benar. Periksa kembali.';
  }
  if (normalized.contains('needs_reconciliation') ||
      normalized.contains('menunggu pencocokan') ||
      normalized.contains('perlu pencocokan')) {
    return 'Transaksi offline perlu dicocokkan oleh Admin sebelum diproses.';
  }
  if (normalized.contains('shift aktif server belum dapat diverifikasi')) {
    return 'Shift aktif belum dapat diverifikasi. Periksa koneksi lalu coba lagi.';
  }
  if (normalized.contains('shift') &&
      (normalized.contains('belum dibuka') ||
          normalized.contains('tidak aktif'))) {
    return 'Shift belum dibuka. Buka shift terlebih dahulu.';
  }
  if (normalized.contains('keranjang') && normalized.contains('kosong')) {
    return 'Keranjang masih kosong.';
  }
  if (normalized.contains('stok') &&
      (normalized.contains('tidak mencukupi') ||
          normalized.contains('tidak cukup') ||
          normalized.contains('habis'))) {
    return _looksTechnical(message) ? 'Stok tidak mencukupi.' : message;
  }
  if (normalized.contains('outlet') &&
      (normalized.contains('tidak tersedia') ||
          normalized.contains('belum tersedia'))) {
    return 'Outlet tidak tersedia. Pilih outlet lain lalu coba lagi.';
  }
  return null;
}

bool _isPinRejection(String message) =>
    message.contains('pin') &&
    (message.contains('salah') ||
        message.contains('ditolak') ||
        message.contains('rejected'));

bool _isCredentialRejection(String message) =>
    message.contains('credential') ||
    message.contains('kredensial') ||
    (message.contains('email') &&
        (message.contains('password') ||
            message.contains('kata sandi') ||
            message.contains('sandi'))) ||
    (message.contains('password') &&
        (message.contains('salah') || message.contains('invalid')));

bool _looksTechnical(String message) =>
    RegExp(
      r'\b(?:[A-Za-z_]*Exception|StackTrace|SocketException|ClientException|FormatException|SqliteException|DriftException|StateError|TypeError|AssertionError|FlutterError|SQLSTATE|PDOException)\b',
      caseSensitive: false,
    ).hasMatch(message) ||
    RegExp(
      r'https?://|Bearer\s|access[_ -]?token|authorization\s*[:=]',
      caseSensitive: false,
    ).hasMatch(message) ||
    RegExp(
      r'\b(?:password|pin|token|refresh[_ -]?token)\s*[:=]\s*\S+',
      caseSensitive: false,
    ).hasMatch(message) ||
    RegExp(
      r'["\x27](?:password|pin|token|access[_ -]?token|refresh[_ -]?token)["\x27]\s*:\s*["\x27]',
      caseSensitive: false,
    ).hasMatch(message) ||
    RegExp(
      r'\b(?:GET|POST|PUT|PATCH|DELETE)\s+\/\S+',
      caseSensitive: false,
    ).hasMatch(message) ||
    RegExp(
      r'\b(?:stack trace|traceback|database error)\b',
      caseSensitive: false,
    ).hasMatch(message) ||
    RegExp(r'(^|\s)#\d+\s').hasMatch(message) ||
    RegExp(
      r'\b(?:SELECT|INSERT|UPDATE|DELETE)\b.*\bFROM\b',
      caseSensitive: false,
    ).hasMatch(message);
