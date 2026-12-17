package no.lionflow.app.route

import kotlinx.coroutines.runBlocking
import no.lionflow.app.plan.Place
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class TripEndsTest {
    @Test
    fun keyGroupsPointsAboutTenMetresApart() {
        assertEquals("52.0907,5.1214", TripEnds.key(52.09074, 5.12143))
        assertEquals(TripEnds.key(52.09074, 5.12143), TripEnds.key(52.090741, 5.121431))
    }

    @Test
    fun labelJoinsStreetAndCityOnce() {
        assertEquals("Kerkstraat 12, 1234 AB Utrecht", TripEnds.label("Kerkstraat 12", "1234 AB Utrecht, Netherlands"))
        assertEquals("Kerkstraat 12", TripEnds.label("Kerkstraat 12", "Kerkstraat 12, Netherlands"))
        assertEquals("Utrecht", TripEnds.label("", "Utrecht, Netherlands"))
    }

    @Test
    fun labelIsNullWithoutAName() {
        assertNull(TripEnds.label(null, ""))
        assertNull(TripEnds.label("  ", " , "))
    }

    @Test
    fun aPlaceIsLookedUpOnlyOnce() = runBlocking {
        var calls = 0
        val lookup: suspend (Double, Double) -> Place? = { _, _ ->
            calls++
            Place("Kerkstraat 12", "1234 AB Utrecht, Netherlands", 0.0, 0.0)
        }
        assertEquals("Kerkstraat 12, 1234 AB Utrecht", TripEnds.name(48.10001, 11.10001, lookup))
        assertEquals("Kerkstraat 12, 1234 AB Utrecht", TripEnds.name(48.10002, 11.10002, lookup))
        assertEquals(1, calls)
    }

    @Test
    fun aFailedLookupIsTriedAgain() = runBlocking {
        var calls = 0
        val offline: suspend (Double, Double) -> Place? = { _, _ ->
            calls++
            throw java.io.IOException("offline")
        }
        assertNull(TripEnds.name(47.20001, 12.20001, offline))
        assertNull(TripEnds.name(47.20001, 12.20001, offline))
        assertEquals(2, calls)
    }

    @Test
    fun aPlaceWithoutANameIsNotShown() = runBlocking {
        assertNull(TripEnds.name(46.30001, 13.30001) { _, _ -> Place("", "", 0.0, 0.0) })
    }
}
