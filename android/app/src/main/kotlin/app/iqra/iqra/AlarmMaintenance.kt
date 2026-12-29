package app.iqra.iqra

import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context

/**
 * Keeps the alarm window rolling without anyone opening the app.
 *
 * The app stores thirty days of schedule but only arms the next seven (see
 * `PrayerAlarms.WINDOW_MS`), because the platform caps how many alarms one app
 * may hold and the reminder was being refused for being last in a queue of 660.
 * That window has to move on its own: a person who does not open the app for a
 * fortnight must still get the adhan.
 *
 * A JobScheduler job rather than a WorkManager dependency: the platform already
 * owns this, it is persisted across reboots, and nothing new has to be built
 * into the APK for it. Every run re-arms the window from what is stored, which
 * is idempotent - it cancels the stored ids first - so a job run landing on top
 * of a foreground reschedule cannot double-register anything.
 */
class AlarmMaintenance : JobService() {
    override fun onStartJob(params: JobParameters?): Boolean {
        try {
            PrayerAlarms.rearmFromNow(this)
        } catch (_: Throwable) {
        }
        jobFinished(params, false)
        return false
    }

    override fun onStopJob(params: JobParameters?): Boolean = true

    companion object {
        private const val JOB_ID = 4711
        private const val INTERVAL_MS = 2L * 24L * 60L * 60L * 1000L

        /** Every two days, persisted across reboots, no network needed. */
        fun schedule(ctx: Context) {
            try {
                val js = ctx.getSystemService(Context.JOB_SCHEDULER_SERVICE) as JobScheduler
                if (js.getPendingJob(JOB_ID) != null) return
                val info = JobInfo.Builder(
                    JOB_ID,
                    ComponentName(ctx, AlarmMaintenance::class.java),
                )
                    .setPeriodic(INTERVAL_MS)
                    .setPersisted(true)
                    .setRequiresDeviceIdle(false)
                    .setRequiresCharging(false)
                    .build()
                js.schedule(info)
            } catch (_: Throwable) {
            }
        }
    }
}
