/**
 * Project. Hangul Clock Desktop Widget for Mac
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

#import "HCWebViewController.h"
#import "HCLocation.h"

@implementation HCWebViewController {
    NSURL* url;
}

@synthesize view;

- (id)initWithFrame:(NSRect)frame
{
     self = [super init];
    
     if (self) {
        view = [self buildWebView:frame];
     }
    
     return self;
}

- (void)load:(NSURL*)newUrl
{
    url = newUrl;
    [(WKWebView*)view loadRequest:[NSURLRequest requestWithURL: newUrl]];
}

- (void)reload
{
    [(WKWebView*)view reloadFromOrigin:self];
}

- (void)redraw
{
    [self forceRedraw:(WKWebView*)view];
}

- (void)destroy
{
    [self teardownWebview:(WKWebView *)view];
    view = nil;
}

- (WKWebView*)buildWebView:(NSRect)frame
{
    WKWebView* webView = [[WKWebView alloc]
        initWithFrame: frame
        configuration: [self sharedConfig]
    ];
    
    // Transparent background. "drawsTransparentBackground" no longer exists on
    // WKWebView; "drawsBackground" is the key current macOS uses. KVC on a key
    // that doesn't exist throws, so never let that take the app down.
    @try {
        [webView setValue:@NO forKey:@"drawsBackground"];
    } @catch (NSException* exception) {
        NSLog(@"couldn't make web view transparent: %@", exception);
    }
    if (@available(macOS 12.0, *)) {
        webView.underPageBackgroundColor = [NSColor clearColor];
    }
    
    // Web Inspector (right click > Inspect Element)
    @try {
        [webView.configuration.preferences
            setValue: @YES
            forKey: @"developerExtrasEnabled"
        ];
    } @catch (NSException* exception) {
        NSLog(@"couldn't enable developer extras: %@", exception);
    }
    if (@available(macOS 13.3, *)) {
        webView.inspectable = YES;
    }
    webView.navigationDelegate = (id<WKNavigationDelegate>)self;
    
    return webView;
}

- (void)teardownWebview:(WKWebView*)webView
{
    webView.navigationDelegate = nil;
    [webView stopLoading:self];
    [webView removeFromSuperview];
}

- (WKWebViewConfiguration*)sharedConfig {
    static WKWebViewConfiguration *sharedConfig = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedConfig = [self buildConfig];
    });
    return sharedConfig;
}

- (WKWebViewConfiguration*)buildConfig
{
    WKUserContentController* ucController = [
        [WKUserContentController alloc] init
    ];
    
    // geolocation
    [ucController
        addScriptMessageHandler: [[HCLocation alloc] init]
        name: @"geolocation"
    ];
    
    NSString* geolocationScript = [NSString
        stringWithContentsOfURL: [[NSBundle mainBundle]
            URLForResource: @"geolocation"
            withExtension: @"js"
        ]
        encoding: NSUTF8StringEncoding
        error: nil
    ];
    [ucController addUserScript:[[WKUserScript alloc]
        initWithSource: geolocationScript
        injectionTime: WKUserScriptInjectionTimeAtDocumentStart
        forMainFrameOnly: YES
    ]];
    
    // hack to make old widgets relying on process.argv[0] work
    NSString* processArgvHack = [NSString
        stringWithFormat:@"process = {argv: ['%@'.replace(/ /g, '\\\\ ')]}",
        [[NSBundle mainBundle] pathForResource:@"localnode" ofType:nil]
    ];
    [ucController addUserScript:[[WKUserScript alloc]
        initWithSource: processArgvHack
        injectionTime: WKUserScriptInjectionTimeAtDocumentStart
        forMainFrameOnly: YES
    ]];
    
    WKWebViewConfiguration* config = [[WKWebViewConfiguration alloc] init];
    config.userContentController = ucController;
    
    return config;
}

- (void)forceRedraw:(WKWebView*)webView
{
    [view setNeedsDisplay:YES];
}

- (void)webView:(WKWebView *)webView
    didFinishNavigation:(WKNavigation*)navigation
{
    NSLog(@"loaded %@", webView.URL);
}

- (void)webView:(WKWebView *)sender
    didFailNavigation:(WKNavigation*)nav
    withError:(NSError *)error
{
    [self handleWebviewLoadError:error];
}

- (void)webView:(WKWebView *)sender
    didFailProvisionalNavigation:(WKNavigation *)nav
    withError:(NSError *)error
{
    [self handleWebviewLoadError:error];
}


- (void)webView: (WKWebView *)theWebView
    decidePolicyForNavigationAction: (WKNavigationAction*)action
    decisionHandler: (void (^)(WKNavigationActionPolicy))handler
{
    if (!action.targetFrame.mainFrame) {
        handler(WKNavigationActionPolicyAllow);
    } else if ([action.request.URL isEqual: url]) {
        handler(WKNavigationActionPolicyAllow);
    } else if (action.navigationType == WKNavigationTypeLinkActivated) {
        [[NSWorkspace sharedWorkspace] openURL:action.request.URL];
        handler(WKNavigationActionPolicyCancel);
    } else {
        handler(WKNavigationActionPolicyCancel);
    }

}

- (void)handleWebviewLoadError:(NSError *)error
{
    NSLog(@"Error loading webview: %@", error);
    [self
        performSelector: @selector(load:)
        withObject: url
        afterDelay: 5.0
    ];
}



@end
