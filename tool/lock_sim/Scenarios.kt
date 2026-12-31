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
    // 1) الخلل: يتصفح/يشوف فيديو، الشاشة تنطفي وحدها (أو حسّاس القرب) والتلفون مو مقفول، وترجع بسرعة
    service(); Sim.locked = false; Sim.interactive = false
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
    service(); Sim.locked = false; Sim.interactive = false
    screen(Intent.ACTION_SCREEN_OFF)
    Sim.locked = true; fireAlarm(0)
    check("القفل جا بعدين والشاشة منطفية: تنفتح من الفحص", Sim.launches == listOf("LockActivity"))

    // 4) الفحص لكى الشاشة شغّالة (رجع للتطبيق): ما تنفتح
    service(); Sim.locked = false; Sim.interactive = false
    screen(Intent.ACTION_SCREEN_OFF); Sim.interactive = true; fireAlarm(0)
    check("الفحص والشاشة شغّالة: ما تنفتح فوق تطبيقه", Sim.launches.isEmpty())

    // 5) القفل ما جا أبد: ٣ فحوص بس وبعدها يوقف
    service(); Sim.locked = false; Sim.interactive = false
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

    println(if (failed == 0) "ALL PASS" else "FAILED: $failed")
    if (failed != 0) kotlin.system.exitProcess(1)
}
