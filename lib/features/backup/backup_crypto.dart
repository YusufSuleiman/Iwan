// تشفير اختياري لملف النسخة الاحتياطية بكلمة مرور:
// AES-256-GCM (تشفير موثّق) بمفتاح مشتق من كلمة المرور عبر
// PBKDF2-HMAC-SHA256 بـ ٦٠٠ ألف تكرار (توصية OWASP)، وملح
// وnonce عشوائيان لكل ملف. معلمات التشفير داخل غلاف JSON
// ومربوطة بالنص المشفر كبيانات موثّقة إضافية (AAD)، فأي عبث
// بها أو بالنص يفشل فك التشفير. كلمة مرور خاطئة وملف معبث
// به لا يمكن التمييز بينهما، والرسالة العربية تقول ذلك.
//
// التنفيذ من حزمة cryptography بـ Dart النقي، لا تشفير
// مكتوب يدويًا ولا كود أصلي إضافي. اشتقاق المفتاح يستغرق
// بضع ثوانٍ عند التصدير والاستيراد فقط، ويتوقف دوريًا فلا
// تتجمد الواجهة أثناءه.
import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

import 'backup.dart';

const _algorithm = 'aes-256-gcm';
const _kdf = 'pbkdf2-hmac-sha256';

/// تكرارات PBKDF2 عند إنشاء نسخة مشفرة جديدة.
const backupKdfIterations = 600000;

// حدود قبول معلمات ملف وارد: أضعف من ذلك مرفوض، وأعلى من
// ذلك قد يعلّق الجهاز عند الفك (حماية من ملف خبيث).
const _minIterations = 100000;
const _maxIterations = 2000000;

/// هل هذا الملف نسخة مشفرة تحتاج كلمة مرور؟ يرمي
/// [BackupException] إن لم يكن نسخة إيوان أصلًا أو كان من
/// إصدار أحدث، قبل أي مطالبة بكلمة مرور.
bool backupNeedsPassword(String raw) {
  final envelope = _parseEnvelope(raw);
  return envelope['encrypted'] == true;
}

/// حجم غلاف النسخة المشفرة المتوقع بالبايتات لنص عادي
/// حجمه [plainBytes]: النص المشفر بطول النص نفسه، وbase64
/// يضخّمه إلى أربعة أثلاث، فوق هيكل الغلاف ومعلماته.
/// الغلاف كله ASCII فبايتاته طوله.
int encryptedBackupBytesEstimate(
  int plainBytes, {
  int iterations = backupKdfIterations,
}) {
  final skeleton = const JsonEncoder.withIndent('  ').convert({
    'format': backupFormatMarker,
    'version': backupFormatVersion,
    'encrypted': true,
    'encryption': {
      'algorithm': _algorithm,
      'kdf': _kdf,
      'iterations': iterations,
      // أطوال base64 الثابتة للملح والـnonce وبصمة التوثيق.
      'salt': 'x' * 24,
      'nonce': 'x' * 16,
      'mac': 'x' * 24,
    },
    'ciphertext': '',
  });
  final ciphertextBase64 = 4 * ((plainBytes + 2) ~/ 3);
  return skeleton.length + ciphertextBase64;
}

/// يشفّر نص نسخة عادية [plainJson] بكلمة [password] ويعيد
/// غلاف JSON جاهزًا للحفظ.
///
/// يرفض قبل اشتقاق المفتاح إن كان الغلاف سيتجاوز حد
/// الاستيراد: نص عادي ضمن الحد قد يتجاوزه مشفرًا بتضخيم
/// base64، وحفظ نسخة لا تُستورد خيانة لثقة المستخدم بها.
Future<String> encryptBackup(
  String plainJson,
  String password, {
  int iterations = backupKdfIterations,
}) async {
  const tooLargeMessage =
      'بياناتك أكبر مما يتسع له حد الاستيراد في نسخة محمية '
      'بكلمة مرور، فلم نحفظ نسخة لا يمكن استيرادها لاحقًا.';
  if (encryptedBackupBytesEstimate(
        backupContentBytes(plainJson),
        iterations: iterations,
      ) >
      maxBackupBytes) {
    throw const BackupException(tooLargeMessage);
  }
  final random = Random.secure();
  final salt = [for (var i = 0; i < 16; i++) random.nextInt(256)];
  final key = await _deriveKey(password, salt, iterations);
  final box = await AesGcm.with256bits().encrypt(
    utf8.encode(plainJson),
    secretKey: key,
    aad: _aad(iterations, salt),
  );
  final envelope = {
    'format': backupFormatMarker,
    'version': backupFormatVersion,
    'encrypted': true,
    'encryption': {
      'algorithm': _algorithm,
      'kdf': _kdf,
      'iterations': iterations,
      'salt': base64Encode(salt),
      'nonce': base64Encode(box.nonce),
      'mac': base64Encode(box.mac.bytes),
    },
    'ciphertext': base64Encode(box.cipherText),
  };
  final content = const JsonEncoder.withIndent('  ').convert(envelope);
  // حارس أخير على الناتج الفعلي إن اختلف التقدير عنه.
  ensureBackupWithinImportLimit(content, message: tooLargeMessage);
  return content;
}

