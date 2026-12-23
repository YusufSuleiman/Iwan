// اختبارات قفل إعادة الجدولة عبر الـisolates والعمليات:
// نسختا قفل على الملف نفسه تحاكيان isolateين (الذاكرة
// منفصلة والملف مشترك، كما في محرك الخلفية والواجهة).
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/app/reschedule_lock.dart';

void main() {
  late Directory tempDir;
  late File lockFile;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('iwan_lock_test');
    lockFile = File('${tempDir.path}/reminder_reschedule.lock');
  });

  tearDown(() async {
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  RescheduleLock lock({
    Duration acquireTimeout = const Duration(seconds: 5),
    Duration staleAfter = const Duration(seconds: 15),
    Duration heartbeatInterval = const Duration(seconds: 3),
  }) => RescheduleLock(
    fileProvider: () async => lockFile,
    acquireTimeout: acquireTimeout,
    staleAfter: staleAfter,
    retryInterval: const Duration(milliseconds: 20),
    heartbeatInterval: heartbeatInterval,
  );

  test('نسختان على الملف نفسه تتسلسلان ولا تتداخلان', () async {
    final order = <String>[];
    final firstGate = Completer<void>();
    final first = lock().run(() async {
      order.add('first-start');
      await firstGate.future;
      order.add('first-end');
    });
    // نمنح الأولى فرصة الإمساك بالقفل قبل بدء الثانية.
    await Future<void>.delayed(const Duration(milliseconds: 100));
    final second = lock().run(() async {
      order.add('second-start');
      order.add('second-end');
    });
    await Future<void>.delayed(const Duration(milliseconds: 150));
    // الثانية منتظرة: لم تبدأ رغم مرور وقت يكفي لبدئها لو
    // كان القفل داخل العملية فقط (كقفل fcntl).
    expect(order, ['first-start']);
    firstGate.complete();
    await Future.wait([first, second]);
    expect(order, ['first-start', 'first-end', 'second-start', 'second-end']);
    expect(await lockFile.exists(), isFalse);
  });

  test('الاستثناء داخل الجسم يحرّر القفل', () async {
    await expectLater(
      lock().run<void>(() async => throw StateError('فشل مقصود')),
      throwsStateError,
    );
    expect(await lockFile.exists(), isFalse);
    // القفل التالي ينجح فورًا لا بعد تقادم.
    var ran = false;
    await lock(acquireTimeout: const Duration(milliseconds: 300))
        .run(() async => ran = true);
    expect(ran, isTrue);
  });

  test('تجاوز مهلة الانتظار يكمل دون قفل ولا يحذف قفل الحامل', () async {
    final gate = Completer<void>();
    final holder = lock().run(() => gate.future);
    await Future<void>.delayed(const Duration(milliseconds: 100));

    var ranUnlocked = false;
    await lock(acquireTimeout: const Duration(milliseconds: 200))
        .run(() async => ranUnlocked = true);
    expect(ranUnlocked, isTrue);
    // ملف الحامل ما زال قائمًا: المنتظر المتجاوز للمهلة لم
    // يسرقه ولم يحذفه عند «تحريره».
    expect(await lockFile.exists(), isTrue);

    gate.complete();
    await holder;
    expect(await lockFile.exists(), isFalse);
  });

  test('قفل متقادم بلا نبض يُسرق، وقفل حي لا يُسرق', () async {
    // بقايا حامل مات قبل ساعة.
    await lockFile.writeAsString('dead-holder');
    await lockFile.setLastModified(
      DateTime.now().subtract(const Duration(hours: 1)),
    );
    var ran = false;
    await lock(acquireTimeout: const Duration(seconds: 2))
        .run(() async => ran = true);
    expect(ran, isTrue);
    expect(await lockFile.exists(), isFalse);

    // قفل أجنبي حديث النبض: الانتظار حتى يحرّره صاحبه.
    await lockFile.writeAsString('live-holder');
    var entered = false;
    final waiting = lock().run(() async => entered = true);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(entered, isFalse);
    await lockFile.delete();
    await waiting;
    expect(entered, isTrue);
  });

  test('نبض الحامل الحي يمنع سرقة قفله مهما طال جسمه', () async {
    final order = <String>[];
    final holder =
        lock(
          staleAfter: const Duration(milliseconds: 300),
          heartbeatInterval: const Duration(milliseconds: 50),
        ).run(() async {
          order.add('holder-start');
          await Future<void>.delayed(const Duration(milliseconds: 800));
          order.add('holder-end');
        });
    await Future<void>.delayed(const Duration(milliseconds: 100));
    final waiter = lock(staleAfter: const Duration(milliseconds: 300))
        .run(() async => order.add('waiter'));
    await Future.wait([holder, waiter]);
    // دون نبض كان المنتظر سيسرق القفل بعد ٣٠٠ms ويدخل قبل
    // انتهاء الحامل.
    expect(order, ['holder-start', 'holder-end', 'waiter']);
  });

  test('غياب ملف القفل أو فشل مزوّده لا يكسر المسار العادي', () async {
    var ran = 0;
    await RescheduleLock(fileProvider: () async => null).run(() async => ran++);
    await RescheduleLock(fileProvider: () async => throw StateError('لا منصة'))
        .run(() async => ran++);
    expect(ran, 2);
  });
}
