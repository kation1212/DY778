// 项目许可见 LICENSE，第三方声明见 NOTICE。
#import "DY778FansCheckin.h"
#import "DY778DrawReminder.h"
#import "DY778Enhancements.h"
#import "DY778Core.h"
#import "DY778CommentExpand.h"
#import "DY778CommentColor.h"
#import "DY778CommentVisibility.h"
#import "DY778CommentSort.h"
#import "DY778AIComment.h"
#import "DY778RecordDuration.h"
#import "DY778ProfilePrivacy.h"
#import "DY778ViewHistory.h"
#import "DY778PlaybackScale.h"
#import "DY778AdChapters.h"
#import "DY778AccountSwitch.h"
#import "DY778EditHistory.h"
#import "DY778Recall.h"
#import "DY778LuckyBag.h"
#import "DY778MessageUI.h"
#import "DY778RecallNotifications.h"
#import "DY778Playback.h"
#import "DY778CacheCleaner.h"
#import "DY778FeedFilter.h"
#import "DY778LiveLike.h"
#import "DY778AppTarget.h"
#import "DY778DisplayStats.h"
#import "DY778Spark.h"
#import "DY778ListClear.h"
#import "DY778LiveIdentity.h"
#import "DY778RedEnvelope.h"
#import "DY778SuperLucky.h"
#import "DY778Backup.h"
#import "DY778FeedPresentation.h"
#import "DY778HomeInteraction.h"
#import "DY778SeatAudience.h"
#import "DY778FeedGesture.h"
#import "DY778TabBarLabels.h"
#import "DY778LowLikesFilter.h"
#import "DY778Purify.h"
#import "DY778MediaSave.h"
#import "DY778QuietUI.h"
#import "DY778NewGroupMute.h"
#import "DY778AudioBoost.h"
#import "DY778AudioPlaybackScope.h"
#import "DY778CaptionSearch.h"
#import "DY778PinchGuard.h"
#import "DY778ShareParser.h"
#import "DY778FansService.h"
#import "DY778NowPlaying.h"
#import "DY778AutoPlay.h"
#import "DY778RadarStore.h"