/// يفك تشفير غلاف نسخة مشفرة ويعيد نص النسخة العادية، الذي
/// يمر بعدها بتحقق [IwanBackup.decode] الصارم كالمعتاد.
/// كلمة خاطئة أو عبث بالملف: [BackupException] دون أي أثر.
Future<String> decryptBackup(String raw, String password) async {
  final envelope = _parseEnvelope(raw);
  if (envelope['encrypted'] != true) {
    throw const BackupException('هذه النسخة ليست محمية بكلمة مرور.');
  }
  final encryption = envelope['encryption'];
  if (encryption is! Map<String, dynamic> ||
      encryption['algorithm'] != _algorithm ||
      encryption['kdf'] != _kdf) {
    throw const _MalformedEnvelope();
  }
  final iterations = encryption['iterations'];
  if (iterations is! int ||
      iterations < _minIterations ||
      iterations > _maxIterations) {
    throw const _MalformedEnvelope();
  }
  final salt = _base64Field(encryption['salt'], minLength: 16, maxLength: 64);
  final nonce = _base64Field(encryption['nonce'], exactLength: 12);
  final mac = _base64Field(encryption['mac'], exactLength: 16);
  final ciphertext = _base64Field(
    envelope['ciphertext'],
    minLength: 1,
    maxLength: maxBackupBytes,
  );

  final key = await _deriveKey(password, salt, iterations);
  final List<int> plainBytes;
  try {
    plainBytes = await AesGcm.with256bits().decrypt(
      SecretBox(ciphertext, nonce: nonce, mac: Mac(mac)),
      secretKey: key,
      aad: _aad(iterations, salt),
    );
  } on SecretBoxAuthenticationError {
    throw const BackupException(
      'كلمة المرور غير صحيحة أو ملف النسخة تالف، فلم نستورده. '
      'لم تتغير بياناتك.',
    );
  }
  try {
    return utf8.decode(plainBytes);
  } catch (_) {
    throw const _MalformedEnvelope();
  }
}

Future<SecretKey> _deriveKey(String password, List<int> salt, int iterations) {
  return Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: iterations,
    bits: 256,
  ).deriveKey(secretKey: SecretKey(utf8.encode(password)), nonce: salt);
}

/// ربط معلمات الغلاف بالنص المشفر: تغيير التكرارات أو الملح
/// في الملف يكسر التوثيق بدل إضعاف الحماية بصمت.
List<int> _aad(int iterations, List<int> salt) => utf8.encode(
  '$backupFormatMarker|$backupFormatVersion|$_algorithm|$_kdf|'
  '$iterations|${base64Encode(salt)}',
);

Map<String, dynamic> _parseEnvelope(String rawInput) {
  final raw = stripBackupBom(rawInput);
  if (raw.length > maxBackupBytes || backupContentBytes(raw) > maxBackupBytes) {
    throw const BackupException('ملف النسخة كبير جدًا، فلم نستورده.');
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } catch (_) {
    throw const BackupException('هذا الملف ليس نسخة احتياطية صالحة من إيوان.');
  }
  if (decoded is! Map<String, dynamic> ||
      decoded['format'] != backupFormatMarker) {
    throw const BackupException('هذا الملف ليس نسخة احتياطية صالحة من إيوان.');
  }
  final version = decoded['version'];
  if (version is! int || version < 1) {
    throw const BackupException('ملف النسخة تالف، فلم نستورده.');
  }
  if (version > backupFormatVersion) {
    throw const BackupException(
      'هذه النسخة من إصدار أحدث من إيوان؛ حدّث التطبيق أولًا '
      'ثم استوردها.',
    );
  }
  return decoded;
}

List<int> _base64Field(
  Object? value, {
  int? exactLength,
  int minLength = 0,
  int maxLength = 1 << 30,
}) {
  if (value is! String) throw const _MalformedEnvelope();
  final List<int> bytes;
  try {
    bytes = base64Decode(value);
  } catch (_) {
    throw const _MalformedEnvelope();
  }
  if ((exactLength != null && bytes.length != exactLength) ||
      bytes.length < minLength ||
      bytes.length > maxLength) {
    throw const _MalformedEnvelope();
  }
  return bytes;
}

class _MalformedEnvelope extends BackupException {
  const _MalformedEnvelope() : super('ملف النسخة تالف، فلم نستورده.');
}
