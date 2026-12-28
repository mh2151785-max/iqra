package app.iqra.iqra

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import org.json.JSONArray

/**
 * Prayer alarms, in the platform rather than in a plugin.
 *
 * The Dart side computes the times (from the same calculation the prayer screen
 * shows) and hands them here as JSON; this keeps the exact alarm, the
 * notification and the boot restore, and stores the last schedule so a reboot
 * can put it back without the app running.
 */
object PrayerAlarms {
    const val CHANNEL_ID = "app.iqra.prayer"
    // One channel per mode: Android fixes a channel's sound and vibration at
    // creation, so a per-prayer mode has to be a per-mode channel.
    // A channel's importance is frozen the moment it is created: changing the
    // value in code afterwards changes nothing on an install that already has
    // it. 1.3.2 shipped these ids and his phone kept whatever importance it
    // created them with, so a channel that was made silent or switched off in
    // Android settings stayed that way and swallowed the notification while
    // the app reported "allowed". These are new ids, and the old ones are
    // deleted below so the chooser in Android settings cannot show two.
    const val CH_SILENT = "app.iqra.prayer.silent.v2"
    /** The daily message's own channel. It is separate on purpose: the prayer
     *  channels are what a person mutes when the adhan is too loud, and a muted
     *  channel silently kills everything on it while the app still reports the
     *  alarm as scheduled. A verse is not a prayer call, so it gets its own
     *  entry in the Android list, named in words a person reads. */
    const val CH_DAILY = "app.iqra.daily.v1"
    /** The salawat reminder's own channel, for the same reason as the daily
     *  message: a person mutes the prayer channels when the adhan is too loud,
     *  and the reminder should not disappear with them. High importance so it
     *  comes up over the screen; the sound is the recording, played by
     *  [AdhanService], never the channel. */
    const val CH_SALAWAT = "app.iqra.salawat.v1"
    const val CH_VIBRATE = "app.iqra.prayer.vibrate.v2"
    private const val CH_SILENT_OLD = "app.iqra.prayer.silent"
    private const val CH_VIBRATE_OLD = "app.iqra.prayer.vibrate"
    /// The adhan is not a channel sound: the system owns a channel's playback,
    /// several manufacturers cut a long one short, and the app gets no stop
    /// control. The notification goes out silent and the recording is played
    /// in full by [AdhanService].
    private fun channelFor(mode: String): String = when (mode) {
        "daily" -> CH_DAILY
        "salawat" -> CH_SALAWAT
        "silent" -> CH_SILENT
        else -> CH_VIBRATE
    }
    private const val PREFS = "iqra_alarms"
    private const val KEY = "schedule"
    private const val KEY_FIRED = "fired"
    /** id -> the instant that alarm was armed for, kept across process death so
     *  the fired log can still say how late an alarm was after a restart. */
    private const val KEY_ARMED_AT = "armed_at"
    /** How many alarms the last schedule() call actually registered. */
    private const val KEY_REGISTERED = "registered"
    /** What actually happened to an announcement, recorded with the fire so the
     *  alerts page can say why a prayer was silent. */
    /** The test alarm's id, far from the prayer ids (100..999). */
    const val TEST_ID = 9001
    const val OUTCOME_POSTED = "posted"
    const val OUTCOME_PERMISSION = "permission"
    const val OUTCOME_CHANNEL = "channel"
    const val OUTCOME_SERVICE = "service"
    /** The instant each pending id was armed for, so the fire can be compared. */
    private val armedFor = HashMap<Int, Long>()

