import '../core/xp_guard.dart';
import 'package:flutter/material.dart';
import '../core/logger.dart';
import '../core/notification_service.dart';
import '../core/password_hasher.dart';
import '../core/storage.dart';
import '../data/final_test_data.dart';
import '../data/goals_data.dart';
import '../data/course_sync_service.dart';
import '../data/lesson_data.dart';
import '../data/learning_tracks.dart';
import '../data/lesson_repository.dart';
import '../database/database_helper.dart';
import '../database/models/ket_qua_kiem_tra_model.dart';
import '../firebase/firebase_service.dart';
import '../models/app_state.dart';
import '../services/telemetry_service.dart';
import '../widgets/footer.dart';
import '../widgets/phone_frame.dart';
import '../widgets/stats_bar.dart';
import '../widgets/sync_status_banner.dart';
import 'auth/auth_screen.dart';
import 'auth/onboarding_screen.dart';
import 'auth/splash_screen.dart';
import 'learn/home_screen.dart';
import 'learn/lesson_screen.dart';
import 'learn/level_up_dialog.dart';
import 'learn/test_screen.dart';
import 'profile/goals_tab.dart';
import 'profile/profile_screen.dart';
import 'speak/ipa_chart_tab.dart';
import 'speak/speak_screen.dart';

/// Các giai đoạn của app. Màn hình đăng nhập và màn hình học bài không nằm ở đây
/// nữa mà được mở bằng Navigator.push (xem _openAuth và _startLesson).
enum Phase { splash, onboarding, app }

