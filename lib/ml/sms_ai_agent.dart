import 'package:perkify/core/constants/categories.dart';
import 'package:perkify/data/models/deal.dart';
import 'package:perkify/data/models/sms_message.dart';
import 'package:perkify/data/models/transaction.dart';
import 'package:perkify/ml/ai_platform_service.dart';

/// Unified on-device AI agent for SMS intelligence.
///
/// Handles classification, deal extraction, category assignment, and quality
/// scoring in a single AI inference call via Gemini Nano or MediaPipe Gemma.
///
/// When no AI engine is available (e.g. unsupported device), falls back to
/// lightweight keyword/regex heuristics that are inlined here as private
/// methods — there are no standalone dictionary classes.
class SmsAiAgent {
  bool _aiReady = false;
  String _activeEngine = 'none';

  /// Initialize the underlying AI engine. Call once at app startup.
  Future<void> initialize() async {
    _activeEngine = await AiPlatformService.initialize();
    _aiReady = _activeEngine != 'none';
  }

  /// Whether the AI engine is loaded and ready.
  bool get isAiReady => _aiReady;

  /// Name of the active engine: `gemini_nano`, `mediapipe_gemma`, or `none`.
  String get activeEngine => _activeEngine;

  // ---------------------------------------------------------------------------
  // Public API
  // ---------------------------------------------------------------------------

  /// Analyse a single SMS and return a complete [SmsAnalysisResult].
  ///
  /// AI path: one inference call → classification + deal extraction + scoring.
  /// Fallback path: keyword classification → regex extraction → keyword category.
  Future<SmsAnalysisResult> analyse({
    required String sender,
    required String body,
  }) async {
    if (_aiReady) {
      return _analyseWithAi(sender, body);
    }
    return _analyseWithFallback(sender, body);
  }

  // ---------------------------------------------------------------------------
  // AI path
  // ---------------------------------------------------------------------------

  Future<SmsAnalysisResult> _analyseWithAi(String sender, String body) async {
    final ai = await AiPlatformService.processSms(
      sender: sender,
      body: body,
    );

    final type = _mapClassification(ai.classification);

    Deal? deal;
    if (ai.hasDeal && ai.deal != null) {
      final d = ai.deal!;
      deal = Deal(
        brand: d.brand,
        couponCode: d.couponCode,
        discountPercent: d.discountPercent,
        discountAmount: d.discountAmount,
        description: d.description,
        expiryDate: _parseIsoDate(d.expiryDate),
        category: _mapCategory(d.category),
        qualityScore: d.qualityScore,
        createdAt: DateTime.now(),
      );
    }

    // Always attempt transaction extraction for corporate senders,
    // even when AI is used for classification, because the on-device
    // LLM may not return structured transaction data reliably.
    TransactionExtraction? txn;
    if (isCorporateSender(sender)) {
      txn = _extractTransactionFallback(body, sender);
    }

    return SmsAnalysisResult(
      type: type,
      deal: deal,
      transaction: txn,
      engine: ai.engine,
    );
  }

  // ---------------------------------------------------------------------------
  // Fallback path — keyword / regex heuristics (no dictionaries elsewhere)
  // ---------------------------------------------------------------------------

  SmsAnalysisResult _analyseWithFallback(String sender, String body) {
    final type = _classifyFallback(sender, body);
    Deal? deal;
    TransactionExtraction? txn;

    if (type == MessageType.deal || type == MessageType.promotional) {
      deal = _extractDealFallback(body, sender);
    }

    // Try transaction extraction on ALL corporate-sender messages,
    // not just those classified as transactional. Bank SMS can be
    // classified as promotional (cashback offers that are also debits)
    // or even personal if the heuristic scores are close.
    if (isCorporateSender(sender)) {
      txn = _extractTransactionFallback(body, sender);
    }

    return SmsAnalysisResult(
      type: type,
      deal: deal,
      transaction: txn,
      engine: 'none',
    );
  }

  // ---- Sender heuristic -----------------------------------------------------

  /// Returns `true` if the sender looks like a corporate / shortcode sender
  /// rather than a personal phone number.
  ///
  /// Corporate SMS senders (especially in India) are alphanumeric shortcodes
  /// like `VM-AMZN`, `AD-FLIPKRT`, `HDFCBK`, `IDFCFB`, etc.
  /// Personal numbers are all-digits (optionally prefixed with `+`).
  static bool isCorporateSender(String sender) {
    final trimmed = sender.trim();
    if (trimmed.isEmpty) return false;

    // Strip leading + and country code digits, then check for letters.
    // A personal number is purely digits (with optional + or - separators).
    // If any letter appears, it's a corporate / branded sender.
    return RegExp(r'[a-zA-Z]').hasMatch(trimmed);
  }

