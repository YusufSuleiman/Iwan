// قفل إعادة جدولة التذكيرات عبر الـisolates والعمليات.
//
// إعادة الجدولة قد تنطلق من أكثر من isolate في العملية نفسها
// (واجهة التطبيق، ومحرك الخلفية الذي يشغّله مستقبِل تغيّر
// المنطقة الزمنية/منتصف الليل)، أو من عمليتين إن أُعيد تشغيل
// التطبيق أثناء عمل الخلفية. دون قفل مشترك قد تتداخل عمليتا
// «إلغاء الكل ثم جدولة» فتمحو إحداهما جدولة الأخرى أو تترك
// خليطًا منهما.
//
// لماذا ملفات لا File.lock؟ قفل Dart على POSIX هو fcntl،
// وهو مرتبط بالعملية لا بفتحة الملف: isolateان في العملية
// نفسها لا يتعارضان عليه أصلًا (تحققنا تجريبيًا)، وإغلاق أي
// واصف يحرّر قفل العملية كلها.
//
// الخوارزمية انتخاب لا سرقة: كل متنافس ينشئ ملف مرشّح
// باسمه الفريد (`<lock>.<pid>-<timestamp>-<counter>`) وينبض
// وقت تعديله أثناء الانتظار والتنفيذ معًا. الفائز هو صاحب
// أقدم مرشّح حي (نبضه أحدث من [staleAfter])؛ ومن مات حامله
// يتقادم مرشّحه فيفوز التالي دون أن يمسّ أحد ملف غيره.
// الصيغة السابقة كانت تسرق القفل المتقادم بإعادة تسميته،
// لكن إعادة التسمية بالمسار قد ترحّل قفلًا حيًا أُنشئ بعد
// فحص التقادم وقبل التسمية، فيدخل حاملان معًا (أثبته اختبار
// تدقيق بضغط متنافسين). الانتخاب لا ينقل ملف أحد أبدًا،
// فلا نافذة سباق كهذه.
//
// ملف القفل الأساسي نفسه يبقى علامة الحامل الحالي: الفائز
// ينشئه برمز مالكه وينبضه ويحذفه عند التحرير بعد فحص
// الرمز. وجوده حديثًا برمز أجنبي يمنع الدخول ولو فزنا في
// الانتخاب، فتُحترم بقايا نسخة أقدم من التطبيق تعمل أثناء
// الترقية، ولا يُحذف إلا بعد تقادمه.
//
// حدود صريحة:
// - الانتظار محدود بمهلة؛ عند تجاوزها نكمل دون قفل (السلوك
//   القديم) بدل تعطيل تسجيل صلاة أو جدولة أطول. استثناء
//   واحد: إن كان الحاجب مرشّحًا سيموت قريبًا (عمر نبضه
//   تجاوز [staleAfter] ناقص المهلة، فلا نبض حيًّا بهذا
//   العمر لأن النبض أسرع بكثير من التقادم) تُمدَّد المهلة
//   حتى لحظة تقادمه، فيُنتخب التالي مقفلًا بدل أن يكمل كل
//   المنتظرين معًا بلا قفل. دون هذا كانت المهلة (١٠ث) أقصر
//   من التقادم (١٥ث) فحامل مات للتوّ يترك المنتظرين كلهم
//   يدخلون معًا عند انتهاء مهلتهم.
// - أي خطأ في الوصول إلى ملفات القفل (منصة بلا
//   path_provider، اختبارات) يعني الإكمال دون قفل، لا كسر
//   المسار العادي.
// - التحرير مضمون بـfinally وبفحص رمز المالك، فلا نحذف
//   علامة غيرنا إن تقادمت علامتنا وحلّت محلها علامته.
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../shared/app_log.dart';

/// يسلّسل تنفيذ [run] عبر الـisolates والعمليات بملفات قفل.
class RescheduleLock {
  RescheduleLock({
    Future<File?> Function()? fileProvider,
    this.acquireTimeout = const Duration(seconds: 10),
    this.staleAfter = const Duration(seconds: 15),
    this.retryInterval = const Duration(milliseconds: 120),
    this.heartbeatInterval = const Duration(seconds: 3),
  }) : _fileProvider = fileProvider ?? _defaultFile;

  final Future<File?> Function() _fileProvider;

