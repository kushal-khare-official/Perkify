import 'dart:convert';

import 'package:flutter/services.dart';

/// Result from the on-device AI engine for a single SMS.
class AiSmsResult {
  final String classification; // personal, promotional, transactional, deal
  final bool hasDeal;
  final AiDealResult? deal;
  final String engine; // gemini_nano, mediapipe_gemma, fallback, none

  AiSmsResult({
    required this.classification,
    required this.hasDeal,
    this.deal,
    this.engine = 'none',
  });

  factory AiSmsResult.fromJson(Map<String, dynamic> json) {
    return AiSmsResult(
      classification: json['classification'] as String? ?? 'personal',
      hasDeal: json['hasDeal'] as bool? ?? false,
      deal: json['deal'] != null
          ? AiDealResult.fromJson(json['deal'] as Map<String, dynamic>)
          : null,
      engine: json['engine'] as String? ?? 'none',
    );
  }

  /// Whether the AI engine was used (not a fallback).
  bool get isAiPowered => engine == 'gemini_nano' || engine == 'mediapipe_gemma';
}

/// Deal data extracted by the AI agent.
class AiDealResult {
  final String brand;
  final String? couponCode;
  final double? discountPercent;
  final double? discountAmount;
  final String? description;
  final String? expiryDate; // ISO 8601 YYYY-MM-DD
  final String category; // shopping, food, travel, etc.
  final int qualityScore; // 0-100

  AiDealResult({
    required this.brand,
    this.couponCode,
    this.discountPercent,
    this.discountAmount,
    this.description,
    this.expiryDate,
    this.category = 'other',
    this.qualityScore = 50,
  });

  factory AiDealResult.fromJson(Map<String, dynamic> json) {
    return AiDealResult(
      brand: json['brand'] as String? ?? 'Unknown',
      couponCode: json['couponCode'] as String?,
      discountPercent: _parseDouble(json['discountPercent']),
      discountAmount: _parseDouble(json['discountAmount']),
      description: json['description'] as String?,
      expiryDate: json['expiryDate'] as String?,
      category: json['category'] as String? ?? 'other',
      qualityScore: (json['qualityScore'] as int?) ?? 50,
    );
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}

/// Flutter-side service that communicates with the native AI engine
/// via platform MethodChannel.
class AiPlatformService {
  static const _channel = MethodChannel('com.perkify/ai');

  /// Initialize the AI engine. Returns the name of the active engine.
  /// One of: "gemini_nano", "mediapipe_gemma", "none".
  static Future<String> initialize() async {
    try {
      final result = await _channel.invokeMethod<String>('initializeAi');
      return result ?? 'none';
    } on PlatformException {
      // Engine unavailable, fallback to keyword-based processing
      return 'none';
    }
  }

  /// Process a single SMS through the AI engine.
  /// Returns structured classification + deal extraction.
  static Future<AiSmsResult> processSms({
    required String sender,
    required String body,
  }) async {
    try {
      final result = await _channel.invokeMethod<String>(
        'processSms',
        {'sender': sender, 'body': body},
      );

      if (result == null) {
        return AiSmsResult(classification: 'personal', hasDeal: false);
      }

      final json = jsonDecode(result) as Map<String, dynamic>;
      return AiSmsResult.fromJson(json);
    } on PlatformException {
      return AiSmsResult(
        classification: 'personal',
        hasDeal: false,
        engine: 'none',
      );
    }
  }

  /// Check if the AI engine is initialized and ready.
  static Future<bool> isReady() async {
    try {
      final result = await _channel.invokeMethod<bool>('isAiReady');
      return result ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Get the name of the currently active AI engine.
  static Future<String> getActiveEngine() async {
    try {
      final result = await _channel.invokeMethod<String>('getActiveEngine');
      return result ?? 'none';
    } on PlatformException {
      return 'none';
    }
  }
}
