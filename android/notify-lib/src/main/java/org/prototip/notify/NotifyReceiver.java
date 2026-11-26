package org.prototip.notify;

import android.Manifest;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.os.Build;

/** Zamanı gelen alarmı bildirime dönüştürür. Bildirime dokununca oyun açılır. */
public class NotifyReceiver extends BroadcastReceiver {
    static final String CHANNEL_ID = "hatirlatma";

    @Override
    public void onReceive(Context ctx, Intent intent) {
        post(ctx,
                intent.getIntExtra(NotifyScheduler.EXTRA_ID, 1),
                intent.getStringExtra(NotifyScheduler.EXTRA_TITLE),
                intent.getStringExtra(NotifyScheduler.EXTRA_BODY));
    }

    static void post(Context ctx, int id, String title, String body) {
        if (Build.VERSION.SDK_INT >= 33
                && ctx.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
            return; // İzin yok: sessizce vazgeç.
        }
        NotificationManager nm = (NotificationManager) ctx.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm == null) return;
        Notification.Builder b;
        if (Build.VERSION.SDK_INT >= 26) {
            nm.createNotificationChannel(new NotificationChannel(CHANNEL_ID, "Hatırlatmalar",
                    NotificationManager.IMPORTANCE_DEFAULT));
            b = new Notification.Builder(ctx, CHANNEL_ID);
        } else {
            b = new Notification.Builder(ctx);
        }
        Intent launch = ctx.getPackageManager().getLaunchIntentForPackage(ctx.getPackageName());
        if (launch != null) {
            b.setContentIntent(PendingIntent.getActivity(ctx, id, launch,
                    PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE));
        }
        b.setSmallIcon(ctx.getApplicationInfo().icon)
                .setContentTitle(title)
                .setContentText(body)
                .setAutoCancel(true);
        nm.notify(id, b.build());
    }
}
