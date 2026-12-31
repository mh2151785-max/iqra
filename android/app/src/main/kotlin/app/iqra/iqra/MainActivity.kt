package app.iqra.iqra

import android.app.AlarmManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.ActivityCompat
import io.flutter.embedding.android.FlutterActivity
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray

private const val PREVIEW_NOTIFICATION_ID = 4200

/**
 * Whether the last run ended with the task taken out of the recents.
 *
 * The owner's rule, 31 December: an app that was in the background comes back
 * where he left it; an app he swiped out of the recents opens from the
 * beginning, with the launch screen and the main tab. The app cannot guess that
 * from a lifecycle callback - a shade pull and a home-screen press look the
 * same from Dart - so the platform says it, here.
 *
 * The signal is the activity's own saved state, which is the system's statement
 * about the task rather than a deduction: a start with no saved state is a start
 * from nothing (the task was gone, so nothing was kept for it to restore), and a
 * start that has saved state is a restore of a task that still existed. The same
 * event also reaches a running service as onTaskRemoved, which is recorded too
 * when the app happens to have one alive - see AdhanService - but no service of
 * this app runs all the time, and a plain started service is stopped by the
 * system minutes after the app leaves the foreground, so the saved state is the
 * side that can always answer.
 *
 * Written to its own preferences file, not the one the Dart settings use, so the
 * flag cannot collide with a key the app owns. commit(), not apply(): the
 * process may be gone a millisecond later.
 */
object TaskRemoval {
    private const val PREFS = "iqra_launch"
    private const val KEY = "taskRemoved"

    /** The answer for this process, taken once by Dart. */
    @Volatile private var removed = false

    private fun prefs(ctx: Context) =
        ctx.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    /** The task is going away with a service still alive: say so on disk. */
    fun mark(ctx: Context) {
        removed = true
        prefs(ctx).edit().putBoolean(KEY, true).commit()
    }

    /**
     * Called from the activity's onCreate, before anything else looks.
     *
     * A restore with saved state is never a removal, and it takes back anything
     * an earlier process left behind: a launch screen nobody asked for is worse
     * than one that is missing.
     */
    fun onActivityCreated(ctx: Context, restored: Boolean) {
        if (restored) {
            removed = false
            prefs(ctx).edit().remove(KEY).commit()
        } else {
            removed = true
        }
    }

    /** Read once by Dart at the start of the app; the flag goes with it. */
    fun take(ctx: Context): Boolean {
        val answer = removed || prefs(ctx).getBoolean(KEY, false)
        removed = false
        prefs(ctx).edit().remove(KEY).commit()
        return answer
    }
}

// AudioServiceActivity, not a plain FlutterActivity: audio_service hands the
// running FlutterEngine to its background service through this class, and with
// a plain activity AudioService.init fails on the device - which used to be
// swallowed, so the recitation played with no notification and no way to stop
// it outside the app. It is a FlutterActivity subclass, so configureFlutterEngine
// and every channel below are unchanged.
class MainActivity : AudioServiceActivity() {
    private val channelName = "app.iqra/notifications"

