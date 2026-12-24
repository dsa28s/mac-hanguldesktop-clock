/**
 * Project. Hangul Clock Desktop Widget for Mac
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

#import "HCPreferencesController.h"
#import <ServiceManagement/ServiceManagement.h>

// LSSharedFileList login items are only used on macOS < 13 (SMAppService replaces them).
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"

@implementation HCPreferencesController {
    LSSharedFileListRef loginItems;
    NSDictionary* shortcutMapping;
    NSDictionary* shortcutKeyMapping;
    CGEventFlags currentShortcut;
}

@synthesize filePicker;
@synthesize toolbar;
@synthesize interactionShortcutRadio;

- (id)initWithWindowNibName:(NSString *)windowNibName
{
    self = [super initWithWindowNibName:windowNibName];
    if (self) {
        // set default widget dir and create it if it doesn't exist
        [self setDefaultWidgetDir];
        [self setDefaultInteractionShortcutKey];
        
        // watch for login item changes (legacy API, macOS < 13 only)
        if (@available(macOS 13.0, *)) {
            loginItems = NULL;
        } else {
            loginItems = LSSharedFileListCreate(NULL,
                                                kLSSharedFileListSessionLoginItems,
                                                NULL);
            
            LSSharedFileListAddObserver(loginItems,
                                        CFRunLoopGetMain(),
                                        kCFRunLoopCommonModes,
                                        loginItemsChanged,
                                        (__bridge void*)self);
        }
        shortcutMapping = @{
            @"cmd"  : @(kCGEventFlagMaskCommand),
            @"ctrl" : @(kCGEventFlagMaskControl),
            @"alt"  : @(kCGEventFlagMaskAlternate),
            @"shift": @(kCGEventFlagMaskShift),
            @"none" : @(0x00000000)
        };
        
        // i'd like to skip this
        shortcutKeyMapping = @{
           @1: @"cmd",
           @2: @"ctrl",
           @3: @"alt",
           @4: @"shift",
           @5: @"none"
        };
        
        [self setInteractionShortcut:[self getInteractionShortcutKey]];
        
    }
    
    return self;
}

- (void)windowDidLoad
{
    [super windowDidLoad];
    
    [[self.window standardWindowButton:NSWindowMiniaturizeButton] setEnabled:NO];
    [[self.window standardWindowButton:NSWindowZoomButton] setEnabled:NO];
    
    [toolbar setSelectedItemIdentifier:@"general"];
    [self widgetDirChanged:self.widgetDir];
    
    NSString* shortcutKey = [self getInteractionShortcutKey];
    NSNumber* tag = [[shortcutKeyMapping allKeysForObject:shortcutKey] firstObject];
    if (tag) {
        [interactionShortcutRadio selectCellWithTag:[tag integerValue]];
    }
    
}

#
#pragma mark Widget Directory
#

- (IBAction)showFilePicker:(id)sender
{
    NSOpenPanel* openPanel = [NSOpenPanel openPanel];
    
    [openPanel setCanChooseFiles:NO];
    [openPanel setCanChooseDirectories:YES];
    
    [openPanel beginSheetModalForWindow:self.window completionHandler:^(NSInteger result) {
        if (result == NSModalResponseOK) {
            [self setWidgetDir:[openPanel URLs][0]];
        }
        
        [filePicker selectItemAtIndex:0];
    }];
}

- (NSURL*)widgetDir
{
    NSData* widgetDir = [[NSUserDefaults standardUserDefaults]
                         objectForKey:@"widgetDirectory"];
    
    return [self unarchiveObjectOfClass:[NSURL class] fromData:widgetDir];
}

// Values are stored in NSUserDefaults as keyed archives (kept compatible with
// data written by older versions of the app).
- (id)unarchiveObjectOfClass:(Class)aClass fromData:(NSData*)data
{
    if (![data isKindOfClass:[NSData class]]) return nil;
    
    NSError* error = nil;
    id object = [NSKeyedUnarchiver unarchivedObjectOfClass:aClass
                                                  fromData:data
                                                     error:&error];
    if (!object) {
        // data written by older versions of the app (not secure-coded)
        id legacy = [NSKeyedUnarchiver unarchiveObjectWithData:data];
        if ([legacy isKindOfClass:aClass]) {
            return legacy;
        }
        NSLog(@"couldn't decode preference: %@", error);
    }
    return object;
}

- (NSData*)archiveObject:(id<NSSecureCoding>)object
{
    NSError* error = nil;
    NSData* data = [NSKeyedArchiver archivedDataWithRootObject:object
                                         requiringSecureCoding:YES
                                                         error:&error];
    if (!data) {
        NSLog(@"couldn't encode preference: %@", error);
    }
    return data;
}

- (void)setWidgetDir:(NSURL*)newDir
{
    NSUserDefaults* defaults = [NSUserDefaults standardUserDefaults];
    [defaults setObject:[self archiveObject:newDir]
                 forKey:@"widgetDirectory"];
    
    [self widgetDirChanged:newDir];
}

- (void)widgetDirChanged:(NSURL*)url
{
    NSImage *iconImage = [[NSWorkspace sharedWorkspace] iconForFile:[url path]];
    [iconImage setSize:NSMakeSize(16,16)];
    
    // TODO: see if we could use bindings for this
    [[filePicker itemAtIndex:0] setTitle: [url path]];
    [[filePicker itemAtIndex:0] setImage:iconImage];
}


- (void)setDefaultWidgetDir
{
    NSArray* urls = [[NSFileManager defaultManager] URLsForDirectory:NSApplicationSupportDirectory
                                                           inDomains:NSUserDomainMask];
    
    NSURL* defaultDir  = [urls[0] URLByAppendingPathComponent:@"HangulClock/clocks"
                                                  isDirectory:YES];
    
    [self createIfNotExists:defaultDir];
    
    NSData* encodedDir = [self archiveObject:defaultDir];
    NSDictionary *appDefaults = [NSDictionary dictionaryWithObject:encodedDir
                                                            forKey:@"widgetDirectory"];
    [[NSUserDefaults standardUserDefaults] registerDefaults:appDefaults];
    
}

- (void)createIfNotExists:(NSURL*)defaultWidgetDir
{
    NSFileManager* fileManager = [NSFileManager defaultManager];
    BOOL isDir;
    NSError* error;
    
    if ([fileManager fileExistsAtPath:[defaultWidgetDir path] isDirectory:&isDir] && isDir) {
        [fileManager removeItemAtURL:defaultWidgetDir error:&error];
    }
    
    [fileManager createDirectoryAtURL:defaultWidgetDir
          withIntermediateDirectories:YES
                           attributes:nil
                                error:&error];

    if (error) {
        NSLog(@"%@", error);
        return;
    }
    
    NSURL* blackClock = [[NSBundle mainBundle] URLForResource:@"블랙 한글시계" withExtension:@"coffee"];
    
    [fileManager copyItemAtURL:blackClock
                         toURL:[defaultWidgetDir URLByAppendingPathComponent:@"블랙 한글시계.coffee"]
                         error:&error];
    
    NSURL* whiteClock = [[NSBundle mainBundle] URLForResource:@"화이트 한글시계" withExtension:@"coffee"];
    
    [fileManager copyItemAtURL:whiteClock
                         toURL:[defaultWidgetDir URLByAppendingPathComponent:@"화이트 한글시계.coffee"]
                         error:&error];
    
    if (error) {
        NSLog(@"%@", error);
    }
    
}

#
#pragma mark Interaction Shortcut
#

- (IBAction)shortcutKeyChanged:(id)sender
{
    NSInteger tag = [[sender selectedCell] tag];
    [self setInteractionShortcut:shortcutKeyMapping[@(tag)]];

}

- (CGEventFlags)interactionShortcut
{
    return currentShortcut;
}

- (NSString *)getInteractionShortcutKey
{
    NSData* data = [[NSUserDefaults standardUserDefaults]
                        objectForKey:@"interactionShortcut"];
    
    return [self unarchiveObjectOfClass:[NSString class] fromData:data];
}

- (void)setDefaultInteractionShortcutKey
{
    
    NSData* encodedKey = [self archiveObject:@"none"];
    NSDictionary *appDefaults = [NSDictionary dictionaryWithObject:encodedKey
                                                            forKey:@"interactionShortcut"];
    [[NSUserDefaults standardUserDefaults] registerDefaults:appDefaults];
    
}

- (void)setInteractionShortcut:(NSString*)shortcutKey
{
    NSNumber* shortcut = [shortcutMapping objectForKey:shortcutKey];
    if (!shortcut) return;
    
    currentShortcut = [shortcut unsignedIntValue];
    
    NSUserDefaults* defaults = [NSUserDefaults standardUserDefaults];
    [defaults setObject:[self archiveObject:shortcutKey]
                 forKey:@"interactionShortcut"];
}


- (BOOL)compatibilityMode
{
    NSUserDefaults* defaults = [NSUserDefaults standardUserDefaults];
    return [[defaults valueForKey:@"compatibilityMode"] boolValue];
}

- (void)setCompatibilityMode:(BOOL)enabled
{
    NSUserDefaults* defaults = [NSUserDefaults standardUserDefaults];
    [defaults setObject:@(enabled) forKey:@"compatibilityMode"];
    //[(AppDelegate *)[NSApp delegate] compatibilityModeDidChange];
}

#
#pragma mark Startup
#

- (BOOL)startAtLogin
{
    if (@available(macOS 13.0, *)) {
        SMAppServiceStatus status = [SMAppService mainAppService].status;
        return status == SMAppServiceStatusEnabled ||
               status == SMAppServiceStatusRequiresApproval;
    }
    
    LSSharedFileListItemRef item = [self getLoginItem];
    if (item) {
        CFRelease(item);
        return YES;
    }
    return NO;
}

- (void)setStartAtLogin:(BOOL)doStart
{
    [self applyStartAtLogin:doStart];
}

- (void)applyStartAtLogin:(BOOL)doStart
{
    if (@available(macOS 13.0, *)) {
        SMAppService* service = [SMAppService mainAppService];
        NSError* error = nil;
        BOOL ok = doStart ? [service registerAndReturnError:&error]
                          : [service unregisterAndReturnError:&error];
        if (!ok) {
            NSLog(@"couldn't change login item: %@", error);
        }
        return;
    }
    
    if (doStart) {
        NSURL *bundleURL = [NSURL fileURLWithPath:[[NSBundle mainBundle] bundlePath]];
        LSSharedFileListInsertItemURL(loginItems,
                                      kLSSharedFileListItemLast,
                                      NULL,
                                      NULL,
                                      (__bridge CFURLRef)bundleURL,
                                      NULL,
                                      NULL);
    } else {
        LSSharedFileListItemRef loginItemRef = [self getLoginItem];
        if (loginItemRef) {
            LSSharedFileListItemRemove(loginItems, loginItemRef);
            CFRelease(loginItemRef);
        }
        
    }
}

- (LSSharedFileListItemRef)getLoginItem
{
    if (!loginItems) return NULL;
    
    CFArrayRef snapshotRef = LSSharedFileListCopySnapshot(loginItems, NULL);
    if (!snapshotRef) return NULL;
    NSURL *bundleURL = [NSURL fileURLWithPath:[[NSBundle mainBundle] bundlePath]];
    
    LSSharedFileListItemRef itemRef = NULL;
    CFURLRef itemURLRef;
    
    for (id item in (__bridge NSArray*)snapshotRef) {
        itemRef = (__bridge LSSharedFileListItemRef)item;
        if (LSSharedFileListItemResolve(itemRef, 0, &itemURLRef, NULL) == noErr) {
            if ([bundleURL isEqual:((__bridge NSURL *)itemURLRef)]) {
                CFRetain(itemRef);
                break;
            }
        }
        itemRef = NULL;
    }
    
    CFRelease(snapshotRef);
    return itemRef;
}

static void loginItemsChanged(LSSharedFileListRef listRef, void *context)
{
    HCPreferencesController *controller = (__bridge HCPreferencesController*)context;
    
    [controller willChangeValueForKey:@"startAtLogin"];
    [controller didChangeValueForKey:@"startAtLogin"];
}

#
#pragma mark Teardown
#

- (void)dealloc
{
    if (loginItems) {
        LSSharedFileListRemoveObserver(loginItems,
                                       CFRunLoopGetMain(),
                                       kCFRunLoopCommonModes,
                                       loginItemsChanged,
                                       (__bridge void*)self);
        CFRelease(loginItems);
    }
}

#pragma clang diagnostic pop

@end
