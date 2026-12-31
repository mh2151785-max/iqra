package app.iqra.iqra

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.audiofx.LoudnessEnhancer
import android.os.Build
import android.os.PowerManager
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat

/**
 * Plays the adhan, in full, at alarm volume.
 *
 * A notification channel's sound cannot carry a two to four minute recording:
 * the system owns that playback, several manufacturers cut a long channel
 * sound after a few seconds, and the app gets no stop control. So the alarm
 * starts this foreground service instead, which holds the recording open while
 * the screen is off and the app is closed, and offers a stop action.
 */
class AdhanService : Service() {
    companion object {
        const val EXTRA_INDEX = "index"
        /** The reminder's own run: its sound, the notification it belongs to,
         *  and the two lines that notification shows. */
        const val EXTRA_SALAWAT = "salawat"
        const val EXTRA_NOTIF_ID = "notifId"
        const val EXTRA_TITLE = "title"
        const val EXTRA_BODY = "body"
        const val CHANNEL = "app.iqra.adhan.playback"
        const val NOTIFICATION_ID = 4100
        const val ACTION_STOP = "app.iqra.adhan.STOP"
        /** How long a recording may take to prepare before the service gives
         *  up and shuts down cleanly instead of hanging. */
        const val PREPARE_TIMEOUT_MS = 15000L

        /** A hard ceiling on the wake lock, so a service that dies without
         *  reaching finish() cannot hold the CPU awake for ever. */
        const val WAKE_TIMEOUT_MS = 15L * 60L * 1000L

        /**
         * Whether a recording is playing right now. The screen used to decide
         * this from its own tap and never hear back, so a preview that finished
         * on its own left the row showing stop and the playing bars for ever.
         */
        @Volatile
        var isPlaying: Boolean = false
            private set

        /**
         * Playback gain per recording, in decibels, to bring the four to one
         * perceived loudness without touching the files.
         *
         * Measured integrated loudness and true peak, and the target of
         * -15 LUFS: 1 is -9.9 LUFS / -1.7 dBTP, 2 is -11.0 / -3.1,
         * 3 is -18.4 / -5.1, 4 is -14.5 / -1.0. Attenuation goes through the
         * player's volume; the one recording that needs a boost goes through
         * LoudnessEnhancer, and every resulting peak stays below -1.7 dBFS.
         */
        val GAIN_DB = mapOf(1 to -5.1, 2 to -4.0, 3 to 3.4, 4 to -0.5)

        fun start(ctx: Context, index: Int) {
            // In a call the recording is skipped and the phone gives the short
            // pattern instead; the notification has already gone out.
            if (inCall(ctx)) {
                vibrateForCall(ctx)
                return
            }
            val i = Intent(ctx, AdhanService::class.java).putExtra(EXTRA_INDEX, index)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                ctx.startForegroundService(i)
            } else {
                ctx.startService(i)
            }
        }

