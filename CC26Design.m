#import "CC26.h"

#import <substrate.h>
@class CCUIBaseSliderView;
static void CC26InstallHooks_CC26Design__ungrouped(void);

static const NSInteger CC26DesignTagSliderGlyph = 18003;


static NSString *CC26DesignModuleIdentifier(UIResponder *responder) {
    UIResponder *current = responder;
    while (current) {
        if ([current isKindOfClass:UIViewController.class]) {
            for (NSString *key in @[@"moduleIdentifier", @"_moduleIdentifier"]) {
                @try {
                    id value = [(id)current valueForKey:key];
                    if ([value isKindOfClass:NSString.class]) return [value lowercaseString];
                } @catch (__unused NSException *exception) {}
            }
        }
        current = [current nextResponder];
    }
    return nil;
}

static void CC26DesignColorSliderGlyph(UIView *slider, float value, BOOL animate) {
    NSMutableString *identity = [NSMutableString string];
    UIView *ancestor = slider;
    while (ancestor) {
        if (ancestor.accessibilityLabel.length) [identity appendFormat:@" %@", ancestor.accessibilityLabel.lowercaseString];
        ancestor = ancestor.superview;
    }
    NSString *identifier = CC26DesignModuleIdentifier(slider.nextResponder);
    if ([identity containsString:@"flashlight"] || [identifier containsString:@"flashlight"]) return;

    BOOL brightness = [identity containsString:@"brightness"] || [identifier containsString:@"displaymodule"];
    BOOL volume     = [identity containsString:@"volume"]
                   || [identifier containsString:@"controlcenter.audio"]
                   || [identifier containsString:@"volumemodule"];
    if (!brightness && !volume) return;

    for (NSString *key in @[@"_activeGlyphView", @"_glyphImageView", @"_glyphPackageView", @"_compensatingGlyphView"]) {
        @try {
            UIView *nativeGlyph = [(id)slider valueForKey:key];
            if ([nativeGlyph isKindOfClass:UIView.class]) nativeGlyph.hidden = YES;
        } @catch (__unused NSException *exception) {}
    }

    UIColor *color = value >= 0.20f
        ? (brightness ? UIColor.systemYellowColor : [UIColor colorWithRed:0.25 green:0.74 blue:1.0 alpha:1.0])
        : UIColor.whiteColor;

    UIImageSymbolConfiguration *sizeCfg = [UIImageSymbolConfiguration configurationWithPointSize:24.0 weight:UIImageSymbolWeightRegular];
    UIImage *image;
    if (brightness) {
        image = [UIImage systemImageNamed:@"sun.max.fill" withConfiguration:sizeCfg];
    } else {
        NSString *name = value <= 0.001f ? @"speaker.slash.fill"
                        : value >= 0.66f  ? @"speaker.wave.3.fill"
                        : value >= 0.33f  ? @"speaker.wave.2.fill"
                        : @"speaker.wave.1.fill";
        image = [UIImage systemImageNamed:name withConfiguration:sizeCfg];
    }
    image = [image imageByApplyingSymbolConfiguration:[UIImageSymbolConfiguration configurationWithHierarchicalColor:color]];

    UIImageView *glyph = (UIImageView *)[slider viewWithTag:CC26DesignTagSliderGlyph];
    if (!glyph) {
        glyph = [[UIImageView alloc] initWithFrame:CGRectMake(0.0, 0.0, 44.0, 44.0)];
        glyph.tag = CC26DesignTagSliderGlyph;
        glyph.userInteractionEnabled = NO;
        glyph.contentMode = UIViewContentModeCenter;
        [slider addSubview:glyph];
    }

    if ([slider respondsToSelector:NSSelectorFromString(@"glyphCenter")]) {
        CGPoint center = ((CGPoint (*)(id, SEL))objc_msgSend)(slider, NSSelectorFromString(@"glyphCenter"));
        glyph.center = center;
    } else {
        glyph.center = CGPointMake(CGRectGetMidX(slider.bounds), CGRectGetMidY(slider.bounds));
    }

    void (^changes)(void) = ^{ glyph.image = image; glyph.tintColor = color; glyph.alpha = 1.0; };
    if (animate && glyph.image) {
        [UIView transitionWithView:glyph
                          duration:0.13
                           options:UIViewAnimationOptionTransitionCrossDissolve | UIViewAnimationOptionBeginFromCurrentState
                        animations:changes
                        completion:nil];
    } else {
        changes();
    }
    [slider bringSubviewToFront:glyph];
}

static void (*CC26Orig_CCUIBaseSliderView_setValue_)(CCUIBaseSliderView *, SEL, float);
static void CC26Hook_CCUIBaseSliderView_setValue_(CCUIBaseSliderView *self, SEL _cmd, float value) {
    CC26Orig_CCUIBaseSliderView_setValue_(self, _cmd, value);
    if (!gEnabled) return;
    CC26DesignColorSliderGlyph((UIView *)(id)self, value, YES);
}

static void (*CC26Orig_CCUIBaseSliderView_layoutSubviews)(CCUIBaseSliderView *, SEL);
static void CC26Hook_CCUIBaseSliderView_layoutSubviews(CCUIBaseSliderView *self, SEL _cmd) {
    CC26Orig_CCUIBaseSliderView_layoutSubviews(self, _cmd);
    if (!gEnabled) return;
    float value = ((float (*)(id, SEL))objc_msgSend)((id)self, @selector(value));
    CC26DesignColorSliderGlyph((UIView *)(id)self, value, NO);
}

static void (*CC26Orig_CCUIBaseSliderView__setActiveGlyphView_)(CCUIBaseSliderView *, SEL, id);
static void CC26Hook_CCUIBaseSliderView__setActiveGlyphView_(CCUIBaseSliderView *self, SEL _cmd, id view) {
    CC26Orig_CCUIBaseSliderView__setActiveGlyphView_(self, _cmd, view);
    if (!gEnabled) return;
    float value = ((float (*)(id, SEL))objc_msgSend)((id)self, @selector(value));
    CC26DesignColorSliderGlyph((UIView *)(id)self, value, NO);
}

static void CC26InstallHooks_CC26Design__ungrouped(void) {
    CC26HookMessage(objc_getClass("CCUIBaseSliderView"), @selector(setValue:), (IMP)CC26Hook_CCUIBaseSliderView_setValue_, (IMP *)&CC26Orig_CCUIBaseSliderView_setValue_);
    CC26HookMessage(objc_getClass("CCUIBaseSliderView"), @selector(layoutSubviews), (IMP)CC26Hook_CCUIBaseSliderView_layoutSubviews, (IMP *)&CC26Orig_CCUIBaseSliderView_layoutSubviews);
    CC26HookMessage(objc_getClass("CCUIBaseSliderView"), @selector(_setActiveGlyphView:), (IMP)CC26Hook_CCUIBaseSliderView__setActiveGlyphView_, (IMP *)&CC26Orig_CCUIBaseSliderView__setActiveGlyphView_);
}

__attribute__((constructor)) static void CC26Ctor_CC26Design(void) {
    CC26InstallHooks_CC26Design__ungrouped();
}
