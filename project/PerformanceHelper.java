package me.funkin.sonic3;

import android.app.Activity;
import android.app.ActivityManager;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.os.BatteryManager;
import android.os.Build;
import android.os.Debug;
import android.os.PowerManager;
import android.view.Display;
import android.view.Window;

import org.haxe.extension.Extension;

public class PerformanceHelper
{
	private static final String TAG = "PerformanceHelper";

	public static String getStats()
	{
		Activity activity = Extension.mainActivity;

		int battery = -1;
		int charging = 0;
		float temperature = -1000f;
		int thermal = -1;
		float headroom = -1f;
		int powerSave = 0;
		long available = -1;
		long total = -1;
		int lowMemory = 0;
		long nativeHeap = -1;
		float refresh = 0f;
		int cores = Runtime.getRuntime().availableProcessors();

		if (activity != null)
		{
			try
			{
				Intent intent = activity.registerReceiver(null, new IntentFilter(Intent.ACTION_BATTERY_CHANGED));

				if (intent != null)
				{
					int level = intent.getIntExtra(BatteryManager.EXTRA_LEVEL, -1);
					int scale = intent.getIntExtra(BatteryManager.EXTRA_SCALE, -1);
					int status = intent.getIntExtra(BatteryManager.EXTRA_STATUS, -1);
					int tenths = intent.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, Integer.MIN_VALUE);

					if (level >= 0 && scale > 0)
						battery = Math.round(level * 100f / scale);

					charging = (status == BatteryManager.BATTERY_STATUS_CHARGING || status == BatteryManager.BATTERY_STATUS_FULL) ? 1 : 0;

					if (tenths != Integer.MIN_VALUE)
						temperature = tenths / 10f;
				}
			}
			catch (Throwable t)
			{
				android.util.Log.w(TAG, "battery", t);
			}

			try
			{
				PowerManager power = (PowerManager) activity.getSystemService(Context.POWER_SERVICE);

				if (power != null)
				{
					powerSave = power.isPowerSaveMode() ? 1 : 0;

					if (Build.VERSION.SDK_INT >= 29)
						thermal = power.getCurrentThermalStatus();

					if (Build.VERSION.SDK_INT >= 30)
					{
						float value = power.getThermalHeadroom(0);

						if (!Float.isNaN(value) && !Float.isInfinite(value) && value >= 0)
							headroom = value;
					}
				}
			}
			catch (Throwable t)
			{
				android.util.Log.w(TAG, "power", t);
			}

			try
			{
				ActivityManager manager = (ActivityManager) activity.getSystemService(Context.ACTIVITY_SERVICE);

				if (manager != null)
				{
					ActivityManager.MemoryInfo info = new ActivityManager.MemoryInfo();
					manager.getMemoryInfo(info);

					available = info.availMem;
					lowMemory = info.lowMemory ? 1 : 0;

					if (Build.VERSION.SDK_INT >= 16)
						total = info.totalMem;
				}
			}
			catch (Throwable t)
			{
				android.util.Log.w(TAG, "memory", t);
			}

			refresh = readRefreshRate(activity);
		}

		try
		{
			nativeHeap = Debug.getNativeHeapAllocatedSize();
		}
		catch (Throwable t)
		{
			android.util.Log.w(TAG, "native heap", t);
		}

		return battery + "," + charging + "," + temperature + "," + thermal + "," + headroom + "," + powerSave + ","
			+ available + "," + total + "," + lowMemory + "," + nativeHeap + "," + refresh + "," + cores;
	}

	public static void setSustainedPerformance(final boolean enabled)
	{
		final Activity activity = Extension.mainActivity;

		if (activity == null || Build.VERSION.SDK_INT < 24)
			return;

		activity.runOnUiThread(new Runnable()
		{
			@Override
			public void run()
			{
				try
				{
					PowerManager power = (PowerManager) activity.getSystemService(Context.POWER_SERVICE);

					if (power != null && power.isSustainedPerformanceModeSupported())
					{
						Window window = activity.getWindow();
						window.setSustainedPerformanceMode(enabled);
					}
				}
				catch (Throwable t)
				{
					android.util.Log.w(TAG, "sustained performance", t);
				}
			}
		});
	}

	@SuppressWarnings("deprecation")
	private static float readRefreshRate(Activity activity)
	{
		try
		{
			Display display = null;

			if (Build.VERSION.SDK_INT >= 30)
				display = activity.getDisplay();

			if (display == null)
				display = activity.getWindowManager().getDefaultDisplay();

			return display != null ? display.getRefreshRate() : 0f;
		}
		catch (Throwable t)
		{
			android.util.Log.w(TAG, "refresh rate", t);
			return 0f;
		}
	}
}
