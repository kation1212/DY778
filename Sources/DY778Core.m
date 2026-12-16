// 项目许可见 LICENSE，第三方声明见 NOTICE。
#import "DY778LivePoints.h"
#import "DY778Enhancements.h"
#import "DY778Core.h"
#import "DY778LiveOverlays.h"
#import "DY778LiveEntryAppearance.h"
#import "DY778QuickSettings.h"
#import "DY778ToastPreferences.h"
#import "DY778LiveAnalysisDisplay.h"
#import "DY778AccountScope.h"
#import "DY778CommentColor.h"
#import <QuartzCore/QuartzCore.h>
#import "DY778ArchiveStorage.h"
#import "DY778LiveLikePolicy.h"
#import "DY778DisplayStats.h"
#import "DY778Spark.h"
#import "DY778ListClear.h"
#import <math.h>

NSString *const DY778Version = @"1.1-7";
#ifndef DY778_BUILD_TIME
#define DY778_BUILD_TIME "未记录"
#endif
NSString *const DY778BuildTime = @DY778_BUILD_TIME;
NSNotificationName const DY778PreferencesChangedNotification = @"DY778PreferencesChanged";
NSNotificationName const DY778RecallChangedNotification = @"DY778RecallChanged";
NSNotificationName const DY778RecallDetectedNotification = @"DY778RecallDetected";

