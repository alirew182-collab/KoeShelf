package app.koeshelf.koeshelf

import android.graphics.Bitmap
import android.graphics.Rect
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/** Светлое облачко на странице: место в картинке и форма. */
class Balloon(val x: Int, val y: Int, private val w: Int, private val h: Int, private val z: Float, private val shape: Array<BooleanArray>) {
    fun holds(r: Rect) = r.centerX() in x..x + w && r.centerY() in y..y + h

    /** Вырезает облачко на белом листе, рисунок за его краем закрыт. */
    fun cut(page: Bitmap): Bitmap {
        val px = IntArray(w * h)
        page.getPixels(px, 0, w, x, y, w, h)
        for (j in 0 until h) {
            val row = shape[min(shape.size - 1, (j * z).toInt())]
            for (i in 0 until w) if (!row[min(row.size - 1, (i * z).toInt())]) px[j * w + i] = -1
        }
        return Bitmap.createBitmap(w + 2 * Balloons.EDGE, h + 2 * Balloons.EDGE, Bitmap.Config.ARGB_8888).apply {
            eraseColor(-1)
            setPixels(px, 0, w, Balloons.EDGE, Balloons.EDGE, w, h)
        }
    }
}

object Balloons {
    const val EDGE = 20
    private const val SIDE = 700
    private const val RIM = 2

    /** Связные светлые пятна с тёмным текстом внутри. */
    fun find(page: Bitmap): List<Balloon> {
        val z = min(1f, SIDE.toFloat() / page.width)
        val w = (page.width * z).roundToInt().coerceAtLeast(1)
        val h = (page.height * z).roundToInt().coerceAtLeast(1)
        val small = Bitmap.createScaledBitmap(page, w, h, true)
        val px = IntArray(w * h)
        small.getPixels(px, 0, w, 0, 0, w, h)
        if (small !== page) small.recycle()
        for (i in px.indices) {
            val c = px[i]
            px[i] = ((c shr 16 and 255) * 299 + (c shr 8 and 255) * 587 + (c and 255) * 114) / 1000
        }
        val mark = IntArray(w * h)
        val queue = IntArray(w * h)
        val out = ArrayList<Balloon>()
        var id = 0
        for (from in px.indices) {
            if (mark[from] != 0 || px[from] <= 200) continue
            id++
            var tail = 0
            queue[tail++] = from
            mark[from] = id
            var x0 = w; var y0 = h; var x1 = 0; var y1 = 0
            var at = 0
            while (at < tail) {
                val i = queue[at++]
                val x = i % w
                val y = i / w
                x0 = min(x0, x); x1 = max(x1, x); y0 = min(y0, y); y1 = max(y1, y)
                fun go(j: Int) {
                    if (mark[j] == 0 && px[j] > 200) { mark[j] = id; queue[tail++] = j }
                }
                if (x > 0) go(i - 1)
                if (x < w - 1) go(i + 1)
                if (y > 0) go(i - w)
                if (y < h - 1) go(i + w)
            }
            val bw = x1 - x0 + 1
            val bh = y1 - y0 + 1
            if (bw < 30 || bh < 18 || bw > w * 0.92f || bh > SIDE * 1.2f) continue
            // Буквы — дырки в пятне: внутри то, что между краями и по строке, и по столбцу.
            val left = IntArray(bh) { bw }; val right = IntArray(bh) { -1 }
            val top = IntArray(bw) { bh }; val low = IntArray(bw) { -1 }
            for (n in 0 until tail) {
                val x = queue[n] % w - x0
                val y = queue[n] / w - y0
                left[y] = min(left[y], x); right[y] = max(right[y], x)
                top[x] = min(top[x], y); low[x] = max(low[x], y)
            }
            var area = 0
            var dark = 0
            val shape = Array(bh) { y ->
                BooleanArray(bw) { x ->
                    // Рамка облачка остаётся за краем: иначе она читается как «I» и «\».
                    val inside = x >= left[y] + RIM && x <= right[y] - RIM && y >= top[x] + RIM && y <= low[x] - RIM
                    if (inside) {
                        area++
                        if (px[(y + y0) * w + x + x0] < 110) dark++
                    }
                    inside
                }
            }
            if (area < 0.4f * bw * bh || dark < area * 0.015f || dark > area * 0.45f) continue
            val bx = (x0 / z).toInt()
            val by = (y0 / z).toInt()
            out.add(Balloon(bx, by, min(page.width - bx, (bw / z).toInt()), min(page.height - by, (bh / z).toInt()), z, shape))
        }
        return out
    }
}
