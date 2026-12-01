package debug;

#if (windows && cpp)
import util.SystemUtil;
#end

#if ((ios || mac) && cpp)
@:cppInclude('mach/mach.h')
@:cppFileCode('
static double debug_phys_footprint()
{
	task_vm_info_data_t info;
	mach_msg_type_number_t count = TASK_VM_INFO_COUNT;
	kern_return_t result = task_info(mach_task_self(), TASK_VM_INFO, (task_info_t)&info, &count);
	return result == KERN_SUCCESS ? (double)info.phys_footprint : 0.0;
}
')
#end
class ProcessMemory
{
	public static function resident():Float
	{
		#if ((android || linux) && sys)
		return readProcStatus('VmRSS:');
		#elseif ((ios || mac) && cpp)
		return untyped __cpp__('debug_phys_footprint()');
		#elseif (windows && cpp)
		return SystemUtil.getMemoryUsageBytes();
		#elseif html5
		return readBrowserHeap('usedJSHeapSize');
		#else
		return 0;
		#end
	}

	public static function peakResident():Float
	{
		#if ((android || linux) && sys)
		return readProcStatus('VmHWM:');
		#else
		return 0;
		#end
	}

	public static function virtualSize():Float
	{
		#if ((android || linux) && sys)
		return readProcStatus('VmSize:');
		#elseif html5
		return readBrowserHeap('totalJSHeapSize');
		#else
		return 0;
		#end
	}

	public static function isSupported():Bool
	{
		#if ((android || linux) && sys)
		return true;
		#elseif ((ios || mac) && cpp)
		return true;
		#elseif (windows && cpp)
		return true;
		#elseif html5
		return readBrowserHeap('usedJSHeapSize') > 0;
		#else
		return false;
		#end
	}

	#if ((android || linux) && sys)

	static function readProcStatus(key:String):Float
	{
		var input:sys.io.FileInput = null;

		try
		{
			input = sys.io.File.read('/proc/self/status', false);

			while (true)
			{
				var line:String = input.readLine();

				if (StringTools.startsWith(line, key))
				{
					input.close();

					var digits:String = StringTools.trim(line.substr(key.length));
					var space:Int = digits.indexOf(' ');

					if (space > 0)
						digits = digits.substr(0, space);

					var kilobytes:Null<Float> = Std.parseFloat(digits);

					return kilobytes == null || Math.isNaN(kilobytes) ? 0 : kilobytes * 1024;
				}
			}
		}
		catch (e:Dynamic)
		{
		}

		try
		{
			if (input != null)
				input.close();
		}
		catch (e:Dynamic) {}

		return 0;
	}
	#end

	#if html5
	static function readBrowserHeap(field:String):Float
	{
		try
		{
			var memory:Dynamic = Reflect.field(js.Browser.window.performance, 'memory');

			if (memory == null)
				return 0;

			var value:Dynamic = Reflect.field(memory, field);

			return value == null ? 0 : cast(value, Float);
		}
		catch (e:Dynamic) {}

		return 0;
	}
	#end
}
