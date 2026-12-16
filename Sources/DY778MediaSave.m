// 项目许可见 LICENSE，第三方声明见 NOTICE。
// 工具与下载：在推荐页两指长按，保存当前作品的视频、图片、封面和音乐，或复制文案与昵称。
#import "DY778MediaSave.h"
#import "DY778Core.h"
#import <Photos/Photos.h>

static NSMutableSet *DY778MediaHooks;
static char DY778MediaGestureKey;
static NSString *const DY778MediaToastChannel = @"media-save";

#pragma mark - 地址提取

static NSArray<NSString *> *DY778MediaURLStrings(id source) {
    if (!source) return @[];
    NSMutableArray *result=[NSMutableArray array];
    void (^add)(id) = ^(id value) {
        if (![value isKindOfClass:NSString.class] || ![value length]) return;
        NSString *text=value;
        if ([text hasPrefix:@"http://"]) text=[@"https://" stringByAppendingString:[text substringFromIndex:7]];
        if ([text hasPrefix:@"https://"] && ![result containsObject:text]) [result addObject:text];
    };
    if ([source isKindOfClass:NSString.class]) { add(source); return result; }
    if ([source isKindOfClass:NSArray.class]) { for (id value in source) add(value); return result; }
    for (NSString *key in @[@"originURLList",@"urlList",@"URLList"]) {
        id list=DY778Read(source,key);
        if ([list isKindOfClass:NSArray.class]) for (id value in list) add(value);
    }
    return result;
}
static NSArray<NSString *> *DY778MediaVideoURLs(id model, BOOL highest) {
    id video=DY778Read(model,@"video"); if (!video) return @[];
    NSMutableArray *result=[NSMutableArray array];
    void (^append)(NSArray *) = ^(NSArray *urls) { for (NSString *url in urls) if (![result containsObject:url]) [result addObject:url]; };
    if (highest) {
        id models=DY778Read(video,@"bitrateModels");
        if ([models isKindOfClass:NSArray.class]) {
            id best=nil; double top=-1;
            for (id item in models) {
                id rate=DY778Read(item,@"bitrate");
                double value=[rate respondsToSelector:@selector(doubleValue)] ? [rate doubleValue] : 0;
                if (value>top && DY778MediaURLStrings(DY778Read(item,@"playAddr")).count) { top=value; best=item; }
            }
            if (best) append(DY778MediaURLStrings(DY778Read(best,@"playAddr")));
        }
    }
    // 播放地址本身不带水印；下载地址（download_addr）带水印，因此不作为候选。
    append(DY778MediaURLStrings(DY778Read(video,@"h264URL")));
    append(DY778MediaURLStrings(DY778Read(video,@"playURL")));
    return result;
}
static NSArray<NSArray<NSString *> *> *DY778MediaImageURLs(id model) {
    id album=DY778Read(model,@"albumImages");
    if (![album isKindOfClass:NSArray.class]) return @[];
    NSMutableArray *result=[NSMutableArray array];
    for (id image in album) {
        NSArray *urls=DY778MediaURLStrings(image);
        if (!urls.count) continue;
        // 优先 JPEG/PNG，WebP 放到最后备用。
        NSMutableArray *ordered=[NSMutableArray array], *webp=[NSMutableArray array];
        for (NSString *url in urls) { if ([url.lowercaseString containsString:@"webp"]) [webp addObject:url]; else [ordered addObject:url]; }
        [ordered addObjectsFromArray:webp]; [result addObject:ordered];
    }
    return result;
}
static NSArray<NSString *> *DY778MediaCoverURLs(id model) {
    id video=DY778Read(model,@"video"); if (!video) return @[];
    NSMutableArray *result=[NSMutableArray array];
    for (NSString *key in @[@"originCover",@"coverURL",@"dynamicCover"]) {
        for (NSString *url in DY778MediaURLStrings(DY778Read(video,key))) if (![result containsObject:url]) [result addObject:url];
    }
    return result;
}
static NSArray<NSString *> *DY778MediaMusicURLs(id model) {
    id music=DY778Read(model,@"music"); if (!music) return @[];
    NSMutableArray *result=[NSMutableArray array];
    for (NSString *key in @[@"playURL",@"audioURL"]) {
        for (NSString *url in DY778MediaURLStrings(DY778Read(music,key))) if (![result containsObject:url]) [result addObject:url];
    }
    return result;
}