  // ---- Classification (keyword scoring) ------------------------------------

  MessageType _classifyFallback(String sender, String body) {
    final lower = body.toLowerCase();
    int promoScore = 0, txnScore = 0, dealScore = 0;

    // Sender format is a strong signal: alphanumeric senders are never personal.
    final corporateSender = isCorporateSender(sender);

    for (final kw in _promoKeywords) {
      if (lower.contains(kw)) promoScore++;
    }
    for (final kw in _transactionalKeywords) {
      if (lower.contains(kw)) txnScore++;
    }
    for (final kw in _dealKeywords) {
      if (lower.contains(kw)) dealScore++;
    }

    if (RegExp(r'https?://|bit\.ly|goo\.gl|t\.co').hasMatch(lower)) {
      promoScore += 2;
    }
    if (RegExp(r'\b(?=[A-Z0-9]*[A-Z])[A-Z0-9]{4,15}\b').hasMatch(body) &&
        dealScore > 0) {
      dealScore += 2;
    }
    if (RegExp(
      r'\d+\s*%\s*(off|discount)|rs\.?\s*\d+\s*(off|discount|cashback)',
      caseSensitive: false,
    ).hasMatch(body)) {
      dealScore += 3;
    }

    if (txnScore >= 2 && txnScore >= dealScore) return MessageType.transactional;
    if (dealScore >= 3) return MessageType.deal;
    if (txnScore >= 2) return MessageType.transactional;
    if (promoScore >= 2) return MessageType.promotional;

    // If the sender is a corporate shortcode but no keywords matched strongly,
    // classify as promotional rather than personal.
    if (corporateSender) return MessageType.promotional;

    return MessageType.personal;
  }

  // ---- Deal extraction (regex) ---------------------------------------------

  Deal? _extractDealFallback(String body, String sender) {
    final coupon = _extractCoupon(body);
    final pct = _extractPct(body);
    final flat = _extractFlat(body);
    if (coupon == null && pct == null && flat == null) return null;

    return Deal(
      brand: _extractBrand(sender),
      couponCode: coupon,
      discountPercent: pct,
      discountAmount: flat,
      description: _extractDescription(body),
      expiryDate: _extractExpiry(body),
      category: _classifyCategoryFallback(body, sender),
      qualityScore: _estimateQuality(pct: pct, flat: flat, coupon: coupon),
      createdAt: DateTime.now(),
    );
  }

  String? _extractCoupon(String body) {
    final patterns = [
      RegExp(
        r'(?:use\s+code|apply\s+code|code\s*[:\-]|coupon\s*[:\-]?|promo\s*[:\-]?|voucher\s*[:\-]?)\s+([A-Z0-9]{3,20})',
        caseSensitive: false,
      ),
      RegExp(r'code\s+([A-Z][A-Z0-9]{2,19})\b', caseSensitive: false),
      RegExp(r'(?:get|flat|extra|avail)\s+.*?\b([A-Z][A-Z0-9]{3,14})\b'),
    ];
    for (final p in patterns) {
      final m = p.firstMatch(body);
      if (m != null) {
        final c = m.group(1);
        if (c != null && c.length >= 3 && !_falsePositiveCodes.contains(c.toUpperCase())) {
          return c.toUpperCase();
        }
      }
    }
    return null;
  }

  double? _extractPct(String body) {
    final m = RegExp(r'(\d+(?:\.\d+)?)\s*%\s*(?:off|discount|cashback)',
            caseSensitive: false)
        .firstMatch(body);
    if (m != null) return double.tryParse(m.group(1) ?? '');
    final f = RegExp(r'flat\s+(\d+(?:\.\d+)?)\s*%', caseSensitive: false)
        .firstMatch(body);
    if (f != null) return double.tryParse(f.group(1) ?? '');
    return null;
  }

