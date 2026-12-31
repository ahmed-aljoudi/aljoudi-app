// أذكار بصوت محمد جمعة ومعانيها بالإنكليزي، من OpenDua (إصدار البيانات
// v0.0.5 والصوت v0.0.3). أحمد ٣١ ك١: «الاثنين» (صوتين للأذكار) و«اوك ضيفها
// كل شي» (المعاني بالإنكليزي).
//
// الرخصة (قريتها من opendua.org/licence/audio و /licence/data): CC BY 4.0،
// الشرط ذكر المصدر. الصوت: "Recitation by Muhammad Jumah for OpenDua."
// المعاني: ترجمة OpenDua الإنكليزية، ويُذكر «حصن المسلم» مصدرًا للمجموعة.
// الرخصة للصوت والترجمة بس، مو للنص العربي (النص العربي نصّنا نفسه).
//
// كل ذكر هنا نصّه بالحروف (بلا حركات) نفس نصّنا حرف بحرف، أو يفرق بس
// بكتابة الألف (السماوات/السموات). الأذكار اللي تفرق بكلمة ما انحطّت.
// الملف مولَّد بسكربت من فهرس OpenDua؛ المفتاح = [openDuaKey] لنص الذكر.
library;

class OpenDuaClip {
  /// اسم الملف بدون .mp3 (مثل OD-079)
  final String file;
  final int seconds;
  final String meaningEn;
  const OpenDuaClip(this.file, this.seconds, this.meaningEn);

  String get url => '$kOpenDuaAudioBase$file.mp3';
}

const String kOpenDuaAudioBase = 'https://audio.opendua.org/hisn/v0.0.3/';
const String kOpenDuaAudioCredit =
    'Recitation by Muhammad Jumah for OpenDua. Licensed under CC BY 4.0: https://opendua.org/licence/audio';
const String kOpenDuaDataCredit =
    'English meanings: OpenDua dataset v0.0.5 (https://opendua.org), by Ihsan Labs at the Human Development Fund. Collection: Hisn al-Muslim. Licensed under CC BY 4.0: https://opendua.org/licence/data';

/// الحروف العربية بس، بلا حركات وعلامات، وبتوحيد الهمزات والألف
String openDuaKey(String text) {
  var s = text.replaceAll(
    RegExp('[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]'),
    '',
  );
  const map = {
    'أ': 'ا',
    'إ': 'ا',
    'آ': 'ا',
    'ٱ': 'ا',
    'ى': 'ي',
    'ة': 'ه',
    'ؤ': 'و',
    'ئ': 'ي',
    'ء': '',
  };
  map.forEach((a, b) => s = s.replaceAll(a, b));
  return s.replaceAll(RegExp('[^\u0621-\u064A]'), '');
}

OpenDuaClip? openDuaFor(String? text) =>
    text == null ? null : kOpenDuaClips[openDuaKey(text)];

