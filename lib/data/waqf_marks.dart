/// علامات الوقف بمصحف المدينة (برواية حفص) ومعناها المختصر.
/// المرجع: صفحة "علامات الوقف" المطبوعة آخر مصحف المدينة النبوية.
class WaqfMark {
  final String mark;
  final String nameAr, nameEn, descAr, descEn;
  const WaqfMark(this.mark, this.nameAr, this.nameEn, this.descAr, this.descEn);
}

const List<WaqfMark> kWaqfMarks = [
  WaqfMark(
    'مـ',
    'الوقف اللازم',
    'Compulsory stop',
    'يلزم الوقف هنا، لأن وصل الكلام قد يغيّر المعنى.',
    'You must stop here, because joining may change the meaning.',
  ),
  WaqfMark(
    'لا',
    'الوقف الممنوع',
    'Do not stop',
    'لا تقف هنا. إذا انقطع نفسك، ارجع لكلمة قبلها وصِل.',
    'Do not stop here. If you run out of breath, go back a word and join.',
  ),
  WaqfMark(
    'ج',
    'الوقف الجائز',
    'Permissible stop',
    'يجوز الوقف ويجوز الوصل بالتساوي.',
    'Stopping and joining are equally fine.',
  ),
  WaqfMark(
    'صلى',
    'الوصل أولى',
    'Joining is better',
    'يجوز الوقف، لكن الوصل أفضل.',
    'You may stop, but joining is better.',
  ),
  WaqfMark(
    'قلى',
    'الوقف أولى',
    'Stopping is better',
    'يجوز الوصل، لكن الوقف أفضل.',
    'You may join, but stopping is better.',
  ),
  WaqfMark(
    '∴',
    'تعانق الوقف',
    'Paired stop',
    'نقاط بموضعين متقاربين: إذا وقفت على أحدهما لا تقف على الثاني.',
    'Dots in two nearby places: if you stop at one, do not stop at the other.',
  ),
  WaqfMark(
    'س',
    'السكت',
    'Brief pause (saktah)',
    'سكتة قصيرة بدون أخذ نفس، ثم تكمل القراءة.',
    'A short pause without taking a breath, then continue.',
  ),
];