    fun ensureChannel(ctx: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

            // Retire the pre-1.3.3 ids so there is one entry per mode.
            try {
                nm.deleteNotificationChannel(CH_SILENT_OLD)
                nm.deleteNotificationChannel(CH_VIBRATE_OLD)
            } catch (_: Throwable) {
            }

            if (nm.getNotificationChannel(CH_SILENT) == null) {
                val ch = NotificationChannel(
                    CH_SILENT, "تنبيه صامت", NotificationManager.IMPORTANCE_DEFAULT
                )
                ch.description = "تنبيه بلا صوت ولا اهتزاز"
                ch.setSound(null, null)
                ch.enableVibration(false)
                nm.createNotificationChannel(ch)
            }

            if (nm.getNotificationChannel(CH_DAILY) == null) {
                val ch = NotificationChannel(
                    CH_DAILY, "الرسالة القرآنية اليومية", NotificationManager.IMPORTANCE_DEFAULT
                )
                ch.description = "آية اليوم ومرجعها، في النوافذ التي تختارها"
                ch.setSound(null, null)
                ch.enableVibration(false)
                nm.createNotificationChannel(ch)
            }

            if (nm.getNotificationChannel(CH_SALAWAT) == null) {
                val ch = NotificationChannel(
                    CH_SALAWAT, "الصلاة على النبي", NotificationManager.IMPORTANCE_HIGH
                )
                ch.description = "تذكير بالصلاة على النبي، بصوته المرفق"
                ch.setSound(null, null)
                ch.enableVibration(true)
                ch.vibrationPattern = longArrayOf(0, 400, 200, 400)
                nm.createNotificationChannel(ch)
            }

            if (nm.getNotificationChannel(CH_VIBRATE) == null) {
                val ch = NotificationChannel(
                    CH_VIBRATE, "اهتزاز", NotificationManager.IMPORTANCE_HIGH
                )
                ch.description = "تنبيه باهتزاز بلا صوت"
                ch.setSound(null, null)
                ch.enableVibration(true)
                ch.vibrationPattern = longArrayOf(0, 400, 200, 400)
                nm.createNotificationChannel(ch)
            }

        }
    }

    fun notificationsEnabled(ctx: Context): Boolean =
        NotificationManagerCompat.from(ctx).areNotificationsEnabled()

    /** Whether either prayer channel has been switched off in Android settings.
     *  The app-level switch can read "allowed" while the channel is muted, and
     *  the platform then drops every notification on it without an error. */
    fun channelMuted(ctx: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        return try {
            val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            listOf(CH_VIBRATE, CH_SILENT).any {
                nm.getNotificationChannel(it)?.importance ==
                    NotificationManager.IMPORTANCE_NONE
            }
        } catch (_: Throwable) {
            false
        }
    }

    fun exactAllowed(ctx: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        return am.canScheduleExactAlarms()
    }

    fun cancelAll(ctx: Context) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val old = load(ctx)
        for (i in 0 until old.length()) {
            val o = old.optJSONObject(i) ?: continue
            am.cancel(pending(ctx, o.optInt("id"), "", "", ""))
        }
        save(ctx, JSONArray())
    }

    fun schedule(ctx: Context, items: JSONArray) {
        ensureChannel(ctx)
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val old = load(ctx)
        for (i in 0 until old.length()) {
            val o = old.optJSONObject(i) ?: continue
            am.cancel(pending(ctx, o.optInt("id"), "", "", ""))
        }
        val exact = exactAllowed(ctx)
        // The soonest alarm is armed as an alarm clock: that is the one API the
        // platform lets through Doze, it puts the alarm icon in the status bar
        // so the user can see it is armed, and it is the strongest statement an
        // app can make that this moment matters. The rest are exact.
        var soonest = Long.MAX_VALUE
        for (i in 0 until items.length()) {
            val o = items.optJSONObject(i) ?: continue
            val at = o.optLong("at")
            if (at in (System.currentTimeMillis() + 1) until soonest) soonest = at
        }
        // Count what the platform actually accepted, not what we asked for: a
        // call that throws leaves its PendingIntent behind, so counting
        // PendingIntents reports a healthy chain that does not exist.
        var registered = 0
        for (i in 0 until items.length()) {
            val o = items.optJSONObject(i) ?: continue
            val pi = pending(ctx, o.optInt("id"), o.optString("title"), o.optString("body"),
                o.optString("mode", "vibrate"), o.optInt("adhan", 0))
            val at = o.optLong("at")
            armedFor[o.optInt("id")] = at
            try {
                if (!exact) {
                    am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
                } else if (at == soonest) {
                    am.setAlarmClock(AlarmManager.AlarmClockInfo(at, pi), pi)
                } else {
                    am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
                }
                registered++
            } catch (_: Throwable) {
            }
        }
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putInt(KEY_REGISTERED, registered).apply()
        val armedAt = org.json.JSONObject()
        for (i in 0 until items.length()) {
            val o = items.optJSONObject(i) ?: continue
            armedAt.put(o.optInt("id").toString(), o.optLong("at"))
        }
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putString(KEY_ARMED_AT, armedAt.toString()).apply()
        save(ctx, items)
    }

    /**
     * Write down what the platform did: the instant this alarm was armed for and
     * the instant it actually reached the app. A lateness a man reports becomes
     * a measurement instead of a story, and if the pair says it fired on time
     * then the delay is downstream - in the audio start or in what Android does
     * with the notification.
     */
    fun recordFired(
        ctx: Context, id: Int, title: String, armed: Long, fired: Long, outcome: String
    ) {
        val p = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val arr = try {
            JSONArray(p.getString(KEY_FIRED, "[]"))
        } catch (_: Exception) {
            JSONArray()
        }
        val keep = JSONArray()
        keep.put(
            org.json.JSONObject()
                .put("id", id)
                .put("title", title)
                .put("armed", armed)
                .put("fired", fired)
                .put("lateMs", if (armed > 0) fired - armed else 0)
                .put("outcome", outcome)
        )
        // The newest eight: enough to see a pattern across a day, few enough to
        // read off a phone screen.
        for (i in 0 until minOf(arr.length(), 7)) {
            arr.optJSONObject(i)?.let { keep.put(it) }
        }
        p.edit().putString(KEY_FIRED, keep.toString()).apply()
    }

    /** The last few armed-versus-fired pairs, newest first. */
    fun firedLog(ctx: Context): List<Map<String, Any>> {
        val p = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val arr = try {
            JSONArray(p.getString(KEY_FIRED, "[]"))
        } catch (_: Exception) {
            JSONArray()
        }
        val out = ArrayList<Map<String, Any>>()
        for (i in 0 until arr.length()) {
            val o = arr.optJSONObject(i) ?: continue
            out.add(
                mapOf(
                    "id" to o.optInt("id"),
                    "title" to o.optString("title"),
                    "outcome" to o.optString("outcome"),
                    "armed" to o.optLong("armed"),
                    "fired" to o.optLong("fired"),
                    "lateMs" to o.optLong("lateMs"),
                )
            )
        }
        return out
    }

    /** Re-arm everything still ahead, from inside a firing alarm. */
    fun rearmFromNow(ctx: Context) {
        val stored = load(ctx)
        val now = System.currentTimeMillis()
        val keep = JSONArray()
        for (i in 0 until stored.length()) {
            val o = stored.optJSONObject(i) ?: continue
            if (o.optLong("at") > now) keep.put(o)
        }
        save(ctx, keep)
        if (keep.length() > 0) schedule(ctx, keep) else ensureChannel(ctx)
    }

    /** Put the stored schedule back after a reboot, dropping times already gone. */
    fun rescheduleFromStorage(ctx: Context) {
        val stored = load(ctx)
        val now = System.currentTimeMillis()
        val keep = JSONArray()
        for (i in 0 until stored.length()) {
            val o = stored.optJSONObject(i) ?: continue
            if (o.optLong("at") > now) keep.put(o)
        }
        if (keep.length() > 0) schedule(ctx, keep)
    }

    /** The instant this alarm was armed for, from memory or, after a restart,
     *  from storage. */
    private fun armedAt(ctx: Context, id: Int): Long {
        armedFor[id]?.let { return it }
        return try {
            val p = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            org.json.JSONObject(p.getString(KEY_ARMED_AT, "{}"))
                .optLong(id.toString(), 0L)
        } catch (_: Exception) {
            0L
        }
    }

    private fun pending(
        ctx: Context, id: Int, title: String, body: String, mode: String,
        adhan: Int = 0
    ): PendingIntent {
        val intent = Intent(ctx, AlarmReceiver::class.java).apply {
            putExtra("id", id)
            putExtra("title", title)
            putExtra("body", body)
            putExtra("mode", mode)
            putExtra("adhan", adhan)
            // The instant this alarm was armed for, carried into the fire so the
            // receiver can write down what the platform actually did.
            putExtra("at", armedAt(ctx, id))
        }
        var flags = PendingIntent.FLAG_UPDATE_CURRENT
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            flags = flags or PendingIntent.FLAG_IMMUTABLE
        }
        return PendingIntent.getBroadcast(ctx, id, intent, flags)
    }

    fun show(
        ctx: Context, id: Int, title: String, body: String, mode: String = "vibrate",
        adhan: Int = 0
    ): String {
        ensureChannel(ctx)
        val channel = channelFor(mode)
        // A channel switched off in Android settings prints as "notifications
        // allowed" on the alerts page and then drops the notification silently.
        // Read the channel itself so the page can say which one is off.
        var outcome = OUTCOME_POSTED
        // The app-level switch first: when it is off, notify() returns normally
        // and the platform shows nothing, so without this check a fire reads
        // "posted" with an empty shade - the trail that cost a morning on
        // 26 Dec. A channel's state cannot matter while the whole app is muted.
        try {
            if (!NotificationManagerCompat.from(ctx).areNotificationsEnabled()) {
                outcome = OUTCOME_PERMISSION
            }
        } catch (_: Throwable) {
        }
        try {
            val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (outcome == OUTCOME_POSTED &&
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                nm.getNotificationChannel(channel)?.importance ==
                NotificationManager.IMPORTANCE_NONE
            ) {
                outcome = OUTCOME_CHANNEL
            }
        } catch (_: Throwable) {
        }
        if (mode == "salawat") {
            // Same rule as the adhan: the recording is played by the service,
            // never by the channel, and the service is given the notification's
            // own id so the shade holds one notification from the first moment
            // instead of the reminder plus a player. In a call it is not
            // started at all: the notification has gone out with its vibration,
            // which is the whole reminder then.
            try {
                AdhanService.startSalawat(ctx, id, title, body)
            } catch (_: Throwable) {
                outcome = OUTCOME_SERVICE
            }
        }
        if (mode == "adhan") {
            // The platform can refuse a foreground-service start (an inexact
            // alarm is not exempt from the background start rules, and an OEM
            // power manager can refuse it too). The notification still goes out
            // and the caller re-arms regardless; a refused start must never be
            // the reason a later prayer is silent.
            try {
                if (!AdhanService.inCall(ctx)) AdhanService.start(ctx, adhan)
            } catch (_: Throwable) {
                outcome = OUTCOME_SERVICE
            }
        }
        var piFlags = PendingIntent.FLAG_UPDATE_CURRENT
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            piFlags = piFlags or PendingIntent.FLAG_IMMUTABLE
        }
        val open = ctx.packageManager.getLaunchIntentForPackage(ctx.packageName)
        val content = if (open != null) PendingIntent.getActivity(ctx, id, open, piFlags) else null
        val n = NotificationCompat.Builder(ctx, channel)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(title)
            .setContentText(body)
            .setSilent(mode == "silent")
            .setPriority(
                if (mode == "silent") NotificationCompat.PRIORITY_DEFAULT
                else NotificationCompat.PRIORITY_HIGH
            )
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setAutoCancel(true)
            .apply { if (content != null) setContentIntent(content) }
            .build()
        try {
            NotificationManagerCompat.from(ctx).notify(id, n)
        } catch (_: SecurityException) {
            // permission withdrawn: the page says so, and the log records it
            outcome = OUTCOME_PERMISSION
        }
        return outcome
    }

    /**
     * What the system actually holds right now, so the alerts screen can say
     * the truth instead of repeating what the app last intended. [stored] is
     * how many future alarms were written down, [held] how many of those the
     * AlarmManager really has, [next] the soonest fire time in millis (0 none).
     */
    fun armedState(ctx: Context): Map<String, Any> {
        val stored = load(ctx)
        val now = System.currentTimeMillis()
        var storedFuture = 0
        var held = 0
        var soonest = 0L
        for (i in 0 until stored.length()) {
            val o = stored.optJSONObject(i) ?: continue
            val at = o.optLong("at")
            if (at <= now) continue
            storedFuture++
            val probe = Intent(ctx, AlarmReceiver::class.java)
            val pi = PendingIntent.getBroadcast(
                ctx, o.optInt("id"), probe,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
            )
            if (pi != null) held++
            if (soonest == 0L || at < soonest) soonest = at
        }
        return mapOf(
            "stored" to storedFuture,
            "held" to held,
            "armed" to ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .getInt(KEY_REGISTERED, 0),
            "next" to soonest,
        )
    }

    /**
     * How many of the alarms the app wrote down have passed without ever
     * reaching the receiver. The stored list and the fired log are both ours, so
     * a stored instant in the past with no matching fire is a delivery failure -
     * the only way the app can tell that the platform dropped the chain.
     */
    fun deliveryGap(ctx: Context): Map<String, Any> {
        val stored = load(ctx)
        val p = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val fired = try {
            JSONArray(p.getString(KEY_FIRED, "[]"))
        } catch (_: Exception) {
            JSONArray()
        }
        val firedIds = HashSet<Int>()
        for (i in 0 until fired.length()) {
            fired.optJSONObject(i)?.let { firedIds.add(it.optInt("id", -1)) }
        }
        val now = System.currentTimeMillis()
        var passed = 0
        var missed = 0
        var lastMissed = ""
        for (i in 0 until stored.length()) {
            val o = stored.optJSONObject(i) ?: continue
            val at = o.optLong("at")
            // A day back is enough: anything older has already been reported.
            if (at > now || at < now - 24L * 60L * 60L * 1000L) continue
            passed++
            if (!firedIds.contains(o.optInt("id"))) {
                missed++
                lastMissed = o.optString("title")
            }
        }
        return mapOf(
            "passed" to passed,
            "missed" to missed,
            "lastMissed" to lastMissed,
        )
    }

    /**
     * One real alarm, two minutes ahead, through the same receiver, the same
     * notification and the same service as a prayer. This is the only way to
     * learn in two minutes what a silent evening cannot tell us: whether the
     * platform registers and delivers an alarm at all on this phone. The sound
     * button proves the audio path; this proves the alarm path.
     */
    fun scheduleTestAlarm(ctx: Context): Long {
        ensureChannel(ctx)
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val at = System.currentTimeMillis() + 120_000L
        val pi = pending(
            ctx, TEST_ID, "تنبيه تجريبي", "اختبار مسار التنبيه", "adhan", 0
        )
        armedFor[TEST_ID] = at
        if (exactAllowed(ctx)) {
            am.setAlarmClock(AlarmManager.AlarmClockInfo(at, pi), pi)
        } else {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        }
        return at
    }

    private fun load(ctx: Context): JSONArray {
        val p = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        return try {
            JSONArray(p.getString(KEY, "[]"))
        } catch (_: Exception) {
            JSONArray()
        }
    }

    private fun save(ctx: Context, arr: JSONArray) {
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putString(KEY, arr.toString()).apply()
    }
}