    private val qiblaSensor by lazy { QiblaSensor(this) }

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        // Before super, because the engine starts on its own thread and Dart asks
        // for this answer at the top of main(): a start with no saved state is a
        // start from nothing, and that is the whole rule.
        TaskRemoval.onActivityCreated(this, savedInstanceState != null)
        super.onCreate(savedInstanceState)
    }


    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "status" -> result.success(
                        mapOf(
                            "notifications" to PrayerAlarms.notificationsEnabled(this),
                            "exact" to PrayerAlarms.exactAllowed(this),
                            "channelOff" to PrayerAlarms.channelMuted(this),
                        )
                    )
                    // Completes only after the user has answered the system
                    // dialog. Returning before that made the app read the old
                    // "denied" and cancel every alarm it had just built.
                    "requestPermissions" -> requestNotificationPermission(result)
                    "requestExactAlarm" -> {
                        openExactAlarmSettings()
                        result.success(true)
                    }
                    // A short tick under the finger. HapticFeedback goes
                    // through the view, so a device with touch vibration
                    // switched off gives nothing at all; the vibrator does not
                    // care about that setting.
                    "vibrate" -> {
                        // The platform vibrator, asked for directly, and the answer
                        // says what actually happened rather than a bare true: a
                        // phone with no vibrator and a phone that refuses the call
                        // both feel nothing, and the screen has to be able to tell
                        // him which of the two it is instead of leaving him to
                        // guess (owner, 1 January: «في تليفونات تانيه الهزاز
                        // للمسبحه والقبله مش شغال»).
                        //
                        // "ok" / "no_vibrator" / "refused". 30 ms at full amplitude:
                        // 20 at 200 of 255 is inaudible on motors that are small or
                        // whose intensity is turned down.
                        val ms = (call.argument<Int>("ms") ?: 22).toLong().coerceAtLeast(25L)
                        val vib: android.os.Vibrator? =
                            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.S) {
                                (getSystemService(android.content.Context.VIBRATOR_MANAGER_SERVICE)
                                    as? android.os.VibratorManager)?.defaultVibrator
                            } else {
                                @Suppress("DEPRECATION")
                                getSystemService(android.content.Context.VIBRATOR_SERVICE) as? android.os.Vibrator
                            }
                        if (vib == null || !vib.hasVibrator()) {
                            result.success("no_vibrator")
                            return@setMethodCallHandler
                        }
                        try {
                            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                                vib.vibrate(android.os.VibrationEffect.createOneShot(ms, 255))
                            } else {
                                @Suppress("DEPRECATION")
                                vib.vibrate(ms)
                            }
                            result.success("ok")
                        } catch (_: Throwable) {
                            result.success("refused")
                        }
                    }
                    // Everything the screen needs to say why nothing was felt:
                    // whether the device has a vibrator at all, and whether the
                    // system is silencing vibration right now.
                    "hapticsState" -> {
                        val vib: android.os.Vibrator? =
                            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.S) {
                                (getSystemService(android.content.Context.VIBRATOR_MANAGER_SERVICE)
                                    as? android.os.VibratorManager)?.defaultVibrator
                            } else {
                                @Suppress("DEPRECATION")
                                getSystemService(android.content.Context.VIBRATOR_SERVICE) as? android.os.Vibrator
                            }
                        val am = getSystemService(android.content.Context.AUDIO_SERVICE) as? android.media.AudioManager
                        result.success(
                            mapOf(
                                "has" to (vib?.hasVibrator() == true),
                                "silent" to (am?.ringerMode == android.media.AudioManager.RINGER_MODE_SILENT),
                            )
                        )
                    }
                    // Whether the device would actually feel a tick right now.
                    // The vibrator ignores the touch-vibration setting, so the
                    // only thing that silences it is the ringer being silent.
                    "hapticsBlocked" -> {
                        val am = getSystemService(android.content.Context.AUDIO_SERVICE) as? android.media.AudioManager
                        result.success(am?.ringerMode == android.media.AudioManager.RINGER_MODE_SILENT)
                    }
                    "armed" -> result.success(PrayerAlarms.armedState(this))
                    "firedLog" -> result.success(PrayerAlarms.firedLog(this))
                    // The fused rotation vector: the heading and how much the
                    // platform trusts it. Polled at 10 Hz by the qibla screen,
                    // which is faster than a needle needs and far cheaper than
                    // a rebuild per sensor sample.
                    "headingStart" -> {
                        qiblaSensor.start()
                        result.success(true)
                    }
                    "headingStop" -> {
                        qiblaSensor.stop()
                        result.success(true)
                    }
                    "heading" -> result.success(qiblaSensor.read())
                    "schedule" -> {
                        val items = call.argument<String>("items") ?: "[]"
                        PrayerAlarms.schedule(this, JSONArray(items))
                        result.success(true)
                    }
                    // The four recordings are in the APK; this is how the app
                    // lets him hear one before choosing it.
                    // The salawat recording, heard before it is chosen. It
                    // rides the same service as the reminder, so what is heard
                    // here is exactly what will play at the time.
                    "previewSalawat" -> {
                        AdhanService.startSalawat(
                            this,
                            PREVIEW_NOTIFICATION_ID,
                            "صلِّ على النبي",
                            "اللهم صل على محمد وعلى آل محمد"
                        )
                        result.success(true)
                    }
                    "previewAdhan" -> {
                        val index = call.argument<Int>("index") ?: 0
                        AdhanService.start(this, index)
                        result.success(true)
                    }
                    // Prepared ahead of the tap, one player per recording, so
                    // the tap itself is seekTo(0) plus start(). The screen asks
                    // for this when it opens and gives them back when it closes
                    // or the app goes to the background.
                    "prepareAdhan" -> {
                        val index = call.argument<Int>("index") ?: -1
                        if (index < 0) {
                            for (i in 0..3) AdhanService.prepare(this, i)
                        } else {
                            AdhanService.prepare(this, index)
                        }
                        result.success(true)
                    }
                    "releaseAdhan" -> {
                        AdhanService.releasePool()
                        result.success(true)
                    }
                    // Whether a recording is actually playing, so the screen can
                    // clear its playing row when the preview ends by itself.
                    "adhanPlaying" -> result.success(AdhanService.isPlaying)
                    "stopAdhan" -> {
                        AdhanService.stop(this)
                        result.success(true)
                    }
                    // A link the person taps opens in the browser. The app has
                    // no web view of its own and never loads the page itself.
                    "openUrl" -> {
                        val url = call.argument<String>("url") ?: ""
                        if (url.isEmpty()) {
                            result.success(false)
                        } else {
                            try {
                                startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
                                result.success(true)
                            } catch (e: Exception) {
                                result.success(false)
                            }
                        }
                    }
                    // The real version, from the installed package rather than
                    // a string typed into a screen.
                    "appVersion" -> {
                        val info = packageManager.getPackageInfo(packageName, 0)
                        result.success(
                            mapOf(
                                "name" to (info.versionName ?: ""),
                                "code" to (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P)
                                    info.longVersionCode else info.versionCode.toLong()).toString(),
                            )
                        )
                    }
                    "cancelAll" -> {
                        PrayerAlarms.cancelAll(this)
                        result.success(true)
                    }
                    "openBatterySettings" -> {
                        openBatterySettings()
                        result.success(true)
                    }
                    // The system's own one-tap "Allow" dialog, asked for once
                    // automatically. The app cannot grant itself the exemption;
                    // it can only ask the system to ask the person.
                    "requestIgnoreBattery" -> {
                        requestIgnoreBattery()
                        result.success(true)
                    }
                    // What the power manager actually thinks of this app, so the
                    // card can say which of the three things is wrong instead of
                    // warning in general terms. A warning he cannot act on is
                    // noise.
                    "powerState" -> {
                        val pm = getSystemService(POWER_SERVICE) as android.os.PowerManager
                        val am = getSystemService(ACTIVITY_SERVICE) as android.app.ActivityManager
                        val ignoring = pm.isIgnoringBatteryOptimizations(packageName)
                        val restricted = am.isBackgroundRestricted
                        // The standby bucket belongs to UsageStatsManager, not to
                        // PowerManager: `pm.getStandbyBucket()` does not exist and
                        // this file did not compile from the moment it was written,
                        // which the release build only found now.
                        var bucket = -1
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                            val usm = getSystemService(USAGE_STATS_SERVICE)
                                as android.app.usage.UsageStatsManager
                            bucket = usm.appStandbyBucket
                        }
                        result.success(
                            mapOf(
                                "ignoring" to ignoring,
                                "restricted" to restricted,
                                "bucket" to bucket,
                            )
                        )
                    }
                    // Prayers whose time has passed while the app wrote them down
                    // and no alarm ever reached us for. This is the app noticing
                    // that the system dropped its alarms, instead of leaving it
                    // for the person to spot.
                    "deliveryGap" -> result.success(PrayerAlarms.deliveryGap(this))
                    "share" -> {
                        val path = call.argument<String>("path")
                        val text = call.argument<String>("text") ?: ""
                        if (path.isNullOrEmpty()) shareText(text) else shareImage(path, text)
                        result.success(true)
                    }
                    // A bug report goes to one address through the phone's own
                    // mail client. There is no server in this app, so the
                    // message is composed here and handed to a real mail app:
                    // the user still sees it and taps send.
                    "sendEmail" -> {
                        val to = call.argument<String>("to") ?: ""
                        val subject = call.argument<String>("subject") ?: ""
                        val body = call.argument<String>("body") ?: ""
                        result.success(sendEmail(to, subject, body))
                    }
                    // What the report needs to be useful: the actual device,
                    // not a guess from the Dart side.
                    "deviceInfo" -> {
                        result.success(
                            mapOf(
                                "manufacturer" to Build.MANUFACTURER,
                                "model" to Build.MODEL,
                                "device" to Build.DEVICE,
                                "android" to Build.VERSION.RELEASE,
                                "sdk" to Build.VERSION.SDK_INT.toString()
                            )
                        )
                    }
                    "openNotificationSettings" -> {
                        openNotificationSettings()
                        result.success(true)
                    }
                    // The reader cannot show a page when the system font scale
                    // leaves no room for one; send the user to the setting that
                    // caused it rather than describing it and stopping there.
                    "openDisplaySettings" -> {
                        try {
                            startActivity(Intent(android.provider.Settings.ACTION_DISPLAY_SETTINGS)
                                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("no_settings", e.message, null)
                        }
                    }
                    // Hand the backup file to the system share sheet. The
                    // file lives in the app's own folder, which no file
                    // manager can reach on Android 11+, so this is the only
                    // way it leaves the device.
                    "shareFile" -> {
                        val path = call.argument<String>("path")
                        if (path == null) {
                            result.error("bad_args", "path is required", null)
                        } else {
                            try {
                                shareFile(path)
                                result.success(true)
                            } catch (e: Exception) {
                                result.error("share_failed", e.message, null)
                            }
                        }
                    }
                    // Pick a backup file from anywhere the user can reach and
                    // return its text, so a restore does not depend on the
                    // file still sitting inside the app.
                    "openBackup" -> {
                        if (pendingOpen != null) {
                            result.error("busy", "a file is already being picked", null)
                        } else {
                            pendingOpen = result
                            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                                addCategory(Intent.CATEGORY_OPENABLE)
                                type = "*/*"
                            }
                            startActivityForResult(intent, openBackupRequest)
                        }
                    }
                    // Magnetic declination for the qibla needle: degrees east of
                    // true north, from the platform's world magnetic model.
                    "declination" -> {
                        val lat = call.argument<Double>("lat")
                        val lng = call.argument<Double>("lng")
                        if (lat == null || lng == null) {
                            result.error("bad_args", "lat and lng are required", null)
                        } else {
                            val altitude = call.argument<Double>("altitude") ?: 0.0
                            val time = call.argument<Number>("time")?.toLong()
                                ?: System.currentTimeMillis()
                            val field = android.hardware.GeomagneticField(
                                lat.toFloat(), lng.toFloat(), altitude.toFloat(), time
                            )
                            result.success(field.declination.toDouble())
                        }
                    }
                    // Asked once, at the top of main(). One removal is one
                    // launch screen: the answer is cleared as it is handed over.
                    "taskRemoved" -> result.success(TaskRemoval.take(this))
                    else -> result.notImplemented()
                }
            }
    }

    private var pendingOpen: MethodChannel.Result? = null
    private var pendingPermission: MethodChannel.Result? = null
    private val notifRequest = 1001
    private val openBackupRequest = 4711

    private fun shareFile(path: String) {
        val f = java.io.File(path)
        if (!f.exists()) throw java.io.FileNotFoundException(path)
        val uri = androidx.core.content.FileProvider.getUriForFile(
            this, "$packageName.fileprovider", f
        )
        val send = Intent(Intent.ACTION_SEND).apply {
            type = "application/json"
            putExtra(Intent.EXTRA_STREAM, uri)
            putExtra(Intent.EXTRA_SUBJECT, f.name)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        startActivity(Intent.createChooser(send, "نسخة إقرأ الاحتياطية"))
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == openBackupRequest) {
            val pending = pendingOpen
            pendingOpen = null
            val uri = data?.data
            if (resultCode != RESULT_OK || uri == null) {
                pending?.success(null)
                return
            }
            try {
                val text = contentResolver.openInputStream(uri)?.use {
                    it.readBytes().toString(Charsets.UTF_8)
                }
                pending?.success(text)
            } catch (e: Exception) {
                pending?.error("read_failed", e.message, null)
            }
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    /// Opens the user's mail client with the report pre-filled. Returns false
    /// when nothing on the device can handle a mailto: intent, so the app can
    /// say so instead of pretending the report went somewhere.
    private fun sendEmail(to: String, subject: String, body: String): Boolean {
        val uri = Uri.parse("mailto:" + Uri.encode(to))
        val intent = Intent(Intent.ACTION_SENDTO, uri).apply {
            putExtra(Intent.EXTRA_SUBJECT, subject)
            putExtra(Intent.EXTRA_TEXT, body)
        }
        return try {
            if (intent.resolveActivity(packageManager) == null) {
                false
            } else {
                startActivity(intent)
                true
            }
        } catch (_: Exception) {
            false
        }
    }

    /** An image out of the app's own cache/share folder, handed to whichever
     *  app the user picks. The file goes through the FileProvider because a
     *  cache path is not readable by another app. */
    private fun shareImage(path: String, text: String) {
        val f = java.io.File(path)
        if (!f.exists()) {
            shareText(text)
            return
        }
        try {
            val uri = androidx.core.content.FileProvider.getUriForFile(
                this, "$packageName.fileprovider", f
            )
            val send = Intent(Intent.ACTION_SEND).apply {
                type = "image/png"
                putExtra(Intent.EXTRA_STREAM, uri)
                if (text.isNotEmpty()) putExtra(Intent.EXTRA_TEXT, text)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivity(Intent.createChooser(send, "مشاركة الآية"))
        } catch (_: Exception) {
            shareText(text)
        }
    }

    private fun shareText(text: String) {
        val send = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_TEXT, text)
        }
        try {
            startActivity(Intent.createChooser(send, "مشاركة التطبيق"))
        } catch (_: Exception) {
        }
    }

    /**
     * Ask for the notification permission and answer Dart when the dialog is
     * done, not when it is shown. The exact-alarm screen is a separate request
     * the user starts himself: opening it from here dismissed the dialog on
     * some devices, so the permission was never granted and nothing was armed.
     */
    private fun requestNotificationPermission(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            PrayerAlarms.notificationsEnabled(this)
        ) {
            result.success(true)
            return
        }
        if (pendingPermission != null) {
            result.error("busy", "a permission request is already open", null)
            return
        }
        pendingPermission = result
        ActivityCompat.requestPermissions(
            this, arrayOf(android.Manifest.permission.POST_NOTIFICATIONS), notifRequest
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        if (requestCode == notifRequest) {
            val pending = pendingPermission
            pendingPermission = null
            // Dart re-reads the real state right after this returns; the value
            // here only says the question was answered.
            pending?.success(true)
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    private fun openExactAlarmSettings() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return
        val am = getSystemService(ALARM_SERVICE) as AlarmManager
        if (am.canScheduleExactAlarms()) return
        try {
            startActivity(
                Intent(
                    Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                    Uri.parse("package:$packageName")
                )
            )
        } catch (_: Exception) {
        }
    }

    /// Fires the system's exemption dialog. Falls back to the settings list and
    /// then to this app's own page, so a device that refuses the intent shows
    /// nothing at all rather than an error.
    private fun requestIgnoreBattery() {
        val intents = listOf(
            Intent(
                Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                Uri.parse("package:$packageName")
            ),
            Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS),
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")),
        )
        for (i in intents) {
            try {
                startActivity(i)
                return
            } catch (_: android.content.ActivityNotFoundException) {
            } catch (_: Exception) {
            }
        }
    }

    private fun openBatterySettings() {
        // The app's own page first: a general list makes him hunt for the entry.
        val intents = listOf(
            Intent(
                Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                Uri.parse("package:$packageName")
            ),
            Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS),
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")),
        )
        for (i in intents) {
            try {
                startActivity(i)
                return
            } catch (_: Exception) {
            }
        }
    }

    private fun openNotificationSettings() {
        try {
            startActivity(
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
            )
        } catch (_: Exception) {
        }
    }
}
