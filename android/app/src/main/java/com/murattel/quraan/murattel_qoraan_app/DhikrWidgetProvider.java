package com.murattel.quraan.murattel_qoraan_app;

import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.net.Uri;
import android.widget.RemoteViews;

/** ويدجت «رفيق الذكر»: ذكر واحد، وزر للتالي، والضغط على النص يفتح التطبيق. */
public class DhikrWidgetProvider extends AppWidgetProvider {
    private static final String NEXT = "com.murattel.quraan.murattel_qoraan_app.NEXT_DHIKR";

    @Override
    public void onUpdate(Context context, AppWidgetManager manager, int[] ids) {
        String[] adhkar = context.getResources().getStringArray(R.array.widget_adhkar);
        int index = prefs(context).getInt("index", 0) % adhkar.length;

        RemoteViews views = new RemoteViews(context.getPackageName(), R.layout.dhikr_widget);
        views.setTextViewText(R.id.widget_text, adhkar[index]);

        Intent open = new Intent(
                Intent.ACTION_VIEW, Uri.parse("murattel:///dhikr-companion"),
                context, MainActivity.class);
        views.setOnClickPendingIntent(R.id.widget_text,
                PendingIntent.getActivity(context, 0, open, PendingIntent.FLAG_IMMUTABLE));

        Intent next = new Intent(context, DhikrWidgetProvider.class).setAction(NEXT);
        views.setOnClickPendingIntent(R.id.widget_next,
                PendingIntent.getBroadcast(context, 0, next, PendingIntent.FLAG_IMMUTABLE));

        manager.updateAppWidget(ids, views);
    }

    @Override
    public void onReceive(Context context, Intent intent) {
        super.onReceive(context, intent);
        if (!NEXT.equals(intent.getAction())) return;
        prefs(context).edit().putInt("index", prefs(context).getInt("index", 0) + 1).apply();
        AppWidgetManager manager = AppWidgetManager.getInstance(context);
        onUpdate(context, manager, manager.getAppWidgetIds(
                new ComponentName(context, DhikrWidgetProvider.class)));
    }

    private static SharedPreferences prefs(Context context) {
        return context.getSharedPreferences("dhikr_widget", Context.MODE_PRIVATE);
    }
}
