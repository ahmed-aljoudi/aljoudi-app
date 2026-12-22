// صفحات مصحف المدينة (مجمع الملك فهد لطباعة المصحف الشريف).
// الصفحات ما محفوظة بالمستودع: خطوة بـ Codemagic تنزّل ملف المجمع الرسمي،
// تتأكد من بصمته، وتحوّل كل صفحة لصورة بـ src/main/assets/mushaf/.
plugins {
    id("com.android.asset-pack")
}

assetPack {
    packName.set("mushaf_pages")
    dynamicDelivery {
        deliveryType.set("on-demand")
    }
}
