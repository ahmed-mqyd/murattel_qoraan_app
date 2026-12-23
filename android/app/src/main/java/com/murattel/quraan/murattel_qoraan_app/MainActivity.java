package com.murattel.quraan.murattel_qoraan_app;

import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;

import androidx.annotation.NonNull;

import com.ryanheise.audioservice.AudioServiceFragmentActivity;

import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

/** يسلّم روابط murattel:/// (الاختصارات والويدجت والفقاعة) إلى Dart. */
public class MainActivity extends AudioServiceFragmentActivity {
    private String pendingLink;
    private MethodChannel links;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        // لا يُعاد الرابط عند إعادة إنشاء الشاشة أو فتحها من قائمة التطبيقات الأخيرة
        if (savedInstanceState == null
                && (getIntent().getFlags() & Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY) == 0) {
            remember(getIntent());
        }
    }

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        links = new MethodChannel(
                flutterEngine.getDartExecutor().getBinaryMessenger(), "murattel/links");
        new MethodChannel(
                flutterEngine.getDartExecutor().getBinaryMessenger(), "murattel/ocr")
                .setMethodCallHandler((call, result) -> {
                    String path = call.argument("path");
                    if (call.method.equals("recognize") && path != null) {
                        PageOcr.recognize(this, path, result);
                    } else {
                        result.notImplemented();
                    }
                });
        links.setMethodCallHandler((call, result) -> {
            if (call.method.equals("take")) {
                result.success(pendingLink);
                pendingLink = null;
            } else {
                result.notImplemented();
            }
        });
    }

    @Override
    protected void onNewIntent(@NonNull Intent intent) {
        super.onNewIntent(intent);
        if (remember(intent) && links != null) {
            links.invokeMethod("changed", null);
        }
    }

    private boolean remember(Intent intent) {
        Uri data = intent.getData();
        if (data == null || !"murattel".equals(data.getScheme())) return false;
        pendingLink = data.toString();
        return true;
    }
}
