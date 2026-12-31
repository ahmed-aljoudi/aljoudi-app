import 'package:material_ui/material_ui.dart';

/// قسم بالرئيسية: رقمه، أيقونته ومفتاح اسمه
class HomeTileDef {
  const HomeTileDef(this.id, this.icon, this.labelKey);
  final String id;
  final IconData icon;
  final String labelKey;
}

/// الأقسام بترتيبها الأصلي
const List<HomeTileDef> kHomeTiles = [
  // القرآن وصحّح ترتيلي والأذكار انشالت من الرئيسية (أحمد ٣١ ك١: «شيلها من
  // الرئيسية»): إلهن أزرار بالشريط تحت، حتى ما تتكرر.
  HomeTileDef('qibla', Icons.explore_rounded, 'home_qibla'),
  HomeTileDef('hadith', Icons.auto_stories_rounded, 'home_hadith'),
  HomeTileDef('lessons', Icons.school_rounded, 'lessons_title'),
  HomeTileDef('library', Icons.local_library_rounded, 'home_library'),
  // أقسام الاستماع الست انشالت من الرئيسية (أحمد ٣١ ك١: «شيلها من
  // الرئيسية»): هي بس بتبويب «استمع» بالشريط تحت، حتى ما تتكرر.
  HomeTileDef('goals', Icons.task_alt_rounded, 'home_goals'),
  HomeTileDef('friday', Icons.event_note_rounded, 'home_friday'),
  HomeTileDef('prayers', Icons.self_improvement_rounded, 'home_prayers'),
  HomeTileDef('wasaya', Icons.auto_awesome_rounded, 'home_wasaya'),
  HomeTileDef('kids', Icons.child_care_rounded, 'home_kids'),
  HomeTileDef('car', Icons.place_rounded, 'home_places'),
  HomeTileDef('ramadan', Icons.nights_stay_rounded, 'ramadan_title'),
  HomeTileDef('fasting', Icons.event_available_rounded, 'fasting_title'),
  HomeTileDef('week', Icons.access_time_filled, 'home_week_times'),
  HomeTileDef('share', Icons.volunteer_activism, 'home_share_app'),
  HomeTileDef('contact', Icons.forum_rounded, 'home_contact'),
  HomeTileDef('guide', Icons.help_outline_rounded, 'home_guide'),
  HomeTileDef('about', Icons.info_outline, 'home_about'),
];

/// الأقسام اللي تبين بالرئيسية أول مرة (٩)، والباقي بزر «كل الأقسام».
/// يختار غيرها من زر القلم (أحمد ٢٦ ك١ فكرة ١٤: «موافق هسه»).
/// أقسام الاستماع الستة مو بيها: بتبويب «استمع» بس.
const List<String> kHomeMainDefault = [
  'qibla',
  'hadith',
  'lessons',
  'library',
  'prayers',
  'week',
];

/// البطاقات اللي فوك الأقسام وتنخفى إذا يريد
const List<String> kHomeCards = [
  'card_prayers',
  'card_today',
  'card_dua',
  'card_hadith',
];

/// الأقسام بالترتيب اللي اختاره (والجديدة بآخرها)
List<HomeTileDef> orderedHomeTiles(List<String> order) {
  final byId = {for (final t in kHomeTiles) t.id: t};
  final out = <HomeTileDef>[
    for (final id in order)
      if (byId.containsKey(id)) byId[id]!,
  ];
  for (final t in kHomeTiles) {
    if (!out.contains(t)) out.add(t);
  }
  return out;
}
