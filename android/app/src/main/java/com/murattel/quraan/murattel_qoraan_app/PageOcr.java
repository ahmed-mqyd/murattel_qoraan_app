package com.murattel.quraan.murattel_qoraan_app;

import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Matrix;
import android.media.ExifInterface;
import android.os.Handler;
import android.os.Looper;

import com.googlecode.tesseract.android.TessBaseAPI;

import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

import io.flutter.plugin.common.MethodChannel;

/** يقرأ نص صورة صفحة على الجهاز (Tesseract) لمعرفة رقمها فقط. */
final class PageOcr {
    private static final ExecutorService WORKER = Executors.newSingleThreadExecutor();

    static void recognize(Context context, String path, MethodChannel.Result result) {
        Context app = context.getApplicationContext();
        Handler main = new Handler(Looper.getMainLooper());
        WORKER.execute(() -> {
            TessBaseAPI tess = new TessBaseAPI();
            try {
                if (!tess.init(prepareData(app), "ara")) {
                    throw new IOException("init failed");
                }
                tess.setPageSegMode(TessBaseAPI.PageSegMode.PSM_SINGLE_BLOCK);
                Bitmap image = load(path);
                tess.setImage(image);
                String text = tess.getUTF8Text();
                image.recycle();
                main.post(() -> result.success(text));
            } catch (Throwable e) {
                main.post(() -> result.error("ocr", e.getMessage(), null));
            } finally {
                tess.recycle();
            }
        });
    }

    /** ينسخ بيانات اللغة من أصول التطبيق مرة واحدة، ويعيد المجلد الأب. */
    private static String prepareData(Context context) throws IOException {
        File dir = new File(context.getFilesDir(), "tessdata");
        File data = new File(dir, "ara.traineddata");
        if (!data.exists()) {
            if (!dir.exists() && !dir.mkdirs()) throw new IOException("mkdirs failed");
            File part = new File(dir, "ara.part");
            try (InputStream in = context.getAssets().open("tessdata/ara.traineddata");
                 OutputStream out = new FileOutputStream(part)) {
                byte[] buffer = new byte[65536];
                for (int n; (n = in.read(buffer)) > 0; ) out.write(buffer, 0, n);
            }
            if (!part.renameTo(data)) throw new IOException("rename failed");
        }
        return context.getFilesDir().getAbsolutePath();
    }

    private static Bitmap load(String path) throws IOException {
        Bitmap image = BitmapFactory.decodeFile(path);
        if (image == null) throw new IOException("unreadable image");
        int orientation = new ExifInterface(path).getAttributeInt(
                ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL);
        int degrees = orientation == ExifInterface.ORIENTATION_ROTATE_90 ? 90
                : orientation == ExifInterface.ORIENTATION_ROTATE_180 ? 180
                : orientation == ExifInterface.ORIENTATION_ROTATE_270 ? 270 : 0;
        if (degrees == 0) return image;
        Matrix matrix = new Matrix();
        matrix.postRotate(degrees);
        return Bitmap.createBitmap(
                image, 0, 0, image.getWidth(), image.getHeight(), matrix, true);
    }
}
