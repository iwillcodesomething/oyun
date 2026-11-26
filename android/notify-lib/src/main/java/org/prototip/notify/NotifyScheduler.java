package org.prototip.notify;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;

/**
 * Yerel bildirim zamanlayıcı. GDScript'ten JavaClassWrapper ile çağrılır:
 *   NotifyScheduler.schedule(context, id, atMillis, title, body)
 *   NotifyScheduler.cancel(context, id)
 * Kesin olmayan alarm kullanılır (setAndAllowWhileIdle): SCHEDULE_EXACT_ALARM izni gerekmez,
 * bildirim birkaç dakika gecikebilir. Hatırlatma için yeterlidir.
 */
public final class NotifyScheduler {
    static final String EXTRA_ID = "org.prototip.notify.ID";
    static final String EXTRA_TITLE = "org.prototip.notify.TITLE";
    static final String EXTRA_BODY = "org.prototip.notify.BODY";

    private NotifyScheduler() {}

    private static PendingIntent pending(Context ctx, int id, String title, String body) {
        Intent i = new Intent(ctx, NotifyReceiver.class);
        i.putExtra(EXTRA_ID, id);
        i.putExtra(EXTRA_TITLE, title);
        i.putExtra(EXTRA_BODY, body);
        return PendingIntent.getBroadcast(ctx, id, i,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    public static boolean schedule(Context ctx, int id, long atMillis, String title, String body) {
        AlarmManager am = (AlarmManager) ctx.getSystemService(Context.ALARM_SERVICE);
        if (am == null) return false;
        am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, atMillis, pending(ctx, id, title, body));
        return true;
    }

    public static void cancel(Context ctx, int id) {
        AlarmManager am = (AlarmManager) ctx.getSystemService(Context.ALARM_SERVICE);
        if (am != null) am.cancel(pending(ctx, id, "", ""));
    }

    /** Hemen gösterir (test ve izin doğrulaması için). */
    public static void showNow(Context ctx, int id, String title, String body) {
        NotifyReceiver.post(ctx, id, title, body);
    }
}
