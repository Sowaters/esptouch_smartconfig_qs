package dev.qs.esptouchsmartconfigqs.esptouch_smartconfig_qs;

import androidx.annotation.NonNull;

import android.Manifest;
import android.content.Context;
import android.content.pm.PackageManager;
import android.os.AsyncTask;
import android.os.Build;
import android.os.Bundle;
import android.util.Log;
import android.net.wifi.WifiInfo;
import android.net.wifi.WifiManager;
import android.location.LocationManager;

import androidx.core.content.ContextCompat;

import java.lang.ref.WeakReference;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.MethodChannel.MethodCallHandler;
import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.MethodChannel.Result;


import com.espressif.iot.esptouch.EsptouchTask;
import com.espressif.iot.esptouch.IEsptouchListener;
import com.espressif.iot.esptouch.IEsptouchResult;
import com.espressif.iot.esptouch.IEsptouchTask;
import com.espressif.iot.esptouch.task.__IEsptouchTask;
import com.espressif.iot.esptouch.EsptouchTask;
import com.espressif.iot.esptouch.IEsptouchResult;
import com.espressif.iot.esptouch.IEsptouchTask;
import com.espressif.iot.esptouch.util.ByteUtil;
import com.espressif.iot.esptouch.util.TouchNetUtil;

public class EsptouchAsyncTask extends AsyncTask<String, IEsptouchResult, List<IEsptouchResult>> {
private static final String TAG = "esptouch_smartconfig_qs";
    private final Object mLock = new Object();
    private Context context;
    private IEsptouchTask mEsptouchTask;
    MainThreadEventSink eventSink;
    EsptouchAsyncTask( Context context, MainThreadEventSink eventSink) {
    this.context = context;
    this.eventSink = eventSink;
    }

    void cancelEsptouch() {
        Log.d(TAG, "task cancel requested");
        cancel(true);
        if (mEsptouchTask != null) {
            mEsptouchTask.interrupt();
        }
    }

    @Override
    protected void onPreExecute() {
        Log.d(TAG, "task starting");
    }

    @Override
    protected List<IEsptouchResult> doInBackground(String... params) {
        int taskResultCount;
        synchronized (mLock) {
            boolean broadcast = false;
            String apSsid = params[0];
            String apBssid = params[1];
            String apPassword = params[2];
            String deviceCountData = params[3];
            String broadcastData = params[4];
            Log.d(TAG, String.format(
                    "task params: ssid=%s, bssid=%s, passwordLength=%d, deviceCount=%s, broadcast=%s",
                    apSsid, apBssid,
                    apPassword == null ? 0 : apPassword.length(),
                    deviceCountData, broadcastData));
            if (broadcastData.equals("YES")) broadcast = true;

            taskResultCount = deviceCountData.length() == 0 ? -1 : Integer.parseInt(deviceCountData);
            mEsptouchTask = new EsptouchTask(apSsid, apBssid, apPassword, context);
            mEsptouchTask.setPackageBroadcast(broadcast);
            IEsptouchListener listener = new IEsptouchListener() {
                @Override
                public void onEsptouchResultAdded(IEsptouchResult result) {
                    Log.d(TAG, "esptouch result added: " + result);
                    publishProgress(result);
                }
            };
            mEsptouchTask.setEsptouchListener(listener);
        }
        List<IEsptouchResult> results = mEsptouchTask.executeForResults(taskResultCount);
        Log.d(TAG, "executeForResults done, count=" + (results == null ? -1 : results.size()));
        return results;
    }
    @Override
    protected void onProgressUpdate(IEsptouchResult... values){
        IEsptouchResult result = values[0];
        Map<String, String> sink = new HashMap<>();
        sink.put("bssid", result.getBssid());
        sink.put("ip", result.getInetAddress().getHostAddress());
        Log.d(TAG, "notify flutter: bssid=" + sink.get("bssid") + ", ip=" + sink.get("ip"));
        eventSink.success(sink);
    }


    @Override
    protected void onPostExecute(List<IEsptouchResult> result) {
        Log.d(TAG, "onPostExecute: " + (result == null ? "null (no results)" : result.size() + " result(s)"));
        if (result != null) {
            Log.d(TAG, "end of event stream");
            eventSink.endOfStream();
            return;
        }
    }
}
