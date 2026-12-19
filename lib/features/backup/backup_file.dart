// حفظ ملف النسخة الاحتياطية وفتحه عبر منتقي ملفات أندرويد
// (Storage Access Framework): المستخدم يختار المكان بنفسه
// (التنزيلات، Drive...) دون أي إذن تخزين. قناة أصلية صغيرة
// بنفس نمط قناة الودجت، دون مكتبات إضافية.
import 'package:flutter/services.dart';

import 'backup.dart';

const _channel = MethodChannel('com.yusufsuleiman.iwan/backup');

/// يحفظ [content] في ملف يختاره المستخدم باسم مقترح [fileName].
/// يعيد false إن ألغى المستخدم الاختيار.
Future<bool> saveBackupFile(String fileName, String content) async {
  try {
    final saved = await _channel.invokeMethod<bool>('save', {
      'fileName': fileName,
      'content': content,
    });
    return saved ?? false;
  } on PlatformException {
    throw const BackupException('تعذّر حفظ ملف النسخة. حاول مرة أخرى.');
  } on MissingPluginException {
    throw const BackupException('حفظ النسخة غير متاح على هذا الجهاز.');
  }
}

/// يفتح ملفًا يختاره المستخدم ويعيد محتواه نصيًا، أو null إن
/// ألغى الاختيار.
Future<String?> openBackupFile() async {
  try {
    return await _channel.invokeMethod<String>('open');
  } on PlatformException catch (e) {
    throw BackupException(
      e.code == 'too_large'
          ? 'ملف النسخة كبير جدًا، فلم نستورده.'
          : 'تعذّر قراءة الملف. حاول مرة أخرى.',
    );
  } on MissingPluginException {
    throw const BackupException('استيراد النسخة غير متاح على هذا الجهاز.');
  }
}