NSUserDefaults *DY778Preferences(void) {
    static NSUserDefaults *preferences;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ preferences = DY778CreatePreferences(); });
    return preferences;
}
NSDictionary *DY778DefaultValues(void) {
    NSMutableDictionary *values=[@{
        @"recall.enabled": @NO, @"recall.badge": @YES, @"recall.badgeText": @"已撤回", @"recall.archiveEntry": @YES,
        @"recall.retentionDays": @0, @"recall.maxRecords": @0,
        @"recall.notifications": @NO, @"recall.notificationPreview": @NO,
        @"recall.tintBubble": @NO, @"recall.plainBubbleOnSkin": @NO, @"recall.bubbleColor": @"#4A3038", @"recall.position": @"right",
        @"edit.enabled": @NO, @"edit.badge": @YES, @"edit.badgeText": @"编辑历史", @"edit.position": @"right", @"edit.archiveEntry": @YES,
        @"edit.tintBubble": @NO, @"edit.bubbleColor": @"#3A6558",
        @"edit.notifications": @NO, @"edit.notificationPreview": @NO,
        @"edit.retentionDays": @0, @"edit.maxRecords": @0,
        @"time.enabled": @NO, @"time.format": @"HH:mm:ss", @"time.smartDate": @YES,
        @"time.fontSize": @11, @"time.color": @"#66D8C5", @"time.background": @YES,
        @"time.opacity": @0.94, @"time.position": @"right", @"time.hideOfficial": @NO,
        @"lucky.allowFollow": @NO, @"lucky.allowFanJoin": @NO, @"redEnvelope.allowOneDiamond": @NO,
        @"lucky.timing": @"immediate", @"lucky.remainingSeconds": @30, @"lucky.entrySeconds": @10,
        @"lucky.enabled": @NO, @"lucky.closeMiss": @NO, @"lucky.mode": @"confirm",
        @"lucky.autoPhrase": @NO, @"lucky.autoJoin": @YES, @"lucky.delay": @1.2,
        @"lucky.prompt": @YES, @"lucky.haptics": @NO, @"lucky.showStatus": @YES,
        @"lucky.compact": @YES, @"lucky.drawReminder": @NO, @"superLucky.drawReminder": @NO,
        @"lucky.drawReminderSeconds": @15, @"superLucky.drawReminderSeconds": @15,
        @"liveLike.enabled": @NO, @"liveLike.target": @(DY778LiveLikeDefaultTarget), @"liveLike.interval": @0.3,
        @"liveLike.pause": @1, @"liveLike.hideEffects": @NO,
        @"lamp.autoRenew": @NO,
        @"playback.stopAtEnd": @NO, @"playback.longPressEnabled": @NO, @"playback.longPressRate": @2,
        @"aiComment.enabled": @NO, @"aiComment.base": @"", @"aiComment.model": @"", @"aiComment.mode": @"frames", @"aiComment.persona": @"", @"aiComment.personaPreset": @"",
        @"aiComment.reasoningEffort": @"auto", @"aiComment.toolbarOrder": @[], @"aiComment.toolbarHidden": @[],
        @"autoPlay.enabled": @NO, @"autoPlay.recommend": @NO, @"autoPlay.search": @NO,
        @"autoPlay.profile": @NO, @"autoPlay.liveSeconds": @5, @"feed.seen.enabled": @NO,
        @"feed.lowLikes.enabled": @NO, @"feed.lowLikes.minimum": @1000,
        @"purify.enabled": @NO, @"purify.ad": @NO, @"purify.live": @NO, @"purify.shopping": @NO, @"purify.paid": @NO,
        @"purify.specialCard": @NO, @"purify.photo": @NO, @"purify.longVideo": @NO, @"purify.longVideo.minutes": @5,
        @"purify.authors": @[], @"purify.keywords": @[],
        @"mediaSave.enabled": @NO, @"mediaSave.video": @YES, @"mediaSave.images": @YES, @"mediaSave.cover": @YES,
        @"mediaSave.music": @YES, @"mediaSave.copyText": @YES, @"mediaSave.highestQuality": @YES, @"mediaSave.haptic": @YES,
        @"share.hideCreateGroup": @NO, @"messages.autoMuteNewGroups": @NO, @"messages.foldKeepNotifications": @NO,
        @"playback.blockAutoLive": @NO, @"playback.hideLiveEntryTip": @NO, @"playback.homeFullscreen": @NO, @"playback.hideNowPlaying": @NO,
        @"playback.keepHomeOnRetap": @NO, @"playback.disableHomeDoubleColumn": @NO, @"playback.disableRecommendPullRefresh": @NO,
        @"playback.defaultEnabled": @NO, @"playback.defaultRate": @1.25, @"experimental.skipAds": @NO,
        @"cache.enabled": @NO, @"cache.onLaunch": @NO, @"cache.onReturn": @NO, @"cache.maxMB": @0, @"cache.maxAgeHours": @0,
        @"seatAudience.enabled": @NO, @"seatAudience.position": @"topRight", @"seatAudience.scale": @1,
        @"seatAudience.refresh": @5, @"seatAudience.countFormat": @"exact", @"seatAudience.digitsOnly": @NO,
        @"seatAudience.fontSize": @10, @"seatAudience.backgroundColor": @"#171923",
        @"seatAudience.textColor": @"#FFFFFF", @"seatAudience.opacity": @.72,
        @"liveInfo.viewers": @NO, @"liveInfo.countFormat": @"compact", @"liveInfo.refresh": @3,
        @"liveInfo.duration": @NO, @"liveInfo.cardDuration": @NO, @"liveInfo.textColor": @"#FFFFFF",
        @"liveInfo.backgroundColor": @"#000000", @"liveInfo.opacity": @0.64, @"liveInfo.fontSize": @13,
        @"liveInfo.cardAppearance": @{@"alignment": @"center", @"order": @"viewersFirst", @"scale": @1.0},
        @"liveInfo.clockAppearance": @{},
        @"livePK.enabled": @NO, @"livePK.scale": @1, @"livePK.opacity": @.58,
        @"livePK.backgroundColor": @"#141620", @"livePK.textColor": @"#FFFFFF", @"livePK.fontSize": @10,
        @"livePK.scoreColor": @"#FFFFFF", @"livePK.scoreSize": @11,
        @"liveEntries.collect": @NO, @"liveEntries.collectDuration": @NO, @"liveEntries.snapToEdge": @YES, @"liveEntries.opacity": @.55,
        @"shareParser.hideEnabled": @NO, @"shareParser.hiddenTitles": @"", @"shareParser.customTitles": @"", @"shareParser.showParserButton": @NO, @"shareParser.endpoint": @"", @"shareParser.style": @0, @"shareParser.width": @.90, @"shareParser.height": @.84, @"shareParser.opacity": @.96,
        @"shareParser.showAuthor": @YES, @"shareParser.showAvatar": @YES, @"shareParser.showBio": @YES, @"shareParser.showVideo": @YES, @"shareParser.showCaption": @YES, @"shareParser.showViews": @YES, @"shareParser.showDate": @YES, @"shareParser.showIP": @YES, @"shareParser.showMusic": @YES,
        @"shareParser.showLikes": @YES, @"shareParser.showComments": @YES, @"shareParser.showFavorites": @YES, @"shareParser.showShares": @YES, @"shareParser.showDownloads": @YES, @"shareParser.showRecommendations": @YES,
        @"liveTools.identityOpacity": @.55, @"liveTools.schedulerOpacity": @.55,
        @"liveAnalysis.entryOpacity": @.55, @"redEnvelope.entryOpacity": @.55,
        @"lucky.entryOpacity": @.55, @"superLucky.entryOpacity": @.55,
        @"liveTools.floatingEntry": @NO, @"liveTools.longPressEntry": @YES,
        @"redEnvelope.timing": @"immediate", @"redEnvelope.remainingSeconds": @30, @"redEnvelope.entrySeconds": @10,
        @"redEnvelope.enabled": @NO, @"redEnvelope.closeMiss": @NO, @"redEnvelope.autoClaim": @NO, @"redEnvelope.showEntry": @YES,
        @"redEnvelope.delay": @1.2,
        @"quickSettings.width": @.94, @"quickSettings.height": @.85, @"quickSettings.opacity": @1,
        @"quickSettings.x": @.5, @"quickSettings.y": @.5,
        @"superLucky.timing": @"immediate", @"superLucky.remainingSeconds": @30, @"superLucky.entrySeconds": @10,
        @"superLucky.enabled": @NO, @"superLucky.closeMiss": @NO, @"superLucky.showEntry": @NO,
        @"superLucky.notifyResult": @NO, @"superLucky.haptics": @NO, @"superLucky.compact": @NO, @"superLucky.delay": @0.3,
        @"redEnvelope.haptics": @YES, @"redEnvelope.compact": @YES, @"redEnvelope.notifyResult": @YES,
        @"liveTools.defaultIdentity": @"guest", @"liveTools.cardIdentity": @NO,
        @"liveTools.cardIdentity.backgroundColor": @"", @"liveTools.cardIdentity.selectedColor": @"",
        @"liveTools.cardIdentity.textColor": @"", @"liveTools.cardIdentity.selectedTextColor": @"#FFFFFF",
        @"liveTools.cardIdentity.backgroundOpacity": @.92, @"liveTools.cardIdentity.quickHide": @YES,
        @"liveTools.identityButton": @YES, @"liveTools.ttwid": @"", @"liveTools.stealth": @NO, @"liveTools.scheduler": @NO, @"liveTools.sendMode": @0, @"liveTools.text": @"", @"liveTools.interval": @10, @"liveTools.presets": @[], @"liveTools.presetsMigrated": @NO, @"liveTools.selectedText": @"",
        @"fans.enabled": @NO, @"fans.profileLevel": @NO, @"fans.levelAppearance": @{},
        @"liveAnalysis.appearance": @{},
        @"livePoints.timing": @"immediate", @"livePoints.remainingSeconds": @30, @"livePoints.entrySeconds": @10,
        @"livePoints.enabled": @NO,
        @"livePoints.checkMinutes": @1,
        @"liveAnalysis.enabled": @NO, @"liveAnalysis.compact": @NO, @"liveAnalysis.audienceValues": @YES, @"liveAnalysis.localGiftRank": @NO,
        @"liveAnalysis.audienceDefault": @"contribution",
        @"displayStats.enabled": @NO, @"spark.enabled": @NO, @"listClear.enabled": @NO,
        @"comments.visibilityEnabled": @NO, @"comments.enabled": @NO, @"comments.publishColor": @"default",
        @"comments.presetType": @32, @"comments.presetPattern": @"all",
        @"comments.sortEnabled": @NO, @"comments.sortChoices": @{},
        @"comments.sortIconPNG": @"", @"comments.sortTransparentBackground": @NO,
        @"record.extendedDuration": @NO,
        @"profile.defaultWorks": @NO, @"privacy.disableVisitUpload": @NO, @"privacy.disableViewUpload": @NO,
        @"playbackScale.enabled": @YES, @"playbackScale.right": @1, @"playbackScale.nickname": @1, @"playbackScale.caption": @1,
        @"playback.skipAdChapters": @NO,
        @"caption.disableSearchJump": @NO,
        @"playback.upperLeftSwipe": @"tabs", @"playback.lowerLeftSwipe": @"profile",
        @"playback.splitHorizontalSwipe": @NO, @"playback.pinchLock": @NO, @"playback.tabBarStyle": @0, @"playback.audioBoost": @0,
        @"playback.backgroundMix": @NO,
        @"tabLabels.hideBadges": @NO, @"tabLabels.enabled": @NO, @"tabLabels.hideAll": @YES, @"tabLabels.rules": @{},
        @"account.quickSwitch": @NO,
        @"comments.colorSymbols": DY778CommentDefaultSymbols(),
        @"comments.colorSample": @"",
        @"confirm.like": @NO, @"confirm.favorite": @NO, @"confirm.follow": @NO,
        @"confirm.commentLike": @NO, @"confirm.commentDislike": @NO,
        @"appearance": @"system", @"accent": @"#55CDB9"
    } mutableCopy];
    [values addEntriesFromDictionary:DY778QuickSettingsDefaultValues()];
    [values addEntriesFromDictionary:DY778ToastDefaultValues()];
    for (NSDictionary *entry in DY778LiveEntryAppearanceItems()) values[DY778LiveEntryScaleKey(entry[@"key"])]=@1;
    [values addEntriesFromDictionary:DY778LADisplayDefaultValues()];
    return values.copy;
}
void DY778RegisterDefaults(void) {
    id oldSymbols=[DY778Preferences() objectForKey:@"comments.colorSymbols"];

    if ([oldSymbols isEqual:@[@{@"open":@"【",@"close":@"】",@"type":@1}]])
        [DY778Preferences() removeObjectForKey:@"comments.colorSymbols"];

    [DY778Preferences() removeObjectForKey:@"superLucky.autoFollow"];
    [DY778Preferences() removeObjectForKey:@"redEnvelope.mode"];
    [DY778Preferences() removeObjectForKey:@"redEnvelope.prompt"];
    NSUserDefaults *prefs=DY778Preferences();
    [prefs removeObjectForKey:@"lamp.autoLight"];
    [prefs registerDefaults:DY778DefaultValues()];

    if ([prefs boolForKey:@"autoPlay.enabled"] && [prefs boolForKey:@"playback.stopAtEnd"])
        [prefs setBool:NO forKey:@"playback.stopAtEnd"];
    NSString *commentMode=[DY778Preferences() stringForKey:@"comments.publishColor"];
    if (![@[@"default",@"symbols",@"preset"] containsObject:commentMode ?: @""])
        [prefs setObject:@"default" forKey:@"comments.publishColor"];
    if (![@[@"contribution",@"original",@"local"] containsObject:[prefs objectForKey:@"liveAnalysis.audienceDefault"] ?: @""])
        [prefs setObject:@"contribution" forKey:@"liveAnalysis.audienceDefault"];
    if (![@[@32,@36,@14,@22,@23,@31] containsObject:[prefs objectForKey:@"comments.presetType"] ?: @""])
        [prefs setObject:@32 forKey:@"comments.presetType"];
    if (![[DY778CommentPresetPatterns() valueForKey:@"id"] containsObject:[prefs objectForKey:@"comments.presetPattern"] ?: @""])
        [prefs setObject:@"all" forKey:@"comments.presetPattern"];
}
void DY778ResetSettings(void) {
    for (NSString *key in DY778DefaultValues()) [DY778Preferences() removeObjectForKey:key];
    for (NSString *key in @[@"fansCheckin.accounts", @"comments.sortIconPNG.light", @"comments.sortIconPNG.dark", @"comments.sortTransparentBackground.light", @"comments.sortTransparentBackground.dark", @"edit.disabledConversations", @"recall.disabledConversations", @"recall.enableNoticeShown", @"lucky.cardX", @"lucky.cardY", @"redEnvelope.cardX", @"redEnvelope.cardY",
        @"liveTools.identityPosition.portrait", @"liveTools.identityPosition.landscape",
        @"liveTools.schedulerPosition.portrait", @"liveTools.schedulerPosition.landscape",
        @"liveEntries.collectionPosition.portrait", @"liveEntries.collectionPosition.landscape",
        @"liveAnalysis.panelPosition.portrait", @"liveAnalysis.panelPosition.landscape",
        @"redEnvelope.entryPosition.portrait", @"redEnvelope.entryPosition.landscape",
        @"superLucky.entryPosition.portrait", @"superLucky.entryPosition.landscape", @"liveAnalysis.entryPosition.portrait", @"liveAnalysis.entryPosition.landscape"])
        [DY778Preferences() removeObjectForKey:key];
    DY778RegisterDefaults();
    DY778ResetEnhancementSettings();
    DY778ResetLivePreviewPosition();
    DY778ResetDisplayStats();
    DY778ResetSpark();
    DY778ResetListClear();
    dispatch_async(dispatch_get_main_queue(), ^{
        [NSNotificationCenter.defaultCenter postNotificationName:DY778PreferencesChangedNotification object:nil];
    });
}
BOOL DY778Bool(NSString *key) { return [DY778Preferences() boolForKey:key]; }
double DY778Number(NSString *key) { return [DY778Preferences() doubleForKey:key]; }
NSString *DY778String(NSString *key) {
    id value = [DY778Preferences() objectForKey:key];
    return [value isKindOfClass:NSString.class] ? value : @"";
}
static NSString *DY778NormalizeMarker(NSString *value, NSString *fallback) {
    if (![value isKindOfClass:NSString.class]) return fallback;
    NSArray *parts = [value componentsSeparatedByCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    NSString *singleLine = [[parts filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"length > 0"]] componentsJoinedByString:@" "];
    NSMutableString *text = [NSMutableString string]; __block NSUInteger count = 0;
    [singleLine enumerateSubstringsInRange:NSMakeRange(0, singleLine.length) options:NSStringEnumerationByComposedCharacterSequences usingBlock:^(NSString *part, NSRange range, NSRange enclosing, BOOL *stop) {
        if (count++ == 12) { *stop = YES; return; }
        [text appendString:part];
    }];
    return text.length ? text : fallback;
}
NSString *DY778RecallMarkerText(void) { return DY778NormalizeMarker(DY778String(@"recall.badgeText"), @"已撤回"); }
NSString *DY778EditMarkerText(void) { return DY778NormalizeMarker(DY778String(@"edit.badgeText"), @"编辑历史"); }
void DY778Set(NSString *key, id value) {
    if (!key.length) return;

    if ([value respondsToSelector:@selector(boolValue)] && [value boolValue]) {
        if ([key isEqual:@"autoPlay.enabled"]) [DY778Preferences() setBool:NO forKey:@"playback.stopAtEnd"];
        else if ([key isEqual:@"playback.stopAtEnd"]) [DY778Preferences() setBool:NO forKey:@"autoPlay.enabled"];
    }
    if ([key isEqual:@"messages.autoMuteNewGroups"] && [value boolValue] && !DY778Bool(key))
        [DY778Preferences() setDouble:NSDate.date.timeIntervalSince1970 forKey:@"messages.newGroupMute.since"];
    if ([key isEqualToString:@"redEnvelope.enabled"])
        [DY778Preferences() setBool:[value boolValue] forKey:@"redEnvelope.autoClaim"];
    if ([key isEqualToString:@"liveLike.target"]) {
        if (![value respondsToSelector:@selector(doubleValue)]) return;
        value = @(DY778LiveLikeTarget([value doubleValue]));
    }
    if ([key isEqualToString:@"liveLike.interval"]) {
        if (![value respondsToSelector:@selector(doubleValue)]) return;
        value = @(DY778LiveLikeInterval([value doubleValue]));
    }
    if ([key isEqualToString:@"liveLike.pause"]) {
        if (![value respondsToSelector:@selector(doubleValue)]) return;
        value = @(DY778LiveLikePause([value doubleValue]));
    }
    NSDictionary *ranges = @{@"liveTools.cardIdentity.backgroundOpacity": @[@0,@1], @"liveEntries.opacity": @[@0.25, @1], @"liveInfo.refresh": @[@2, @10], @"liveInfo.fontSize": @[@11,@19], @"liveInfo.opacity": @[@0.15,@1], @"time.fontSize": @[@9, @17], @"time.opacity": @[@0.35, @1],
        @"liveTools.identityOpacity": @[@.25,@1], @"liveTools.schedulerOpacity": @[@.25,@1],
        @"liveAnalysis.entryOpacity": @[@.25,@1], @"redEnvelope.entryOpacity": @[@.25,@1],
        @"lucky.entryOpacity": @[@.25,@1], @"superLucky.entryOpacity": @[@.25,@1],
        @"seatAudience.refresh": @[@2,@10], @"seatAudience.scale": @[@.75,@1.5], @"seatAudience.fontSize": @[@8,@16], @"seatAudience.opacity": @[@0,@1],
        @"livePK.scale": @[@.75,@1.5], @"livePK.opacity": @[@0,@1],
        @"livePK.fontSize": @[@8,@15], @"livePK.scoreSize": @[@8,@15],
        @"quickSettings.width": @[@.72,@1], @"quickSettings.height": @[@.50,@1], @"quickSettings.opacity": @[@.35,@1],
        @"quickSettings.x": @[@0,@1], @"quickSettings.y": @[@0,@1],
        @"shareParser.width": @[@.72,@.94], @"shareParser.height": @[@.65,@.95], @"shareParser.opacity": @[@.65,@1],
        @"lucky.delay": @[@0.5, @5], @"redEnvelope.delay": @[@0, @5], @"superLucky.delay": @[@0, @5], @"recall.retentionDays": @[@0, @36500],
        @"recall.maxRecords": @[@0, @10000000], @"edit.retentionDays": @[@0, @36500], @"edit.maxRecords": @[@0, @10000000],
        @"playback.longPressRate": @[@1, @3], @"playback.defaultRate": @[@1, @3], @"liveTools.interval": @[@3, @600],
        @"cache.maxMB": @[@0, @1048576], @"cache.maxAgeHours": @[@0, @876000]};
    NSArray *range = [key hasPrefix:@"liveEntries.iconScale."] ? @[@.5,@1.5] : ranges[key];
    if (range && [value respondsToSelector:@selector(doubleValue)]) {
        double number = [value doubleValue];
        if (!isfinite(number)) return;
        value = @(MIN([range[1] doubleValue], MAX([range[0] doubleValue], number)));
    }
    if ([key isEqual:@"feed.lowLikes.minimum"]) {
        if (![value respondsToSelector:@selector(doubleValue)]) return;
        double n=[value doubleValue];
        if (!isfinite(n) || n<1 || n>1000000000 || floor(n)!=n) return;
        value=@((NSUInteger)n);
    }
    if ([key isEqual:@"playback.tabBarStyle"] && ![@[@0,@1,@2] containsObject:value]) value=@0;
    if ([key isEqual:@"seatAudience.refresh"] && [value isKindOfClass:NSNumber.class]) value=@(round([value doubleValue]));
    if ([key isEqual:@"playback.audioBoost"]) {
        if (![value respondsToSelector:@selector(doubleValue)]) return;
        double gain=[value doubleValue];
        if (!isfinite(gain) || (gain!=0 && (gain<30 || gain>300 || floor(gain)!=gain))) return;
        value=@((NSUInteger)gain);
    }
    if ([key isEqual:@"playback.longPressRate"] || [key isEqual:@"playback.defaultRate"]) value = @(round([value doubleValue] * 100) / 100);
    if ([key isEqual:@"recall.badgeText"]) value = DY778NormalizeMarker(value, @"已撤回");
    if ([key isEqual:@"edit.badgeText"]) value = DY778NormalizeMarker(value, @"编辑历史");
    if (value) [DY778Preferences() setObject:value forKey:key];
    else [DY778Preferences() removeObjectForKey:key];
    dispatch_async(dispatch_get_main_queue(), ^{
        [NSNotificationCenter.defaultCenter postNotificationName:DY778PreferencesChangedNotification
                                                        object:nil userInfo:@{@"key": key}];
    });
}
id DY778Read(id object, NSString *key) {
    if (!object || object == NSNull.null || !key.length) return nil;
    if ([object isKindOfClass:NSDictionary.class]) return object[key] == NSNull.null ? nil : object[key];
    // KVC 会正确装箱标量访问器；不要解引用任意对象 ivar。
    SEL selector = NSSelectorFromString(key);
    NSString *getter = [@"is" stringByAppendingString:[key stringByReplacingCharactersInRange:NSMakeRange(0, 1)
                                                                                   withString:[[key substringToIndex:1] uppercaseString]]];
    if (![object respondsToSelector:selector] && ![object respondsToSelector:NSSelectorFromString(getter)]) return nil;
    @try { id result = [object valueForKey:key]; return result == NSNull.null ? nil : result; }
    @catch (__unused NSException *exception) { return nil; }
}
BOOL DY778Write(id object, NSString *key, id value) {
    if (!object || !key.length) return NO;
    @try { [object setValue:value forKey:key]; return YES; }
    @catch (__unused NSException *exception) { return NO; }
}
NSString *DY778Identifier(id value) {
    if ([value isKindOfClass:NSString.class]) return [value length] ? value : nil;
    if ([value isKindOfClass:NSNumber.class]) return [value stringValue];
    return nil;
}
NSString *DY778CurrentAccountID(void) {
    return DY778AccountScopeCurrentID();
}
BOOL DY778Hook(Class cls, SEL selector, IMP replacement, IMP *original) {
    if (!cls || !selector || !replacement || !original) return NO;
    static NSObject *installationLock; static dispatch_once_t once;
    dispatch_once(&once,^{ installationLock=[NSObject new]; });
    @synchronized (installationLock) {
        Method method = class_getInstanceMethod(cls, selector);
        if (!method) return NO;
        IMP previous = method_getImplementation(method);
        if (previous == replacement) return YES;
        *original = previous;
        // 先在子类上添加方法：直接替换继承来的 Method 会改到父类。
        if (!class_addMethod(cls, selector, replacement, method_getTypeEncoding(method)))
            method_setImplementation(class_getInstanceMethod(cls, selector), replacement);
        return YES;
    }
}
static NSMutableDictionary *DY778HookResults(void) {
    static NSMutableDictionary *results; static dispatch_once_t once;
    dispatch_once(&once, ^{ results = [NSMutableDictionary new]; });
    return results;
}
void DY778RecordHook(NSString *name, BOOL installed) {
    if (!name) return;
    @synchronized (DY778HookResults()) { DY778HookResults()[name] = @(installed); }
}
NSDictionary *DY778HookReport(void) {
    @synchronized (DY778HookResults()) { return [DY778HookResults() copy]; }
}
UIWindow *DY778ActiveWindow(void) {
    UIWindow *candidate = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class] || scene.activationState != UISceneActivationStateForegroundActive) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
            if (window.hidden || window.alpha < .01 || window.windowLevel != UIWindowLevelNormal || !window.rootViewController) continue;
            if (window.isKeyWindow) return window;
            candidate = window;
        }
    }
    if (candidate) return candidate;
    for (UIWindow *window in UIApplication.sharedApplication.windows) {
        if (window.windowScene || window.hidden || window.alpha<.01 || window.windowLevel!=UIWindowLevelNormal || !window.rootViewController) continue;
        if (window.isKeyWindow) return window;
        candidate=window;
    }
    return candidate;
}
static UIViewController *DY778FrontController(UIViewController *controller) {
    for (NSUInteger depth = 0; controller && depth < 20; depth++) {
        UIViewController *next;
        if (controller.presentedViewController && !controller.presentedViewController.isBeingDismissed)
            next = controller.presentedViewController;
        else if ([controller isKindOfClass:UINavigationController.class]) next = ((UINavigationController *)controller).visibleViewController;
        else if ([controller isKindOfClass:UITabBarController.class]) next = ((UITabBarController *)controller).selectedViewController;
        else break;
        if (!next || next == controller) break;
        controller = next;
    }
    return controller;
}
UIViewController *DY778TopController(void) { return DY778FrontController(DY778ActiveWindow().rootViewController); }
UIUserInterfaceStyle DY778InterfaceStyle(void) {
    NSString *choice = DY778String(@"appearance");
    if ([choice isEqualToString:@"light"]) return UIUserInterfaceStyleLight;
    if ([choice isEqualToString:@"dark"]) return UIUserInterfaceStyleDark;
    Class cls = NSClassFromString(@"AWEUIThemeManager");
    SEL selector = NSSelectorFromString(@"isLightTheme");
    Method method = class_getClassMethod(cls, selector);
    if (method) {
        NSMethodSignature *signature = [NSMethodSignature signatureWithObjCTypes:method_getTypeEncoding(method)];
        if (signature.numberOfArguments == 2 && strchr("Bc", signature.methodReturnType[0]))
            return ((BOOL (*)(id, SEL))objc_msgSend)(cls, selector) ? UIUserInterfaceStyleLight : UIUserInterfaceStyleDark;
    }
    return DY778ActiveWindow().traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? UIUserInterfaceStyleDark : UIUserInterfaceStyleLight;
}
UIColor *DY778ColorFromHex(NSString *hex, UIColor *fallback) {
    if (![hex isKindOfClass:NSString.class]) return fallback;
    NSString *clean = [hex hasPrefix:@"#"] ? [hex substringFromIndex:1] : hex;
    if (clean.length != 6) return fallback;
    NSCharacterSet *invalid = [[NSCharacterSet characterSetWithCharactersInString:@"0123456789abcdefABCDEF"] invertedSet];
    if ([clean rangeOfCharacterFromSet:invalid].location != NSNotFound) return fallback;
    unsigned int value = 0; if (![[NSScanner scannerWithString:clean] scanHexInt:&value]) return fallback;
    return [UIColor colorWithRed:((value >> 16) & 255) / 255. green:((value >> 8) & 255) / 255. blue:(value & 255) / 255. alpha:1];
}
UIColor *DY778Accent(void) {
    UIColor *base = DY778ColorFromHex(DY778String(@"accent"), UIColor.systemTealColor);
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *trait) {
        CGFloat r, g, b, a; [base getRed:&r green:&g blue:&b alpha:&a];
        if (trait.userInterfaceStyle != UIUserInterfaceStyleDark && (.2126*r + .7152*g + .0722*b) > .5) {
            r *= .58; g *= .58; b *= .58;
        }
        return [UIColor colorWithRed:r green:g blue:b alpha:1];
    }];
}
UIColor *DY778Background(void) {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *trait) {
        return trait.userInterfaceStyle == UIUserInterfaceStyleDark ?
            [UIColor colorWithRed:.055 green:.064 blue:.075 alpha:1] :
            [UIColor colorWithRed:.951 green:.965 blue:.966 alpha:1];
    }];
}
UIColor *DY778AccentForeground(void) {
    UIColor *accent = DY778Accent();
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *trait) {
        CGFloat r=0, g=0, b=0, a=1; [[accent resolvedColorWithTraitCollection:trait] getRed:&r green:&g blue:&b alpha:&a];
        double (^linear)(double) = ^double(double value) { return value<=.04045 ? value/12.92 : pow((value+.055)/1.055,2.4); };
        double luminance=.2126*linear(r)+.7152*linear(g)+.0722*linear(b);
        return luminance>.179 ? UIColor.blackColor : UIColor.whiteColor;
    }];
}
UIColor *DY778CardBackground(void) {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *trait) {
        return trait.userInterfaceStyle == UIUserInterfaceStyleDark ?
            [UIColor colorWithRed:.105 green:.119 blue:.13 alpha:1] : UIColor.whiteColor;
    }];
}
@interface DY778NavigationController : UINavigationController <UINavigationControllerDelegate, UIGestureRecognizerDelegate, UIViewControllerTransitioningDelegate>
@property(nonatomic) BOOL changingPage;
@property(nonatomic) BOOL embeddedQuickSettings;
@property(nonatomic, weak) UIViewController *quickSwipePage;
@property(nonatomic) BOOL quickReturning;
@property(nonatomic, strong) UIPanGestureRecognizer *rootBackGesture;
@property(nonatomic, strong) UIPercentDrivenInteractiveTransition *returnInteraction;
- (void)dy778_prepareController:(UIViewController *)controller;
- (void)dy778_back:(UIButton *)sender;
@end

