package save;

import haxe.Json;
import haxe.Timer;
import haxe.crypto.Sha256;
import haxe.io.Bytes;
import haxe.io.Path;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

class Save
{
    public static var directory(default, null):String = "";
    public static var currentSlot(default, null):Int = -1;
    public static var data(default, null):Dynamic = {};
    public static var dirty(default, null):Bool = false;
    public static var autoSaveInterval:Float = 30;
    public static var lastError(default, null):String = "";
    public static var recoveredFromBackup(default, null):Bool = false;
    public static var lastSavedAt(default, null):Float = 0;
    public static var maxFileBytes:Int = 8 * 1024 * 1024;
    public static var onSaved:Int->Void;
    public static var onLoaded:Int->Void;
    public static var onError:String->Void;

    static inline var VERSION:Int = 1;
    static inline var MAX_SLOT:Int = 9999;
    static inline var BACKUP:String = ".bak";
    static inline var TEMPORARY:String = ".tmp";
    static inline var CORRUPT:String = ".corrupt";

    static var elapsedSinceSave:Float = 0;
    static var saving:Bool = false;
    static var reportingError:Bool = false;

    public static function initialize(?folder:String):Bool
    {
        #if sys
        try
        {
            var custom = folder != null && StringTools.trim(folder).length > 0;
            if (!custom && ready() && ensureDirectory(directory)) return succeed();

            var target = Path.addTrailingSlash(custom ? folder : Path.join([Sys.getCwd(), "saves"]));
            if (!ensureDirectory(target)) return fail("Could not create save directory: " + target);

            if (ready() && target != directory)
            {
                if (currentSlot >= 0 && !flush()) return false;
                closeSlot();
            }
            directory = target;
            return succeed();
        }
        catch (error:Dynamic)
        {
            return fail(Std.string(error));
        }
        #else
        return fail("File saves require a sys target");
        #end
    }

    public static function load(slot:Int = 0):Bool
    {
        if (!checkSlot(slot)) return false;
        #if sys
        var value = readFile(slotPath(slot));
        var recovered = false;
        if (value == null)
        {
            value = readRecovery(slot);
            recovered = value != null;
        }
        if (value == null && slotExists(slot)) return fail("No valid save or backup for slot " + slot);

        data = value == null ? {} : value;
        currentSlot = slot;
        recoveredFromBackup = recovered;
        dirty = recovered;
        elapsedSinceSave = 0;
        lastError = "";
        notify(onLoaded, slot);
        return true;
        #else
        return false;
        #end
    }

    public static function save():Bool
    {
        if (!ready()) return fail("Save system is not initialized");
        if (!validSlot(currentSlot)) return fail("No active save slot");
        if (!writeSlot(currentSlot, data)) return false;
        markSaved();
        notify(onSaved, currentSlot);
        return true;
    }

    public static function set(key:String, value:Dynamic):Void
    {
        if (key == null || key.length == 0) return;
        if (data == null) data = {};
        if (Reflect.hasField(data, key) && samePrimitive(Reflect.field(data, key), value)) return;
        Reflect.setField(data, key, value);
        dirty = true;
    }

    public static function get(key:String, ?fallback:Dynamic):Dynamic
    {
        return has(key) ? Reflect.field(data, key) : fallback;
    }

    public static function has(key:String):Bool
    {
        return key != null && data != null && Reflect.hasField(data, key);
    }

    public static function remove(key:String):Bool
    {
        if (!has(key) || !Reflect.deleteField(data, key)) return false;
        dirty = true;
        return true;
    }

    public static function keys():Array<String>
    {
        return data == null ? [] : Reflect.fields(data);
    }

    public static function clear():Void
    {
        data = {};
        dirty = true;
    }

    public static function markDirty():Void
    {
        dirty = true;
    }

    public static function setInt(key:String, value:Int):Void set(key, value);
    public static function setFloat(key:String, value:Float):Void set(key, value);
    public static function setBool(key:String, value:Bool):Void set(key, value);
    public static function setString(key:String, value:String):Void set(key, value);

    public static function getInt(key:String, fallback:Int = 0):Int
    {
        var value = get(key);
        return Std.isOfType(value, Int) ? value : fallback;
    }

    public static function getFloat(key:String, fallback:Float = 0):Float
    {
        var value = get(key);
        return Std.isOfType(value, Float) || Std.isOfType(value, Int) ? value : fallback;
    }

    public static function getBool(key:String, fallback:Bool = false):Bool
    {
        var value = get(key);
        return Std.isOfType(value, Bool) ? value : fallback;
    }

    public static function getString(key:String, fallback:String = ""):String
    {
        var value = get(key);
        return Std.isOfType(value, String) ? value : fallback;
    }

    public static function update(elapsed:Float):Void
    {
        if (!dirty || currentSlot < 0 || autoSaveInterval <= 0 || elapsed <= 0 || Math.isNaN(elapsed)) return;
        elapsedSinceSave += elapsed;
        if (elapsedSinceSave >= autoSaveInterval)
        {
            elapsedSinceSave = 0;
            save();
        }
    }