/// Màn hình gốc: giữ trạng thái chung của app, lưu vào máy sau mỗi thay đổi,
/// và chuyển qua lại giữa các màn hình (Phase + Navigator.push).
class RootScreen extends StatefulWidget {
  const RootScreen({super.key});
  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> with WidgetsBindingObserver {
  static const _tabIds = ['learn', 'ipa', 'speak', 'quests', 'me'];

  AppState? st;
  Phase phase = Phase.splash;
  bool offline = false;
  bool focusVocab = false; // true khi vào Hồ sơ từ thẻ Ôn tập ở trang chủ
  int tab = 0; // 0: Học, 1: Phát âm, 2: Luyện nói, 3: Nhiệm vụ, 4: Hồ sơ
  int lessonIndex = 0; // bài học đang làm (0..7)

  @override
  void initState() {
    FirebaseService.instance.status.addListener(_onSync);
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Nội dung bài học đọc từ SQLite (không còn dùng hằng số trong code)
    LessonRepository.instance.load().then((_) {
      if (mounted) setState(() {});
    });
    Storage.load().then((s) {
      if (!mounted) return;
      final healed = s.regenHearts(); // tính tim đã hồi trong lúc app tắt
      setState(() {
        st = s;
        phase = s.loggedIn ? Phase.app : Phase.splash;
      });
      if (healed) _save();
      // Tự động đồng bộ tiến độ với Firebase Cloud Firestore ngay khi mở app
      if (s.loggedIn && s.userId != 0) {
        FirebaseService.instance.scheduleAutoSync(s);
        _refreshCourses();
        TelemetryService.instance.logEvent('app_open');
        _askTelemetryConsent();
      }
      // đặt lại lịch nhắc học mỗi lần mở app (phòng khi đổi múi giờ hoặc cài lại)
      if (s.reminderOn) {
        NotificationService.instance
            .scheduleDaily(s.reminderHour, s.reminderMinute);
      }
    });
  }

  @override
  void dispose() {
    FirebaseService.instance.status.removeListener(_onSync);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _regenHearts();
  }
  void _onSync() {
  if (mounted) setState(() {});
}
  /// Hồi tim theo thời gian thật (4 giờ / tim, tối đa 5)
  void _regenHearts() {
    final s = st;
    if (s == null || !s.loggedIn) return;
    if (s.regenHearts()) {
      setState(() {});
      _save();
    }
  }

  void _save() => Storage.save(st!);

  /// Tải bài học mới/cập nhật từ Firestore về SQLite rồi vẽ lại giao diện.
  Future<void> _refreshCourses() async {
    final n = await CourseSyncService.refresh();
    if (n > 0 && mounted) setState(() {});
  }

  /// Hỏi người dùng có đồng ý gửi báo cáo lỗi/thống kê hay không (chỉ hỏi một lần).
  void _askTelemetryConsent() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) TelemetryService.instance.askConsentIfNeeded(context);
    });
  }

  /// Sau khi xóa tài khoản: về màn hình đầu như người dùng mới.
  void _afterAccountDeleted() {
    if (!mounted) return;
    setState(() {
      st = AppState.initial();
      phase = Phase.splash;
      tab = 0;
    });
  }

  int levelOf(int x) => 1 + x ~/ 150;

  /// Mở màn hình đăng nhập / đăng ký bằng Navigator.push
  void _openAuth(bool signup) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => PhoneFrame(
        child: AuthScreen(signup: signup, onSubmit: _submitAuth),
      ),
    ));
  }

  /// Xử lý đăng ký / đăng nhập với SQLite kết hợp Firebase Auth đa thiết bị.
  /// Trả về null nếu thành công (AuthScreen tự đóng), hoặc thông báo lỗi tiếng Việt.
  Future<String?> _submitAuth(
      bool signup, String name, String email, String password) async {
    try {
      final db = DatabaseHelper.instance;
      AppState s;
      var restoredFromCloud = false;
      var cloudRegister = CloudRegisterStatus.offline;

      if (signup) {
        // 1. Tạo tài khoản đám mây trước (chỉ createUser) để báo đúng lỗi cho người dùng
        cloudRegister = await FirebaseService.instance
            .registerCloud(name: name, email: email, password: password);
        switch (cloudRegister) {
          case CloudRegisterStatus.emailInUse:
            return 'Email này đã được đăng ký. Vui lòng chuyển sang Đăng nhập.';
          case CloudRegisterStatus.weakPassword:
            return 'Mật khẩu quá yếu, vui lòng dùng ít nhất 6 ký tự.';
          case CloudRegisterStatus.invalidEmail:
            return 'Địa chỉ email không hợp lệ.';
          case CloudRegisterStatus.offline:
            // tạo tài khoản lúc offline: đánh dấu để liên kết lên cloud ở lần đăng nhập sau
            await FirebaseService.instance.markPendingCloudLink(email);
          case CloudRegisterStatus.created:
            break;
        }
        // 2. Tạo tài khoản cục bộ (SQLite)
        s = await db.register(name, email, password);
      } else {
        try {
          s = await db.login(email, password);
        } on AuthException {
          // Máy mới / xóa cache chưa có tài khoản cục bộ -> xác thực qua Firebase Auth & khôi phục
          try {
            final snapshot = await FirebaseService.instance
                .loginFromCloud(email, password);
            s = await db.upsertCloudUserAndRestore(
              email: email,
              password: password,
              snapshot: snapshot,
            );
            restoredFromCloud = true;
          } on CloudLoginException catch (ce) {
            return ce.message;
          }
        }
      }

      if (!mounted) return null;
      setState(() {
        st = s;
        tab = 0;
        phase = signup ? Phase.onboarding : Phase.app;
      });
      if (!signup) _regenHearts();
      // Đồng bộ tài khoản với Firebase Auth + Cloud Firestore (nền, không chặn giao diện)
      if (signup) {
        if (cloudRegister == CloudRegisterStatus.created) {
          FirebaseService.instance
              .syncStateUp(s, email: normalizeEmail(email));
        }
      } else if (!restoredFromCloud) {
        FirebaseService.instance
            .syncLogin(email: email, password: password, localState: s)
            .then((cloudState) async {
          if (cloudState != null && mounted) {
            setState(() => st = cloudState);
            _save();
          }
          // Hợp nhất ngầm lịch sử chi tiết từ Cloud (chống trùng)
          final snap = await FirebaseService.instance
              .fetchCloudSnapshot(st ?? s, email: email);
          if (snap != null) {
            await db.restoreCloudHistoryOnly(s.userId, snap);
          }
        });
      }
      // lịch nhắc là của thiết bị nên phải khớp với người vừa đăng nhập
      if (s.reminderOn) {
        NotificationService.instance
            .scheduleDaily(s.reminderHour, s.reminderMinute);
      } else {
        NotificationService.instance.cancelDaily();
      }
      TelemetryService.instance.logEvent(signup ? 'signup' : 'login');
      if (!signup) {
        _refreshCourses();
        _askTelemetryConsent();
      }
      return null;
    } on AuthException catch (e) {
      if (e.message.contains('đã được đăng ký')) {
        return 'Email này đã được đăng ký. Vui lòng chuyển sang Đăng nhập.';
      }
      if (e.message.contains('Sai email hoặc mật khẩu')) {
        return 'Sai email hoặc mật khẩu.';
      }
      return e.message;
    } catch (e, stack) {
      logError('RootScreen._submitAuth', e, stack);
      return 'Đã xảy ra lỗi. Vui lòng thử lại.';
    }
  }

  /// Mở màn hình học bài bằng Navigator.push
  Future<void> _startLesson(AppState s, int idx) async {
    s.regenHearts();
    final m = masterIndex(s.prefs.goal, idx); // chỉ số bài trong kho bài
    setState(() => lessonIndex = idx);
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (routeCtx) => PhoneFrame(
        child: LessonScreen(
          lesson: lessons[m],
          state: s,
          onHeartsChanged: () {
            if (mounted) setState(() {});
            _save();
          },
          onExit: () => Navigator.of(routeCtx).pop(),
          onMistake: (words) {
            setState(() => s.addReviewWords(words));
            _save();
          },
          onAnswered: (qi, q, ok) => DatabaseHelper.instance.addAnswer(
              userId: s.userId,
              cauHoiId: DatabaseHelper.cauHoiId(m, qi),
              type: q.type,
              correct: ok),
          onComplete: (r) {
            Navigator.of(routeCtx).pop();
            complete(s, idx, r);
          },
        ),
      ),
    ));
  }

  /// Mở bài kiểm tra cuối khoá bằng Navigator.push (chỉ gọi khi đã học hết các bài)
  Future<void> _startFinalTest(AppState s) async {
    final total = trackLength(s.prefs.goal);
    if (s.done < total) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
              content: Text(
                  'Hoàn thành ${total - s.done} bài học còn lại để mở bài kiểm tra.')));
      }
      return;
    }

    final db = DatabaseHelper.instance;
    List<KetQuaKiemTraModel> history = const [];
    try {
      history = await db.testHistory(s.userId, limit: 1);
    } catch (e, st) {
      logError('root_screen._startFinalTest', e, st);
    }
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (routeCtx) => PhoneFrame(
        child: TestScreen(
          questions: finalTestFor(s.prefs.goal),
          previous: history.isEmpty ? null : history.first,
          onExit: () => Navigator.of(routeCtx).pop(),
          onMistake: (words) {
            setState(() => s.addReviewWords(words));
            _save();
          },
          onFinished: (o) async {
            if (!mounted) return;
            setState(() => s.recordStudy());
            _save();
            await db.addTestResult(
                userId: s.userId,
                kind: 'final',
                right: o.right,
                total: o.total,
                seconds: o.seconds,
                skills: o.skills);
            FirebaseService.instance.syncTestResult(
                userId: s.userId,
                kind: 'final',
                right: o.right,
                total: o.total,
                seconds: o.seconds,
                skills: o.skills);
          },
        ),
      ),
    ));
  }

  void complete(AppState s, int idx, LessonResult r) {
    final before = levelOf(s.xp);
    final had =
        achievements.where((a) => a.earned(s)).map((a) => a.title).toSet();
    final goal = s.prefs.goal;
    final m = masterIndex(goal, idx); // chỉ số bài trong kho bài
    final replay = idx < s.done;
    final gain = XpGuard.lessonGain(index: idx, done: s.done, gain: r.gain);
    setState(() {
      if (replay) {
        s.recordStudy(); // ôn lại vẫn giữ chuỗi ngày
      } else {
        s.recordLesson(gain, perfect: r.perfect);
      }
      if (idx == s.done && s.done < trackLength(goal)) s.done++;
    });
    _save();
    if (!replay) FirebaseService.instance.claimLesson(m + 1);
    TelemetryService.instance.logEvent('lesson_complete', {
      'lesson': m + 1,
      'xp': gain,
      'perfect': r.perfect,
    });
    DatabaseHelper.instance.addLessonHistory(
        userId: s.userId,
        baiHocId: m + 1,
        seconds: r.seconds,
        xp: gain,
        right: r.right,
        wrong: r.wrong,
        perfect: r.perfect);
    FirebaseService.instance.syncLessonHistory(
        userId: s.userId,
        baiHocId: m + 1,
        seconds: r.seconds,
        xp: gain,
        right: r.right,
        wrong: r.wrong,
        perfect: r.perfect);
    final fresh = achievements
        .where((a) => a.earned(s) && !had.contains(a.title))
        .map((a) => a.title)
        .toList();
    showLevelUp(s, gain, levelOf(s.xp) > before, fresh);
  }

  void showLevelUp(AppState s, int gain, bool leveledUp,
      [List<String> badges = const []]) {
    showDialog(
      context: context,
      builder: (_) => LevelUpDialog(
          xp: gain,
          level: levelOf(s.xp),
          streak: s.streak,
          leveledUp: leveledUp,
          newBadges: badges),
    );
  }

  /// Bật/tắt nhắc học hoặc đổi giờ. Trả về false nếu bị từ chối quyền thông báo.
  Future<bool> _setReminder(AppState s, bool on, int h, int m) async {
    final svc = NotificationService.instance;
    var ok = true;
    if (on) {
      ok = await svc.requestPermission() && await svc.scheduleDaily(h, m);
    } else {
      await svc.cancelDaily();
    }
    if (!mounted) return ok;
    setState(() {
      s.reminderHour = h;
      s.reminderMinute = m;
      s.reminderOn = on && ok;
    });
    _save();
    return ok;
  }

  Future<bool> _testReminder() async {
    final svc = NotificationService.instance;
    return await svc.requestPermission() && await svc.showNow();
  }

  Widget _screen(AppState s) {
    switch (phase) {
      case Phase.splash:
        return SplashScreen(
          onCreate: () => _openAuth(true),
          onLogin: () => _openAuth(false),
        );
      case Phase.onboarding:
        return OnboardingScreen(
          onExit: () => setState(() => phase = Phase.splash),
          onDone: (p, startLesson) {
            // Kết quả bài kiểm tra đầu vào: mở khóa các bài trước bài bắt đầu
            final start = startLesson < trackLength(p.goal) ? startLesson : 0;
            setState(() {
              s.prefs = p;
              if (start > s.done) s.done = start;
              s.loggedIn = true;
              tab = 0;
              phase = Phase.app;
            });
            _save();
            _askTelemetryConsent();
          },
        );
      case Phase.app:
        return Column(children: [
          StatsBar(streak: s.streak, hearts: s.hearts, xp: s.xp),
          SyncStatusBanner(
              onRetry: () => FirebaseService.instance.syncStateUp(s, manual: true)),
          Expanded(child: _tabBody(s)),
          DuolingoFooter(
            currentTab: _tabIds[tab.clamp(0, _tabIds.length - 1)],
            onSelect: (id) {
              final nextIdx = _tabIds.indexOf(id);
              if (nextIdx >= 0) {
                setState(() {
                  tab = nextIdx;
                  focusVocab = false;
                });
              }
            },
          ),
        ]);
    }
  }

  Widget _tabBody(AppState s) {
    switch (tab) {
      case 0: // Học
        return HomeScreen(
          done: s.done,
          goal: s.prefs.goal,
          offline: offline,
          dueCount: s.cards.where((c) => c.due).length,
          onReview: () => setState(() {
            tab = 4; // Tab Hồ sơ, mục Từ vựng mở sẵn ở "Ôn tập"
            focusVocab = true;
          }),
          onStart: (i) => _startLesson(s, i),
          onFinalTest: () => _startFinalTest(s),
          onJumpAhead: (targetIndex, bonusXp, bonusHearts) {
            setState(() {
              if (targetIndex > s.done) s.done = targetIndex;
              s.xp += bonusXp;
              if (bonusHearts > 0) {
                s.hearts = (s.hearts + bonusHearts).clamp(0, 5);
              }
              s.recordStudy();
            });
            _save();
          },
        );
      case 1: // Phát âm (IPA)
        return IpaChartTab(
          onEarnXp: (want) async {
            final gain = await XpGuard.takeIpa(s.userId, want);
            if (!mounted || gain == 0) return;
            setState(() {
              s.xp += gain;
              s.recordStudy();
            });
            _save();
          },
        );
      case 2: // Luyện nói (Luyện đọc + Hội thoại AI)
        return SpeakScreen(
          userId: s.userId,
          offline: offline,
          onRetry: () => setState(() => offline = false),
        );
      case 3: // Nhiệm vụ
        return GoalsTab(
          s: s,
          onClaimChest: (bonusXp, bonusHearts) {
            setState(() {
              s.xp += bonusXp;
              if (bonusHearts > 0) {
                s.hearts = (s.hearts + bonusHearts).clamp(0, 5);
              }
            });
            _save();
          },
        );
      default: // 4: Hồ sơ
        return ProfileScreen(
          focusVocab: focusVocab,
          s: s,
          lvl: levelOf(s.xp),
          offline: offline,
          onOffline: (v) => setState(() => offline = v),
          onPreview: () => showLevelUp(s, 32, true),
          onCardsChanged: _save,
          onAccountDeleted: _afterAccountDeleted,
          onReminder: (on, h, m) => _setReminder(s, on, h, m),
          onTestReminder: _testReminder,
          onCardReviewed: () {
            setState(() => s.recordReview());
            _save();
          },
          onSaveProfile: (n, g, m) {
            setState(() {
              s.name = n;
              // Đổi mục tiêu = đổi lộ trình: lưu tiến độ lộ trình cũ, nạp lộ trình mới
              switchGoal(s, g);
              s.prefs = s.prefs.copyWith(minutes: m);
            });
            _save();
          },
          onLogout: () async {
            try {
              await FirebaseService.instance
                  .syncStateUp(s)
                  .timeout(const Duration(seconds: 6));
            } catch (e, st) {
              logError('root_screen._tabBody', e, st);
            }
            try {
              await FirebaseService.instance
                  .syncSignOut()
                  .timeout(const Duration(seconds: 4));
            } catch (e, st) {
              logError('root_screen._tabBody', e, st);
            }
            if (!mounted) return;
            setState(() {
              s.loggedIn = false;
              phase = Phase.splash;
              tab = 0;
            });
            _save();
          },
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = st;
    // Giới hạn rộng 420 để chạy trên Chrome nhìn giống màn hình điện thoại
    return PhoneFrame(
      child: s == null
          ? const Center(child: CircularProgressIndicator())
          : _screen(s),
    );
  }
}