  double? _extractFlat(String body) {
    for (final p in [
      RegExp(r'(?:rs\.?|inr|₹)\s*(\d+(?:,\d+)?)\s*(?:off|discount|cashback)',
          caseSensitive: false),
      RegExp(r'flat\s+(?:rs\.?|inr|₹)\s*(\d+(?:,\d+)?)',
          caseSensitive: false),
      RegExp(r'save\s+(?:rs\.?|inr|₹)\s*(\d+(?:,\d+)?)',
          caseSensitive: false),
    ]) {
      final m = p.firstMatch(body);
      if (m != null) {
        return double.tryParse(m.group(1)?.replaceAll(',', '') ?? '');
      }
    }
    return null;
  }

  DateTime? _extractExpiry(String body) {
    final now = DateTime.now();
    final numP = RegExp(
      r'(?:valid\s+till|expires?\s+(?:on)?|expiry|last\s+date)[:\s]*(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2,4})',
      caseSensitive: false,
    ).firstMatch(body);
    if (numP != null) {
      final d = int.tryParse(numP.group(1) ?? '') ?? 1;
      final mo = int.tryParse(numP.group(2) ?? '') ?? 1;
      var y = int.tryParse(numP.group(3) ?? '') ?? now.year;
      if (y < 100) y += 2000;
      try { return DateTime(y, mo, d); } catch (_) {}
    }
    final txtP = RegExp(
      r'(?:valid\s+till|expires?\s+(?:on)?)[:\s]*(\d{1,2})\s+(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)\w*\s*(\d{2,4})?',
      caseSensitive: false,
    ).firstMatch(body);
    if (txtP != null) {
      final d = int.tryParse(txtP.group(1) ?? '') ?? 1;
      final mo = _monthMap[txtP.group(2)?.toLowerCase()] ?? 1;
      var y = int.tryParse(txtP.group(3) ?? '') ?? now.year;
      if (y < 100) y += 2000;
      try { return DateTime(y, mo, d); } catch (_) {}
    }
    final dur = RegExp(r'(?:valid\s+for|next)\s+(\d+)\s*(day|hour|hr)',
            caseSensitive: false)
        .firstMatch(body);
    if (dur != null) {
      final n = int.tryParse(dur.group(1) ?? '') ?? 0;
      final u = (dur.group(2) ?? '').toLowerCase();
      if (u.startsWith('day')) return now.add(Duration(days: n));
      if (u.startsWith('hour') || u.startsWith('hr')) {
        return now.add(Duration(hours: n));
      }
    }
    if (RegExp(r'today\s+only|tonight\s+only', caseSensitive: false)
        .hasMatch(body)) {
      return DateTime(now.year, now.month, now.day, 23, 59, 59);
    }
    return null;
  }

  String _extractBrand(String sender) {
    final clean =
        sender.replaceAll(RegExp(r'^[A-Z]{2}-', caseSensitive: false), '');
    final upper = clean.toUpperCase();
    for (final e in _brandMap.entries) {
      if (upper.contains(e.key)) return e.value;
    }
    return clean.isNotEmpty ? clean : 'Unknown';
  }

  String? _extractDescription(String body) {
    final c = body.replaceAll(RegExp(r'\s+'), ' ').trim();
    return c.length <= 80 ? c : '${c.substring(0, 77)}...';
  }

  // ---- Category classification (keyword scoring) ---------------------------

  DealCategory _classifyCategoryFallback(String body, String sender) {
    final lower = '${body.toLowerCase()} ${sender.toLowerCase()}';
    int bestScore = 0;
    DealCategory best = DealCategory.other;

    for (final entry in _categoryKeywords.entries) {
      int score = 0;
      for (final kw in entry.value) {
        if (lower.contains(kw)) score++;
      }
      if (score > bestScore) {
        bestScore = score;
        best = entry.key;
      }
    }
    return best;
  }

  // ---- Quality estimation (heuristic, used only in fallback) ---------------

  int _estimateQuality({double? pct, double? flat, String? coupon}) {
    int score = 40; // baseline
    if (pct != null) {
      if (pct >= 50) {
        score += 35;
      } else if (pct >= 30) {
        score += 25;
      } else if (pct >= 10) {
        score += 15;
      }
    }
    if (flat != null) {
      if (flat >= 500) {
        score += 30;
      } else if (flat >= 200) {
        score += 20;
      } else if (flat >= 50) {
        score += 10;
      }
    }
    if (coupon != null) score += 5; // having a code adds some value
    return score.clamp(0, 100);
  }

  // ---- Transaction extraction (regex, used in fallback) ---------------------

