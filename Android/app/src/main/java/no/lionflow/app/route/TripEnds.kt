package no.lionflow.app.route

import no.lionflow.app.plan.Place
import no.lionflow.app.plan.PlanApi
import java.util.Locale
import kotlin.coroutines.cancellation.CancellationException

/**
 * Where a recorded drive started and ended. Photon's reverse lookup is asked once per place and the
 * answer is kept for the session in a map that grows without a bound (a handful of entries in practice:
 * home, work). A failed lookup is not kept, so the next attempt asks again.
 */
object TripEnds {
    private val cache = HashMap<String, String?>()

    /** The cache key for a place: 4 decimals, roughly 10 m. A point that moves within a block still hits. */
    fun key(lat: Double, lon: Double): String = String.format(Locale.US, "%.4f,%.4f", lat, lon)

    /** "Kerkstraat 12, 1234 AB Utrecht" from Photon's parts; null when it has no name. */
    fun label(name: String?, detail: String?): String? {
        val n = name?.trim().orEmpty()
        val d = detail?.trim().orEmpty().substringBefore(',').trim()
        return when {
            n.isBlank() && d.isBlank() -> null
            d.isBlank() || d.equals(n, true) -> n.ifBlank { d }
            n.isBlank() -> d
            else -> "$n, $d"
        }
    }

    /**
     * The name of the place at [lat],[lon], from the cache or from [lookup] (Photon in the app).
     * Null when the lookup fails or the place has no name; that is not cached.
     */
    suspend fun name(lat: Double, lon: Double, lookup: suspend (Double, Double) -> Place? = { la, lo -> PlanApi.reverse(la, lo) }): String? {
        val k = key(lat, lon)
        synchronized(cache) { if (cache.containsKey(k)) return cache[k] }
        val p = try {
            lookup(lat, lon)
        } catch (e: CancellationException) {
            throw e
        } catch (_: Exception) {
            return null
        }
        val n = p?.let { label(it.name, it.detail) } ?: return null
        synchronized(cache) { cache[k] = n }
        return n
    }
}
