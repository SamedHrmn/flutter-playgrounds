package com.samed.door_menu_3d

import android.graphics.Rect
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return
        // Sol kenardan çekiş Android'de "geri" demektir. Kapı oradan
        // tutulduğu için kenarın orta kısmını uygulamaya ayır. Android bir
        // kenarda en fazla 200 dp'ye izin verir.
        window.decorView.addOnLayoutChangeListener { view, _, _, _, bottom, _, _, _, _ ->
            val dp = resources.displayMetrics.density
            val middle = bottom / 2
            val half = (100 * dp).toInt()
            view.systemGestureExclusionRects =
                listOf(Rect(0, middle - half, (48 * dp).toInt(), middle + half))
        }
    }
}