  TransactionExtraction? _extractTransactionFallback(
    String body,
    String sender,
  ) {
    final lower = body.toLowerCase();

    // Skip OTPs and delivery updates - they aren't financial transactions
    if (RegExp(r'\botp\b|verification code|one time password', caseSensitive: false)
        .hasMatch(lower)) {
      return null;
    }
    if (RegExp(r'delivered|dispatched|shipped|out for delivery|tracking', caseSensitive: false)
        .hasMatch(lower) &&
        !RegExp(r'debited|credited|paid|payment', caseSensitive: false).hasMatch(lower)) {
      return null;
    }
    // Skip declined transactions — no money actually moved
    if (RegExp(r'declined|failed|unsuccessful|rejected', caseSensitive: false)
        .hasMatch(lower) &&
        !RegExp(r'debited|credited', caseSensitive: false).hasMatch(lower)) {
      return null;
    }

    // Determine transaction type: debit, credit, investment, or investment withdrawal
    final isInvestmentWithdrawal = RegExp(
      r'redemption|redeemed|units\s+sold|units\s+redeemed|maturity|fd\s+matured|'
      r'fd\s+withdrawal|mf\s+redemption|withdrawal\s+request|payout|encashment|'
      r'liquidation|sell\s+order',
      caseSensitive: false,
    ).hasMatch(lower);
    final isInvestment = !isInvestmentWithdrawal && RegExp(
      r'\bsip\b|mutual fund|mf purchase|units? allotted|\bnav\b|folio|invested|investment|'
      r'fd booked|fixed deposit|recurring deposit|\brd\b|stocks?|shares?\s+(?:bought|purchased)|'
      r'groww|zerodha|upstox|kuvera|coin\s+by|smallcase|ppf|nps|elss',
      caseSensitive: false,
    ).hasMatch(lower);
    final hasCardContext = RegExp(
      r'credit\s*card|card\s+(?:no|number|ending|xx)|(?:^|\s)cc\s',
      caseSensitive: false,
    ).hasMatch(lower);
    final isCreditCardBill = RegExp(
      r'credit\s+card\s+(?:bill|payment|due)|cc\s+bill|card\s+bill\s+payment|card\s+outstanding',
      caseSensitive: false,
    ).hasMatch(lower) ||
    (hasCardContext && RegExp(
      r'statement\s+balance|min(?:imum)?\s+due|total\s+due|amount\s+due',
      caseSensitive: false,
    ).hasMatch(lower));
    final isDebit = RegExp(r'debited|spent|paid|charged|deducted|purchase', caseSensitive: false)
        .hasMatch(lower);
    final isCredit = RegExp(r'credited|received|refund|cashback.*credited|salary|bonus', caseSensitive: false)
        .hasMatch(lower);
    if (!isDebit && !isCredit && !isInvestment && !isInvestmentWithdrawal) return null;

    // Extract amount
    double? amount;
    for (final p in [
      RegExp(r'(?:rs\.?|inr|₹)\s*([\d,]+(?:\.\d{1,2})?)', caseSensitive: false),
      RegExp(r'([\d,]+(?:\.\d{1,2})?)\s*(?:rs\.?|inr|₹)', caseSensitive: false),
    ]) {
      final m = p.firstMatch(body);
      if (m != null) {
        amount = double.tryParse(m.group(1)?.replaceAll(',', '') ?? '');
        if (amount != null && amount > 0) break;
      }
    }
    if (amount == null || amount <= 0) return null;

    // Extract account info (last 4 digits)
    String? accountInfo;
    final accMatch = RegExp(r'(?:a/c|acct?|account|card|xx)[\s.*]*(\d{4})',
            caseSensitive: false)
        .firstMatch(body);
    if (accMatch != null) {
      accountInfo = accMatch.group(1);
    }

    // Determine payment method
    String paymentMethod = 'other';
    if (RegExp(r'\bupi\b|google pay|phonepe|paytm|gpay', caseSensitive: false)
        .hasMatch(lower)) {
      paymentMethod = 'upi';
    } else if (RegExp(r'card|visa|mastercard|rupay', caseSensitive: false)
        .hasMatch(lower)) {
      paymentMethod = 'card';
    } else if (RegExp(r'netbanking|neft|imps|rtgs', caseSensitive: false)
        .hasMatch(lower)) {
      paymentMethod = 'netbanking';
    } else if (RegExp(r'wallet', caseSensitive: false).hasMatch(lower)) {
      paymentMethod = 'wallet';
    }

    // Extract merchant
    String merchant = _extractMerchant(body, sender);

    // Categorize spend
    String category = _categorizeSpend(lower, merchant);

    // Determine transaction type
    final String txnType;
    if (isInvestmentWithdrawal) {
      txnType = 'credit';
      category = 'investmentWithdrawal';
    } else if (isInvestment) {
      txnType = 'investment';
      // Override category for investments
      category = 'investments';
    } else if (isCreditCardBill) {
      txnType = 'debit';
      category = 'creditCardBill';
    } else if (isCredit && !isDebit) {
      txnType = 'credit';
      // Detect salary / income
      if (RegExp(r'salary|bonus|stipend|wage', caseSensitive: false).hasMatch(lower)) {
        category = 'salary';
      } else if (RegExp(r'refund', caseSensitive: false).hasMatch(lower)) {
        category = 'shopping'; // refunds go to original spend category or default
      }
    } else {
      txnType = 'debit';
    }

    return TransactionExtraction(
      amount: amount,
      merchant: merchant,
      transactionType: txnType,
      accountInfo: accountInfo,
      paymentMethod: paymentMethod,
      category: category,
    );
  }

