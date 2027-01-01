#import "Bridge.h"
#import <AppKit/AppKit.h>
#import <dlfcn.h>
static void *ds(const char *name) {
 static void *lib; static dispatch_once_t once;
 dispatch_once(&once,^{lib=dlopen("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices",RTLD_LAZY);});
 return lib?dlsym(lib,name):NULL;
}
float readLight(unsigned display) {
 int (*get)(unsigned,float*)=ds("DisplayServicesGetBrightness");
 float f=-1; return get && get(display,&f)==0 ? f : -1;
}
BOOL setLight(unsigned display,float level) {
 int (*set)(unsigned,float)=ds("DisplayServicesSetBrightness");
 return CGDisplayIsBuiltin(display) && level>=0.0f && level<=1.0f && set && set(display,level)==0;
}
