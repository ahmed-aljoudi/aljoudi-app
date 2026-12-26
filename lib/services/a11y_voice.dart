import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import 'settings_service.dart';

/// يقرأ عدد التسبيح واتجاه القبلة بصوت قارئ الشاشة (TalkBack) بس إذا شغّل
/// «اقرأ العدد والقبلة بالصوت» من الإعدادات. مطفأ بالأصل (أحمد فكرة ١٢:
/// «اختيارية»)، وما يُسمع إلا إذا قارئ الشاشة شغّال أصلاً.
class A11yVoice {
  A11yVoice._();
  static DateTime _last = DateTime(0);
  static String? _lastMsg;

  /// [every]: أقل مدة بين قراءتين. [onlyChange]: ما يعيد نفس الكلام
  static void say(
    BuildContext context,
    String msg, {
    Duration every = Duration.zero,
    bool onlyChange = false,
  }) {
    if (!AppScope.read(context).speakA11y) return;
    if (!MediaQuery.of(context).accessibleNavigation) return;
    final now = DateTime.now();
    if (onlyChange && msg == _lastMsg) return;
    if (now.difference(_last) < every) return;
    _last = now;
    _lastMsg = msg;
    SemanticsService.sendAnnouncement(
      View.of(context),
      msg,
      Directionality.of(context),
    );
  }
}