  String _extractMerchant(String body, String sender) {
    // Try to extract merchant from "at <merchant>" or "to <merchant>" patterns
    for (final p in [
      RegExp(r"(?:at|to|from|@)\s+([A-Za-z][A-Za-z0-9\s&.']{1,30}?)(?:\s+(?:on|via|ref|upi|card|through)|[.\n])",
          caseSensitive: false),
      RegExp(r'(?:at|to)\s+([A-Za-z][A-Za-z0-9\s]{1,25})', caseSensitive: false),
    ]) {
      final m = p.firstMatch(body);
      if (m != null) {
        final merchant = m.group(1)?.trim();
        if (merchant != null && merchant.length >= 2) {
          return merchant;
        }
      }
    }
    // Fallback to brand map
    return _extractBrand(sender);
  }

  /// User-provided merchant → category overrides (learned from corrections).
  /// Set by the [SmsProcessor] before processing.
  Map<String, int> merchantOverrides = {};

  String _categorizeSpend(String lower, String merchant) {
    // 1. Check user overrides first (AI learning from corrections)
    final merchantLower = merchant.toLowerCase();
    if (merchantOverrides.containsKey(merchantLower)) {
      final idx = merchantOverrides[merchantLower]!;
      if (idx >= 0 && idx < SpendCategory.values.length) {
        return SpendCategory.values[idx].name;
      }
    }

    // 2. Fall back to keyword scoring
    final combined = '$lower $merchantLower';
    final scores = <String, int>{};

    for (final e in _spendCategoryKeywords.entries) {
      int score = 0;
      for (final kw in e.value) {
        if (combined.contains(kw)) score++;
      }
      if (score > 0) scores[e.key] = score;
    }

    if (scores.isEmpty) return 'other';
    final best = scores.entries.reduce((a, b) => a.value >= b.value ? a : b);
    return best.key;
  }

  static const _spendCategoryKeywords = <String, List<String>>{
    'food': [
      'swiggy', 'zomato', 'dominos', 'mcdonald', 'kfc', 'starbucks',
      'restaurant', 'cafe', 'food', 'pizza', 'burger', 'blinkit',
      'bigbasket', 'grocery', 'zepto', 'instamart', 'dunzo',
    ],
    'shopping': [
      'amazon', 'flipkart', 'myntra', 'ajio', 'meesho', 'nykaa',
      'shopping', 'mart', 'store', 'fashion', 'reliance',
    ],
    'transport': [
      'uber', 'ola', 'rapido', 'metro', 'petrol', 'diesel', 'fuel',
      'parking', 'toll', 'cab', 'auto',
    ],
    'bills': [
      'electricity', 'water', 'gas', 'broadband', 'internet', 'recharge',
      'postpaid', 'prepaid', 'bill', 'emi', 'rent', 'insurance',
    ],
    'entertainment': [
      'netflix', 'hotstar', 'spotify', 'prime', 'bookmyshow', 'movie',
      'gaming', 'playstation', 'subscription',
    ],
    'health': [
      'pharmacy', 'hospital', 'doctor', 'medical', 'medicine', 'pharmeasy',
      '1mg', 'netmeds', 'gym', 'fitness',
    ],
    'travel': [
      'flight', 'hotel', 'irctc', 'train', 'makemytrip', 'goibibo',
      'booking', 'airport', 'airline',
    ],
    'transfers': [
      'transfer', 'neft', 'imps', 'rtgs',
    ],
    'subscriptions': [
      'subscription', 'premium', 'membership', 'annual', 'monthly plan',
    ],
    'investments': [
      'mutual fund', 'sip', 'nav', 'folio', 'units allotted', 'groww',
      'zerodha', 'upstox', 'kuvera', 'smallcase', 'coin by', 'stocks',
      'shares', 'fd', 'fixed deposit', 'recurring deposit', 'ppf', 'nps',
      'elss', 'invested', 'investment', 'demat',
    ],
    'salary': [
      'salary', 'bonus', 'stipend', 'wage', 'payroll', 'compensation',
    ],
    'creditCardBill': [
      'credit card bill', 'credit card payment', 'cc bill', 'card bill payment',
      'outstanding', 'statement balance', 'min due', 'minimum due', 'total due',
      'amount due', 'card outstanding', 'bill payment', 'credit card due',
    ],
    'investmentWithdrawal': [
      'redemption', 'redeemed', 'units sold', 'units redeemed', 'maturity',
      'fd matured', 'fd withdrawal', 'mf redemption', 'withdrawal request',
      'payout', 'encashment', 'liquidation', 'sell order',
    ],
  };

