// اتجاه القبلة: حساب دائرة عظمى إلى الكعبة، وبوصلة من
// مستشعر دوران الجهاز عبر قناة أصلية (دون مكتبات جديدة).
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../location/cities.dart';
import '../prayer_times/numerals.dart';
import '../prayer_times/prayer_models.dart';

const kaabaLatitude = 21.4225;
const kaabaLongitude = 39.8262;

/// اتجاه القبلة بالدرجات من الشمال الحقيقي باتجاه عقارب
/// الساعة (٠..٣٦٠) من إحداثيات معطاة.
double qiblaBearing(double latitude, double longitude) {
  final lat = latitude * math.pi / 180;
  final kaabaLat = kaabaLatitude * math.pi / 180;
  final deltaLng = (kaabaLongitude - longitude) * math.pi / 180;
  final y = math.sin(deltaLng);
  final x =
      math.cos(lat) * math.tan(kaabaLat) - math.sin(lat) * math.cos(deltaLng);
  final bearing = math.atan2(y, x) * 180 / math.pi;
  return (bearing + 360) % 360;
}

/// أقصر فرق زاوي موقّع من [from] إلى [to] بالدرجات (-١٨٠..١٨٠).
double angleDifference(double from, double to) {
  var diff = (to - from) % 360;
  if (diff > 180) diff -= 360;
  if (diff < -180) diff += 360;
  return diff;
}

String compassDirectionLabel(double bearing) {
  const labels = [
    'الشمال',
    'الشمال الشرقي',
    'الشرق',
    'الجنوب الشرقي',
    'الجنوب',
    'الجنوب الغربي',
    'الغرب',
    'الشمال الغربي',
  ];
  return labels[(((bearing % 360) + 22.5) ~/ 45) % 8];
}

/// قراءة بوصلة: اتجاه الجهاز من الشمال المغناطيسي، ودقة
/// المستشعر (٠ غير موثوقة .. ٣ عالية) إن أبلغها النظام.
class CompassReading {
  const CompassReading({required this.heading, this.accuracy});
  final double heading;
  final int? accuracy;
}

const _compassChannel = EventChannel('com.yusufsuleiman.iwan/compass');

Stream<CompassReading> deviceCompassStream() {
  return _compassChannel.receiveBroadcastStream().map((event) {
    final map = (event as Map).cast<String, dynamic>();
    return CompassReading(
      heading: (map['heading'] as num).toDouble(),
      accuracy: (map['accuracy'] as num?)?.toInt(),
    );
  });
}

class QiblaScreen extends StatelessWidget {
  const QiblaScreen({super.key, required this.state, this.headingStream});

  final AppState state;