    public static function flush():Bool
    {
        return !dirty || save();
    }

    public static function changeSlot(slot:Int, saveCurrent:Bool = true):Bool
    {
        if (!checkSlot(slot)) return false;
        if (saveCurrent && currentSlot >= 0 && !flush()) return false;
        return load(slot);
    }

    public static function deleteSlot(slot:Int):Bool
    {
        if (!checkSlot(slot)) return false;
        #if sys
        try
        {
            var path = slotPath(slot);
            for (suffix in [TEMPORARY, BACKUP, CORRUPT, ""])
                deleteIfExists(path + suffix);
            if (currentSlot == slot) closeSlot();
            return succeed();
        }
        catch (error:Dynamic)
        {
            return fail(Std.string(error));
        }
        #else
        return false;
        #end
    }

    public static function slotExists(slot:Int):Bool
    {
        #if sys
        if (!validSlot(slot) || !ready()) return false;
        var path = slotPath(slot);
        return FileSystem.exists(path) || FileSystem.exists(path + BACKUP) || FileSystem.exists(path + TEMPORARY);
        #else
        return false;
        #end
    }

    public static function slotIsValid(slot:Int):Bool
    {
        return validSlot(slot) && ready() && readSlot(slot) != null;
    }

    public static function listSlots(maxSlots:Int = 100):Array<Int>
    {
        var result:Array<Int> = [];
        #if sys
        if (maxSlots <= 0 || !ready()) return result;
        try
        {
            var pattern = ~/^slot_([0-9]{1,4})\.json(\.bak|\.tmp)?$/;
            for (file in FileSystem.readDirectory(directory))
            {
                if (!pattern.match(file)) continue;
                var slot = Std.parseInt(pattern.matched(1));
                if (slot < maxSlots && !result.contains(slot)) result.push(slot);
            }
            result.sort((a, b) -> a - b);
        }
        catch (error:Dynamic)
        {
            fail(Std.string(error));
        }
        #end
        return result;
    }

    public static function copySlot(source:Int, destination:Int, overwrite:Bool = false):Bool
    {
        if (!checkSlot(source) || !checkSlot(destination)) return false;
        if (source == destination) return fail("Source and destination slots are the same");
        if (!overwrite && slotExists(destination)) return fail("Destination slot already exists");
        var value = snapshot(source);
        return value == null ? fail("Source slot is invalid") : replaceSlot(destination, value);
    }

    public static function exportSlot(slot:Int, pretty:Bool = false):String
    {
        if (!checkSlot(slot)) return "";
        var value = snapshot(slot);
        return value == null ? "" : stringify(value, pretty);
    }

    public static function importSlot(slot:Int, json:String, overwrite:Bool = false):Bool
    {
        if (!checkSlot(slot)) return false;
        if (!overwrite && slotExists(slot)) return fail("Destination slot already exists");
        var value = parseImport(json);
        return value != null && replaceSlot(slot, value);
    }

    public static function exportJSON(pretty:Bool = true):String
    {
        return data == null ? "" : stringify(data, pretty);
    }

    public static function importJSON(json:String, merge:Bool = false):Bool
    {
        if (!validSlot(currentSlot)) return fail("No active save slot");
        var value = parseImport(json);
        if (value == null) return false;

        if (merge && data != null)
        {
            for (key in Reflect.fields(value))
                Reflect.setField(data, key, Reflect.field(value, key));
        }
        else
            data = value;

        dirty = true;
        return succeed();
    }

    public static function reset():Void
    {
        directory = "";
        lastError = "";
        closeSlot();
    }

    static function validSlot(slot:Int):Bool return slot >= 0 && slot <= MAX_SLOT;
    static function ready():Bool return directory != null && directory.length > 0;
    static function slotPath(slot:Int):String return Path.join([directory, "slot_" + slot + ".json"]);

    static function checkSlot(slot:Int):Bool
    {
        if (!validSlot(slot)) return fail("Invalid slot: " + slot);
        if (!ready()) return fail("Save system is not initialized");
        return true;
    }

    static function validData(value:Dynamic):Bool
    {
        return value != null && Reflect.isObject(value) && !Std.isOfType(value, Array) && !Std.isOfType(value, String);
    }

    static function samePrimitive(a:Dynamic, b:Dynamic):Bool
    {
        return switch (Type.typeof(b))
        {
            case TNull: a == null;
            case TBool: Std.isOfType(a, Bool) && a == b;
            case TInt, TFloat: (Std.isOfType(a, Int) || Std.isOfType(a, Float)) && a == b;
            case TClass(String): Std.isOfType(a, String) && a == b;
            default: false;
        }
    }

    static function closeSlot():Void
    {
        currentSlot = -1;
        data = {};
        dirty = false;
        recoveredFromBackup = false;
        elapsedSinceSave = 0;
    }

    static function markSaved():Void
    {
        dirty = false;
        recoveredFromBackup = false;
        elapsedSinceSave = 0;
        lastSavedAt = Timer.stamp();
        lastError = "";
    }

