import 'package:speech_to_text/speech_to_text.dart';
import 'package:permission_handler/permission_handler.dart';

class STTService {
  static final STTService _instance = STTService._internal();
  factory STTService() => _instance;
  STTService._internal();

  final SpeechToText _speechToText = SpeechToText();
  bool _isInitialized = false;
  bool _isListening = false;
  String _currentLanguage = 'en-US';

  // Initialize STT
  Future<bool> initialize() async {
    if (_isInitialized) return true;

    try {
      // Request microphone permission
      PermissionStatus permission = await Permission.microphone.request();
      if (permission != PermissionStatus.granted) {
        print('Microphone permission denied');
        return false;
      }

      bool available = await _speechToText.initialize(
        onStatus: (status) => print('STT Status: $status'),
        onError: (error) => print('STT Error: $error'),
      );

      if (available) {
        _isInitialized = true;
        return true;
      } else {
        print('Speech recognition not available');
        return false;
      }
    } catch (e) {
      print('STT Initialization Error: $e');
      return false;
    }
  }

  // Start listening
  Future<void> startListening({
    required Function(String) onResult,
    Function(String)? onPartialResult,
    Duration? listenFor,
    Duration? pauseFor,
  }) async {
    if (!_isInitialized) {
      bool initialized = await initialize();
      if (!initialized) return;
    }

    try {
      if (_isListening) {
        await stopListening();
      }

      _isListening = true;
      await _speechToText.listen(
        onResult: (result) {
          if (result.finalResult) {
            onResult(result.recognizedWords);
          } else if (onPartialResult != null) {
            onPartialResult(result.recognizedWords);
          }
        },
        localeId: _currentLanguage,
        listenFor: listenFor ?? const Duration(seconds: 30),
        pauseFor: pauseFor ?? const Duration(seconds: 3),
        cancelOnError: true,
        partialResults: onPartialResult != null,
      );
    } catch (e) {
      print('STT Start Listening Error: $e');
      _isListening = false;
    }
  }

  // Stop listening
  Future<void> stopListening() async {
    try {
      await _speechToText.stop();
      _isListening = false;
    } catch (e) {
      print('STT Stop Listening Error: $e');
    }
  }

  // Cancel listening
  Future<void> cancelListening() async {
    try {
      await _speechToText.cancel();
      _isListening = false;
    } catch (e) {
      print('STT Cancel Listening Error: $e');
    }
  }

  // Check if currently listening
  bool get isListening => _isListening;

  // Check if STT is available
  bool get isAvailable => _speechToText.isAvailable;

  // Check if microphone permission is granted
  Future<bool> hasMicrophonePermission() async {
    PermissionStatus permission = await Permission.microphone.status;
    return permission.isGranted;
  }

  // Request microphone permission
  Future<bool> requestMicrophonePermission() async {
    PermissionStatus permission = await Permission.microphone.request();
    return permission.isGranted;
  }

  // Get available locales
  Future<List<String>> getLocales() async {
    if (!_isInitialized) {
      await initialize();
    }

    try {
      List<LocaleName> locales = await _speechToText.locales();
      return locales.map((locale) => locale.localeId).toList();
    } catch (e) {
      print('STT Get Locales Error: $e');
      return [];
    }
  }

  // Set language
  Future<void> setLanguage(String languageCode) async {
    _currentLanguage = languageCode;
  }

  // Get current language
  String get currentLanguage => _currentLanguage;

  // Check if device has speech recognition
  Future<bool> hasRecognition() async {
    try {
      return await _speechToText.hasPermission;
    } catch (e) {
      print('STT Has Recognition Error: $e');
      return false;
    }
  }
}