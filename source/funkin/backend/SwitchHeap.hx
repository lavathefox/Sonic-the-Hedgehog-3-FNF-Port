package backend;

#if SWITCH_BUILD
import backend.nx.SwitchRuntime;
#end

#if SWITCH_BUILD
@:keep
@:cppFileCode('
extern "C" {
	typedef unsigned int NxResult;
	extern char* fake_heap_start;
	extern char* fake_heap_end;
	bool envHasHeapOverride(void);
	void* envGetHeapOverrideAddr(void);
	unsigned long long envGetHeapOverrideSize(void);
	NxResult svcSetHeapSize(void** out_addr, unsigned long long size);

	static const unsigned long long SONIC3_HEAP_STEPS[] = { 0x40000000ULL, 0x30000000ULL, 0x20000000ULL, 0x10000000ULL, 0x08000000ULL };

	static char g_sonic3_static_heap[0x2000000] __attribute__((aligned(0x1000)));

	static unsigned long long g_sonic3_heap_size = 0;

	void __libnx_initheap(void)
	{
		void* addr = 0;
		unsigned long long size = 0;

		if (envHasHeapOverride())
		{
			addr = envGetHeapOverrideAddr();
			size = envGetHeapOverrideSize();
		}
		else
		{
			for (unsigned int i = 0; i < sizeof(SONIC3_HEAP_STEPS) / sizeof(SONIC3_HEAP_STEPS[0]); i++)
			{
				void* tryAddr = 0;
				if (svcSetHeapSize(&tryAddr, SONIC3_HEAP_STEPS[i]) == 0 && tryAddr != 0)
				{
					addr = tryAddr;
					size = SONIC3_HEAP_STEPS[i];
					break;
				}
			}
		}

		if (addr == 0 || size == 0)
		{
			addr = (void*)g_sonic3_static_heap;
			size = sizeof(g_sonic3_static_heap);
		}

		fake_heap_start = (char*)addr;
		fake_heap_end = (char*)addr + size;
		g_sonic3_heap_size = size;
	}
}
')
#end
class SwitchHeap
{
	static var started:Bool = false;

	public static function init():Void
	{
		#if SWITCH_BUILD
		if (started)
			return;
		started = true;
		SwitchRuntime.init();
		#end
	}

	public static function getHeapBytes():Float
	{
		#if SWITCH_BUILD
		return untyped __cpp__('(double)g_sonic3_heap_size');
		#else
		return 0;
		#end
	}
}
