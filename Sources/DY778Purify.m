// 项目许可见 LICENSE，第三方声明见 NOTICE。
// 净化与过滤：在推荐流数据进入列表之前，按类型、作者和关键词剔除作品。
#import "DY778Purify.h"
#import "DY778Core.h"
#import <math.h>

static NSMutableSet *DY778PurifyHooks;

#pragma mark - 名单

NSArray<NSString *> *DY778PurifyParseList(NSString *text) {
    if (![text isKindOfClass:NSString.class] || !text.length) return @[];
    NSMutableCharacterSet *separators=[NSCharacterSet.newlineCharacterSet mutableCopy];
    [separators addCharactersInString:@",，、;；|"];
    NSMutableArray *result=[NSMutableArray array]; NSMutableSet *seen=[NSMutableSet set];
    for (NSString *part in [text componentsSeparatedByCharactersInSet:separators]) {
        NSString *item=[part stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if (!item.length || item.length>64) continue;
        NSString *folded=[item lowercaseString];
        if ([seen containsObject:folded]) continue;
        [seen addObject:folded]; [result addObject:item];
        if (result.count>=200) break;
    }
    return result;
}
NSArray<NSString *> *DY778PurifyList(NSString *key) {
    id saved=[DY778Preferences() objectForKey:key];
    if (![saved isKindOfClass:NSArray.class]) return @[];
    NSMutableArray *result=[NSMutableArray array];
    for (id value in saved) if ([value isKindOfClass:NSString.class] && [value length]) [result addObject:value];
    return result;
}
void DY778PurifySetList(NSString *key, NSArray<NSString *> *values) {
    DY778Set(key,values ?: @[]);
}

#pragma mark - 判断

static NSString *DY778PurifyText(id value) { return [value isKindOfClass:NSString.class] ? value : @""; }
static BOOL DY778PurifyBool(id object, NSString *key) {
    id value=DY778Read(object,key);
    return [value isKindOfClass:NSNumber.class] && [value boolValue];
}
static BOOL DY778PurifyPositive(id object, NSString *key) {
    id value=DY778Read(object,key);
    return [value respondsToSelector:@selector(longLongValue)] && [value longLongValue]>0;
}
static BOOL DY778PurifyAnyBool(id object, NSArray<NSString *> *keys) {
    for (NSString *key in keys) if (DY778PurifyBool(object,key)) return YES;
    return NO;
}
static NSString *DY778PurifyNormalize(NSString *text) {
    if (!text.length || text.length>4096) return @"";
    text=[text stringByFoldingWithOptions:NSWidthInsensitiveSearch|NSCaseInsensitiveSearch locale:nil];
    return text;
}

static BOOL DY778PurifyIsAd(id model) {
    if (DY778PurifyAnyBool(model,@[@"isAds",@"checkIsAd",@"isHardAdModel",@"isHardAd",@"isDouPlusSoftAdVideo",@"isDouPlusGD",@"isDouPlusVideoConcernHardAd"])) return YES;
    if (DY778PurifyBool(DY778Read(model,@"originAdInfo"),@"showAdLabel")) return YES;
    id ad=DY778Read(model,@"adInfo");
    return DY778PurifyPositive(ad,@"adID") && DY778PurifyPositive(ad,@"creativeID");
}
static BOOL DY778PurifyIsLive(id model) {
    if (DY778Read(model,@"liveStreamURL") || DY778Read(model,@"liveRoomModel")) return YES;
    if ([DY778Read(model,@"awemeType") integerValue]==101) return YES;
    return DY778PurifyAnyBool(model,@[@"isLive",@"isLiveAweme",@"isLiveStream"]);
}
static BOOL DY778PurifyIsLongVideo(id model) {
    double minutes=DY778Number(@"purify.longVideo.minutes");
    if (!isfinite(minutes) || minutes<1) minutes=5;
    id video=DY778Read(model,@"video"); if (!video) return NO;
    id duration=DY778Read(video,@"duration");
    if (![duration respondsToSelector:@selector(doubleValue)]) duration=DY778Read(video,@"videoDuration");
    if (![duration respondsToSelector:@selector(doubleValue)]) return NO;
    double ms=[duration doubleValue];     // 作品时长以毫秒计
    return ms>0 && ms>=minutes*60000.0;
}
static BOOL DY778PurifyIsPhoto(id model) {
    if ([DY778Read(model,@"awemeType") integerValue]==68) return YES;
    id album=DY778Read(model,@"albumImages");
    return [album isKindOfClass:NSArray.class] && [album count]>0;
}
static BOOL DY778PurifyCommerceAnchor(id anchor) {
    return DY778PurifyBool(anchor,@"isCommerceIntention") || DY778PurifyBool(anchor,@"isAdLifePromote");
}
static BOOL DY778PurifyIsShopping(id model) {
    if (DY778PurifyBool(model,@"hasGoodsStrictly") || DY778PurifyPositive(model,@"starAtlasOrderID") || DY778PurifyBool(model,@"isStarAtlasVideo")) return YES;
    if (DY778PurifyCommerceAnchor(DY778Read(model,@"anchorInfo"))) return YES;
    id anchors=DY778Read(DY778Read(model,@"anchorList"),@"anchorsInfo");
    if ([anchors isKindOfClass:NSArray.class])
        for (NSUInteger i=0;i<MIN((NSUInteger)32,[anchors count]);i++) if (DY778PurifyCommerceAnchor(anchors[i])) return YES;
    return NO;
}
static BOOL DY778PurifyIsPaid(id model) {
    // 付费内容没有稳定公开的字段名，按常见命名逐个探测；探测不到则不处理。
    return DY778PurifyAnyBool(model,@[@"isPaidContent",@"isPayContent",@"isPaidVideo",@"isPaid",@"isPayVideo"]);
}
static BOOL DY778PurifyIsSpecialCard(id model) {
    return DY778PurifyAnyBool(model,@[@"isSpecialCard",@"isSpecialCardAweme"]);
}
static BOOL DY778PurifyAuthorBlocked(id model, NSArray<NSString *> *authors) {
    if (!authors.count) return NO;
    id author=DY778Read(model,@"author"); if (!author) return NO;
    NSMutableArray *fields=[NSMutableArray array];
    for (NSString *key in @[@"nickname",@"userID",@"secUserID",@"uniqueID",@"shortID"]) {
        id value=DY778Read(author,key);
        NSString *text=[value isKindOfClass:NSNumber.class] ? [value stringValue] : DY778PurifyText(value);
        if (text.length) [fields addObject:DY778PurifyNormalize([text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet])];
    }
    for (NSString *blocked in authors) {
        NSString *needle=DY778PurifyNormalize(blocked);
        if (needle.length && [fields containsObject:needle]) return YES;
    }
    return NO;
}
static BOOL DY778PurifyKeywordBlocked(id model, NSArray<NSString *> *keywords) {
    if (!keywords.count) return NO;
    NSString *text=DY778PurifyText(DY778Read(model,@"descriptionString"));
    if (!text.length) text=DY778PurifyText(DY778Read(model,@"optimizeTitleDescriptionString"));
    text=DY778PurifyNormalize(text); if (!text.length) return NO;
    for (NSString *keyword in keywords) {
        NSString *needle=DY778PurifyNormalize(keyword);
        if (needle.length && [text containsString:needle]) return YES;
    }
    return NO;
}

static BOOL DY778PurifyShouldDrop(id model, NSArray *authors, NSArray *keywords) {
    Class cls=NSClassFromString(@"AWEAwemeModel");
    if (!cls || ![model isKindOfClass:cls]) return NO;
    // 仅处理首页推荐；明确来自其他场景的作品保持原样。
    id scene=DY778Read(model,@"referString");
    if ([scene isKindOfClass:NSString.class] && [scene length] && ![scene isEqual:@"homepage_hot"]) return NO;
    id author=DY778Read(model,@"author");
    NSString *userID=DY778PurifyText(DY778Read(author,@"userID"));
    if (userID.length && [userID isEqual:DY778CurrentAccountID()]) return NO;   // 自己的作品永远保留
    if (DY778Bool(@"purify.ad") && DY778PurifyIsAd(model)) return YES;
    if (DY778Bool(@"purify.live") && DY778PurifyIsLive(model)) return YES;
    if (DY778Bool(@"purify.shopping") && DY778PurifyIsShopping(model)) return YES;
    if (DY778Bool(@"purify.paid") && DY778PurifyIsPaid(model)) return YES;
    if (DY778Bool(@"purify.specialCard") && DY778PurifyIsSpecialCard(model)) return YES;
    if (DY778Bool(@"purify.photo") && DY778PurifyIsPhoto(model)) return YES;
    if (DY778Bool(@"purify.longVideo") && DY778PurifyIsLongVideo(model)) return YES;
    if (DY778PurifyAuthorBlocked(model,authors)) return YES;
    if (DY778PurifyKeywordBlocked(model,keywords)) return YES;
    return NO;
}

static id DY778PurifyFilter(id value) {
    if (!DY778Bool(@"purify.enabled") || ![value isKindOfClass:NSArray.class] || ![value count] || [value count]>512) return value;
    NSArray *authors=DY778PurifyList(@"purify.authors"), *keywords=DY778PurifyList(@"purify.keywords");
    NSMutableArray *kept=[NSMutableArray arrayWithCapacity:[value count]];
    for (id model in value) {
        BOOL drop=NO;
        @try { drop=DY778PurifyShouldDrop(model,authors,keywords); } @catch (__unused NSException *e) { drop=NO; }
        if (!drop) [kept addObject:model];
    }
    // 整批都被剔除时原样放行，避免空白页或反复请求。
    if (!kept.count || kept.count==[value count]) return value;
    return [kept copy];
}

#pragma mark - 钩子

static void DY778PurifyInstallHook(NSString *name, BOOL refresh) {
    if ([DY778PurifyHooks containsObject:name]) return;
    Class cls=NSClassFromString(@"AWEHotListDataController"); SEL selector=NSSelectorFromString(name);
    Method method=class_getInstanceMethod(cls,selector);
    if (!method || method_getNumberOfArguments(method)!=(refresh ? 5 : 4)) return;
    NSMethodSignature *signature=[NSMethodSignature signatureWithObjCTypes:method_getTypeEncoding(method)];
    if (signature.methodReturnType[0]!='@' || [signature getArgumentTypeAtIndex:2][0]!='@' ||
        (refresh && !strchr("BcC",[signature getArgumentTypeAtIndex:3][0])) ||
        [signature getArgumentTypeAtIndex:refresh ? 4 : 3][0]!='@') return;
    __block IMP original=NULL;
    IMP replacement=refresh ? imp_implementationWithBlock(^id(id owner,id array,BOOL clean,id requestID) {
        id filtered=array;
        @try { filtered=DY778PurifyFilter(array); } @catch (__unused NSException *e) { }
        return ((id (*)(id,SEL,id,BOOL,id))original)(owner,selector,filtered,clean,requestID);
    }) : imp_implementationWithBlock(^id(id owner,id array,id requestID) {
        id filtered=array;
        @try { filtered=DY778PurifyFilter(array); } @catch (__unused NSException *e) { }
        return ((id (*)(id,SEL,id,id))original)(owner,selector,filtered,requestID);
    });
    BOOL installed=DY778Hook(cls,selector,replacement,&original);
    if (installed) [DY778PurifyHooks addObject:name]; else imp_removeBlock(replacement);
    DY778RecordHook([@"净化与过滤 / " stringByAppendingString:name],installed);
}

void DY778InstallPurify(void) {
    if (!NSThread.isMainThread) { dispatch_async(dispatch_get_main_queue(),^{ DY778InstallPurify(); }); return; }
    static dispatch_once_t once;
    dispatch_once(&once,^{
        DY778PurifyHooks=[NSMutableSet new];
        [NSNotificationCenter.defaultCenter addObserverForName:NSBundleDidLoadNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
            if (DY778Bool(@"purify.enabled") && [note.userInfo[NSLoadedClasses] containsObject:@"AWEHotListDataController"]) DY778InstallPurify();
        }];
    });
    DY778PurifyInstallHook(@"_refreshDataSourceWithArray:cleanRefresh:requestId:",YES);
    DY778PurifyInstallHook(@"_loadmoreDataSourceWithArray:requestId:",NO);
}
