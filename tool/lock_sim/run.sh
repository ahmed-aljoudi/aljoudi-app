#!/usr/bin/env bash
# تجربة «شاشة الجودي» بدون تلفون (٣١ ك١، رمشة الشاشة السودة):
# يترجم LockScreen.kt الحقيقي ويا بدائل صغيرة لأندرويد وفلاتر، ويشغّل حالات
# الانطفاء والقفل. يحتاج مترجم Kotlin (موجود داخل Gradle).
#   bash tool/lock_sim/run.sh [/path/to/gradle/lib]
set -euo pipefail
L="${1:-/opt/gradle-8.14.9/lib}"
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
OUT="$(mktemp -d)"
CP="$L/kotlin-compiler-embeddable-2.0.21.jar:$L/kotlin-stdlib-2.0.21.jar:$L/kotlin-reflect-2.0.21.jar:$L/kotlin-script-runtime-2.0.21.jar:$L/kotlin-daemon-embeddable-2.0.21.jar:$L/annotations-24.0.1.jar:$L/trove4j-1.0.20200330.jar:$L/kotlinx-coroutines-core-jvm-1.6.4.jar"
java -cp "$CP" org.jetbrains.kotlin.cli.jvm.K2JVMCompiler -no-stdlib -cp "$L/kotlin-stdlib-2.0.21.jar" \
  -d "$OUT" "$HERE"/stubs/*.kt "$ROOT/android/app/src/main/kotlin/com/aljoodi/app/LockScreen.kt" "$HERE/Scenarios.kt"
java -Dfile.encoding=UTF-8 -Dstdout.encoding=UTF-8 -cp "$OUT:$L/kotlin-stdlib-2.0.21.jar" simtest.ScenariosKt
