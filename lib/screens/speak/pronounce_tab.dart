import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../core/speech_service.dart';
import '../../core/theme.dart';
import '../../core/tts.dart';
import '../../data/pronounce_data.dart';
import '../../database/database_helper.dart';
import '../../firebase/firebase_service.dart';
import '../../widgets/pop_btn.dart';

/* ---------- Luyện phát âm: ngân hàng 18 câu (A1/A2/B1), chấm từng từ ---------- */

class PronounceTab extends StatefulWidget {
  final int userId; // lưu kết quả vào bảng LichSuLuyenNoi
  const PronounceTab({super.key, required this.userId});
  @override
  State<PronounceTab> createState() => _PronounceTabState();
}

class _PronounceTabState extends State<PronounceTab> {
  final speech = SpeechService.instance;
  String _level = 'A1';
  int _idx = 0;
  String phase = 'idle'; // idle | listening | done
  String heard = ''; // câu nhận diện được
  String note = ''; // thông báo cho người học
  bool demo = false; // true: máy không hỗ trợ nhận diện -> kết quả mô phỏng
  List<bool> results = const []; // từng từ nói đúng hay không
  int shown = 0; // số từ đã hiện kết quả (hiệu ứng lần lượt)
  Timer? timer;

  List<PronounceSentence> get _bank => pronounceSentencesByLevel(_level);
  PronounceSentence get _current => _bank[_idx.clamp(0, _bank.length - 1)];
  List<String> get _target => _current.words;
  List<String> get _ipa => _current.ipa;

  void _resetStateForSentence() {
    timer?.cancel();
    speech.cancel();
    phase = 'idle';
    heard = '';
    note = '';
    results = const [];
    shown = 0;
  }

  void _selectLevel(String lv) {
    if (_level == lv) return;
    setState(() {
      _level = lv;
      _idx = 0;
      _resetStateForSentence();
    });
  }