#pragma mark - 下载

static NSURL *DY778MediaTempDirectory(void) {
    NSURL *directory=[NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:@"dy778-media"] isDirectory:YES];
    [NSFileManager.defaultManager createDirectoryAtURL:directory withIntermediateDirectories:YES attributes:nil error:nil];
    return directory;
}
static NSString *DY778MediaExtension(NSURLResponse *response, NSString *url, NSString *fallback) {
    NSString *mime=[response.MIMEType lowercaseString] ?: @"";
    if ([mime containsString:@"jpeg"]) return @"jpg";
    if ([mime containsString:@"png"]) return @"png";
    if ([mime containsString:@"gif"]) return @"gif";
    if ([mime containsString:@"webp"]) return @"webp";
    if ([mime containsString:@"heic"]) return @"heic";
    if ([mime containsString:@"mp4"]) return @"mp4";
    if ([mime containsString:@"mpeg"] || [mime containsString:@"mp3"]) return @"mp3";
    if ([mime containsString:@"mp4a"] || [mime containsString:@"aac"]) return @"m4a";
    NSString *path=[NSURL URLWithString:url].pathExtension.lowercaseString;
    if (path.length && path.length<=5) return path;
    return fallback;
}
static void DY778MediaDownload(NSArray<NSString *> *urls, NSUInteger index, NSString *fallbackExtension, void (^done)(NSURL *file)) {
    if (index>=urls.count) { dispatch_async(dispatch_get_main_queue(),^{ done(nil); }); return; }
    NSString *urlString=urls[index];
    NSURL *url=[NSURL URLWithString:urlString];
    if (!url) { DY778MediaDownload(urls,index+1,fallbackExtension,done); return; }
    NSMutableURLRequest *request=[NSMutableURLRequest requestWithURL:url cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:60];
    [request setValue:@"https://www.douyin.com/" forHTTPHeaderField:@"Referer"];
    NSURLSessionDownloadTask *task=[NSURLSession.sharedSession downloadTaskWithRequest:request completionHandler:^(NSURL *location, NSURLResponse *response, NSError *error) {
        NSInteger status=[response isKindOfClass:NSHTTPURLResponse.class] ? [(NSHTTPURLResponse *)response statusCode] : 0;
        if (!location || error || status<200 || status>=300) { DY778MediaDownload(urls,index+1,fallbackExtension,done); return; }
        NSString *name=[NSString stringWithFormat:@"%@.%@",NSUUID.UUID.UUIDString,DY778MediaExtension(response,urlString,fallbackExtension)];
        NSURL *target=[DY778MediaTempDirectory() URLByAppendingPathComponent:name];
        NSError *moveError=nil;
        if (![NSFileManager.defaultManager moveItemAtURL:location toURL:target error:&moveError]) { DY778MediaDownload(urls,index+1,fallbackExtension,done); return; }
        dispatch_async(dispatch_get_main_queue(),^{ done(target); });
    }];
    [task resume];
}

// 相册不接受 WebP 等格式：不是 JPEG/PNG/GIF/HEIC 时转成 JPEG。
static NSURL *DY778MediaNormalizeImage(NSURL *file) {
    NSData *head=[NSData dataWithContentsOfURL:file options:NSDataReadingMappedIfSafe error:nil];
    if (head.length<12) return file;
    const unsigned char *b=head.bytes;
    BOOL jpeg=b[0]==0xFF && b[1]==0xD8, png=b[0]==0x89 && b[1]=='P' && b[2]=='N' && b[3]=='G', gif=b[0]=='G' && b[1]=='I' && b[2]=='F';
    BOOL heic=memcmp(b+4,"ftyp",4)==0;
    if (jpeg || png || gif || heic) return file;
    UIImage *image=[UIImage imageWithData:head];
    NSData *jpegData=image ? UIImageJPEGRepresentation(image,.95) : nil;
    if (!jpegData) return file;
    NSURL *target=[[file URLByDeletingPathExtension] URLByAppendingPathExtension:@"jpg"];
    return [jpegData writeToURL:target atomically:YES] ? target : file;
}

#pragma mark - 保存

