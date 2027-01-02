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

    // ===== أندرويد ١١ وفوق =====
    // ٢ ك٢ ٢٠٢٧ (أحمد، 1.18.0: «قفل الشاشة الجودي لا يعمل»): الشاشة دائماً نافذة
    // عادية (مو شفافة، الشفافة ما تغطي القفل)؛ القفل المتأخر تنفتح وقت رجوع الشاشة.
    fun act(): LockActivity { val a = LockActivity(); a.onCreate(null); return a }

    // 9) HONOR: زر الطاقة، بس القفل يتسجّل بعد انطفاء الشاشة، والمنبّه يتأخر
    service(); android.os.Build.VERSION.SDK_INT = 34; Sim.locked = false; Sim.interactive = false
    screen(Intent.ACTION_SCREEN_OFF)
    check("HONOR: القفل متأخر وقت الانطفاء: ما تنفتح فوق تطبيقه هسه", Sim.launches.isEmpty())
    Sim.locked = true                       // القفل تسجّل والشاشة بعدها منطفية
    Sim.interactive = true; screen(Intent.ACTION_SCREEN_ON)
    check("  ... رجعت الشاشة والتلفون مقفول: تنفتح مرة وحدة", Sim.launches == listOf("LockActivity"))
    var a = act()
    check("  ... نافذة عادية ظاهرة (مو مخفية ولا شفافة)", !a.hidden && Sim.alpha != 0f && !Sim.notTouchable && Sim.finished == 0)

    // 10) خلل الرمشة (لازم ما يرجع): الشاشة انطفت وحدها وهو يتصفح، التلفون مو مقفول
    service(); android.os.Build.VERSION.SDK_INT = 34; Sim.locked = false; Sim.interactive = false
    screen(Intent.ACTION_SCREEN_OFF)
    Sim.interactive = true; screen(Intent.ACTION_SCREEN_ON); Sim.runShort(); Sim.runShort()
    check("تصفح والشاشة انطفت وحدها: ما تنفتح أبد (ماكو رمشة)", Sim.launches.isEmpty())

    // 11) القفل يتسجّل لحظة بعد رجوع الشاشة: الفحص القصير يلحقه
    service(); android.os.Build.VERSION.SDK_INT = 34; Sim.locked = false; Sim.interactive = false
    screen(Intent.ACTION_SCREEN_OFF)
    Sim.interactive = true; screen(Intent.ACTION_SCREEN_ON)
    check("  القفل متأخر لحظة بعد رجوع الشاشة: ما تنفتح فوراً", Sim.launches.isEmpty())
    Sim.locked = true; Sim.runShort()
    check("  ... بالفحص القصير: تنفتح", Sim.launches == listOf("LockActivity"))

    // 12) زر الطاقة والقفل ظاهر من الأول: تنفتح وقت الانطفاء، عادية
    service(); android.os.Build.VERSION.SDK_INT = 34; Sim.locked = true; Sim.interactive = false
    screen(Intent.ACTION_SCREEN_OFF); a = act()
    check("قفل فوري: تنفتح عادية من الأول", Sim.launches == listOf("LockActivity") && !a.hidden && Sim.alpha != 0f)
    Sim.interactive = true; screen(Intent.ACTION_SCREEN_ON); a.onResume()
    check("  ... رجعت الشاشة: تبقى ظاهرة، وما تنفتح مرة ثانية", Sim.finished == 0 && Sim.launches.size == 1)

    // 13) فتح القفل (بصمة/وجه) قبل ما نقرر: ما تنفتح
    service(); android.os.Build.VERSION.SDK_INT = 34; Sim.locked = false; Sim.interactive = false
    screen(Intent.ACTION_SCREEN_OFF)
    Sim.interactive = true; screen(Intent.ACTION_USER_PRESENT); Sim.locked = true; Sim.runShort()
    check("فتح القفل: ما تنفتح بعدين", Sim.launches.isEmpty())

    // 13ب) القفل جا والشاشة بعدها منطفية (منبّه يشتغل): تنفتح من الفحص، ورجوع الشاشة ما يفتح ثانية
    service(); android.os.Build.VERSION.SDK_INT = 34; Sim.locked = false; Sim.interactive = false
    screen(Intent.ACTION_SCREEN_OFF); Sim.locked = true; fireAlarm(0)
    Sim.interactive = true; screen(Intent.ACTION_SCREEN_ON)
    check("القفل من الفحص: تنفتح مرة وحدة بس", Sim.launches == listOf("LockActivity"))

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