  // ---------------------------------------------------------------------------
  // Mapping helpers
  // ---------------------------------------------------------------------------

  MessageType _mapClassification(String c) => switch (c) {
    'personal' => MessageType.personal,
    'promotional' => MessageType.promotional,
    'transactional' => MessageType.transactional,
    'deal' => MessageType.deal,
    _ => MessageType.personal,
  };

  DealCategory _mapCategory(String c) => switch (c) {
    'shopping' => DealCategory.shopping,
    'food' => DealCategory.food,
    'travel' => DealCategory.travel,
    'entertainment' => DealCategory.entertainment,
    'health' => DealCategory.health,
    'finance' => DealCategory.finance,
    'electronics' => DealCategory.electronics,
    _ => DealCategory.other,
  };

  DateTime? _parseIsoDate(String? s) {
    if (s == null || s.isEmpty) return null;
    try { return DateTime.parse(s); } catch (_) { return null; }
  }

  // ---------------------------------------------------------------------------
  // Static data (keyword tables — used ONLY in fallback mode)
  // ---------------------------------------------------------------------------

  static const _promoKeywords = [
    'offer', 'discount', 'sale', 'deal', 'cashback', 'coupon', 'promo',
    'limited time', 'hurry', 'grab', 'avail', 'exclusive', 'flat', 'upto',
    'up to', 'off on', '% off', 'rs off', 'free delivery', 'shop now',
    'order now', 'buy now', 'click here', 'use code', 'apply code',
    'valid till', 'expires', 'expiry', 'redeem', 'reward', 'bonus', 'earn',
    'winner', 'won', 'congratulations', 'claim', 'subscribe', 'unsubscribe',
    'opt out', 'stop to', 'reply stop', 'td-', 'ad-', 'dm-', 'bm-', 'vm-',
    'hp-',
  ];

  static const _transactionalKeywords = [
    'otp', 'one time password', 'verification code', 'your code is',
    'transaction', 'debited', 'credited', 'balance', 'statement', 'emi',
    'payment', 'delivered', 'dispatched', 'shipped', 'out for delivery',
    'tracking', 'appointment', 'booking confirmed', 'reservation',
    'your order', 'bill', 'invoice', 'due date',
  ];

  static const _dealKeywords = [
    'coupon', 'code', 'voucher', 'discount', 'offer', 'deal', 'cashback',
    'flat', '% off', 'rs off', 'save', 'free', 'bogo', 'buy 1 get',
    'use code', 'apply', 'valid', 'redeem',
  ];

  static const _falsePositiveCodes = [
    'THE', 'AND', 'FOR', 'OFF', 'NOW', 'GET', 'USE', 'OTP', 'SMS', 'APP',
    'OUR', 'ALL', 'NEW', 'TOP', 'BIG',
  ];

