
// Local, opt-in iPhone field measurements. Appended by export_ios.sh to the
// existing Godot bootstrap translation unit, compiled as Objective-C++.
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <mach/mach.h>
#import <sys/utsname.h>
#import <sys/resource.h>

namespace {
static dispatch_source_t field_timer;
static NSString *field_mode;
static NSString *field_root;
static NSString *field_doc;
static void hankou_sample(void) {
    @autoreleasepool {
        NSString *log = [field_root stringByAppendingPathComponent:
            [field_mode stringByAppendingString:@"-native.csv"]];
        task_vm_info_data_t stats = {};
        mach_msg_type_number_t count = TASK_VM_INFO_COUNT;
        const bool measured = task_info(mach_task_self(), TASK_VM_INFO,
            (task_info_t)&stats, &count)==KERN_SUCCESS && count>=TASK_VM_INFO_REV1_COUNT;
        struct rusage usage = {};
        const bool peak = getrusage(RUSAGE_SELF,&usage)==0;
        FILE *f = fopen(log.fileSystemRepresentation, "a");
        if (f) {
            fprintf(f, "%.3f,%ld,%llu,%llu,%ld\n", [NSDate date].timeIntervalSince1970,
                (long)NSProcessInfo.processInfo.thermalState,
                measured ? (unsigned long long)stats.phys_footprint : 0,
                measured ? (unsigned long long)stats.resident_size : 0,
                peak ? usage.ru_maxrss : 0L);
            fclose(f);
        }
        // Never keep sampling once the field run has finished.
        NSString *done = [field_root stringByAppendingPathComponent:
            [field_mode stringByAppendingString:@"-done.txt"]];
        if ([[NSFileManager defaultManager] fileExistsAtPath:done]) {
            dispatch_source_cancel(field_timer);
            field_timer = nil;
        }
    }
}
static void hankou_start(void) {
    NSFileManager *fs = [NSFileManager defaultManager];
    field_root = [field_doc stringByAppendingPathComponent:@"hankou-field"];
    if (![fs createDirectoryAtPath:field_root withIntermediateDirectories:YES attributes:nil error:nil])
        return;
    NSString *done = [field_root stringByAppendingPathComponent:
        [field_mode stringByAppendingString:@"-done.txt"]];
    [fs removeItemAtPath:done error:nil];
    NSString *log = [field_root stringByAppendingPathComponent:
        [field_mode stringByAppendingString:@"-native.csv"]];
    struct utsname device = {};
    uname(&device);
    NSDictionary *info = [[NSBundle mainBundle] infoDictionary];
    NSString *header = [NSString stringWithFormat:
        @"# %s iOS %@ %@ (%@)\nunix_time,thermal_state,phys_footprint_B,resident_B,peak_rss_B\n",
        device.machine,UIDevice.currentDevice.systemVersion,
        info[@"CFBundleShortVersionString"],info[@"CFBundleVersion"]];
    if (![header writeToFile:log atomically:YES encoding:NSUTF8StringEncoding error:nil])return;
    field_timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER,0,0,
        dispatch_get_global_queue(QOS_CLASS_UTILITY,0));
    dispatch_source_set_timer(field_timer,DISPATCH_TIME_NOW,NSEC_PER_SEC,NSEC_PER_MSEC*30);
    dispatch_source_set_event_handler(field_timer,^{ hankou_sample(); });
    dispatch_resume(field_timer);
}
// Read the command before Godot consumes its one-shot marker. A regular
// launch has neither command nor marker and starts no instrumentation.
__attribute__((constructor)) static void hankou_field_init(void) {
    @autoreleasepool {
        field_doc = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory,NSUserDomainMask,YES).firstObject;
        if (!field_doc) return;
        NSString *path = [field_doc stringByAppendingPathComponent:@"hankou-qa.txt"];
        NSFileManager *fs = [NSFileManager defaultManager];
        NSString *requested = nil;
        NSString *flag = @"--hankou-qa=";
        for (NSString *arg in NSProcessInfo.processInfo.arguments) {
            if ([arg hasPrefix:flag]) { requested = [arg substringFromIndex:flag.length]; break; }
        }
        BOOL from_args = requested != nil;
        if (!requested && [fs fileExistsAtPath:path] &&
            [fs attributesOfItemAtPath:path error:nil].fileSize <= 64) {
            requested = [[NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil]
                stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
            if ([requested hasPrefix:flag]) requested = [requested substringFromIndex:flag.length];
        }
        if (!requested || ![@[@"smoke",@"record",@"resume",@"soak",@"upgrade",@"home",@"city",@"routes"]
            containsObject:requested])return;
        field_mode = [requested copy];
        // iOS templates can consume process arguments before GDScript starts.
        if (from_args) [requested writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:nil];
        [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidFinishLaunchingNotification
            object:nil queue:nil usingBlock:^(NSNotification *){ hankou_start(); }];
    }
}
}
