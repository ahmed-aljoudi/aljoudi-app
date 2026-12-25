import 'adhkar_data.dart';
import 'adhkar_more.dart';

/// «تذكير بالأماكن»: أدعية البيت والجامع ببطاقة، بدون موقع وبدون أي إذن.
/// نفس الأذكار الموجودة بقسم البيت والمسجد، مقسّمة حسب اللحظة.
final List<AdhkarCategory> kPlaceHome = [
  AdhkarCategory(
    'place_home_out',
    'الخروج من البيت',
    'عندما تخرج من الباب',
    [kHome[0], kHome[1]],
    titleEn: 'Leaving home',
    subtitleEn: 'As you step out',
    group: AdhkarGroup.life,
  ),
  AdhkarCategory(
    'place_home_in',
    'دخول البيت',
    'عندما تدخل وتسلّم على أهلك',
    [kHome[2]],
    more: kHomeMore,
    titleEn: 'Entering home',
    subtitleEn: 'As you come in',
    group: AdhkarGroup.life,
  ),
];

final List<AdhkarCategory> kPlaceMosque = [
  AdhkarCategory(
    'place_mosque_go',
    'في الطريق إلى المسجد',
    'وأنت ماشٍ إلى الصلاة',
    [kMosque[0]],
    titleEn: 'On the way to the mosque',
    subtitleEn: 'While walking to prayer',
    group: AdhkarGroup.prayer,
  ),
  AdhkarCategory(
    'place_mosque_in',
    'دخول المسجد',
    'بالرِّجل اليمنى',
    [kMosque[1], kMosque[2]],
    more: kMosqueMore,
    titleEn: 'Entering the mosque',
    subtitleEn: 'Right foot first',
    group: AdhkarGroup.prayer,
  ),
  AdhkarCategory(
    'place_mosque_out',
    'الخروج من المسجد',
    'بالرِّجل اليسرى',
    [kMosque[3]],
    titleEn: 'Leaving the mosque',
    subtitleEn: 'Left foot first',
    group: AdhkarGroup.prayer,
  ),
];