  static const _brandMap = {
    'AMAZON': 'Amazon', 'FLIPKRT': 'Flipkart', 'MYNTRA': 'Myntra',
    'SWIGGY': 'Swiggy', 'ZOMATO': 'Zomato', 'MAKEMYT': 'MakeMyTrip',
    'GOIBIBO': 'Goibibo', 'PAYTM': 'Paytm', 'PHONEPE': 'PhonePe',
    'GPAY': 'Google Pay', 'NYKAA': 'Nykaa', 'AJIO': 'Ajio',
    'MEESHO': 'Meesho', 'CRED': 'CRED', 'BIGBSKT': 'BigBasket',
    'DUNZO': 'Dunzo', 'BLINKIT': 'Blinkit', 'NETFLIX': 'Netflix',
    'HOTSTAR': 'Hotstar', 'UBER': 'Uber', 'OLA': 'Ola',
  };

  static const _monthMap = {
    'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6,
    'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
  };

  static const _categoryKeywords = <DealCategory, List<String>>{
    DealCategory.shopping: [
      'fashion', 'clothing', 'shoes', 'sneakers', 'dress', 'shirt', 'jeans',
      'myntra', 'ajio', 'flipkart', 'amazon', 'meesho', 'nykaa', 'cosmetic',
      'beauty', 'skincare', 'makeup', 'apparel', 'wear', 'accessory', 'watch',
      'bag', 'jewel', 'shopping', 'store', 'mall',
    ],
    DealCategory.food: [
      'food', 'restaurant', 'pizza', 'burger', 'biryani', 'swiggy', 'zomato',
      'dominos', 'mcdonalds', 'kfc', 'starbucks', 'cafe', 'dining', 'eat',
      'meal', 'lunch', 'dinner', 'breakfast', 'snack', 'dessert', 'blinkit',
      'bigbasket', 'dunzo', 'grocery', 'grofers', 'instamart', 'zepto',
      'delivery',
    ],
    DealCategory.travel: [
      'flight', 'hotel', 'travel', 'trip', 'booking', 'makemytrip',
      'goibibo', 'cleartrip', 'yatra', 'irctc', 'train', 'bus', 'cab',
      'uber', 'ola', 'rapido', 'airport', 'holiday', 'vacation', 'resort',
      'airbnb', 'oyo',
    ],
    DealCategory.entertainment: [
      'movie', 'film', 'cinema', 'ticket', 'show', 'concert', 'event',
      'netflix', 'hotstar', 'prime video', 'spotify', 'youtube', 'gaming',
      'game', 'stream', 'subscription', 'bookmyshow', 'pvr', 'inox',
    ],
    DealCategory.health: [
      'health', 'fitness', 'gym', 'yoga', 'medicine', 'pharmacy', 'medical',
      'doctor', 'hospital', 'wellness', 'supplement', 'protein', 'vitamin',
      'tata 1mg', 'pharmeasy', 'netmeds', 'healthkart', 'cult.fit', 'curefit',
    ],
    DealCategory.finance: [
      'credit card', 'debit card', 'loan', 'insurance', 'invest',
      'mutual fund', 'bank', 'emi', 'interest', 'cashback', 'paytm',
      'phonepe', 'gpay', 'cred', 'bajaj', 'hdfc', 'icici', 'sbi', 'kotak',
      'axis',
    ],
    DealCategory.electronics: [
      'mobile', 'phone', 'laptop', 'tablet', 'headphone', 'earbuds', 'tv',
      'television', 'camera', 'smartwatch', 'charger', 'gadget', 'electronic',
      'tech', 'apple', 'samsung', 'oneplus', 'xiaomi', 'realme', 'boAt',
    ],
  };
}

/// Extracted financial transaction data.
class TransactionExtraction {
  final double amount;
  final String merchant;
  final String transactionType; // 'debit' or 'credit'
  final String? accountInfo; // Last 4 digits
  final String paymentMethod; // 'upi', 'card', 'netbanking', 'wallet', 'other'
  final String category; // SpendCategory name

  const TransactionExtraction({
    required this.amount,
    required this.merchant,
    required this.transactionType,
    this.accountInfo,
    this.paymentMethod = 'other',
    this.category = 'other',
  });
}

/// The result of analysing a single SMS through the AI agent.
class SmsAnalysisResult {
  final MessageType type;
  final Deal? deal;
  final TransactionExtraction? transaction;
  final String engine; // gemini_nano, mediapipe_gemma, none

  const SmsAnalysisResult({
    required this.type,
    this.deal,
    this.transaction,
    this.engine = 'none',
  });

  bool get hasDeal => deal != null;
  bool get hasTransaction => transaction != null;
  bool get isAiPowered => engine == 'gemini_nano' || engine == 'mediapipe_gemma';
}
