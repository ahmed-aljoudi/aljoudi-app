package simtest
import android.content.Intent
import android.content.Sim
import com.aljoodi.app.*

var failed = 0
fun check(name: String, ok: Boolean) { println((if (ok) "PASS " else "FAIL ") + name); if (!ok) failed++ }

fun service(): LockScreenService { Sim.reset(); val s = LockScreenService(); s.onCreate(); return s }
fun screen(a: String) { Sim.receivers.forEach { it.onReceive(LockScreenService.instance!!, Intent(a)) } }
fun fireAlarm(attempt: Int) {
    LockCheckReceiver().onReceive(LockScreenService.instance!!, Intent(LockScreenService.instance!!, LockCheckReceiver::class.java).putExtra(LockScreen.EXTRA_TRY, attempt))
}

fun main() {
    // ===== أندرويد ١٠ وأقل (الطريقة القديمة: فحص بالمنبّه) =====
    // 1) الخلل: يتصفح/يشوف فيديو، الشاشة تنطفي وحدها (أو حسّاس القرب) والتلفون مو مقفول، وترجع بسرعة
    service(); android.os.Build.VERSION.SDK_INT = 29; Sim.locked = false; Sim.interactive = false
    screen(Intent.ACTION_SCREEN_OFF)
    check("انطفاء الشاشة والتلفون مو مقفول: ما تنفتح شاشة الجودي", Sim.launches.isEmpty())
    check("  ... ينحجز فحص بالمنبّه", Sim.alarms.size == 1)
    Sim.interactive = true; screen(Intent.ACTION_SCREEN_ON)
    check("  ... رجعت الشاشة: الفحص ينلغي", Sim.cancels >= 1)
    check("  ... ولا مرة انفتحت (ماكو رمشة)", Sim.launches.isEmpty())

    // 2) زر الطاقة: التلفون ينقفل فوراً
    service(); Sim.locked = true; Sim.interactive = false
    screen(Intent.ACTION_SCREEN_OFF)
    check("قفل بزر الطاقة: تنفتح مرة وحدة", Sim.launches == listOf("LockActivity"))

    // 3) القفل يجي بعد ثواني والشاشة بعدها منطفية: تنفتح من فحص المنبّه
    service(); android.os.Build.VERSION.SDK_INT = 29; Sim.locked = false; Sim.interactive = false
    screen(Intent.ACTION_SCREEN_OFF)
    Sim.locked = true; fireAlarm(0)
    check("القفل جا بعدين والشاشة منطفية: تنفتح من الفحص", Sim.launches == listOf("LockActivity"))

    // 4) الفحص لكى الشاشة شغّالة (رجع للتطبيق): ما تنفتح
    service(); android.os.Build.VERSION.SDK_INT = 29; Sim.locked = false; Sim.interactive = false
    screen(Intent.ACTION_SCREEN_OFF); Sim.interactive = true; fireAlarm(0)
    check("الفحص والشاشة شغّالة: ما تنفتح فوق تطبيقه", Sim.launches.isEmpty())

    // 5) القفل ما جا أبد: ٣ فحوص بس وبعدها يوقف
    service(); android.os.Build.VERSION.SDK_INT = 29; Sim.locked = false; Sim.interactive = false
    screen(Intent.ACTION_SCREEN_OFF); fireAlarm(0); fireAlarm(1); fireAlarm(2)
    check("القفل ما جا: ٣ فحوص بس وبدون فتح", Sim.alarms.size == 3 && Sim.launches.isEmpty())

    // 6) وقت مكالمة: ما تنفتح
    service(); Sim.locked = true; Sim.interactive = false; Sim.inCall = true
    screen(Intent.ACTION_SCREEN_OFF)
    check("وقت المكالمة: ما تنفتح", Sim.launches.isEmpty())

    // 7) مطفية من الإعدادات: ما تنفتح
    service(); Sim.on = false; Sim.locked = true; Sim.interactive = false
    screen(Intent.ACTION_SCREEN_OFF)
    check("شاشة الجودي مطفية: ما تنفتح", Sim.launches.isEmpty())

    // 8) حارس الشاشة نفسها: إذا انفتحت والتلفون شغّال ومو مقفول، تتسكّر قبل ما تنرسم
    Sim.reset(); Sim.locked = false; Sim.interactive = true
    LockActivity().onCreate(null)
    check("الشاشة انفتحت والتلفون مفتوح: تتسكّر فوراً", Sim.finished == 1)
    Sim.reset(); Sim.locked = true; Sim.interactive = false
    LockActivity().onCreate(null)
    check("الشاشة انفتحت والتلفون مقفول: تبقى", Sim.finished == 0)

    // ===== أندرويد ١١ وفوق (١ ك٢ ٢٠٢٧، أحمد: «شاشة جودي بلفقل الشاشة ميشتغل» بـ HONOR) =====
    fun act(): LockActivity { val a = LockActivity(); a.onCreate(null); return a }

    // 9) خلل 1.17.3: زر الطاقة، بس القفل يتسجّل بعد انطفاء الشاشة (HONOR)، والمنبّه يتأخر
    service(); Sim.locked = false; Sim.interactive = false
    screen(Intent.ACTION_SCREEN_OFF)
    check("HONOR: القفل متأخر وقت الانطفاء: الشاشة تنفتح (مخفية) هسه", Sim.launches == listOf("LockActivity"))
    var a = act()
    check("  ... مخفية: شفافة تماماً وما تنلمس", a.hidden && Sim.alpha == 0f && Sim.notTouchable)
    Sim.locked = true                       // القفل تسجّل والشاشة بعدها منطفية
    a.onResume()
    check("  ... الشاشة بعدها منطفية: تبقى مخفية", a.hidden && Sim.finished == 0)
    Sim.interactive = true; screen(Intent.ACTION_SCREEN_ON); a.onResume()
    check("  ... رجعت الشاشة والتلفون مقفول: تبين", !a.hidden && Sim.alpha == 1f && !Sim.notTouchable && Sim.opaque == 1 && Sim.finished == 0)

    // 10) خلل الرمشة (لازم ما يرجع): الشاشة انطفت وحدها وهو يتصفح، التلفون مو مقفول
    service(); Sim.locked = false; Sim.interactive = false
    screen(Intent.ACTION_SCREEN_OFF); a = act()
    Sim.interactive = true; screen(Intent.ACTION_SCREEN_ON); a.onResume(); Sim.runShort()
    check("تصفح والشاشة انطفت وحدها: تتسكّر وهي مخفية (ماكو رمشة)", Sim.finished == 1 && Sim.alpha == 0f && Sim.opaque == 0)
    check("  ... ولا مرة بانت أو انلمست", a.hidden && Sim.notTouchable)

    // 11) القفل يتسجّل لحظة بعد رجوع الشاشة: إعادة الفحص القصيرة تلحقه
    service(); Sim.locked = false; Sim.interactive = false
    screen(Intent.ACTION_SCREEN_OFF); a = act()
    Sim.interactive = true; a.onResume()
    check("  القفل متأخر لحظة بعد رجوع الشاشة: ما تتسكّر فوراً", Sim.finished == 0 && a.hidden)
    Sim.locked = true; Sim.runShort()
    check("  ... بالفحص الثاني: تبين", !a.hidden && Sim.alpha == 1f && Sim.finished == 0)

    // 12) زر الطاقة والقفل ظاهر من الأول: تنفتح عادية (مو مخفية) مثل قبل
    service(); Sim.locked = true; Sim.interactive = false
    screen(Intent.ACTION_SCREEN_OFF); a = act()
    check("قفل فوري: تنفتح عادية من الأول", !a.hidden && Sim.opaque == 1 && Sim.alpha == 1f)
    Sim.interactive = true; a.onResume()
    check("  ... رجعت الشاشة: تبقى ظاهرة", Sim.finished == 0)

    // 13) فتح القفل وهي بعدها مخفية: تتسكّر
    service(); Sim.locked = false; Sim.interactive = false
    screen(Intent.ACTION_SCREEN_OFF); a = act()
    Sim.interactive = true; screen(Intent.ACTION_USER_PRESENT)
    check("فتح القفل وهي مخفية: تتسكّر", Sim.finished == 1)

    // 14) مكالمة أو مطفية من الإعدادات: ما تنفتح حتى بأندرويد ١١ وفوق
    service(); Sim.locked = false; Sim.interactive = false; Sim.inCall = true
    screen(Intent.ACTION_SCREEN_OFF)
    check("أندرويد ١١+ وقت المكالمة: ما تنفتح", Sim.launches.isEmpty())
    service(); Sim.on = false; Sim.interactive = false
    screen(Intent.ACTION_SCREEN_OFF)
    check("أندرويد ١١+ مطفية من الإعدادات: ما تنفتح", Sim.launches.isEmpty())

    println(if (failed == 0) "ALL PASS" else "FAILED: $failed")
    if (failed != 0) kotlin.system.exitProcess(1)
}
