// 项目许可见 LICENSE，第三方声明见 NOTICE。
#import <Foundation/Foundation.h>
void DY778InstallPurify(void);
// 供设置页读写名单：key 为 purify.authors 或 purify.keywords。
NSArray<NSString *> *DY778PurifyList(NSString *key);
void DY778PurifySetList(NSString *key, NSArray<NSString *> *values);
// 把用户输入（逗号、顿号、分号或换行分隔）拆成去重后的名单。
NSArray<NSString *> *DY778PurifyParseList(NSString *text);
