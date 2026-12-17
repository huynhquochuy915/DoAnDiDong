import 'package:speech_to_text/speech_to_text.dart';
import 'logger.dart';

/// Bọc thư viện speech_to_text: nhận diện giọng nói tiếng Anh.
/// Nếu máy không có dịch vụ nhận diện hoặc người dùng từ chối quyền micro,
/// [init] trả về false và các màn hình tự chuyển sang chế độ demo.
class SpeechService {
  SpeechService._();
  static final SpeechService instance = SpeechService._();

  final SpeechToText _stt = SpeechToText();
  bool _ready = false;

  /// Màn hình đang dùng đăng ký hàm nhận trạng thái ở đây
  /// (status: 'listening' | 'notListening' | 'done').
  void Function(String status)? onStatus;

  /// Khởi tạo một lần. Lần đầu sẽ hiện hộp thoại xin quyền micro.
  Future<bool> init() async {
    if (_ready) return true;
    try {
      _ready = await _stt.initialize(
        onStatus: (s) => onStatus?.call(s),
        onError: (e) => onStatus?.call('done'),
      );
    } catch (_) {
      _ready = false;
    }
    return _ready;
  }

  /// Bắt đầu nghe. [onResult] được gọi liên tục với câu nhận diện được;
  /// [isFinal] = true khi nhận diện xong.
  Future<void> listen(void Function(String words, bool isFinal) onResult) async {
    await _stt.listen(
      onResult: (r) => onResult(r.recognizedWords, r.finalResult),
      localeId: 'en_US',
      listenFor: const Duration(seconds: 12),
      pauseFor: const Duration(seconds: 3),
      listenOptions: SpeechListenOptions(partialResults: true),
    );
  }

  Future<void> stop() async {
    try {
      await _stt.stop();
    } catch (e, st) {
      logError('speech_service.stop', e, st);
    }
  }

  Future<void> cancel() async {
    try {
      await _stt.cancel();
    } catch (e, st) {
      logError('speech_service.cancel', e, st);
    }
  }
}
