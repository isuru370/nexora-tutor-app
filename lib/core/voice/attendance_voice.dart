import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nexora_tutor/core/voice/attendance_speech.dart';

/// Speaks after an attendance scan, with the phone's own text-to-speech
/// (works without internet). Settings (on/off, speed) are on this phone.
/// The Sinhala part needs the Sinhala voice (Google Speech Services).
class AttendanceVoice {
  AttendanceVoice._();

  static final AttendanceVoice instance = AttendanceVoice._();

  static const _kEnabled = 'attendance_voice_enabled';
  static const _kRate = 'attendance_voice_rate';
  static const double defaultRate = 0.5;

  final FlutterTts _tts = FlutterTts();
  bool _ready = false;
  bool _hasSinhala = false;

  /// Each new scan stops the one before
  int _turn = 0;

  bool get hasSinhala => _hasSinhala;

  Future<bool> isEnabled() async => (await SharedPreferences.getInstance()).getBool(_kEnabled) ?? true;

  Future<void> setEnabled(bool on) async {
    await (await SharedPreferences.getInstance()).setBool(_kEnabled, on);
    if (!on) await stop();
  }

  /// 0.3 (slow) - 0.7 (fast)
  Future<double> rate() async => (await SharedPreferences.getInstance()).getDouble(_kRate) ?? defaultRate;

  Future<void> setRate(double value) async => (await SharedPreferences.getInstance()).setDouble(_kRate, value);

  /// After a scan
  Future<void> announce({
    required String name,
    String className = '',
    required bool alreadyMarked,
    bool freeCard = false,
    bool notOpen = false,
  }) async {
    if (!await isEnabled()) return;
    await _say(
      english: AttendanceSpeech.namePart(name: name, className: className),
      result: (sinhala) => AttendanceSpeech.resultPart(
        alreadyMarked: alreadyMarked,
        freeCard: freeCard,
        notOpen: notOpen,
        sinhala: sinhala,
      ),
    );
  }

  /// A scan that marks nothing (not in the system, no class today ...)
  Future<void> problem({String name = '', required String english, required String sinhala}) async {
    if (!await isEnabled()) return;
    await _say(english: name, result: (si) => si ? sinhala : english);
  }

  /// "Test" in Settings (also looks again for the Sinhala voice)
  Future<void> test() {
    _ready = false;
    return _say(
      english: AttendanceSpeech.namePart(name: 'K. Perera', className: 'Grade 11 Maths'),
      result: (sinhala) => AttendanceSpeech.resultPart(alreadyMarked: false, sinhala: sinhala),
    );
  }

  Future<void> stop() async {
    _turn++;
    try {
      await _tts.stop();
    } catch (_) {}
  }

  Future<void> _say({required String english, required String Function(bool sinhala) result}) async {
    final turn = ++_turn;
    try {
      await _tts.stop();
      await _init();
      await _tts.setSpeechRate(await rate());

      if (english.isNotEmpty) {
        await _tts.setLanguage('en-US');
        if (turn != _turn) return;
        await _tts.speak(english);
      }
      if (turn != _turn) return;

      if (_hasSinhala) await _tts.setLanguage('si-LK');
      await _tts.speak(result(_hasSinhala));
    } catch (e) {
      // The voice never stops the scanning
      if (kDebugMode) debugPrint('ATTENDANCE VOICE: $e');
    }
  }

  Future<void> _init() async {
    if (_ready) return;
    // speak() waits for the sentence to finish: English part, then Sinhala
    await _tts.awaitSpeakCompletion(true);
    await _tts.setVolume(1.0);
    try {
      _hasSinhala = (await _tts.isLanguageAvailable('si-LK')) == true;
    } catch (_) {
      _hasSinhala = false;
    }
    _ready = true;
  }
}
