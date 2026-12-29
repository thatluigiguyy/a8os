#import "A8OSViewController.h"
#import <QuartzCore/QuartzCore.h>
#import <objc/message.h>
#import <objc/runtime.h>

// ======================================================================
//  A8OS  —  our own Liquid Glass operating system shell for the iPad Air 2
//  Built by Luigi & Claude. Native UIKit. Runs because the iPad is jailbroken.
// ======================================================================

#pragma mark - A tiny app record

@interface A8App : NSObject
@property (nonatomic, copy) NSString *bid;
@property (nonatomic, copy) NSString *name;
@end
@implementation A8App
@end

#pragma mark - A frosted "liquid glass" app tile

@interface A8Tile : UICollectionViewCell
@property (nonatomic, strong) UIVisualEffectView *glass;
@property (nonatomic, strong) UIImageView *icon;
@property (nonatomic, strong) UILabel *label;
@end

@implementation A8Tile
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.glass = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialLight]];
        self.glass.layer.cornerRadius = 22;
        self.glass.layer.cornerCurve = kCACornerCurveContinuous;
        self.glass.clipsToBounds = YES;
        self.glass.layer.borderWidth = 1.0;
        self.glass.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.28].CGColor;
        [self.contentView addSubview:self.glass];

        // soft glossy highlight along the top edge = wet glass
        UIView *gloss = [[UIView alloc] init];
        gloss.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.18];
        gloss.translatesAutoresizingMaskIntoConstraints = NO;
        [self.glass.contentView addSubview:gloss];

        self.icon = [[UIImageView alloc] init];
        self.icon.contentMode = UIViewContentModeScaleAspectFit;
        self.icon.layer.cornerRadius = 14;
        self.icon.layer.cornerCurve = kCACornerCurveContinuous;
        self.icon.clipsToBounds = YES;
        self.icon.translatesAutoresizingMaskIntoConstraints = NO;
        [self.glass.contentView addSubview:self.icon];

        self.label = [[UILabel alloc] init];
        self.label.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        self.label.textColor = [UIColor whiteColor];
        self.label.textAlignment = NSTextAlignmentCenter;
        self.label.numberOfLines = 1;
        self.label.adjustsFontSizeToFitWidth = YES;
        self.label.minimumScaleFactor = 0.7;
        self.label.layer.shadowColor = [UIColor blackColor].CGColor;
        self.label.layer.shadowOpacity = 0.5;
        self.label.layer.shadowRadius = 2;
        self.label.layer.shadowOffset = CGSizeMake(0, 1);
        self.label.translatesAutoresizingMaskIntoConstraints = NO;
        [self.glass.contentView addSubview:self.label];

        self.glass.translatesAutoresizingMaskIntoConstraints = NO;
        [NSLayoutConstraint activateConstraints:@[
            [self.glass.topAnchor constraintEqualToAnchor:self.contentView.topAnchor],
            [self.glass.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor],
            [self.glass.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor],
            [self.glass.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor],

            [gloss.topAnchor constraintEqualToAnchor:self.glass.contentView.topAnchor],
            [gloss.leadingAnchor constraintEqualToAnchor:self.glass.contentView.leadingAnchor],
            [gloss.trailingAnchor constraintEqualToAnchor:self.glass.contentView.trailingAnchor],
            [gloss.heightAnchor constraintEqualToConstant:18],

            [self.icon.centerXAnchor constraintEqualToAnchor:self.glass.contentView.centerXAnchor],
            [self.icon.topAnchor constraintEqualToAnchor:self.glass.contentView.topAnchor constant:16],
            [self.icon.widthAnchor constraintEqualToConstant:54],
            [self.icon.heightAnchor constraintEqualToConstant:54],

            [self.label.leadingAnchor constraintEqualToAnchor:self.glass.contentView.leadingAnchor constant:6],
            [self.label.trailingAnchor constraintEqualToAnchor:self.glass.contentView.trailingAnchor constant:-6],
            [self.label.topAnchor constraintEqualToAnchor:self.icon.bottomAnchor constant:8],
        ]];
    }
    return self;
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    [UIView animateWithDuration:0.18 delay:0 options:UIViewAnimationOptionBeginFromCurrentState|UIViewAnimationOptionAllowUserInteraction animations:^{
        self.transform = highlighted ? CGAffineTransformMakeScale(0.90, 0.90) : CGAffineTransformIdentity;
        self.glass.alpha = highlighted ? 0.7 : 1.0;
    } completion:nil];
}
@end

#pragma mark - The OS shell

