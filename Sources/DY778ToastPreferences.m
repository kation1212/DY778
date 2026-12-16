// 项目许可见 LICENSE，第三方声明见 NOTICE。
#import "DY778ToastPreferences.h"

NSString *const DY778ToastEnabledKey = @"toast.enabled";

NSArray<NSDictionary *> *DY778ToastCategories(void) {
    static NSArray *rows;
    @synchronized (NSProcessInfo.class) {
        if (!rows) rows = @[
            @{ @"id": @"general", @"key": @"toast.general", @"title": @"通用提示", @"detail": @"未分类提示、通用复制及未知 channel；不会漏过总开关。", @"channels": @[@"general", @"generic"] },
            @{ @"id": @"playback", @"key": @"toast.playback", @"title": @"倍速快进", @"detail": @"包含 3x 快进中、固定倍速与恢复原倍速。", @"channels": @[@"playback"] },
            @{ @"id": @"feed", @"key": @"toast.feed", @"title": @"推荐与广告过滤", @"detail": @"已看过滤、低赞过滤及跳过广告章节。", @"channels": @[@"feed-filter", @"adChapter"] },
            @{ @"id": @"comments", @"key": @"toast.comments", @"title": @"评论功能", @"detail": @"评论显示、排序、蓝字和确认操作的反馈。", @"channels": @[@"commentVisibility", @"comments", @"aiComment"] },
            @{ @"id": @"messages", @"key": @"toast.messages", @"title": @"消息与编辑历史", @"detail": @"消息记录、附件加载、原消息定位及提醒设置。", @"channels": @[@"archive-location", @"messages"] },
            @{ @"id": @"account", @"key": @"toast.account", @"title": @"账号切换", @"detail": @"账号列表不可用等提示，不影响账号切换本身。", @"channels": @[@"account"] },
            @{ @"id": @"backup", @"key": @"toast.backup", @"title": @"备份与还原", @"detail": @"备份校验、保存、暂存与清理反馈；确认弹窗不受影响。", @"channels": @[@"backup"] },
            @{ @"id": @"settings", @"key": @"toast.settings", @"title": @"设置与显示", @"detail": @"恢复默认设置、显示数字、链接和设置操作的反馈。", @"channels": @[@"settings"] },
            @{ @"id": @"spark", @"key": @"toast.spark", @"title": @"聊天火花", @"detail": @"聊天火花设置和恢复反馈。", @"channels": @[@"spark"] },
            @{ @"id": @"fansCheckin", @"key": @"toast.fansCheckin", @"title": @"粉丝团自动签到", @"detail": @"签到完成及计划保存反馈；关闭提示不影响每日签到。", @"channels": @[@"fansCheckin"] },
            @{ @"id": @"livePoints", @"key": @"toast.livePoints", @"title": @"直播自动领积分", @"detail": @"实际领取积分的汇总提示；关闭提示不影响自动领取。", @"channels": @[@"livePoints"] },
            @{ @"id": @"liveLike", @"key": @"toast.liveLike", @"title": @"直播自动点赞", @"detail": @"点赞启动、进度、结束及错误提示。", @"channels": @[@"liveLike"] },
            @{ @"id": @"lamp", @"key": @"toast.lamp", @"title": @"灯牌助手", @"detail": @"续灯与灯牌任务结果。", @"channels": @[@"lamp"] },
            @{ @"id": @"lucky", @"key": @"toast.lucky", @"title": @"普通福袋", @"detail": @"普通福袋参与、条件、跳过与结果提示。", @"channels": @[@"lucky"] },
            @{ @"id": @"superLucky", @"key": @"toast.superLucky", @"title": @"超级福袋", @"detail": @"超级福袋参与、任务与结果提示。", @"channels": @[@"superLucky"] },
            @{ @"id": @"redEnvelope", @"key": @"toast.redEnvelope", @"title": @"红包助手", @"detail": @"红包参与、1 钻费用、进度与开奖结果。", @"channels": @[@"redEnvelope", @"redEnvelopeProgress", @"redEnvelopeResult", @"redEnvelopePaid"] },
            @{ @"id": @"liveTools", @"key": @"toast.liveTools", @"title": @"直播工具", @"detail": @"定时弹幕及互动操作反馈。", @"channels": @[@"liveTools"] },
            @{ @"id": @"liveIdentity", @"key": @"toast.liveIdentity", @"title": @"直播身份", @"detail": @"游客进入、切换身份与身份状态。", @"channels": @[@"liveIdentity", @"liveGuestEntry"] },
            @{ @"id": @"livePosition", @"key": @"toast.livePosition", @"title": @"直播卡片与悬浮外观", @"detail": @"直播卡片显示/隐藏、时长及悬浮入口的位置反馈。", @"channels": @[@"liveCardPosition", @"liveClockPosition", @"liveCardVisibility", @"livePosition"] },
            @{ @"id": @"liveRoom", @"key": @"toast.liveRoom", @"title": @"直播间跳转", @"detail": @"直播跳转、退出及导航反馈。", @"channels": @[@"liveJump", @"liveRoomRoute"] },
            @{ @"id": @"liveAnalysis", @"key": @"toast.liveAnalysis", @"title": @"直播数据与观众", @"detail": @"观众主页、直播数据弹窗及本机副本反馈。", @"channels": @[@"liveAnalysis"] },
            @{ @"id": @"fans", @"key": @"toast.fans", @"title": @"粉丝与灯牌档案", @"detail": @"粉丝档案、灯牌库的操作反馈。", @"channels": @[@"fans", @"fans-library"] },
            @{ @"id": @"radar", @"key": @"toast.radar", @"title": @"特别关注", @"detail": @"特别关注刷新及档案操作反馈。", @"channels": @[@"radar"] },
            @{ @"id": @"listClear", @"key": @"toast.listClear", @"title": @"列表清理", @"detail": @"清理任务的进度与结果；关闭不会停止正在执行的任务。", @"channels": @[@"listClear"] },
            @{ @"id": @"cache", @"key": @"toast.cache", @"title": @"缓存清理", @"detail": @"自动及手动清理进度、停止和结果。", @"channels": @[@"cache", @"cache.manual"] },
            @{ @"id": @"shareParse", @"key": @"toast.shareParse", @"title": @"作品解析", @"detail": @"作品解析及结果反馈。", @"channels": @[@"share.parse"] },
            @{ @"id": @"shareDownload", @"key": @"toast.shareDownload", @"title": @"作品与音乐下载", @"detail": @"所有下载任务（含动态 token channel）的进度与结果。", @"channels": @[@"share.download.*"] },
            @{ @"id": @"mediaSave", @"key": @"toast.mediaSave", @"title": @"工具与下载", @"detail": @"两指长按菜单中的保存、复制进度与结果。", @"channels": @[@"media-save"] },
            @{ @"id": @"shareAvatar", @"key": @"toast.shareAvatar", @"title": @"作者头像保存", @"detail": @"头像准备、保存、占用及结果提示。", @"channels": @[@"share.avatar", @"share.avatar.busy"] },
        ];
    }
    return rows;
}

