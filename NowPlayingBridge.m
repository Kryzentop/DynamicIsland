// NowPlayingBridge — loaded by /usr/bin/perl (an Apple platform binary that is still
// allowed to read MediaRemote), streams the system "Now Playing" state as JSON lines on
// stdout and executes commands read from stdin. Exits when stdin closes (parent quit).
#import <Foundation/Foundation.h>
#include <dlfcn.h>

typedef void (*GetInfoFn)(dispatch_queue_t, void (^)(NSDictionary *));
typedef void (*GetClientFn)(dispatch_queue_t, void (^)(id));
typedef NSString *(*ClientStrFn)(id);
typedef void (*RegisterFn)(dispatch_queue_t);
typedef Boolean (*SendCmdFn)(int, NSDictionary *);
typedef void (*SetElapsedFn)(double);

static GetInfoFn gGetInfo;
static GetClientFn gGetClient;
static ClientStrFn gClientBundle, gClientParent;
static SendCmdFn gSend;
static SetElapsedFn gSetElapsed;
static NSString *gLastArtKey = @"";
static dispatch_queue_t gQ;

static void emit(NSDictionary *d) {
    NSData *j = [NSJSONSerialization dataWithJSONObject:d options:0 error:nil];
    if (!j) return;
    NSString *s = [[NSString alloc] initWithData:j encoding:NSUTF8StringEncoding];
    printf("%s\n", s.UTF8String);
    fflush(stdout);
}

static void poll(void) {
    gGetInfo(gQ, ^(NSDictionary *info) {
        void (^finish)(NSString *, NSString *) = ^(NSString *bundle, NSString *parent) {
            NSMutableDictionary *o = [NSMutableDictionary dictionary];
            o[@"type"] = @"state";
            if (info.count == 0) { o[@"active"] = @NO; }
            else {
                o[@"active"] = @YES;
                o[@"title"] = info[@"kMRMediaRemoteNowPlayingInfoTitle"] ?: @"";
                o[@"artist"] = info[@"kMRMediaRemoteNowPlayingInfoArtist"] ?: @"";
                o[@"album"] = info[@"kMRMediaRemoteNowPlayingInfoAlbum"] ?: @"";
                o[@"explicit"] = @([info[@"kMRMediaRemoteNowPlayingInfoIsExplicitTrack"] boolValue]);
                double dur = [info[@"kMRMediaRemoteNowPlayingInfoDuration"] doubleValue];
                double el = [info[@"kMRMediaRemoteNowPlayingInfoElapsedTime"] doubleValue];
                double rate = [info[@"kMRMediaRemoteNowPlayingInfoPlaybackRate"] doubleValue];
                NSDate *ts = info[@"kMRMediaRemoteNowPlayingInfoTimestamp"];
                if (rate > 0 && [ts isKindOfClass:[NSDate class]]) el += -[ts timeIntervalSinceNow] * rate;
                if (dur > 0 && el > dur) el = dur;
                o[@"duration"] = @(dur);
                o[@"elapsed"] = @(el < 0 ? 0 : el);
                o[@"playing"] = @(rate > 0);
                o[@"bundle"] = bundle ?: @"";
                o[@"parent"] = parent ?: @"";
                NSData *art = info[@"kMRMediaRemoteNowPlayingInfoArtworkData"];
                NSString *artKey = [NSString stringWithFormat:@"%@|%@|%lu",
                                    o[@"title"], o[@"album"], (unsigned long)art.length];
                if (![artKey isEqualToString:gLastArtKey]) {
                    gLastArtKey = artKey;
                    o[@"artwork"] = art.length ? [art base64EncodedStringWithOptions:0] : @"";
                }
            }
            emit(o);
        };
        if (gGetClient && gClientBundle) {
            gGetClient(gQ, ^(id client) {
                NSString *b = client ? gClientBundle(client) : nil;
                NSString *p = (client && gClientParent) ? gClientParent(client) : nil;
                finish(b, p);
            });
        } else finish(nil, nil);
    });
}

static void handle(NSString *line) {
    NSArray *p = [line componentsSeparatedByString:@" "];
    NSString *c = p.firstObject;
    if ([c isEqualToString:@"toggle"]) gSend(2, nil);
    else if ([c isEqualToString:@"play"]) gSend(0, nil);
    else if ([c isEqualToString:@"pause"]) gSend(1, nil);
    else if ([c isEqualToString:@"next"]) gSend(4, nil);
    else if ([c isEqualToString:@"prev"]) gSend(5, nil);
    else if ([c isEqualToString:@"seek"] && p.count > 1 && gSetElapsed) gSetElapsed([p[1] doubleValue]);
    else if ([c isEqualToString:@"refresh"]) gLastArtKey = @"";
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 150 * NSEC_PER_MSEC), gQ, ^{ poll(); });
}

void dinp_stream(void *a, void *b) {
    void *h = dlopen("/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote", RTLD_NOW);
    if (!h) { emit(@{@"type": @"error", @"message": @"MediaRemote introuvable"}); exit(2); }
    gGetInfo = (GetInfoFn)dlsym(h, "MRMediaRemoteGetNowPlayingInfo");
    gGetClient = (GetClientFn)dlsym(h, "MRMediaRemoteGetNowPlayingClient");
    gClientBundle = (ClientStrFn)dlsym(h, "MRNowPlayingClientGetBundleIdentifier");
    gClientParent = (ClientStrFn)dlsym(h, "MRNowPlayingClientGetParentAppBundleIdentifier");
    gSend = (SendCmdFn)dlsym(h, "MRMediaRemoteSendCommand");
    gSetElapsed = (SetElapsedFn)dlsym(h, "MRMediaRemoteSetElapsedTime");
    RegisterFn reg = (RegisterFn)dlsym(h, "MRMediaRemoteRegisterForNowPlayingNotifications");
    if (!gGetInfo || !gSend) { emit(@{@"type": @"error", @"message": @"API MediaRemote absente"}); exit(2); }

    gQ = dispatch_queue_create("np.bridge", DISPATCH_QUEUE_SERIAL);
    if (reg) reg(dispatch_get_main_queue());
    for (NSString *n in @[@"kMRMediaRemoteNowPlayingInfoDidChangeNotification",
                          @"kMRMediaRemoteNowPlayingApplicationIsPlayingDidChangeNotification",
                          @"kMRMediaRemoteNowPlayingApplicationDidChangeNotification"]) {
        [[NSNotificationCenter defaultCenter] addObserverForName:n object:nil queue:nil
                                                      usingBlock:^(NSNotification *note) {
            dispatch_async(gQ, ^{ poll(); });
        }];
    }

    // Commands on stdin; EOF means the app quit.
    [NSThread detachNewThreadWithBlock:^{
        char buf[512];
        while (fgets(buf, sizeof buf, stdin)) {
            NSString *s = [[NSString stringWithUTF8String:buf]
                           stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
            if (s.length) dispatch_async(gQ, ^{ handle(s); });
        }
        exit(0);
    }];

    dispatch_source_t t = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, gQ);
    dispatch_source_set_timer(t, DISPATCH_TIME_NOW, 1 * NSEC_PER_SEC, 100 * NSEC_PER_MSEC);
    dispatch_source_set_event_handler(t, ^{ poll(); });
    dispatch_resume(t);

    emit(@{@"type": @"ready"});
    [[NSRunLoop mainRunLoop] run];
}
