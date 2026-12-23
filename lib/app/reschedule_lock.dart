// قفل إعادة جدولة التذكيرات عبر الـisolates والعمليات.
//
// إعادة الجدولة قد تنطلق من أكثر من isolate في العملية نفسها
// (واجهة التطبيق، ومحرك الخلفية الذي يشغّله مستقبِل تغيّر
// المنطقة الزمنية/منتصف الليل)، أو من عمليتين إن أُعيد تشغيل
// التطبيق أثناء عمل الخلفية. دون قفل مشترك قد تتداخل عمليتا
// «إلغاء الكل ثم جدولة» فتمحو إحداهما جدولة الأخرى أو تترك
// خليطًا منهما.
//
// لماذا ملف يُنشأ حصريًا لا File.lock؟ قفل Dart على POSIX هو
// fcntl، وهو مرتبط بالعملية لا بفتحة الملف: isolateان في
// العملية نفسها لا يتعارضان عليه أصلًا (تحققنا تجريبيًا)،
// وإغلاق أي واصف يحرّر قفل العملية كلها. وإنشاء مجلد عبر
// Directory.create لا يصلح أيضًا لأنه لا يرمي إن وجد المجلد.
// أما File.create(exclusive: true) فإنشاء ذري O_EXCL ينجح
// لمنشئ واحد فقط، داخل العملية وخارجها، على تخزين التطبيق
// الخاص (تحققنا من سلوك الثلاثة تجريبيًا).
//
// حدود صريحة:
// - الانتظار محدود بمهلة؛ عند تجاوزها نكمل دون قفل (السلوك
//   القديم) بدل تعطيل تسجيل صلاة أو جدولة أطول، لأن حاملًا
//   حيًا يكمل عادة في ثوانٍ، وحاملًا ميتًا يُسرق قفله بعد
//   تقادمه (انظر [staleAfter]).
// - أي خطأ في الوصول إلى ملف القفل (منصة بلا path_provider،
//   اختبارات) يعني الإكمال دون قفل، لا كسر المسار العادي.
// - التحرير مضمون بـfinally وبفحص رمز المالك، فلا نحذف قفل
//   غيرنا إن سُرق قفلنا بعد تقادم طويل.
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../shared/app_log.dart';

/// يسلّسل تنفيذ [run] عبر الـisolates والعمليات بملف قفل.
class RescheduleLock {
  RescheduleLock({
    Future<File?> Function()? fileProvider,
    this.acquireTimeout = const Duration(seconds: 10),
    this.staleAfter = const Duration(seconds: 15),
    this.retryInterval = const Duration(milliseconds: 120),
    this.heartbeatInterval = const Duration(seconds: 3),
  }) : _fileProvider = fileProvider ?? _defaultFile;

  final Future<File?> Function() _fileProvider;

  /// أقصى انتظار للحصول على القفل قبل الإكمال دونه.
  final Duration acquireTimeout;

  /// عمر قفل بلا نبض بعده يُعدّ حامله ميتًا ويُسرق قفله.
  /// الحامل الحي يجدد نبضه كل [heartbeatInterval]، فلا يُسرق
  /// قفله مهما طالت جدولته ما دام محركه حيًا.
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
    final heartbeat = Timer.periodic(heartbeatInterval, (_) {
      // تجديد وقت تعديل ملف القفل؛ الفشل صامت لأن أسوأ
      // نتائجه سرقة قفل بعد [staleAfter] لا تعطيل الجدولة.
      held.file.setLastModified(DateTime.now()).catchError((_) => held.file);
    });
    try {
      return await body();
    } finally {
      heartbeat.cancel();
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
    final token =
        '$pid-${DateTime.now().microsecondsSinceEpoch}-${_tokenCounter++}';
    final deadline = DateTime.now().add(acquireTimeout);
    while (true) {
      try {
        // الإنشاء الحصري هو القفل: ينجح لواحد فقط.
        await lockFile.create(exclusive: true);
      } on FileSystemException {
        // موجود: حامل آخر، أو بقايا حامل ميت، أو مجلد أب
        // غير موجود أصلًا (أول تشغيل قبل إنشاء مجلد الدعم).
        final parent = lockFile.parent;
        if (!await parent.exists()) {
          try {
            await parent.create(recursive: true);
            continue;
          } catch (_) {
            return null;
          }
        }
        if (await _stealIfStale(lockFile, token)) continue;
        if (!DateTime.now().isBefore(deadline)) {
          logAppError(
            'قفل إعادة الجدولة',
            TimeoutException('لم يُحرَّر القفل خلال $acquireTimeout'),
          );
          return null;
        }
        await Future<void>.delayed(retryInterval);
        continue;
      } catch (e, stack) {
        logAppError('إنشاء قفل إعادة الجدولة', e, stack);
        return null;
      }
      // نجح الإنشاء الذري: القفل لنا. كتابة رمز المالك لفحص
      // التحرير؛ فشلها لا يلغي امتلاكنا للملف، والنبض يعمل
      // على وقت تعديل الملف نفسه.
      var tokenWritten = false;
      try {
        await lockFile.writeAsString(token, flush: true);
        tokenWritten = true;
      } catch (_) {
        // فحص التحرير يتعطل، والقفل نفسه قائم بالملف.
      }
      return _HeldLock(lockFile, token, tokenWritten: tokenWritten);
    }
  }

  /// يسرق قفلًا تقادم نبضه (حامله مات: قُتل المحرك بمهلة
  /// مستقبِل البث مثلًا دون تحرير). يعيد true إن أزال القفل
  /// القديم ويستحق إعادة محاولة الإنشاء.
  Future<bool> _stealIfStale(File lockFile, String token) async {
    try {
      final stat = await lockFile.stat();
      if (DateTime.now().difference(stat.modified) < staleAfter) {
        return false;
      }
      // إعادة تسمية ذرية: سارق واحد فقط ينجح، ومن خسر يجد
      // الملف اختفى أو تبدّل فيعيد المحاولة من الإنشاء.
      final trash = File('${lockFile.path}.stale-$token');
      await lockFile.rename(trash.path);
      try {
        await trash.delete();
      } catch (_) {
        // بقايا مهملة باسم فريد؛ لا تؤثر في القفل الجديد.
      }
      return true;
    } catch (_) {
      // سباق مع تحرير/سرقة أخرى: إعادة المحاولة تحسم.
      return false;
    }
  }
}

class _HeldLock {
  _HeldLock(this.file, this.token, {required this.tokenWritten});

  final File file;
  final String token;
  final bool tokenWritten;

  Future<void> release() async {
    if (tokenWritten) {
      try {
        // لا نحذف إلا قفلنا: إن سُرق بعد تقادم طويل صار الملف
        // الحالي لغيرنا وحذفه يكسر تسلسله.
        final current = await file.readAsString();
        if (current != token) return;
      } catch (_) {
        // رمزنا مكتوب لكنه غير مقروء الآن: الملف تبدّل أو
        // حُذف؛ لا نحذف ما لا نتحقق من ملكيته.
        return;
      }
    }
    try {
      await file.delete();
    } catch (_) {
      // بقايا ستُسرق بعد تقادمها؛ لا تعطيل للمسار العادي.
    }
  }
}