static NSDictionary *DY778ToastLegacyMessages(void) {
    static NSDictionary *messages;
    @synchronized (NSProcessInfo.class) {
        if (!messages) {
            NSDictionary *groups = @{
            @"account": @[
                @"当前版本的账号切换入口不可用",
                @"账号列表暂时无法打开，请稍后重试"
            ],
            @"backup": @[
                @"另一项备份操作正在进行",
                @"备份已保存到所选位置",
                @"备份已校验并暂存",
                @"已安排清空操作",
                @"正在处理上一项备份操作，请稍候",
                @"正在校验备份文件…",
                @"正在生成完整备份…",
                @"请关闭当前弹窗后重新选择备份",
                @"请等待备份操作完成"
            ],
            @"cache": @[
                @"正在停止本次清理"
            ],
            @"comments": @[
                @"已恢复六组默认蓝字符号",
                @"当前列表暂无可排序的评论",
                @"暂未读取到评论状态，请稍后重试",
                @"系统照片选择器暂不可用",
                @"请先开启符号标记蓝字",
                @"请先调整已有符号，避免新组与它们重叠",
                @"请先选择预设蓝字",
                @"请选择可读取的图片",
                @"读取图片失败或超过12MB，原图标未改变"
            ],

            @"fans": @[
                @"个人简介已复制",
                @"主播库已保存",
                @"暂未找到该主播",
                @"未添加项已复制",
                @"查询结果已复制",
                @"等级胶囊样式已保存",
                @"请先登录抖音，再添加主播",
                @"账号已变化，请返回后重新打开主播库",
                @"账号已变化，请重新打开主播库"
            ],
            @"listClear": @[
                @"已有其他清理任务，请先完成或停止",
                @"已有清理任务正在进行，请先完成或停止",
                @"当前没有进行中的清理任务",
                @"当前账号资料未就绪，请先回到主页刷新",
                @"收藏夹信息已变化，请重新读取",
                @"此用户已排除，可左滑移出排除列表或在筛选中调整规则",
                @"请先完成抖音验证，再继续读取",
                @"请先登录当前账号并刷新账号资料",
                @"请输入1–30000之间的整数",
                @"账号或任务已变化，请重新操作",
                @"账号资料已变化，请重新进入"
            ],
            @"liveAnalysis": @[
                @"当前直播间或账号状态已变化，请重新打开观众榜",
                @"暂时无法打开该用户主页，请稍后重试",
                @"未能清除本机副本，请解锁后重试",
                @"直播数据弹窗样式已保存",
                @"直播间或账号已变化，已取消打开主页",
                @"观众榜已关闭，请重新打开后点按用户",
                @"观众榜未能关闭，请关闭后重新打开榜单再试",
                @"观众榜正在切换，稍候点按用户重试",
                @"该用户未公开主页，暂时无法跳转",
                @"请先确认抖音已登录当前账号"
            ],
            @"liveIdentity": @[
                @"已选当前账号，轻点卡片进入",
                @"已选游客身份，轻点卡片进入",
                @"当前直播连接尚未就绪，请稍后重试",
                @"当前连接已暂停，请退出直播间后重新进入",
                @"格式无效：只接受单个 ttwid，不接受完整 Cookie",
                @"正在切换身份，请稍候",
                @"状态已变化，请退出直播间并检查游客配置后再开启",
                @"直播间尚未就绪，请稍后再试",
                @"请先返回首页登录账号",
                @"请先退出直播间",
                @"请退出直播间后再获取游客 ttwid"
            ],
            @"liveLike": @[
                @"已恢复推荐点赞节奏"
            ],
            @"livePosition": @[
                @"已恢复各页面直播卡片的默认位置",
                @"已恢复悬浮入口位置",
                @"已恢复直播榜单入口位置",
                @"已恢复直播间时长的默认位置",
                @"直播卡片样式已保存",
                @"直播卡片身份入口已关闭",
                @"直播卡片身份入口已开启",
                @"直播时长样式已保存"
            ],
            @"liveRoom": @[
                @"直播间尚未完成退出，请再试一次",
                @"直播面板未能显示，请重新打开"
            ],
            @"messages": @[
                @"作品入口未打开，请稍后重试",
                @"删除失败，请重试",
                @"删除未完成，请稍后重试",
                @"删除未完成，请重试",
                @"前台提醒已开启，后台通知需允许系统通知",
                @"已取消媒体加载",
                @"撤回提醒已开启，仅对启用防撤回的会话生效",
                @"撤回提醒已开启，后台通知已允许",
                @"正在准备媒体 · 再次点按可取消",
                @"正在加载附件 · 再次点按可取消",
                @"此聊天已关闭防撤回",
                @"此聊天已开启防撤回",
                @"消息内容已复制",
                @"消息数据已复制",
                @"编辑历史已删除",
                @"编辑提醒已开启，仅对启用编辑历史的会话生效",
                @"编辑提醒已开启，后台通知已允许",
                @"记录已删除",
                @"这条提醒属于另一个账号，请切换后查看",
                @"这条旧记录缺少原消息编号，无法准确定位"
            ],
            @"radar": @[
                @"已开启对此人的特别关注",
                @"已暂停对此人的特别关注",
                @"暂时无法添加此人",
                @"请先在 DY778 → 特别关注开启总开关"
            ],
            @"redEnvelope": @[
                @"已恢复红包悬浮入口的默认位置",
                @"当前暂无有效红包，等待新的红包发放",
                @"当前隐身或游客身份下自动参与暂时暂停，原设置会在恢复账号身份后继续"
            ],
            @"settings": @[
                @"已恢复当前账号的全部数字",
                @"已恢复当前账号的原始显示",
                @"已恢复默认设置",
                @"显示数字已更新",
                @"此作品已恢复原始数字",
                @"此作品已跟随通用设置",
                @"此项已恢复原值",
                @"此项已跟随通用设置",
                @"请输入 0–999999999 的整数"
            ],
            @"shareDownload": @[
                @"未取得有效的背景音乐链接",
                @"该文件正在下载或等待保存"
            ],
            @"shareParse": @[
                @"已复制媒体 URL",
                @"暂未取得作品界面，请重新打开分享栏",
                @"未获取到当前作品链接",
                @"解析接口地址无效",
                @"解析接口地址需以 url= 结尾"
            ],
            @"spark": @[
                @"会话信息已变化，请重新打开聊天信息页",
                @"已启用火花自定义显示",
                @"已恢复当前账号的火花显示",
                @"已恢复抖音原始显示",
                @"已恢复此聊天的火花显示",
                @"当前账号暂无自定义火花，无需恢复",
                @"设置已保存，开启总开关后生效",
                @"请输入 1–99999 的整数，原设置已保留",
                @"账号已变化，请重新打开火花设置"
            ],
            @"superLucky": @[
                @"已恢复超级福袋入口位置"
            ]
            };
            NSMutableDictionary *index = [NSMutableDictionary new];
            for (NSString *category in groups)
                for (NSString *text in groups[category]) index[text] = category;
            messages = [index copy];
        }
    }
    return messages;
}