void DY778StyleController(UIViewController *controller) {
    controller.overrideUserInterfaceStyle = DY778InterfaceStyle();
    UINavigationController *navigation=controller.navigationController;
    BOOL embedded=[navigation isKindOfClass:DY778NavigationController.class] && ((DY778NavigationController *)navigation).embeddedQuickSettings;
    controller.edgesForExtendedLayout = embedded ? UIRectEdgeBottom : UIRectEdgeNone;
    controller.extendedLayoutIncludesOpaqueBars = embedded;
    if (embedded && [controller.view isKindOfClass:UITableView.class]) {
        UITableView *table=(UITableView *)controller.view;
        table.contentInsetAdjustmentBehavior=UIScrollViewContentInsetAdjustmentNever;
        table.automaticallyAdjustsScrollIndicatorInsets=NO;
    }
    controller.navigationItem.backButtonTitle = @"返回";
    controller.view.backgroundColor = DY778Background();
    controller.view.opaque = YES; controller.view.clipsToBounds = YES;
    controller.view.tintColor = DY778Accent();
    UINavigationBarAppearance *appearance = [UINavigationBarAppearance new];
    [appearance configureWithOpaqueBackground];
    appearance.backgroundColor = DY778Background();
    appearance.shadowColor = UIColor.clearColor;
    appearance.titleTextAttributes = @{NSForegroundColorAttributeName: UIColor.labelColor};
    appearance.largeTitleTextAttributes = @{NSForegroundColorAttributeName: UIColor.labelColor};
    controller.navigationItem.standardAppearance = appearance;
    controller.navigationItem.scrollEdgeAppearance = appearance;
    controller.navigationItem.compactAppearance = appearance;
    controller.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;
    [controller setNeedsStatusBarAppearanceUpdate];
}
@interface DY778ReturnTransition : NSObject <UIViewControllerAnimatedTransitioning>
@property(nonatomic, copy) dispatch_block_t onCompletion;
@property(nonatomic) BOOL quick;
@property(nonatomic,strong) UIViewPropertyAnimator *animation;
@end
@implementation DY778ReturnTransition
- (NSTimeInterval)transitionDuration:(id<UIViewControllerContextTransitioning>)context {
    return UIAccessibilityIsReduceMotionEnabled() ? .18 : self.quick ? .40 : .35;
}
- (void)animateTransition:(id<UIViewControllerContextTransitioning>)context {
    id<UIViewImplicitlyAnimating> animation=[self interruptibleAnimatorForTransition:context];
    if (animation.state==UIViewAnimatingStateInactive) [animation startAnimation];
}
- (id<UIViewImplicitlyAnimating>)interruptibleAnimatorForTransition:(id<UIViewControllerContextTransitioning>)context {
    if (self.animation) return self.animation;
    UIViewController *from = [context viewControllerForKey:UITransitionContextFromViewControllerKey];
    UIViewController *to = [context viewControllerForKey:UITransitionContextToViewControllerKey];
    UIView *container = context.containerView;
    UIView *outgoing = [context viewForKey:UITransitionContextFromViewKey] ?: from.view;
    UIView *incoming = [context viewForKey:UITransitionContextToViewKey] ?: to.view;
    CGRect destination = [context finalFrameForViewController:to];
    if (CGRectIsEmpty(destination)) destination = container.bounds;
    CGAffineTransform savedIncoming = incoming.transform, savedOutgoing = outgoing.transform;
    incoming.frame = destination;
    [container insertSubview:incoming belowSubview:outgoing];
    [incoming layoutIfNeeded];
    CGFloat width = MAX(CGRectGetWidth(container.bounds), CGRectGetWidth(destination));
    incoming.transform = CGAffineTransformTranslate(savedIncoming, -width * .25, 0);
    UIView *shade = [[UIView alloc] initWithFrame:container.bounds];
    shade.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    shade.backgroundColor = UIColor.blackColor; shade.alpha = .12;
    shade.userInteractionEnabled = NO; [container insertSubview:shade belowSubview:outgoing];
    UIViewAnimationCurve curve=context.isInteractive ? UIViewAnimationCurveLinear : UIViewAnimationCurveEaseOut;
    self.animation=[[UIViewPropertyAnimator alloc] initWithDuration:[self transitionDuration:context] curve:curve animations:^{
        incoming.transform = savedIncoming;
        outgoing.transform = CGAffineTransformTranslate(savedOutgoing, width, 0);
        shade.alpha = 0;
    }];
    __weak typeof(self) weakSelf=self;

    dispatch_block_t finish=self.onCompletion;
    [self.animation addCompletion:^(__unused UIViewAnimatingPosition position) {
        BOOL cancelled = context.transitionWasCancelled;
        [shade removeFromSuperview];
        incoming.transform = savedIncoming; outgoing.transform = savedOutgoing;
        [context completeTransition:!cancelled];
        weakSelf.animation=nil;
        if (finish) finish();
    }];
    return self.animation;
}
@end