typedef void (*DY778ModuleInstaller)(void);
typedef NS_ENUM(NSUInteger, DY778ModuleIndex) {
    DY778ModuleCore,
    DY778ModuleSettings,
    DY778ModuleFeedPresentation,
    DY778ModulePlayback,
    DY778ModuleDefaultPlayback,
    DY778ModuleAutoPlay,
    DY778ModuleFeedFilter,
    DY778ModuleNowPlaying,
    DY778ModuleDrawReminders,
    DY778ModuleEditHistory,
    DY778ModuleRecall,
    DY778ModuleRecallNotifications,
    DY778ModuleMessageUI,
    DY778ModuleLuckyBag,
    DY778ModuleLiveLike,
    DY778ModuleCacheCleaner,
    DY778ModuleLiveInfo,
    DY778ModuleLiveTools,
    DY778ModuleLiveIdentity,
    DY778ModuleRedEnvelope,
    DY778ModuleSuperLucky,
    DY778ModuleRadar,
    DY778ModuleFans,
    DY778ModuleConfirmation,
    DY778ModuleDisplayStats,
    DY778ModuleSpark,
    DY778ModuleListClear,
    DY778ModuleCommentExpand,
    DY778ModuleCommentColor,
    DY778ModuleCommentSort,
    DY778ModuleCommentVisibility,
    DY778ModuleRecordDuration,
    DY778ModuleProfilePrivacy,
    DY778ModuleAdChapters,
    DY778ModuleAccountSwitch,
    DY778ModuleFeedGesture,
    DY778ModuleAudioBoost,
    DY778ModuleCaptionSearch,
    DY778ModulePinchGuard,
    DY778ModuleTabBarLabels,
    DY778ModuleLowLikes,
    DY778ModuleQuietUI,
    DY778ModuleNewGroupMute,
    DY778ModuleViewHistory,
    DY778ModulePlaybackScale,
    DY778ModuleHomeInteraction,
    DY778ModuleSeatAudience,
    DY778ModuleAIComment,
    DY778ModulePurify,
    DY778ModuleMediaSave,
};
static DY778ModuleInstaller const DY778ModuleInstallers[] = {
    DY778InstallCoreHooks,
    DY778InstallSettingsHook,
    DY778InstallFeedPresentationHooks,
    DY778InstallPlaybackHooks,
    DY778InstallDefaultPlaybackHooks,
    DY778InstallAutoPlay,
    DY778InstallFeedFilterHooks,
    DY778InstallNowPlayingHooks,
    DY778InstallDrawReminders,
    DY778InstallEditHistory,
    DY778InstallRecallHooks,
    DY778InstallRecallNotifications,
    DY778InstallMessageUIHooks,
    DY778InstallLuckyBagHooks,
    DY778InstallLiveLikeHooks,
    DY778InstallCacheCleanerHooks,
    DY778InstallLiveInfoHooks,
    DY778InstallLiveToolsHooks,
    DY778InstallLiveIdentityHooks,
    DY778InstallRedEnvelopeHooks,
    DY778InstallSuperLuckyHooks,
    DY778InstallRadar,
    DY778InstallFansHooks,
    DY778InstallConfirmationHooks,
    DY778InstallDisplayStats,
    DY778InstallSpark,
    DY778InstallListClear,
    DY778InstallCommentExpand,
    DY778InstallCommentColor,
    DY778InstallCommentSort,
    DY778InstallCommentVisibility,
    DY778InstallRecordDuration,
    DY778InstallProfilePrivacy,
    DY778InstallAdChapters,
    DY778InstallAccountSwitch,
    DY778InstallFeedGestureHooks,
    DY778InstallAudioBoostHooks,
    DY778InstallCaptionSearch,
    DY778InstallPinchGuard,
    DY778InstallTabBarLabels,
    DY778InstallLowLikesFilter,
    DY778InstallQuietUI,
    DY778InstallNewGroupMute,
    DY778InstallViewHistory,
    DY778InstallPlaybackScale,
    DY778InstallHomeInteraction,
    DY778InstallSeatAudience,
    DY778InstallAIComment,
    DY778InstallPurify,
    DY778InstallMediaSave,
};
static const NSUInteger DY778ModuleInstallerCount = sizeof(DY778ModuleInstallers) / sizeof(DY778ModuleInstallers[0]);
static NSUInteger DY778ModuleInstallerIndex;
static BOOL DY778ModuleInstallerCompleted[sizeof(DY778ModuleInstallers) / sizeof(DY778ModuleInstallers[0])];
static BOOL DY778ModuleInstallRunning;
static BOOL DY778ModuleInstallNeedsRetry;
static BOOL DY778ModuleInstallRescanRequested;
static BOOL DY778ModuleInstallScheduled;
static BOOL DY778InitialModuleInstallStarted;
static BOOL DY778InitialModuleInstallScheduled;
static void DY778ScheduleModuleInstall(void);
static void DY778RunModuleInstallBatch(void);
static BOOL DY778AnyPreferenceEnabled(NSArray<NSString *> *keys) {
    for (NSString *key in keys) if (DY778Bool(key)) return YES;
    return NO;
}
static BOOL DY778ModuleShouldInstall(DY778ModuleIndex module) {
    switch (module) {
        case DY778ModuleCore:
        case DY778ModuleSettings:
        case DY778ModuleAccountSwitch:
            return YES;
        case DY778ModulePlayback:
            return DY778AnyPreferenceEnabled(@[@"playback.stopAtEnd", @"playback.longPressEnabled"]);
        case DY778ModuleFeedPresentation:
            return DY778Number(@"playback.tabBarStyle")>0 || DY778AnyPreferenceEnabled(@[@"playback.homeFullscreen", @"playback.blockAutoLive", @"playback.hideLiveEntryTip"]);
        case DY778ModuleDefaultPlayback:
            return DY778Bool(@"playback.defaultEnabled");
        case DY778ModuleAutoPlay:
            return DY778Bool(@"autoPlay.enabled");
        case DY778ModuleFeedFilter:
            return DY778AnyPreferenceEnabled(@[@"experimental.skipAds", @"feed.seen.enabled"]);
        case DY778ModuleNowPlaying:
            return DY778Bool(@"playback.hideNowPlaying");
        case DY778ModuleDrawReminders:
            return DY778AnyPreferenceEnabled(@[@"lucky.drawReminder", @"superLucky.drawReminder"]);
        case DY778ModuleEditHistory:
            return DY778Bool(@"edit.enabled");
        case DY778ModuleRecall:
            return DY778AnyPreferenceEnabled(@[@"recall.enabled", @"edit.enabled"]);
        case DY778ModuleRecallNotifications:
            return DY778AnyPreferenceEnabled(@[@"recall.notifications", @"edit.notifications"]);
        case DY778ModuleLuckyBag:
            return DY778Bool(@"lucky.enabled");
        case DY778ModuleLiveLike:
            return DY778Bool(@"liveLike.enabled");
        case DY778ModuleCacheCleaner:
            return DY778AnyPreferenceEnabled(@[@"cache.enabled", @"cache.onLaunch", @"cache.onReturn"]);
        case DY778ModuleLiveInfo:
            return DY778AnyPreferenceEnabled(@[@"liveInfo.viewers", @"liveInfo.duration", @"liveInfo.cardDuration", @"liveTools.cardIdentity"]);
        case DY778ModuleLiveTools:
            return YES;
        case DY778ModuleLiveIdentity:
            return DY778AnyPreferenceEnabled(@[@"liveTools.stealth", @"liveTools.identityButton", @"liveTools.cardIdentity", @"lamp.autoRenew"]);
        case DY778ModuleRedEnvelope:
            return DY778AnyPreferenceEnabled(@[@"redEnvelope.enabled", @"redEnvelope.autoClaim"]);
        case DY778ModuleSuperLucky:
            return DY778Bool(@"superLucky.enabled");
        case DY778ModuleFans:
            return DY778Bool(@"fans.enabled");
        case DY778ModuleConfirmation:
            return DY778AnyPreferenceEnabled(@[@"confirm.like", @"confirm.favorite", @"confirm.follow", @"confirm.commentLike", @"confirm.commentDislike"]);
        case DY778ModuleDisplayStats:
            return DY778Bool(@"displayStats.enabled");
        case DY778ModuleSpark:
            return DY778Bool(@"spark.enabled");
        case DY778ModuleListClear:
            return DY778Bool(@"listClear.enabled");
        case DY778ModuleCommentExpand:
            return DY778Bool(@"comments.enabled");
        case DY778ModuleCommentColor:

            return YES;
        case DY778ModuleAIComment:
            return DY778Bool(@"aiComment.enabled") || [DY778Preferences() arrayForKey:@"aiComment.toolbarOrder"].count ||
                [DY778Preferences() arrayForKey:@"aiComment.toolbarHidden"].count;
        case DY778ModuleCommentSort:
            return DY778Bool(@"comments.sortEnabled");
        case DY778ModuleCommentVisibility:
            return DY778Bool(@"comments.visibilityEnabled");
        case DY778ModuleRecordDuration:
            return DY778Bool(@"record.extendedDuration");
        case DY778ModuleProfilePrivacy:
            return DY778AnyPreferenceEnabled(@[@"profile.defaultWorks", @"privacy.disableVisitUpload"]);
        case DY778ModuleAdChapters:
            return DY778Bool(@"playback.skipAdChapters");
        case DY778ModuleFeedGesture:
            return DY778Bool(@"playback.splitHorizontalSwipe");
        case DY778ModuleAudioBoost:
            return DY778Number(@"playback.audioBoost")>=30;
        case DY778ModuleCaptionSearch:
            return DY778Bool(@"caption.disableSearchJump");
        case DY778ModulePinchGuard:
            return DY778Bool(@"playback.pinchLock");
        case DY778ModuleTabBarLabels:
            return DY778Bool(@"tabLabels.enabled");
        case DY778ModuleViewHistory:
            return DY778Bool(@"privacy.disableViewUpload");
        case DY778ModuleSeatAudience:
            return DY778Bool(@"seatAudience.enabled");
        case DY778ModuleHomeInteraction:
            return DY778AnyPreferenceEnabled(@[@"playback.keepHomeOnRetap", @"playback.disableHomeDoubleColumn", @"playback.disableRecommendPullRefresh"]);
        case DY778ModulePlaybackScale:
            return DY778Bool(@"playbackScale.enabled") && (DY778Number(@"playbackScale.right")!=1 || DY778Number(@"playbackScale.nickname")!=1 || DY778Number(@"playbackScale.caption")!=1);
        case DY778ModuleNewGroupMute:
            return DY778Bool(@"messages.autoMuteNewGroups") || DY778Bool(@"messages.foldKeepNotifications");
        case DY778ModuleLowLikes:
            return DY778Bool(@"feed.lowLikes.enabled");
        case DY778ModulePurify:
            return DY778Bool(@"purify.enabled");
        case DY778ModuleMediaSave:
            return DY778Bool(@"mediaSave.enabled");
        case DY778ModuleQuietUI:
            return DY778Bool(@"share.hideCreateGroup") || DY778Bool(@"tabLabels.hideBadges");
        case DY778ModuleMessageUI:
            return DY778AnyPreferenceEnabled(@[@"time.enabled", @"recall.enabled", @"edit.enabled"]);
        case DY778ModuleRadar:

            return YES;
    }
    return NO;
}
static void DY778InstallModules(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ DY778InstallModules(); });
        return;
    }
    if (DY778ModuleInstallRunning) {
        DY778ModuleInstallRescanRequested = YES;
        return;
    }
    if (DY778ModuleInstallerIndex >= DY778ModuleInstallerCount) DY778ModuleInstallerIndex = 0;
    DY778ModuleInstallRunning = YES;
    DY778InitialModuleInstallStarted = YES;
    DY778RunModuleInstallBatch();
}
static void DY778RunModuleInstallBatch(void) {
    if (UIApplication.sharedApplication.applicationState != UIApplicationStateActive || !DY778ActiveWindow()) {
        DY778ModuleInstallRunning = NO;
        DY778ModuleInstallNeedsRetry = YES;
        return;
    }
    while (DY778ModuleInstallerIndex < DY778ModuleInstallerCount) {
        NSUInteger index = DY778ModuleInstallerIndex++;
        if (DY778ModuleInstallerCompleted[index] || !DY778ModuleShouldInstall((DY778ModuleIndex)index)) continue;
        DY778ModuleInstallers[index]();
        DY778ModuleInstallerCompleted[index] = YES;
        break;
    }
    if (DY778ModuleInstallerIndex < DY778ModuleInstallerCount) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.025 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            DY778RunModuleInstallBatch();
        });
        return;
    }

    DY778ModuleInstallRunning = NO;
    if (DY778ModuleInstallNeedsRetry || DY778ModuleInstallRescanRequested) {
        DY778ModuleInstallNeedsRetry = NO;
        DY778ModuleInstallRescanRequested = NO;
        DY778ModuleInstallerIndex = 0;
        DY778ScheduleModuleInstall();
    }
}
static void DY778ScheduleInitialModuleInstall(void) {
    if (DY778InitialModuleInstallStarted || DY778InitialModuleInstallScheduled) return;
    DY778InitialModuleInstallScheduled = YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.85 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        DY778InitialModuleInstallScheduled = NO;
        if (UIApplication.sharedApplication.applicationState != UIApplicationStateActive || !DY778ActiveWindow()) return;
        DY778ModuleInstallNeedsRetry = NO;
        DY778InstallModules();
    });
}
static void DY778ShowBackupCompletionIfVisible(void) {
    if (UIApplication.sharedApplication.applicationState!=UIApplicationStateActive || !DY778ActiveWindow()) return;
    NSString *message=DY778BackupTakeCompletion(); if (message) DY778SuccessToast(message);
}
static BOOL DY778ModulesNeedInstall;
static void DY778ScheduleModuleInstall(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ DY778ScheduleModuleInstall(); });
        return;
    }
    if (!DY778InitialModuleInstallStarted) return;
    if (DY778ModuleInstallRunning) {
        DY778ModuleInstallRescanRequested = YES;
        return;
    }
    if (DY778ModuleInstallScheduled) return;
    DY778ModuleInstallScheduled = YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35*NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        DY778ModuleInstallScheduled = NO;
        if (UIApplication.sharedApplication.applicationState!=UIApplicationStateActive || !DY778ActiveWindow()) {
            DY778ModulesNeedInstall=YES;
            return;
        }
        DY778ModulesNeedInstall=NO;
        DY778InstallModules();
    });
}
__attribute__((constructor)) static void DY778Start(void) {
    @autoreleasepool {
        NSBundle *bundle = NSBundle.mainBundle;
        if ([bundle.bundlePath.pathExtension isEqualToString:@"appex"] ||
            [bundle objectForInfoDictionaryKey:@"NSExtension"]) return;
        NSString *executable = bundle.executablePath.lastPathComponent;
        if (!DY778AppTargetMatches(bundle.bundleIdentifier.UTF8String, executable.UTF8String)) return;


        if (DY778ModuleShouldInstall(DY778ModuleTabBarLabels) && !DY778BackupHasPendingOperation())
            DY778PrepareTabBarLabelsForLaunch();
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0), ^{
            BOOL ready=DY778BackupApplyPending();
            dispatch_async(dispatch_get_main_queue(), ^{
            if(!ready) { DY778ShowNotice(DY778TopController(),@"插件记录待恢复",DY778BackupStatus()); return; }

            DY778RegisterDefaults();
            if (DY778Bool(@"playback.backgroundMix")) DY778InstallBackgroundMix();
            if (DY778ModuleShouldInstall(DY778ModuleTabBarLabels)) {
                DY778InstallTabBarLabels();
                DY778ModuleInstallerCompleted[DY778ModuleTabBarLabels] = YES;
            }
            if (DY778ModuleShouldInstall(DY778ModuleAudioBoost)) DY778InstallAudioBoostHooks();
            DY778StartFansCheckin();
            DY778InstallShareParser();
            if (DY778ModuleShouldInstall(DY778ModuleFeedPresentation)) DY778InstallFeedPresentationHooks();
            DY778ShowBackupCompletionIfVisible();
            [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidBecomeActiveNotification object:nil
                queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *notification) {
                    if (!DY778InitialModuleInstallStarted) DY778ScheduleInitialModuleInstall();
                    else if (DY778ModulesNeedInstall || DY778ModuleInstallNeedsRetry) DY778ScheduleModuleInstall();
                    DY778ShowBackupCompletionIfVisible();
                }];
            for (NSNotificationName name in @[UIWindowDidBecomeVisibleNotification, UIWindowDidBecomeKeyNotification, UISceneDidActivateNotification]) {
                [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:NSOperationQueue.mainQueue
                    usingBlock:^(__unused NSNotification *notification) { DY778ScheduleInitialModuleInstall(); }];
            }
            DY778ScheduleInitialModuleInstall();
            [NSNotificationCenter.defaultCenter addObserverForName:DY778PreferencesChangedNotification object:nil
                queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *notification) {
                    NSString *key = notification.userInfo[@"key"];
                    if ((!key.length || [key isEqual:@"playback.backgroundMix"]) && DY778Bool(@"playback.backgroundMix")) DY778InstallBackgroundMix();
                    DY778ScheduleModuleInstall();
                    if (!key.length || [key hasPrefix:@"lucky."] || [key hasPrefix:@"liveTools."] || [key isEqualToString:@"appearance"] || [key isEqualToString:@"accent"]) DY778LuckyPreferencesChanged();
                    if (!key.length || [@[@"recall.enabled", @"recall.retentionDays", @"recall.maxRecords"] containsObject:key]) DY778RecallMaintenance();
                }];
            });
        });
    }
}
