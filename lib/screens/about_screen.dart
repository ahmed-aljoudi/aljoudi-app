import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../services/app_info.dart';
import '../services/share_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// عن التطبيق + سياسة الخصوصية + المصادر والتراخيص
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const String privacyText =
      'تطبيق الجودي ما يجمع أي معلومات شخصية، وما يحتاج حساب أو تسجيل دخول.\n\n'
      '• ما يستخدم الإنترنت لأي شي: القرآن والأذكار والمواقيت كلها محفوظة داخل التطبيق.\n'
      '• ما يطلب إذن الموقع (GPS)، والمدينة تختارها انت بنفسك.\n'
      '• البوصلة تُستخدم بس لعرض اتجاه القبلة وما تنحفظ.\n'
      '• إعداداتك (المدينة، عدادات المسبحة، آخر صفحة) تنحفظ على جهازك فقط.\n'
      '• ماكو إعلانات، وماكو أي جهة ثانية تستلم بياناتك.\n'
      '• التنبيهات تنجدول على جهازك نفسه.\n\n'
      'إذا مسحت التطبيق، تنمسح كل بياناته من جهازك.';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('عن التطبيق')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 30),
        children: [
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: Image.asset(
                'assets/images/app_icon.png',
                width: 110,
                height: 110,
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            AppConfig.appNameAr,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTheme.duaFont,
              fontSize: 38,
              fontWeight: FontWeight.w700,
              color: AppColors.green,
            ),
          ),
          Text(
            'الإصدار ${AppInfo.version}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, color: AppColors.textSoft),
          ),
          const SizedBox(height: 12),
          Card(
            color: AppColors.goldLight,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                AppConfig.dedication,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: AppTheme.duaFont,
                  fontSize: 21,
                  height: 1.7,
                  color: AppColors.green,
                ),
              ),
            ),
          ),
          const SectionTitle('سياسة الخصوصية', icon: Icons.privacy_tip),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                privacyText,
                style: TextStyle(fontSize: 17, height: 1.7),
              ),
            ),
          ),
          if (!AppConfig.isPlaceholder(AppConfig.privacyPolicyUrl))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: OutlinedButton.icon(
                onPressed: () =>
                    ShareService.openUrl(AppConfig.privacyPolicyUrl),
                icon: const Icon(Icons.open_in_new),
                label: const Text('سياسة الخصوصية الكاملة'),
              ),
            ),
          const SectionTitle('المصادر', icon: Icons.menu_book),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                '• نص القرآن الكريم: مشروع تنزيل (Tanzil.net)، برخصة Creative Commons Attribution 3.0، منقول حرفياً بدون تعديل.\n'
                '• الأذكار: من كتاب حصن المسلم وكتب السنة المذكورة تحت كل ذكر.\n'
                '• حساب المواقيت والقبلة: مكتبة Adhan المفتوحة المصدر (رخصة MIT).\n'
                '• الخطوط: أميري (Amiri) وتجوال (Tajawal) برخصة SIL Open Font License.',
                style: TextStyle(fontSize: 16, height: 1.7),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: OutlinedButton.icon(
              onPressed: () => showLicensePage(
                context: context,
                applicationName: AppConfig.appNameAr,
                applicationVersion: AppInfo.version,
              ),
              icon: const Icon(Icons.description),
              label: const Text('تراخيص المكتبات المستخدمة'),
            ),
          ),
        ],
      ),
    );
  }
}