NSDictionary<NSString *, NSNumber *> *DY778ToastDefaultValues(void) {
    NSMutableDictionary *values = [NSMutableDictionary dictionaryWithObject:@YES forKey:DY778ToastEnabledKey];
    for (NSDictionary *row in DY778ToastCategories()) values[row[@"key"]] = @YES;
    return [values copy];
}

NSString *DY778ToastCategoryForChannel(NSString *channel, NSString *message) {
    if (![channel isKindOfClass:NSString.class] || !channel.length ||
        [channel isEqual:@"general"] || [channel isEqual:@"generic"]) {
        return [message isKindOfClass:NSString.class] ? DY778ToastLegacyMessages()[message] ?: @"general" : @"general";
    }
    for (NSDictionary *row in DY778ToastCategories()) {
        for (NSString *pattern in row[@"channels"]) {
            if ([pattern hasSuffix:@"*"]) {
                if ([channel hasPrefix:[pattern substringToIndex:pattern.length - 1]]) return row[@"id"];
            } else if ([channel isEqual:pattern]) return row[@"id"];
        }
    }
    return @"general";
}
NSString *DY778ToastPreferenceKeyForChannel(NSString *channel, NSString *message) {
    return [@"toast." stringByAppendingString:DY778ToastCategoryForChannel(channel, message)];
}
static BOOL DY778ToastStoredEnabled(id value) {
    return [value isKindOfClass:NSNumber.class] ? [value boolValue] : YES;
}
BOOL DY778ToastAllowedByPreferences(NSDictionary *preferences, NSString *channel, NSString *message) {
    if (![preferences isKindOfClass:NSDictionary.class]) return YES;
    return DY778ToastStoredEnabled(preferences[DY778ToastEnabledKey]) &&
        DY778ToastStoredEnabled(preferences[DY778ToastPreferenceKeyForChannel(channel, message)]);
}

#if !defined(DY778_TOAST_POLICY_ONLY)
#import "DY778Core.h"

BOOL DY778ToastEnabledForChannel(NSString *channel, NSString *message) {
    NSUserDefaults *preferences = DY778Preferences();
    return DY778ToastStoredEnabled([preferences objectForKey:DY778ToastEnabledKey]) &&
        DY778ToastStoredEnabled([preferences objectForKey:DY778ToastPreferenceKeyForChannel(channel, message)]);
}

UIViewController *DY778ToastSettingsController(void) {
    return DY778SettingsPageController(@"toast.preferences");
}

#endif