  void _stepSentence(int delta) {
    final len = _bank.length;
    if (len <= 1) return;
    setState(() {
      _idx = (_idx + delta + len) % len;
      _resetStateForSentence();
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    speech.onStatus = null;
    speech.cancel();
    super.dispose();
  }

  /// Từ nào trong câu mẫu xuất hiện trong câu nhận diện được thì tính là đúng
  List<bool> _score(String said) {
    final got = said
        .toLowerCase()
        .replaceAll(RegExp(r"[^a-z0-9' ]"), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toSet();
    return [for (final w in _target) got.contains(w.toLowerCase())];
  }

  void _reveal(List<bool> r) {
    // UC03: lưu mỗi lượt luyện vào LichSuLuyenNoi, đạt khi nói đúng >= kPassPercent số từ
    final okWords = r.where((x) => x).length;
    final score = (okWords * 100 / _target.length).round();
    final passed = isPassing(okWords, _target.length);
    final targetSentence = _target.join(' ');
    DatabaseHelper.instance.addSpeaking(
      userId: widget.userId,
      kind: 'pronounce',
      target: targetSentence,
      heard: heard,
      score: score,
      passed: passed,
      demo: demo,
    );
    FirebaseService.instance.syncSpeakingHistory(
      userId: widget.userId,
      kind: 'pronounce',
      target: targetSentence,
      heard: heard,
      score: score,
      passed: passed,
      demo: demo,
    );
    timer?.cancel();
    setState(() {
      results = r;
      phase = 'done';
      shown = 0;
    });
    timer = Timer.periodic(const Duration(milliseconds: 450), (t) {
      if (!mounted) return t.cancel();
      setState(() => shown++);
      if (shown >= _target.length) t.cancel();
    });
  }

  /// Kết thúc lượt nghe (gọi được nhiều lần, chỉ xử lý lần đầu)
  void _finish() {
    if (!mounted || phase != 'listening') return;
    final said = heard.trim();
    if (said.isEmpty) {
      setState(() {
        phase = 'idle';
        note = 'Hệ thống chưa nghe rõ. Hãy nhấn micro và đọc lại nhé.';
      });
      return;
    }
    _reveal(_score(said));
  }

  Future<void> start() async {
    if (phase == 'listening') {
      await speech.stop(); // bấm lần nữa = dừng và chấm điểm
      return;
    }
    setState(() {
      phase = 'listening';
      heard = '';
      note = '';
      shown = 0;
      results = const [];
    });

    final ok = demo ? false : await speech.init();
    if (!mounted) return;
    if (!ok) {
      // không có nhận diện giọng nói: cho kết quả mẫu để vẫn demo được
      setState(() {
        demo = true;
        note = 'Thiết bị chưa hỗ trợ nhận diện giọng nói, nên đang hiển thị kết quả minh họa.';
      });
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (!mounted || phase != 'listening') return;
        final w = _target;
        final demoRes = List<bool>.generate(w.length, (i) => i != w.length - 2);
        setState(() => heard = w.join(' '));
        _reveal(demoRes);
      });
      return;
    }

    speech.onStatus = (s) {
      if (s == 'done' || s == 'notListening') _finish();
    };
    try {
      await speech.listen((words, isFinal) {
        if (!mounted) return;
        setState(() => heard = words);
        if (isFinal) _finish();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        phase = 'idle';
        note = 'Không thể khởi động micro. Vui lòng thử lại.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final finished = phase == 'done' && shown >= _target.length;
    final okCount = results.where((r) => r).length;
    final score = results.isEmpty ? 0 : (okCount / _target.length * 100).round();
    final passed = isPassing(okCount, _target.length);
    final missedIdx = results.indexOf(false);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: pop(C.paper, radius: 24),
          child: Column(children: [
            Row(children: [
              for (final lv in kPronounceLevels)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GestureDetector(
                    onTap: () => _selectLevel(lv),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: pop(
                        _level == lv ? C.warning : C.cream,
                        radius: 99,
                        shadow: _level == lv ? 2 : 0,
                        border: 1.8,
                      ),
                      child: Text(
                        'Cấp $lv',
                        style: ts(12,
                            w: FontWeight.w800,
                            c: _level == lv ? C.ink : C.soft),
                      ),
                    ),
                  ),
                ),
              const Spacer(),
              Text(
                'Câu ${_idx + 1}/${_bank.length}',
                style: ts(12, w: FontWeight.w800, c: C.soft),
              ),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Text('HÃY ĐỌC CÂU NÀY · ${_current.topic.toUpperCase()}',
                  style: ts(12, w: FontWeight.w800, c: C.primary)),
            ]),
            const SizedBox(height: 10),
            Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 12, children: [
              for (var i = 0; i < _target.length; i++) _wordChip(i),
            ]),
            const SizedBox(height: 10),
            Text(_current.fullIpa,
                textAlign: TextAlign.center, style: ts(14, c: C.soft)),
            const SizedBox(height: 4),
            Text(_current.viMeaning,
                textAlign: TextAlign.center,
                style: ts(13, w: FontWeight.w600, c: C.ink)),
            const SizedBox(height: 12),
            Row(children: [
              IconButton(
                tooltip: 'Câu trước',
                onPressed: () => _stepSentence(-1),
                icon: const Icon(Icons.chevron_left, size: 28),
              ),
              Expanded(
                child: PopBtn('Nghe mẫu trước',
                    icon: Icons.volume_up,
                    color: C.paper,
                    textColor: C.ink,
                    onTap: () => speak(_current.text)),
              ),
              IconButton(
                tooltip: 'Câu tiếp theo',
                onPressed: () => _stepSentence(1),
                icon: const Icon(Icons.chevron_right, size: 28),
              ),
            ]),
          ]),
        ),
        const SizedBox(height: 28),
        Center(
          child: GestureDetector(
            onTap: start,
            child: Container(
              width: 144,
              height: 144,
              decoration: pop(phase == 'listening' ? C.error : C.primary, circle: true),
              child: Icon(
                phase == 'done'
                    ? Icons.replay
                    : phase == 'listening'
                        ? Icons.stop
                        : Icons.mic,
                size: 60,
                color: phase == 'listening' ? C.ink : Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
              phase == 'idle'
                  ? 'Nhấn micro và đọc to'
                  : phase == 'listening'
                      ? 'Đang nghe… nhấn để dừng'
                      : 'Nhấn để thử lại',
              style: ts(18, w: FontWeight.w800)),
        ),
        if (heard.isNotEmpty) ...[
          const SizedBox(height: 8),
          Center(
            child: Text('Hệ thống nghe được: "$heard"',
                textAlign: TextAlign.center, style: ts(14, c: C.soft, w: FontWeight.w500)),
          ),
        ],
        if (note.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: C.warning.withValues(alpha: .3),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: C.ink, width: 1.5),
            ),
            child: Text(note, style: ts(13, w: FontWeight.w500)),
          ),
        ],
        if (demo)
          Center(
            child: TextButton(
              onPressed: () => setState(() {
                demo = false;
                note = '';
              }),
              child: Text('Thử lại micro thật', style: ts(13, c: C.primary)),
            ),
          ),
        if (finished) ...[
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: pop(C.paper),
            child: Row(children: [
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: passed ? C.success : C.error, width: 6),
                ),
                child: Text('$score%', style: ts(18, w: FontWeight.w800)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                      score == 100
                          ? 'Hoàn hảo!'
                          : passed
                              ? 'Tuyệt vời, bạn đã đạt!'
                              : 'Cố gắng thêm nhé!',
                      style: ts(18, w: FontWeight.w800)),
                  Text('Đúng $okCount/${_target.length} từ · cần đạt từ $kPassPercent%.',
                      style: ts(14, c: C.soft, w: FontWeight.w500)),
                ]),
              ),
            ]),
          ),
          if (missedIdx >= 0) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: C.error.withValues(alpha: .2),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: C.ink, width: 2),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('LUYỆN TỪ: "${_target[missedIdx]}" ${_ipa[missedIdx]}',
                    style: ts(14, w: FontWeight.w800, c: C.errorDark)),
                const SizedBox(height: 4),
                Text('Nghe kỹ phát âm từ mẫu, sau đó đọc chậm lại cả câu nhé.',
                    style: ts(15)),
                const SizedBox(height: 12),
                PopBtn('Nghe từ "${_target[missedIdx]}"',
                    icon: Icons.volume_up,
                    color: C.paper,
                    textColor: C.ink,
                    onTap: () => speak(_target[missedIdx])),
              ]),
            ),
          ],
        ],
      ]),
    );
  }

  Widget _wordChip(int i) {
    final revealed = phase == 'done' && i < shown && i < results.length;
    final ok = revealed && results[i];
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: revealed
              ? (ok ? C.success.withValues(alpha: .3) : C.error.withValues(alpha: .25))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(_target[i],
              style: ts(28,
                  w: FontWeight.w800,
                  c: revealed ? (ok ? C.successDark : C.errorDark) : C.ink)),
          if (revealed)
            Icon(ok ? Icons.check : Icons.close,
                size: 14, color: ok ? C.successDark : C.errorDark),
        ]),
      ),
      Text(_ipa[i], style: ts(12, c: C.soft)),
    ]);
  }
}
