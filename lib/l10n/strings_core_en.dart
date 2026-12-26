/// نصوص الشاشات الأصلية للتطبيق (en)
const Map<String, String> kCoreStringsEn = {
  // ---------------- Home ----------------
  'home_share_app': 'Share the App',
  'home_settings': 'Settings',
  'home_daily_dua': "Today's Dua",
  'home_sections': 'Sections',
  'home_quran': 'Holy Quran',
  'home_adhkar': 'Adhkar',
  'home_tasbeeh': 'Tasbeeh',
  'home_qibla': 'Qibla',
  'home_week_times': 'Week Times',
  'home_contact': 'Contact Us',
  'home_about': 'About',
  'home_hijri_date': '{d} {m} {y} AH',
  'home_next_prayer': 'Next prayer: {p}',
  'home_adhan_at': 'Adhan at {t}',
  'home_time_left': 'Time remaining',
  'home_share': 'Share',
  'home_copy': 'Copy',
  'home_dua_copied': 'Dua copied',

  // ---------------- Verse references (daily dua & adhkar) ----------------
  'duas_ref_one': '{surah}, verse {n}',
  'duas_ref_range': '{surah}, verses {from}-{to}',

  // ---------------- Prayer times ----------------
  'prayers_title': 'Prayer Times',
  'prayers_settings_line':
      'Asr: {asr}  •  Reminder {n} minutes before the adhan',
  'prayers_asr_standard': 'Standard',
  'prayers_asr_later': 'Later',
  'prayers_today_prefix': 'Today - ',
  'prayers_method_iraq': 'Official Iraq timetable',
  'prayers_method_mwl': 'Muslim World League',
  'prayers_method_jafari': 'Leva Institute, Qum',
  'prayers_method_umm_al_qura': 'Umm Al-Qura (Makkah)',
  'prayers_method_egyptian': 'Egyptian General Authority of Survey',
  'prayers_method_karachi': 'University of Islamic Sciences, Karachi',
  'prayers_method_kuwait': 'Kuwait',
  'prayers_method_qatar': 'Qatar',
  'prayers_method_dubai': 'Dubai',
  'prayers_method_turkiye': 'Türkiye (Diyanet)',
  'prayers_method_tehran': 'Institute of Geophysics, Tehran',

  // ---------------- Qibla ----------------
  'qibla_title': 'Qibla Direction',
  'qibla_no_sensor': "Your device doesn't have a compass",
  'qibla_aligned': "You're facing the Qibla ✅",
  'qibla_starting': 'Starting the compass...',
  'qibla_turn_right': 'Turn your phone to the right',
  'qibla_turn_left': 'Turn your phone to the left',
  'qibla_bearing': 'Qibla from {city}: {deg}° from north',
  'qibla_how_title': 'How to use',
  'qibla_how_steps':
      '1. Hold your phone flat in your palm or lay it on a table.\n'
      '2. Turn slowly until the Kaaba icon and the gold line are under the red arrow.\n'
      '3. Keep away from metal, speakers and electrical devices.\n'
      "4. If the direction seems off, move your phone in a figure 8 in the air to calibrate the compass.",
  'qibla_low_accuracy':
      'Compass accuracy is low right now. Move your phone in a figure 8.',
  'qibla_selected_city': 'Selected city: {city} (change it in Settings)',
  'qibla_north': 'N',
  'qibla_east': 'E',
  'qibla_south': 'S',
  'qibla_west': 'W',

  // ---------------- Tasbeeh ----------------
  'tasbeeh_title': 'Tasbeeh',
  'tasbeeh_reset': 'Reset',
  'tasbeeh_reset_title': 'Reset counter',
  'tasbeeh_reset_message':
      'The count for "{name}" will go back to zero. Are you sure?',
  'tasbeeh_reset_confirm': 'Reset',
  'tasbeeh_reset_done': 'Counter reset',
  'tasbeeh_tap_label': 'Tap to count',
  'tasbeeh_tap_here': 'Tap here',
  'tasbeeh_total': 'Grand total',

  // ---------------- Adhkar ----------------
  'adhkar_title': 'Adhkar',
  'adhkar_count': '{n} adhkar',
  'adhkar_reset_title': 'Reset counters',
  'adhkar_reset_message':
      'All counters in "{name}" will go back to zero. Are you sure?',
  'adhkar_reset_confirm': 'Reset',
  'adhkar_reset_done': 'Counters reset',
  'adhkar_progress': 'Completed {done} of {total}',
  'adhkar_virtue': 'Virtue: {text}',
  'adhkar_share': 'Share',
  'adhkar_copy': 'Copy',
  'adhkar_copied': 'Copied',
  'adhkar_done': 'Done ({n})',
  'adhkar_counter': '{count} of {total}',

  // ---------------- About ----------------
  'about_title': 'About',
  'about_version': 'Version {v}',
  'about_privacy': 'Privacy Policy',
  'about_privacy_text':
      "Aljoodi doesn't collect any personal information. It needs no account or sign-in, and has no ads or tracking.\n\n• The Quran text, adhkar and prayer times are stored inside the app and work offline.\n• The internet is used only when you ask for it: recitations and radio, tafsirs and translations, hadiths with explanations, library books, and the color-coded mushaf. These come from open Islamic services, and we send them nothing about you.\n• Location (GPS) is optional: it is used once to calculate prayer times and the qibla and stays on your device. You can pick your city from the list instead.\n• The compass is used only to show the qibla direction, and nothing is saved.\n• If you turn on the riding dua reminder, the app only notices when your phone connects to the car's Bluetooth so it can show the dua. The device name stays on your phone and is never sent anywhere.\n• Your settings, bookmarks and khatma are saved on your device. If Google backup is on in your phone, Android may keep a copy of them in your own Google account so they come back when you change phones. Downloads are not included.\n• Reminders, silent-at-prayer and the home screen widget all run on your own device.\n• If you pick an adhan from a file on your phone, a copy is saved only in your phone's alarms folder (Alarms/Aljoodi), and stays there until you delete it in Aljoodi.\n• Voice recitation check (optional): the microphone is requested only when you tap the recite button. Your voice is turned into words either by your phone's speech service (such as Google) or by the recitation model you download, which runs on the phone itself. Aljoodi never sends your voice anywhere; if you turn on \"Hear your recitation\", the recording is saved on your phone only.\n• The app asks Google Play whether a new version exists, and if one does, it asks you to update before continuing.\n\nIf you delete the app, all of its data is removed from your device.",
  'about_privacy_full': 'Full Privacy Policy',
  'about_sources': 'Sources',
  'about_sources_text':
      "• Quran text: the Tanzil project (Tanzil.net), under the Creative Commons Attribution 3.0 license, copied word for word without changes.\n• Adhkar: from the book Hisn al-Muslim and the hadith books named under each dhikr.\n• Recitations, radio and live broadcasts: mp3quran.net. Ayah audio and the color-coded mushaf: alquran.cloud. Translations of the meanings: QuranEnc.com (Encyclopedia of the Noble Qur'an), unchanged, with the version number.\n• Library: seerah and hadith books from Wikisource (CC BY-SA); the classical tafsirs from Quranpedia (quranpedia.net); and Al-Mukhtasar and its translations, with the approval of Tafsir Center, from QuranEnc.com, unchanged, with the version number.\n• Hadiths and explanations: the Encyclopedia of Translated Prophetic Hadiths, HadeethEnc.com.\n• Offline recitation check: the quran-asr-tiny model (MIT license). Tajweed feedback: the Tajweed v2 model by HisnLabs (Apache-2.0 license).\n• Prayer times and qibla: the open-source Adhan library (MIT license). City search: Open-Meteo and GeoNames.\n• Fonts: Amiri and Tajawal, under the SIL Open Font License.",
  'about_licenses': 'Open-source licenses',

  // ---------------- Contact ----------------
  'contact_title': 'Contact Us',
  'contact_link_soon': 'This link will be added soon, in sha Allah',
  'contact_link_failed': "We couldn't open the link",
  'contact_heading': "We'd love to hear from you",
  'contact_intro':
      'Send us your feedback or suggestions, or tell us if you found a mistake, so we can keep improving the app.',
  'contact_whatsapp': 'WhatsApp',
  'contact_instagram': 'Instagram',
  'contact_facebook': 'Facebook',
  'contact_telegram': 'Telegram',
  'contact_email': 'Email us',
  'contact_community': 'Join the Aljoodi community',

  // ---------------- Share the app ----------------
  'share_title': 'Share the App',
  'share_heading': 'Spread the good, and share in the reward',
  'share_hadith_meaning':
      'The Messenger of Allah ﷺ said: "Whoever guides someone to a good deed '
      'will have a reward like the one who does it."',
  'share_hadith_source': 'Narrated by Muslim',
  'share_reward_note':
      'Everyone who downloads the app because of you and reads a verse, does tasbeeh or prays on time, you get a reward like theirs, in sha Allah.',
  'share_now': 'Share the app now',
  'share_invite_copied': 'Invitation message copied',
  'share_copy_invite': 'Copy the invitation message',
  'share_rate': 'Rate the app in the store',
  'share_where':
      'You can share it on WhatsApp, Facebook, Instagram, Telegram, or any app you have.',
  'lessons_title': "Aljoodi lessons",
  'lessons_hint': "One short lesson a day, then 3 questions. At your own pace.",
  'lessons_progress': "{n} of {t} done",
  'lessons_next': "Next lesson",
  'lessons_sec_arkan': "Pillars and faith",
  'lessons_sec_prophets': "Stories of the prophets",
  'lessons_sec_seerah': "The Prophet's life",
  'lessons_sec_surahs': "Meanings of short surahs",
  'lessons_ayah': "Verse of the lesson",
  'lessons_refs': "In the Mushaf: {r}",
  'lessons_quiz': "Test yourself",
  'lessons_right': "Correct, well done",
  'lessons_wrong': "The right answer: {a}",
  'lessons_done': "Lesson done",
  'lessons_done_all': "All lessons done, alhamdulillah",
  'lessons_reset': "Start the lessons again",
  'lessons_reset_msg': "All lessons will be marked not done. Are you sure?",
  'lessons_source':
      "Lessons by the Aljoodi team; verses from the Madinah Mushaf (King Fahd Complex). The lessons are in Arabic.",
};