        /** The reminder's own sound, on the id the notification already has, so
         *  the shade holds one notification from the first moment. */
        fun startSalawat(ctx: Context, notificationId: Int, title: String, body: String) {
            if (inCall(ctx)) {
                vibrateForCall(ctx)
                return
            }
            val i = Intent(ctx, AdhanService::class.java)
                .putExtra(EXTRA_SALAWAT, true)
                .putExtra(EXTRA_NOTIF_ID, notificationId)
                .putExtra(EXTRA_TITLE, title)
                .putExtra(EXTRA_BODY, body)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                ctx.startForegroundService(i)
            } else {
                ctx.startService(i)
            }
        }

        /** Whether a call is on, which is the one state that silences the
         *  adhan and the reminder alike.
         *
         *  MODE_IN_CALL is the phone call, MODE_IN_COMMUNICATION is any VoIP
         *  call (WhatsApp, Telegram, Meet), and MODE_RINGTONE is an incoming
         *  call that has not been answered yet - a recording started over a
         *  ringing phone fights the ringtone. Bluetooth does not change the
         *  mode, so a call on a headset is caught by the same check. */
        fun inCall(ctx: Context): Boolean {
            return try {
                val am = ctx.getSystemService(Context.AUDIO_SERVICE) as AudioManager
                when (am.mode) {
                    AudioManager.MODE_IN_CALL,
                    AudioManager.MODE_IN_COMMUNICATION,
                    AudioManager.MODE_RINGTONE -> true
                    else -> false
                }
            } catch (_: Throwable) {
                false
            }
        }

        fun stop(ctx: Context) {
            ctx.stopService(Intent(ctx, AdhanService::class.java))
        }

        /** One short pattern when a call is on: the sound is skipped, the
         *  reminder is still felt. Same shape the app's own haptics use. */
        fun vibrateForCall(ctx: Context) {
            try {
                val vib: android.os.Vibrator? =
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        (ctx.getSystemService(Context.VIBRATOR_MANAGER_SERVICE)
                            as? android.os.VibratorManager)?.defaultVibrator
                    } else {
                        @Suppress("DEPRECATION")
                        ctx.getSystemService(Context.VIBRATOR_SERVICE) as? android.os.Vibrator
                    }
                if (vib != null && vib.hasVibrator()) {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        vib.vibrate(
                            android.os.VibrationEffect.createWaveform(
                                longArrayOf(0, 220, 140, 220), -1
                            )
                        )
                    } else {
                        @Suppress("DEPRECATION")
                        vib.vibrate(longArrayOf(0, 220, 140, 220), -1)
                    }
                }
            } catch (_: Throwable) {
            }
        }

        // ---- prepared players -------------------------------------------------
        // The tap used to be the whole cost: name lookup, AudioManager, focus,
        // a new MediaPlayer, setDataSource, prepareAsync, and only then a start.
        // That is the wait he described as the audio being pulled by force, and
        // stopping threw the player away so every tap paid it again.
        //
        // So the players are prepared before the tap and kept, one per track,
        // and the tap is two calls: seekTo(0) and start(). They live here, not
        // in the service, so the service coming and going does not discard them.
        private val pool = HashMap<Int, MediaPlayer>()
        private val ready = HashSet<Int>()
        private val preparing = HashSet<Int>()

        private fun attrs(): AudioAttributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
            .build()

        /** Prepares one recording ahead of the tap. Idempotent: a second call
         *  for the same track while it is preparing or ready does nothing, so a
         *  screen that asks twice cannot queue a second prepare. */
        fun prepare(ctx: Context, index: Int) {
            if (pool.containsKey(index) || preparing.contains(index)) return
            preparing.add(index)
            val track = index + 1
            val id = ctx.resources.getIdentifier("adhan_$track", "raw", ctx.packageName)
            if (id == 0) {
                preparing.remove(index)
                return
            }
            try {
                val mp = MediaPlayer()
                mp.setAudioAttributes(attrs())
                mp.setOnPreparedListener { p ->
                    preparing.remove(index)
                    gain(p, track)
                    pool[index] = p
                    ready.add(index)
                }
                mp.setOnErrorListener { p, _, _ ->
                    preparing.remove(index)
                    ready.remove(index)
                    pool.remove(index)
                    try {
                        p.release()
                    } catch (_: Throwable) {
                    }
                    true
                }
                val afd = ctx.resources.openRawResourceFd(id)
                if (afd == null) {
                    preparing.remove(index)
                    return
                }
                try {
                    mp.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                } finally {
                    afd.close()
                }
                mp.prepareAsync()
            } catch (_: Throwable) {
                preparing.remove(index)
            }
        }

        /** Gives every prepared player back. Called when the adhan screen is
         *  left and when the app goes to the background, so a kept player is a
         *  saved wait and not a leak. */
        fun releasePool() {
            for (mp in pool.values) {
                try {
                    // A pooled player that is playing right now is the adhan
                    // itself: the app being backgrounded used to release it and
                    // cut the recording off. Keep it and let it finish.
                    if (mp.isPlaying) continue
                    mp.setOnCompletionListener(null)
                    mp.reset()
                    mp.release()
                } catch (_: Throwable) {
                }
            }
            pool.clear()
            ready.clear()
            preparing.clear()
        }

        private fun gain(p: MediaPlayer, track: Int) {
            val db = GAIN_DB[track] ?: 0.0
            if (db <= 0.0) {
                val linear = Math.pow(10.0, db / 20.0).toFloat()
                p.setVolume(linear, linear)
            } else {
                try {
                    LoudnessEnhancer(p.audioSessionId).apply {
                        setTargetGain((db * 100).toInt())
                        enabled = true
                    }
                } catch (_: Throwable) {
                }
            }
        }
    }

    /** True while the recording is paused because something took the audio
     *  focus for a moment, so the gain puts it back where it was. */
    private var pausedForFocus = false

    /** Held while a recording plays. The service is in the foreground, but a
     *  foreground service does not keep the CPU awake on its own: with the
     *  screen off the device can sleep and the player stalls or stops. */
    private var wake: PowerManager.WakeLock? = null

    private fun holdWake() {
        try {
            if (wake?.isHeld == true) return
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            wake = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "iqra:adhan").apply {
                setReferenceCounted(false)
                acquire(WAKE_TIMEOUT_MS)
            }
        } catch (_: Throwable) {
        }
    }

    private fun dropWake() {
        try {
            if (wake?.isHeld == true) wake?.release()
        } catch (_: Throwable) {
        }
        wake = null
    }

    private var player: MediaPlayer? = null
    private var enhancer: LoudnessEnhancer? = null
    private var focus: AudioFocusRequest? = null
    private var amp: AudioManager? = null
    private val handler = Handler(Looper.getMainLooper())
    private var timeout: Runnable? = null
    /** Whether the live player came from the shared pool. */
    private var usingPool = false

    /// A call took the audio, or started while the recording was playing: the
    /// sound stops at once, the phone gives one short pattern, and the
    /// notification stays so he still sees what was due.
    private fun stopForCall() {
        isPlaying = false
        pausedForFocus = false
        try {
            player?.stop()
            player?.release()
        } catch (_: Throwable) {
        }
        player = null
        releasePlayer()
        vibrateForCall()
        dropWake()
        timeout?.let { handler.removeCallbacks(it) }
        timeout = null
        // The service stops; the notification is the reminder now.
        stopSelf()
    }

    private fun vibrateForCall() = Companion.vibrateForCall(this)

    /** One way out, from any state, that always leaves the flag and the
     *  notification consistent. The screen reads [isPlaying] to decide between
     *  play and stop, so a service that dies without clearing it leaves the
     *  button stuck on stop for ever - which is exactly what he reported. */
    private fun finish() {
        isPlaying = false
        pausedForFocus = false
        dropWake()
        timeout?.let { handler.removeCallbacks(it) }
        timeout = null
        stopSelf()
    }

    private fun releasePlayer() {
        timeout?.let { handler.removeCallbacks(it) }
        timeout = null
        usingPool = false
        dropWake()
        try {
            player?.setOnPreparedListener(null)
            player?.setOnErrorListener(null)
            player?.setOnCompletionListener(null)
            player?.reset()
            player?.release()
        } catch (_: Throwable) {
        }
        player = null
        try {
            enhancer?.enabled = false
            enhancer?.release()
        } catch (_: Throwable) {
        }
        enhancer = null
        isPlaying = false
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            // Stop cancels at once and awaits nothing: the player is paused and
            // rewound, not thrown away, so the next tap is still two calls.
            try {
                player?.pause()
                player?.seekTo(0)
            } catch (_: Throwable) {
            }
            finish()
            return START_NOT_STICKY
        }
        if (intent?.getBooleanExtra(EXTRA_SALAWAT, false) == true) {
            val nid = intent.getIntExtra(EXTRA_NOTIF_ID, NOTIFICATION_ID)
            val title = intent.getStringExtra(EXTRA_TITLE) ?: "صلِّ على النبي"
            val body = intent.getStringExtra(EXTRA_BODY)
                ?: "اللهم صل على محمد وعلى آل محمد"
            startForeground(nid, salawatNotification(nid, title, body))
            playSalawat()
            return START_NOT_STICKY
        }
        val index = intent?.getIntExtra(EXTRA_INDEX, 3) ?: 3
        // A new recording replaces the one playing instead of being dropped:
        // the old behaviour left the audio on one recording while the screen
        // had already moved its playing mark to another.
        // A new recording replaces the one playing instead of being dropped:
        // the old behaviour left the audio on one recording while the screen
        // had already moved its playing mark to another.
        // The previous recording is paused, not discarded: a pooled player is
        // kept prepared for the next tap. Only a fallback player is released.
        try {
            player?.setOnCompletionListener(null)
            player?.pause()
        } catch (_: Throwable) {
        }
        if (!usingPool) releasePlayer()
        player = null
        startForeground(NOTIFICATION_ID, notification(index))
        play(index)
        return START_NOT_STICKY
    }

    /** The tap path. Two calls when the player is already prepared, which is
     *  the normal case because the screen prepares on open. */
    private fun play(index: Int) {
        requestFocus()
        val pooled = pool[index]
        if (pooled != null && ready.contains(index)) {
            player = pooled
            usingPool = true
            pooled.setOnCompletionListener { finish() }
            pooled.seekTo(0)
            pooled.start()
            isPlaying = true
            holdWake()
            return
        }
        // Nothing prepared - the real adhan firing at prayer time, or a preview
        // asked for before the screen finished preparing. Prepare once, now.
        prepare(this, index)
        val t = Runnable { finish() }
        timeout = t
        handler.postDelayed(t, PREPARE_TIMEOUT_MS)
        handler.postDelayed(object : Runnable {
            override fun run() {
                if (timeout == null) return // already gave up and shut down
                if (!isPlaying && ready.contains(index)) {
                    val p = pool[index] ?: return
                    timeout?.let { handler.removeCallbacks(it) }
                    timeout = null
                    player = p
                    p.setOnCompletionListener { finish() }
                    p.seekTo(0)
                    p.start()
                    isPlaying = true
                    holdWake()
                } else if (!isPlaying) {
                    handler.postDelayed(this, 60)
                }
            }
        }, 60)
    }

    private fun requestFocus() {
        amp = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val a = attrs()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            if (focus == null) {
                focus = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                    .setAudioAttributes(a)
                    .setOnAudioFocusChangeListener { change ->
                        // The adhan is four minutes long and a phone in a
                        // pocket gets a notification, a message tone or another
                        // app's prompt inside it. This used to call finish() on
                        // anything at or below LOSS_TRANSIENT - which is every
                        // loss there is, including CAN_DUCK - so one notification
                        // tone ended the adhan halfway. That is the report from
                        // three people on 27 December: it starts on time and
                        // stops in the middle.
                        //
                        // A transient loss now pauses and remembers to resume;
                        // a duck request is left alone (the system lowers the
                        // volume, the recording goes on); only a real loss - the
                        // user started something else and meant it - ends it.
                        when (change) {
                            // A call is not a notification tone: the sound stops
                            // for good and a short vibration takes its place,
                            // because playing into a call is a sound in the
                            // other person's ear (owner, 31 December). Any
                            // other loss ends the recording as it did.
                            AudioManager.AUDIOFOCUS_LOSS -> {
                                if (inCall(this@AdhanService)) {
                                    stopForCall()
                                } else {
                                    finish()
                                }
                            }
                            AudioManager.AUDIOFOCUS_LOSS_TRANSIENT -> {
                                if (inCall(this@AdhanService)) {
                                    // Not paused-and-resumed: a call that ends
                                    // must not restart the adhan into the room.
                                    stopForCall()
                                } else {
                                    try {
                                        if (player?.isPlaying == true) {
                                            pausedForFocus = true
                                            player?.pause()
                                        }
                                    } catch (_: Throwable) {
                                    }
                                }
                            }
                            AudioManager.AUDIOFOCUS_GAIN -> {
                                if (pausedForFocus) {
                                    pausedForFocus = false
                                    try {
                                        player?.start()
                                    } catch (_: Throwable) {
                                    }
                                }
                            }
                        }
                    }
                    .build()
            }
            amp?.requestAudioFocus(focus!!)
        }
    }

    private fun notification(index: Int): Notification {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            nm.getNotificationChannel(CHANNEL) == null
        ) {
            val ch = NotificationChannel(
                CHANNEL, "الأذان", NotificationManager.IMPORTANCE_LOW
            )
            // The sound is the service's, not the channel's: a channel sound
            // is the system's playback and cannot carry a full adhan.
            ch.setSound(null, null)
            ch.enableVibration(false)
            nm.createNotificationChannel(ch)
        }
        var flags = PendingIntent.FLAG_UPDATE_CURRENT
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            flags = flags or PendingIntent.FLAG_IMMUTABLE
        }
        val stop = PendingIntent.getService(
            this, NOTIFICATION_ID,
            Intent(this, AdhanService::class.java).setAction(ACTION_STOP), flags
        )
        return NotificationCompat.Builder(this, CHANNEL)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle("الأذان")
            .setContentText("اضغط للإيقاف")
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .addAction(0, "إيقاف", stop)
            .build()
    }

    /** The reminder's sound, once, from the bundled recording. */
    private fun playSalawat() {
        requestFocus()
        try {
            val id = resources.getIdentifier("salawat", "raw", packageName)
            if (id == 0) {
                finish()
                return
            }
            releasePlayer()
            val mp = MediaPlayer()
            mp.setAudioAttributes(attrs())
            resources.openRawResourceFd(id).use { afd ->
                mp.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
            }
            mp.setOnCompletionListener { finish() }
            mp.prepare()
            mp.start()
            player = mp
            usingPool = false
            isPlaying = true
            holdWake()
        } catch (_: Throwable) {
            finish()
        }
    }

    private fun salawatNotification(id: Int, title: String, body: String): Notification {
        var flags = PendingIntent.FLAG_UPDATE_CURRENT
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            flags = flags or PendingIntent.FLAG_IMMUTABLE
        }
        val stop = PendingIntent.getService(
            this, id,
            Intent(this, AdhanService::class.java).setAction(ACTION_STOP), flags
        )
        return NotificationCompat.Builder(this, PrayerAlarms.CH_SALAWAT)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .addAction(0, "إيقاف", stop)
            .build()
    }

    override fun onDestroy() {
        dropWake()
        // A pooled player belongs to the pool, not to this service instance:
        // pause it and leave it prepared. The fallback player, prepared here,
        // is ours to release.
        if (!usingPool) {
            releasePlayer()
        } else {
            try {
                player?.pause()
            } catch (_: Throwable) {
            }
            isPlaying = false
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            focus?.let { amp?.abandonAudioFocusRequest(it) }
        }
        focus = null
        super.onDestroy()
    }

    /**
     * The task was swiped out of the recents while a recording was playing.
     *
     * onTaskRemoved only arrives at a service that is alive at that moment, and
     * this playback service is the only one of this app that can be. The rest of
     * the time the activity's saved state carries the same news - see
     * TaskRemoval - so this is the extra ear, not the only one.
     */
    override fun onTaskRemoved(rootIntent: Intent?) {
        TaskRemoval.mark(this)
        super.onTaskRemoved(rootIntent)
    }
}
