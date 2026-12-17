import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'settings_service.dart';

/// "اختر خلفية من صورك": المستخدم يختار صورة من موبايله لخلفية بطاقة الصلاة.
/// الصورة تنحفظ نسخة منها داخل التطبيق بس، على موبايله، وما تطلع لأي مكان.
/// ما نحتاج أي صلاحية: أندرويد يفتح منتقي الصور مالته.
class UserBackground {
  UserBackground._();

  /// رقم الخلفية بـ [SettingsService.homeScene] لما تكون من صور المستخدم.
  static const String sceneId = 'photo';

  /// يفتح الصور ويحفظ اللي يختاره. يرجّع true إذا اختار صورة.
  static Future<bool> pick(SettingsService s, {ImagePicker? picker}) async {
    try {
      final x = await (picker ?? ImagePicker()).pickImage(
        source: ImageSource.gallery,
        maxWidth: 1440,
        maxHeight: 2560,
        imageQuality: 85,
      );
      if (x == null) return false;
      final dir = await getApplicationDocumentsDirectory();
      final name = 'home_bg_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final saved = await File(x.path).copy('${dir.path}/$name');
      final old = s.userBgPath;
      await s.setUserBg(saved.path);
      if (old.isNotEmpty && old != saved.path) {
        try {
          await File(old).delete();
        } catch (_) {}
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// يشيل صورة المستخدم ويرجّع بدون خلفية.
  static Future<void> remove(SettingsService s) async {
    final old = s.userBgPath;
    await s.setUserBg('');
    if (old.isNotEmpty) {
      try {
        await File(old).delete();
      } catch (_) {}
    }
  }

  /// ملف الصورة إذا موجود.
  static File? file(SettingsService s) {
    if (s.userBgPath.isEmpty) return null;
    final f = File(s.userBgPath);
    return f.existsSync() ? f : null;
  }
}