static void DY778MediaFinish(BOOL success, NSString *message) {
    dispatch_async(dispatch_get_main_queue(),^{
        DY778ShowToast(DY778MediaToastChannel,message,NO,success);
        if (success && DY778Bool(@"mediaSave.haptic")) {
            UIImpactFeedbackGenerator *generator=[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
            [generator impactOccurred];
        }
    });
}
static void DY778MediaSaveFilesToPhotos(NSArray<NSURL *> *files, BOOL video, NSString *label) {
    if (!files.count) { DY778MediaFinish(NO,@"下载失败，请稍后重试"); return; }
    void (^perform)(void) = ^{
        [PHPhotoLibrary.sharedPhotoLibrary performChanges:^{
            for (NSURL *file in files) {
                if (video) [PHAssetChangeRequest creationRequestForAssetFromVideoAtFileURL:file];
                else {
                    PHAssetCreationRequest *request=[PHAssetCreationRequest creationRequestForAsset];
                    [request addResourceWithType:PHAssetResourceTypePhoto fileURL:file options:nil];
                }
            }
        } completionHandler:^(BOOL success, NSError *error) {
            for (NSURL *file in files) [NSFileManager.defaultManager removeItemAtURL:file error:nil];
            DY778MediaFinish(success,success ? [NSString stringWithFormat:@"%@已保存到相册",label] : @"保存失败，请检查相册权限");
        }];
    };
    [PHPhotoLibrary requestAuthorizationForAccessLevel:PHAccessLevelAddOnly handler:^(PHAuthorizationStatus status) {
        if (status==PHAuthorizationStatusAuthorized || status==PHAuthorizationStatusLimited) perform();
        else DY778MediaFinish(NO,@"没有相册写入权限，请在系统设置中允许");
    }];
}

static void DY778MediaSaveVideo(id model) {
    NSArray *urls=DY778MediaVideoURLs(model,DY778Bool(@"mediaSave.highestQuality"));
    if (!urls.count) { DY778ShowToast(DY778MediaToastChannel,@"未找到可下载的视频地址",NO,NO); return; }
    DY778ShowToast(DY778MediaToastChannel,@"正在下载视频…",YES,NO);
    DY778MediaDownload(urls,0,@"mp4",^(NSURL *file) {
        if (!file) { DY778MediaFinish(NO,@"视频下载失败"); return; }
        DY778MediaSaveFilesToPhotos(@[file],YES,@"视频");
    });
}
static void DY778MediaSaveImages(id model) {
    NSArray<NSArray<NSString *> *> *groups=DY778MediaImageURLs(model);
    if (!groups.count) { DY778ShowToast(DY778MediaToastChannel,@"这个作品没有图片",NO,NO); return; }
    if (groups.count>60) groups=[groups subarrayWithRange:NSMakeRange(0,60)];
    DY778ShowToast(DY778MediaToastChannel,[NSString stringWithFormat:@"正在下载 %lu 张图片…",(unsigned long)groups.count],YES,NO);
    NSMutableArray *files=[NSMutableArray arrayWithCapacity:groups.count];
    for (NSUInteger i=0;i<groups.count;i++) [files addObject:NSNull.null];
    dispatch_group_t group=dispatch_group_create();
    for (NSUInteger i=0;i<groups.count;i++) {
        dispatch_group_enter(group);
        DY778MediaDownload(groups[i],0,@"jpg",^(NSURL *file) {
            if (file) files[i]=DY778MediaNormalizeImage(file);
            dispatch_group_leave(group);
        });
    }
    dispatch_group_notify(group,dispatch_get_main_queue(),^{
        NSMutableArray *ready=[NSMutableArray array];
        for (id file in files) if ([file isKindOfClass:NSURL.class]) [ready addObject:file];
        if (ready.count<groups.count && ready.count) DY778ShowToast(DY778MediaToastChannel,[NSString stringWithFormat:@"%lu 张下载失败，其余继续保存",(unsigned long)(groups.count-ready.count)],NO,NO);
        DY778MediaSaveFilesToPhotos(ready,NO,[NSString stringWithFormat:@"%lu 张图片",(unsigned long)ready.count]);
    });
}
static void DY778MediaSaveCover(id model) {
    NSArray *urls=DY778MediaCoverURLs(model);
    if (!urls.count) { DY778ShowToast(DY778MediaToastChannel,@"未找到封面地址",NO,NO); return; }
    DY778ShowToast(DY778MediaToastChannel,@"正在下载封面…",YES,NO);
    DY778MediaDownload(urls,0,@"jpg",^(NSURL *file) {
        if (!file) { DY778MediaFinish(NO,@"封面下载失败"); return; }
        DY778MediaSaveFilesToPhotos(@[DY778MediaNormalizeImage(file)],NO,@"封面");
    });
}
static void DY778MediaSaveMusic(id model) {
    NSArray *urls=DY778MediaMusicURLs(model);
    if (!urls.count) { DY778ShowToast(DY778MediaToastChannel,@"未找到音乐地址",NO,NO); return; }
    DY778ShowToast(DY778MediaToastChannel,@"正在下载音乐…",YES,NO);
    DY778MediaDownload(urls,0,@"mp3",^(NSURL *file) {
        if (!file) { DY778MediaFinish(NO,@"音乐下载失败"); return; }
        DY778DismissToast(DY778MediaToastChannel);
        // 音频不进相册：交给系统分享面板，可存入「文件」或发送给其他应用。
        UIViewController *top=DY778TopController(); if (!top) return;
        UIActivityViewController *share=[[UIActivityViewController alloc] initWithActivityItems:@[file] applicationActivities:nil];
        share.popoverPresentationController.sourceView=top.view;
        share.popoverPresentationController.sourceRect=CGRectMake(CGRectGetMidX(top.view.bounds),CGRectGetMidY(top.view.bounds),1,1);
        [top presentViewController:share animated:YES completion:nil];
    });
}
static void DY778MediaCopy(NSString *text, NSString *label) {
    if (!text.length) { DY778ShowToast(DY778MediaToastChannel,[NSString stringWithFormat:@"没有可复制的%@",label],NO,NO); return; }
    UIPasteboard.generalPasteboard.string=text;
    DY778MediaFinish(YES,[NSString stringWithFormat:@"已复制%@",label]);
}

#pragma mark - 菜单

static void DY778MediaPresentMenu(id model, UIView *anchor) {
    if (!model) return;
    UIViewController *top=DY778TopController(); if (!top) return;
    BOOL live=DY778Read(model,@"liveStreamURL")!=nil || DY778Read(model,@"liveRoomModel")!=nil;
    if (live) { DY778ShowToast(DY778MediaToastChannel,@"直播间不支持保存",NO,NO); return; }
    BOOL hasImages=DY778MediaImageURLs(model).count>0;
    UIAlertController *sheet=[UIAlertController alertControllerWithTitle:@"工具与下载" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    sheet.overrideUserInterfaceStyle=DY778InterfaceStyle(); sheet.view.tintColor=DY778Accent();
    void (^add)(NSString *, dispatch_block_t) = ^(NSString *title, dispatch_block_t action) {
        [sheet addAction:[UIAlertAction actionWithTitle:title style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a) { action(); }]];
    };
    if (DY778Bool(@"mediaSave.video") && !hasImages && DY778MediaVideoURLs(model,NO).count) add(@"保存视频",^{ DY778MediaSaveVideo(model); });
    if (DY778Bool(@"mediaSave.images") && hasImages) add(@"保存全部图片",^{ DY778MediaSaveImages(model); });
    if (DY778Bool(@"mediaSave.cover") && DY778MediaCoverURLs(model).count) add(@"保存封面",^{ DY778MediaSaveCover(model); });
    if (DY778Bool(@"mediaSave.music") && DY778MediaMusicURLs(model).count) add(@"保存音乐",^{ DY778MediaSaveMusic(model); });
    if (DY778Bool(@"mediaSave.copyText")) {
        NSString *caption=[DY778Read(model,@"descriptionString") isKindOfClass:NSString.class] ? DY778Read(model,@"descriptionString") : @"";
        NSString *nickname=[DY778Read(DY778Read(model,@"author"),@"nickname") isKindOfClass:NSString.class] ? DY778Read(DY778Read(model,@"author"),@"nickname") : @"";
        if (caption.length) add(@"复制文案",^{ DY778MediaCopy(caption,@"文案"); });
        if (nickname.length) add(@"复制昵称",^{ DY778MediaCopy(nickname,@"昵称"); });
    }
    if (!sheet.actions.count) { DY778ShowToast(DY778MediaToastChannel,@"当前作品没有可用的操作，请检查「工具与下载」中的开关",NO,NO); return; }
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView=anchor ?: top.view;
    sheet.popoverPresentationController.sourceRect=CGRectMake(CGRectGetMidX((anchor ?: top.view).bounds),CGRectGetMidY((anchor ?: top.view).bounds),1,1);
    [top presentViewController:sheet animated:YES completion:nil];
}

#pragma mark - 手势

@interface DY778MediaGestureHandler : NSObject <UIGestureRecognizerDelegate>
+ (instancetype)shared;
@end
@implementation DY778MediaGestureHandler
+ (instancetype)shared {
    static DY778MediaGestureHandler *handler; static dispatch_once_t once;
    dispatch_once(&once,^{ handler=[DY778MediaGestureHandler new]; });
    return handler;
}
- (void)handle:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state!=UIGestureRecognizerStateBegan || !DY778Bool(@"mediaSave.enabled")) return;
    UIViewController *controller=nil;
    for (UIResponder *responder=gesture.view; responder; responder=responder.nextResponder)
        if ([responder isKindOfClass:UIViewController.class]) { controller=(UIViewController *)responder; break; }
    if (!controller || controller.presentedViewController) return;
    id model=DY778Read(controller,@"currentAweme"); if (!model) return;
    @try { DY778MediaPresentMenu(model,gesture.view); } @catch (__unused NSException *exception) { }
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)a shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)b { return YES; }
@end