@interface A8OSViewController () <UICollectionViewDataSource, UICollectionViewDelegateFlowLayout>
@property (nonatomic, strong) CAGradientLayer *sky;
@property (nonatomic, strong) NSArray<UIView *> *blobs;
@property (nonatomic, strong) UILabel *clock;
@property (nonatomic, strong) UILabel *date;
@property (nonatomic, strong) UICollectionView *grid;
@property (nonatomic, strong) NSArray<A8App *> *apps;
@property (nonatomic, strong) NSSet<NSString *> *allow;
@property (nonatomic, strong) UIView *boot;
@end

@implementation A8OSViewController

- (BOOL)prefersStatusBarHidden { return YES; }
- (UIStatusBarStyle)preferredStatusBarStyle { return UIStatusBarStyleLightContent; }

- (void)viewDidLoad {
    [super viewDidLoad];
    // Luigi's rule: the screen never sleeps while our stuff is open.
    [UIApplication sharedApplication].idleTimerDisabled = YES;
    self.view.backgroundColor = [UIColor blackColor];

    // useful system apps to show alongside the user's own apps
    self.allow = [NSSet setWithArray:@[
        @"com.apple.mobilesafari", @"com.apple.Preferences", @"com.apple.camera",
        @"com.apple.mobileslideshow", @"com.apple.Music", @"com.apple.mobilenotes",
        @"com.apple.mobilecal", @"com.apple.mobiletimer", @"com.apple.weather",
        @"com.apple.calculator", @"com.apple.AppStore", @"com.apple.Maps",
        @"com.apple.MobileStore", @"com.apple.Health", @"com.apple.reminders",
        @"com.apple.mobilemail", @"com.apple.MobileSMS", @"com.apple.VoiceMemos",
        @"com.apple.Fitness", @"com.apple.podcasts", @"com.apple.tv",
        @"com.apple.store.Jolly", @"com.apple.news", @"com.apple.stocks",
        @"com.apple.Bridge", @"com.apple.findmy", @"com.apple.shortcuts",
        @"com.apple.files", @"com.apple.Home",
    ]];

    [self buildSky];
    [self buildStatusRow];
    [self buildGrid];
    [self loadApps];
    [self.grid reloadData];
    [self startClock];
    [self showBoot];
}

#pragma mark Liquid Glass background

- (void)buildSky {
    self.sky = [CAGradientLayer layer];
    self.sky.frame = self.view.bounds;
    // deep night that glows lime/teal/blue — our colours
    self.sky.colors = @[ (id)[UIColor colorWithRed:0.03 green:0.07 blue:0.10 alpha:1].CGColor,
                         (id)[UIColor colorWithRed:0.05 green:0.12 blue:0.14 alpha:1].CGColor,
                         (id)[UIColor colorWithRed:0.02 green:0.09 blue:0.16 alpha:1].CGColor ];
    self.sky.startPoint = CGPointMake(0, 0);
    self.sky.endPoint = CGPointMake(1, 1);
    [self.view.layer addSublayer:self.sky];

    // slowly breathing colour wash
    CABasicAnimation *shift = [CABasicAnimation animationWithKeyPath:@"colors"];
    shift.toValue = @[ (id)[UIColor colorWithRed:0.02 green:0.11 blue:0.09 alpha:1].CGColor,
                       (id)[UIColor colorWithRed:0.06 green:0.14 blue:0.18 alpha:1].CGColor,
                       (id)[UIColor colorWithRed:0.04 green:0.08 blue:0.14 alpha:1].CGColor ];
    shift.duration = 9.0;
    shift.autoreverses = YES;
    shift.repeatCount = HUGE_VALF;
    [self.sky addAnimation:shift forKey:@"breathe"];

    // drifting translucent "liquid glass" blobs
    NSMutableArray *bs = [NSMutableArray array];
    UIColor *tints[] = {
        [UIColor colorWithRed:0.45 green:0.95 blue:0.35 alpha:1],  // lime
        [UIColor colorWithRed:0.30 green:0.85 blue:0.95 alpha:1],  // teal
        [UIColor colorWithRed:0.95 green:0.55 blue:0.30 alpha:1],  // orange (Claude)
    };
    for (int i = 0; i < 3; i++) {
        CGFloat d = 260 + i * 40;
        UIView *blob = [[UIView alloc] initWithFrame:CGRectMake(0, 0, d, d)];
        blob.backgroundColor = [tints[i] colorWithAlphaComponent:0.22];
        blob.layer.cornerRadius = d / 2;
        blob.layer.allowsGroupOpacity = YES;
        // soft glow
        blob.layer.shadowColor = tints[i].CGColor;
        blob.layer.shadowOpacity = 0.6;
        blob.layer.shadowRadius = 90;
        blob.layer.shadowOffset = CGSizeZero;
        [self.view addSubview:blob];
        [bs addObject:blob];
    }
    self.blobs = bs;

    // one big frosted sheet over everything = the liquid-glass feel
    UIVisualEffectView *frost = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThinMaterialDark]];
    frost.frame = self.view.bounds;
    frost.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    frost.alpha = 0.55;
    [self.view addSubview:frost];
}