const Map<String, OpenDuaClip> kOpenDuaClips = {
  'الحمدللهالذياحيانابعدمااماتناواليهالنشور': OpenDuaClip(
    'OD-001',
    16,
    'All praise is for Allah who gave us life after having taken it from us and unto Him is the resurrection.',
  ),
  'الحمدللهالذيعافانيفيجسديوردعليروحيواذنليبذكره': OpenDuaClip(
    'OD-003',
    13,
    'All praise is for Allah who restored to me my health and returned my soul and has allowed me to remember Him.',
  ),
  'الحمدللهالذيكسانيهذاالثوبورزقنيهمنغيرحولمنيولاقوه': OpenDuaClip(
    'OD-005',
    14,
    'All Praise is for Allah who has clothed me with this garment and provided it for me, with no power nor might from myself.',
  ),
  'اللهملكالحمدانتكسوتنيهاسالكمنخيرهوخيرماصنعلهواعوذبكمنشرهوشرماصنعله': OpenDuaClip(
    'OD-006',
    19,
    'O Allah, for You is all praise, You have clothed me with it i.e. the garment, I ask You for the good of it and the good for which it was made, and I seek refuge with You from the evil of it and the evil for which it was made.',
  ),
  'بسماللهاللهمانياعوذبكمنالخبثوالخبايث': OpenDuaClip(
    'OD-010',
    10,
    'In the name of Allah. O Allah, I take refuge with you from all evil and evil-doers.',
  ),
  'اشهدانلاالهالااللهوحدهلاشريكلهواشهدانمحمداعبدهورسوله': OpenDuaClip(
    'OD-013',
    19,
    'I bear witness that none has the right to be worshipped except Allah, alone without partner, and I bear witness that Muhammad is His slave and Messenger.',
  ),
  'اللهماجعلنيمنالتوابينواجعلنيمنالمتطهرين': OpenDuaClip(
    'OD-014',
    13,
    'O Allah, make me of those who return to You often in repentance and make me of those who remain clean and pure.',
  ),
  'سبحانكاللهموبحمدكاشهدانلاالهالاانتاستغفركواتوباليك': OpenDuaClip(
    'OD-015',
    17,
    'How perfect You are O Allah, and I praise You, I bear witness that none has the right to be worshipped except You, I seek Your forgiveness and turn in repentance to You.',
  ),
  'بسماللهتوكلتعلياللهولاحولولاقوهالابالله': OpenDuaClip(
    'OD-016',
    14,
    'In the name of Allah, I place my trust in Allah, and there is no might nor power except with Allah.',
  ),
  'اللهمانياعوذبكاناضلاواضلاوازلاوازلاواظلماواظلماواجهلاويجهلعلي': OpenDuaClip(
    'OD-017',
    18,
    'O Allah, I take refuge with You lest I should stray or be led astray, or slip or be tripped, or oppress or be oppressed, or behave foolishly or be treated foolishly.',
  ),
  'لاحولولاقوهالابالله': OpenDuaClip(
    'OD-022',
    6,
    '‘There is no might nor power except with Allah.’',
  ),
  'اللهمباعدبينيوبينخطايايكماباعدتبينالمشرقوالمغرباللهمنقنيمنخطايايكماينقيالثوبالابيضمنالدنساللهماغسلنيمنخطايايبالثلجوالماوالبرد':
      OpenDuaClip(
        'OD-027',
        25,
        'O Allah, distance me from my sins just as You have distanced The East from The West, O Allah, purify me of my sins as a white robe is purified of filth, O Allah, cleanse me of my sins with snow, water, and ice.',
      ),
  'سبحانكاللهموبحمدكوتباركاسمكوتعاليجدكولاالهغيرك': OpenDuaClip(
    'OD-028',
    16,
    'How perfect You are O Allah, and I praise You. Blessed be Your name, and lofty is Your position and none has the right to be worshipped except You.',
  ),
  'سبحانربيالعظيم': OpenDuaClip(
    'OD-033',
    4,
    'How perfect my Lord is, The Supreme.’',
  ),
  'سبحانكاللهمربناوبحمدكاللهماغفرلي': OpenDuaClip(
    'OD-034',
    10,
    'How perfect You are O Allah, our Lord and I praise You. O Allah, forgive me.',
  ),
  'سبوحقدوسربالملايكهوالروح': OpenDuaClip(
    'OD-035',
    7,
    'Perfect and Holy He is, Lord of the angles and the Rooh i.e. Jibra-eel.',
  ),
  'سبحانربيالاعلي': OpenDuaClip(
    'OD-041',
    4,
    'How perfect my Lord is, The Most High.’',
  ),
  'اللهماغفرليذنبيكلهدقهوجلهواولهواخرهوعلانيتهوسره': OpenDuaClip(
    'OD-046',
    14,
    'O Allah, forgive me all of my sins, the small and great of them, the first and last of them, and the seen and hidden of them.',
  ),
  'رباغفرليرباغفرلي': OpenDuaClip(
    'OD-048',
    4,
    'My Lord forgive me, My Lord forgive me.',
  ),
  'التحياتللهوالصلواتوالطيباتالسلامعليكايهاالنبيورحمهاللهوبركاتهالسلامعليناوعليعباداللهالصالحيناشهدانلاالهالااللهواشهدانمحمداعبدهورسوله':
      OpenDuaClip(
        'OD-052',
        43,
        'At-tahiyyat is for Allah. All acts of worship and good deeds are for Him. Peace and the mercy and blessings of Allah be upon you O Prophet. Peace be upon us and all of Allah’s righteous servants. I bear witness that none has the right to be worshipped except Allah and I bear witness that Muhammad is His slave and Messenger.',
      ),
  'اللهمصلعليمحمدوعليالمحمدكماصليتعليابراهيموعليالابراهيمانكحميدمجيداللهمباركعليمحمدوعليالمحمدكماباركتعليابراهيموعليالابراهيمانكحميدمجيد':
      OpenDuaClip(
        'OD-053',
        64,
        'O Allah, send prayers upon Muhammad and the followers of Muhammad, just as You sent prayers upon Ibraheem and upon the followers of Ibraheem. Verily, You are full of praise and majesty. O Allah, send blessings upon Mohammad and upon the family of Muhammad, just as You sent blessings upon Ibraheem and upon the family of Ibraheem. Verily, You are full of praise and majesty.',
      ),
  'اللهمصلعليمحمدوعليازواجهوذريتهكماصليتعليالابراهيموباركعليمحمدوعليازواجهوذريتهكماباركتعليالابراهيمانكحميدمجيد':
      OpenDuaClip(
        'OD-054',
        38,
        'O Allah, send prayers upon Muhammad and upon the wives and descendants of Muhammad, just as You sent prayers upon the family of Ibraheem, and send blessings upon Muhammad and upon the wives and descendants of Muhammad, just as You sent blessings upon the family of Ibraheem. Verily, You are full of praise and majesty.',
      ),
  'اللهمانياعوذبكمنعذابالقبرومنعذابجهنمومنفتنهالمحياوالمماتومنشرفتنهالمسيحالدجال':
      OpenDuaClip(
        'OD-055',
        27,
        'O Allah, I take refuge in You from the punishment of the grave, from the torment of the Fire, from the trials and tribulations of life and death and from the evil affliction of Al-Maseeh Ad-Dajjal.',
      ),
  'اللهمانيظلمتنفسيظلماكثيراولايغفرالذنوبالاانتفاغفرليمغفرهمنعندكوارحمنيانكانتالغفورالرحيم':
      OpenDuaClip(
        'OD-057',
        23,
        'O Allah, I have indeed oppressed my soul excessively and none can forgive sin except You, so forgive me a forgiveness from Yourself and have mercy upon me. Surely, You are The Most-Forgiving, The Most-Merciful.',
      ),
  'اللهماغفرليماقدمتومااخرتومااسررتومااعلنتومااسرفتوماانتاعلمبهمنيانتالمقدموانتالموخرلاالهالاانت':
      OpenDuaClip(
        'OD-058',
        29,
        'O Allah, forgive me for those sins which have come to pass as well as those which shall come to pass, and those I have committed in secret as well as those I have made public, and where I have exceeded all bounds as well as those things about which You are more knowledgeable. You are Al-Muqaddim and Al-Mu-akhkhir. None has the right to be worshipped except You.',
      ),
  'اللهماعنيعليذكركوشكركوحسنعبادتك': OpenDuaClip(
    'OD-059',
    10,
    'O Allah, help me to remember You, to thank You, and to worship You in the best of manners.',
  ),
  'اللهمانياسالكبانياشهدانكانتاللهلاالهالاانتالاحدالصمدالذيلميلدولميولدولميكنلهكفوااحد':
      OpenDuaClip(
        'OD-065',
        25,
        'O Allah, I ask You, as I bear witness that You are Allah, none has the right to be worshipped except You, The One, AS-Samad Who begets not nor was He begotten and there is none like unto Him.',
      ),
  'لاالهالااللهوحدهلاشريكلهلهالملكولهالحمدوهوعليكلشيقديراللهملامانعلمااعطيتولامعطيلمامنعتولاينفعذاالجدمنكالجد':
      OpenDuaClip(
        'OD-067',
        33,
        'None has the right to be worshipped except Allah alone, without partner. To Him belong all sovereignty and praise, and He has power over all things. O Allah, none can withhold what You give, none can give what You withhold, and no wealth or status can benefit its possessor against You.',
      ),
  'لاالهالااللهوحدهلاشريكلهلهالملكولهالحمدوهوعليكلشيقديرلاحولولاقوهالاباللهلاالهالااللهولانعبدالااياهلهالنعمهولهالفضلولهالثناالحسنلاالهالااللهمخلصينلهالدينولوكرهالكافرون':
      OpenDuaClip(
        'OD-068',
        57,
        'None has the right to be worshipped except Allah, alone, without partner, to Him belongs all sovereignty and praise and He is over all things omnipotent. There is no might nor power except with Allah, none has the right to be worshipped except Allah and we worship none except Him. For Him is all favour, grace, and glorious praise. None has the right to be worshipped except Allah and we are sincere in faith and devotion to Him although the disbelievers detest it.',
      ),
  'لاالهالااللهوحدهلاشريكلهلهالملكولهالحمديحييويميتوهوعليكلشيقدير': OpenDuaClip(
    'OD-072',
    23,
    'None has the right to be worshipped except Allah, alone, without partner, to Him belongs all sovereignty and praise, He gives life and causes death and He is over all things omnipotent.',
  ),
  'اللهمانياسالكعلمانافعاورزقاطيباوعملامتقبلا': OpenDuaClip(
    'OD-073',
    18,
    'O Allah, I ask You for knowledge which is beneficial and sustenance which is good, and deeds which are acceptable.',
  ),
  'اللهمانياستخيركبعلمكواستقدركبقدرتكواسالكمنفضلكالعظيمفانكتقدرولااقدروتعلمولااعلموانتعلامالغيوباللهمانكنتتعلمانهذاالامرخيرليفيدينيومعاشيوعاقبهامريفاقدرهليويسرهليثمباركليفيهوانكنتتعلمانهذاالامرشرليفيدينيومعاشيوعاقبهامريفاصرفهعنيواصرفنيعنهواقدرليالخيرحيثكانثمارضنيبه':
      OpenDuaClip(
        'OD-074',
        96,
        '‘O Allah, I seek Your counsel by Your knowledge and by Your power I seek strength and I ask You from Your immense favour, for verily You are able while I am not and verily You know while I do not and You are the Knower of the unseen. O Allah, if You know this affair {{need}} to be good for me in relation to my religion, my life, and end, then decree and facilitate it for me, and bless me with it, and if You know this affair to be ill for me towards my religion, my life, and end, then remove it from me and remove me from it, and decree for me what is good wherever it be and make me satisfied with such.',
      ),
  'اصبحناواصبحالملكللهوالحمدللهلاالهالااللهوحدهلاشريكلهلهالملكولهالحمدوهوعليكلشيقديررباسالكخيرمافيهذااليوموخيرمابعدهواعوذبكمنشرمافيهذااليوموشرمابعدهرباعوذبكمنالكسلوسوالكبررباعوذبكمنعذابفيالناروعذابفيالقبر':
      OpenDuaClip(
        'OD-077-1',
        78,
        'We have entered the morning, and all sovereignty belongs to Allah. All praise is for Allah. None has the right to be worshipped except Allah alone, without partner. To Him belong all sovereignty and praise, and He has power over all things. My Lord, I ask You for the good of this day and what follows it. I seek refuge in You from the evil of this day and what follows it. My Lord, I seek refuge in You from laziness and the evils of old age. My Lord, I seek refuge in You from punishment in the Fire and punishment in the grave.',
      ),
  'امسيناوامسيالملكللهوالحمدللهلاالهالااللهوحدهلاشريكلهلهالملكولهالحمدوهوعليكلشيقديررباسالكخيرمافيهذهالليلهوخيرمابعدهاواعوذبكمنشرمافيهذهالليلهوشرمابعدهارباعوذبكمنالكسلوسوالكبررباعوذبكمنعذابفيالناروعذابفيالقبر':
      OpenDuaClip(
        'OD-077-2',
        83,
        'We have entered the evening, and all sovereignty belongs to Allah. All praise is for Allah. None has the right to be worshipped except Allah alone, without partner. To Him belong all sovereignty and praise, and He has power over all things. My Lord, I ask You for the good of this night and what follows it. I seek refuge in You from the evil of this night and what follows it. My Lord, I seek refuge in You from laziness and the evils of old age. My Lord, I seek refuge in You from punishment in the Fire and punishment in the grave.',
      ),
  'اللهمبكاصبحناوبكامسيناوبكنحياوبكنموتواليكالنشور': OpenDuaClip(
    'OD-078-1',
    19,
    'O Allah, by You we enter the morning, and by You we enter the evening. By You we live and by You we die, and to You is the resurrection.',
  ),
  'اللهمبكامسيناوبكاصبحناوبكنحياوبكنموتواليكالمصير': OpenDuaClip(
    'OD-078-2',
    21,
    'O Allah, by You we enter the evening, and by You we enter the morning. By You we live and by You we die, and to You is our return.',
  ),
  'اللهمانتربيلاالهالاانتخلقتنيواناعبدكواناعليعهدكووعدكمااستطعتاعوذبكمنشرماصنعتابولكبنعمتكعليوابوبذنبيفاغفرليفانهلايغفرالذنوبالاانت':
      OpenDuaClip(
        'OD-079',
        50,
        'O Allah, You are my Lord, none has the right to be worshipped except You, You created me and I am Your servant and I abide to Your covenant and promise as best I can, I take refuge in You from the evil of which I have committed. I acknowledge Your favour upon me and I acknowledge my sin, so forgive me, for verily none can forgive sin except You.',
      ),
  'اللهمانياصبحتاشهدكواشهدحملهعرشكوملايكتكوجميعخلقكانكانتاللهلاالهالاانتوحدكلاشريكلكوانمحمداعبدكورسولك':
      OpenDuaClip(
        'OD-080-1',
        42,
        'O Allah, I have entered the morning, and I call You, the bearers of Your Throne, Your angels, and all Your creation to witness that You are Allah. None has the right to be worshipped except You alone, without partner, and Muhammad is Your servant and messenger.',
      ),
  'اللهمانيامسيتاشهدكواشهدحملهعرشكوملايكتكوجميعخلقكانكانتاللهلاالهالاانتوحدكلاشريكلكوانمحمداعبدكورسولك':
      OpenDuaClip(
        'OD-080-2',
        47,
        'O Allah, I have entered the evening, and I call You, the bearers of Your Throne, Your angels, and all Your creation to witness that You are Allah. None has the right to be worshipped except You alone, without partner, and Muhammad is Your servant and messenger.',
      ),
  'اللهممااصبحبيمننعمهاوباحدمنخلقكفمنكوحدكلاشريكلكفلكالحمدولكالشكر': OpenDuaClip(
    'OD-081-1',
    23,
    'O Allah, whatever blessing has come to me or to any of Your creation this morning is from You alone, without partner. To You belongs all praise, and to You belongs all thanks.',
  ),
  'اللهمماامسيبيمننعمهاوباحدمنخلقكفمنكوحدكلاشريكلكفلكالحمدولكالشكر': OpenDuaClip(
    'OD-081-2',
    20,
    'O Allah, whatever blessing has come to me or to any of Your creation this evening is from You alone, without partner. To You belongs all praise, and to You belongs all thanks.',
  ),
  'اللهمعافنيفيبدنياللهمعافنيفيسمعياللهمعافنيفيبصريلاالهالاانتاللهمانياعوذبكمنالكفروالفقرواعوذبكمنعذابالقبرلاالهالاانت':
      OpenDuaClip(
        'OD-082',
        53,
        'O Allah, grant my body health, O Allah, grant my hearing health, O Allah, grant my sight health. None has the right to be worshipped except You. O Allah, I take refuge with You from disbelief and poverty, and I take refuge with You from the punishment of the grave. None has the right to be worshipped except You.',
      ),
  'حسبياللهلاالهالاهوعليهتوكلتوهوربالعرشالعظيم': OpenDuaClip(
    'OD-083',
    14,
    'Allah is Sufficient for me, none has the right to be worshipped except Him, upon Him I rely and He is Lord of the exalted throne.',
  ),
  'اللهمانياسالكالعفووالعافيهفيالدنياوالاخرهاللهمانياسالكالعفووالعافيهفيدينيودنيايواهليومالياللهماسترعوراتيوامنروعاتياللهماحفظنيمنبينيديومنخلفيوعنيمينيوعنشماليومنفوقيواعوذبعظمتكاناغتالمنتحتي':
      OpenDuaClip(
        'OD-084',
        72,
        'O Allah, I ask You for pardon and well-being in this life and the next. O Allah, I ask You for pardon and well-being in my religious and worldly affairs, and my family and my wealth. O Allah, veil my weaknesses and set at ease my dismay. O Allah, preserve me from the front and from behind and on my right and on my left and from above, and I take refuge with You lest I be swallowed up by the earth.',
      ),
  'اللهمعالمالغيبوالشهادهفاطرالسماواتوالارضربكلشيومليكهاشهدانلاالهالاانتاعوذبكمنشرنفسيومنشرالشيطانوشركهواناقترفعلينفسيسوااواجرهاليمسلم':
      OpenDuaClip(
        'OD-085',
        36,
        'O Allah, Knower of the unseen and the seen, Creator of the heavens and the Earth, Lord and Sovereign of all things, I bear witness that none has the right to be worshipped except You. I take refuge in You from the evil of my soul and from the evil and shirk of the devil, and from committing wrong against my soul or bringing such upon another Muslim.',
      ),
  'بسماللهالذيلايضرمعاسمهشيفيالارضولافيالسماوهوالسميعالعليم': OpenDuaClip(
    'OD-086',
    16,
    'In the name of Allah with whose name nothing is harmed on earth nor in the heavens, and He is the All-Hearing, the All-Knowing.',
  ),
  'رضيتباللهرباوبالاسلامديناوبمحمدصلياللهعليهوسلمنبيا': OpenDuaClip(
    'OD-087',
    17,
    'I am pleased with Allah as Lord, with Islam as religion, and with Muhammad as Prophet.',
  ),
  'ياحيياقيومبرحمتكاستغيثاصلحليشانيكلهولاتكلنيالينفسيطرفهعين': OpenDuaClip(
    'OD-088',
    24,
    'O Ever Living, O Self-Subsisting and Supporter of all, by Your mercy I seek assistance, rectify for me all of my affairs and do not leave me to myself, even for the blink of an eye.',
  ),
  'اصبحناواصبحالملكللهربالعالميناللهمانياسالكخيرهذااليومفتحهونصرهونورهوبركتهوهداهواعوذبكمنشرمافيهوشرمابعده':
      OpenDuaClip(
        'OD-089-1',
        38,
        'We have entered the morning, and all sovereignty belongs to Allah, Lord of the worlds. O Allah, I ask You for the good of this day: its success, victory, light, blessing, and guidance. I seek refuge in You from the evil within it and the evil that follows it.',
      ),
  'امسيناوامسيالملكللهربالعالميناللهمانياسالكخيرهذهالليلهفتحهاونصرهاونورهاوبركتهاوهداهاواعوذبكمنشرمافيهاوشرمابعدها':
      OpenDuaClip(
        'OD-089-2',
        36,
        'We have entered the evening, and all sovereignty belongs to Allah, Lord of the worlds. O Allah, I ask You for the good of this night: its success, victory, light, blessing, and guidance. I seek refuge in You from the evil within it and the evil that follows it.',
      ),
  'اصبحناعليفطرهالاسلاموعليكلمهالاخلاصوعليديننبينامحمدصلياللهعليهوسلموعليملهابيناابراهيمحنيفامسلماوماكانمنالمشركين':
      OpenDuaClip(
        'OD-090-1',
        47,
        'We have entered the morning upon the natural way of Islam, the declaration of sincere faith, the religion of our Prophet Muhammad (may Allah’s peace and blessings be upon him), and the faith of our forefather Ibraheem, who was upright, a Muslim, and not among those who associate partners with Allah.',
      ),
  'امسيناعليفطرهالاسلاموعليكلمهالاخلاصوعليديننبينامحمدصلياللهعليهوسلموعليملهابيناابراهيمحنيفامسلماوماكانمنالمشركين':
      OpenDuaClip(
        'OD-090-2',
        46,
        'We have entered the evening upon the natural way of Islam, the declaration of sincere faith, the religion of our Prophet Muhammad (may Allah’s peace and blessings be upon him), and the faith of our forefather Ibraheem, who was upright, a Muslim, and not among those who associate partners with Allah.',
      ),
  'سبحاناللهوبحمده': OpenDuaClip(
    'OD-091',
    4,
    'How perfect Allah is and I praise Him.',
  ),
  'لاالهالااللهوحدهلاشريكلهلهالملكولهالحمدوهوعليكلشيقدير': OpenDuaClip(
    'OD-092',
    18,
    'None has the right to be worshipped except Allah, alone, without partner, to Him belongs all sovereignty and praise, and He is over all things omnipotent.',
  ),
  'سبحاناللهوبحمدهعددخلقهورضانفسهوزنهعرشهومدادكلماته': OpenDuaClip(
    'OD-094',
    18,
    'How perfect Allah is and I praise Him by the number of His creation and His pleasure, and by the weight of His throne, and the ink of His words.',
  ),
  'استغفراللهواتوباليه': OpenDuaClip(
    'OD-096',
    6,
    '‘I seek Allaah’s forgiveness and I turn to Him in repentance.’',
  ),
  'اعوذبكلماتاللهالتاماتمنشرماخلق': OpenDuaClip(
    'OD-097',
    9,
    'I take refuge in Allah’s perfect words from the evil He has created.',
  ),
  'اللهمصلوسلمعلينبينامحمد': OpenDuaClip(
    'OD-098',
    9,
    '‘O Allaah, send prayers and peace upon our Prophet Muhammad.’',
  ),
  'باسمكربيوضعتجنبيوبكارفعهفانامسكتنفسيفارحمهاوانارسلتهافاحفظهابماتحفظبهعبادكالصالحين':
      OpenDuaClip(
        'OD-102',
        26,
        'In Your name my Lord, I lie down and in Your name I rise, so if You should take my soul then have mercy upon it, and if You should return my soul then protect it in the manner You do so with Your righteous servants.',
      ),
  'اللهمانكخلقتنفسيوانتتوفاهالكمماتهاومحياهااناحييتهافاحفظهاوانامتهافاغفرلهااللهمانياسالكالعافيه':
      OpenDuaClip(
        'OD-103',
        35,
        'O Allah, verily You have created my soul and You shall take it’s life, to You belongs it’s life and death. If You should keep my soul alive then protect it, and if You should take it’s life then forgive it. O Allah, I ask You to grant me good health.',
      ),
  'اللهمقنيعذابكيومتبعثعبادك': OpenDuaClip(
    'OD-104',
    6,
    'O Allah, protect me from Your punishment on the day Your servants are resurrected.',
  ),
  'باسمكاللهماموتواحيا': OpenDuaClip(
    'OD-105',
    6,
    'In Your name O Allah, I live and die.',
  ),
  'الحمدللهالذياطعمناوسقاناوكفاناواوانافكمممنلاكافيلهولامووي': OpenDuaClip(
    'OD-108',
    18,
    'All praise is for Allah, Who fed us and gave us drink, and Who is sufficient for us and has sheltered us, for how many have none to suffice them or shelter them.',
  ),
  'اللهماسلمتنفسياليكوفوضتامرياليكووجهتوجهياليكوالجاتظهرياليكرغبهورهبهاليكلاملجاولامنجامنكالااليكامنتبكتابكالذيانزلتوبنبيكالذيارسلت':
      OpenDuaClip(
        'OD-111',
        38,
        'O Allah, I submit my soul unto You, and I entrust my affair unto You, and I turn my face towards You, and I totally rely on You, in hope and fear of You. Verily there is no refuge nor safe haven from You except with You. I believe in Your Book which You have revealed and in Your Prophet whom You have sent.',
      ),
  'اللهمانيعبدكابنعبدكابنامتكناصيتيبيدكماضفيحكمكعدلفيقضاوكاسالكبكلاسمهولكسميتبهنفسكاوانزلتهفيكتابكاوعلمتهاحدامنخلقكاواستاثرتبهفيعلمالغيبعندكانتجعلالقرانربيعقلبيونورصدريوجلاحزنيوذهابهمي':
      OpenDuaClip(
        'OD-120',
        62,
        'O Allah, I am Your servant, son of Your servant, son of Your maidservant, my forelock is in Your hand i.e. You have total mastery over, Your command over me is forever executed and Your decree over me is just. I ask You by every name belonging to You which You named Yourself with, or revealed in Your Book, or You taught to any of Your creation, or You have preserved in the knowledge of the unseen with You, that You make the Quran the life of my heart and the light of my breast, and a departure for my sorrow and a release for my anxiety.',
      ),
  'اللهمانياعوذبكمنالهموالحزنوالعجزوالكسلوالبخلوالجبنوضلعالدينوغلبهالرجال':
      OpenDuaClip(
        'OD-121',
        20,
        'O Allah, I take refuge in You from anxiety and sorrow, weakness and laziness, miserliness and cowardice, the burden of debts and from being over powered by men.',
      ),
  'لاالهالااللهالعظيمالحليملاالهالااللهربالعرشالعظيملاالهالااللهربالسماواتوربالارضوربالعرشالكريم':
      OpenDuaClip(
        'OD-122',
        34,
        'None has the right to be worshipped except Allah Forbearing. None has the right to be worshipped except Allah, Lord of the magnificent throne. None has the right to be worshipped except Allah, Lord of the heavens, Lord of the Earth and Lord of the noble throne.',
      ),
  'اللهمرحمتكارجوفلاتكلنيالينفسيطرفهعينواصلحليشانيكلهلاالهالاانت': OpenDuaClip(
    'OD-123',
    20,
    'O Allah, it is Your mercy that I hope for, so do not leave me in charge of my affairs even for a blink of an eye and rectify for me all of my affairs. None has the right to be worshipped except You.',
  ),
  'لاالهالاانتسبحانكانيكنتمنالظالمين': OpenDuaClip(
    'OD-124',
    14,
    'None has the right to be worshipped except You. How perfect You are, verily I was among the wrong-doers.',
  ),
  'اللهاللهربيلااشركبهشييا': OpenDuaClip(
    'OD-125',
    9,
    'Allah, Allah is my Lord, I do not associate anything with Him.',
  ),
  'حسبنااللهونعمالوكيل': OpenDuaClip(
    'OD-128',
    4,
    'Allah is sufficient for us, and how fine a trustee He is.',
  ),
  'اللهماكفنيبحلالكعنحرامكواغننيبفضلكعمنسواك': OpenDuaClip(
    'OD-136',
    14,
    'O Allah, make what is lawful enough for me, as opposed to what is unlawful, and spare me by Your grace, of need of others.',
  ),
  'اعوذباللهمنالشيطانالرجيم': OpenDuaClip(
    'OD-138',
    5,
    'I seek refuge in Allah from the accursed devil.',
  ),
  'اللهملاسهلالاماجعلتهسهلاوانتتجعلالحزناذاشيتسهلا': OpenDuaClip(
    'OD-139',
    13,
    'O Allah, there is no ease except in that which You have made easy, and You make the difficulty, if You wish, easy.',
  ),
  'لاباسطهورانشاالله': OpenDuaClip(
    'OD-147',
    7,
    'Never mind, may it the sickness be a purification, if Allah wills.',
  ),
  'اسالاللهالعظيمربالعرشالعظيمانيشفيك': OpenDuaClip(
    'OD-148',
    5,
    'I ask Allah The Supreme, Lord of the magnificent throne to cure you’. 7times he the sick person will be cured.',
  ),
  'لاالهالاالله': OpenDuaClip(
    'OD-153',
    6,
    'None has the right to be worshipped except Allah.',
  ),
  'اناللهوانااليهراجعوناللهماجرنيفيمصيبتيواخلفليخيرامنها': OpenDuaClip(
    'OD-154',
    20,
    'To Allah we belong and unto Him is our return. O Allah, recompense me for my affliction and replace it for me with something better.',
  ),
  'انللهمااخذولهمااعطيوكلشيعندهباجلمسميفلتصبرولتحتسب': OpenDuaClip(
    'OD-162-1',
    22,
    'Indeed, to Allah belongs what He has taken, and to Him belongs what He has given. Everything with Him has an appointed term. So let her be patient and seek Allah’s reward.',
  ),
  'اللهمانياسالكخيرهاواعوذبكمنشرها': OpenDuaClip(
    'OD-166',
    13,
    'O Allah, I ask You for it’s goodness and I take refuge with You from it’s evil.',
  ),
  'سبحانالذييسبحالرعدبحمدهوالملايكهمنخيفته': OpenDuaClip(
    'OD-168',
    11,
    'How perfect He is, The One Whom the thunder declares His perfection with His praise, as do the angles out of fear of Him.',
  ),
  'اللهماغثنااللهماغثنااللهماغثنا': OpenDuaClip(
    'OD-170',
    11,
    'O Allah, relieve us, O Allah, relieve us, O Allah, relieve us.',
  ),
  'اللهمصيبانافعا': OpenDuaClip(
    'OD-172',
    5,
    'O Allah, may it be a beneficial rain cloud.',
  ),
  'مطرنابفضلاللهورحمته': OpenDuaClip(
    'OD-173',
    5,
    'We have been given rain by the grace and mercy of Allah.',
  ),
  'اللهمحواليناولاعلينااللهمعليالاكاموالظرابوبطونالاوديهومنابتالشجر': OpenDuaClip(
    'OD-174',
    23,
    'O Allah, let the rain fall around us and not upon us, O Allah, let it fall on the pastures, hills, valleys and the roots of trees.',
  ),
  'ذهبالظماوابتلتالعروقوثبتالاجرانشاالله': OpenDuaClip(
    'OD-176',
    14,
    'The thirst has gone and the veins are quenched, and reward is confirmed, if Allah wills.',
  ),
  'بسماللهفياولهواخره': OpenDuaClip(
    'OD-178-2',
    4,
    'In the name of Allah at its beginning and its end.',
  ),
  'الحمدللهالذياطعمنيهذاورزقنيهمنغيرحولمنيولاقوه': OpenDuaClip(
    'OD-180',
    15,
    'All praise is for Allah who fed me this and provided it for me without any might nor power from myself.',
  ),
  'اللهمباركلهمفيمارزقتهمواغفرلهموارحمهم': OpenDuaClip(
    'OD-182',
    10,
    'O Allah, bless for them, that which You have provided them, forgive them and have mercy upon them.',
  ),
  'افطرعندكمالصايمونواكلطعامكمالابراروصلتعليكمالملايكه': OpenDuaClip(
    'OD-184',
    19,
    'May the fasting break their fast in your home, and may the dutiful and pious eat your food, and may the angles send prayers upon you.',
  ),
  'الحمدلله': OpenDuaClip('OD-188-1', 2, 'All praise is for Allah.'),
  'باركاللهلكوباركعليكوجمعبينكمافيخير': OpenDuaClip(
    'OD-190',
    11,
    'May Allah bless for you your spouse and bless you, and may He unite both of you in goodness.',
  ),
  'الحمدللهالذيعافانيمماابتلاكبهوفضلنيعليكثيرممنخلقتفضيلا': OpenDuaClip(
    'OD-194',
    17,
    'All praise is for Allah Who saved me from that which He tested you with and Who most certainly favoured me over much of His creation.',
  ),
  'جزاكاللهخيرا': OpenDuaClip(
    'OD-198',
    3,
    'May Allah reward you with goodness.',
  ),
  'اللهاكبراللهاكبراللهاكبرسبحانالذيسخرلناهذاوماكنالهمقرنينوانااليربنالمنقلبوناللهمانانسالكفيسفرناهذاالبروالتقويومنالعملماترضياللهمهونعليناسفرناهذاواطوعنابعدهاللهمانتالصاحبفيالسفروالخليفهفيالاهلاللهمانياعوذبكمنوعثاالسفروكابهالمنظروسوالمنقلبفيالمالوالاهل':
      OpenDuaClip(
        'OD-207-1',
        78,
        'Allah is the Greatest, Allah is the Greatest, Allah is the Greatest. Glory be to the One who has subjected this to us, though we could never have managed it ourselves. Surely, to our Lord we will return. O Allah, we ask You on this journey of ours for righteousness and piety, and for deeds that please You. O Allah, make this journey easy for us and shorten its distance. O Allah, You are the Companion on the journey and the One who watches over the family. O Allah, I seek refuge in You from the hardship of travel, from distressing sights, and from returning to find harm in our wealth or family.',
      ),
  'ايبونتايبونعابدونلربناحامدون': OpenDuaClip(
    'OD-207-2',
    19,
    'We return, repent, worship, and praise our Lord.',
  ),
  'استودعاللهدينكوامانتكوخواتيمعملك': OpenDuaClip(
    'OD-212',
    9,
    'I place your religion, your faithfulness and the ends of your deeds in the trust of Allah.',
  ),
  'الحمدللهالذيبنعمتهتتمالصالحات': OpenDuaClip(
    'OD-218-1',
    8,
    'All praise is for Allah, by whose grace good things are brought to completion.',
  ),
  'الحمدللهعليكلحال': OpenDuaClip(
    'OD-218-2',
    5,
    'All praise is for Allah in every circumstance.',
  ),
  'ربنااتنافيالدنياحسنهوفيالاخرهحسنهوقناعذابالنار': OpenDuaClip(
    'OD-235',
    14,
    'Our Lord, give us what is good in this world and what is good in the Hereafter, and protect us from the punishment of the Fire.',
  ),
  'سبحانالله': OpenDuaClip('OD-240', 2, 'How perfect Allah is.'),
  'اللهاكبر': OpenDuaClip('OD-241', 2, 'Allah is the greatest.'),
  'سبحاناللهوبحمدهسبحاناللهالعظيم': OpenDuaClip(
    'OD-256',
    7,
    'How perfect Allah is and I praise Him. How perfect Allah is, The Supreme.',
  ),
  'سبحاناللهوالحمدللهولاالهالااللهواللهاكبر': OpenDuaClip(
    'OD-257',
    15,
    'How perfect Allah is, and all praise is for Allah. None has the right to be worshipped except Allah, and Allah is the greatest.',
  ),
  'سبحاناللهالعظيموبحمده': OpenDuaClip(
    'OD-259',
    5,
    'How perfect Allah is. The Supreme, and I praise Him.',
  ),
  'اللهماغفرليوارحمنيواهدنيوعافنيوارزقني': OpenDuaClip(
    'OD-263',
    9,
    'O Allah, forgive me, have mercy upon me, guide me, give me health and grant me sustenance.',
  ),
};