static void DY778MediaAttach(id owner) {
    if (![owner isKindOfClass:UIViewController.class] || !DY778Bool(@"mediaSave.enabled")) return;
    UIView *view=[(UIViewController *)owner view];
    if (!view || objc_getAssociatedObject(view,&DY778MediaGestureKey)) return;
    UILongPressGestureRecognizer *gesture=[[UILongPressGestureRecognizer alloc] initWithTarget:DY778MediaGestureHandler.shared action:@selector(handle:)];
    gesture.numberOfTouchesRequired=2; gesture.minimumPressDuration=.5; gesture.cancelsTouchesInView=NO;
    gesture.delegate=DY778MediaGestureHandler.shared;
    [view addGestureRecognizer:gesture];
    objc_setAssociatedObject(view,&DY778MediaGestureKey,gesture,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void DY778MediaInstallHook(void) {
    NSString *className=@"AWEFeedTableViewController", *name=@"viewDidAppear:", *key=[NSString stringWithFormat:@"%@/%@",className,name];
    if ([DY778MediaHooks containsObject:key]) return;
    Class cls=NSClassFromString(className); SEL selector=NSSelectorFromString(name);
    Method method=class_getInstanceMethod(cls,selector);
    if (!method || method_getNumberOfArguments(method)!=3) return;
    char type[16]; method_getReturnType(method,type,sizeof(type)); if (type[0]!='v') return;
    method_getArgumentType(method,2,type,sizeof(type)); if (type[0]!='B' && type[0]!='c') return;
    __block IMP original=NULL;
    IMP replacement=imp_implementationWithBlock(^(id owner,BOOL animated) {
        ((void (*)(id,SEL,BOOL))original)(owner,selector,animated);
        @try { DY778MediaAttach(owner); } @catch (__unused NSException *exception) { }
    });
    BOOL installed=DY778Hook(cls,selector,replacement,&original);
    if (installed) [DY778MediaHooks addObject:key]; else imp_removeBlock(replacement);
    DY778RecordHook([@"工具与下载 / " stringByAppendingString:key],installed);
}

void DY778InstallMediaSave(void) {
    if (!NSThread.isMainThread) { dispatch_async(dispatch_get_main_queue(),^{ DY778InstallMediaSave(); }); return; }
    static dispatch_once_t once;
    dispatch_once(&once,^{
        DY778MediaHooks=[NSMutableSet new];
        [NSNotificationCenter.defaultCenter addObserverForName:NSBundleDidLoadNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
            if (DY778Bool(@"mediaSave.enabled") && [note.userInfo[NSLoadedClasses] containsObject:@"AWEFeedTableViewController"]) DY778InstallMediaSave();
        }];
    });
    DY778MediaInstallHook();
}