  /// أقصى انتظار للحصول على القفل قبل الإكمال دونه، مع
  /// تمديد واحد حتى تقادم حاجب ميت كما في رأس الملف.
  final Duration acquireTimeout;

  /// عمر مرشّح بلا نبض بعده يُعدّ صاحبه ميتًا ويتجاوزه
  /// الانتخاب. الحي ينبض كل [heartbeatInterval]، فلا
  /// يتجاوزه الانتخاب مهما طال انتظاره أو تنفيذه ما دام
  /// محركه حيًا. يلزم أن يكون النبض أسرع بكثير من التقادم
  /// حتى يميّز عمر النبض بين الحي والميت عند المهلة.
  final Duration staleAfter;

  final Duration retryInterval;
  final Duration heartbeatInterval;

  static int _tokenCounter = 0;

  /// في اختبارات الويدجت لا قنوات منصّة ولا حاجة لقفل حقيقي
  /// يتنافس بين ملفات اختبار متوازية؛ الاختبارات التي تريد
  /// القفل تحقن ملفًا مؤقتًا صراحة.
  static Future<File?> _defaultFile() async {
    if (!kIsWeb && Platform.environment['FLUTTER_TEST'] == 'true') {
      return null;
    }
    final support = await getApplicationSupportDirectory();
    return File('${support.path}/reminder_reschedule.lock');
  }

  /// ينفّذ [body] تحت القفل إن أمكن الحصول عليه، ويحرّره
  /// دائمًا عند الانتهاء أو الاستثناء.
  Future<T> run<T>(Future<T> Function() body) async {
    final held = await _acquire();
    if (held == null) return body();
    try {
      return await body();
    } finally {
      await held.release();
    }
  }