@implementation DY778NavigationController

- (UITabBarController *)tabBarController {
    return self.embeddedQuickSettings ? nil : [super tabBarController];
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    if (!self.embeddedQuickSettings || self.transitionCoordinator) return;
    UIView *table=self.topViewController.viewIfLoaded;
    if (![table isKindOfClass:UITableView.class] || ![table isDescendantOfView:self.view]) return;

    UIView *chain[12]; NSUInteger depth=0;
    for (UIView *v=table; v && v!=self.view; v=v.superview) {
        if (depth==12) return;
        chain[depth++]=v;
    }
    while (depth) {
        UIView *v=chain[--depth];
        CGRect viewport=[self.view convertRect:self.view.bounds toView:v.superview];
        CGRect frame=v.frame;
        if (fabs(frame.size.width-viewport.size.width)>1 || fabs(CGRectGetMinX(viewport)-CGRectGetMinX(frame))>1) break;
        CGFloat height=CGRectGetMaxY(viewport)-CGRectGetMinY(frame);
        if (height>0 && fabs(height-frame.size.height)>.5 && (v==table || height>frame.size.height)) {
            frame.size.height=height; v.frame=frame;
        }
    }
}
- (void)viewDidLoad {
    [super viewDidLoad]; self.delegate = self;
    self.navigationBarHidden = NO; self.navigationBar.translucent = NO; self.navigationBar.tintColor = DY778Accent();
    self.view.backgroundColor = DY778Background(); self.view.opaque = YES; self.view.clipsToBounds = YES;
    self.navigationBar.backgroundColor = DY778Background(); self.navigationBar.prefersLargeTitles = NO;
    self.interactivePopGestureRecognizer.enabled = NO;
    self.transitioningDelegate = self;
    self.rootBackGesture = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(dy778_rootBack:)];
    self.rootBackGesture.maximumNumberOfTouches = 1; self.rootBackGesture.delegate = self;
    [self.view addGestureRecognizer:self.rootBackGesture];
}
- (UIViewController *)childViewControllerForStatusBarStyle { return self.topViewController; }
- (void)dy778_prepareController:(UIViewController *)controller {
    controller.overrideUserInterfaceStyle = DY778InterfaceStyle();
    [controller loadViewIfNeeded]; DY778StyleController(controller);
    UIButton *back = [UIButton buttonWithType:UIButtonTypeSystem];
    [back setTitle:@"返回" forState:UIControlStateNormal];
    [back setImage:[UIImage systemImageNamed:@"chevron.backward" withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:17 weight:UIImageSymbolWeightSemibold]] forState:UIControlStateNormal];
    back.titleLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    back.titleLabel.adjustsFontForContentSizeCategory = YES; back.tintColor = DY778Accent();
    back.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeading;
    back.contentEdgeInsets = UIEdgeInsetsMake(0, 0, 0, 12); back.titleEdgeInsets = UIEdgeInsetsMake(0, 6, 0, -6);
    back.accessibilityLabel = @"返回上一层";
    [back addTarget:self action:@selector(dy778_back:) forControlEvents:UIControlEventTouchUpInside];
    CGFloat width = MAX(74, ceil([@"返回" sizeWithAttributes:@{NSFontAttributeName:back.titleLabel.font}].width) + 36);
    back.frame = CGRectMake(0, 0, width, 44);
    controller.navigationItem.hidesBackButton = YES;
    controller.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithCustomView:back];
}
- (void)dy778_back:(UIButton *)sender {
    UIViewController *page = self.topViewController;
    if (!page || (sender && page.navigationItem.leftBarButtonItem.customView != sender)) return;
    if (self.quickReturning || self.presentedViewController || (!self.embeddedQuickSettings && (self.changingPage || self.transitionCoordinator))) return;
    [self.view endEditing:YES];
    if (self.viewControllers.count > 1) {
        self.quickReturning=self.embeddedQuickSettings;
        if (![self popViewControllerAnimated:YES]) self.quickReturning=NO;
    }
    else if (self.embeddedQuickSettings) DY778CloseQuickCard(self);
    else [self dismissViewControllerAnimated:YES completion:nil];
}
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gestureRecognizer {
    if (self.quickReturning || self.presentedViewController || (!self.embeddedQuickSettings && (self.changingPage || self.transitionCoordinator))) return NO;
    if (gestureRecognizer == self.rootBackGesture) {
        CGPoint velocity = [self.rootBackGesture velocityInView:self.view];
        if (self.embeddedQuickSettings) {
            CGPoint delta=[self.rootBackGesture translationInView:self.view];

            if (fabs(delta.x)+fabs(delta.y)>=6 || fabs(velocity.x)+fabs(velocity.y)<10) velocity=delta;
        }
        return (self.viewControllers.count > 1 || self.presentingViewController != nil || DY778QuickOwnsController(self)) && velocity.x > 0 && fabs(velocity.x) > fabs(velocity.y);
    }
    return self.viewControllers.count > 1;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gesture shouldReceiveTouch:(UITouch *)touch {
    if (gesture != self.rootBackGesture) return YES;
    for (UIView *view = touch.view; view && view != self.view; view = view.superview) {
        if ([view isKindOfClass:UITextView.class]) {
            UITextView *text=(UITextView *)view;
            if (!self.embeddedQuickSettings || text.editable || (text.selectable && text.selectedRange.length)) return NO;
        }
        if ([view isKindOfClass:UIControl.class]) {
            if (!self.embeddedQuickSettings) return NO;

            if ([view isKindOfClass:UISwitch.class] || [view isKindOfClass:UISlider.class] ||
                [view isKindOfClass:UISegmentedControl.class] || [view isKindOfClass:UITextField.class] ||
                [view isKindOfClass:UIStepper.class]) return NO;
            if (![view isKindOfClass:UIButton.class] && view.bounds.size.width<self.view.bounds.size.width*.40) return NO;
        }
        if ([view isKindOfClass:UIScrollView.class]) {
            UIScrollView *scroll = (UIScrollView *)view;
            if (scroll.isZooming) return NO;
            if (self.embeddedQuickSettings && ([scroll isKindOfClass:UITableView.class] ||
                scroll.contentSize.width<=scroll.bounds.size.width+1)) continue;
            if (scroll.contentSize.width > scroll.bounds.size.width - scroll.adjustedContentInset.left - scroll.adjustedContentInset.right + 1) return NO;
        }
    }
    return YES;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gesture shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    if (gesture != self.rootBackGesture || ![other.view isKindOfClass:UIScrollView.class]) return NO;
    UIScrollView *scroll = (UIScrollView *)other.view;
    if (self.embeddedQuickSettings && [scroll isKindOfClass:UITableView.class]) return NO;
    return other == scroll.panGestureRecognizer && [scroll isDescendantOfView:self.view] &&
        scroll.contentSize.width <= scroll.bounds.size.width - scroll.adjustedContentInset.left - scroll.adjustedContentInset.right + 1;
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gesture shouldBeRequiredToFailByGestureRecognizer:(UIGestureRecognizer *)other {
    if (!self.embeddedQuickSettings || gesture!=self.rootBackGesture || ![other.view isKindOfClass:UIScrollView.class]) return NO;
    UIScrollView *scroll=(UIScrollView *)other.view;
    return other==scroll.panGestureRecognizer && [scroll isDescendantOfView:self.view] &&
        ([scroll isKindOfClass:UITableView.class] || scroll.contentSize.width<=scroll.bounds.size.width+1);
}
- (void)dy778_rootBack:(UIPanGestureRecognizer *)gesture {
    CGFloat width = MAX(1, CGRectGetWidth(self.view.bounds));
    CGFloat progress = MIN(1, MAX(0, [gesture translationInView:self.view].x / width));

    if (self.embeddedQuickSettings && !self.returnInteraction && (self.viewControllers.count<=1 || self.quickSwipePage)) {
        if (gesture.state == UIGestureRecognizerStateBegan) self.quickSwipePage = self.topViewController;
        else if (gesture.state == UIGestureRecognizerStateEnded || gesture.state == UIGestureRecognizerStateFailed || gesture.state == UIGestureRecognizerStateCancelled) {
            UIViewController *page = self.quickSwipePage;
            self.quickSwipePage = nil;
            CGFloat velocity = [gesture velocityInView:self.view].x;
            if (gesture.state == UIGestureRecognizerStateEnded && page && page == self.topViewController &&
                velocity > -120 && progress + velocity / width * .20 > .45) [self dy778_back:nil];
        }
        return;
    }
    if (gesture.state == UIGestureRecognizerStateBegan) {
        [self.view endEditing:YES];
        self.returnInteraction = [UIPercentDrivenInteractiveTransition new];
        self.returnInteraction.completionCurve = UIViewAnimationCurveEaseOut;
        if (self.viewControllers.count > 1) {
            self.quickReturning=self.embeddedQuickSettings;
            if (![self popViewControllerAnimated:YES]) { self.quickReturning=NO; self.returnInteraction=nil; }
            else [self.returnInteraction updateInteractiveTransition:progress];
        }
        else [self dismissViewControllerAnimated:YES completion:nil];
    } else if (gesture.state == UIGestureRecognizerStateChanged) {
        [self.returnInteraction updateInteractiveTransition:progress];
    } else if (gesture.state == UIGestureRecognizerStateEnded || gesture.state == UIGestureRecognizerStateCancelled || gesture.state == UIGestureRecognizerStateFailed) {
        CGFloat velocity = [gesture velocityInView:self.view].x;
        CGFloat projected = progress + velocity / width * .20;
        BOOL commit=self.embeddedQuickSettings ? (progress*width>=MIN(64,width*.18) ||
            (progress*width>=12 && velocity>155 && projected>.16)) : projected>.45;
        if (self.embeddedQuickSettings) {

            CGFloat remaining=commit ? 1-progress : progress;
            self.returnInteraction.completionSpeed=MIN(1.12,MAX(.45,.40*remaining/(commit ? .26 : .17)));
        } else self.returnInteraction.completionSpeed=MIN(1.4,MAX(.7,fabs(velocity)/width));
        if (gesture.state == UIGestureRecognizerStateEnded && velocity > -120 && commit)
            [self.returnInteraction finishInteractiveTransition];
        else [self.returnInteraction cancelInteractiveTransition];
        self.returnInteraction = nil;
    }
}
- (id<UIViewControllerAnimatedTransitioning>)navigationController:(UINavigationController *)navigationController animationControllerForOperation:(UINavigationControllerOperation)operation fromViewController:(UIViewController *)from toViewController:(UIViewController *)to {
    if (operation!=UINavigationControllerOperationPop) return nil;
    DY778ReturnTransition *animator=[DY778ReturnTransition new];
    animator.quick=self.embeddedQuickSettings;
    if (self.quickReturning) {
        __weak typeof(self) weakSelf=self;
        animator.onCompletion=^{

            DY778NavigationController *nav=weakSelf;
            nav.quickReturning=NO;
            [nav.view setNeedsLayout]; [nav.parentViewController.view setNeedsLayout];
        };
    }
    return animator;
}
- (id<UIViewControllerInteractiveTransitioning>)navigationController:(UINavigationController *)navigationController interactionControllerForAnimationController:(id<UIViewControllerAnimatedTransitioning>)animator {
    return self.returnInteraction;
}
- (id<UIViewControllerAnimatedTransitioning>)animationControllerForDismissedController:(UIViewController *)dismissed {
    return [DY778ReturnTransition new];
}
- (id<UIViewControllerInteractiveTransitioning>)interactionControllerForDismissal:(id<UIViewControllerAnimatedTransitioning>)animator {
    return self.returnInteraction;
}
- (void)navigationController:(UINavigationController *)navigationController willShowViewController:(UIViewController *)controller animated:(BOOL)animated {
    self.changingPage = animated;
    [self setNavigationBarHidden:NO animated:NO]; [self dy778_prepareController:controller];
}
- (void)navigationController:(UINavigationController *)navigationController didShowViewController:(UIViewController *)controller animated:(BOOL)animated {
    self.changingPage = NO;
    if (self.quickReturning) {
        self.quickReturning=NO;
        [self.view setNeedsLayout];
        [self.parentViewController.view setNeedsLayout];
    }
}
@end
void DY778AfterAlertDismissal(UIAlertController *alert, dispatch_block_t action) {
    if (!action) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!alert.presentingViewController) { action(); return; }
        id<UIViewControllerTransitionCoordinator> transition=alert.transitionCoordinator;
        if (alert.isBeingDismissed && [transition animateAlongsideTransition:nil completion:^(id<UIViewControllerTransitionCoordinatorContext> context) {
            if (!context.isCancelled) action();
        }]) return;
        [alert dismissViewControllerAnimated:YES completion:action];
    });
}
UIViewController *DY778QuickNavigationController(void) {
    UIViewController *settings=DY778SettingsController();
    DY778NavigationController *navigation=[[DY778NavigationController alloc] initWithRootViewController:settings];
    navigation.overrideUserInterfaceStyle=DY778InterfaceStyle();
    navigation.embeddedQuickSettings=YES;
    navigation.edgesForExtendedLayout=UIRectEdgeBottom;
    navigation.extendedLayoutIncludesOpaqueBars=YES;
    navigation.definesPresentationContext=YES;
    [navigation loadViewIfNeeded];
    [navigation dy778_prepareController:settings];
    return navigation;
}
static void DY778PresentControllerForRoom(UIViewController *source, UIViewController *controller,UIViewController *liveHost) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ DY778PresentControllerForRoom(source, controller,liveHost); }); return;
    }
    UIViewController *top = DY778FrontController(source ?: DY778TopController());
    if (!top || !controller || top.isBeingDismissed || top.isBeingPresented) return;
    controller.overrideUserInterfaceStyle = DY778InterfaceStyle();
    if ([top.navigationController isKindOfClass:DY778NavigationController.class] && ![top isKindOfClass:UIAlertController.class]) {
        DY778NavigationController *navigation = (DY778NavigationController *)top.navigationController;
        if (navigation.quickReturning || navigation.topViewController != top || (!navigation.embeddedQuickSettings &&
            (navigation.changingPage || navigation.transitionCoordinator))) return;
        [top.view endEditing:YES];
        [navigation dy778_prepareController:controller];
        [navigation pushViewController:controller animated:!navigation.embeddedQuickSettings && !UIAccessibilityIsReduceMotionEnabled()];
    } else {
        DY778NavigationController *navigation = [[DY778NavigationController alloc] initWithRootViewController:controller];
        navigation.overrideUserInterfaceStyle = DY778InterfaceStyle();
        navigation.modalPresentationStyle = liveHost ? UIModalPresentationOverFullScreen : UIModalPresentationFullScreen;
        if (liveHost) DY778LiveAssistantPanelRegister(navigation,liveHost);
        [navigation loadViewIfNeeded]; [navigation dy778_prepareController:controller];
        if (!DY778QuickOwnsController(top))
            DY778LivePointsRegisterPanel(top,navigation);
        [top presentViewController:navigation animated:NO completion:nil];
    }
}