  /// تُحقن في الاختبارات واللقطات؛ الافتراضي مستشعر الجهاز.
  final Stream<CompassReading>? headingStream;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('القبلة')),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final settings = state.settings;
          final bearing = qiblaBearing(
            settings.effectiveLatitude,
            settings.effectiveLongitude,
          );
          final city = cityForSettings(settings);
          final locationLabel = settings.locationMode == LocationMode.gps
              ? (settings.hasCoordinates
                    ? 'من موقعك الحالي'
                    : 'من القاهرة مؤقتًا — حدّد موقعك من الإعدادات')
              : (city?.label ?? '${settings.city}، ${settings.country}');
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Text(
                'اتجاه القبلة $locationLabel: '
                '${formatNumber(bearing.round(), settings.numerals)}° '
                'من الشمال (${compassDirectionLabel(bearing)}).',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(height: 1.7),
              ),
              const SizedBox(height: 20),
              StreamBuilder<CompassReading>(
                stream: headingStream ?? deviceCompassStream(),
                builder: (context, snapshot) {
                  final reading = snapshot.data;
                  final heading = reading?.heading;
                  final diff = heading == null
                      ? null
                      : angleDifference(heading, bearing);
                  final aligned = diff != null && diff.abs() <= 3;
                  return Column(
                    children: [
                      Center(
                        child: SizedBox(
                          width: 300,
                          height: 300,
                          child: CustomPaint(
                            painter: _CompassPainter(
                              heading: heading ?? 0,
                              bearing: bearing,
                              aligned: aligned,
                              scheme: scheme,
                              numerals: settings.numerals,
                              fontFamily:
                                  theme.textTheme.bodyMedium?.fontFamily,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (snapshot.hasError || heading == null)
                        _HintCard(
                          icon: Icons.explore_off_outlined,
                          text:
                              'بوصلة الجهاز غير متاحة الآن. القبلة '
                              'على ${formatNumber(bearing.round(), settings.numerals)}° '
                              'من الشمال (${compassDirectionLabel(bearing)})؛ '
                              'يمكنك الاستعانة ببوصلة أخرى أو بمعلم معروف.',
                        )
                      else if (aligned)
                        _HintCard(
                          icon: Icons.check_circle,
                          text: 'أنت متجه إلى القبلة الآن، تقبّل الله.',
                          highlight: true,
                        )
                      else
                        _HintCard(
                          icon: diff! > 0
                              ? Icons.rotate_right
                              : Icons.rotate_left,
                          text:
                              'أدر الهاتف ${diff > 0 ? 'يمينًا' : 'يسارًا'} '
                              'نحو ${formatNumber(diff.abs().round(), settings.numerals)}° '
                              'حتى يستقر مؤشر الكعبة أعلى البوصلة.',
                        ),
                      if (reading?.accuracy != null &&
                          reading!.accuracy! <= 1) ...[
                        const SizedBox(height: 12),
                        const _HintCard(
                          icon: Icons.compass_calibration_outlined,
                          text:
                              'دقة البوصلة منخفضة. حرّك الهاتف على شكل '
                              'رقم ٨ بعيدًا عن المعادن والمغناطيسات '
                              'لمعايرتها.',
                        ),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              Text(
                'الاتجاه محسوب بالدائرة العظمى إلى الكعبة المشرفة '
                'من إحداثيات موقعك، والبوصلة تقرأ الشمال '
                'المغناطيسي؛ قد يختلف قليلًا عن الشمال الحقيقي '
                'بحسب مكانك.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.7,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HintCard extends StatelessWidget {
  const _HintCard({
    required this.icon,
    required this.text,
    this.highlight = false,
  });

  final IconData icon;
  final String text;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      color: highlight ? scheme.primaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              icon,
              color: highlight
                  ? scheme.onPrimaryContainer
                  : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.65),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompassPainter extends CustomPainter {
  const _CompassPainter({
    required this.heading,
    required this.bearing,
    required this.aligned,
    required this.scheme,
    required this.numerals,
    this.fontFamily,
  });

  final double heading;
  final double bearing;
  final bool aligned;
  final ColorScheme scheme;
  final NumeralSystem numerals;
  final String? fontFamily;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 8;

    // قرص البوصلة.
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = scheme.surfaceContainerLow,
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = aligned ? IwanColors.gold : scheme.outlineVariant
        ..style = PaintingStyle.stroke
        ..strokeWidth = aligned ? 3.5 : 1.5,
    );

    // القرص يدور عكس اتجاه الجهاز، فيبقى الشمال في مكانه الحقيقي.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-heading * math.pi / 180);

    final tickPaint = Paint()
      ..color = scheme.outline
      ..strokeWidth = 1.4;
    for (var degree = 0; degree < 360; degree += 15) {
      final angle = degree * math.pi / 180;
      final major = degree % 90 == 0;
      final outer = Offset(
        math.sin(angle) * (radius - 6),
        -math.cos(angle) * (radius - 6),
      );
      final inner = Offset(
        math.sin(angle) * (radius - (major ? 22 : 15)),
        -math.cos(angle) * (radius - (major ? 22 : 15)),
      );
      canvas.drawLine(inner, outer, tickPaint);
    }

    void label(String text, double degree, Color color, double fontSize) {
      final angle = degree * math.pi / 180;
      final offset = Offset(
        math.sin(angle) * (radius - 42),
        -math.cos(angle) * (radius - 42),
      );
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: color,
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
            fontFamily: fontFamily,
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      // الحروف تبقى مقروءة مهما دار القرص.
      canvas.save();
      canvas.translate(offset.dx, offset.dy);
      canvas.rotate(heading * math.pi / 180);
      painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
      canvas.restore();
    }

    label('ش', 0, scheme.error, 20);
    label('ق', 90, scheme.onSurfaceVariant, 16);
    label('ج', 180, scheme.onSurfaceVariant, 16);
    label('غ', 270, scheme.onSurfaceVariant, 16);

    // مؤشر القبلة: سهم ذهبي ونجمة عند اتجاه الكعبة.
    final qiblaAngle = bearing * math.pi / 180;
    final direction = Offset(math.sin(qiblaAngle), -math.cos(qiblaAngle));
    final tip = direction * (radius - 30);
    final base = direction * 34;
    final perpendicular = Offset(direction.dy, -direction.dx);
    final arrow = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(base.dx + perpendicular.dx * 13, base.dy + perpendicular.dy * 13)
      ..lineTo(base.dx - perpendicular.dx * 13, base.dy - perpendicular.dy * 13)
      ..close();
    canvas.drawPath(
      arrow,
      Paint()..color = aligned ? IwanColors.goldDark : IwanColors.gold,
    );
    canvas.drawCircle(
      direction * (radius - 58),
      7,
      Paint()..color = IwanColors.deepTeal,
    );
    canvas.drawCircle(
      direction * (radius - 58),
      7,
      Paint()
        ..color = IwanColors.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.restore();

    // مؤشر أعلى ثابت: اتجاه واجهة الهاتف.
    final marker = Path()
      ..moveTo(center.dx, center.dy - radius + 2)
      ..lineTo(center.dx - 9, center.dy - radius + 20)
      ..lineTo(center.dx + 9, center.dy - radius + 20)
      ..close();
    canvas.drawPath(marker, Paint()..color = scheme.primary);
    canvas.drawCircle(center, 7, Paint()..color = scheme.primary);
  }

  @override
  bool shouldRepaint(_CompassPainter old) =>
      old.heading != heading ||
      old.bearing != bearing ||
      old.aligned != aligned ||
      old.scheme != scheme ||
      old.fontFamily != fontFamily;
}
