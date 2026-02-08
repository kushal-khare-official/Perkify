import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:perkify/ml/sms_processor.dart';

/// Tracks the state of the on-device AI engine initialization.
class AiState {
  final bool isInitialized;
  final String activeEngine; // gemini_nano, mediapipe_gemma, none
  final bool isLoading;
  final String? error;

  const AiState({
    this.isInitialized = false,
    this.activeEngine = 'none',
    this.isLoading = false,
    this.error,
  });

  AiState copyWith({
    bool? isInitialized,
    String? activeEngine,
    bool? isLoading,
    String? error,
  }) {
    return AiState(
      isInitialized: isInitialized ?? this.isInitialized,
      activeEngine: activeEngine ?? this.activeEngine,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }

  /// Human-readable engine name for display in settings.
  String get engineDisplayName {
    switch (activeEngine) {
      case 'gemini_nano':
        return 'Gemini Nano';
      case 'mediapipe_gemma':
        return 'Gemma 2B (MediaPipe)';
      case 'none':
        return 'Keyword Fallback';
      default:
        return 'Unknown';
    }
  }
}

class AiNotifier extends Notifier<AiState> {
  @override
  AiState build() => const AiState();

  /// Initialize the AI engine via SmsProcessor.
  Future<void> initialize() async {
    if (state.isInitialized || state.isLoading) return;

    state = state.copyWith(isLoading: true, error: null);

    try {
      final processor = ref.read(smsProcessorProvider);
      await processor.initializeAi();

      state = state.copyWith(
        isInitialized: true,
        activeEngine: processor.activeEngine,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isInitialized: true,
        activeEngine: 'none',
        isLoading: false,
        error: e.toString(),
      );
    }
  }
}

final aiStateProvider = NotifierProvider<AiNotifier, AiState>(AiNotifier.new);
