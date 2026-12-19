/// كل لغة إلها "لغة أساس" (عربي أو إنكليزي):
///  - إذا نص ناقص بترجمة اللغة، نعرضه بلغة الأساس
///  - البيانات اللي عدها نسختين بس (عربي/إنكليزي) مثل أسماء القرّاء
///    والدول وعناوين الأذكار تنعرض بلغة الأساس
/// اللغات اللي تنكتب بالحرف العربي أساسها العربي، والباقي الإنكليزي.
const Set<String> kArabicBaseLanguages = {'ar', 'ckb', 'fa', 'ur', 'ps'};

bool isArabicBase(String lang) => kArabicBaseLanguages.contains(lang);

String baseLanguage(String lang) => isArabicBase(lang) ? 'ar' : 'en';
