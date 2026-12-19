/**
 * Project. Hangul Clock Desktop Widget for Mac
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

#import "HCLocation.h"

@implementation HCLocation {
    CLLocationManager* locationManager;
    CLGeocoder* geoCoder;
    NSMutableDictionary* waitingForReponse;
    NSString* callbackSignature;
    NSString* currentPosition;
    BOOL serviceStarted;
}

- (id)init {
    self = [super init];
    
    if (self) {
        locationManager = [[CLLocationManager alloc] init];
        locationManager.delegate = self;
        locationManager.desiredAccuracy = kCLLocationAccuracyBest;
        
        geoCoder = [[CLGeocoder alloc] init];
        
        waitingForReponse = [[NSMutableDictionary alloc] init];
        callbackSignature = @"__HCCallbacks__.call(%@, %@)";
        
        serviceStarted = NO;
    }
    
    return self;
}

- (void)userContentController:(WKUserContentController *)controller
    didReceiveScriptMessage:(WKScriptMessage *)message
{
    NSString* callbackId = message.body[@"callbackId"];
    if ([message.body[@"type"] isEqualToString:@"registerCallback"]) {
        if (!serviceStarted) {
            [self startService];
        }
        
        waitingForReponse[callbackId] = message;
        
        if (currentPosition) {
            [self respondToMessage:message withArguments:currentPosition];
        }
    } else if([message.body[@"type"] isEqualToString:@"removeCallback"]) {
        [waitingForReponse removeObjectForKey:callbackId];
        
        if (waitingForReponse.count == 0) {
            [self stopService];
        }
    }
}

- (void)respondToMessage:(WKScriptMessage*)message withArguments:(NSString*)args
{
   [message.webView
        evaluateJavaScript: [NSString
            stringWithFormat:callbackSignature,
            message.body[@"callbackId"],
            args
        ]
        completionHandler: nil
    ];
}

- (void)startService
{
    if (serviceStarted) { return; }

    // macOS 10.15+ asks the user for permission (needs NSLocationUsageDescription)
    CLAuthorizationStatus status = [self authorizationStatus];
    if (status == kCLAuthorizationStatusNotDetermined) {
        if (@available(macOS 10.15, *)) {
            [locationManager requestWhenInUseAuthorization];
        }
    }

    [locationManager startUpdatingLocation];
    serviceStarted = YES;
}

- (CLAuthorizationStatus)authorizationStatus
{
    if (@available(macOS 11.0, *)) {
        return locationManager.authorizationStatus;
    }
    return [CLLocationManager authorizationStatus];
}

- (void)stopService
{
    if (!serviceStarted) { return; }

    [locationManager stopUpdatingLocation];
    currentPosition = nil;
    serviceStarted = NO;
}

- (NSString*)toJSString:(CLLocation *)location placeMark:(CLPlacemark*)placeMark
{
    // Coordinates properties (Position.coords)
    CLLocationDegrees latitude = location.coordinate.latitude;
    CLLocationDegrees longitude = location.coordinate.longitude;
    CLLocationDistance altitude = location.altitude;
    CLLocationSpeed speed = location.speed;
    CLLocationDirection heading = location.course;
    CLLocationAccuracy accuracy = location.horizontalAccuracy;
    CLLocationAccuracy altitudeAccuracy = location.verticalAccuracy;
    
    
    NSDate *timestamp = location.timestamp;
    // CLPlacemark.addressDictionary is deprecated; use the typed properties.
    NSString* street = placeMark.thoroughfare ?: @"";
    if (placeMark.subThoroughfare) {
        street = [street length]
            ? [NSString stringWithFormat:@"%@ %@", street, placeMark.subThoroughfare]
            : placeMark.subThoroughfare;
    }
    
    NSString* format = @"{ \
        \"position\": { \
            \"timestamp\": %f, \
            \"coords\": { \
                \"latitude\": %f, \
                \"longitude\": %f, \
                \"altitude\": %f, \
                \"accuracy\": %f, \
                \"altitudeAccuracy\": %f, \
                \"heading\": %f, \
                \"speed\": %f \
            } \
        }, \
        \"address\": { \
            \"street\": \"%@\", \
            \"city\": \"%@\", \
            \"zip\": \"%@\", \
            \"country\": \"%@\", \
            \"state\": \"%@\", \
            \"CountryCode\": \"%@\" \
        } \
    }";
    

    return [NSString
        stringWithFormat:format,
        (timestamp.timeIntervalSince1970 * 1000),
        latitude,
        longitude,
        altitude,
        accuracy,
        altitudeAccuracy,
        heading,
        speed,
        street,
        placeMark.locality ?: @"",
        placeMark.postalCode ?: @"",
        placeMark.country ?: @"",
        placeMark.administrativeArea ?: @"",
        placeMark.ISOcountryCode ?: @""
    ];

}


#
#pragma mark CoreLocation delegates
#

- (void)locationManager:(CLLocationManager *)manager
     didUpdateLocations:(NSArray *)locations
{
    CLLocation *location = [locations lastObject];
    
    [geoCoder cancelGeocode];
    [geoCoder
        reverseGeocodeLocation:location
        completionHandler:^(NSArray *placemarks, NSError *error) {
            if (error || [placemarks count] == 0) return;
            CLPlacemark *placemark = ((CLPlacemark*)placemarks[0]);
            currentPosition = [self toJSString:location placeMark:placemark];
            
            for (id callbackId in waitingForReponse) {
                [self
                    respondToMessage: waitingForReponse[callbackId]
                    withArguments: currentPosition
                ];
            }
        }
    ];
}

- (void)locationManager:(CLLocationManager *)manager
    didFailWithError:(NSError *)error
{
    NSLog(@"location error: %@", error);
}

- (void)locationManagerDidChangeAuthorization:(CLLocationManager *)manager
{
    if (!serviceStarted) return;

    // permission was granted after the first request: make sure updates flow
    [manager startUpdatingLocation];
}


@end