void DY778PresentController(UIViewController *source,UIViewController *controller) {
    DY778PresentControllerForRoom(source,controller,nil);
}
void DY778PresentLiveController(UIViewController *source,UIViewController *controller,UIViewController *host) {
    DY778PresentControllerForRoom(source,controller,host);
}

NSAttributedString *DY778WarningText(NSString *text, UIFont *font, UIColor *color, NSArray<NSString *> *warnings) {
    NSString *message = text ?: @"";
    NSMutableAttributedString *result = [[NSMutableAttributedString alloc] initWithString:message attributes:@{
        NSFontAttributeName: font ?: [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote],
        NSForegroundColorAttributeName: color ?: UIColor.secondaryLabelColor
    }];
    for (NSString *warning in warnings) {
        if (!warning.length) continue;
        NSRange remaining = NSMakeRange(0, message.length);
        while (remaining.length) {
            NSRange range = [message rangeOfString:warning options:0 range:remaining];
            if (range.location == NSNotFound) break;
            [result addAttribute:NSForegroundColorAttributeName value:UIColor.systemRedColor range:range];
            remaining = NSMakeRange(NSMaxRange(range), message.length - NSMaxRange(range));
        }
    }
    return result;
}

@interface DY778NoticeController : UIViewController
@property(nonatomic, copy) NSString *noticeTitle;
@property(nonatomic, copy) NSString *noticeMessage;
@property(nonatomic, copy) NSArray<NSString *> *warningPhrases;
@property(nonatomic, copy) NSString *confirmTitle;
@property(nonatomic, copy) dispatch_block_t confirmAction;
@property(nonatomic) BOOL destructive;
@property(nonatomic, strong) UIView *card;
@property(nonatomic, strong) UITextView *messageView;
@property(nonatomic, strong) NSLayoutConstraint *messageHeight;
@property(nonatomic, strong) UIButton *confirmButton;
@property(nonatomic, strong) NSTimer *countdownTimer;
@property(nonatomic) NSTimeInterval confirmDelay;
@property(nonatomic) NSTimeInterval confirmAfter;
@property(nonatomic) BOOL compact;
@property(nonatomic) BOOL centered;
@end
@implementation DY778NoticeController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.overrideUserInterfaceStyle = DY778InterfaceStyle();
    self.view.backgroundColor = [UIColor.blackColor colorWithAlphaComponent:.48];
    UIControl *backdrop = [[UIControl alloc] initWithFrame:self.view.bounds];
    backdrop.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [backdrop addTarget:self action:@selector(close) forControlEvents:UIControlEventTouchUpInside];
    backdrop.accessibilityLabel = @"关闭提示";
    [self.view addSubview:backdrop];
    UIView *card = [UIView new]; self.card = card;
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.backgroundColor = DY778CardBackground(); card.layer.cornerRadius = 26;
    card.layer.cornerCurve = kCACornerCurveContinuous; card.clipsToBounds = YES;
    card.accessibilityViewIsModal = YES;
    [self.view addSubview:card];
    UIImageView *icon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:self.destructive ? @"trash.circle.fill" : @"sparkles"]];
    icon.tintColor = self.destructive ? UIColor.systemRedColor : DY778Accent();
    icon.contentMode = UIViewContentModeScaleAspectFit;
    icon.translatesAutoresizingMaskIntoConstraints = NO;
    UILabel *heading = [UILabel new]; heading.text = self.noticeTitle; heading.textColor = UIColor.labelColor;
    heading.font = [UIFont preferredFontForTextStyle:UIFontTextStyleTitle2]; heading.adjustsFontForContentSizeCategory = YES;
    heading.numberOfLines = 0; heading.textAlignment = NSTextAlignmentCenter;
    UITextView *body = [UITextView new]; self.messageView = body; body.text = self.noticeMessage; body.editable = NO; body.selectable = YES;
    body.backgroundColor = UIColor.clearColor; body.textColor = UIColor.secondaryLabelColor;
    body.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody]; body.adjustsFontForContentSizeCategory = YES;
    body.textAlignment = NSTextAlignmentNatural; body.alwaysBounceVertical = NO; body.showsVerticalScrollIndicator = YES; body.textContainer.lineFragmentPadding = 0; body.textContainerInset = UIEdgeInsetsMake(0, 0, 0, 0);
    UIButton *confirm = [UIButton buttonWithType:UIButtonTypeSystem];
    self.confirmButton = confirm;
    [confirm setTitle:self.confirmTitle ?: @"知道了" forState:UIControlStateNormal];
    confirm.titleLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleHeadline];
    confirm.titleLabel.adjustsFontForContentSizeCategory = YES;
    confirm.backgroundColor = self.destructive ? UIColor.systemRedColor : DY778Accent();
    [confirm setTitleColor:DY778InterfaceStyle() == UIUserInterfaceStyleDark && !self.destructive ? UIColor.blackColor : UIColor.whiteColor
                 forState:UIControlStateNormal];
    confirm.layer.cornerRadius = 15;
    [confirm addTarget:self action:@selector(confirm) forControlEvents:UIControlEventTouchUpInside];
    UIButton *cancel = [UIButton buttonWithType:UIButtonTypeSystem];
    [cancel setTitle:@"暂不操作" forState:UIControlStateNormal]; cancel.tintColor = UIColor.secondaryLabelColor;
    cancel.titleLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    [cancel addTarget:self action:@selector(close) forControlEvents:UIControlEventTouchUpInside];
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[icon, heading, body, confirm]];
    if (self.confirmAction && !self.compact) [stack addArrangedSubview:cancel];
    stack.axis = UILayoutConstraintAxisVertical; stack.spacing = self.compact ? 12 : 16; stack.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:stack];
    CGFloat readableHeight = 160;
    NSLayoutConstraint *bodyHeight = [body.heightAnchor constraintEqualToConstant:readableHeight]; bodyHeight.priority = 750; self.messageHeight = bodyHeight;
    NSLayoutConstraint *cardWidth = [card.widthAnchor constraintEqualToConstant:self.compact ? 312 : 460]; cardWidth.priority = 750;
    if (self.centered) [card.centerYAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.centerYAnchor].active = YES;
    if (self.compact) {
        heading.font = [UIFont preferredFontForTextStyle:UIFontTextStyleHeadline];
        body.font = [[UIFontMetrics metricsForTextStyle:UIFontTextStyleSubheadline] scaledFontForFont:[UIFont systemFontOfSize:14] maximumPointSize:20];
        [card.centerYAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.centerYAnchor].active = YES;
    }
    if (self.warningPhrases.count)
        body.attributedText = DY778WarningText(self.noticeMessage, body.font, body.textColor, self.warningPhrases);
    [NSLayoutConstraint activateConstraints:@[
        [card.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor], cardWidth,
        [card.leadingAnchor constraintGreaterThanOrEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor constant:18],
        [card.trailingAnchor constraintLessThanOrEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor constant:-18],
        (self.compact || self.centered) ? [card.bottomAnchor constraintLessThanOrEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor constant:-14] : [card.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor constant:-14],
        [card.topAnchor constraintGreaterThanOrEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:14],
        [stack.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:24],
        [stack.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-24],
        [stack.topAnchor constraintEqualToAnchor:card.topAnchor constant:24],
        [stack.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-18],
        [icon.heightAnchor constraintEqualToConstant:36], bodyHeight,
        [body.heightAnchor constraintGreaterThanOrEqualToConstant:44],
        [confirm.heightAnchor constraintGreaterThanOrEqualToConstant:50]
    ]];
    if (self.confirmAction && !self.compact) [cancel.heightAnchor constraintGreaterThanOrEqualToConstant:44].active = YES;
    if (self.confirmDelay > 0) { confirm.enabled = NO; confirm.alpha = .45; [confirm setTitle:[NSString stringWithFormat:@"确定（%.0f）", ceil(self.confirmDelay)] forState:UIControlStateNormal]; }
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat width = CGRectGetWidth(self.messageView.bounds);
    if (width <= 0) return;
    CGFloat safeHeight = self.view.bounds.size.height - self.view.safeAreaInsets.top - self.view.safeAreaInsets.bottom;
    CGFloat measured = ceil([self.messageView sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)].height);
    CGFloat nonBodyHeight = MAX(0, self.card.bounds.size.height - self.messageView.bounds.size.height);
    CGFloat maximum = MAX(44, MIN(safeHeight * .55, safeHeight - nonBodyHeight - 28));
    CGFloat height = MIN(maximum, MAX(52, measured));
    if (fabs(self.messageHeight.constant - height) > 1) self.messageHeight.constant = height;
    self.messageView.scrollEnabled = measured > self.messageView.bounds.size.height + 1;
}
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    UIAccessibilityPostNotification(UIAccessibilityScreenChangedNotification, self.card);
    if (self.confirmDelay > 0) {
        if (!self.confirmAfter) self.confirmAfter = CACurrentMediaTime() + self.confirmDelay;
        [self.countdownTimer invalidate];
        __weak typeof(self) weakSelf = self;
        self.countdownTimer = [NSTimer timerWithTimeInterval:.1 repeats:YES block:^(__unused NSTimer *timer) { [weakSelf updateCountdown]; }];
        [NSRunLoop.mainRunLoop addTimer:self.countdownTimer forMode:NSRunLoopCommonModes];
        [self updateCountdown];
    }
}
- (void)updateCountdown {
    NSInteger remaining = MAX(0, (NSInteger)ceil(self.confirmAfter - CACurrentMediaTime()));
    self.confirmButton.enabled = remaining == 0; self.confirmButton.alpha = remaining ? .45 : 1;
    [self.confirmButton setTitle:remaining ? [NSString stringWithFormat:@"确定（%ld）", (long)remaining] : (self.confirmTitle ?: @"确定") forState:UIControlStateNormal];
    if (!remaining) { [self.countdownTimer invalidate]; self.countdownTimer = nil; }
}
- (void)viewDidDisappear:(BOOL)animated { [super viewDidDisappear:animated]; [self.countdownTimer invalidate]; self.countdownTimer = nil; }
- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)confirm {
    if (self.confirmDelay > 0 && (!self.confirmAfter || CACurrentMediaTime() < self.confirmAfter)) return;
    dispatch_block_t action = self.confirmAction;
    self.confirmAction = nil;
    [self dismissViewControllerAnimated:YES completion:action];
}
@end
void DY778ConfirmDelayed(UIViewController *source, NSString *title, NSString *message, NSTimeInterval delay, dispatch_block_t action) {
    DY778ConfirmDelayedEmphasized(source, title, message, nil, delay, action);
}
void DY778ConfirmDelayedEmphasized(UIViewController *source, NSString *title, NSString *message,
                                 NSArray<NSString *> *warnings, NSTimeInterval delay, dispatch_block_t action) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *top = DY778FrontController(source ?: DY778TopController());
        if (!top || [top isKindOfClass:DY778NoticeController.class]) return;
        DY778NoticeController *notice = [DY778NoticeController new];
        notice.noticeTitle = title; notice.noticeMessage = message; notice.confirmTitle = @"确定";
        notice.warningPhrases = warnings;
        notice.confirmAction = action; notice.confirmDelay = MAX(0, delay); notice.compact = YES;
        notice.modalPresentationStyle = UIModalPresentationOverFullScreen;
        notice.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
        DY778LivePointsRegisterPanel(top,notice);
        [top presentViewController:notice animated:!UIAccessibilityIsReduceMotionEnabled() completion:nil];
    });
}
void DY778Confirm(UIViewController *source, NSString *title, NSString *message, NSString *confirmTitle, BOOL destructive, dispatch_block_t action) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *top = DY778FrontController(source ?: DY778TopController());
        if (!top || [top isKindOfClass:DY778NoticeController.class]) return;
        DY778NoticeController *notice = [DY778NoticeController new];
        notice.noticeTitle = title; notice.noticeMessage = message; notice.confirmTitle = confirmTitle;
        notice.destructive = destructive; notice.confirmAction = action;
        notice.modalPresentationStyle = UIModalPresentationOverFullScreen;
        notice.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
        DY778LivePointsRegisterPanel(top,notice);
        [top presentViewController:notice animated:!UIAccessibilityIsReduceMotionEnabled() completion:nil];
    });
}
void DY778ConfirmEmphasized(UIViewController *source, NSString *title, NSString *message, NSString *confirmTitle, NSArray<NSString *> *warnings, dispatch_block_t action) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *top = DY778FrontController(source ?: DY778TopController());
        if (!top || [top isKindOfClass:DY778NoticeController.class]) return;
        DY778NoticeController *notice = [DY778NoticeController new];
        notice.noticeTitle = title; notice.noticeMessage = message; notice.confirmTitle = confirmTitle;
        notice.warningPhrases = warnings; notice.confirmAction = action; notice.centered = YES;
        notice.modalPresentationStyle = UIModalPresentationOverFullScreen;
        notice.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
        DY778LivePointsRegisterPanel(top,notice);
        [top presentViewController:notice animated:!UIAccessibilityIsReduceMotionEnabled() completion:nil];
    });
}
void DY778ShowNotice(UIViewController *source, NSString *title, NSString *message) {
    DY778Confirm(source, title, message, @"知道了", NO, nil);
}
static void DY778ThemeChanged(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        [NSNotificationCenter.defaultCenter postNotificationName:DY778PreferencesChangedNotification object:nil userInfo:@{@"key": @"appearance"}];
    });
}
void DY778InstallCoreHooks(void) {
    static BOOL installed[3];
    NSArray *selectors = @[@"changeThemeStyleLightModeEnable:", @"setLightMode:", @"setThemeStyle:"];
    for (NSUInteger i = 0; i < selectors.count; i++) {
        if (installed[i]) continue;
        Class cls = NSClassFromString(i == 2 ? @"AWEThemeManager" : @"AWESettingThemeManager");
        if (i == 2) cls = object_getClass(cls);
        SEL selector = NSSelectorFromString(selectors[i]);
        Method method = class_getInstanceMethod(cls, selector); if (!method) continue;
        NSMethodSignature *signature = [NSMethodSignature signatureWithObjCTypes:method_getTypeEncoding(method)];
        if (signature.numberOfArguments != 3 || signature.methodReturnType[0] != 'v' ||
            !strchr(i == 2 ? "Qq" : "Bc", [signature getArgumentTypeAtIndex:2][0])) continue;
        IMP original = method_getImplementation(method);
        IMP replacement;
        if (i == 2) replacement = imp_implementationWithBlock(^(id owner, unsigned long long style) {
            ((void (*)(id, SEL, unsigned long long))original)(owner, selector, style); DY778ThemeChanged();
        });
        else replacement = imp_implementationWithBlock(^(id owner, BOOL light) {
            ((void (*)(id, SEL, BOOL))original)(owner, selector, light); DY778ThemeChanged();
        });
        IMP previous = NULL;
        installed[i] = DY778Hook(cls, selector, replacement, &previous);
        if (!installed[i]) imp_removeBlock(replacement);
    }
}
