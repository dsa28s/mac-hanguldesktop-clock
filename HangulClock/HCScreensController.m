/**
 * Project. Hangul Clock Desktop Widget for Mac
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

#import "HCScreensController.h"
#import "HCDispatcher.h"
#import "HCScreenChangeListener.h"

int const MAX_DISPLAYS = 42;

@implementation HCScreensController {
    id listener;
    HCDispatcher* dispatcher;
}

@synthesize screens;
@synthesize sortedScreens;

- (id)initWithChangeListener:(id<HCScreenChangeListener>)target;
{
    self = [super init];
    if (self) {
        screens = [[NSMutableDictionary alloc] initWithCapacity:MAX_DISPLAYS];
        listener = target;
        dispatcher = [[HCDispatcher alloc] init];
        
        [[NSNotificationCenter defaultCenter]
            addObserver: self
            selector: @selector(syncScreens:)
            name: NSApplicationDidChangeScreenParametersNotification
            object: nil
        ];
    }
    
    return self;
}


- (void)updateScreens
{
    NSString *name;
    NSMutableDictionary *nameList = [[NSMutableDictionary alloc]
        initWithCapacity:MAX_DISPLAYS
    ];
    
    CGDirectDisplayID displays[MAX_DISPLAYS];
    uint32_t numDisplays;
    
    CGError error = CGGetActiveDisplayList(
        MAX_DISPLAYS,
        displays,
        &numDisplays
    );
    
    if (error || numDisplays == 0) {
        [self
            performSelector: @selector(updateScreens)
            withObject: nil
            afterDelay: 1
        ];
        return;
    }
    
    [screens removeAllObjects];
    NSMutableArray *ids = [[NSMutableArray alloc] initWithCapacity:numDisplays];
    
    for(int i = 0; i < numDisplays; i++) {
        name = [self screenNameForDisplay:displays[i]];
        if (!name)
            name = [NSString stringWithFormat:@"Display %i", i];
        
        NSNumber *count;
        if ((count = nameList[name])) {
            nameList[name] = [NSNumber numberWithInt:count.intValue+1];
            name = [name stringByAppendingString:[NSString
                stringWithFormat:@" (%i)", count.intValue+1]
            ];
        } else {
            nameList[name] = [NSNumber numberWithInt:1];
        }
    
        NSNumber* screenId = @(displays[i]);
        screens[screenId] = name;
        [ids addObject: screenId];
    }
    
    sortedScreens = ids;
    
    [dispatcher
        dispatch: @"SCREENS_DID_CHANGE"
        withPayload: sortedScreens
    ];
}

- (void)syncScreens:(id)sender
{
    [self updateScreens];
    [listener screensChanged:screens];
}


- (NSString*)screenNameForDisplay:(CGDirectDisplayID)displayID
{
    if (CGDisplayIsBuiltin(displayID)) {
        return @"Built-in Display";
    }
    
    CFDictionaryRef deviceInfo = getDisplayInfoDictionary(displayID);
    
    if (!deviceInfo) {
        return nil;
    }
    
    NSString *name = nil;
    NSDictionary *localizedNames = [(__bridge NSDictionary *)deviceInfo
        objectForKey:[NSString stringWithUTF8String:kDisplayProductName]
    ];
    if ([localizedNames count] > 0) {
        name = [localizedNames
            objectForKey:[[localizedNames allKeys] objectAtIndex:0]
        ];
    }
    CFRelease(deviceInfo);
    return name;
}

- (NSRect)screenRect:(NSNumber*)screenId
{
    NSRect screenRect = CGDisplayBounds([screenId unsignedIntValue]);
    CGRect mainScreenRect = CGDisplayBounds(CGMainDisplayID());
    int menuBarHeight = [[NSApp mainMenu] menuBarHeight];

    screenRect.origin.y = -1 * (screenRect.origin.y + screenRect.size.height -
                                mainScreenRect.size.height);

    screenRect.size.height = screenRect.size.height - menuBarHeight;
    
    return screenRect;
}


-(NSInteger)indexOfScreenMenuItems:(NSMenu*)menu
{
    return [menu indexOfItem:[menu itemWithTitle:@"Check for Updates..."]] + 2;
}

// can't belive you are making. me. do. this.
static CFDictionaryRef getDisplayInfoDictionary(CGDirectDisplayID displayID)
{
    CFDictionaryRef result = NULL;
    io_iterator_t iter;
    io_service_t serv;
    
    CFMutableDictionaryRef matching = IOServiceMatching("IODisplayConnect");
    if (!matching) return NULL;
    
    // releases matching for us
    kern_return_t err = IOServiceGetMatchingServices(
        kIOMasterPortDefault,
        matching,
        &iter
    );
    if (err) return NULL;
    
    while ((serv = IOIteratorNext(iter)) != 0)
    {
        CFDictionaryRef info = IODisplayCreateInfoDictionary(
            serv,
            kIODisplayOnlyPreferredName
        );
        IOObjectRelease(serv);
        if (!info) continue;
        
        CFNumberRef vendorIDRef = CFDictionaryGetValue(info, CFSTR(kDisplayVendorID));
        CFNumberRef productIDRef = CFDictionaryGetValue(info, CFSTR(kDisplayProductID));
        CFIndex vendorID = 0, productID = 0;
        
        Boolean success = vendorIDRef && productIDRef &&
            CFNumberGetValue(vendorIDRef, kCFNumberCFIndexType, &vendorID) &&
            CFNumberGetValue(productIDRef, kCFNumberCFIndexType, &productID);
        
        if (success && CGDisplayVendorNumber(displayID) == vendorID &&
            CGDisplayModelNumber(displayID) == productID) {
            result = info;
            break;
        }
        CFRelease(info);
    }
    
    IOObjectRelease(iter);
    return result;
}


@end
