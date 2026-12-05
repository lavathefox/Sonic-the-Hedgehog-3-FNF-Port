package debug.tools;

import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;

class OverlayOrder
{
	public static function isOnTop(object:DisplayObject):Bool
	{
		final holder:Null<DisplayObjectContainer> = object.parent;

		return holder != null && holder.getChildIndex(object) == holder.numChildren - 1;
	}

	public static function raise(object:DisplayObject):Bool
	{
		final holder:Null<DisplayObjectContainer> = object.parent;

		if (holder == null || isOnTop(object))
			return false;

		holder.setChildIndex(object, holder.numChildren - 1);

		return true;
	}
}