- (void)driftBlobs {
    CGFloat W = self.view.bounds.size.width, H = self.view.bounds.size.height;
    int i = 0;
    for (UIView *blob in self.blobs) {
        CGFloat x = (arc4random_uniform(1000) / 1000.0) * W;
        CGFloat y = (arc4random_uniform(1000) / 1000.0) * H;
        NSTimeInterval dur = 14 + i * 5;
        [UIView animateWithDuration:dur delay:0 options:UIViewAnimationOptionCurveEaseInOut|UIViewAnimationOptionAllowUserInteraction animations:^{
            blob.center = CGPointMake(x, y);
        } completion:^(BOOL f){ if (f) [self driftBlobs]; }];
        i++;
    }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.sky.frame = self.view.bounds;
    self.boot.frame = self.view.bounds;
}

#pragma mark Status row (clock + date)

- (void)buildStatusRow {
    self.clock = [[UILabel alloc] init];
    self.clock.font = [UIFont systemFontOfSize:64 weight:UIFontWeightThin];
    self.clock.textColor = [UIColor whiteColor];
    self.clock.textAlignment = NSTextAlignmentCenter;
    self.clock.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.clock];

    self.date = [[UILabel alloc] init];
    self.date.font = [UIFont systemFontOfSize:17 weight:UIFontWeightMedium];
    self.date.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.8];
    self.date.textAlignment = NSTextAlignmentCenter;
    self.date.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.date];

    [NSLayoutConstraint activateConstraints:@[
        [self.clock.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [self.clock.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:24],
        [self.date.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [self.date.topAnchor constraintEqualToAnchor:self.clock.bottomAnchor constant:-2],
    ]];
}

- (void)startClock {
    [self tick];
    [NSTimer scheduledTimerWithTimeInterval:1.0 target:self selector:@selector(tick) userInfo:nil repeats:YES];
}
- (void)tick {
    static NSDateFormatter *tf, *df;
    if (!tf) { tf = [NSDateFormatter new]; tf.dateFormat = @"h:mm"; df = [NSDateFormatter new]; df.dateFormat = @"EEEE, MMMM d"; }
    NSDate *now = [NSDate date];
    self.clock.text = [tf stringFromDate:now];
    self.date.text = [[df stringFromDate:now] uppercaseString];
}

#pragma mark App grid

- (void)buildGrid {
    UICollectionViewFlowLayout *fl = [UICollectionViewFlowLayout new];
    fl.itemSize = CGSizeMake(96, 116);
    fl.minimumInteritemSpacing = 16;
    fl.minimumLineSpacing = 18;
    fl.sectionInset = UIEdgeInsetsMake(10, 22, 40, 22);

    self.grid = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:fl];
    self.grid.backgroundColor = [UIColor clearColor];
    self.grid.dataSource = self;
    self.grid.delegate = self;
    self.grid.alwaysBounceVertical = YES;
    self.grid.showsVerticalScrollIndicator = NO;
    [self.grid registerClass:[A8Tile class] forCellWithReuseIdentifier:@"tile"];
    self.grid.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.grid];

    [NSLayoutConstraint activateConstraints:@[
        [self.grid.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:150],
        [self.grid.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.grid.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.grid.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];
}

- (NSInteger)collectionView:(UICollectionView *)cv numberOfItemsInSection:(NSInteger)s { return self.apps.count; }

- (UICollectionViewCell *)collectionView:(UICollectionView *)cv cellForItemAtIndexPath:(NSIndexPath *)ip {
    A8Tile *cell = [cv dequeueReusableCellWithReuseIdentifier:@"tile" forIndexPath:ip];
    A8App *a = self.apps[ip.item];
    cell.label.text = a.name;
    cell.icon.image = [A8OSViewController iconFor:a.bid];
    return cell;
}

- (void)collectionView:(UICollectionView *)cv didSelectItemAtIndexPath:(NSIndexPath *)ip {
    [cv deselectItemAtIndexPath:ip animated:NO];
    [self launch:self.apps[ip.item].bid];
}

#pragma mark The forbidden fruit — list & launch any installed app

- (void)loadApps {
    NSMutableArray<A8App *> *out = [NSMutableArray array];
    NSString *me = [NSBundle mainBundle].bundleIdentifier;
    Class LSAW = NSClassFromString(@"LSApplicationWorkspace");
    @try {
        if (LSAW) {
            id ws = ((id (*)(id, SEL))objc_msgSend)(LSAW, @selector(defaultWorkspace));
            NSArray *all = ((NSArray *(*)(id, SEL))objc_msgSend)(ws, @selector(allApplications));
            for (id proxy in all) {
                NSString *bid = [proxy performSelector:@selector(applicationIdentifier)];
                NSString *name = [proxy performSelector:@selector(localizedName)];
                NSString *type = @"";
                @try { type = [proxy performSelector:@selector(applicationType)]; } @catch (__unused id e) {}
                if (!bid.length || !name.length) continue;
                if ([bid isEqualToString:me]) continue;
                BOOL show = [type isEqualToString:@"User"] || [self.allow containsObject:bid];
                if (!show) continue;
                A8App *a = [A8App new];
                a.bid = bid; a.name = name;
                [out addObject:a];
            }
        }
    } @catch (__unused id e) {}
    [out sortUsingComparator:^NSComparisonResult(A8App *x, A8App *y) {
        return [x.name caseInsensitiveCompare:y.name];
    }];
    self.apps = out;
}

+ (UIImage *)iconFor:(NSString *)bid {
    UIImage *img = nil;
    @try {
        SEL sel = @selector(_applicationIconImageForBundleIdentifier:format:scale:);
        if ([UIImage respondsToSelector:sel]) {
            img = ((UIImage *(*)(id, SEL, NSString *, int, CGFloat))objc_msgSend)([UIImage class], sel, bid, 2, [UIScreen mainScreen].scale);
        }
    } @catch (__unused id e) {}
    return img;
}

- (void)launch:(NSString *)bid {
    if (!bid.length) return;
    Class LSAW = NSClassFromString(@"LSApplicationWorkspace");
    @try {
        id ws = ((id (*)(id, SEL))objc_msgSend)(LSAW, @selector(defaultWorkspace));
        ((BOOL (*)(id, SEL, id))objc_msgSend)(ws, @selector(openApplicationWithBundleID:), bid);
    } @catch (__unused id e) {}
}

#pragma mark Boot: Liquid Glass "Welcome to A8OS"

- (void)showBoot {
    self.boot = [[UIView alloc] initWithFrame:self.view.bounds];
    self.boot.backgroundColor = [UIColor blackColor];
    [self.view addSubview:self.boot];

    // a single glass drop that springs in
    CGFloat d = 140;
    UIVisualEffectView *drop = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialLight]];
    drop.frame = CGRectMake(0, 0, d, d);
    drop.center = CGPointMake(self.boot.bounds.size.width/2, self.boot.bounds.size.height/2 - 40);
    drop.layer.cornerRadius = d/2;
    drop.clipsToBounds = YES;
    drop.layer.borderWidth = 1.2;
    drop.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.5].CGColor;
    drop.transform = CGAffineTransformMakeScale(0.01, 0.01);
    drop.alpha = 0;
    [self.boot addSubview:drop];

    UILabel *title = [[UILabel alloc] init];
    title.text = @"A8OS";
    title.font = [UIFont systemFontOfSize:52 weight:UIFontWeightHeavy];
    title.textColor = [UIColor whiteColor];
    title.textAlignment = NSTextAlignmentCenter;
    [title sizeToFit];
    title.center = CGPointMake(self.boot.bounds.size.width/2, self.boot.bounds.size.height/2 + 70);
    title.alpha = 0;
    [self.boot addSubview:title];

    UILabel *sub = [[UILabel alloc] init];
    sub.text = @"Welcome, Luigi";
    sub.font = [UIFont systemFontOfSize:16 weight:UIFontWeightMedium];
    sub.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.7];
    sub.textAlignment = NSTextAlignmentCenter;
    [sub sizeToFit];
    sub.center = CGPointMake(self.boot.bounds.size.width/2, self.boot.bounds.size.height/2 + 110);
    sub.alpha = 0;
    [self.boot addSubview:sub];

    [UIView animateWithDuration:0.9 delay:0.1 usingSpringWithDamping:0.6 initialSpringVelocity:0.4 options:0 animations:^{
        drop.transform = CGAffineTransformIdentity;
        drop.alpha = 1;
    } completion:nil];
    [UIView animateWithDuration:0.6 delay:0.6 options:UIViewAnimationOptionCurveEaseOut animations:^{
        title.alpha = 1;
    } completion:nil];
    [UIView animateWithDuration:0.6 delay:0.9 options:UIViewAnimationOptionCurveEaseOut animations:^{
        sub.alpha = 1;
    } completion:nil];

    // ripple the drop, then dissolve the whole boot screen into the home
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.8 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [UIView animateWithDuration:0.8 delay:0 options:UIViewAnimationOptionCurveEaseIn animations:^{
            drop.transform = CGAffineTransformMakeScale(26, 26);
            drop.alpha = 0;
            title.alpha = 0;
            sub.alpha = 0;
            self.boot.alpha = 0;
        } completion:^(BOOL f){
            [self.boot removeFromSuperview];
            self.boot = nil;
            [self driftBlobs];
        }];
    });
}

@end