class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        // First, before anything that can fail: arm every prayer still ahead.
        // A refused foreground-service start, a blocked channel or an OEM power
        // manager must never be able to cost tomorrow's adhan as well as this
        // one, so the chain is repaired before the announcement is attempted.
        try {
            PrayerAlarms.rearmFromNow(ctx)
        } catch (_: Throwable) {
        }
        val firedAt = System.currentTimeMillis()
        val title = intent.getStringExtra("title") ?: ""
        var outcome = PrayerAlarms.OUTCOME_POSTED
        try {
            outcome = PrayerAlarms.show(
                ctx,
                intent.getIntExtra("id", 0),
                title,
                intent.getStringExtra("body") ?: "",
                intent.getStringExtra("mode") ?: "vibrate",
                intent.getIntExtra("adhan", 0),
            )
        } catch (_: Throwable) {
            outcome = "error"
        }
        try {
            PrayerAlarms.recordFired(
                ctx, intent.getIntExtra("id", 0), title,
                intent.getLongExtra("at", 0L), firedAt, outcome
            )
        } catch (_: Throwable) {
        }
    }
}

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED ||
            intent.action == Intent.ACTION_MY_PACKAGE_REPLACED
        ) {
            PrayerAlarms.rescheduleFromStorage(ctx)
        }
    }
}
