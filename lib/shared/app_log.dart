// تسجيل أخطاء محلي لمسارات البيانات والخلفية.
//
// كثير من المسارات تبتلع الخطأ عمدًا حتى لا يتعطل التطبيق
// (إشعار تعذّر، كاش تالف، ودجت غير متاح)، لكن الابتلاع الصامت
// تمامًا يصعّب التشخيص. هذا يسجّل في سجل المطوّر المحلي فقط:
// لا شبكة، لا بيانات مستخدم، ولا يغيّر أي سلوك.
import 'dart:developer' as developer;

void logAppError(String context, Object error, [StackTrace? stackTrace]) {
  developer.log(
    'تعذّر: $context',
    name: 'iwan',
    error: error,
    stackTrace: stackTrace,
  );
}