  Future<_HeldLock?> _acquire() async {
    final File? lockFile;
    try {
      lockFile = await _fileProvider();
    } catch (e, stack) {
      logAppError('ملف قفل إعادة الجدولة', e, stack);
      return null;
    }
    if (lockFile == null) return null;
    final lock = lockFile;
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final token = '$pid-$stamp-${_tokenCounter++}';
    final candidate = File('${lock.path}.$token');
    try {
      final parent = lock.parent;
      if (!await parent.exists()) await parent.create(recursive: true);
      // اسم فريد: الإنشاء الحصري ينجح دائمًا عمليًا، وفشله
      // يعني تعارض اسم مستحيل أو مجلدًا لا يُكتب فيه.
      await candidate.create(exclusive: true);
      await candidate.writeAsString(token, flush: true);
    } catch (e, stack) {
      logAppError('إنشاء مرشّح قفل إعادة الجدولة', e, stack);
      return null;
    }

    // النبض من لحظة الترشّح لا من الفوز: منتظر في طابور
    // طويل مرشّحه حي ما دام محركه حيًا، فلا يتجاوزه
    // الانتخاب ولا يُنظَّف كميت.
    var markerOwned = false;
    final heartbeat = Timer.periodic(heartbeatInterval, (_) {
      _touch(candidate, token);
      if (markerOwned) _touch(lock, token);
    });

    Future<_HeldLock?> giveUp(Object reason) async {
      heartbeat.cancel();
      try {
        await candidate.delete();
      } catch (_) {
        // بقايا تتقادم ويتجاوزها الانتخاب؛ لا تعطيل للمسار.
      }
      logAppError('قفل إعادة الجدولة', reason);
      return null;
    }

    final waitStarted = DateTime.now();
    var deadline = waitStarted.add(acquireTimeout);
    // سقف كلي للتمديدات: مهلة، ثم تقادم حاجب ميت، ثم
    // مهلتان لطابور يتقدم خلفه. بعده نكمل دون قفل كالمعتاد.
    final hardDeadline = waitStarted.add(
      acquireTimeout + staleAfter + acquireTimeout * 2,
    );
    String? extendedFor;
    var recoveringFromDeadBlocker = false;
    String? lastDeadlineWinner;
    while (true) {
      final _Election election;
      try {
        election = await _elect(lock, candidate, token, stamp);
      } catch (e) {
        return giveUp(e);
      }
      if (election.winnerToken == token && election.blocker == null) {
        // فزنا ولا علامة أجنبية حديثة: نضع علامتنا. علامة
        // متقادمة بقايا حامل ميت (أو نسخة أقدم) تُحذف أولًا؛
        // لا متنافس حي آخر يمسّها لأن الانتخاب حسم الفائز
        // والحاجب الحديث كان سيمنعنا.
        try {
          if (await lock.exists()) await lock.delete();
          await lock.create(exclusive: true);
          await lock.writeAsString(token, flush: true);
          markerOwned = true;
        } catch (_) {
          // العلامة للتوافق والتشخيص؛ الانتخاب هو القفل،
          // وفشل وضعها لا يلغي فوزنا ولا يعطّل الجدولة.
          markerOwned = false;
        }
        return _HeldLock(
          lockFile: lock,
          candidate: candidate,
          token: token,
          markerOwned: markerOwned,
          heartbeat: heartbeat,
        );
      }
      final now = DateTime.now();
      if (!now.isBefore(deadline)) {
        final blocker = election.blocker;
        // حاجب سيموت قبل أن تنقضي مهلة أخرى: نبضه أقدم من
        // أن يكون حيًّا (النبض أسرع بكثير من التقادم) لكنه
        // لم يتقادم بعد. نمدّد حتى تقادمه بدل الإكمال بلا
        // قفل مع بقية المنتظرين. وبعد تقادمه يتقدم الطابور
        // خلفه حاملًا حاملًا، فتغيّر الفائز عند كل مهلة
        // يمدّد مهلة أخرى حتى دورنا أو السقف الكلي؛ دون
        // ذلك تنقضي مهلة آخر الطابور أثناء تنفيذ من قبله
        // فيكمل بلا قفل رغم أن الطابور يتقدم بسلام.
        final deadBlocker =
            blocker != null &&
            extendedFor != blocker.token &&
            blocker.age > staleAfter - acquireTimeout &&
            blocker.age < staleAfter;
        final queueProgressing =
            recoveringFromDeadBlocker &&
            election.winnerToken != lastDeadlineWinner;
        if (now.isBefore(hardDeadline) && (deadBlocker || queueProgressing)) {
          if (deadBlocker) {
            extendedFor = blocker.token;
            recoveringFromDeadBlocker = true;
            deadline = blocker.modified.add(staleAfter).add(retryInterval * 2);
          } else {
            deadline = now.add(acquireTimeout);
          }
          if (deadline.isAfter(hardDeadline)) deadline = hardDeadline;
          lastDeadlineWinner = election.winnerToken;
        } else {
          return giveUp(
            TimeoutException('لم يُحرَّر القفل خلال $acquireTimeout'),
          );
        }
      }
      await Future<void>.delayed(retryInterval);
    }
  }

  /// تجديد وقت تعديل ملفنا؛ إن حُذف (تنظيف ظنّه ميتًا بعد
  /// توقف نبض طويل) يُعاد إنشاؤه باسمه نفسه حتى يبقى
  /// ترتيبنا في الانتخاب. الفشل صامت: أسوأ نتائجه تجاوز
  /// الانتخاب لنا بعد [staleAfter] لا تعطيل الجدولة.
  void _touch(File file, String token) {
    file.setLastModified(DateTime.now()).catchError((_) async {
      try {
        await file.create(exclusive: true);
        await file.writeAsString(token, flush: true);
      } catch (_) {}
      return file;
    });
  }

