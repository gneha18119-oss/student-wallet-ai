import 'package:speech_to_text/speech_to_text.dart';

class VoiceService {
  final SpeechToText _speech = SpeechToText();

  Future<bool> initialize() {
    return _speech.initialize();
  }

  bool get listening => _speech.isListening;

  Future<void> listen({
    required void Function(String words) onWords,
    String localeId = 'en_IN',
  }) async {
    await _speech.listen(
      localeId: localeId,
      onResult: (result) {
        onWords(result.recognizedWords);
      },
    );
  }

  Future<void> stop() {
    return _speech.stop();
  }
}