    static function snapshot(slot:Int):Dynamic
    {
        return slot == currentSlot && dirty ? data : readSlot(slot);
    }

    static function replaceSlot(slot:Int, value:Dynamic):Bool
    {
        if (!writeSlot(slot, value)) return false;
        if (slot == currentSlot)
        {
            data = value;
            markSaved();
            notify(onLoaded, slot);
        }
        notify(onSaved, slot);
        return true;
    }

    static function parseImport(json:String):Dynamic
    {
        if (json == null || StringTools.trim(json).length == 0 || Bytes.ofString(json).length > maxFileBytes)
        {
            fail("Invalid import size");
            return null;
        }
        try
        {
            var value:Dynamic = Json.parse(json);
            if (validData(value)) return value;
            fail("Import must contain a JSON object");
        }
        catch (error:Dynamic)
        {
            fail("Invalid JSON: " + Std.string(error));
        }
        return null;
    }

    static function stringify(value:Dynamic, pretty:Bool):String
    {
        try
        {
            return pretty ? Json.stringify(value, null, "\t") : Json.stringify(value);
        }
        catch (error:Dynamic)
        {
            fail("Could not serialize save: " + Std.string(error));
        }
        return "";
    }

    static function notify(callback:Int->Void, slot:Int):Void
    {
        if (callback == null) return;
        try
        {
            callback(slot);
        }
        catch (error:Dynamic)
        {
            fail("Save callback failed: " + Std.string(error));
        }
    }

    static function succeed():Bool
    {
        lastError = "";
        return true;
    }

    static function fail(message:String):Bool
    {
        lastError = message;
        if (onError != null && !reportingError)
        {
            reportingError = true;
            try
            {
                onError(message);
            }
            catch (error:Dynamic) {}
            reportingError = false;
            lastError = message;
        }
        return false;
    }

    static function readSlot(slot:Int):Dynamic
    {
        #if sys
        var value = readFile(slotPath(slot));
        return value != null ? value : readRecovery(slot);
        #else
        return null;
        #end
    }

    static function writeSlot(slot:Int, value:Dynamic):Bool
    {
        #if sys
        if (saving) return fail("Save already in progress");
        if (!validData(value)) return fail("Save data must be an object");

        saving = true;
        var error = "";
        try
        {
            error = commit(slotPath(slot), value);
        }
        catch (exception:Dynamic)
        {
            error = Std.string(exception);
            if (error.length == 0) error = "Unknown save error";
        }
        saving = false;
        return error.length == 0 || fail(error);
        #else
        return fail("File saves require a sys target");
        #end
    }

    #if sys
    static function commit(primary:String, value:Dynamic):String
    {
        var temporary = primary + TEMPORARY;
        var payload = Json.stringify(value);
        var envelope = Bytes.ofString(Json.stringify({
            version: VERSION,
            checksum: Sha256.encode(payload),
            payload: payload
        }));
        if (envelope.length > maxFileBytes) return "Save exceeds size limit";
        if (!ensureDirectory(directory)) return "Save directory is unavailable";

        File.saveBytes(temporary, envelope);
        if (readFile(temporary) == null)
        {
            deleteIfExists(temporary);
            return "Temporary save failed validation";
        }

        if (FileSystem.exists(primary))
        {
            var target = primary + (readFile(primary) != null ? BACKUP : CORRUPT);
            deleteIfExists(target);
            FileSystem.rename(primary, target);
        }
        FileSystem.rename(temporary, primary);
        return "";
    }

    static function readRecovery(slot:Int):Dynamic
    {
        var path = slotPath(slot);
        var value = readFile(path + TEMPORARY);
        return value != null ? value : readFile(path + BACKUP);
    }

    static function deleteIfExists(path:String):Void
    {
        if (FileSystem.exists(path)) FileSystem.deleteFile(path);
    }

    static function ensureDirectory(path:String):Bool
    {
        try
        {
            var clean = path.length > 1 ? Path.removeTrailingSlashes(path) : path;
            if (FileSystem.exists(clean)) return FileSystem.isDirectory(clean);
            var parent = Path.directory(clean);
            if (parent.length > 0 && parent != clean && !ensureDirectory(parent)) return false;
            FileSystem.createDirectory(clean);
            return FileSystem.exists(clean);
        }
        catch (error:Dynamic)
        {
            return false;
        }
    }

    static function readFile(path:String):Dynamic
    {
        try
        {
            if (!FileSystem.exists(path) || FileSystem.isDirectory(path)) return null;
            if (FileSystem.stat(path).size > maxFileBytes) return null;
            var envelope:Dynamic = Json.parse(File.getContent(path));
            if (envelope == null || envelope.version != VERSION
                || !Std.isOfType(envelope.payload, String) || !Std.isOfType(envelope.checksum, String)) return null;
            var payload:String = envelope.payload;
            if (Sha256.encode(payload) != envelope.checksum) return null;
            var value:Dynamic = Json.parse(payload);
            return validData(value) ? value : null;
        }
        catch (error:Dynamic)
        {
            return null;
        }
    }
    #end
}