  /// انتخاب الفائز الآن: أقدم مرشّح حي، مع حاجب العلامة
  /// الأجنبية الحديثة إن وجدت. المرشّحون المتقادمون
  /// يُنظَّفون انتهازيًا (ملفاتهم لا تُنقل ولا تُمسّ حية).
  Future<_Election> _elect(
    File lockFile,
    File candidate,
    String token,
    int stamp,
  ) async {
    final now = DateTime.now();
    final prefix = '${lockFile.path}.';
    var winnerToken = token;
    var winnerStamp = stamp;
    _Blocker? winnerBlocker;
    _Blocker? markerBlocker;

    // علامة حامل حديثة برمز أجنبي تحجب ولو فزنا انتخابًا:
    // حامل نسخة أقدم لا مرشّح له، أو حامل حُذف مرشّحه.
    // المتقادمة لا تحجب وسيحذفها الفائز.
    try {
      final markerStat = await lockFile.stat();
      if (markerStat.type != FileSystemEntityType.notFound) {
        final age = now.difference(markerStat.modified);
        if (age < staleAfter) {
          String? markerToken;
          try {
            markerToken = await lockFile.readAsString();
          } catch (_) {}
          if (markerToken != token) {
            markerBlocker = _Blocker(
              token: 'marker:${markerToken ?? ''}',
              modified: markerStat.modified,
              age: age,
            );
            // ترتيب العلامة بوقت تعديلها: حاملها بدأ قبلنا
            // عادة، فإن بدأ بعد ترشّحنا (نسخة أقدم دخلت
            // أثناء انتظارنا) بقي حاجبًا بالفحص أعلاه ولو
            // بقينا نحن الفائز انتخابًا.
            final markerStamp = markerStat.modified.microsecondsSinceEpoch;
            if (markerStamp < winnerStamp) {
              winnerToken = markerBlocker.token;
              winnerStamp = markerStamp;
              winnerBlocker = markerBlocker;
            }
          }
        }
      }
    } catch (_) {
      // سباق مع تحرير العلامة: الجولة التالية تحسم.
    }

    await for (final entity in lockFile.parent.list(followLinks: false)) {
      if (entity is! File || !entity.path.startsWith(prefix)) continue;
      final name = entity.path.substring(prefix.length);
      // صيغة المرشّح pid-stamp-counter؛ ما عداها بقايا
      // صيغ أقدم (ملفات سرقة مهملة مثلًا) لا تدخل الانتخاب.
      final parts = name.split('-');
      if (parts.length != 3) continue;
      final entityStamp = int.tryParse(parts[1]);
      if (entityStamp == null || int.tryParse(parts[0]) == null) continue;
      if (name == token) continue;
      final FileStat stat;
      try {
        stat = await entity.stat();
      } catch (_) {
        continue;
      }
      if (stat.type == FileSystemEntityType.notFound) continue;
      final age = now.difference(stat.modified);
      if (age >= staleAfter) {
        // ميت: تنظيف انتهازي. حذفه لا يمسّ حيًّا لأن الحي
        // ينبض أسرع بكثير من التقادم، ولو عاد صاحبه بعد
        // توقف طويل أعاد نبضُه إنشاء ملفه بترتيبه نفسه.
        entity.delete().catchError((_) => entity);
        continue;
      }
      if (entityStamp < winnerStamp ||
          (entityStamp == winnerStamp && name.compareTo(winnerToken) < 0)) {
        winnerToken = name;
        winnerStamp = entityStamp;
        winnerBlocker = _Blocker(
          token: name,
          modified: stat.modified,
          age: age,
        );
      }
    }
    return _Election(
      winnerToken: winnerToken,
      // الحاجب لتمديد المهلة: الفائز إن لم نكنه، وإلا
      // العلامة الأجنبية الحديثة إن وجدت.
      blocker: winnerToken != token ? winnerBlocker : markerBlocker,
    );
  }
}

class _Blocker {
  const _Blocker({
    required this.token,
    required this.modified,
    required this.age,
  });

  final String token;
  final DateTime modified;
  final Duration age;
}

class _Election {
  const _Election({required this.winnerToken, required this.blocker});

  final String winnerToken;

  /// من يمنع دخولنا الآن (فائز آخر أو علامة أجنبية حديثة)،
  /// لتمديد المهلة إن كان ميتًا لم يتقادم بعد.
  final _Blocker? blocker;
}

class _HeldLock {
  _HeldLock({
    required this.lockFile,
    required this.candidate,
    required this.token,
    required this.markerOwned,
    required this.heartbeat,
  });

  final File lockFile;
  final File candidate;
  final String token;
  final bool markerOwned;
  final Timer heartbeat;

  Future<void> release() async {
    heartbeat.cancel();
    if (markerOwned) {
      try {
        // لا نحذف إلا علامتنا: إن تقادمت وحلّت محلها علامة
        // غيرنا فحذفها يكسر تسلسله.
        if (await lockFile.readAsString() == token) {
          await lockFile.delete();
        }
      } catch (_) {
        // بقايا تتقادم ويحذفها الفائز التالي.
      }
    }
    try {
      await candidate.delete();
    } catch (_) {
      // بقايا تتقادم ويتجاوزها الانتخاب.
    }
  }
}
