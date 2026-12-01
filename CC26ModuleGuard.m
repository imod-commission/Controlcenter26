// Guard for Control Center module loading in SpringBoard.
//
// -[CCUIModuleInstanceManager _instantiateModuleWithMetadata:] loads a module bundle and sends
// conformsToProtocol: to its principal class. A broken third-party bundle can hand back a class
// pointer that is not a registered class (its isa reads 0), and SpringBoard then dies with
// EXC_BAD_ACCESS at 0x10 and lands in safe mode. This happens when Control Center refreshes its
// module instances, for example when an app starts using the camera.
//
// Before the stock code runs, the principal class is looked up the way NSBundle finds it (by
// NSPrincipalClass, or among the image's classes) and checked against the runtime's registry
// without messaging it. A module whose class is not a real class is skipped (nil, as for a bundle
// that fails to load) and logged under the package's subsystem, category "modules".
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <os/log.h>
#import <substrate.h>

static os_log_t CC26ModuleLog(void) {
    static os_log_t log;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ log = os_log_create(APELIN_PACKAGE_ID, "modules"); });
    return log;
}

static id CC26SafeString(id obj, NSString *selName) {
    SEL sel = NSSelectorFromString(selName);
    if (!obj || ![obj respondsToSelector:sel]) return nil;
    id value = ((id (*)(id, SEL))objc_msgSend)(obj, sel);
    return value;
}

// YES when cls is a class the runtime has registered under a name NSBundle could have used.
static BOOL CC26IsRegisteredClass(Class cls, NSBundle *bundle) {
    NSMutableArray<NSString *> *names = [NSMutableArray array];
    id principal = bundle.infoDictionary[@"NSPrincipalClass"];
    if ([principal isKindOfClass:NSString.class]) [names addObject:principal];
    const char *exec = bundle.executablePath.fileSystemRepresentation;
    if (exec) {
        unsigned int count = 0;
        const char **list = objc_copyClassNamesForImage(exec, &count);
        for (unsigned int i = 0; list && i < count; i++) [names addObject:@(list[i])];
        free(list);
    }
    for (NSString *name in names) {
        Class registered = objc_lookUpClass(name.UTF8String);
        if (registered != cls) continue;
        Class meta = object_getClass((id)cls);
        return meta != Nil && meta == objc_getMetaClass(name.UTF8String);
    }
    return NO;
}

static id (*CC26Orig_instantiateModule)(id, SEL, id);
static id CC26Hook_instantiateModule(id self, SEL _cmd, id metadata) {
    NSString *mid = CC26SafeString(metadata, @"moduleIdentifier");
    NSURL *url = CC26SafeString(metadata, @"moduleBundleURL");
    os_log(CC26ModuleLog(), "instantiate %{public}@ (%{public}@)", mid, url.path);
    if ([url isKindOfClass:NSURL.class] && url.isFileURL) {
        NSBundle *bundle = [NSBundle bundleWithURL:url];
        // The stock code loads the bundle next anyway; when it cannot, leave the failure to it.
        if (bundle && [bundle loadAndReturnError:NULL]) {
            Class cls = bundle.principalClass;
            if (cls != Nil && !CC26IsRegisteredClass(cls, bundle)) {
                os_log_error(CC26ModuleLog(), "skipped %{public}@: principal class %p of %{public}@ is not a registered class",
                             mid, (__bridge void *)cls, url.path);
                return nil;
            }
        }
    }
    return CC26Orig_instantiateModule(self, _cmd, metadata);
}

__attribute__((constructor)) static void CC26Ctor_moduleGuard(void) {
    Class cls = objc_getClass("CCUIModuleInstanceManager");
    SEL sel = NSSelectorFromString(@"_instantiateModuleWithMetadata:");
    if (cls && class_getInstanceMethod(cls, sel))
        MSHookMessageEx(cls, sel, (IMP)CC26Hook_instantiateModule, (IMP *)&CC26Orig_instantiateModule);
}
