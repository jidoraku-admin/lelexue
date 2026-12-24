package com.jidoraku.lelexue.shared;

import android.Manifest;
import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.speech.RecognitionListener;
import android.speech.RecognizerIntent;
import android.speech.SpeechRecognizer;

import androidx.annotation.NonNull;

import java.util.ArrayList;

import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.embedding.engine.plugins.activity.ActivityAware;
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.PluginRegistry;

/**
 * 跟读识别 Android 端（S-70-a），约定见 docs/architecture/shared/read-along-channel.md。
 * 只使用设备端识别器（createOnDeviceSpeechRecognizer，Android 13+）；
 * 设备不支持时 isOnDevice 回 false，Dart 侧不启用评分，绝不回退云端识别。
 * 音频只在系统识别器内存中处理，本类不录制、不落盘、不上传。
 */
public class ReadAlongPlugin implements FlutterPlugin, ActivityAware,
        MethodChannel.MethodCallHandler, PluginRegistry.RequestPermissionsResultListener {
    private static final String CHANNEL = "lelexue/read_along";
    private static final int REQ_AUDIO = 7011;

    private MethodChannel channel;
    private Context context;
    private Activity activity;
    private ActivityPluginBinding binding;
    private MethodChannel.Result pendingResult;
    private int pendingTimeoutMs;
    private SpeechRecognizer recognizer;

    @Override
    public void onAttachedToEngine(@NonNull FlutterPluginBinding b) {
        context = b.getApplicationContext();
        channel = new MethodChannel(b.getBinaryMessenger(), CHANNEL);
        channel.setMethodCallHandler(this);
    }

    @Override
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding b) {
        channel.setMethodCallHandler(null);
        destroyRecognizer();
    }

    @Override
    public void onAttachedToActivity(@NonNull ActivityPluginBinding b) {
        activity = b.getActivity();
        binding = b;
        b.addRequestPermissionsResultListener(this);
    }

    @Override
    public void onDetachedFromActivityForConfigChanges() {
        onDetachedFromActivity();
    }

    @Override
    public void onReattachedToActivityForConfigChanges(@NonNull ActivityPluginBinding b) {
        onAttachedToActivity(b);
    }

    @Override
    public void onDetachedFromActivity() {
        if (binding != null) binding.removeRequestPermissionsResultListener(this);
        binding = null;
        activity = null;
    }

    private boolean onDeviceAvailable() {
        return Build.VERSION.SDK_INT >= 33
                && SpeechRecognizer.isOnDeviceRecognitionAvailable(context);
    }

    @Override
    public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        switch (call.method) {
            case "isOnDevice":
            case "isOfflineReady":
                result.success(onDeviceAvailable());
                break;
            case "listenOnce":
                Integer t = call.argument("timeoutMs");
                startListen(t == null ? 8000 : t, result);
                break;
            default:
                result.notImplemented();
        }
    }

    private void startListen(int timeoutMs, MethodChannel.Result result) {
        if (!onDeviceAvailable() || activity == null || pendingResult != null) {
            result.success("");
            return;
        }
        if (activity.checkSelfPermission(Manifest.permission.RECORD_AUDIO)
                != PackageManager.PERMISSION_GRANTED) {
            pendingResult = result;
            pendingTimeoutMs = timeoutMs;
            activity.requestPermissions(new String[] {Manifest.permission.RECORD_AUDIO}, REQ_AUDIO);
            return;
        }
        listen(timeoutMs, result);
    }

    @Override
    public boolean onRequestPermissionsResult(int code, @NonNull String[] p, @NonNull int[] r) {
        if (code != REQ_AUDIO) return false;
        MethodChannel.Result res = pendingResult;
        pendingResult = null;
        if (res == null) return true;
        if (r.length > 0 && r[0] == PackageManager.PERMISSION_GRANTED) {
            listen(pendingTimeoutMs, res);
        } else {
            res.success("");
        }
        return true;
    }

    private void listen(int timeoutMs, final MethodChannel.Result result) {
        destroyRecognizer();
        if (Build.VERSION.SDK_INT < 33) {
            result.success("");
            return;
        }
        recognizer = SpeechRecognizer.createOnDeviceSpeechRecognizer(context);
        final boolean[] done = new boolean[] {false};
        recognizer.setRecognitionListener(new RecognitionListener() {
            private void finish(String text) {
                if (done[0]) return;
                done[0] = true;
                destroyRecognizer();
                result.success(text);
            }

            @Override public void onResults(Bundle results) {
                ArrayList<String> list =
                        results.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION);
                finish(list == null || list.isEmpty() ? "" : list.get(0));
            }

            @Override public void onError(int error) { finish(""); }
            @Override public void onReadyForSpeech(Bundle params) {}
            @Override public void onBeginningOfSpeech() {}
            @Override public void onRmsChanged(float rmsdB) {}
            @Override public void onBufferReceived(byte[] buffer) {}
            @Override public void onEndOfSpeech() {}
            @Override public void onPartialResults(Bundle partialResults) {}
            @Override public void onEvent(int eventType, Bundle params) {}
        });
        Intent intent = new Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH);
        intent.putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                RecognizerIntent.LANGUAGE_MODEL_FREE_FORM);
        intent.putExtra(RecognizerIntent.EXTRA_LANGUAGE, "en-US");
        intent.putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true);
        intent.putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1);
        recognizer.startListening(intent);
        new Handler(context.getMainLooper()).postDelayed(new Runnable() {
            @Override public void run() {
                if (!done[0]) {
                    done[0] = true;
                    destroyRecognizer();
                    result.success("");
                }
            }
        }, timeoutMs);
    }

    private void destroyRecognizer() {
        if (recognizer != null) {
            recognizer.destroy();
            recognizer = null;
        }
    }
}
